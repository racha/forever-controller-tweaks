-- Stubbed WoW check of the face router: lua tests/face_spec.lua
-- Runs Face.lua's real restricted snippets (router OnClick wrap, _onstate-face, apply) in a fake secure
-- environment: bindings set and cleared per state, layer pick per modifier, override-bar fallback, catalog entries
-- per kind and per character, combat start, pad free, debug gating.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."
local unpack = unpack or table.unpack

local W = { combat = false, conds = {}, held = {}, bindings = {}, cvars = { GamepadStanceBarOverride = "1", GamepadPossessBarOverride = "1", GamepadSwapTargetModifiers = "0" } }

local function compile(body, env)
	if setfenv then
		local fn = assert(loadstring(body))
		return setfenv(fn, env)
	end
	return assert(load(body, "snippet", "t", env))
end
local function newtable(...) return { ... } end
local function renv(control)
	local globals = { newtable = newtable, format = string.format, control = control }
	return setmetatable(globals, { __index = _G })
end
local function run(env, sig, body, ...) return compile("local " .. sig .. " = ...\n" .. body, env)(...) end

local frames = {}
local Frame = {}
Frame.__index = Frame
local function frame(name, template, parent)
	local f = setmetatable({ name = name, attrs = {}, scripts = {}, hooks = {}, shown = true, parent = parent, protected = template and template:find("Secure") ~= nil }, Frame)
	if parent and parent.level then f.level = parent.level + 1 end
	if name then
		_G[name] = f
		frames[name] = f
	end
	f.env = renv(f)
	return f
end
local function noop() end
for _, m in ipairs({ "SetSize", "EnableMouse", "RegisterEvent" }) do Frame[m] = noop end
function Frame:RegisterForClicks(...) self.clicks = table.concat({ ... }, ",") end
function Frame:SetAllPoints(target) self.anchor = target end
function Frame:ClearAllPoints() self.anchor = nil end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent)
	if W.combat then error("ADDON_ACTION_BLOCKED SetParent") end
	self.parent = parent
end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameLevel(level) self.level = level end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsShown() return self.shown end
function Frame:GetName() return self.name end
function Frame:GetID() return self.id or 0 end
function Frame:SetScript(s, fn) self.scripts[s] = fn end
function Frame:HookScript(s, fn) self.hooks[s] = fn end
function Frame:IsProtected() return self.protected end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:GetFrameRef(k) return self.attrs["frameref-" .. k] end
function Frame:SetAttribute(k, v)
	if W.combat and self.protected and not W.secure then error("ADDON_ACTION_BLOCKED SetAttribute " .. k) end
	if W.combat and self.blizzard then error("write to a Blizzard frame") end
	self.attrs[k] = v
	if self.hooks.OnAttributeChanged then self.hooks.OnAttributeChanged(self, k, v) end
	local stateid = k:match("^state%-(.+)")
	local body = stateid and self.attrs["_onstate-" .. stateid]
	if body then
		local was = W.secure
		W.secure = true
		run(self.env, "self,stateid,newstate", body, self, stateid, v)
		W.secure = was
	end
end
function Frame:Execute(body)
	if W.combat then error("ADDON_ACTION_BLOCKED Execute") end
	local was = W.secure
	W.secure = true
	run(self.env, "self", body, self)
	W.secure = was
end
function Frame:WrapScript(target, _, pre) target.wrap = { header = self, pre = pre } end
function Frame:ClearBindings()
	for k, v in pairs(W.bindings) do if v.owner == self then W.bindings[k] = nil end end
end
function Frame:SetBindingClick(priority, key, name, button) W.bindings[key] = { owner = self, priority = priority, click = name .. ":" .. button } end
function Frame:SetBinding(priority, key, command) W.bindings[key] = { owner = self, priority = priority, command = command } end

-- Presses a bound key: runs the router's wrapped OnClick; returns the macrotext it would run, or false.
local function press(key, down)
	local b = W.bindings[key]
	if not b then return nil end
	if b.command then return "command " .. b.command end
	local router = frames[b.click:match("^(.-):")]
	local was = W.secure
	W.secure = true
	local result = run(router.wrap.header.env, "self,button,down", router.wrap.pre, router, "LeftButton", down)
	W.secure = was
	if result == false then return false end
	if router.attrs.type == "action" then return (down and "use " or (router.attrs.typerelease == "actionrelease" and "release " or "?")) .. tostring(router.attrs.action) end
	return router.attrs.macrotext
end

function CreateFrame(_, name, parent, template) return frame(name, template, parent) end
UIParent = frame("UIParent")
function SecureHandlerSetFrameRef(f, label, ref) f.attrs["frameref-" .. label] = ref end

local function evalConditions(values)
	for clause in values:gmatch("[^;]+") do
		local conds, value = clause:match("^%s*(.-)%s*([%w]+)%s*$")
		if conds == "" then return value end
		for c in conds:gmatch("%[([^%]]*)%]") do if W.conds[c] then return value end end
	end
