-- Plain-Lua checks for the keyboard: lua tests/keyboard_spec.lua
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local ns = {}
ForeverControllerTweaks = ns
-- A module file as the game loads it: its own addon name and private table; it reads the core's namespace global.
local function loadModule(file) assert(loadfile(here .. "/../../ForeverControllerTweaks_Keyboard/" .. file .. ".lua"))("ForeverControllerTweaks_Keyboard", {}) end
loadModule("Engine")
local K = ns.Keyboard

-- Sectors: the left stick picks one of 8 sets clockwise from north past 0.5; the right stick one of 4 keys past 0.15.
local d = math.sqrt(0.5)
assert(K.SetAt(0, 0.4) == nil and K.SetAt(0, 0.5) == nil, "at or below 0.5 no set")
assert(K.SetAt(0, 1) == 1 and K.SetAt(d, d) == 2 and K.SetAt(1, 0) == 3 and K.SetAt(d, -d) == 4)
assert(K.SetAt(0, -1) == 5 and K.SetAt(-d, -d) == 6 and K.SetAt(-1, 0) == 7 and K.SetAt(-d, d) == 8)
assert(K.SetAt(0.38, 0.92) == 1 and K.SetAt(0.39, 0.92) == 2, "the N/NE border is 22.5°")
assert(K.KeyAt(0, 0.15) == nil and K.KeyAt(0, 0.2) == 1 and K.KeyAt(0.2, 0) == 2 and K.KeyAt(0, -0.2) == 3 and K.KeyAt(-0.2, 0) == 4)
assert(K.KeyAt(0.3, 0.3) == 2 and K.KeyAt(-0.3, 0.31) == 1, "45° borders")
assert(K.KeyAt(0, 0.4, K.KEY_TYPE) == nil and K.KeyAt(0, 0.6, K.KEY_TYPE) == 1, "typing needs past 0.5")

-- Charsets: L2 upper, R2 numbers, both symbols; numeric boxes start on numbers. Exact characters per the spec.
assert(K.Charset() == "lower" and K.Charset(true) == "upper" and K.Charset(false, true) == "numbers" and K.Charset(true, true) == "symbols")
assert(K.Charset(false, false, true) == "numbers")
local function flat(name)
	local out = {}
	for i = 1, 8 do out[i] = table.concat(K.CHARSETS[name][i], " ") end
	return table.concat(out, " | ")
end
assert(flat("lower") == 'a b c d | e f g h | i j k l | m n o p | q r s t | u v w x | y z - " | ! ? , .', flat("lower"))
assert(flat("upper") == "A B C D | E F G H | I J K L | M N O P | Q R S T | U V W X | Y Z _ ' | ! ? ; :", flat("upper"))
assert(flat("numbers") == "1 2 3 4 | 5 6 7 8 | 9 0 < > | @ & $ % | / ( \\ ) | + * = ~ | {rt1} {rt2} {rt3} {rt4} | {rt5} {rt6} {rt7} {rt8}", flat("numbers"))
assert(flat("symbols") == "/s /p /i /g | /y /w /e /r | /raid /rw %t /ready | ^ # € £ | ½ [ | ] | § { ¿ } | {rt1} {rt2} {rt3} {rt4} | {rt5} {rt6} {rt7} {rt8}", flat("symbols"))
assert(K.CHARSETS.lower.title == "abc" and K.CHARSETS.upper.title == "ABC" and K.CHARSETS.numbers.title == "123" and K.CHARSETS.symbols.title == "#+=")
assert(K.InsertText("|") == "||" and K.InsertText("/p") == "/p " and K.InsertText("/ready") == "/readycheck " and K.InsertText("/") == "/")
assert(K.InsertText("%t") == "%t" and K.InsertText("{rt3}") == "{rt3}" and K.Marker("{rt3}") == 3 and not K.Marker("a"))
assert(K.FACE_KEY.FT == 1 and K.FACE_KEY.FR == 2 and K.FACE_KEY.FB == 3 and K.FACE_KEY.FL == 4)

