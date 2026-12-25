--[[
GuiTools.luau - installer + module for measuring, comparing and verifying Roblox GUI from an MCP client.

INSTALL (once per Studio session, re-run after editing this file):
  Send this WHOLE file as the `code` of Roblox Studio MCP `execute_luau` (datamodel_type "Edit").
  It creates CoreGui._GuiTools (CoreGui is never saved into the place) and returns "GuiTools installed".

USE (small calls afterwards, all return JSON strings):
  local G = require(game:GetService("CoreGui")._GuiTools)
  return G.tree("StarterGui.ShopGui")                              -- structure + sizing summary
  return G.rects("StarterGui.ShopGui")                             -- screen rects (normalised 0..1) for overlay_layout.py
  return G.compare(SPEC_TABLE)                                     -- layout vs reference bboxes (see ui_spec_template.json)
  return G.verify({root = "StarterGui.ShopGui"})                   -- all checks on the CURRENT viewport
  return G.matrix({root = "StarterGui.ShopGui"})                   -- verify on phone/low-end/tablet/desktop/console, then reset
  return G.setDevice({name = "iPhone 17 Pro"}) / G.setDevice({width = 1920, height = 1080}) / G.stop()
  Pass Lua tables, or a JSON string: G.verify(HttpService:JSONDecode([==[ {...} ]==]))
]]

local SOURCE = [====[
local G = {}
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local ContentProvider = game:GetService("ContentProvider")

local function sim()
	local ok, svc = pcall(function() return game:GetService("StudioDeviceSimulatorService") end)
	return ok and svc or nil
end

-- ---------------------------------------------------------------- helpers
local function resolve(path)
	if typeof(path) == "Instance" then return path end
	local node = game
	for part in string.gmatch(path, "[^%.]+") do
		if part ~= "game" then
			local nxt = node:FindFirstChild(part)
			if not nxt and node == game then
				local ok, s = pcall(function() return game:GetService(part) end)
				if ok then nxt = s end
			end
			if not nxt then return nil end
			node = nxt
		end
	end
	return node
end

local function glob(s, pat)
	local p = "^" .. pat:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"):gsub("%*", ".*") .. "$"
	return string.find(s, p) ~= nil
end

local function anyGlob(s, pats)
	for _, p in pats or {} do
		if glob(s, p) then return true end
	end
	return false
end

local function screenGuiOf(obj)
	return obj:FindFirstAncestorWhichIsA("LayerCollector")
end

-- origin of a ScreenGui's coordinate space in full-screen pixels
local function originOf(obj)
	local sg = screenGuiOf(obj)
	if sg and sg:IsA("ScreenGui") and not sg.IgnoreGuiInset then
		local tl = GuiService:GetGuiInset()
		return tl
	end
	return Vector2.zero
end

local function screenRect(obj)
	local o = originOf(obj)
	local p, s = obj.AbsolutePosition, obj.AbsoluteSize
	return p.X + o.X, p.Y + o.Y, p.X + o.X + s.X, p.Y + o.Y + s.Y
end

local function effectivelyVisible(obj)
	local cur = obj
	while cur and cur ~= game do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("LayerCollector") then return cur.Enabled end
		if cur:IsA("CanvasGroup") and cur.GroupTransparency >= 0.99 then return false end
		cur = cur.Parent
	end
	return true
end

local function isText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
local function isImage(o) return o:IsA("ImageLabel") or o:IsA("ImageButton") end

local function drawsSomething(o)
	if not o:IsA("GuiObject") then return false end
	if o.BackgroundTransparency < 0.99 then return true end
	if isText(o) and o.Text ~= "" and o.TextTransparency < 0.99 then return true end
	if isImage(o) and o.Image ~= "" and o.ImageTransparency < 0.99 then return true end
	return o:IsA("ViewportFrame") or o:IsA("VideoFrame")
end

local function insideScroll(o)
	return o:FindFirstAncestorWhichIsA("ScrollingFrame") ~= nil
end

local function isAncestorPair(a, b)
	return a:IsAncestorOf(b) or b:IsAncestorOf(a)
end

local function overlapArea(a, b)
	local w = math.min(a[3], b[3]) - math.max(a[1], b[1])
	local h = math.min(a[4], b[4]) - math.max(a[2], b[2])
	if w <= 0 or h <= 0 then return 0 end
	return w * h
end

local function lum(c)
	local function ch(v)
		return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * ch(c.R) + 0.7152 * ch(c.G) + 0.0722 * ch(c.B)
end

local function contrast(a, b)
	local l1, l2 = lum(a), lum(b)
	if l1 < l2 then l1, l2 = l2, l1 end
	return (l1 + 0.05) / (l2 + 0.05)
end

local function bgBehind(o)
	-- nearest drawn solid background under a text object (self first)
	local cur = o
	while cur and cur:IsA("GuiObject") do
		if isImage(cur) and cur ~= o and cur.Image ~= "" and cur.ImageTransparency < 0.5 then
			return nil, "image" -- text over an image: contrast can't be computed, check visually
		end
		if cur.BackgroundTransparency < 0.5 then
			return cur.BackgroundColor3, cur:GetFullName()
		end
		cur = cur.Parent
	end
	return nil, "scene"
end

local function hex(c)
	return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function hexToColor(h)
	h = h:gsub("#", "")
	return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16))