end
function SecureCmdOptionParse(values) return evalConditions(values) end
local drivers = {}
function RegisterStateDriver(f, state, values)
	if W.combat then error("ADDON_ACTION_BLOCKED RegisterStateDriver") end
	drivers[#drivers + 1] = { f = f, state = state, values = values }
	local was = W.secure
	W.secure = true
	f:SetAttribute("state-" .. state, evalConditions(values))
	W.secure = was
end
local function cond(name, on)
	W.conds[name] = on or nil
	local was = W.secure
	W.secure = true
	for _, d in ipairs(drivers) do
		local v = evalConditions(d.values)
		if d.f.attrs["state-" .. d.state] ~= v then d.f:SetAttribute("state-" .. d.state, v) end
	end
	W.secure = was
end

-- A form, stealth or stance: Blizzard's bonus bar offset (what the press reads), and the numbered macro option a state
-- driver reads. Forever's bare [bonusbar] answers no even then (W.conds.bonusbar stays unset unless a check sets it).
function GetBonusBarOffset() return W.bonus or 0 end
local function form(on)
	W.bonus = on and 1 or 0
	cond("bonusbar:1/2/3/4/5", on)
end

local INDEX = { PAD1 = 0, PAD2 = 1, PAD3 = 2, PAD4 = 3, PADLSHOULDER = 9, PADRSHOULDER = 10, PADLTRIGGER = 13, PADRTRIGGER = 14 }
function GetGamePadState() return { buttons = W.held } end
C_GamePad = { ButtonBindingToIndex = function(k) return INDEX[k] end }
local function hold(...)
	W.held = {}
	for _, k in ipairs({ ... }) do W.held[INDEX[k] + 1] = true end
end

local CORE = { PAD1 = "GAMEPADACTIONBUTTON8", PAD2 = "GAMEPADACTIONBUTTON7", PAD3 = "GAMEPADACTIONBUTTON5", PAD4 = "GAMEPADACTIONBUTTON6", PADDUP = "GAMEPADACTIONBUTTON2", PADDDOWN = "GAMEPADACTIONBUTTON4" }
function GetBindingAction(key, _, ctx)
	assert(ctx == 9, "core binding context")
	return CORE[key] or ""
end
-- Values as in the API docs: the stance enum starts at None = 1; the possess enum has no None.
Enum = Enum or {}
for k, v in pairs({
	BindingContext = { GamepadModeInGameCore = 9 },
	GamepadStanceBarOverride = { None = 1, Page1LeftBar = 2, Page1RightBar = 3, Page1BottomBar = 4, Page2TopBar = 5 },
	GamepadPossessBarOverride = { SpecialPageTopBar = 1, Page1LeftBar = 2, Page1RightBar = 3, Page1BottomBar = 4 },
}) do Enum[k] = v end
function GetCVar(k) return W.cvars[k] end
function GetCVarBool(k) return W.cvars[k] == "1" end
function InCombatLockdown() return W.combat end
function GetTime() return os.clock() end
function date() return "00:00:00 " end
function UnitName() return W.char end
function UnitGUID(unit) if unit == "player" then return "Player-0-" .. W.char end end
function GetNormalizedRealmName() return "Realm" end
local printed = {}
function print(msg) printed[#printed + 1] = msg end
SlashCmdList = {}
local tickers, afters = {}, {}
C_Timer = {
	NewTicker = function(_, fn)
		local t = { fn = fn }
		function t:Cancel() self.dead = true end
		tickers[#tickers + 1] = t
		return t
	end,
	After = function(_, fn) afters[#afters + 1] = fn end,
}
local function tickAll() for _, t in ipairs(tickers) do if not t.dead then t.fn() end end end
InputUtil = { IsGamepadUIEnabled = function() return W.ui ~= false end }
GamepadSharedUtility = { InputBindingManager = { IsOnlyCoreBindingSetActive = function() return not W.window end } }

-- What Actions' catalog and TextFor read, and the action slots and cursor for shadow slots.
local ns = {}
C_Spell = { GetSpellName = function(id) return ({ [133] = "Fireball", [4321] = "Swift Horse" })[id] end }
C_MountJournal = {
	GetMountIDs = function() return { 7 } end,
	GetMountInfoByID = function(id) if id == 7 then return "Horse", 4321, 1, false, true, 0, false, false, nil, false, true end end,
	GetNumDisplayedMounts = function() return 0 end,
}
local macros = { { "My Macro", 1, "/cast Fireball\n/say hi" } }
function GetNumMacros() return #macros, 0 end
function GetMacroInfo(i) local m = macros[i]; if m then return m[1], m[2], m[3] end end
function GetMacroBody(i) local m = macros[i]; return m and m[3] end
function CreateMacro(name, icon, body)
	macros[#macros + 1] = { name, icon, body }
	ns.Fire("UPDATE_MACROS")
	return #macros
end
function DeleteMacro(i)
	table.remove(macros, i)
	ns.Fire("UPDATE_MACROS")
end
Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
C_SpellBook = {
	GetNumSpellBookSkillLines = function() return 1 end,
	GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end,
	GetSpellBookItemInfo = function(_, bank) if bank == 0 then return { spellID = 133, name = "Fireball" } end end,
	IsSpellBookItemPassive = function() return false end,
	HasPetSpells = function() return 0 end,
}
C_Item = { GetItemSpell = function(id) return id == 6948 and "Hearth" end, PickupItem = function(id) W.cursor = { kind = "item", id = id } end }
C_Container = {
	GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
	GetContainerItemInfo = function() return { itemID = 6948, itemName = "Hearthstone", iconFileID = 1 } end,
}
C_Spell.PickupSpell = function(id) W.cursor = { kind = "spell", id = id } end
local slots = {}
W.slots = slots
C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return 181 end }
C_ActionBar = {}
-- No deprecated globals (loadDeprecationFallbacks off): only C_ActionBar answers.
assert(HasAction == nil and GetActionText == nil and GetActionTexture == nil, "deprecated action globals must stay unstubbed")
function C_ActionBar.HasAction(slot) return slots[slot] ~= nil end
function GetActionInfo(slot) local a = slots[slot]; if a then return a.kind, a.id end end
function C_ActionBar.GetActionText(slot) local a = slots[slot]; return a and a.name end
function GetCursorInfo() return W.cursor and W.cursor.kind end
function ClearCursor() W.cursor = nil end
function PlaceAction(slot) W.cursor, slots[slot] = slots[slot], W.cursor end
function PickupAction(slot) W.cursor, slots[slot] = slots[slot], nil end
function PickupMacro(i) W.cursor = { kind = "macro", id = i, name = macros[i][1] } end
GameTooltip = {
	SetOwner = function(_, owner) W.tooltipOwner = owner end,
	SetAction = function(_, slot) W.tooltip = slot; return true end,
	IsOwned = function(_, owner) return W.tooltipOwner == owner end,
	Hide = function() W.tooltip = nil end,
	SetText = function(_, text) W.tooltip = text end,
	Show = function() end,
}
function GameTooltip_SetDefaultAnchor(_, owner) W.tooltipOwner = owner end

-- Blizzard's gamepad bars, named as in game.
local PREFIX = "GamepadMainActionBarFramePageUnit"
local function bar(path, visible)
	local b = frame(nil, nil, nil)
	b.shown = visible
	b.actionButtons = {}
	for i = 1, 8 do
		local button = frame(PREFIX .. path .. "ActionButton" .. i, "SecureActionButtonTemplate", b)
		button.blizzard, button.level = true, 5
		b.actionButtons[i] = button
	end
	return b
end
local actionBars = {
	topBar = bar("TopCenteredAnchorTopBar", true), leftBar = bar("LeftCenteredAnchorLeftBar", true),
	rightBar = bar("RightCenteredAnchorRightBar", true), bottomBar = bar("BottomCenteredAnchorBottomBar", true),
	friendlyTargetingBar = bar("FriendlyTargetingActionBar", false), hostileTargetingBar = bar("HostileTargetingActionBar", false),
	shortcutsBar = bar("ShortcutsActionBar", false), stanceBar = bar("TopCenteredAnchorStanceBar", false), possessBar = bar("TopCenteredAnchorPossessBar", false),
}
GamepadMainActionBarFrame = { PageUnit = { actionBars = actionBars } }
-- The pageable bars: Blizzard's page change sets each button's ID to its storage slot on that page (nil: unset).
local PAGE_UTIL = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, id) return 181 + (page - 1) * 32 + id end }
for index, key in ipairs({ "topBar", "leftBar", "rightBar", "bottomBar" }) do
	for i, b in ipairs(actionBars[key].actionButtons) do
		local unit = (index - 1) * 8 + i
		function b.GetGamepadPageUnitSlotID() return unit end
	end
end
local function onPage(key, page)
	for _, b in ipairs(actionBars[key].actionButtons) do b.id = page and PAGE_UTIL.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(page, b.GetGamepadPageUnitSlotID()) end
end

local function loadAddonFile(file) assert(loadfile(dir .. "/" .. file))("ForeverControllerTweaks", ns) end
loadAddonFile("Core.lua")
loadAddonFile("Profile.lua")
loadAddonFile("Layout.lua")
ns.Device = { Current = function() return { key = "054c/0ce6" } end, SwapTargets = function() return W.cvars.GamepadSwapTargetModifiers == "1" end }
loadAddonFile("Face.lua")
loadAddonFile("Actions.lua")
ns.Fire("ADDON_LOADED", "ForeverControllerTweaks")
ns.db.devices["054c/0ce6"] = { raw = {} }
ns.db.chars = { ["Player-0-Ann"] = { profiles = { ["054c/0ce6"] = { name = "DualSense", roles = {}, face = {} } }, profile = "054c/0ce6" } }
ns.db.options.debug = true
W.char = "Ann"

local checks = 0
local function check(ok, msg)
	checks = checks + 1
	if not ok then error("FAIL: " .. msg, 2) end
end
local function count()
	local n = 0
	for _ in pairs(W.bindings) do n = n + 1 end
	return n
end
local function name(path, i) return PREFIX .. path .. "ActionButton" .. i end
local function lastDebug() return ns.db.debugLog[#ns.db.debugLog] or "" end
local TOP = "TopCenteredAnchorTopBar"

-- Native face: nothing bound.
ns.Fire("PLAYER_ENTERING_WORLD")
check(count() == 0, "native face binds nothing")
check(lastDebug():find("off: nothing moved"), "debug line for native")
check(ns.Face.State():find("^off nothing moved, state routed"), "State: off")

-- Swap bottom and left.
assert(ns.Layout.SetFace("bottom", "interact"))
check(count() == 2, "two moved positions bound")
check(W.bindings.PAD1.click == "ForeverControllerTweaksFaceBottom:LeftButton" and W.bindings.PAD1.priority == false, "PAD1 -> bottom router, non-priority")
check(W.bindings.PAD3.click == "ForeverControllerTweaksFaceLeft:LeftButton", "PAD3 -> left router")
check(not W.bindings.PAD2 and not W.bindings.PAD4, "unmoved positions stay native")
check(ns.Face.State() == "routed PAD1=interact PAD3=jump, state routed, shadow none, catchers 2", "State: routed")

-- Click catchers over the moved face slots: our secure button, a child of the native slot, one level above it.
local catcher = ns.Face.Catcher("FB", "T")
local slot8 = actionBars.topBar.actionButtons[8]
check(catcher and catcher.parent == slot8 and catcher.anchor == slot8 and catcher:GetFrameLevel() == 6 and catcher.protected, "catcher on the Cross slot")
check(catcher.clicks == "AnyUp,LeftButtonDown,RightButtonDown", "registered for clicks like the native slot")
-- Reserved buttons act on press (Jump, Back, Interact) or release (Inspect): a "click" type would only send the
-- release, so the catcher clicks down and up.
local function both(button) return "/click " .. button .. " LeftButton 1\n/click " .. button .. " LeftButton" end
check(catcher.attrs.type == "macro" and catcher.attrs.macrotext == both(name(TOP, 5)) and catcher.attrs.clickbutton == nil and catcher.shown, "mouse click: the Interact button, down and up")
check(ns.Face.Catcher("FL", "T").attrs.macrotext == both(name(TOP, 8)) and ns.Face.Catcher("FR", "T") == nil, "Square clicks Jump; unmoved: none")
check(catcher.attrs.checkselfcast == nil and catcher.attrs.checkmouseovercast == nil, "click catcher: no cast checks")
catcher.scripts.OnEnter(catcher)
check(W.tooltip == nil, "face action: no tooltip, as native")

-- Unmodified press and release.
hold()
check(press("PAD1", true) == "/click " .. name(TOP, 5) .. " LeftButton 1", "A down -> interact (top 5)")
check(press("PAD1", false) == "/click " .. name(TOP, 5) .. " LeftButton", "A up -> interact release")
check(press("PAD3", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "X down -> jump (top 8)")
check(lastDebug():find("left down top " .. name(TOP, 8), 1, true), "debug line per routed press")

-- Layer pick order: crossbar modifiers (held) first, both -> bottom; else the targeting bar Blizzard shows in place of
-- the top bar. A held targeting modifier alone changes nothing: the toggle option latches the bar with nothing held,
-- and letting go of one of two held modifiers leaves Blizzard's choice, not the held set's.
local cases = {
	{ { "PADLTRIGGER" }, nil, "LeftCenteredAnchorLeftBar" }, { { "PADRTRIGGER" }, nil, "RightCenteredAnchorRightBar" },
	{ { "PADLTRIGGER", "PADRTRIGGER" }, nil, "BottomCenteredAnchorBottomBar" },
	{ {}, "friendlyTargetingBar", "FriendlyTargetingActionBar" }, { {}, "hostileTargetingBar", "HostileTargetingActionBar" },
	{ {}, "shortcutsBar", "ShortcutsActionBar" }, { { "PADLSHOULDER" }, "shortcutsBar", "ShortcutsActionBar" },
	{ { "PADLSHOULDER" }, nil, TOP }, { { "PADLTRIGGER" }, "friendlyTargetingBar", "LeftCenteredAnchorLeftBar" },
}
for _, case in ipairs(cases) do
	local held, shown, expect = unpack(case)
	local label = table.concat(held, "+") .. " shown " .. tostring(shown)
	if shown then actionBars[shown].shown = true end
	hold(unpack(held))
	local slotA = expect == TOP and 5 or 8
	check(press("PAD1", true) == "/click " .. name(expect, slotA) .. " LeftButton 1", label .. " + A -> " .. expect)
	hold()
	if shown then actionBars[shown].shown = false end
	check(press("PAD1", false) == "/click " .. name(expect, slotA) .. " LeftButton", label .. ": release goes to the pressed bar")
end

-- Guard in combat: each condition drops the bindings, leaving it restores them.
W.combat = true
for _, c in ipairs({ "vehicleui", "overridebar", "possessbar", "bonusbar:5", "petbattle" }) do
	cond(c, true)
	check(count() == 0, c .. ": cleared in combat")
	cond(c, false)
	check(count() == 2, c .. " over: restored in combat")
end

-- A state change drops the press in flight: its release does nothing.
hold()
check(press("PAD1", true):find(name(TOP, 5), 1, true), "press before the vehicle")
cond("vehicleui", true)
cond("vehicleui", false)
check(press("PAD1", false) == false, "release after a state change is dropped")
W.combat = false

-- Stance bar on page 1 left: L2 + A goes to the stance bar while a bonus bar is up and the bars are on page 1, however
-- Blizzard draws it (compact layout, hidden empty bars, the frame after a shapeshift), as Blizzard's binding does.
GamepadActionBarBindingUtil = PAGE_UTIL
onPage("leftBar", 1)
W.cvars.GamepadStanceBarOverride = "2"
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
hold("PADLTRIGGER")
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "no bonus bar: left bar")
-- The condition is read at the press: no state driver to lag the shapeshift.
W.bonus = 1
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton 1", "in form, stance bar not shown yet: stance 8")
actionBars.stanceBar.shown = true
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton 1", "stance shown: stance 8")
hold()
check(press("PAD1", false) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton", "stance release")
check(press("PAD1", true):find(name(TOP, 5), 1, true), "unmodified still interact")
hold("PADRTRIGGER")
check(press("PAD1", true):find("RightCenteredAnchorRightBar", 1, true), "stance on left leaves the right layer")
-- A page change in form: the stance bar replaces the left bar on page 1 only, even while it is still drawn.
onPage("leftBar", 2)
hold("PADLTRIGGER")
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "page 2 in form: the left bar")
onPage("leftBar", 1)
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton 1", "back on page 1: stance 8")
check(W.conds.bonusbar == nil, "Forever's bare [bonusbar] is false in the form: the offset decided")
-- A macro in a stance slot fires as that slot (11.0.2 drops a /click of a macro button): the stance button's ID is its
-- storage slot.
local stance8 = actionBars.stanceBar.actionButtons[8]
stance8.id, slots[300] = 300, { kind = "macro", id = 2, name = "Heal" }
check(press("PAD1", true) == "use 300" and frames.ForeverControllerTweaksFaceBottom.attrs.checkmouseovercast == true, "a macro in the stance slot: fired as its action slot")
stance8.id, slots[300] = nil, nil
W.bonus = 0
W.conds.bonusbar = true
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "offset 0: the left bar, whatever [bonusbar] says")
W.conds.bonusbar = nil
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "out of form, bar still drawn: left bar")
actionBars.stanceBar.shown = false
-- Without a page to compare (no storage util), the bar's visibility decides, as before.
W.combat = false
GamepadActionBarBindingUtil = nil
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
W.bonus = 1
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "no page, stance hidden: left bar")
actionBars.stanceBar.shown = true
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton 1", "no page, stance shown: stance 8")
actionBars.stanceBar.shown = false
W.bonus = 0
hold()
onPage("leftBar", nil)
W.combat = false

