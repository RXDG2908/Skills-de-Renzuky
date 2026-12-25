#!/usr/bin/env node
// slop-lint: static checks for Roblox UI Luau. No dependencies.
//
//   node slop-lint.mjs [--json] [--strict] [--ignore=SL-09,CL-03] <file|dir>...
//
// Exit code: 0 clean, 1 errors (or warnings with --strict), 2 usage problem.
// Rule IDs match references/anti-slop.md. Heuristics only: a clean run does not
// mean the UI is good.

import fs from "node:fs";
import path from "node:path";

const SKIP_DIRS = new Set(["node_modules", ".git", "Packages", "DevPackages", "ServerPackages"]);

const RULES = {
  "SL-01": ["warning", "Purple/blue/pink default gradient. Use a color from the game."],
  "SL-02": ["error", "Emoji or symbol used as an icon. Use an uploaded image or a word."],
  "SL-04": ["warning", "Full-round corner. Only for true circles or a deliberate chip."],
  "SL-05": ["warning", "Many UIStrokes in one file. Give outlines one job."],
  "SL-07": ["warning", "BlurEffect. Prefer an opaque surface and a flat scrim."],
  "SL-09": ["warning", "Many literal colors. Move them into one theme module."],
  "SL-11": ["error", "Placeholder text left in."],
  "SL-12": ["warning", "Untouched default font or color."],
  "SL-13": ["warning", "Too many font families or text sizes."],
  "SL-14": ["warning", "TextScaled without a UITextSizeConstraint in this file."],
  "SL-20": ["warning", "Endlessly repeating tween. Allow at most one idle loop on screen."],
  "SL-22": ["info", "Urgency wording. It must be backed by real data."],
  "SL-23": ["error", "Hardcoded Robux price. Read it with GetProductInfoAsync."],
  "SL-25": ["warning", "Large fixed pixel size. It will not fit a phone without a scaled root or maximum."],
  "SL-32": ["info", "Filler microcopy. Say it in the player's words."],
  "CL-01": ["warning", "MouseButton1Click. Use Activated so touch and gamepad work."],
  "CL-02": ["warning", "Deprecated wait/spawn/delay. Use the task library."],
  "CL-03": ["info", "Per-frame connection. Not for text that only changes on events; disconnect it."],
  "CL-04": ["warning", "Polling loop. React to change signals instead."],
  "CL-06": ["error", "Client sends a price, cost or reward. The server must decide it."],
  "CL-08": ["warning", "RichText with player text and no escaping."],
  "CL-09": ["warning", "ScreenGui created without setting ResetOnSpawn."],
  "CL-10": ["warning", "Very long script. Split it by component or screen."],
  "CL-11": ["warning", "Legacy Tween method. Use TweenService."],
  "CL-12": ["warning", "Instance.new with a parent argument. Set Parent last."],
  "LINT-00": ["warning", "slop-ignore without a reason was ignored."],
};

const UI_HINT = /ScreenGui|TextLabel|TextButton|ImageButton|ImageLabel|UICorner|UIStroke|PlayerGui|BillboardGui|SurfaceGui|ScrollingFrame/;

// Splits source into: code without comments, code with comments and string
// contents blanked, the string literals, and the comments. Line breaks stay.
function lex(source) {
  const noComments = source.split("");
  const bare = source.split("");
  const strings = [];
  const comments = [];
  const length = source.length;
  let i = 0;
  let line = 1;

  const blank = (target, from, to) => {
    for (let k = from; k < to && k < length; k++) {
      if (target[k] !== "\n" && target[k] !== "\r") target[k] = " ";
    }
  };
  const countLines = (from, to) => {
    let count = 0;
    for (let k = from; k < to && k < length; k++) if (source[k] === "\n") count++;
    return count;
  };
  // Level of a long bracket "[=*[" starting at `at`, or -1.
  const longBracket = (at) => {
    if (source[at] !== "[") return -1;
    let j = at + 1;
    while (source[j] === "=") j++;
    return source[j] === "[" ? j - at - 1 : -1;
  };

  while (i < length) {
    const char = source[i];

    if (char === "-" && source[i + 1] === "-") {
      const level = longBracket(i + 2);
      let end;
      if (level >= 0) {
        const close = "]" + "=".repeat(level) + "]";
        const found = source.indexOf(close, i + 4 + level);
        end = found === -1 ? length : found + close.length;
      } else {
        const found = source.indexOf("\n", i);
        end = found === -1 ? length : found;
      }
      comments.push({ text: source.slice(i, end), line });
      blank(noComments, i, end);
      blank(bare, i, end);
      line += countLines(i, end);
      i = end;
      continue;
    }

    if (char === '"' || char === "'" || char === "`") {
      let j = i + 1;
      while (j < length && source[j] !== char && source[j] !== "\n") {
        if (source[j] === "\\") j++;
        j++;
      }
      strings.push({ value: source.slice(i + 1, j), line });
      blank(bare, i + 1, j);
      line += countLines(i, j);
      // Leave an unterminated string's newline for the main loop to count.
      i = source[j] === char ? j + 1 : j;
      continue;
    }

    const level = longBracket(i);
    if (level >= 0) {
      const close = "]" + "=".repeat(level) + "]";
      const bodyStart = i + level + 2;
      const found = source.indexOf(close, bodyStart);
      const bodyEnd = found === -1 ? length : found;
      strings.push({ value: source.slice(bodyStart, bodyEnd), line });
      blank(bare, bodyStart, bodyEnd);
      line += countLines(i, bodyEnd);
      i = found === -1 ? length : found + close.length;
      continue;
    }

    if (char === "\n") line++;
    i++;
  }

  return { noComments: noComments.join(""), bare: bare.join(""), strings, comments };
}