end

local function collect(roots)
	local list = {}
	local rootList = if typeof(roots) == "table" then roots else { roots }
	for _, r in rootList do
		local inst = resolve(r)
		if inst then
			if inst:IsA("GuiObject") then table.insert(list, inst) end
			for _, d in inst:GetDescendants() do
				if d:IsA("GuiObject") then table.insert(list, d) end
			end
		end
	end
	return list
end

local function screenGuis(roots)
	local out, seen = {}, {}
	local rootList = if typeof(roots) == "table" then roots else { roots }
	for _, r in rootList do
		local inst = resolve(r)
		if inst then
			local cands = { inst }
			for _, d in inst:GetDescendants() do table.insert(cands, d) end
			local anc = inst:FindFirstAncestorWhichIsA("ScreenGui")
			if anc then table.insert(cands, anc) end
			for _, c in cands do
				if c:IsA("ScreenGui") and not seen[c] then
					seen[c] = true
					table.insert(out, c)
				end
			end
		end
	end
	return out
end

local function deviceInfo()
	local svc = sim()
	local vp = workspace.CurrentCamera.ViewportSize
	local info = { name = "default", form = "Desktop", viewport = { vp.X, vp.Y } }
	if svc then
		local ok, id = pcall(function() return svc:GetDeviceAsync() end)
		if ok and id and id ~= "default" then
			local ok2, di = pcall(function() return svc:GetDeviceInfoAsync(id) end)
			if ok2 and di then
				info.name = di.Name
				info.form = tostring(di.DeviceForm):gsub("Enum%.DeviceForm%.", "")
			end
		end
	end
	return info
end

-- ---------------------------------------------------------------- tree
function G.tree(root, maxDepth)
	maxDepth = maxDepth or 12
	local lines = {}
	local function walk(o, depth)
		if depth > maxDepth then return end
		local e = string.rep("  ", depth) .. o.Name .. " [" .. o.ClassName .. "]"
		if o:IsA("ScreenGui") then
			e ..= string.format(" Enabled=%s ResetOnSpawn=%s IgnoreGuiInset=%s ScreenInsets=%s ZIndexBehavior=%s DisplayOrder=%d",
				tostring(o.Enabled), tostring(o.ResetOnSpawn), tostring(o.IgnoreGuiInset), tostring(o.ScreenInsets):gsub("Enum.ScreenInsets.", ""),
				tostring(o.ZIndexBehavior):gsub("Enum.ZIndexBehavior.", ""), o.DisplayOrder)
		elseif o:IsA("GuiObject") then
			e ..= string.format(" Size=%s Pos=%s Anchor=(%g,%g) Z=%d Vis=%s", tostring(o.Size), tostring(o.Position),
				o.AnchorPoint.X, o.AnchorPoint.Y, o.ZIndex, tostring(o.Visible))
			if isText(o) then e ..= string.format(" Text=%q TextScaled=%s", o.Text:sub(1, 40), tostring(o.TextScaled)) end
			if isImage(o) then e ..= " Image=" .. o.Image end
		elseif o:IsA("UIComponent") then
			if o:IsA("UIAspectRatioConstraint") then e ..= " AR=" .. o.AspectRatio end
			if o:IsA("UIListLayout") then e ..= " Dir=" .. tostring(o.FillDirection):gsub("Enum.FillDirection.", "") end
		end
		table.insert(lines, e)
		for _, c in o:GetChildren() do walk(c, depth + 1) end
	end
	local r = resolve(root)
	if not r then return "root not found: " .. tostring(root) end
	walk(r, 0)
	return table.concat(lines, "\n")