-- The reported druid case: a ring on RT + A, stance bar on page 1 right (the default). In form the stance slot fires,
-- never the right bar's spell; out of form, or on another page, the ring opens.
local opened = {}
local ringFrame = frame("FCTTestRings", "SecureHandlerBaseTemplate")
function ringFrame:RunAttribute(what, ...) opened[#opened + 1] = what .. ":" .. tostring((...)) end
ns.Rings = { Get = function(id) return id == 1 and {} end, Frame = function() return ringFrame end, HealerRing = function() end }
local annCells = ns.db.chars["Player-0-Ann"]
annCells.cells = annCells.cells or {}
annCells.cells["054c/0ce6"] = annCells.cells["054c/0ce6"] or {}
annCells.cells["054c/0ce6"].FB = { R = { id = "ring:1", name = "Seals", kind = "ring" } }
GamepadActionBarBindingUtil = PAGE_UTIL
onPage("rightBar", 1)
W.cvars.GamepadStanceBarOverride = "3"
ns.Fire("FCT_LAYOUT_CHANGED", "layout")
W.combat = true
hold("PADRTRIGGER")
press("PAD1", true)
check(opened[1] == "_open:1", "out of form: RT + A opens the ring")
press("PAD1", false)
W.bonus = 1
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton 1", "in form, stance bar hidden: stance 8, not the ring or the right bar")
check(press("PAD1", false) == "/click " .. name("TopCenteredAnchorStanceBar", 8) .. " LeftButton", "in form: release on stance 8")
onPage("rightBar", 2)
opened = {}
press("PAD1", true)
check(opened[1] == "_open:1", "in form on page 2: the ring")
press("PAD1", false)
W.bonus = 0
hold()
W.combat = false
onPage("rightBar", nil)
annCells.cells["054c/0ce6"].FB = nil
ns.Rings = nil
GamepadActionBarBindingUtil = nil
W.cvars.GamepadStanceBarOverride = "2"
ns.Fire("FCT_LAYOUT_CHANGED", "layout")

-- Routed cells per crossbar page (1.5.5): RT + Up holds a ring on page 2 and Jump on page 3, nothing on page 1. The
-- press reads the page from the right bar's own Up button (Blizzard re-IDs it per page), in combat too; a page
-- without an entry, or no page found (the special page), fires the native slot.
local RIGHT = "RightCenteredAnchorRightBar"
local paged = ns.Cells.Paged
check(paged("DU", "T") and paged("DU", "R") and paged("FB", "L") and paged("FT", "B"), "cells with a crossbar slot are paged")
check(not paged("FB", "T") and not paged("FT", "T") and not paged("L3", "R") and not paged("R3", "T") and not paged("P1", "L") and not paged("P4", "B") and not paged("XX", "T"), "reserved face slots, stick presses, paddles: page-less")
opened = {}
ns.Rings = { Get = function(id) return (id == 1 or id == 2) and {} end, Frame = function() return ringFrame end, HealerRing = function() end, Attributes = function() end }
GamepadActionBarBindingUtil = PAGE_UTIL
onPage("rightBar", 1)
assert(ns.Face.SetCellEntry("DU", "R", { id = "ring:2", name = "Pots", kind = "ring" }, 2))
assert(ns.Face.SetCellEntry("DU", "R", { id = "face:jump", name = "Jump", kind = "face" }, 3))
local upRouter, upRight = frames.ForeverControllerTweaksDpadUp, actionBars.rightBar.actionButtons[2]
check(upRouter.attrs["ps-ring-right-2"] == 2 and upRouter.attrs["ps-click-right-3"] == name(TOP, 8) and upRouter.attrs["ps-ring-right"] == nil and upRouter.attrs["ps-ring-right-1"] == nil, "per-page router attributes, none page-less")
check(upRouter.attrs["ps-page-right-2"] == PAGE_UTIL.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(2, 18), "page 2's storage slot of the right Up button")
W.combat = true
hold("PADRTRIGGER")
check(press("PADDUP", true) == "/click " .. name(RIGHT, 2) .. " LeftButton 1" and not opened[1], "page 1, empty: the native right Up slot")
press("PADDUP", false)
onPage("rightBar", 2)
press("PADDUP", true)
check(opened[1] == "_open:2" and upRouter.attrs["ps-curring"] == 2 and ns.Face.Pressed("DU", "R"), "page 2 in combat: its ring")
press("PADDUP", false)
onPage("rightBar", 3)
check(press("PADDUP", true) == "/click " .. name(TOP, 8) .. " LeftButton 1" and upRouter.attrs["ps-curring"] == nil, "page 3: its Jump")
press("PADDUP", false)
onPage("rightBar", nil)
check(press("PADDUP", true) == "/click " .. name(RIGHT, 2) .. " LeftButton 1", "no page found: native")
press("PADDUP", false)
hold()
-- The catcher stays over the cell while any page has an entry; its click wrap takes the page its slot shows.
local upCatcherR = ns.Face.Catcher("DU", "R")
local function clickCatcher(c)
	local was = W.secure
	W.secure = true
	run(c.wrap.header.env, "self,button,down", c.wrap.pre, c, "LeftButton", true)
	W.secure = was
	return c.attrs
end
check(upCatcherR and upCatcherR.parent == upRight and upCatcherR.attrs["ps-paged"] and upCatcherR.attrs.clickbutton == upRight, "one catcher for the paged cell, clicking through to its slot")
onPage("rightBar", 1)
check(clickCatcher(upCatcherR).type == "click", "page 1 click: the native slot")
onPage("rightBar", 3)
check(clickCatcher(upCatcherR).type == "macro" and upCatcherR.attrs.macrotext == both(name(TOP, 8)), "page 3 click: Jump")
onPage("rightBar", 2)
check(clickCatcher(upCatcherR).type == nil and upCatcherR.attrs.macrotext == nil and upCatcherR.attrs.ring == 2, "page 2: the ring route, no click type")
-- A mouse click opens the page's ring through the ring frame (_toggle: id, the catcher's name, kind, layer), on the
-- release only; the press and other buttons do nothing. The pad is untouched.
local toggled = {}
local runWas = ringFrame.RunAttribute
function ringFrame:RunAttribute(what, ...) toggled[#toggled + 1] = table.concat({ what, tostring(select(1, ...)), tostring(select(2, ...)), tostring(select(3, ...)), tostring(select(4, ...)) }, " ") end
local function mouse(c, button, down)
	W.secure = true
	local out = run(c.wrap.header.env, "self,button,down", c.wrap.pre, c, button, down)
	W.secure = false
	return out
end
check(upCatcherR.attrs["frameref-rings"] == ringFrame and ringFrame.attrs["frameref-" .. upCatcherR:GetName()] == upCatcherR, "catcher and ring frame linked both ways")
check(mouse(upCatcherR, "LeftButton", true) == false and mouse(upCatcherR, "RightButton", false) == false and #toggled == 0, "press, right click: swallowed, nothing opens")
check(mouse(upCatcherR, "LeftButton", false) == false and toggled[1] == "_toggle 2 " .. upCatcherR:GetName() .. " dpad right", "page 2 click in combat: ring 2, at this button, as the D-pad's right layer")
onPage("rightBar", 3)
toggled = {}
check(mouse(upCatcherR, "LeftButton", false) == nil and #toggled == 0 and upCatcherR.attrs.type == "macro" and upCatcherR.attrs.ring == nil, "page 3: Jump, no ring")
W.combat = false
assert(ns.Face.SetCellEntry("DU", "R", { id = "ring:1", name = "Open ring: Seals", kind = "ring" }, 1))
W.combat = true
onPage("rightBar", 1)
mouse(upCatcherR, "LeftButton", false)
onPage("rightBar", 2)
mouse(upCatcherR, "LeftButton", false)
check(toggled[1]:find("^_toggle 1 ") and toggled[2]:find("^_toggle 2 "), "ring 1 on page 1, ring 2 on page 2: each page opens its own")
onPage("rightBar", 1)
upCatcherR.scripts.OnEnter(upCatcherR)
check(W.tooltip == "Open ring: Seals" and W.tooltipOwner == upCatcherR, "hover: the ring's name")
upCatcherR.scripts.OnLeave(upCatcherR)
W.combat = false
assert(ns.Face.SetCellEntry("DU", "R", nil, 1))
ringFrame.RunAttribute = runWas
-- Markers and the panel read the page shown; a page given back leaves the others.
GamepadMainActionBarFrame.PageUnit.GetCurrentPage = function() return 2 end
check(ns.Face.CellEntry("DU", "R").id == "ring:2" and ns.Face.CellEntry("DU", "R", 3).id == "face:jump" and ns.Face.CellEntry("DU", "R", 1) == nil and ns.Face.AnyEntry("DU", "R"), "CellEntry: the page shown, or the one asked")
GamepadMainActionBarFrame.PageUnit.GetCurrentPage = function() return 4 end
check(ns.Face.ShownPage() == nil and ns.Face.CellEntry("DU", "R") == nil, "special page: no page, no paged entry")
GamepadMainActionBarFrame.PageUnit.GetCurrentPage = nil
assert(ns.Face.SetCellEntry("DU", "R", nil, 2))
check(ns.Face.CellEntry("DU", "R", 3).id == "face:jump" and upRouter.attrs["ps-ring-right-2"] == nil, "page 2 given back, page 3 kept")
-- A page-less cell ignores the page it was edited on.
assert(ns.Face.SetCellEntry("FB", "T", { id = "face:jump", name = "Jump", kind = "face" }, 2))
check(ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FB.T.id == "face:jump" and ns.Face.CellEntry("FB", "T", 3).id == "face:jump", "reserved face slot: one entry for every page")
assert(ns.Face.SetCellEntry("FB", "T", nil))
assert(ns.Face.SetCellEntry("DU", "R", nil, 3))
check(ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].DU == nil and not ns.Face.AnyEntry("DU", "R"), "all pages empty: the row dropped")
onPage("rightBar", nil)
ns.Rings = nil
GamepadActionBarBindingUtil = nil
ns.Fire("FCT_LAYOUT_CHANGED", "layout")

-- Unresolvable stance bar (unprotected button): face keys native while [bonusbar:1/2/3/4/5].
for _, b in ipairs(actionBars.stanceBar.actionButtons) do b.protected = false end
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
check(count() == 2, "unresolved stance, no bonus bar: routed")
form(true)
check(count() == 0, "unresolved stance + bonus bar: native")
form(false)
check(count() == 2, "bonus bar gone: routed")
W.combat = false
for _, b in ipairs(actionBars.stanceBar.actionButtons) do b.protected = true end
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")

-- Pet bar (the possess override, which has no None): routed like the stance bar, so only its own layer on its own
-- page gives way, while Blizzard shows it there.
W.cvars.GamepadPossessBarOverride = "2"
ns.Fire("GAMEPAD_POSSESS_BAR_OVERRIDE_CHANGED")
W.combat = true
cond("pet", true)
check(count() == 2, "pet out: still routed")
hold("PADLTRIGGER")
check(press("PAD1", true):find("LeftCenteredAnchorLeftBar", 1, true), "pet bar on another page: left bar")
actionBars.possessBar.shown = true
check(press("PAD1", true) == "/click " .. name("TopCenteredAnchorPossessBar", 8) .. " LeftButton 1", "pet bar shown on the left layer: pet 8")
hold("PADRTRIGGER")
check(press("PAD1", true):find("RightCenteredAnchorRightBar", 1, true), "pet on left leaves the right layer")
hold()
actionBars.possessBar.shown = false
cond("pet", false)
W.combat = false
-- An unresolvable pet bar (unprotected button) pauses the routed keys while [pet], and status says so.
for _, b in ipairs(actionBars.possessBar.actionButtons) do b.protected = false end
ns.Fire("GAMEPAD_POSSESS_BAR_OVERRIDE_CHANGED")
W.combat = true
cond("pet", true)
check(count() == 0 and ns.Face.State():find("pet bar unresolved: moved actions pause while [pet]", 1, true), "unresolved pet bar: native while [pet], status says so")
cond("pet", false)
check(count() == 2, "pet gone: routed")
W.combat = false
for _, b in ipairs(actionBars.possessBar.actionButtons) do b.protected = true end
W.cvars.GamepadPossessBarOverride = "1"
ns.Fire("GAMEPAD_POSSESS_BAR_OVERRIDE_CHANGED")
check(not ns.Face.State():find("unresolved", 1, true), "resolved: nothing paused")

-- Panel open drops the bindings; combat start re-applies them as if it had closed.
ns.SetPanelOpen(true)
check(count() == 0, "panel open: off")
ns.Fire("FCT_COMBAT_START")
check(count() == 2, "combat start: routed although the panel is still open")
ns.SetPanelOpen(false)
check(count() == 2, "panel closed: on")
-- The panel (or detection) closing in FCT_COMBAT_START re-applies through FCT_PANEL_OPEN before the lockdown: the player
-- is in combat already, so nothing is written (no migration, no shadow slot or macro); out of combat it is.
do
	local migrate, migrations = ns.MigrateChar, 0
	ns.MigrateChar = function(...)
		migrations = migrations + 1
		return migrate(...)
	end
	ns.SetPanelOpen(true)
	migrations = 0
	UnitAffectingCombat = function(unit) return unit == "player" end
	ns.SetPanelOpen(false)
	check(count() == 2 and migrations == 0, "closed at combat start: routed, nothing written")
	UnitAffectingCombat = nil
	ns.SetPanelOpen(true)
	ns.SetPanelOpen(false)
	check(migrations > 0, "closed out of combat: the writes run")
	ns.MigrateChar = migrate
end

-- A Blizzard window masks our bindings; the pad turning free binds them again.
W.bindings = {}
ns.Fire("FCT_PAD_FREE", false)
check(count() == 0, "pad busy: nothing")
ns.Fire("FCT_PAD_FREE", true)
check(count() == 2, "pad free: bindings restored")

-- Catalog entries on face positions: every kind a slot holds sits in a shadow slot (hidden keyboard bar, 180 down),
-- and the router fires it the way Blizzard's action buttons do.
local kinds = {
	{ { id = "spell:133", name = "Fireball" }, "spell:133" },
	{ { id = "item:6948", name = "Hearthstone" }, "item:6948" },
	{ { id = "mount:7", name = "Horse" }, "spell:4321" },
	{ { id = "macro:My Macro", name = "My Macro" }, "macro:My Macro" },
	{ { id = "game:targetenemy", name = "Target nearest enemy" }, "macro:FCT:Enemy" },
	{ { id = "game:sit", name = "Sit" }, "macro:FCT:Sit" },
}
local topRouter = frames.ForeverControllerTweaksFaceTop
for _, case in ipairs(kinds) do
	local id = case[1].id
	assert(ns.Face.SetCellEntry("FT", "T", { id = id, name = case[1].name, text = "stale" }))
	local held = W.slots[180]
	check(held and held.kind .. ":" .. tostring(held.name or held.id) == case[2] and not W.cursor, id .. ": placed in shadow slot 180")
	check(topRouter.attrs["ps-action-top"] == 180 and topRouter.attrs["ps-entry-top"] == nil and ns.Face.Slot("FT", "T") == 180, id .. ": router aims at the shadow slot")
	hold()
	check(press("PAD4", true) == "use 180", id .. ": Y down -> UseAction")
	check(press("PAD4", false) == "release 180", id .. ": Y up -> ReleaseAction")
	hold("PADLTRIGGER")
	check(press("PAD4", true) == "/click " .. name("LeftCenteredAnchorLeftBar", 6) .. " LeftButton 1" and topRouter.attrs.type == "macro", id .. ": L2 + Y keeps the native slot")
	local c = ns.Face.Catcher("FT", "T")
	check(c and c.parent == actionBars.topBar.actionButtons[6] and c.attrs.type == "action" and c.attrs.action == 180 and c.attrs.typerelease == "actionrelease", id .. ": catcher fires the shadow slot")
end
hold()
press("PAD4", true)
check(topRouter.attrs.pressAndHoldAction and topRouter.attrs.checkselfcast and topRouter.attrs.checkfocuscast and topRouter.attrs.checkmouseovercast, "action press: cast checks like native")
hold("PADLTRIGGER")
press("PAD4", true)
check(topRouter.attrs.checkselfcast == nil and topRouter.attrs.checkfocuscast == nil and topRouter.attrs.checkmouseovercast == nil, "macro press: cast checks cleared")
local topCatcher = ns.Face.Catcher("FT", "T")
check(topCatcher.attrs.checkfocuscast and topCatcher.shown, "catcher: cast checks, shown while routed")
check(#macros == 2 and macros[2][1] == "FCT:Sit", "replaced in place: the old FCT: macro deleted")
topCatcher.scripts.OnEnter(topCatcher)
check(W.tooltip == 180 and W.tooltipOwner == topCatcher and topCatcher.UpdateTooltip, "hover / gamepad focus: GameTooltip:SetAction(shadow), refreshed")
topCatcher.scripts.OnLeave(topCatcher)
check(W.tooltip == nil and not topCatcher.UpdateTooltip, "leave hides it")
check(ns.Face.State():find("shadow 180, catchers 3", 1, true), "State: shadow slots and catchers")
check(ns.Face.CellEntry("FT", "T").text == nil, "stored entry keeps the id, not the text")
local refused, why = ns.Face.SetCellEntry("FT", "T", { id = "spell:999", name = "Forgotten" })
check(not refused and why:find("no longer available") and ns.Face.CellEntry("FT", "T").id == "game:sit", "unknown spell: refused, entry kept")

-- Giving a cell back clears its shadow slot; the catcher stands down.
assert(ns.Face.SetCellEntry("FT", "T", nil))
check(W.slots[180] == nil and #macros == 1 and ns.Face.Slot("FT", "T") == nil, "released: slot cleared, macro deleted")
check(ns.Face.Catcher("FT", "T") == nil and not topCatcher.shown and topCatcher.attrs["ps-on"] == nil, "catcher hidden and off")

-- No shadow slot while the cursor holds something: macro text as the fallback, placed on the next apply.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FT = { T = { id = "spell:133", name = "Fireball", kind = "spell" } }
W.cursor = { kind = "item" }
ns.Fire("PLAYER_ENTERING_WORLD")
hold()
check(topRouter.attrs["ps-entry-top"] == "/cast Fireball" and press("PAD4", true) == "/cast Fireball" and press("PAD4", false) == "", "fallback: macro text")
check(topCatcher.attrs.type == "macro" and topCatcher.attrs.macrotext == "/cast Fireball" and topCatcher.shadow == nil, "catcher: same text, no tooltip")
W.cursor = nil
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[180] and press("PAD4", true) == "use 180", "cursor free: shadow slot")
-- A player's own change to the shadow slot: given up, a new one taken.
W.slots[180] = { kind = "spell", id = 999 }
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[180].id == 999 and W.slots[179].id == 133 and press("PAD4", true) == "use 179", "foreign change: slot kept, 179 used")
W.slots[180] = nil

-- Combat start applies without placing: an entry without its slot runs as text for that fight.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FR = { T = { id = "item:6948", name = "Hearthstone", kind = "item" } }
local placed = 0
for _ in pairs(W.slots) do placed = placed + 1 end
ns.Fire("FCT_COMBAT_START")
local after = 0
for _ in pairs(W.slots) do after = after + 1 end
check(after == placed and frames.ForeverControllerTweaksFaceRight.attrs["ps-entry-top"] == "/use item:6948", "combat start: nothing placed, text instead")
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.Slot("FR", "T") and frames.ForeverControllerTweaksFaceRight.attrs["ps-entry-top"] == nil, "next apply: placed")
assert(ns.Face.SetCellEntry("FR", "T", nil))

-- An entry that no longer resolves is logged and leaves the key native.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FT = { T = { id = "spell:999", name = "Forgotten", kind = "spell" } }
ns.Fire("PLAYER_ENTERING_WORLD")
check(not W.bindings.PAD4 and lastDebug():find("top entry spell:999 unavailable", 1, true), "unavailable entry logged, key native")
-- Open chat was removed (1.2.1): a cell saved with it stays saved, routes nothing and errors nothing.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FT = { T = { id = "game:chat", name = "Open chat", kind = "game" } }
ns.Fire("PLAYER_ENTERING_WORLD")
check(not W.bindings.PAD4 and lastDebug():find("top entry game:chat unavailable", 1, true) and ns.Face.CellEntry("FT", "T").id == "game:chat", "removed Open chat: kept, key native")
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FT = nil
assert(ns.Face.SetCellEntry("FT", "T", { id = "spell:133", name = "Fireball" }))

-- Entries belong to the character.
W.char = "Bob"
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FT", "T") == nil and not W.bindings.PAD4, "other character: no entry")
W.char = "Ann"
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FT", "T").id == "spell:133" and W.bindings.PAD4, "first character: entry back")

-- Old account-wide entries move to the current character once.
ns.db.faceEntries = { ["054c/0ce6"] = { right = { id = "spell:133", name = "Fireball" } } }
ns.db.chars["Player-0-Cid"] = nil
W.char = "Cid"
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FR", "T").id == "spell:133" and ns.db.faceEntries == nil, "migrated to the current character")
W.char = "Ann"
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FR", "T") == nil, "not copied to other characters")

-- A character's own faceEntries (before cells) move to the base layer once.
ns.db.chars["Player-0-Dee"] = { faceEntries = { ["054c/0ce6"] = { bottom = { id = "spell:133", name = "Fireball" } } } }
W.char = "Dee"
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FB", "T").kind == "spell" and ns.Face.CellEntry("FB", "T").id == "spell:133", "faceEntries -> cells, kind from the id")
check(ns.db.chars["Player-0-Dee"].faceEntries == nil, "old store dropped")
W.char = "Ann"
ns.Fire("PLAYER_ENTERING_WORLD")

-- Any action on any cell: the router picks per (key, layer).
local R = ns.Face.Routable
check(R("FT", "T", { id = "spell:133" }) and R("FB", "T", nil), "face base layer: always routed")
check(R("FB", "L", { id = "face:jump", kind = "face" }) and R("DU", "B", { id = "face:interact" }), "face action: routed on any layer, kind from the id")
check(not R("FB", "L", { id = "spell:133", kind = "spell" }) and not R("DU", "T", { id = "mount:random", kind = "mount" }), "slot kinds: crossbar slot, D-pad base too")
check(not R("FB", "R", { id = "spellgroup:Holy Light", kind = "spellgroup" }) and not R("DL", "L", nil), "spell groups and empty cells: slot")
check(not R("SEL", "T", { id = "face:jump" }) and not R("FB", "X", { id = "face:jump" }), "unknown cell")
local noBind, bindWhy = ns.Face.SetCellEntry("FB", "T", { id = "addon:MYADDON_DOTHING", name = "Do", kind = "binding", disabled = true, note = "needs a key binding" })
check(not noBind and bindWhy == "needs a key binding" and ns.Face.CellEntry("FB", "T") == nil, "an addon's Lua binding is refused on a routed cell")
local refused, why = ns.Face.SetCellEntry("FB", "L", { id = "spell:133", name = "Fireball", kind = "spell" })
check(not refused and why:find("crossbar slot") and ns.Face.CellEntry("FB", "L") == nil, "slot entry refused by the router")

-- A cell with a crossbar slot holds its entry per page; the router finds the page from the layer's native button.
GamepadActionBarBindingUtil = PAGE_UTIL
for _, key in ipairs({ "topBar", "leftBar", "rightBar", "bottomBar" }) do onPage(key, 1) end
assert(ns.Face.SetCellEntry("DU", "L", { id = "face:jump", name = "Jump", icon = 1, kind = "face" }))
check(lastDebug():find("DU(PADDUP, slot 2) PADDUP/L@1=Jump", 1, true), "debug line per routed key, page 1 only")
check(W.bindings.PADDUP and W.bindings.PADDUP.click == "ForeverControllerTweaksDpadUp:LeftButton", "D-pad up bound to its router")
check(ns.Face.CellEntry("DU", "L").kind == "face" and ns.Face.CellEntry("DU", "R") == nil, "CellEntry")
check(not W.bindings.PADDDOWN and not W.bindings.PADDLEFT, "other D-pad keys stay native")
hold("PADLTRIGGER")
check(press("PADDUP", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "L2 + up -> jump")
hold()
check(press("PADDUP", false) == "/click " .. name(TOP, 8) .. " LeftButton", "jump release on the pressed target")
check(press("PADDUP", true) == "/click " .. name(TOP, 2) .. " LeftButton 1", "up alone -> its native top-bar slot 2")
hold("PADRTRIGGER")
check(press("PADDUP", true) == "/click " .. name("RightCenteredAnchorRightBar", 2) .. " LeftButton 1", "R2 + up -> native right slot 2")
hold("PADLTRIGGER", "PADRTRIGGER")
check(press("PADDUP", true) == "/click " .. name("BottomCenteredAnchorBottomBar", 2) .. " LeftButton 1", "L2+R2 + up -> native bottom slot 2")
check(ns.Face.State():find("PADDUP/L@1=Jump", 1, true), "State lists the cell and its page")

-- Pressed: true while the key is held and only on the layer its press went to.
hold("PADLTRIGGER")
press("PADDUP", true)
check(ns.Face.Pressed("DU", "L") and not ns.Face.Pressed("DU", "T") and not ns.Face.Pressed("DD", "L") and not ns.Face.Pressed("DU", "X"), "held: pressed on L only")
hold()
press("PADDUP", false)
check(not ns.Face.Pressed("DU", "L"), "released: not pressed")
press("PADDUP", true)
check(ns.Face.Pressed("DU", "T") and not ns.Face.Pressed("DU", "L"), "plain press: the base layer")
W.combat = true
cond("vehicleui", true)
check(not ns.Face.Pressed("DU", "T"), "state change: cleared")
cond("vehicleui", false)
W.combat = false
press("PADDUP", true)
ns.SetPanelOpen(true)
check(not ns.Face.Pressed("DU", "T"), "stand-down: cleared")
ns.SetPanelOpen(false)

-- Its catcher covers the left bar's Up slot and clicks Jump; the unmoved Up base slot has none.
local upCatcher = ns.Face.Catcher("DU", "L")
check(upCatcher and upCatcher.parent == actionBars.leftBar.actionButtons[2] and upCatcher.attrs.type == "macro" and upCatcher.attrs.macrotext == both(name(TOP, 8)), "catcher: left bar Up slot clicks Jump")
check(upCatcher.attrs.action == nil and upCatcher.attrs.typerelease == nil and ns.Face.Catcher("DU", "T") == nil and ns.Face.Slot("DU", "L") == nil, "a face action: no shadow slot, no catcher on Up base")
-- A hold action (Peek map) routes like Jump: its own button clicked down on the press and up on the release; a
-- catcher (a mouse click) taps it once, its toggle.
ForeverControllerTweaksPeekMap = {}
assert(ns.Face.SetCellEntry("DD", "R", { id = "hold:peekmap", name = "Peek map", icon = 1, kind = "hold" }))
hold("PADRTRIGGER")
check(press("PADDDOWN", true) == "/click ForeverControllerTweaksPeekMap LeftButton 1", "R2 + down: Peek map's press")
hold()
check(press("PADDDOWN", false) == "/click ForeverControllerTweaksPeekMap LeftButton", "and its release")
check(ns.Face.Catcher("DD", "R").attrs.macrotext == "/click ForeverControllerTweaksPeekMap RightButton" and ns.Face.Slot("DD", "R") == nil, "catcher: a tap; no shadow slot")
assert(ns.Face.SetCellEntry("DD", "R", nil))
ForeverControllerTweaksPeekMap = nil
-- Catchers follow the header: hidden in a vehicle (in combat too) and while the panel is open.
W.combat = true
cond("vehicleui", true)
check(not upCatcher.shown and not ns.Face.Catcher("FB", "T").shown, "vehicle: catchers hidden")
cond("vehicleui", false)
check(upCatcher.shown, "vehicle gone: shown again")
W.combat = false
ns.SetPanelOpen(true)
check(not upCatcher.shown, "panel open: hidden")
ns.SetPanelOpen(false)
check(upCatcher.shown, "panel closed: shown")

-- Jump on a face button's left layer too; a face action on a D-pad base cell.
assert(ns.Face.SetCellEntry("FT", "L", { id = "face:jump", name = "Jump" }))
hold("PADLTRIGGER")
check(press("PAD4", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "L2 + Y -> jump as well")
hold()
local ySlot = ns.Face.Slot("FT", "T")
check(press("PAD4", true) == "use " .. ySlot and press("PAD4", false) == "release " .. ySlot, "Y base keeps its entry")
-- Window open: the router lets go of every key, but Face.planKeys keeps the keys it would route and the shadow slots
-- stay, so Glyphs keeps drawing the bindings; the header's state driver still says when a vehicle takes the bar.
local header = frames.ForeverControllerTweaksFaceHeader
check(ns.Face.planKeys[4] == "PAD4" and header.attrs["ps-key4"] == "PAD4" and ns.Face.planKeys[5] == "PADDUP", "window closed: the plan is the router's keys")
ns.SetPanelOpen(true)
check(count() == 0 and header.attrs["ps-key4"] == nil and header.attrs["ps-key5"] == nil and not header.attrs["ps-enabled"], "window open: no router keys")
check(topRouter.attrs["ps-action-top"] == nil and topRouter.attrs["ps-key"] == nil, "window open: Y's router aims at nothing")
check(ns.Face.planKeys[4] == "PAD4" and ns.Face.planKeys[5] == "PADDUP" and ns.Face.Slot("FT", "T") == ySlot, "window open: the plan and Y's shadow slot stay")
assert(ns.Face.SetCellEntry("FR", "T", { id = "face:jump", name = "Jump" }))
check(ns.Face.planKeys[2] == "PAD2" and header.attrs["ps-key2"] == nil, "window open: an edit joins the plan, still unrouted")
assert(ns.Face.SetCellEntry("FR", "T", nil))
check(ns.Face.planKeys[2] == nil, "window open: a cleared cell leaves the plan")
check(header.attrs["state-face"] == "routed", "window open: the state reads routed")
W.combat = true
cond("vehicleui", true)
check(header.attrs["state-face"] == "native", "window open in a vehicle: the state reads native")
cond("vehicleui", false)
W.combat = false
ns.SetPanelOpen(false)
check(header.attrs["ps-key4"] == "PAD4" and topRouter.attrs["ps-action-top"] == ySlot and count() > 0, "window closed: routed again")
hold("PADRTRIGGER")
check(press("PAD4", true) == "/click " .. name("RightCenteredAnchorRightBar", 6) .. " LeftButton 1", "R2 + Y stays native")
assert(ns.Face.SetCellEntry("DD", "T", { id = "face:interact", name = "Interact" }))
hold()
check(press("PADDDOWN", true) == "/click " .. name(TOP, 5) .. " LeftButton 1", "down -> interact")
check(frames.ForeverControllerTweaksDpadDown.attrs["ps-entry-top"] == nil, "a face action is a click, not macro text")

-- The reported case: a macro on L2 + Down while Down's base cell is routed. Since 11.0.2 a macro can't /click a
-- button that runs another macro (dropped without an error), so the router fires that native slot itself, press
-- and release, as Blizzard's button would. A spell there still goes through the native button (flyout radial, dent).
local leftDown, rightDown = actionBars.leftBar.actionButtons[4], actionBars.rightBar.actionButtons[4]
leftDown.id, rightDown.id = 260, 284
slots[260] = { kind = "macro", id = 2, name = "Heal" }
slots[284] = { kind = "spell", id = 133 }
hold("PADLTRIGGER")
check(press("PADDDOWN", true) == "use 260", "L2 + down, a macro in the native slot: fired as its action slot")
check(frames.ForeverControllerTweaksDpadDown.attrs.checkmouseovercast == true, "with the cast checks Blizzard's buttons use")
hold()
check(press("PADDDOWN", false) == "release 260", "its release on the same slot")
hold("PADRTRIGGER")
check(press("PADDDOWN", true) == "/click " .. name("RightCenteredAnchorRightBar", 4) .. " LeftButton 1", "R2 + down, a spell: the native button")
check(press("PADDDOWN", false) == "/click " .. name("RightCenteredAnchorRightBar", 4) .. " LeftButton", "spell release on the native button")
hold("PADLTRIGGER", "PADRTRIGGER")
check(press("PADDDOWN", true) == "/click " .. name("BottomCenteredAnchorBottomBar", 4) .. " LeftButton 1", "an empty slot (ID 0): the native button")
-- A face action routed on the macro's layer wins over the slot under it, which that page gives up.
onPage("leftBar", 1)
slots[leftDown.id] = { kind = "macro", id = 2, name = "Heal" }
assert(ns.Face.SetCellEntry("DD", "L", { id = "face:jump", name = "Jump" }))
hold("PADLTRIGGER")
check(slots[leftDown.id] == nil and press("PADDDOWN", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "a routed cell on that layer still wins")
assert(ns.Face.SetCellEntry("DD", "L", nil))
-- A face button's modified layer has the same native replay.
slots[actionBars.leftBar.actionButtons[6].id] = { kind = "macro", id = 2, name = "Heal" }
check(press("PAD4", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "L2 + Y: its routed Jump")
actionBars.leftBar.actionButtons[8].id, slots[264] = 264, { kind = "macro", id = 2, name = "Heal" }
check(press("PAD1", true) == "use 264", "L2 + A, a macro under a moved face: its action slot")
hold()

-- A cell's entry gives way to a stance bar Blizzard shows on that layer.
W.cvars.GamepadStanceBarOverride = "2"
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
form(true)
actionBars.stanceBar.shown = true
hold("PADLTRIGGER")
actionBars.stanceBar.actionButtons[2].id, slots[2] = 2, { kind = "macro", id = 2, name = "Heal" }
check(press("PADDUP", true) == "use 2", "stance shown: the stance slot wins, its macro fired as its action slot")
actionBars.stanceBar.actionButtons[2].id, slots[2] = nil, nil
actionBars.stanceBar.shown = false
-- Its page is known (the left bar shows page 1), so a hidden stance bar still takes the layer, as Blizzard decides.
check(press("PADDUP", true) == "/click " .. name("TopCenteredAnchorStanceBar", 2) .. " LeftButton 1", "stance hidden, on its page: still the stance slot")
form(false)
check(press("PADDUP", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "stance gone: the cell again")

-- In combat nothing changes; nil gives the cells back.
check(not ns.Face.SetCellEntry("DU", "L", nil), "combat: refused")
W.combat = false
W.cvars.GamepadStanceBarOverride = "1"
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
for _, cell in ipairs({ { "DU", "L" }, { "FT", "L" }, { "DD", "T" } }) do assert(ns.Face.SetCellEntry(cell[1], cell[2], nil)) end
check(not W.bindings.PADDUP and not W.bindings.PADDDOWN and W.bindings.PAD4, "cells given back: D-pad native, Y keeps its base entry")
check(ns.Face.Catcher("DU", "L") == nil and not upCatcher.shown, "given back: its catcher is off")
check(ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].DU == nil and ns.Face.CellEntry("FT", "T").id == "spell:133", "empty rows dropped, base entry kept")

-- Back and Inspect were FCT: macros, whose press and release run in the same instant; old placements move to routed
-- cells once (with the Gamepad UI on), and the old macro goes through the registry.
GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, id) return 181 + (page - 1) * 32 + id end }
macros[#macros + 1] = { "PS:Back", 1, "/click X" }
ns.db.macros = ns.db.macros or {}
ns.db.macros["PS:Back"] = { id = "game:back", chars = { ["Player-0-Ann"] = true } }
local backSlot = 181 + 32 + 8 + 7
W.slots[backSlot] = { kind = "macro", id = #macros, name = "PS:Back" }
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].DD = { L = { id = "game:inspect", name = "Inspect", kind = "game" } }
ns.db.chars["Player-0-Ann"].legacyFaceDone = nil
onPage("leftBar", 2)
ns.Fire("PLAYER_ENTERING_WORLD")
-- Gives a cell back on every page.
local function clearCell(code, layer) for page = 1, 3 do assert(ns.Face.SetCellEntry(code, layer, nil, page)) end end
local function hasMacro(macroName)
	for _, m in ipairs(macros) do if m[1] == macroName then return true end end
end
check(ns.Face.CellEntry("FR", "L", 2).id == "face:back" and ns.Face.CellEntry("FR", "L", 2).kind == "face" and ns.Face.CellEntry("FR", "L", 1) == nil, "page 2 L2 + Circle macro slot -> routed Back cell on page 2")
check(W.slots[backSlot] == nil and not hasMacro("PS:Back") and ns.db.macros["PS:Back"] == nil, "slot cleared, PS:Back deleted")
check(ns.Face.CellEntry("DD", "L").id == "face:inspect" and ns.Face.CellEntry("DD", "L").kind == "face", "old cell id -> the face action")
check(ns.db.chars["Player-0-Ann"].legacyFaceDone, "done once per character")
hold("PADLTRIGGER")
check(press("PAD2", true) == "/click " .. name(TOP, 7) .. " LeftButton 1", "L2 + Circle presses Back")
check(lastDebug():find("right down left " .. name(TOP, 7), 1, true), "debug line for the routed click")
hold()
check(press("PAD2", false) == "/click " .. name(TOP, 7) .. " LeftButton", "and releases it on release")
local backCatcher = ns.Face.Catcher("FR", "L")
backCatcher.hooks.OnClick(backCatcher, "LeftButton", false)
check(lastDebug():find("face catcher FR/L LeftButton up: /click " .. name(TOP, 7), 1, true), "debug line for a catcher click")
W.slots[backSlot] = { kind = "spell", id = 133 }
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[backSlot].id == 133, "migration doesn't run again")
W.slots[backSlot] = nil
clearCell("FR", "L")
clearCell("DD", "L")

-- An unregistered PS:Back from a build before the registry (body "/click <Back>", a release Back ignores): adopted
-- because the addon wrote it word for word, then moved and deleted like a registered one.
macros[#macros + 1] = { "PS:Back", 1, "/click " .. name(TOP, 7) }
W.slots[backSlot] = { kind = "macro", id = #macros, name = "PS:Back" }
ns.db.chars["Player-0-Ann"].legacyFaceDone = nil
ns.Fire("PLAYER_ENTERING_WORLD")
check(ns.Face.CellEntry("FR", "L", 2).id == "face:back" and W.slots[backSlot] == nil and not hasMacro("PS:Back") and ns.db.macros["PS:Back"] == nil, "old-build PS:Back: adopted, routed, deleted")
clearCell("FR", "L")
-- A PS:Back with the player's own text is theirs: left on its slot, and they're told in chat.
macros[#macros + 1] = { "PS:Back", 1, "/stopcasting\n/cleartarget" }
W.slots[backSlot] = { kind = "macro", id = #macros, name = "PS:Back" }
ns.db.chars["Player-0-Ann"].legacyFaceDone = nil
local said = #printed
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[backSlot].name == "PS:Back" and hasMacro("PS:Back") and ns.db.macros["PS:Back"] == nil and ns.Face.CellEntry("FR", "L", 2) == nil, "foreign PS:Back: untouched, not registered")
check(#printed == said + 1 and printed[#printed]:find("PS:Back on page 2", 1, true) and printed[#printed]:find("left as is", 1, true), "the player is told once in chat")
ns.Fire("PLAYER_ENTERING_WORLD")
check(#printed == said + 1, "not told again")
W.slots[backSlot] = nil
table.remove(macros)

-- A Clear refused (the cursor holds something): the 96 slots aren't scanned again on the next applies, only the
-- refused slot is tried again until it works.
macros[#macros + 1] = { "PS:Back", 1, "/click X" }
ns.db.macros["PS:Back"] = { id = "game:back", chars = { ["Player-0-Ann"] = true } }
W.slots[backSlot] = { kind = "macro", id = #macros, name = "PS:Back" }
ns.db.chars["Player-0-Ann"].legacyFaceDone = nil
W.cursor = { kind = "item", id = 1 }
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[backSlot] and ns.Face.CellEntry("FR", "L", 2).id == "face:back" and not ns.db.chars["Player-0-Ann"].legacyFaceDone, "cursor held: routed, the slot kept, not done")
local realAdopt, scans = ns.Actions.AdoptLegacy, 0
ns.Actions.AdoptLegacy = function(...) scans = scans + 1 return realAdopt(...) end
said = #printed
ns.Fire("PLAYER_ENTERING_WORLD")
check(scans == 0 and W.slots[backSlot] and #printed == said, "next apply: no scan, no chat line, the slot still refused")
W.cursor = nil
ns.Fire("PLAYER_ENTERING_WORLD")
check(scans == 0 and W.slots[backSlot] == nil and not hasMacro("PS:Back") and ns.db.chars["Player-0-Ann"].legacyFaceDone, "cursor free: only that slot cleared, done")
ns.Actions.AdoptLegacy = realAdopt
clearCell("FR", "L")
onPage("leftBar", 1)

-- A routed entry empties the cell's storage slot on the page being edited, whatever it holds; the other pages keep
-- their slots, the addon's own FCT: macros too (they are those pages' actions now).
local function storage(page, layer, key) return 181 + (page - 1) * 32 + ({ T = 0, L = 8, R = 16, B = 24 })[layer] + key end
local under1, under2, under3 = storage(1, "L", 7), storage(2, "L", 7), storage(3, "L", 7)
local back = ns.Actions.Find("face:back")
W.slots[under1], W.slots[under3] = { kind = "spell", id = 133 }, { kind = "spell", id = 133 }
assert(ns.Actions.Assign(under2, ns.Actions.Find("game:cleartarget")))
check(hasMacro("FCT:ClearTarget") and ns.Actions.Ours(under2) and not ns.Actions.Ours(under1), "Clear target placed as the addon's FCT: macro")
check(select(2, ns.Face.SetCellEntry("FR", "L", back, 4)) == "unknown page 4" and W.slots[under2], "page out of range: refused")
W.cursor = { kind = "spell", id = 133 }
check(not ns.Face.SetCellEntry("FR", "L", back, 1) and ns.Face.CellEntry("FR", "L") == nil and W.slots[under1] and W.slots[under2], "cursor busy: refused, nothing changed")
W.cursor = nil
assert(ns.Face.SetCellEntry("FR", "L", back, 1))
check(W.slots[under1] == nil and W.slots[under2] and hasMacro("FCT:ClearTarget"), "routed Back on page 1: page 1 emptied, FCT:ClearTarget on page 2 kept")
check(W.slots[under3] and W.slots[under3].id == 133, "the player's spell on page 3 kept")
check(ns.Face.CellEntry("FR", "L", 1).id == "face:back" and ns.Face.CellEntry("FR", "L", 2) == nil and ns.Face.CellEntry("FR", "L", 3) == nil, "the entry is page 1's only")
-- Editing page 2 leaves pages 1 and 3.
local inspect = ns.Actions.Find("face:inspect")
assert(ns.Face.SetCellEntry("FR", "L", inspect, 2))
check(W.slots[under2] == nil and not hasMacro("FCT:ClearTarget") and W.slots[under3].id == 133, "page 2: its slot emptied (the FCT: macro deleted), page 3 kept")
check(ns.Face.CellEntry("FR", "L", 1).id == "face:back" and ns.Face.CellEntry("FR", "L", 2).id == "face:inspect" and ns.Face.CellEntry("FR", "L", 3) == nil, "pages 1 and 3 unchanged")
assert(ns.Face.SetCellEntry("FR", "L", nil, 2))
check(ns.Face.CellEntry("FR", "L", 1).id == "face:back" and ns.Face.CellEntry("FR", "L", 2) == nil, "page 2 given back, page 1 kept")
assert(ns.Face.SetCellEntry("FR", "L", nil))
check(W.slots[under1] == nil and W.slots[under3].id == 133 and (ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].FR or {}).L == nil, "given back: page 1 stays empty, page 3 has its spell, the page list dropped")
W.slots[under1], W.slots[under3] = nil, nil
-- The other way, as the picker does it: the slot is assigned, then the routed cell given back; the slot keeps it.
assert(ns.Face.SetCellEntry("FR", "L", back, 1))
assert(ns.Actions.Assign(under1, ns.Actions.Find("spell:133")))
assert(ns.Face.SetCellEntry("FR", "L", nil))
check(W.slots[under1].id == 133 and ns.Face.CellEntry("FR", "L") == nil, "a slot entry replaces the routed one")

-- Cells routed before this may still have a FCT: macro under them: deleted once per character, D-pad base cells too;
-- the player's own actions there stay.
local dpadTop, yTop = storage(2, "T", 2), storage(1, "T", 6)
assert(ns.Actions.Assign(dpadTop, ns.Actions.Find("game:cleartarget")))
W.slots[yTop] = { kind = "spell", id = 133 }
local list = ns.db.chars["Player-0-Ann"].cells["054c/0ce6"]
list.FR = list.FR or {}
list.FR.L = { id = "face:back", name = "Back", kind = "face" }
list.DU = { T = { id = "face:jump", name = "Jump", kind = "face" } }
ns.db.chars["Player-0-Ann"].routedUnderDone = nil
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[dpadTop] == nil and not hasMacro("FCT:ClearTarget") and ns.db.chars["Player-0-Ann"].routedUnderDone, "login: FCT: macros under routed cells deleted")
check(W.slots[under1].id == 133 and W.slots[yTop], "login: the player's spells kept, face base cells have no storage slot")
W.slots[yTop] = nil
assert(ns.Actions.Assign(dpadTop, ns.Actions.Find("game:cleartarget")))
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.slots[dpadTop], "login cleanup runs once")
assert(ns.Actions.Clear(dpadTop))
W.slots[under1] = nil
list.FR.L, list.DU = nil, nil
if not next(list.FR) then list.FR = nil end
ns.Fire("PLAYER_ENTERING_WORLD")
GamepadActionBarBindingUtil = nil

local function failures()
	local n = 0
	for _, line in ipairs(ns.db.debugLog) do if line:find("face apply failed", 1, true) then n = n + 1 end end
	return n
end
check(failures() == 0, "no apply failed so far")

-- Gamepad UI off: no shadow slot is written (bars 6-8 are the player's then); the owned ones stay as they are.
local yShadow = ns.Face.Slot("FT", "T")
local function snapshot()
	local copy = {}
	for slot, action in pairs(W.slots) do copy[slot] = action end
	return copy
end
local function unchanged(before)
	for slot, action in pairs(W.slots) do if before[slot] ~= action then return false end end
	for slot, action in pairs(before) do if W.slots[slot] ~= action then return false end end
	return true
end
W.ui = false
ns.Fire("CVAR_UPDATE", "InputDeviceInterfaceStyle")
local before = snapshot()
assert(ns.Face.SetCellEntry("FR", "T", { id = "item:6948", name = "Hearthstone" }))
assert(ns.Face.SetCellEntry("FT", "T", nil))
check(unchanged(before) and not W.bindings.PAD4, "off: SetCellEntry and apply write no slot")
check(ns.db.chars["Player-0-Ann"].shadow[yShadow].users[1].id == "spell:133", "off: the owned slot is kept")
W.ui = nil
ns.Fire("CVAR_UPDATE", "InputDeviceInterfaceStyle")
check(ns.Face.Slot("FR", "T") and W.slots[ns.Face.Slot("FR", "T")].id == 6948, "on again: the new entry placed by the apply")
check(W.slots[yShadow] == nil and ns.db.chars["Player-0-Ann"].shadow[yShadow] == nil, "on again: the given-back cell's slot released")
assert(ns.Face.SetCellEntry("FR", "T", nil))
assert(ns.Face.SetCellEntry("FT", "T", { id = "spell:133", name = "Fireball" }))

-- A Lua error in an apply goes to the debug log each time and to chat once, and doesn't freeze the router; after a
-- working apply the next error is told again.
local function routingLines()
	local n = 0
	for _, line in ipairs(printed) do if line:find("button routing skipped an update", 1, true) then n = n + 1 end end
	return n
end
local realFace = ns.Layout.Face
local failedBefore, toldBefore = failures(), routingLines()
ns.Layout.Face = function() error("boom") end
ns.Fire("PLAYER_ENTERING_WORLD")
ns.Fire("PLAYER_ENTERING_WORLD")
check(failures() >= failedBefore + 2 and routingLines() == toldBefore + 1, "error: every one in the debug log, one chat line")
check(printed[#printed]:find("%(/reload to retry%): face_spec%.lua:%d+: boom$"), "the chat line names the error and where")
ns.Layout.Face = realFace
W.bindings = {}
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.bindings.PAD4 and ns.Face.State():find("^routed"), "the next apply runs normally")
ns.Layout.Face = function() error("boom") end
ns.Fire("PLAYER_ENTERING_WORLD")
ns.Layout.Face = realFace
ns.Fire("PLAYER_ENTERING_WORLD")
check(routingLines() == toldBefore + 2, "an error after a working apply is told again")

local realShadow = ns.Actions.Shadow
ns.Actions.Shadow = function() error("boom") end
local okSet, whySet = ns.Face.SetCellEntry("FR", "T", { id = "item:6948", name = "Hearthstone" })
ns.Actions.Shadow = realShadow
W.bindings = {}
ns.Fire("PLAYER_ENTERING_WORLD")
check(not okSet and whySet:find("couldn't place") and ns.Face.CellEntry("FR", "T") == nil and W.bindings.PAD4, "SetCellEntry error: refused, router still applies")

-- The key's native slot moved: the catcher follows it to the new slot (out of combat).
local yCatcher = ns.Face.Catcher("FT", "T")
CORE.PAD4 = "GAMEPADACTIONBUTTON3"
ns.Fire("PLAYER_ENTERING_WORLD")
check(yCatcher.parent == actionBars.topBar.actionButtons[3] and yCatcher.anchor == actionBars.topBar.actionButtons[3] and ns.Face.Catcher("FT", "T") == yCatcher, "re-parented to the new slot")
CORE.PAD4 = "GAMEPADACTIONBUTTON6"
ns.Fire("PLAYER_ENTERING_WORLD")
check(yCatcher.parent == actionBars.topBar.actionButtons[6], "and back")

-- Cell reads are cached until the layout, the device or the character changes.
local realCurrent, lookups = ns.Device.Current, 0
ns.Device.Current = function() lookups = lookups + 1; return realCurrent() end
for _ = 1, 64 do ns.Face.CellEntry("FT", "T") end
check(lookups == 0, "64 reads: no lookup")
ns.Device.Current = function() return { key = "045e/0b13" } end
check(ns.Face.CellEntry("FT", "T"), "another pad: still the cached cells until told")
ns.Fire("FCT_LAYOUT_CHANGED", "device")
check(ns.Face.CellEntry("FT", "T").id == "spell:133", "another pad id: the character's profile, its cells")
local ann = ns.db.chars["Player-0-Ann"]
ann.profiles.p9, ann.profile = { name = "Xbox", roles = {}, face = {} }, "p9"
ns.Fire("FCT_LAYOUT_CHANGED", "device")
check(ns.Face.CellEntry("FT", "T") == nil, "profile switch: that profile's cells (none)")
local ySlot = ns.Actions.ShadowSlot("FT", "T", "spell:133")
check(ySlot and W.slots[ySlot].id == 133 and ns.db.chars["Player-0-Ann"].shadow[ySlot], "another pad without cells: the shadow slot is kept")
ns.Device.Current = function() return nil end
ns.Fire("FCT_LAYOUT_CHANGED", "device")
check(W.slots[ySlot].id == 133 and ns.db.chars["Player-0-Ann"].shadow[ySlot], "pad unplugged: the shadow slot is kept")
ann.profile = "054c/0ce6"
ns.Device.Current = realCurrent
ns.Fire("FCT_LAYOUT_CHANGED", "device")
check(ns.Face.CellEntry("FT", "T").id == "spell:133" and ns.Face.Slot("FT", "T") == ySlot, "back: its cells again, on the same slot")

-- Back paddles: a paddle without a role routes its cells per layer through the same snippet; a layer without a cell
-- does nothing (a paddle has no crossbar slot), and a paddle with a role stays native with its cells kept.
local pad = { key = "054c/0ce6", raw = { P1 = { button = 16 }, P2 = { button = 17 } } }
ns.Device.Current = function() return pad end
ns.Fire("FCT_LAYOUT_CHANGED", "device")
local paddle1, faceHeader = frames.ForeverControllerTweaksPaddle1, frames.ForeverControllerTweaksFaceHeader
check(paddle1 and paddle1.attrs["ps-kind"] == "paddle" and paddle1.attrs.pressAndHoldAction, "paddle routers: made like the others, a dynamic ring aims with the right stick")
check(R("P1", "T", { id = "spell:133", kind = "spell" }) and R("P4", "B", nil) and not R("P5", "T", { id = "face:jump" }), "paddle: every cell routed, no storage slot")
check(not W.bindings.PADPADDLE1 and not W.bindings.PADPADDLE2, "no paddle cells: paddles native")
assert(ns.Face.SetCellEntry("P1", "R", { id = "spell:133", name = "Fireball" }, 1))
assert(ns.Face.SetCellEntry("P1", "L", { id = "face:interact", name = "Interact" }, 1))
assert(ns.Face.SetCellEntry("P1", "T", { id = "face:jump", name = "Jump" }, 1))
check(W.bindings.PADPADDLE1 and W.bindings.PADPADDLE1.click == "ForeverControllerTweaksPaddle1:LeftButton" and W.bindings.PADPADDLE1.priority == false, "PADPADDLE1 bound to its router, non-priority")
check(not W.bindings.PADPADDLE2 and faceHeader.attrs["ps-key9"] == "PADPADDLE1" and faceHeader.attrs["ps-key4"] == "PAD4", "a paddle without cells stays native; paddle keys after the crossbar keys (Glyphs reads 1-8)")
check(ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P1.R.id == "spell:133", "stored next to the face cells, per character and pad")
check(lastDebug():find("P1(PADPADDLE1) PADPADDLE1=Jump PADPADDLE1/L=Interact PADPADDLE1/R=Fireball", 1, true), "debug line for the paddle")
local pShadow = ns.Face.Slot("P1", "R")
check(pShadow and W.slots[pShadow].id == 133 and ns.Face.Catcher("P1", "R") == nil, "slot kind: a shadow slot, no catcher (no crossbar slot)")
check(pShadow == ns.Face.Slot("FT", "T") and #ns.db.chars["Player-0-Ann"].shadow[pShadow].users == 2, "slot kind: Fireball on Y and on the paddle share one slot")
hold("PADRTRIGGER")
check(press("PADPADDLE1", true) == "use " .. pShadow and ns.Face.Pressed("P1", "R"), "RT + paddle 1: UseAction on the shadow slot")
hold()
check(press("PADPADDLE1", false) == "release " .. pShadow, "release: ReleaseAction on the same slot")
check(press("PADPADDLE1", true) == "/click " .. name(TOP, 8) .. " LeftButton 1" and press("PADPADDLE1", false) == "/click " .. name(TOP, 8) .. " LeftButton", "paddle 1 alone: Jump down and up")
hold("PADLTRIGGER")
check(press("PADPADDLE1", true) == "/click " .. name(TOP, 5) .. " LeftButton 1", "LT + paddle 1: Interact")
hold("PADLTRIGGER", "PADRTRIGGER")
check(press("PADPADDLE1", true) == false and press("PADPADDLE1", false) == false, "LT+RT + paddle 1: no bottom cell, nothing fires")
hold()
actionBars.friendlyTargetingBar.shown = true
check(press("PADPADDLE1", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "a shown targeting bar doesn't take a paddle's press")
actionBars.friendlyTargetingBar.shown = false
-- An override bar has no slot on a paddle, so it never takes a paddle's press; an unresolved one pauses every routed key.
W.cvars.GamepadStanceBarOverride = "2"
for _, b in ipairs(actionBars.stanceBar.actionButtons) do b.protected = false end
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
form(true)
actionBars.stanceBar.shown = true
hold("PADLTRIGGER")
check(W.bindings.PADPADDLE1 == nil, "unresolved stance bar in a form: every routed key native, paddles too")
form(false)
W.combat = false
for _, b in ipairs(actionBars.stanceBar.actionButtons) do b.protected = true end
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
W.combat = true
form(true)
check(press("PADPADDLE1", true) == "/click " .. name(TOP, 5) .. " LeftButton 1", "stance shown on LT's layer: the paddle keeps its cell")
actionBars.stanceBar.shown = false
form(false)
-- Vehicles, override and possess bars and pet battles: native, in combat too.
for _, c in ipairs({ "vehicleui", "overridebar", "possessbar", "bonusbar:5", "petbattle" }) do
	cond(c, true)
	check(W.bindings.PADPADDLE1 == nil, c .. ": paddle unbound in combat")
	cond(c, false)
	check(W.bindings.PADPADDLE1, c .. " over: paddle bound again")
end
check(not ns.Face.SetCellEntry("P1", "B", nil), "combat: no change")
W.combat = false
W.cvars.GamepadStanceBarOverride = "1"
ns.Fire("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED")
hold()
-- Macro text when no shadow slot can be placed, as on any routed cell.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P2 = { B = { id = "spell:133", name = "Fireball", kind = "spell" } }
W.cursor = { kind = "item" }
ns.Fire("PLAYER_ENTERING_WORLD")
hold("PADLTRIGGER", "PADRTRIGGER")
check(press("PADPADDLE2", true) == "/cast Fireball" and press("PADPADDLE2", false) == "", "paddle 2, both triggers: macro text fallback")
W.cursor = nil
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P2 = nil
ns.Fire("PLAYER_ENTERING_WORLD")
hold()
-- A role: the paddle outputs that modifier's key, so PADPADDLE1 goes native; its cells stay stored, their shadow slot
-- is given back, and new entries wait for None.
assert(ns.Layout.SetRole("P1", "leftmod"))
check(not ns.Face.PaddleFree("P1") and W.bindings.PADPADDLE1 == nil, "role: paddle 1 unbound")
check(ns.Face.CellEntry("P1", "R").id == "spell:133" and ns.Face.CellEntry("P1", "T").id == "face:jump", "role: the cells are kept")
check(ns.Face.Slot("P1", "R") == nil and W.slots[pShadow].id == 133 and ns.Actions.ShadowSlot("FT", "T", "spell:133") == pShadow and #ns.db.chars["Player-0-Ann"].shadow[pShadow].users == 1, "role: the paddle lets go of the shared slot, Y keeps it")
local noRole, roleWhy = ns.Face.SetCellEntry("P1", "B", { id = "face:jump", name = "Jump" })
check(not noRole and roleWhy:find("role") and ns.Face.CellEntry("P1", "B") == nil, "role: a new entry is refused")
assert(ns.Face.SetCellEntry("P1", "T", nil))
assert(ns.Layout.SetRole("P1", "none"))
check(ns.Face.PaddleFree("P1") and W.bindings.PADPADDLE1 and ns.Face.CellEntry("P1", "R").id == "spell:133" and ns.Face.CellEntry("P1", "T") == nil, "None again: bound, cells back (the cleared one stays cleared)")
pShadow = ns.Face.Slot("P1", "R")
hold("PADRTRIGGER")
check(pShadow and W.slots[pShadow].id == 133 and press("PADPADDLE1", true) == "use " .. pShadow, "None again: the shadow slot placed again")
hold()
-- A paddle this pad doesn't have (no raw source) never routes; a pad without paddles keeps PADPADDLEn native.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P3 = { T = { id = "face:jump", name = "Jump", kind = "face" } }
ns.Fire("PLAYER_ENTERING_WORLD")
check(not ns.Face.PaddleFree("P3") and W.bindings.PADPADDLE3 == nil and not ns.Face.SetCellEntry("P3", "L", { id = "face:jump", name = "Jump" }), "P3 not on this pad: native, refused")
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P3 = nil
for _, layer in ipairs({ "L", "R" }) do assert(ns.Face.SetCellEntry("P1", layer, nil)) end
check(W.bindings.PADPADDLE1 == nil and faceHeader.attrs["ps-key9"] == nil and ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].P1 == nil, "cells given back: paddle native, row dropped")
ns.Device.Current = realCurrent
ns.Fire("FCT_LAYOUT_CHANGED", "device")

-- Stick presses (L3, R3): cells like a free paddle's, on every pad, without a role. A stick is bound only while one of
-- its cells holds an entry, so an unused one keeps the game's Auto-run (L3) or Ping (R3); a bar left empty does nothing.
local lstick, rstick = frames.ForeverControllerTweaksLeftStick, frames.ForeverControllerTweaksRightStick
check(lstick.attrs["ps-kind"] == "lstick" and rstick.attrs["ps-kind"] == "rstick" and rstick.attrs.pressAndHoldAction, "stick routers: made like the others, their kind for a ring's Dynamic stick")
check(R("L3", "T", { id = "spell:133", kind = "spell" }) and R("R3", "B", nil), "stick: every cell routed, no storage slot")
check(not W.bindings.PADLSTICK and not W.bindings.PADRSTICK, "no stick cells: both native")
assert(ns.Face.SetCellEntry("R3", "R", { id = "spell:133", name = "Fireball" }, 1))
check(W.bindings.PADRSTICK and W.bindings.PADRSTICK.click == "ForeverControllerTweaksRightStick:LeftButton" and W.bindings.PADRSTICK.priority == false and not W.bindings.PADLSTICK, "a used stick bound to its router, non-priority; the other stays native")
check(faceHeader.attrs["ps-key14"] == "PADRSTICK" and faceHeader.attrs["ps-key4"] == "PAD4", "stick keys after the crossbar and paddle keys")
local rShadow = ns.Face.Slot("R3", "R")
check(rShadow and W.slots[rShadow].id == 133 and ns.Face.Catcher("R3", "R") == nil, "slot kind: its own shadow slot, no catcher")
hold("PADRTRIGGER")
check(press("PADRSTICK", true) == "use " .. rShadow, "RT + R3: the shadow slot")
hold()
check(press("PADRSTICK", false) == "release " .. rShadow and press("PADRSTICK", true) == false, "R3 alone: an empty bar does nothing while R3 is used")
press("PADRSTICK", false)
assert(ns.Face.SetCellEntry("L3", "T", { id = "face:jump", name = "Jump" }, 1))
check(W.bindings.PADLSTICK and press("PADLSTICK", true) == "/click " .. name(TOP, 8) .. " LeftButton 1", "L3: Jump")
press("PADLSTICK", false)
assert(ns.Face.SetCellEntry("R3", "R", nil))
assert(ns.Face.SetCellEntry("L3", "T", nil))
check(W.bindings.PADRSTICK == nil and W.bindings.PADLSTICK == nil and ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].R3 == nil, "cleared: both native again, row dropped")

-- Touchpad (TP): the right half of the click arrives as PAD6, routed like a stick press: bound only while a cell holds
-- an entry. The left half (PADBACK) is never ours.
local touchpad = frames.ForeverControllerTweaksTouchpad
check(touchpad and touchpad.attrs["ps-kind"] == "dpad" and touchpad.attrs.pressAndHoldAction, "touchpad router: made like the others")
check(R("TP", "L", { id = "spell:133", kind = "spell" }) and R("TP", "T", nil), "touchpad: every cell routed, no storage slot")
check(not W.bindings.PAD6 and not W.bindings.PADBACK, "no touchpad cells: nothing bound")
assert(ns.Face.SetCellEntry("TP", "R", { id = "spell:133", name = "Fireball" }, 1))
check(W.bindings.PAD6 and W.bindings.PAD6.click == "ForeverControllerTweaksTouchpad:LeftButton" and W.bindings.PAD6.priority == false and not W.bindings.PADBACK, "a used touchpad: PAD6 bound to its router, PADBACK left alone")
check(faceHeader.attrs["ps-key15"] == "PAD6", "the touchpad key after the stick keys")
local tShadow = ns.Face.Slot("TP", "R")
check(tShadow and W.slots[tShadow].id == 133 and ns.Face.Catcher("TP", "R") == nil, "touchpad slot kind: its own shadow slot, no catcher")
hold("PADRTRIGGER")
check(press("PAD6", true) == "use " .. tShadow, "RT + touchpad: the shadow slot")
hold()
check(press("PAD6", false) == "release " .. tShadow and press("PAD6", true) == false, "touchpad alone: an empty bar does nothing while it is used")
press("PAD6", false)
assert(ns.Face.SetCellEntry("TP", "R", nil))
check(W.bindings.PAD6 == nil and ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].TP == nil, "touchpad cleared: unbound again, row dropped")

-- Auto-run (a whole-button bind entry): only on a button without crossbar slots, on all four of its bars, the key bound
-- to the game's command by the header instead of the router; dropped in vehicles (in combat too) and with a role.
local AUTORUN = { id = "bind:autorun", name = "Auto-run" }
local refused, refusedWhy = ns.Face.SetCellEntry("DU", "L", AUTORUN, 1)
check(not refused and refusedWhy == ns.Actions.WHOLE_NOTE and not ns.Face.SetCellEntry("FB", "T", AUTORUN), "Auto-run: refused on a D-pad or face button, with the reason")
check(ns.Face.WholeAllowed("R3") and ns.Face.WholeAllowed("P1") and ns.Face.WholeAllowed("TP") and not ns.Face.WholeAllowed("DU"), "whole-button buttons: paddles, sticks, touchpad")
assert(ns.Face.SetCellEntry("R3", "R", { id = "spell:133", name = "Fireball" }))
assert(ns.Face.SetCellEntry("R3", "L", AUTORUN))
local allFour = true
for _, layer in ipairs({ "T", "L", "R", "B" }) do allFour = allFour and ns.Face.CellEntry("R3", layer).id == "bind:autorun" and ns.Face.CellEntry("R3", layer).kind == "bind" end
check(allFour, "Auto-run on R3: every bar holds it, the Fireball bar too")
check(W.bindings.PADRSTICK.command == "TOGGLEAUTORUN" and W.bindings.PADRSTICK.priority == false and faceHeader.attrs["ps-cmd14"] == "TOGGLEAUTORUN", "R3 bound to the game's command, non-priority")
hold("PADRTRIGGER")
check(press("PADRSTICK", true) == "command TOGGLEAUTORUN", "RT + R3: the same command (a binding knows no bar)")
hold()
check(ns.Face.Slot("R3", "R") == nil, "the Fireball's shadow slot given back")
W.combat = true
for _, c in ipairs({ "vehicleui", "petbattle" }) do
	cond(c, true)
	check(W.bindings.PADRSTICK == nil, c .. ": Auto-run unbound in combat")
	cond(c, false)
	check(W.bindings.PADRSTICK and W.bindings.PADRSTICK.command == "TOGGLEAUTORUN", c .. " over: bound again")
end
W.combat = false
assert(ns.Face.SetCellEntry("R3", "B", { id = "spell:133", name = "Fireball" }))
check(ns.Face.CellEntry("R3", "B").id == "spell:133" and ns.Face.CellEntry("R3", "T") == nil and ns.Face.CellEntry("R3", "L") == nil, "another action on one bar: Auto-run leaves every bar")
check(W.bindings.PADRSTICK.click == "ForeverControllerTweaksRightStick:LeftButton" and faceHeader.attrs["ps-cmd14"] == nil, "R3 back on its router")
assert(ns.Face.SetCellEntry("R3", "T", AUTORUN))
assert(ns.Face.SetCellEntry("R3", "R", nil))
check(W.bindings.PADRSTICK == nil and ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].R3 == nil, "cleared on one bar: every bar cleared, R3 native again")
-- A synced copy holding it on one bar only still takes the whole key.
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].TP = { B = { id = "bind:autorun", name = "Auto-run", kind = "bind" }, T = { id = "spell:133", name = "Fireball", kind = "spell" } }
ns.Fire("PLAYER_ENTERING_WORLD")
check(W.bindings.PAD6 and W.bindings.PAD6.command == "TOGGLEAUTORUN", "Auto-run on one bar of a synced copy: the whole key")
ns.db.chars["Player-0-Ann"].cells["054c/0ce6"].TP = nil
ns.Fire("PLAYER_ENTERING_WORLD")
-- A paddle: bound while it has no role, dropped with one.
ns.Device.Current = function() return pad end
ns.Fire("FCT_LAYOUT_CHANGED", "device")
assert(ns.Face.SetCellEntry("P2", "T", AUTORUN))
check(W.bindings.PADPADDLE2 and W.bindings.PADPADDLE2.command == "TOGGLEAUTORUN", "free paddle: Auto-run")
assert(ns.Layout.SetRole("P2", "leftmod"))
check(W.bindings.PADPADDLE2 == nil and ns.Face.CellEntry("P2", "L").id == "bind:autorun", "a role: unbound, kept stored")
assert(ns.Layout.SetRole("P2", "none"))
check(W.bindings.PADPADDLE2 and W.bindings.PADPADDLE2.command == "TOGGLEAUTORUN", "None again: Auto-run back")
assert(ns.Face.SetCellEntry("P2", "T", nil))
check(W.bindings.PADPADDLE2 == nil, "paddle cleared")
ns.Device.Current = realCurrent
ns.Fire("FCT_LAYOUT_CHANGED", "device")

-- Debug off: no route attribute, no new lines.
SlashCmdList.FOREVERCONTROLLERTWEAKS("debug off")
local lines = #ns.db.debugLog
hold()
press("PAD1", true)
check(#ns.db.debugLog == lines and frames.ForeverControllerTweaksFaceBottom.attrs["ps-debug"] == nil, "debug off: no route line")
SlashCmdList.FOREVERCONTROLLERTWEAKS("debug on")

-- Layout change in combat waits for the end; a window holding the pad waits too.
W.combat = true
assert(ns.Layout.SetFace("top", "back"))
check(W.bindings.PAD2 == nil, "combat: no change yet")
tickAll()
W.combat = false
tickAll()
check(W.bindings.PAD2 and W.bindings.PAD4 and count() == 4, "after combat: all four bound")

-- Gamepad bars missing right after the UI turns on: retried next frame, at most 10 times.
assert(ns.Face.SetCellEntry("FT", "T", nil))
GamepadMainActionBarFrame = nil
ns.Fire("FCT_ACTIVE_CHANGED", true)
check(count() == 0 and #afters == 1, "bars missing: off, one retry queued")
for _ = 1, 20 do
	local fn = table.remove(afters, 1)
	if fn then fn() end
end
check(#afters == 0, "retries stop")
GamepadMainActionBarFrame = { PageUnit = { actionBars = actionBars } }
W.window = true
assert(ns.Layout.Reset())
W.window = nil
tickAll()
check(count() == 0, "reset applied once the pad is free")

-- /fct status: the stance test's inputs for testers, the bare and numbered options side by side.
W.bonus, W.conds["bonusbar:1/2/3/4/5"], W.cvars.GamepadStanceBarOverride = 2, true, "2"
C_ActionBar.HasBonusActionBar = function() return true end
local said = #printed
SlashCmdList.FOREVERCONTROLLERTWEAKS("status")
check(printed[#printed] and printed[#printed]:find("form: GetBonusBarOffset 2, [bonusbar] nil, [bonusbar:1/2/3/4/5] on, HasBonusActionBar true, stance bar on left page 1", 1, true) and #printed > said, "status: the form line")
W.bonus, W.conds["bonusbar:1/2/3/4/5"], C_ActionBar.HasBonusActionBar = 0, nil, nil

io.stdout:write(("face_spec: %d checks passed\n"):format(checks))