function decodeEscapes(value) {
  return value.replace(/\\u\{([0-9a-fA-F]+)\}/g, (match, hex) => {
    const code = parseInt(hex, 16);
    return code <= 0x10ffff ? String.fromCodePoint(code) : match;
  });
}

// Pictographs plus the symbols commonly used as stand-in icons.
const SYMBOL = /(?![©®™])\p{Extended_Pictographic}|[✓✕★☆▲▶▼◀●]/u;

function isSymbolCode(code) {
  return code <= 0x10ffff && SYMBOL.test(String.fromCodePoint(code));
}

function hue(r, g, b) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const delta = max - min;
  let h = 0;
  if (delta > 0) {
    if (max === r) h = ((g - b) / delta) % 6;
    else if (max === g) h = (b - r) / delta + 2;
    else h = (r - g) / delta + 4;
    h *= 60;
    if (h < 0) h += 360;
  }
  return { h, s: max === 0 ? 0 : delta / max, v: max / 255 };
}

function balancedCall(text, openParen) {
  let depth = 0;
  for (let k = openParen; k < text.length; k++) {
    if (text[k] === "(") depth++;
    else if (text[k] === ")" && --depth === 0) return k + 1;
  }
  return text.length;
}

function lintSource(source, file) {
  const { noComments, bare, strings, comments } = lex(source);
  const codeLines = noComments.split("\n");
  const bareLines = bare.split("\n");
  const findings = [];
  const lineOf = (index) => noComments.slice(0, index).split("\n").length;

  const ignoredFile = new Set();
  const ignoredLines = new Map();
  const report = (rule, line, detail) => {
    if (ignoredFile.has(rule) || ignoredLines.get(line)?.has(rule)) return;
    if (findings.some((f) => f.rule === rule && f.line === line)) return;
    const [severity, message] = RULES[rule];
    findings.push({ file, line, rule, severity, message: detail ? `${message} (${detail})` : message });
  };

  const unreasoned = [];
  for (const comment of comments) {
    const match = comment.text.match(
      /slop-ignore(-file)?[ \t]+((?:(?:SL|CL)-\d{2}[ \t,]*)+)(?::[ \t]*([^\r\n\]]*))?/,
    );
    if (!match) continue;
    if (!match[3] || !match[3].trim()) {
      unreasoned.push(comment.line);
      continue;
    }
    for (const id of match[2].match(/(?:SL|CL)-\d{2}/g)) {
      if (match[1]) {
        ignoredFile.add(id);
        continue;
      }
      for (const line of [comment.line, comment.line + 1]) {
        if (!ignoredLines.has(line)) ignoredLines.set(line, new Set());
        ignoredLines.get(line).add(id);
      }
    }
  }
  for (const line of unreasoned) report("LINT-00", line);

  const isUi = UI_HINT.test(noComments);

  // Line rules.
  for (let index = 0; index < bareLines.length; index++) {
    const line = index + 1;
    const plain = bareLines[index];
    const code = codeLines[index];

    if (/CornerRadius\s*=\s*UDim\.new\(\s*(1|0?\.5)\s*,/.test(plain)) report("SL-04", line);
    if (/(Instance\.new|Create)\(\s*["']BlurEffect["']/.test(code)) report("SL-07", line);
    if (/Enum\.Font\.(SourceSans\w*|Legacy|Arial\w*)\b/.test(plain)) report("SL-12", line, "default font");
    if (/Color3\.fromRGB\(\s*163\s*,\s*162\s*,\s*165\s*\)/.test(plain)) report("SL-12", line, "default grey");
    if (/\bTextScaled\s*=\s*true\b/.test(plain) && !noComments.includes("UITextSizeConstraint")) report("SL-14", line);
    if (/\.MouseButton1Click\b/.test(plain)) report("CL-01", line);
    if (/(?<![.:\w])(?<!function\s)(wait|spawn|delay)\s*\(/.test(plain)) report("CL-02", line);
    if (/\b(RenderStepped|Heartbeat|PreRender|PreSimulation)\s*:\s*Connect\b|BindToRenderStep\s*\(/.test(plain)) report("CL-03", line);
    if (/\bwhile\s+(true\b|task\.wait\s*\(|wait\s*\()/.test(plain)) report("CL-04", line);
    if (/:(FireServer|InvokeServer)\s*\([^)]*(price|cost|reward)/i.test(plain)) report("CL-06", line);
    if (/:Tween(Position|Size|SizeAndPosition)\s*\(/.test(plain)) report("CL-11", line);
    if (/Instance\.new\(\s*["'`][^"'`]*["'`]\s*,/.test(plain)) report("CL-12", line);
    if (/(Instance\.new|Create)\(\s*["']ScreenGui["']/.test(code) && !noComments.includes("ResetOnSpawn")) report("CL-09", line);

    for (const match of plain.matchAll(/UDim2\.(?:fromOffset\(\s*(\d+)\s*,\s*(\d+)|new\(\s*0\s*,\s*(\d+)\s*,\s*0\s*,\s*(\d+))\s*\)/g)) {
      const width = Number(match[1] ?? match[3]);
      const height = Number(match[2] ?? match[4]);
      if (width >= 700 || height >= 500) report("SL-25", line, `${width}x${height}`);
    }

    for (const match of plain.matchAll(/utf8\.char\(\s*(0x[0-9a-fA-F]+|\d+)/g)) {
      if (isSymbolCode(Number(match[1]))) report("SL-02", line, "utf8.char");
    }
  }

  // String rules.
  for (const { value, line } of strings) {
    const text = decodeEscapes(value);
    const code = codeLines[line - 1] ?? "";
    if (/\b(print|warn|error|assert)\s*\(/.test(code)) continue;

    if (SYMBOL.test(text)) report("SL-02", line);
    if (/(R\$|)\s*\d|\d[\d,.]*\s*(R\$||robux\b)/i.test(text)) report("SL-23", line);
    if (/only \d+ left|limited time|hurry|last chance|ends in|offer expires|today only/i.test(text)) report("SL-22", line);
    if (/unlock your|seamless|elevate your|\boops\b|something went wrong|welcome back, adventurer|unleash|supercharge/i.test(text)) report("SL-32", line);
    if (
      /\b(Placeholder)?Text\s*=\s*["'`[]/.test(code) &&
      /^\s*(lorem ipsum.*|text ?label|text ?button|title here|text here|your text here|placeholder( text)?|sample text|label|button|item ?\d+)\s*$/i.test(text)
    ) {
      report("SL-11", line, `"${text}"`);
    }
  }

  // Whole-file rules.
  for (const match of bare.matchAll(/TweenInfo\.new\((?:[^()]|\([^()]*\))*?,\s*-1\s*[,)]/g)) {
    report("SL-20", lineOf(match.index));
  }

  for (const match of bare.matchAll(/ColorSequence\.new\s*\(/g)) {
    const end = balancedCall(bare, match.index + match[0].length - 1);
    const call = noComments.slice(match.index, end);
    const colors = [];
    for (const rgb of call.matchAll(/Color3\.fromRGB\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)/g)) {
      colors.push([Number(rgb[1]), Number(rgb[2]), Number(rgb[3])]);
    }
    for (const hex of call.matchAll(/Color3\.fromHex\(\s*["']#?([0-9a-fA-F]{6})["']/g)) {
      const value = parseInt(hex[1], 16);
      colors.push([(value >> 16) & 255, (value >> 8) & 255, value & 255]);
    }
    if (colors.length < 2) continue;
    const hsv = colors.map(([r, g, b]) => hue(r, g, b));
    const hues = hsv.map((c) => c.h);
    const vivid = hsv.every((c) => c.s > 0.3 && c.v > 0.35);
    const inBand = hues.every((h) => h >= 215 && h <= 335);
    if (vivid && inBand && Math.max(...hues) - Math.min(...hues) >= 20) report("SL-01", lineOf(match.index));
  }

  const strokes = [...noComments.matchAll(/(Instance\.new|Create)\(\s*["']UIStroke["']/g)];
  if (strokes.length > 5) report("SL-05", lineOf(strokes[5].index), `${strokes.length} created`);

  const isThemeFile = /theme|token|palette|colou?rs/i.test(path.basename(file));
  if (isUi && !isThemeFile) {
    const colors = new Map();
    for (const match of noComments.matchAll(/Color3\.(fromRGB|fromHex|new)\([^)]*\)/g)) {
      const key = match[0].replace(/\s+/g, "");
      if (!colors.has(key)) colors.set(key, match.index);
    }
    if (colors.size > 12) report("SL-09", lineOf([...colors.values()][12]), `${colors.size} distinct`);
  }

  const families = new Set();
  for (const match of noComments.matchAll(/Enum\.Font\.(\w+)/g)) {
    families.add(match[1].replace(/(?:Extra|Semi)?(?:Bold|Medium|Light|Black|Italic)+$/, "") || match[1]);
  }
  for (const match of noComments.matchAll(/Font\.fromName\(\s*["'](\w+)["']/g)) families.add(match[1]);
  for (const match of noComments.matchAll(/rbxasset:\/\/fonts\/families\/(\w+)\.json/g)) families.add(match[1]);
  if (families.size > 2) report("SL-13", 1, `families: ${[...families].join(", ")}`);

  const sizes = new Set([...bare.matchAll(/\bTextSize\s*=\s*(\d+)/g)].map((m) => m[1]));
  if (sizes.size > 5) report("SL-13", 1, `text sizes: ${[...sizes].join(", ")}`);

  if (/\bRichText\s*=\s*true\b/.test(bare) && /\.DisplayName\b|FocusLost/.test(bare) && !/escape/i.test(noComments)) {
    const at = bare.search(/\bRichText\s*=\s*true\b/);
    report("CL-08", lineOf(at));
  }

  if (codeLines.length > 600) report("CL-10", 1, `${codeLines.length} lines`);

  return findings.sort((a, b) => a.line - b.line);
}

function collect(target, files) {
  const stat = fs.statSync(target);
  if (stat.isFile()) {
    files.push(target);
    return;
  }
  for (const entry of fs.readdirSync(target, { withFileTypes: true })) {
    if (entry.isDirectory()) {
      if (!SKIP_DIRS.has(entry.name)) collect(path.join(target, entry.name), files);
    } else if (/\.(lua|luau)$/i.test(entry.name)) {
      files.push(path.join(target, entry.name));
    }
  }
}

function main(argv) {
  const targets = [];
  const ignored = new Set();
  let json = false;
  let strict = false;

  for (const arg of argv) {
    if (arg === "--json") json = true;
    else if (arg === "--strict") strict = true;
    else if (arg.startsWith("--ignore=")) arg.slice(9).split(",").forEach((id) => ignored.add(id.trim()));
    else if (arg.startsWith("--")) {
      console.error(`Unknown option: ${arg}`);
      return 2;
    } else targets.push(arg);
  }

  if (targets.length === 0) {
    console.error("Usage: slop-lint [--json] [--strict] [--ignore=SL-09,CL-03] <file|dir>...");
    return 2;
  }

  const files = [];
  for (const target of targets) {
    try {
      collect(target, files);
    } catch (error) {
      console.error(`Cannot read ${target}: ${error.message}`);
      return 2;
    }
  }
  if (files.length === 0) {
    console.error("No .lua or .luau files found.");
    return 2;
  }

  const findings = files
    .flatMap((file) => lintSource(fs.readFileSync(file, "utf8"), file))
    .filter((finding) => !ignored.has(finding.rule));

  const count = (severity) => findings.filter((f) => f.severity === severity).length;
  const errors = count("error");
  const warnings = count("warning");

  if (json) {
    console.log(JSON.stringify({ files: files.length, errors, warnings, notes: count("info"), findings }, null, 2));
  } else {
    for (const f of findings) {
      console.log(`${f.file}:${f.line}  ${f.severity.padEnd(7)}  ${f.rule}  ${f.message}`);
    }
    console.log(`${errors} errors, ${warnings} warnings, ${count("info")} notes in ${files.length} files`);
  }

  return errors > 0 || (strict && warnings > 0) ? 1 : 0;
}

process.exitCode = main(process.argv.slice(2));