end

-- ---------------------------------------------------------------- rects
function G.rects(root)
	local vp = workspace.CurrentCamera.ViewportSize
	local out = { viewport = { vp.X, vp.Y }, device = deviceInfo(), elements = {} }
	for _, o in collect(root) do
		if effectivelyVisible(o) and drawsSomething(o) then
			local x0, y0, x1, y1 = screenRect(o)
			table.insert(out.elements, {
				path = o:GetFullName(), class = o.ClassName,
				r = { x0 / vp.X, y0 / vp.Y, x1 / vp.X, y1 / vp.Y },
				text = if isText(o) then o.Text:sub(1, 30) else nil,
			})
		end
	end
	return HttpService:JSONEncode(out)
end

-- ---------------------------------------------------------------- compare against reference spec
function G.compare(spec)
	if typeof(spec) == "string" then spec = HttpService:JSONDecode(spec) end
	local vp = workspace.CurrentCamera.ViewportSize
	local tol = spec.tolerance or 0.01
	local res = { viewport = { vp.X, vp.Y }, tolerance = tol, elements = {}, pass = true }
	local refAR = spec.reference and spec.reference.width and (spec.reference.width / spec.reference.height)
	if refAR and math.abs(vp.X / vp.Y - refAR) / refAR > 0.01 then
		res.warning = string.format("viewport aspect %.3f differs from reference %.3f - call G.setDevice({width=%d,height=%d}) first",
			vp.X / vp.Y, refAR, spec.reference.width, spec.reference.height)
	end
	for _, e in spec.elements or {} do
		local inst = resolve(e.path)
		local r = { path = e.path }
		if not inst then
			r.status = "MISSING"
			res.pass = false
		elseif not effectivelyVisible(inst) then
			r.status = "HIDDEN"
			res.pass = false
		elseif e.bbox then
			local x0, y0, x1, y1 = screenRect(inst)
			local got = { x0 / vp.X, y0 / vp.Y, x1 / vp.X, y1 / vp.Y }
			local err = 0
			for i = 1, 4 do err = math.max(err, math.abs(got[i] - e.bbox[i])) end
			r.got = got
			r.want = e.bbox
			r.max_edge_error = math.floor(err * 10000) / 10000
			local dx = ((got[1] + got[3]) - (e.bbox[1] + e.bbox[3])) / 2
			local dy = ((got[2] + got[4]) - (e.bbox[2] + e.bbox[4])) / 2
			local dw = (got[3] - got[1]) - (e.bbox[3] - e.bbox[1])
			local dh = (got[4] - got[2]) - (e.bbox[4] - e.bbox[2])
			local hints = {}
			if math.abs(dx) > tol then table.insert(hints, string.format("move %s by %.3f", dx > 0 and "LEFT" or "RIGHT", math.abs(dx))) end
			if math.abs(dy) > tol then table.insert(hints, string.format("move %s by %.3f", dy > 0 and "UP" or "DOWN", math.abs(dy))) end
			if math.abs(dw) > tol then table.insert(hints, string.format("%s width by %.3f", dw > 0 and "shrink" or "grow", math.abs(dw))) end
			if math.abs(dh) > tol then table.insert(hints, string.format("%s height by %.3f", dh > 0 and "shrink" or "grow", math.abs(dh))) end
			r.fix = table.concat(hints, "; ")
			r.status = if err <= tol then "OK" else "OFF"
			if err > tol then res.pass = false end
		else
			r.status = "OK"
		end
		if inst and e.color and inst:IsA("GuiObject") then
			local want = hexToColor(e.color)
			local c = inst.BackgroundColor3
			if isImage(inst) and inst.BackgroundTransparency >= 0.99 then c = inst.ImageColor3 end
			if isText(inst) and inst.BackgroundTransparency >= 0.99 then c = inst.TextColor3 end
			local d = math.sqrt(((c.R - want.R) * 255) ^ 2 + ((c.G - want.G) * 255) ^ 2 + ((c.B - want.B) * 255) ^ 2)
			r.color = { want = e.color, got = hex(c), distance = math.floor(d) }
			if d > 20 then r.status = (r.status == "OK" and "COLOR" or r.status .. "+COLOR"); res.pass = false end
		end
		if inst and e.text and isText(inst) and inst.Text ~= e.text then
			r.text = { want = e.text, got = inst.Text }
			r.status = (r.status == "OK" and "TEXT" or r.status .. "+TEXT")
			res.pass = false
		end
		table.insert(res.elements, r)
	end
	return HttpService:JSONEncode(res)
