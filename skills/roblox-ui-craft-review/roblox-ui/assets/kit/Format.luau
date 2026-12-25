--!strict
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local Format = {}

-- 950 -> "950", 1250 -> "1.2K", 999999 -> "999K".
-- Truncates, never rounds up: a wallet must not show money the player lacks.
function Format.abbreviate(value: number): string
	if value ~= value then
		return "0"
	end

	local sign = if value < 0 then "-" else ""
	local amount = math.abs(value)
	if amount == math.huge then
		return sign .. "inf"
	end
	if amount < 1000 then
		return sign .. tostring(math.floor(amount))
	end

	local tier = 1
	while amount >= 1000 and tier < #SUFFIXES do
		amount /= 1000
		tier += 1
	end

	local factor = if amount < 100 then 10 else 1
	local truncated = math.floor(amount * factor + 1e-9) / factor
	local digits = if truncated % 1 == 0 then string.format("%d", truncated) else string.format("%.1f", truncated)
	return sign .. digits .. SUFFIXES[tier]
end

-- 1234567 -> "1,234,567"
function Format.commas(value: number): string
	local whole = math.floor(math.abs(value))
	local digits = string.format("%.0f", whole)
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if grouped:sub(1, 1) == "," then
		grouped = grouped:sub(2)
	end
	return (if value < 0 and whole > 0 then "-" else "") .. grouped
end

-- 65 -> "1:05", 3723 -> "1:02:03". Rounds up, so a countdown reads 0:00 only when done.
function Format.clock(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	local hours = total // 3600
	local minutes = total % 3600 // 60
	local rest = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, rest)
	end
	return string.format("%d:%02d", minutes, rest)
end

return Format