-- Editing: UTF-8 safe, markers and || as one unit.
local text, cur = K.Insert("", 0, "h")
text, cur = K.Insert(text, cur, "é")
text, cur = K.Insert(text, cur, "{rt1}")
text, cur = K.Insert(text, cur, "||")
assert(text == "hé{rt1}||" and cur == #text)
text, cur = K.Erase(text, cur)
assert(text == "hé{rt1}" and cur == #text, "|| erases as one")
text, cur = K.Erase(text, cur)
assert(text == "hé" and cur == 3, "a marker erases as one")
text, cur = K.Erase(text, cur)
assert(text == "h" and cur == 1, "é erases as one character (2 bytes)")
text, cur = K.Erase(K.Erase("", 0))
assert(text == "" and cur == 0, "erase at the start does nothing")
text = "a€{rt2}b"
assert(K.Left(text, #text) == #text - 1 and K.Left(text, #text - 1) == 4 and K.Left(text, 4) == 1 and K.Left(text, 1) == 0 and K.Left(text, 0) == 0)
assert(K.Right(text, 0) == 1 and K.Right(text, 1) == 4 and K.Right(text, 4) == 9 and K.Right(text, 9) == 10 and K.Right(text, 10) == 10)
text, cur = K.Erase("a€b", 4)
assert(text == "ab" and cur == 1, "erase mid-text at the cursor")
assert(K.CharToByte("a€b", 2) == 4 and K.CharToByte("a€b", 0) == 0 and K.CharToByte("a€b", 9) == 5)

-- The word under the cursor.
assert(K.WordAt("need a heal", 11) == "heal" and select(2, K.WordAt("need a heal", 11)) == 8)
assert(K.WordAt("don't go", 3) == "don't" and K.WordAt("hi ", 3) == nil and K.WordAt("", 0) == nil)
assert(K.WordAt("x 12ab", 6) == "ab", "a word starts with a letter")
assert(K.WordAt("über", 5) == "über" and select(2, K.WordAt("über", 5)) == 1 and K.WordAt("la straße", 10) == "straße", "a UTF-8 letter is part of the word")
local utf = {}
K.Learn(utf, "über die straße")
assert(utf["über"] == 1 and utf["straße"] == 1 and utf.ber == nil and utf.stra == nil, "whole UTF-8 words are learned")

-- Suggestions: ranking, case, autocorrect, cap, normalise.
local dict = {}
K.Seed(dict)
assert(dict.heal == 1 and dict.the == 1 and not dict.a, "seeded from our own base list, 2+ letters")
K.Learn(dict, "Healer healer heals")
local r = K.Rank(dict, "heal")
assert(r[1].word == "heal" and r[2].word == "heals" and r[3].word == "healer", "exact first, then by edits and weight: " .. r[1].word .. " " .. r[2].word)
assert(#r <= 8)
r = K.Rank(dict, "Heal")
assert(r[1].word == "Heal" and r[3].word == "Healer", "case follows the typed word")
r = K.Rank(dict, "wya")
assert(r[1].word == "way" and K.Correction(dict, "wya", r) == 1, "wya: way, pre-focused as a correction")
assert(not K.Correction(dict, "heal", K.Rank(dict, "heal")), "a known word is no correction")
local ticks = 0
K.Rank(dict, "he", function() ticks = ticks + 1 end)
assert(ticks > 0, "the ranking calls tick so it can yield")
local small = { aa = 5, bb = 1, cc = 3, dd = 1 }
K.Cap(small, 2)
assert(small.aa and small.cc and not small.bb and not small.dd, "the cap drops the lowest weights")
local norm = { x = 10, y = 3, z = 99 }
K.Normalize(norm)
assert(norm.y == 1 and norm.x == 2 and norm.z == 3, "normalised to ranks")
local big = {}
for i = 1, K.CAP + 5 do big["w" .. i] = i end
K.Learn(big, "hello")
local count = 0
for _ in pairs(big) do count = count + 1 end
assert(count == K.CAP and big["w" .. (K.CAP + 5)], "learning keeps the cap: " .. count)

-- Learning: a link or a colour code teaches nothing; one line adds at most LEARN_NEW new words, none too long; known
-- words still count up.
local learned = { hello = 1 }
K.Learn(learned, "|cff00ff00green|r words |Hitem:1|h[Sword]|h")
assert(not learned.green and not learned.words and not learned.sword, "a line with | teaches nothing")
K.Learn(learned, "hello " .. ("abcdefghijklmnopqrstuvwxyz"):sub(1, K.LEARN_LONG + 1) .. " one two three four five six seven eight nine ten")
local fresh = 0
for word in pairs(learned) do if word ~= "hello" then fresh = fresh + 1 end end
assert(learned.hello == 2 and fresh == K.LEARN_NEW and learned.one and learned.eight and not learned.nine, "known words count, at most " .. K.LEARN_NEW .. " new: " .. fresh)
assert(not learned[("abcdefghijklmnopqrstuvwxyz"):sub(1, K.LEARN_LONG + 1)], "a word past LEARN_LONG letters is not learned")
K.Learn(learned, nil)
assert(learned.hello == 2, "nothing to learn from no line")

-- Placement: from the edit box toward the screen centre. The disc's centre lies on the E->C line, the first point
-- where disc, tab and modifier row clear the chat frame (12 gap); the tab on the side the line heads to; clamped;
-- over the crossbar or unit frame it slides on; no room: the lower centre.
local W, H = 1365.33, 768
local crossbar, player = { 380, 0, 985, 110 }, { 1100, 650, 1350, 750 }
local avoid = { crossbar, player }
local function check(name, box, chat, wantDir, opts)
	opts = opts or {}
	local l, b, sc, where, mir, x, y = K.Place(box, chat, opts.avoid or avoid, W, H, opts.k or 1)
	assert(l >= 8 - 1e-9 and b >= 8 - 1e-9 and l + K.BLOCK_W * sc <= W - 8 + 1e-9 and b + K.BLOCK_H * sc <= H - 8 + 1e-9, name .. ": on screen")
	local r = K.DISC_R * sc
	assert(not K.CircleHits(x, y, r + 11, chat), name .. ": the disc clears the chat frame")
	local tab = mir and { l, y - 120 * sc, l + 358 * sc, y + 120 * sc } or { l + 316 * sc, y - 120 * sc, l + K.BLOCK_W * sc, y + 120 * sc }
	assert(not K.Overlaps(tab, chat), name .. ": the tab clears the chat frame")
	local ex, ey = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
	local cx, cy = W / 2 - ex, H / 2 - ey
	if opts.onLine ~= false then
		local len = math.sqrt(cx * cx + cy * cy)
		local off = math.abs((x - ex) * cy - (y - ey) * cx) / len
		assert(off < 1, name .. ": on the E->C line, off by " .. off)
		assert((x - ex) * cx + (y - ey) * cy > 0, name .. ": toward the centre")
	end
	if wantDir then
		assert((x > ex) == (wantDir[1] > 0) or wantDir[1] == 0, name .. ": horizontal direction")
		assert((y > ey) == (wantDir[2] > 0), name .. ": vertical direction")
		if wantDir[1] == 0 then assert(math.abs(x - ex) < 8, name .. ": straight up") end
	end
	for _, rr in ipairs(opts.clearOf or {}) do assert(not K.CircleHits(x, y, r, rr), name .. ": the disc clears the crossbar / unit frame") end
	return l, b, sc, where, mir, x, y
end
-- Corners: box at the chat's foot, the chat 410 x 230 above it.
local function chatAt(left, bottom) return { left, bottom, left + 410, bottom + 32 }, { left, bottom, left + 410, bottom + 230 } end
local box, chat = chatAt(17, 130)
local _, _, _, where, mir = check("bottom-left", box, chat, { 1, 1 }, { clearOf = { crossbar } })
assert(where == "line" and not mir, "bottom-left: tab on the right, away from the chat")
box, chat = chatAt(17, 530)
check("top-left (the user's)", box, chat, { 1, -1 })
box, chat = chatAt(938, 130)
_, _, _, _, mir = check("bottom-right", box, chat, { -1, 1 })
assert(mir, "bottom-right: tab on the left, away from the chat")
box, chat = chatAt(938, 470)
check("top-right", box, chat, { -1, -1 })
box, chat = { 480, 120, 880, 152 }, { 480, 120, 880, 330 }
check("bottom-centre", box, chat, { 0, 1 })
-- The quick message editor: its dialog (top centre, 540 x 100) is the area kept clear, so the disc, the tab and the
-- modifier row all sit below it.
box, chat = { W / 2 - 240, H - 114, W / 2 + 240, H - 90 }, { W / 2 - 270, H - 148, W / 2 + 270, H - 48 }
local _, _, qs, _, _, _, qy = check("the quick message dialog", box, chat, { 0, -1 })
assert(qy + K.DISC_Y * qs <= chat[2] - 12 + 1e-9, "the quick message dialog: the modifier row sits under it")
box, chat = { 17, 120, 560, 152 }, { 17, 120, 560, 640 }
_, _, _, where = check("a large chat frame", box, chat, { 1, 1 })
assert(where == "line", "a large chat frame: still on the line, past the centre")
-- The crossbar in the way: it slides on along the line.
box, chat = { 480, 112, 880, 144 }, { 480, 112, 880, 200 }
local unit = { 300, 210, 1060, 290 }
local _, _, _, _, _, _, slid = check("past a frame in the way", box, chat, { 0, 1 }, { avoid = { crossbar, unit }, clearOf = { unit } })
local _, _, _, _, _, _, first = K.Place(box, chat, { crossbar }, W, H, 1)
assert(slid > first, "it slid further along the line")
-- No room anywhere: the lower centre, above the crossbar.
local l, b, sc, where2 = K.Place({ 8, 300, W - 8, 332 }, { 8, 8, W - 8, H - 8 }, avoid, W, H, 1)
assert(where2 == "centre" and math.abs(l + K.BLOCK_W / 2 - W / 2) < 1e-6 and b == crossbar[4] + 16, "no room: lower centre above the crossbar")
box, chat = chatAt(17, 530)
local _, _, s1 = K.Place(box, chat, avoid, W, H, 1.5)
local _, _, s2 = K.Place(box, chat, avoid, W, H, 2)
assert(s1 == 1.5 and math.abs(s2 - (H - 16) / K.BLOCK_H) < 1e-9, "scale kept when it fits, else fit to the height")
local p = K.Leader({ 0, 0, 10 }, -50, -50)
assert(#p == 24 and math.abs(p[1][1] + 7.0710678) < 1e-6 and math.abs(p[1][2] + 7.0710678) < 1e-6 and p[24][1] == -50 and p[24][2] == -50, "the leader leaves the rim facing the box")

-- Settings: defaults fill in; an older save's custom buttons and position pin are dropped (default buttons, Auto).
local saved = K.Settings({ buttons = { send = "PAD1" }, position = "custom", x = 40, y = -20 })
assert(saved.enabled and saved.open == "controller" and saved.scale == 1 and saved.suggestions and saved.layout == "ring")
assert(saved.buttons == nil and saved.position == nil and saved.x == nil and saved.y == nil and next(saved.dictionary), "custom buttons and pin dropped")
assert(K.ActionOf(K.BUTTONS, "PAD1") == "space" and K.ActionOf(K.BUTTONS, "PAD4") == "close", "the default buttons")

print("keyboard_spec: engine ok")

-- View: a small frame stub. Every widget method is a no-op unless listed; input-setting calls are recorded.
local now, combat, focus, inputCalls, sounds = 100, false, nil, {}, 0
local Obj = {}
Obj.__index = function(_, name) return rawget(Obj, name) or (name:match("^%u") and function() end or nil) end
local function new(kind, parent) return setmetatable({ kind = kind, parent = parent, shown = true, scripts = {} }, Obj) end
function Obj:Show() if not self.shown then self.shown = true if self.scripts.OnShow then self.scripts.OnShow(self) end end end
function Obj:Hide() if self.shown then self.shown = false if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function Obj:SetShown(on) if on then self:Show() else self:Hide() end end
function Obj:IsShown() return self.shown end
function Obj:IsVisible() return self.shown end
function Obj:SetScript(name, fn) self.scripts[name] = fn end
function Obj:GetScript(name) return self.scripts[name] end
function Obj:CreateTexture() return new("Texture", self) end
function Obj:CreateFontString() return new("FontString", self) end
function Obj:CreateLine() return new("Line", self) end
function Obj:SetText(t) self.text = t end
function Obj:GetText() return self.text end
function Obj:GetStringWidth() return 8 * #(self.text or "") end
function Obj:GetWidth() return 1365 end
function Obj:GetHeight() return 768 end
function Obj:GetEffectiveScale() return 1 end
function Obj:SetAlpha(a) self.alpha = a end
function Obj:GetAlpha() return self.alpha or 1 end
function Obj:SetCode(code) self.code = code end
for _, name in ipairs({ "EnableGamePadButton", "EnableGamePadStick", "SetPropagateKeyboardInput", "EnableKeyboard" }) do
	Obj[name] = function(self, on) inputCalls[#inputCalls + 1] = { self, name, on, combat } end
end
unpack = unpack or table.unpack
UIParent = new("Frame")
local made = {}
function CreateFrame(kind, _, parent)
	local f = new(kind, parent)
	made[#made + 1] = f
	return f
end
function GetTime() return now end
function InCombatLockdown() return combat end
function GetCurrentKeyBoardFocus() return focus end
function PlaySound() sounds = sounds + 1 end
function GetCVar(name) return name == "chatStyle" and "im" or nil end
function debugprofilestop() return now * 1000 end
function IsSecureCmd(cmd) return cmd:lower() == "/cast" or cmd:lower() == "/target" end
function UnitAffectingCombat() return combat end
function IsInInstance() return false, "none" end
function GetZoneText() return "Westfall" end
SOUNDKIT = { GAMEPAD_RADIAL_MENU_OPEN = 1, GAMEPAD_RADIAL_MENU_CLOSE = 2, GAMEPAD_RADIAL_MENU_HIGHLIGHT = 3 }
local escapes, enters = 0, 0
function ExecuteFrameScript(edit, script)
	if script == "OnEnterPressed" then enters = enters + 1 edit.text, focus = "", nil end
	if script == "OnEscapePressed" then escapes = escapes + 1 focus = nil end
end

-- A chat-like EditBox: text, a byte cursor, Insert at it, the UTF-8 cursor read the client way.
local function newBox()
	local edit = new("EditBox")
	edit.text, edit.cursor = "", 0
	function edit:IsObjectType(t) return t == "EditBox" end
	function edit:GetText() return self.text end
	function edit:SetText(t) self.text, self.cursor = t, #t end
	function edit:SetCursorPosition(c) self.cursor = c end
	function edit:Insert(t) self.text, self.cursor = self.text:sub(1, self.cursor) .. t .. self.text:sub(self.cursor + 1), self.cursor + #t end
	function edit:GetUTF8CursorPosition() local n = 0 for _ in self.text:sub(1, self.cursor):gmatch("[^\128-\191]") do n = n + 1 end return n end
	function edit:GetRect() return 17, 60, 410, 32 end
	return edit
end

local handlers = {}
ns.On = function(event, fn) handlers[event] = handlers[event] or {} table.insert(handlers[event], fn) end
local function fire(event, ...) for _, fn in ipairs(handlers[event] or {}) do fn(...) end end
ns.Active = function() return true end
ns.db = { keyboard = { open = "always" } }
-- The pad as Remap and the game see it: outputs is Remap.Outputs() (nil = native), held what IsKeyDown reads.
local outputs, held = nil, {}
assert(loadfile(here .. "/../Layout.lua"))("ForeverControllerTweaks", ns)
ns.Remap = { Outputs = function() return outputs end }
function IsKeyDown(key) return held[key] or false end
ns.UI = { ART = "", L = {}, CODE = { PAD1 = "FB", PAD2 = "FR", PAD3 = "FL", PAD4 = "FT" }, Glyph = function(parent) return new("Frame", parent) end }
for _, file in ipairs({ "Phrases", "Context", "Suggest", "View" }) do loadModule(file) end
local V = K.View

-- Loaded in combat (a /reload): nothing is created until combat ends.
combat = true
fire("PLAYER_LOGIN")
assert(not V.Frame() and #inputCalls == 0, "in combat the keyboard waits")
combat = false
fire("PLAYER_REGEN_ENABLED")
local frame = V.Frame()
assert(frame and not frame:IsShown(), "built after combat, hidden")
local mine = {}
for _, c in ipairs(inputCalls) do if c[1] == frame then mine[c[2]] = c[3] end assert(not c[4], "no input call in combat") end
assert(mine.EnableGamePadButton == true and mine.EnableGamePadStick == true and mine.SetPropagateKeyboardInput == false, "the pad is taken only by the shown frame")
local created = #inputCalls

-- Focus opens it; typing goes through the box's own methods.
local edit = newBox()
focus = edit
V.Observe()
assert(frame:IsShown() and V.Box() == edit and sounds == 1, "a valid focus opens the keyboard")

-- Both layouts, switched live: Ring shows every key with its letter; Compact shows each set as its range alone, and
-- the set the stick picks with its letters.
local lower = K.CHARSETS.lower
local function lettered(i)
	for j, key in ipairs(frame.sets[i].keys) do
		local value = lower[i][j]
		local shows = K.Marker(value) and key.icon:IsShown() or key.label:IsShown() and key.label:GetText() == value
		if not (key:IsShown() and shows) then return false end
	end
	return true
end
for i in ipairs(frame.sets) do assert(lettered(i) and frame.sets[i].range:GetText() == "", "ring: set " .. i .. " shows its letters") end
ns.db.keyboard.layout = "compact"
V.Place()
for i, cluster in ipairs(frame.sets) do
	local hidden = true
	for _, key in ipairs(cluster.keys) do hidden = hidden and not key:IsShown() end
	assert(hidden and cluster.range:GetText() == lower[i][1] .. "–" .. lower[i][4], "compact: set " .. i .. " shows only its range")
end
V.Stick("Left", 0, 1)
assert(lettered(1) and frame.sets[1].range:GetText() == "" and not frame.sets[2].keys[1]:IsShown(), "compact: the picked set shows its letters")
V.Stick("Left", 0, 0)
ns.db.keyboard.layout = "ring"
V.Place()
for i in ipairs(frame.sets) do assert(lettered(i), "back to ring: set " .. i .. " shows its letters") end
V.Press("PAD1")
assert(edit.text == " ", "Space")
V.Stick("Left", 0, 1)
assert(V.State().set == 1, "the left stick picks set 1")
V.Press("PAD4")
assert(edit.text == " a", "FT types the top key: " .. edit.text)
V.Stick("Right", 0.6, 0)
assert(edit.text == " ab" and V.State().key == 2, "a right flick types once")
V.Stick("Right", 0.7, 0)
assert(edit.text == " ab", "and not again until it re-arms")
V.Stick("Right", 0.2, 0)
V.Stick("Right", 0.6, 0)
assert(edit.text == " abb", "re-armed")
V.Stick("Left", 0, 0)
assert(frame.mods.shift.glyph.code == "PADLTRIGGER" and frame.mods.symbols.glyph.code == "PADRTRIGGER", "the modifier row draws L2 Shift and R2 Symbols")
V.Press("PADLSHOULDER")
assert(V.State().charset == "lower", "native: L1 does nothing")
held.PADLTRIGGER = true
V.Press("PADLTRIGGER")
assert(V.State().charset == "upper", "native: L2 held: upper")
held.PADRTRIGGER = true
V.Press("PADRTRIGGER")
assert(V.State().charset == "symbols", "native: L2 + R2: symbols")
held.PADLTRIGGER = nil
V.Release("PADLTRIGGER")
assert(V.State().charset == "numbers", "native: R2 alone: numbers")
V.Stick("Left", -1, 0)
V.Press("PAD4")
assert(edit.text == " abb{rt1}", "set 7 of numbers: a marker")
held.PADRTRIGGER = nil
V.Release("PADRTRIGGER")
assert(V.State().charset == "lower", "native: all up")
V.Stick("Left", 0, 0)
V.Press("PAD3")
assert(edit.text == " abb", "Erase takes the marker as one")
V.Release("PAD3")
V.Press("PADDLEFT")
V.Release("PADDLEFT")
assert(edit.cursor == 3, "cursor left")
V.Press("PADDRIGHT")
V.Release("PADDRIGHT")
assert(edit.cursor == 4, "cursor right")

-- Our config applied, moving all four: the physical button counts, not the key it sends.
outputs = { L1 = "PADLTRIGGER", L2 = "PADLSHOULDER", R2 = "PADRSHOULDER", R1 = "PADRTRIGGER" }
held.PADLSHOULDER = true
V.Press("PADLSHOULDER")
assert(V.State().charset == "upper", "ours: physical L2 (sent as PADLSHOULDER) is Shift")
held.PADRSHOULDER = true
V.Press("PADRSHOULDER")
assert(V.State().charset == "symbols", "ours: physical R2 (sent as PADRSHOULDER) is Symbols")
held.PADLSHOULDER, held.PADRSHOULDER = nil, nil
V.Release("PADLSHOULDER")
V.Release("PADRSHOULDER")
assert(V.State().charset == "lower", "ours: both up")
V.Press("PADLTRIGGER")
assert(V.State().charset == "lower", "ours: physical L1 (sent as PADLTRIGGER) does nothing")
V.Release("PADLTRIGGER")
edit.text, edit.cursor = " abb th", 7
V.Tick()
local rows = 0
local suggestApply = K.Suggest.Apply
K.Suggest.Apply = function(...) rows = rows + 1 return suggestApply(...) end
V.Press("PADRTRIGGER")
K.Suggest.Apply = suggestApply
V.Release("PADRTRIGGER")
assert(rows == 1 and V.State().charset == "lower", "ours: physical R1 (sent as PADRTRIGGER) inserts, no modifier")
edit.text, edit.cursor = " abb", 4

-- The remap changes between the down and the up: the down key's up still lets go.
held.PADLSHOULDER = true
V.Press("PADLSHOULDER")
assert(V.State().charset == "upper", "ours: Shift down")
outputs = nil
held.PADLSHOULDER = nil
V.Release("PADLSHOULDER")
assert(V.State().charset == "lower", "native now: the up of the down key releases Shift")

-- A lost up: IsKeyDown reads the down key up, so the next tick lets go.
outputs = { L1 = "PADLTRIGGER", L2 = "PADLSHOULDER", R2 = "PADRSHOULDER", R1 = "PADRTRIGGER" }
held.PADRSHOULDER = true
V.Press("PADRSHOULDER")
assert(V.State().charset == "numbers", "ours: Symbols down")
V.Tick()
assert(V.State().charset == "numbers", "still held: the tick keeps it")
held.PADRSHOULDER = nil
V.Tick()
assert(V.State().charset == "lower", "a lost up: released on the next tick")
outputs = nil

-- Send: a secure command stays; a box that is not chat keeps its text, and nothing of it runs or is learned.
edit.text, edit.cursor = "/cast Fireball", 14
V.Press("PAD2")
assert(enters == 0 and edit.text == "/cast Fireball", "a secure command is not sent")
edit.text, edit.cursor = "zorbly greetings", 16
V.Press("PAD2")
assert(enters == 0 and edit.text == "zorbly greetings" and ns.db.keyboard.dictionary.zorbly == nil, "a box that is not chat: its Enter never runs in our call (it ends the focus); only sent chat teaches words")
V.Observe()
assert(not frame:IsShown() and V.Box() == nil and focus == edit, "the keyboard closes; the box keeps the focus")
focus = nil
V.Observe()

-- Combat: opening, typing and closing change no input settings.
combat = true
focus = edit
V.Observe()
assert(frame:IsShown(), "opens in combat")
V.Press("PAD1")
V.Press("PAD4")
assert(escapes == 0 and not frame:IsShown() and focus == edit, "Close hides; the box's Escape never runs in our call")
focus = nil
V.Observe()
assert(#inputCalls == created, "no input-setting call after creation")
combat = false

-- With the controller: no open after a mouse or key input; a valid box that loses validity closes it.
ns.db.keyboard.open = "controller"
focus = newBox()
V.Observe()
assert(not frame:IsShown(), "controller mode needs a pad press first")
local tracker
for _, f in ipairs(made) do if f.scripts.OnEvent then tracker = f end end
tracker.scripts.OnEvent(tracker, "GLOBAL_MOUSE_DOWN")
V.Observe()
assert(not frame:IsShown(), "a tap without the Touch module: still closed")
ns.Touch = { Config = function() return { enabled = true, show = "never" } end }
V.Observe()
assert(not frame:IsShown(), "a tap with the touch bars set to never: still closed")
ns.Touch.Config = function() return { enabled = true, show = "gamepad" } end
V.Observe()
assert(frame:IsShown(), "a tap (a mouse click on Steam Link) with the touch bars on opens it")
ns.Touch = nil
ns.db.keyboard.open = "always"
V.Observe()
assert(frame:IsShown())
function focus:IsPassword() return true end
V.Observe()
assert(not frame:IsShown(), "a password box closes it")
ns.Active = function() return false end
function focus:IsPassword() return false end
V.Observe()
assert(not frame:IsShown(), "never with the Gamepad UI off")
local observer
for _, f in ipairs(made) do if f.scripts.OnUpdate == V.Observe then observer = f end end
fire("FCT_ACTIVE_CHANGED")
assert(observer and not observer:IsShown(), "Gamepad UI off: the per-frame observer sleeps")
ns.Active = function() return true end
fire("FCT_ACTIVE_CHANGED")
assert(observer:IsShown(), "and wakes when it is on again")
ns.db.keyboard.enabled = false
V.Wake()
assert(not observer:IsShown(), "the keyboard turned off: asleep")
ns.db.keyboard.enabled = true
V.Wake()
assert(observer:IsShown())
local repairs, settingsOf = 0, K.Settings
K.Settings = function(saved) repairs = repairs + 1 return settingsOf(saved) end
for _ = 1, 5 do V.Observe() end
assert(repairs == 0, "the settings are not repaired every frame")
ns.db.keyboard = { open = "always" }
V.Observe()
V.Observe()
assert(repairs == 1 and type(ns.db.keyboard.dictionary) == "table", "a replaced table is repaired once")
K.Settings = settingsOf

-- Quest phrases come from the super-tracked quest only.
local tracked
C_SuperTrack = { GetSuperTrackedQuestID = function() return tracked end }
C_QuestLog = { GetQuestIDForQuestWatchIndex = function() return 77 end }
function GetQuestLink(id) return "[Quest " .. id .. "]" end
function IsInGroup() return false end
function IsInRaid() return false end
function IsResting() return false end
focus = newBox()
function focus:GetAttribute(key) return key == "chatType" and "SAY" or nil end
V.Observe()
assert(frame:IsShown())
local function questRows()
	local n = 0
	for _, p in ipairs(V.State().suggestions) do if p.text:find("[Quest", 1, true) then n = n + 1 end end
	return n
end
V.Tick()
assert(questRows() == 0, "a watched but not super-tracked quest gives no quest phrases")
tracked = 42
fire("SUPER_TRACKING_CHANGED")
V.Tick()
assert(questRows() == 2, "the super-tracked quest gives two lines: " .. questRows())
-- Our own box (the quick message editor): Send and Close call its own functions; no Enter runs, nothing is learned.
local ours, got = newBox(), {}
ours[V.OWN .. "Save"] = function(text) got.save = text end
ours[V.OWN .. "Cancel"] = function(text) got.cancel = text end
focus = ours
V.Observe()
assert(frame:IsShown() and V.Box() == ours)
ours.text, ours.cursor = "zappy line", 10
local entersBefore = enters
V.Press("PAD2")
assert(got.save == "zappy line" and enters == entersBefore and not ns.db.keyboard.dictionary.zappy and not frame:IsShown(), "Send saves our box")
V.Observe()
V.Press("PAD4")
assert(got.cancel == "zappy line" and escapes == 0 and not frame:IsShown(), "Close cancels it")
focus = nil
V.Observe()

-- Closed with the right stick still out (typed, not re-armed): reopened, the first flick types.
local flick = newBox()
focus = flick
V.Observe()
V.Stick("Left", 0, 1)
V.Stick("Right", 0.6, 0)
assert(flick.text == "b", flick.text)
V.Stick("Left", 0, 0)
V.Press("PAD4")
assert(not frame:IsShown())
focus = nil
V.Observe()
focus = flick
V.Observe()
V.Stick("Left", 0, 1)
V.Stick("Right", 0.6, 0)
assert(flick.text == "bb", "the stick re-arms on open: " .. flick.text)
V.Stick("Right", 0, 0)
V.Stick("Left", 0, 0)

-- Per frame: a box whose text, cursor, situation and channel are unchanged is not scanned or ranked again.
V.Tick()
V.Tick()
local scans, toByte = 0, K.CharToByte
K.CharToByte = function(...) scans = scans + 1 return toByte(...) end
for _ = 1, 3 do V.Tick() end
assert(scans == 0, "unchanged: no scan per frame, " .. scans)
flick.cursor = 1
V.Tick()
assert(scans > 0, "the cursor moved: read again")
flick.cursor = 2
V.Tick()
scans = 0
flick.text = "ab"
V.Tick()
assert(scans > 0, "the same length, other text: read again")
K.CharToByte = toByte
focus = nil
V.Observe()

-- A blocked action right after the keyboard typed in a box: the box is denied (saved when the blocked call is its
-- own), the keyboard closes and says why.
local notes = {}
ns.log = function(msg) notes[#notes + 1] = msg end
local blocked = newBox()
function blocked:GetName() return "SomeAddonBox" end
focus = blocked
V.Observe()
V.Type("x")
fire("ADDON_ACTION_BLOCKED", "OtherAddon", "SomeAddonBox:SetText()")
V.Observe()
assert(frame:IsShown() and #notes == 0, "another addon's block is not ours")
fire("ADDON_ACTION_BLOCKED", "ForeverControllerTweaks_Keyboard", "SomeAddonBox:SetText()")
V.Observe()
assert(not frame:IsShown() and notes[1] == K.T.DENIED and ns.db.keyboard.blocked[1] == "someaddonbox", "blocked: denied, saved and said")
focus = nil
V.Observe()

-- A secret text (issecretvalue) is never read: such a box doesn't open it, and one that turns secret reads as empty.
local SECRET = {}
issecretvalue = function(value) return value == SECRET end
local hidden = newBox()
function hidden:GetText() return SECRET end
focus = hidden
V.Observe()
assert(not frame:IsShown() and not V.Valid(hidden), "a secret text: not opened")
local turning = newBox()
focus = turning
V.Observe()
assert(frame:IsShown())
function turning:GetText() return SECRET end
V.Tick()
assert(#V.State().suggestions >= 0, "read as empty, no error")
V.Observe()
assert(not frame:IsShown(), "and the next frame closes it")
issecretvalue = nil
focus = nil
V.Observe()
print("keyboard_spec: view ok")