end

-- ---------------------------------------------------------------- verify
function G.verifyTable(opts)
	opts = opts or {}
	local root = opts.root or "StarterGui"
	local vp = workspace.CurrentCamera.ViewportSize
	local dev = deviceInfo()
	local form = opts.form or dev.form
	local touch = (form == "Phone" or form == "Tablet")
	local console = (form == "Console")
	local issues = {}
	local function add(level, check, path, msg)
		if #issues < (opts.max_issues or 250) then
			table.insert(issues, { level = level, check = check, path = path, msg = msg })
		end
	end
	local allowedOverlap = opts.allowed_overlaps or {}  -- { {"*.Badge", "*.Icon"}, ... }
	local function overlapAllowed(a, b)
		for _, pair in allowedOverlap do
			if (glob(a, pair[1]) and glob(b, pair[2])) or (glob(b, pair[1]) and glob(a, pair[2])) then return true end
		end
		return false
	end
	local minText = opts.min_text_px or (if console then 18 elseif touch then 12 else 11)
	local minTarget = opts.min_touch_px or 44

	-- ScreenGui configuration
	for _, sg in screenGuis(root) do
		local p = sg:GetFullName()
		if sg.ZIndexBehavior == Enum.ZIndexBehavior.Global then
			add("WARN", "config", p, "ZIndexBehavior=Global - Sibling is the recommended, predictable mode")
		end
		if sg.ResetOnSpawn and not anyGlob(p, opts.reset_on_spawn_ok) then
			add("WARN", "config", p, "ResetOnSpawn=true - UI is destroyed/recreated on every respawn (state lost); set false unless intended")
		end
		local hasButtons = false
		for _, d in sg:GetDescendants() do if d:IsA("GuiButton") or d:IsA("TextBox") then hasButtons = true break end end
		if hasButtons and sg.ScreenInsets == Enum.ScreenInsets.None then
			add("WARN", "safe-area", p, "ScreenInsets=None with interactive elements - buttons can end up under notches / core UI. Use CoreUISafeInsets")
		end
	end

	local items = collect(root)
	local visible = {}
	for _, o in items do
		if effectivelyVisible(o) then
			local x0, y0, x1, y1 = screenRect(o)
			table.insert(visible, { o = o, r = { x0, y0, x1, y1 }, p = o:GetFullName() })
		end
	end

	local topInset = 0
	do
		local tl = GuiService:GetGuiInset()
		topInset = tl.Y
	end

	for _, it in visible do
		local o, r, p = it.o, it.r, it.p
		local w, h = r[3] - r[1], r[4] - r[2]
		local draws = drawsSomething(o)
		local interactive = o:IsA("GuiButton") or o:IsA("TextBox")
		local scroll = insideScroll(o)

		-- off-screen
		if draws and not scroll and not anyGlob(p, opts.offscreen_ok) and w > 0 and h > 0 then
			local over = math.max(-r[1], -r[2], r[3] - vp.X, r[4] - vp.Y)
			if over > 2 then
				local vis = overlapArea(r, { 0, 0, vp.X, vp.Y }) / (w * h)
				add(if interactive or isText(o) or vis < 0.5 then "FAIL" else "WARN", "off-screen", p,
					string.format("extends %dpx outside the %dx%d viewport (%.0f%% visible)", math.floor(over), vp.X, vp.Y, vis * 100))
			end
		end
		-- zero size
		if draws and (w < 1 or h < 1) then
			add("WARN", "zero-size", p, "visible element has zero width/height on this device")
		end

		-- clipped by ClipsDescendants parent
		local par = o.Parent
		if draws and par and par:IsA("GuiObject") and par.ClipsDescendants and not par:IsA("ScrollingFrame") and not scroll then
			local px0, py0, px1, py1 = screenRect(par)
			if r[1] < px0 - 1 or r[2] < py0 - 1 or r[3] > px1 + 1 or r[4] > py1 + 1 then
				add(if interactive or isText(o) then "FAIL" else "WARN", "clipped", p,
					"partly outside its ClipsDescendants parent - it is cut off")
			end
		end

		-- text
		if isText(o) and o.Text ~= "" and o.TextTransparency < 0.99 then
			local placeholder = (o.Text == "Label" or o.Text == "Button" or o.Text == "TextBox" or o.Text == "Text")
			if placeholder then add("FAIL", "text", p, "default placeholder text '" .. o.Text .. "' left in") end
			if not o.TextFits then
				local lvl = if o.TextTruncate == Enum.TextTruncate.None then "FAIL" else "WARN"
				add(lvl, "text-overflow", p, "text does not fit its box on this device" ..
					(lvl == "WARN" and " (truncated with ...)" or " (cut off)"))
			end
			if o.TextScaled and not o:FindFirstChildWhichIsA("UITextSizeConstraint") then
				add("WARN", "text", p, "TextScaled without UITextSizeConstraint - text size is unbounded across devices")
			end
			local bounds = o.TextBounds
			local lineH = bounds.Y
			local lines = 1
			if o.TextWrapped and o.TextSize > 0 and not o.TextScaled then lines = math.max(1, math.floor(bounds.Y / o.TextSize + 0.5)) end
			local renderedPx = if o.TextScaled then lineH / lines else o.TextSize
			if o.TextScaled and o.TextWrapped then renderedPx = nil end -- can't infer reliably
			if renderedPx and renderedPx > 0 and renderedPx < minText then
				add(if renderedPx < minText * 0.75 then "FAIL" else "WARN", "text-size", p,
					string.format("text renders ~%.0fpx on %s (min %dpx)", renderedPx, dev.name, minText))
			end
			-- contrast
			local bg, src = bgBehind(o)
			if bg then
				local cr = contrast(o.TextColor3, bg)
				local stroke = o:FindFirstChildWhichIsA("UIStroke")
				local strokeOk = stroke and stroke.Enabled and stroke.Transparency < 0.5 and stroke.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
				if cr < 3 and not strokeOk then
					add(if cr < 2 then "FAIL" else "WARN", "contrast", p,
						string.format("text/background contrast %.2f:1 (%s on %s from %s) - aim for >= 4.5:1", cr, hex(o.TextColor3), hex(bg), src))
				elseif cr < 4.5 and not strokeOk then
					add("WARN", "contrast", p, string.format("contrast %.2f:1 below 4.5:1", cr))
				end
			elseif src == "scene" and not o:FindFirstChildWhichIsA("UIStroke") then
				add("WARN", "contrast", p, "text is drawn directly over the 3D scene with no background or UIStroke - unreadable on bright/dark scenes")
			end
		end

		-- images
		if isImage(o) then
			if o.Image == "" and o.BackgroundTransparency >= 0.99 and #o:GetChildren() == 0 then
				add("FAIL", "image", p, "image element has no Image - renders nothing")
			elseif o.Image ~= "" then
				local ok, st = pcall(function() return ContentProvider:GetAssetFetchStatus(o.Image) end)
				if ok and st == Enum.AssetFetchStatus.Failure then
					add("FAIL", "image", p, "image asset failed to load (" .. o.Image .. ") - wrong id, not owned, or moderated")
				elseif ok and st == Enum.AssetFetchStatus.TimedOut then
					add("WARN", "image", p, "image asset timed out: " .. o.Image)
				end
				if o.ScaleType == Enum.ScaleType.Stretch and o.Size.X.Scale > 0 and o.Size.Y.Scale > 0
					and not o:FindFirstChildWhichIsA("UIAspectRatioConstraint") and not o.Parent:FindFirstChildWhichIsA("UIGridLayout")
					and o.SliceCenter == Rect.new(0, 0, 0, 0) then
					add("WARN", "image-stretch", p, "Scale-sized Stretch image without UIAspectRatioConstraint - it distorts on other aspect ratios (use Fit/Crop/Slice or a constraint)")
				end
			end
		end

		-- touch targets
		if interactive and touch and o.Active ~= false then
			if w < minTarget or h < minTarget then
				add(if math.min(w, h) < minTarget * 0.8 then "FAIL" else "WARN", "touch-target", p,
					string.format("button is %dx%d px on %s - minimum %dx%d for fingers", math.floor(w), math.floor(h), dev.name, minTarget, minTarget))
			end
		end
		-- reserved mobile zones (thumbstick lower-left, jump lower-right) and top bar
		if interactive and touch and not anyGlob(p, opts.reserved_zone_ok) then
			local stick = { 0, vp.Y * 0.55, vp.X * 0.35, vp.Y }
			local js = math.min(vp.X, vp.Y) * 0.32
			local jump = { vp.X - js, vp.Y - js, vp.X, vp.Y }
			if overlapArea(r, stick) > 0.25 * w * h then
				add("WARN", "touch-zone", p, "button sits in the thumbstick zone (lower-left) - players will hit it while moving")
			end
			if overlapArea(r, jump) > 0.25 * w * h then
				add("WARN", "touch-zone", p, "button sits where the jump button is (lower-right)")
			end
		end
		if interactive and topInset > 0 and r[2] < topInset - 1 then
			local sg = screenGuiOf(o)
			if sg and sg:IsA("ScreenGui") and sg.IgnoreGuiInset and sg.ScreenInsets ~= Enum.ScreenInsets.TopbarSafeInsets then
				add("WARN", "safe-area", p, "button is under the Roblox top bar area")
			end
		end
		-- console TV-safe
		if interactive and console then
			local m = 0.05
			if r[1] < vp.X * m or r[2] < vp.Y * m or r[3] > vp.X * (1 - m) or r[4] > vp.Y * (1 - m) then
				add("WARN", "tv-safe", p, "interactive element inside the outer 5% of the screen - TVs may crop it")
			end
		end
		-- gamepad
		if interactive and o:IsA("GuiButton") and not o.Selectable then
			add("WARN", "gamepad", p, "button is not Selectable - unreachable with a controller")
		end
		-- responsiveness (top-level containers)
		if par and par:IsA("LayerCollector") and draws then
			local offW = o.Size.X.Scale == 0 and o.Size.X.Offset > vp.X * 0.25
			local offH = o.Size.Y.Scale == 0 and o.Size.Y.Offset > vp.Y * 0.25
			if (offW or offH) and not o:FindFirstChildWhichIsA("UIScale") then
				add("WARN", "responsive", p, string.format("top-level element sized in pixels (%s) - won't adapt to screen size; use Scale + constraints", tostring(o.Size)))
			end
		end
	end

	-- overlaps between text/interactive elements that are not ancestor/descendant
	local cands = {}
	for _, it in visible do
		local o = it.o
		if (isText(o) and o.Text ~= "" and o.TextTransparency < 0.99) or o:IsA("GuiButton") or o:IsA("TextBox") then
			if not insideScroll(o) then table.insert(cands, it) end
		end
	end
	for i = 1, #cands do
		for j = i + 1, #cands do
			local a, b = cands[i], cands[j]
			if not isAncestorPair(a.o, b.o) and screenGuiOf(a.o) == screenGuiOf(b.o) then
				local ov = overlapArea(a.r, b.r)
				if ov > 0 then
					local aa = (a.r[3] - a.r[1]) * (a.r[4] - a.r[2])
					local ba = (b.r[3] - b.r[1]) * (b.r[4] - b.r[2])
					local frac = ov / math.max(1, math.min(aa, ba))
					if frac > 0.08 and not overlapAllowed(a.p, b.p) then
						add(if frac > 0.25 then "FAIL" else "WARN", "overlap", a.p,
							string.format("overlaps %s (%.0f%% of the smaller element)", b.p, frac * 100))
					end
				end
			end
		end
	end

	-- equal-ZIndex overlapping siblings (draw order undefined)
	for _, it in visible do
		local o = it.o
		if drawsSomething(o) and o.Parent then
			for _, s in o.Parent:GetChildren() do
				if s ~= o and s:IsA("GuiObject") and s.ZIndex == o.ZIndex and effectivelyVisible(s) and drawsSomething(s)
					and o:GetFullName() < s:GetFullName() and not o.Parent:FindFirstChildWhichIsA("UIGridStyleLayout") then
					local x0, y0, x1, y1 = screenRect(s)
					if overlapArea(it.r, { x0, y0, x1, y1 }) > 4 then
						add("WARN", "zindex", it.p, "overlaps sibling " .. s.Name .. " with the same ZIndex " .. o.ZIndex .. " - set explicit ZIndex for a defined draw order")
					end
				end
			end
		end
	end

	-- required elements from spec
	for _, need in opts.required or {} do
		local inst = resolve(need)
		if not inst then
			add("FAIL", "missing", need, "required element does not exist")
		elseif not effectivelyVisible(inst) then
			add("FAIL", "missing", need, "required element is hidden on this device/state")
		end
	end

	local fails, warns = 0, 0
	for _, i in issues do
		if i.level == "FAIL" then fails += 1 else warns += 1 end
	end
	return {
		device = dev.name, form = form, viewport = { vp.X, vp.Y }, top_inset = topInset,
		verdict = if fails == 0 then "PASS" else "FAIL", fails = fails, warns = warns, issues = issues,
	}
end

function G.verify(opts)
	if typeof(opts) == "string" then opts = HttpService:JSONDecode(opts) end
	return HttpService:JSONEncode(G.verifyTable(opts))
end

-- ---------------------------------------------------------------- devices
local function genNumber(name)
	local best = 0
	for n in string.gmatch(name, "%d+") do best = math.max(best, tonumber(n)) end
	return best
end

function G.listDevices()
	local svc = sim()
	if not svc then return {} end
	local out = {}
	for _, id in svc:GetDeviceListAsync() do
		local ok, i = pcall(function() return svc:GetDeviceInfoAsync(id) end)
		if ok and i then
			table.insert(out, { id = id, name = i.Name, w = i.Width, h = i.Height,
				form = tostring(i.DeviceForm):gsub("Enum%.DeviceForm%.", "") })
		end
	end
	return out
end

function G.setDevice(o)
	if typeof(o) == "string" then o = HttpService:JSONDecode(o) end
	local svc = sim()
	if not svc then return "StudioDeviceSimulatorService unavailable" end
	local id
	if o.width and o.height then
		local name = o.custom_name or string.format("_Ref_%dx%d", o.width, o.height)
		local exists = false
		for _, d in G.listDevices() do if d.name == name then exists = true id = d.id end end
		if not exists then
			id = svc:CreateDeviceAsync({ Name = name, Width = math.max(o.width, o.height), Height = math.min(o.width, o.height),
				PixelDensity = o.dpi or 96, DeviceForm = Enum.DeviceForm[o.form or "Desktop"] })
		end
	else
		for _, d in G.listDevices() do
			if d.name == o.name or d.id == o.name then id = d.id end
		end
		if not id then return "device not found: " .. tostring(o.name) end
	end
	svc:SetDeviceAsync(id)
	task.wait(0.2)
	if o.orientation then
		-- orientation is only accepted on Phone/Tablet devices, and only after the device is active
		pcall(function() svc:SetOrientationAsync(Enum.ScreenOrientation[o.orientation]) end)
	end
	task.wait(o.wait or 0.4)
	local vp = workspace.CurrentCamera.ViewportSize
	return string.format("device=%s viewport=%dx%d", tostring(id), vp.X, vp.Y)
end

function G.stop()
	local svc = sim()
	if not svc then return "no simulator" end
	pcall(function() svc:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft) end)
	pcall(function() svc:StopSimulationAsync() end)
	task.wait(0.3)
	-- custom devices persist in the user's Studio settings: remove the temporary reference-size ones
	for _, d in G.listDevices() do
		if string.sub(d.name, 1, 5) == "_Ref_" then pcall(function() svc:RemoveDeviceAsync(d.id) end) end
	end
	return "Studio viewport reset to default"
end

function G.pickMatrix()
	local devs = G.listDevices()
	local pick, used = {}, {}
	local function best(filter, score)
		local b, bs = nil, -math.huge
		for _, d in devs do
			if filter(d) and not used[d.id] then
				local s = score(d)
				if s > bs then b, bs = d, s end
			end
		end
		if b then used[b.id] = true table.insert(pick, b) end
	end
	best(function(d) return true end, function(d) return -(d.w * d.h) end)                              -- smallest screen
	best(function(d) return d.form == "Phone" end, function(d) return genNumber(d.name) * 10 + (d.name:find("Pro") and 1 or 0) end)
	best(function(d) return d.form == "Tablet" end, function(d) return genNumber(d.name) end)
	best(function(d) return d.form == "Desktop" end, function(d) return -math.abs(d.w - 1920) end)
	best(function(d) return d.form == "Console" end, function(d) return (d.name:find("Xbox") and 1 or 0) end)
	return pick
end

function G.matrix(opts)
	if typeof(opts) == "string" then opts = HttpService:JSONDecode(opts) end
	opts = opts or {}
	local svc = sim()
	if not svc then return HttpService:JSONEncode({ error = "StudioDeviceSimulatorService unavailable" }) end
	local list = {}
	if opts.devices then
		local all = G.listDevices()
		for _, n in opts.devices do
			for _, d in all do if d.name == n then table.insert(list, d) end end
		end
	else
		list = G.pickMatrix()
	end
	local orientations = opts.orientations or { "LandscapeLeft" }
	local results, totalFail = {}, 0
	for _, d in list do
		local mobile = (d.form == "Phone" or d.form == "Tablet")
		local oris = if mobile then orientations else { "LandscapeLeft" }
		for _, ori in oris do
			local ok, err = pcall(function()
				svc:SetDeviceAsync(d.id)
				task.wait(0.2)
				if mobile then svc:SetOrientationAsync(Enum.ScreenOrientation[ori]) end
			end)
			task.wait(opts.wait or 0.5)
			if not ok then
				totalFail += 1
				table.insert(results, { device = d.name, orientation = ori, verdict = "ERROR", error = tostring(err) })
			else
				local v = G.verifyTable(opts)
				v.orientation = ori
				totalFail += v.fails
				table.insert(results, v)
			end
		end
	end
	G.stop()
	return HttpService:JSONEncode({ verdict = if totalFail == 0 then "PASS" else "FAIL", total_fails = totalFail, results = results,
		note = "Studio viewport reset to default" })
end

return G
]====]

local CoreGui = game:GetService("CoreGui")
local old = CoreGui:FindFirstChild("_GuiTools")
if old then old:Destroy() end
local m = Instance.new("ModuleScript")
m.Name = "_GuiTools"
m.Source = SOURCE
m.Parent = CoreGui
local ok, err = pcall(require, m)
return if ok then "GuiTools installed (CoreGui._GuiTools)" else "GuiTools install FAILED: " .. tostring(err)
