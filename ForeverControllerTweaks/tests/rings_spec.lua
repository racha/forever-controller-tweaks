-- Stubbed WoW check of the action rings: lua tests/rings_spec.lua
-- Rings.lua with the real Core, Layout, Face, Actions and Touch: the stick -> slot pick for 4 and 8 slots and the dead
-- zone, the per-slot attributes for every entry kind, the ring's restricted snippets run in a strict stub environment
-- (open, release pick, toggle, slot tap, catcher, guard), a ring on a routed face cell and on a touch button, in
-- combat too, Healer mode (kinds, attributes, units, pick skips, native copy and its undo, touch), the native sticks
-- (pass and block keep only the aiming stick's twin from the game, open and after the close), deleting a ring
-- clearing every binding, the db repair, the stick keys (a held ring's, a fight's), the flyout pulse block, and the mouse
-- on an open ring (hover, tooltip, click, a held ring's release) with View.lua loaded.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."

local W = { combat = false, conds = {}, held = {}, sticks = {}, bindings = {}, prio = {}, cvars = {}, char = "Ann" }

local function compile(body, env, name)
	if setfenv then return setfenv(assert(loadstring(body, name)), env) end
	return assert(load(body, name, "t", env))
end
local function newtable(...) return { ... } end
local function renv(control)
	return setmetatable({ newtable = newtable, format = string.format, control = control }, { __index = _G })
end
-- The ring frame's environment holds only what WoW's restricted one gives these snippets: a missing name fails.
local RESTRICTED = { math = math, select = select, tostring = tostring, tonumber = tonumber, format = string.format, GetGamePadState = function() return GetGamePadState() end }
-- Units for Healer mode: W.units[token] = "friend" | "dead" | "hostile", missing when absent.
W.units = {}
function RESTRICTED.UnitExists(unit) return W.units[unit] ~= nil end
function RESTRICTED.PlayerCanAssist(unit) return W.units[unit] == "friend" or W.units[unit] == "dead" end
local function strictEnv()
	return setmetatable({}, { __index = function(_, k)
		local v = RESTRICTED[k]
		if v == nil then error("restricted environment has no " .. tostring(k), 2) end
		return v
	end })
end
local function run(env, sig, body, ...) return compile("local " .. sig .. " = ...\n" .. body, env, "snippet")(...) end
-- What WoW's restricted closures pass on (RestrictedExecution.lua: def(SelfScrub(self), scrub(...))): nil, booleans,
-- numbers and strings; anything else, a frame handle included, arrives as nil.
local function scrub(...)
	local n, out = select("#", ...), { ... }
	for i = 1, n do
		local kind = type(out[i])
		if kind ~= "nil" and kind ~= "boolean" and kind ~= "number" and kind ~= "string" then out[i] = nil end
	end
	return (table.unpack or unpack)(out, 1, n)
end
-- RunAttribute's closure: self, then the caller's scrubbed arguments as ...
local function runArgs(env, body, self, ...)
	return compile("local self = ...\nreturn (function(...)\n" .. body .. "\nend)(select(2, ...))", env, "snippet")(self, ...)
end
local function secure(fn, ...)
	local was = W.secure
	W.secure = true
	local results = { fn(...) }
	W.secure = was
	return (table.unpack or unpack)(results)
end

local frames = {}
local Frame = {}
Frame.__index = function(_, k) return Frame[k] or (type(k) == "string" and k:match("^%u") and function() end) or nil end
local function frame(name, template, parent)
	local f = setmetatable({ name = name, attrs = {}, scripts = {}, shown = true, parent = parent, template = template, protected = template and template:find("Secure") ~= nil }, Frame)
	if name then
		_G[name] = f
		frames[name] = f
	end
	f.env = name == "ForeverControllerTweaksRing" and strictEnv() or renv(f)
	return f
end
function Frame:CreateTexture() return frame(nil, nil, self) end
function Frame:RegisterForClicks(...) self.clicks = table.concat({ ... }, ",") end
function Frame:SetAllPoints(target) self.anchor = target end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:GetParent() return self.parent end
function Frame:SetWidth(w) self.w = w end
function Frame:SetHeight(h) self.h = h end
function Frame:SetSize(w, h) self.w, self.h = w, h end
function Frame:GetEffectiveScale() return self.scale or 1 end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameLevel(level) self.level = level end
function Frame:HookScript(s, fn)
	self.hooks = self.hooks or {}
	self.hooks[s] = self.hooks[s] or {}
	table.insert(self.hooks[s], fn)
end
local function hooked(f, s, ...) for _, fn in ipairs(f.hooks and f.hooks[s] or {}) do fn(f, ...) end end
function Frame:Show() if not self.shown then self.shown = true; hooked(self, "OnShow") end end
function Frame:Hide() if self.shown then self.shown = false; hooked(self, "OnHide") end end
function Frame:IsShown() return self.shown end
function Frame:SetShown(on) if on then self:Show() else self:Hide() end end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:GetName() return self.name end
function Frame:GetID() return self.id or 0 end
function Frame:SetScript(s, fn) self.scripts[s] = fn end
function Frame:IsProtected() return self.protected end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:GetFrameRef(k) return self.attrs["frameref-" .. k] end
function Frame:SetAttribute(k, v)
	if W.combat and self.protected and not W.secure then error("ADDON_ACTION_BLOCKED SetAttribute " .. k) end
	self.attrs[k] = v
	hooked(self, "OnAttributeChanged", k, v)
	local stateid = k:match("^state%-(.+)")
	local body = stateid and self.attrs["_onstate-" .. stateid]
	if body then secure(run, self.env, "self,stateid,newstate", body, self, stateid, v) end
end
function Frame:Execute(body)
	if W.combat then error("ADDON_ACTION_BLOCKED Execute") end
	secure(run, self.env, "self", body, self)
end
function Frame:RunAttribute(name, ...)
	assert(W.secure, "RunAttribute outside a snippet")
	return scrub(runArgs(self.env, assert(self.attrs[name], "no snippet " .. name), self, scrub(...)))
end
function Frame:WrapScript(target, script, pre, post)
	target.wraps = target.wraps or {}
	target.wraps[script] = { header = self, pre = pre, post = post }
	if script == "OnClick" then target.wrap = target.wraps[script] end
end
-- Priority bindings (an open ring's) beat the routers' plain ones and give them back when cleared.
function Frame:ClearBindings()
	for _, list in ipairs({ W.bindings, W.prio }) do
		for k, v in pairs(list) do if v.owner == self then list[k] = nil end end
	end
end
function Frame:SetBindingClick(priority, key, name, button) (priority and W.prio or W.bindings)[key] = { owner = self, click = name .. ":" .. button } end
function Frame:SetBinding(priority, key, command)
	if W.combat and not W.secure then error("ADDON_ACTION_BLOCKED SetBinding") end
	(priority and W.prio or W.bindings)[key] = { owner = self, command = command }
end
-- What the stick frames are set up with, kept for the checks.
function Frame:SetFrameStrata(strata) self.strata = strata end
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:EnableMouse(on) self.mouse = on end
function Frame:EnableGamePadButton(on) self.padButtons = on end
function Frame:EnableGamePadStick(on) self.stickOn = on end
function Frame:SetPropagateKeyboardInput(on) self.propagate = on end
function ClearOverrideBindings(f)
	if W.combat then error("ADDON_ACTION_BLOCKED ClearOverrideBindings") end
	f:ClearBindings()
end

-- A click as the secure button runs it: the wrapped pre-snippet in its header's environment, then (when a message
-- came back) the post-snippet. Returns what the button then fires: "type value" or nil.
local function click(button, down, which, mouse)
	local wrap = button.wrap
	local newButton, message = secure(run, wrap.header.env, "self,button,down", wrap.pre, button, mouse or "LeftButton", down)
	if newButton == false then return false end
	local a = button.attrs
	local actionType = a[which or "type"]
	local fired = actionType and (actionType .. " " .. tostring(a.spell or a.item or a.toy or a.macrotext or a.action))
	if wrap.post and message ~= nil then secure(run, wrap.header.env, "self,message,button,down", wrap.post, button, message, mouse or "LeftButton", down) end
	return fired
end
-- A bound key: press (fires type) or release (fires typerelease, as pressAndHoldAction does).
local function press(key, down)
	local b = assert(W.prio[key] or W.bindings[key], "nothing bound to " .. key)
	local name, mouse = b.click:match("^(.-):(.*)$")
	return click(frames[name], down, down and "type" or "typerelease", mouse)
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
local drivers = {}
function RegisterStateDriver(f, state, values)
	if W.combat then error("ADDON_ACTION_BLOCKED RegisterStateDriver") end
	drivers[#drivers + 1] = { f = f, state = state, values = values }
	secure(f.SetAttribute, f, "state-" .. state, evalConditions(values))
end
local function cond(name, on)
	W.conds[name] = on or nil
	for _, d in ipairs(drivers) do
		local v = evalConditions(d.values)
		if d.f.attrs["state-" .. d.state] ~= v then secure(d.f.SetAttribute, d.f, "state-" .. d.state, v) end
	end
end

-- The pad: held buttons and the sticks (1 = left, 2 = right), as GetGamePadState and the mapped state report them.
local INDEX = { PAD1 = 0, PAD2 = 1, PAD3 = 2, PAD4 = 3, PADLSHOULDER = 9, PADRSHOULDER = 10, PADLTRIGGER = 13, PADRTRIGGER = 14 }
function GetGamePadState() return { buttons = W.held, sticks = W.sticks } end
local STICK_NAMES = { [0] = "Movement", [1] = "Camera" }
C_GamePad = {
	ButtonBindingToIndex = function(k) return INDEX[k] end,
	GetDeviceMappedState = function() return { stickCount = 2, buttons = W.held, sticks = W.sticks } end,
	StickIndexToConfigName = function(i) return STICK_NAMES[i] end,
}
local function aim(degrees, length)
	local a = math.rad(degrees)
	W.sticks = { { x = 0, y = 0 }, { x = (length or 1) * math.sin(a), y = (length or 1) * math.cos(a) } }
end
function IsKeyDown() return false end

function GetBindingAction() return "" end
Enum = { BindingContext = { GamepadModeInGameCore = 9 }, SpellBookSpellBank = { Player = 0, Pet = 1 } }
function GetCVar(k) return W.cvars[k] end
function GetCVarBool(k) return W.cvars[k] == "1" end
W.writes = {}
function SetCVar(k, v)
	W.writes[#W.writes + 1] = k .. "=" .. v
	W.cvars[k] = v
	return true
end
function InCombatLockdown() return W.combat end
function GetTime() return 0 end
function date() return "00:00:00 " end
function UnitName() return W.char end
function UnitGUID(unit) if unit == "player" then return "Player-0-" .. W.char end end
function GetNormalizedRealmName() return "Realm" end
local printed = {}
function print(msg) printed[#printed + 1] = msg end
SlashCmdList = {}
local afters = {}
C_Timer = { NewTicker = function() return { Cancel = function() end } end, After = function(_, fn) afters[#afters + 1] = fn end }
InputUtil = { IsGamepadUIEnabled = function() return true end }
GamepadSharedUtility = { InputBindingManager = { IsOnlyCoreBindingSetActive = function() return true end } }

-- The catalog: Fireball (one rank), Holy Light (two ranks), a usable bag item, a toy, a mount, an equipment set, a
-- macro, an addon's CLICK binding and an addon's Lua binding.
local ns = {}
local BOOK = { { spellID = 133, name = "Fireball", subName = "" }, { spellID = 635, name = "Holy Light", subName = "Rank 1" }, { spellID = 639, name = "Holy Light", subName = "Rank 2" } }
C_SpellBook = {
	GetNumSpellBookSkillLines = function() return 1 end,
	GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
	GetSpellBookItemInfo = function(slot, bank) if bank == 0 then return BOOK[slot] end end,
	IsSpellBookItemPassive = function() return false end,
	HasPetSpells = function() return 0 end,
}
C_Spell = { GetSpellName = function(id) return ({ [133] = "Fireball", [4321] = "Swift Horse", [150544] = "Summon Random Favorite Mount" })[id] end }
C_Item = { GetItemSpell = function(id) return id == 6948 and "Hearth" end }
C_Container = {
	GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
	GetContainerItemInfo = function() return { itemID = 6948, itemName = "Hearthstone", iconFileID = 11 } end,
}
C_ToyBox = { GetNumFilteredToys = function() return 1 end, GetToyFromIndex = function() return 54452 end, GetToyInfo = function(id) if id == 54452 then return id, "Ethereal Portal", 22 end end }
function PlayerHasToy() return true end
C_MountJournal = {
	GetMountIDs = function() return { 7 } end,
	GetMountInfoByID = function(id) if id == 7 then return "Horse", 4321, 33, false, true, 0, false, false, nil, false, true end end,
}
C_EquipmentSet = { GetEquipmentSetIDs = function() return { 1 } end, GetEquipmentSetInfo = function(id) if id == 1 then return "PvP", 44 end end }
local macros = { { "My Macro", 55, "/cast Fireball\n/say hi" } }
function GetNumMacros() return #macros, 0 end
function GetMacroInfo(i) local m = macros[i]; if m then return m[1], m[2], m[3] end end
function GetMacroBody(i) local m = macros[i]; return m and m[3] end
local BINDINGS = { { "CLICK MyAddonButton:LeftButton", "MyAddon" }, { "MYADDON_LUA", "MyAddon" } }
function GetNumBindings() return #BINDINGS end
function GetBinding(i) return BINDINGS[i][1], BINDINGS[i][2] end
function issecurevariable(name) return not tostring(name):find("MyAddon", 1, true) and not tostring(name):find("MYADDON", 1, true) and not tostring(name):find("CLICK", 1, true), "MyAddon" end
C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return 181 end }
C_ActionBar = { HasAction = function() return false end, GetActionText = function() end }
function GetActionInfo() end
function GetCursorInfo() end

-- Blizzard's top bar: the reserved face buttons the routers and face entries click.
local top = { actionButtons = {} }
for i = 1, 8 do top.actionButtons[i] = frame("TopButton" .. i, "SecureActionButtonTemplate") end
GamepadMainActionBarFrame = { PageUnit = { actionBars = { topBar = top } } }
-- Routed cells with a crossbar slot are per page: the router reads the page from the top bar button's ID (page 1).
local PAGE_UTIL = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, id) return 181 + (page - 1) * 32 + id end }
GamepadActionBarBindingUtil = PAGE_UTIL
for i, b in ipairs(top.actionButtons) do
	b.id = PAGE_UTIL.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(1, i)
	function b.GetGamepadPageUnitSlotID() return i end
end

local function loadAddonFile(file) assert(loadfile(dir .. "/" .. file))("ForeverControllerTweaks", ns) end
loadAddonFile("Core.lua")
loadAddonFile("Layout.lua")
ns.Device = { Current = function() return { key = "054c/0ce6" } end, SwapTargets = function() return false end }
ns.SlotView = { New = function(parent)
	local view = frame(nil, nil, parent)
	function view:SetSlot(slot, icon) self.slot, self.fallback = slot, icon end
	function view:SetSpell() end
	view.text = frame(nil, nil, view)
	return view
end, HealerBadge = function(f, shown) f.badge = shown end, RingMarker = function(f, shown) f.marker = shown end, AfterBadge = function() end, EntryAfter = function() end, EntrySpell = function() end }
-- The cast fill, recorded: what it was made on and which spell each icon reports (SlotView.CastFill does the drawing).
local castFills = {}
function ns.SlotView.CastFill(parent, anchor, spellOf)
	local fill = { parent = parent, anchor = anchor, spellOf = spellOf, refreshes = 0 }
	function fill:Refresh(join) self.refreshes, self.joined = self.refreshes + 1, join end
	castFills[#castFills + 1] = fill
	return fill
end
-- As SlotView's: a ring entry wears the marker unless the setting is off or that ring is open; it shows the ring's live
-- icon.
function ns.SlotView.MarksRing(entry)
	local id = entry and entry.kind == "ring" and tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if not id or ns.db and ns.db.ringMarker == false then return false end
	return not (ns.Rings and ns.Rings.IsOpen(id))
end
function ns.SlotView.EntryIcon(entry)
	local id = entry and entry.kind == "ring" and tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if id and ns.Rings then return ns.Rings.LiveIcon(id) end
	return entry and entry.icon
end
for _, file in ipairs({ "Face.lua", "Actions.lua" }) do loadAddonFile(file) end
-- Remap's hold, recorded: a held ring holds it from its open until its CVar is back.
local holds = {}
-- Remap's combat apply, recorded with the writes before it (it must come after the combat start's CVar write) and
-- whether a ring still held Remap then.
local applies = {}
ns.Remap = { Hold = function(on, stillOpen) holds[#holds + 1] = { on, #W.writes, stillOpen } end, ApplyNow = function(reason) applies[#applies + 1] = { reason, #W.writes, holds[#holds] and holds[#holds][1] } end }
local function lastHold() local h = holds[#holds] return h and h[1], h and h[2], h and h[3] end
ns.Fire("ADDON_LOADED", "ForeverControllerTweaks")
-- Modules as the game loads them: their own addon name and private table; they read the core's namespace global.
local function loadModule(module, file) assert(loadfile(here .. "/../../ForeverControllerTweaks_" .. module .. "/" .. file .. ".lua"))("ForeverControllerTweaks_" .. module, {}) end
loadModule("Touch", "Touch")
loadModule("Rings", "Rings")
ns.Fire("ADDON_LOADED", "ForeverControllerTweaks_Touch")
ns.Fire("ADDON_LOADED", "ForeverControllerTweaks_Rings")
ns.Fire("PLAYER_ENTERING_WORLD")

local checks = 0
local function check(ok, msg)
	checks = checks + 1
	if not ok then error("FAIL: " .. msg, 2) end
end

local Rings, Actions = ns.Rings, ns.Actions
local ring = frames.ForeverControllerTweaksRing

-- Stick angle -> slot, clockwise from the top, and the dead zone.
for _, n in ipairs({ 4, 8 }) do
	local step = 360 / n
	for i = 1, n do
		local centre = (i - 1) * step
		for _, offset in ipairs({ 0, step / 2 - 0.5, -(step / 2 - 0.5) }) do
			local a = math.rad(centre + offset)
			check(Rings.SlotAt(math.sin(a), math.cos(a), n) == i, ("pick: %d slots, %.1f degrees -> slot %d"):format(n, centre + offset, i))
		end
	end
end
check(Rings.SlotAt(0, 1, 8) == 1 and Rings.SlotAt(1, 0, 8) == 3 and Rings.SlotAt(0, -1, 8) == 5 and Rings.SlotAt(-1, 0, 8) == 7, "pick: 8 slots N E S W")
check(Rings.SlotAt(1, 1, 8) == 2 and Rings.SlotAt(1, -1, 8) == 4 and Rings.SlotAt(-1, -1, 8) == 6 and Rings.SlotAt(-1, 1, 8) == 8, "pick: 8 slots NE SE SW NW")
check(Rings.SlotAt(0.25, 0.25, 8) == nil and Rings.SlotAt(0, 0, 8) == nil and Rings.SlotAt(0, -0.39, 8) == nil, "pick: inside the dead zone, nothing")
check(Rings.SlotAt(0, -0.41, 8) == 5, "pick: just past the dead zone")

-- The per-slot attributes for every entry kind, from the real catalog.
local function attrs(id) return { Rings.Attributes(Actions.Find(id)) } end
local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
check(same(attrs("spell:133"), { "spell", "spell", 133 }), "attributes: a spell by id")
check(same(attrs("spellgroup:Holy Light"), { "spell", "spell", 639 }), "attributes: Highest Rank casts the top rank")
check(same(attrs("spell:635"), { "spell", "spell", 635 }), "attributes: a fixed lower rank")
check(same(attrs("item:6948"), { "item", "item", "item:6948" }), "attributes: an item")
check(same(attrs("toy:54452"), { "toy", "toy", 54452 }), "attributes: a toy")
check(same(attrs("mount:7"), { "spell", "spell", 4321 }), "attributes: a mount by its summon spell")
check(same(attrs("mount:random"), { "macro", "macrotext", "/cast Summon Random Favorite Mount" }), "attributes: the random favourite mount")
check(same(attrs("set:1"), { "macro", "macrotext", "/equipset PvP" }), "attributes: an equipment set")
check(same(attrs("macro:My Macro"), { "macro", "macrotext", "/cast Fireball\n/say hi" }), "attributes: the player's macro body")
check(same(attrs("game:sit"), { "macro", "macrotext", "/sit" }), "attributes: a game action")
check(not Actions.Find("game:chat") and #attrs("game:chat") == 0 and Rings.Resolve({ id = "game:chat" }) == nil, "attributes: removed Open chat, a saved slot fires nothing")
check(same(attrs("game:fps"), { "macro", "macrotext", "/click ForeverControllerTweaksToggleFPS" }), "attributes: Toggle FPS clicks our button")
check(same(attrs("face:jump"), { "macro", "macrotext", "/click TopButton8 LeftButton 1\n/click TopButton8 LeftButton" }), "attributes: a face action clicks down and up")
check(same(attrs("addon:CLICK MyAddonButton:LeftButton"), { "macro", "macrotext", "/click MyAddonButton LeftButton 1\n/click MyAddonButton LeftButton" }), "attributes: an addon's CLICK binding")
check(#attrs("addon:MYADDON_LUA") == 0 and Actions.Find("addon:MYADDON_LUA").disabled, "attributes: an addon's Lua binding can't fire")
check(#attrs("spell:999") == 0, "attributes: unknown to this character, nothing")

-- Rings: made out of combat only, named, sized, filled.
W.combat = true
check(select(2, Rings.New()) == "Controller Tweaks changes rings out of combat only." and #Rings.List() == 0, "rings: none made in combat")
W.combat = false
local heals = assert(Rings.New())
check(heals.name == "Ring 1" and heals.count == 8 and heals.stick == "right" and heals.show == "toggle" and next(heals.slots) == nil and Rings.Icon(heals):find("QuestionMark"), "rings: defaults")
check(not Rings.SetStick(heals.id, "up") and heals.stick == "right", "rings: only right, left or dynamic")
check(not Rings.SetShow(heals.id, "press") and heals.show == "toggle", "rings: shown by toggle or hold only")
check(Rings.Rename(heals.id, "  Heals|cff  ") and heals.name == "Healscff" and not Rings.Rename(heals.id, "   "), "rings: names trimmed, escapes dropped, never empty")
check(Rings.Rename(heals.id, "Heals") and not Rings.SetCount(heals.id, 3) and not Rings.SetCount(heals.id, 9) and not Rings.SetCount(heals.id, 8.5), "rings: 4 to 8 slots")
local function put(id, i, entryId) assert(Rings.SetSlot(id, i, Actions.Find(entryId))) end
put(heals.id, 1, "spell:133")
put(heals.id, 3, "spellgroup:Holy Light")
put(heals.id, 5, "item:6948")
put(heals.id, 7, "game:sit")
check(Rings.Icon(heals) == Actions.Find("spell:133").icon, "rings: icon defaults to the first slot's")
check(select(2, Rings.SetSlot(heals.id, 2, Actions.Find("addon:MYADDON_LUA"))) == "needs a key binding", "rings: a Lua binding refused")
check(not Rings.SetSlot(heals.id, 9, Actions.Find("spell:133")), "rings: no slot past the count")
W.combat = true
check(select(2, Rings.SetSlot(heals.id, 2, Actions.Find("spell:133"))) == "Controller Tweaks changes rings out of combat only.", "rings: edits refused in combat")
W.combat = false
local ringEntry = Actions.Find("ring:" .. heals.id)
check(ringEntry and ringEntry.kind == "ring" and ringEntry.name == "Open ring: Heals" and ringEntry.category == "Rings", "catalog: the Rings category")
check(select(2, Rings.SetSlot(heals.id, 2, ringEntry)) == "A ring can't open another ring.", "rings: no ring in a ring")
check(select(2, Rings.SetSlot(heals.id, 2, { id = "rotation:1", name = "Rotation: Arms", kind = "rotation" })) == "A ring can't run a rotation." and heals.slots[2] == nil, "rings: no rotation in a ring")
check(select(2, Rings.SetSlot(heals.id, 2, { id = "bind:autorun", name = "Auto-run", kind = "bind" })) == ns.Actions.WHOLE_NOTE, "rings: no Auto-run (a whole-button binding) in a ring")

-- Written for the snippets, out of combat.
local p = "r" .. heals.id
check(ring.attrs[p .. "n"] == 8 and ring.attrs[p .. "t1"] == "spell" and ring.attrs[p .. "v1"] == "Fireball" and ring.attrs[p .. "v3"] == 639 and ring.attrs[p .. "t2"] == nil, "secure: slot attributes written")
check(ring.attrs[p .. "k5"] == "item" and ring.attrs[p .. "k7"] == "macrotext" and ring.attrs[p .. "v7"] == "/sit", "secure: item and macro text")
check(ring.attrs["ps-lstick"] == 1 and ring.attrs["ps-rstick"] == 2 and ring.attrs[p .. "s"] == "right" and math.abs(ring.attrs["dx8-3"] - 1) < 1e-9 and math.abs(ring.attrs["dy8-5"] + 1) < 1e-9 and ring.attrs["dx9-1"] == nil, "secure: right stick index and slot directions, none past 8")

-- Style: Full or Compact. The secure open sizes and places each ring's slot buttons on its drawn circles, at the same
-- angles in both, from attributes written out of combat: a Compact and a Full ring opened one after the other in combat.
check(heals.style == "full" and ring.attrs[p .. "y"] == "full", "style: new rings are Full")
check(not Rings.SetStyle(heals.id, "round") and heals.style == "full", "style: full or compact only")
local GEO = Rings.GEO
local function layout(id, n)
	secure(ring.RunAttribute, ring, "_open", id, "touch")
	local out = {}
	for i = 1, n do
		local slot = frames["ForeverControllerTweaksRingSlot" .. i]
		out[i] = { slot.point[4], slot.point[5], slot.w, slot.h, slot.shown }
	end
	secure(ring.RunAttribute, ring, "_close")
	return out
end
local function placed(out, r, hit)
	local ok = true
	for i, at in ipairs(out) do
		local dx, dy = Rings.Dir(#out, i)
		ok = ok and math.abs(at[1] - r * dx) < 1e-9 and math.abs(at[2] - r * dy) < 1e-9 and at[3] == hit and at[4] == hit and at[5]
	end
	return ok
end
local same = true
for n = Rings.MIN_SLOTS, Rings.MAX_SLOTS do
	assert(Rings.SetCount(heals.id, n) and Rings.SetStyle(heals.id, "full"))
	local full = layout(heals.id, n)
	assert(Rings.SetStyle(heals.id, "compact"))
	local compact = layout(heals.id, n)
	same = same and placed(full, GEO.SLOT_R, GEO.HIT) and placed(compact, GEO.COMPACT_R, GEO.COMPACT_HIT)
end
check(same and ring.attrs[p .. "y"] == "compact", "style: every count 4 to 8, the slot buttons on the circles, at the same angles in both styles")
local small = assert(Rings.New())
assert(Rings.SetCount(small.id, 4) and Rings.SetStyle(heals.id, "full") and Rings.SetStyle(small.id, "compact"))
W.combat = true
check(placed(layout(small.id, 4), GEO.COMPACT_R, GEO.COMPACT_HIT) and placed(layout(heals.id, 8), GEO.SLOT_R, GEO.HIT) and placed(layout(small.id, 4), GEO.COMPACT_R, GEO.COMPACT_HIT), "style: in combat, Compact then Full then Compact, each laid out as drawn")
W.combat = false
assert(Rings.Delete(small.id))

check(ring.attrs[p .. "h"] == "toggle", "secure: the Show setting written")

assert(ns.Face.Routable("FB", "T", ringEntry) and ns.Face.Routable("DU", "L", ringEntry))
assert(ns.Face.SetCellEntry("FB", "T", ringEntry))
local router = frames.ForeverControllerTweaksFaceBottom

-- Compact opens centred on the crossbar button of the cell and layer that opened it, its rect read live by the open
-- snippet (in combat too), the frame the flyout's size; Full, a touch ring or no known button: the screen centre.
assert(ns.Face.SetCellEntry("DU", "T", ringEntry) and Rings.SetStyle(heals.id, "compact"))
local dpad = frames.ForeverControllerTweaksDpadUp
local native = assert(dpad.attrs["frameref-slot-top"], "the D-pad router's top-bar button")
function native:GetRect() return 100, 50, 40, 40 end
native.scale = 1.5
local function opened(pt) return ring.shown and ("%s %s %s %g %g"):format(tostring(pt[1]), tostring(pt[2]), tostring(pt[3]), tonumber(pt[4]) or -1, tonumber(pt[5]) or -1) end
local function letGo()
	click(dpad, false)
	if ring.shown then secure(ring.RunAttribute, ring, "_close") end
end
aim(0, 0)
click(dpad, true)
check(opened(ring.point) == "CENTER $screen BOTTOMLEFT 180 105" and ring.w == Rings.GEO.FLY and ring.attrs["ps-layer"] == "top" and ring.attrs["ps-kind"] == "dpad" and ring.attrs["ps-trace"]:find(" at=top", 1, true), "compact: opens on the cell's crossbar button, the flyout's size")
letGo()
W.combat = true
native.scale = 2
click(dpad, true)
check(opened(ring.point) == "CENTER $screen BOTTOMLEFT 240 140", "compact: in combat, at the button's live place and scale")
letGo()
W.combat = false
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
check(ring.point[1] == "CENTER" and ring.point[2] == nil and ring.attrs["ps-layer"] == nil, "compact: a touch ring opens in the middle")
secure(ring.RunAttribute, ring, "_close")
native.GetRect = nil
click(dpad, true)
check(ring.shown and ring.point[1] == "CENTER" and ring.point[2] == nil, "compact: no rect to read, the middle")
letGo()
function native:GetRect() return 100, 50, 40, 40 end
-- The router is found through the ref Face sets on the ring frame under its name (SecureHandlerSetFrameRef, the only
-- way a ref resolves here, as in the game): without it, the middle.
local dpadRef = ring.attrs["frameref-ForeverControllerTweaksDpadUp"]
check(dpadRef == dpad and ring.attrs["ps-router" .. 1] and ring.attrs["ps-routern"] >= 4, "compact: the routers known by name, each with Face's ref on the ring frame")
ring.attrs["frameref-ForeverControllerTweaksDpadUp"] = nil
click(dpad, true)
check(ring.shown and ring.point[1] == "CENTER" and ring.point[2] == nil and ring.attrs["ps-layer"] == nil, "compact: no ref to the router, the middle")
letGo()
SecureHandlerSetFrameRef(ring, "ForeverControllerTweaksDpadUp", dpad)
click(dpad, true)
check(opened(ring.point) == "CENTER $screen BOTTOMLEFT 240 140", "compact: the ref back, on the button again")
letGo()
-- A mouse click on the cell's crossbar button, its catcher (Face.lua): the release opens the ring as a touch tap does,
-- Compact on that button with the cell's kind and layer, as the pad's open draws it, in combat too. The press and any
-- other mouse button do nothing; a click again closes it.
local upCatcher = assert(ns.Face.Catcher("DU", "T"), "the cell's catcher")
check(upCatcher.attrs.ring == heals.id and upCatcher.attrs.type == nil and upCatcher.attrs["frameref-rings"] == ring and ring.attrs["frameref-" .. upCatcher.name] == upCatcher, "catcher: the ring route, linked both ways")
function upCatcher:GetRect() return 100, 50, 40, 40 end
upCatcher.scale = 2
W.combat = true
check(click(upCatcher, true) == false and not ring.shown, "mouse press: nothing yet")
check(click(upCatcher, false, nil, "RightButton") == false and not ring.shown, "right click: nothing")
check(click(upCatcher, false) == false and opened(ring.point) == "CENTER $screen BOTTOMLEFT 240 140" and ring.attrs["ps-ring"] == heals.id and ring.attrs["ps-mode"] == "touch", "mouse click in combat: the ring opens as a touch ring, on the button")
check(ring.attrs["ps-layer"] == "top" and ring.attrs["ps-kind"] == "dpad" and ring.attrs["ps-trace"]:find(" at=top", 1, true), "drawn as the pad's open of that cell; no keys bound")
click(upCatcher, false)
check(not ring.shown, "a click again closes it")
W.combat = false
assert(Rings.SetStyle(heals.id, "full"))
click(dpad, true)
check(ring.point[1] == "CENTER" and ring.point[2] == nil and ring.w == 2 * Rings.GEO.WHEEL, "full: the middle of the screen, the wheel's size")
letGo()
assert(ns.Face.SetCellEntry("DU", "T", nil))

local keyButton = frames.ForeverControllerTweaksRingKey
local function keyUp(key) return click(keyButton, false, "typerelease", key) end

-- Show Toggle (the default) on a routed face cell, in combat: a click opens the ring and it stays open until a slot
-- is used, the button is pressed again or B; the button's release with a slot aimed still uses it.
W.combat = true
aim(0, 0)
press("PAD1", true)
check(press("PAD1", false) == nil and ring.shown, "toggle: a click opens the ring, it stays open")
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown and not next(W.prio), "toggle: the stick let go uses the slot and closes")
press("PAD1", true)
press("PAD1", false)
-- Left open by its release, the ring takes its opening key under every modifier: A uses (nothing aimed: stays open).
check(W.prio.PAD1.click == "ForeverControllerTweaksRingKey:PAD1" and W.prio["ALT-CTRL-SHIFT-PAD1"].click == "ForeverControllerTweaksRingKey:PAD1", "toggle: after the opening release A is the ring's, every modifier")
check(press("PAD1", true) == nil and ring.shown and press("PAD1", false) == nil and ring.shown, "toggle: A again with nothing aimed keeps it open")
aim(90)
check(press("SHIFT-PAD1", true) == nil and press("SHIFT-PAD1", false) == "spell 639" and not ring.shown and not next(W.prio), "toggle: A (any modifier) fires the slot aimed, the keys given back")
aim(0, 0)
press("PAD1", true)
press("PAD1", false)
check(press("PAD2", true) == nil and not ring.shown and not next(W.prio), "toggle: B closes it")
press("PAD1", true)
aim(90)
check(press("PAD1", false) == "spell 639" and not ring.shown, "toggle: the button let go with a slot aimed uses it")
aim(0, 0)
press("PAD1", true)
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PAD1", false) == "spell 639" and not ring.shown and keyUp("PADRSTICKRIGHT") == nil, "toggle: the button let go centred with a kept pick uses it; the key's release then does nothing")
W.combat = false
-- Opened from B (the right face button): once open, B closes it, whatever the modifier.
assert(ns.Face.SetCellEntry("FR", "T", ringEntry))
W.combat = true
press("PAD2", true)
check(press("PAD2", false) == nil and ring.shown and W.prio["ALT-PAD2"].click == "ForeverControllerTweaksRingKey:PAD2", "toggle on B: open after its release, B bound to the ring")
check(press("ALT-PAD2", true) == nil and not ring.shown and not next(W.prio), "toggle on B: B with another modifier closes it")
press("PAD2", true)
press("PAD2", false)
check(press("PAD2", true) == nil and not ring.shown, "toggle on B: B alone closes it")
W.combat = false
assert(ns.Face.SetCellEntry("FR", "T", nil))

-- After a pick: Stay open, a Toggle ring's. Every use fires and the ring stays, aimed back at the middle (the slot the
-- stick still points at ignored until it moves); B still closes it, and a touch ring still closes on a tap.
assert(Rings.SetStay(heals.id, true))
check(ring.attrs[p .. "o"] == true and Rings.Get(heals.id).stay == true, "stay: written for a Toggle ring")
W.combat = true
aim(0, 0)
press("PAD1", true)
press("PAD1", false)
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and ring.shown and ring.attrs["ps-pick"] == nil and W.prio.PAD1, "stay: the stick let go uses the slot, the ring stays with its keys")
aim(90)
check(press("PAD1", true) == nil and press("PAD1", false) == "spell 639" and ring.shown and ring.attrs["ps-stale"] == 3, "stay: A fires the slot aimed and stays, that slot ignored until the stick moves")
check(press("PAD1", true) == nil and press("PAD1", false) == nil and ring.shown, "stay: A again with the stick unmoved fires nothing")
aim(0, 0)
check(click(frames.ForeverControllerTweaksRingSlot3, false) == "spell 639" and ring.shown, "stay: a mouse click on a slot fires it and stays")
check(press("PAD2", true) == nil and not ring.shown and not next(W.prio), "stay: B closes it")
press("PAD1", true)
aim(90)
check(press("PAD1", false) == "spell 639" and ring.shown and W.prio.PAD1.click == "ForeverControllerTweaksRingKey:PAD1", "stay: the opening release with a slot aimed fires it and stays, A the ring's")
press("PAD2", true)
aim(0, 0)
secure(ring.RunAttribute, ring, "_toggle", heals.id)
check(click(frames.ForeverControllerTweaksRingSlot3, false) == "spell 639" and not ring.shown, "stay: a touch ring still closes on a tap")
W.combat = false

-- Show Hold for the release orders below: up only while the button is held.
assert(Rings.SetShow(heals.id, "hold"))
check(ring.attrs[p .. "h"] == "hold", "secure: Hold written for the snippets")
check(ring.attrs[p .. "o"] == nil, "stay: never on a Hold ring")
assert(Rings.SetStay(heals.id, false))
check(Rings.Get(heals.id).stay == nil, "stay: Close stores nothing")

-- On a routed face cell: hold opens, release fires the slot under the right stick, centred cancels. In combat too.
check(router.attrs["ps-ring-top"] == heals.id and router.attrs["frameref-rings"] == ring and W.bindings.PAD1, "face: the ring on the router")
W.combat = true
aim(0, 0)
check(press("PAD1", true) == nil, "face: the press fires nothing")
check(ring.shown and ring.attrs["ps-ring"] == heals.id and ring.attrs["ps-mode"] == "hold", "face: the press opens the ring")
local slot3 = frames.ForeverControllerTweaksRingSlot3
check(slot3.shown and slot3.attrs.type == "spell" and slot3.attrs.spell == 639 and slot3.point[4] > 100 and math.abs(slot3.point[5]) < 1e-9, "face: slots laid out and armed")
check(frames.ForeverControllerTweaksRingSlot8.shown and frames.ForeverControllerTweaksRingSlot9 == nil, "face: 8 slot buttons, all shown at 8")
aim(90)
check(press("PAD1", false) == "spell 639" and not ring.shown, "face: release fires the aimed slot and closes")
check(router.attrs.checkselfcast == true, "face: self-cast modifiers on spells")
press("PAD1", true)
aim(180, 0.2)
check(press("PAD1", false) == nil and not ring.shown and not next(W.prio), "face: released in the dead zone with nothing aimed, the ring closes, nothing fired")
press("PAD1", true)
check(not W.prio.PAD1 and not W.prio["SHIFT-PAD1"] and W.prio.PAD2 and W.prio["ALT-CTRL-SHIFT-PADRSTICKUP"], "keys: the opening key isn't bound, B and the stick keys are")
check(press("PAD1", true) == nil and not ring.shown and not next(W.prio) and press("PAD1", false) == nil, "face: the ring's button again closes it, nothing fired, keys given back")
press("PAD1", true)
aim(181)
check(press("PAD1", false) == "item item:6948" and router.attrs.spell == nil, "face: an item, the spell attribute cleared")
press("PAD1", true)
aim(45)
check(press("PAD1", false) == nil, "face: an empty slot fires nothing")
W.combat = false
-- The case seen in game: a ring on D-pad right, held and released in combat.
assert(ns.Face.SetCellEntry("DR", "T", ringEntry))
local dpadRight = frames.ForeverControllerTweaksDpadRight
check(dpadRight.attrs["ps-ring-top-1"] == heals.id and W.bindings.PADDRIGHT, "face: the ring on D-pad right")
W.combat = true
aim(0, 0)
press("PADDRIGHT", true)
check(ring.shown and ring.attrs["ps-mode"] == "hold", "face: D-pad right opens the ring")
aim(0)
check(press("PADDRIGHT", false) == "spell Fireball" and not ring.shown and dpadRight.attrs.typerelease == "spell", "face: D-pad right's release fires slot 1")

-- Stick keys (GamePadStickAxisButtons on): flick to a slot, let the stick go, the last direction key up fires it and
-- the ring closes, as the native radial menu does; the button's release no longer has to.
-- The ring's button pressed and held: its release would close the ring.
local function open()
	aim(0, 0)
	press("PADDRIGHT", true)
end
open()
check(ring.shown and W.prio.PAD1.click == "ForeverControllerTweaksRingKey:PAD1" and W.prio["SHIFT-PADRSTICKRIGHT"].click == "ForeverControllerTweaksRingKey:PADRSTICKRIGHT" and W.prio.PADRSTICK, "keys: the held ring binds A, B, the right stick's press and directions")
aim(90)
check(press("PADRSTICKRIGHT", true) == nil and ring.shown and ring.attrs["ps-pick"] == 3, "keys: a flick picks, nothing fires yet")
aim(90, 0.3)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown and not next(W.prio) and keyButton.attrs.checkselfcast == true, "keys: the stick let go fires the pick and closes, keys given back")
open()
aim(0)
press("PADRSTICKUP", true)
aim(90)
press("PADRSTICKRIGHT", true)
check(press("PADRSTICKUP", false) == nil and ring.shown and ring.attrs["ps-pick"] == 3, "keys: rolled from up to right, the pick follows, one key still down")
aim(90, 0.2)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "keys: the last key up fires")
open()
aim(180, 0.3)
check(press("PADRSTICKDOWN", true) == nil and ring.attrs["ps-pick"] == 5, "keys: a short reading as the key goes down picks by the key's own direction")
aim(0, 0)
check(press("PADRSTICKDOWN", false) == "item item:6948" and not ring.shown, "keys: an item fires on the let go")
open()
aim(90, 0.7)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "keys: a key the ring never saw go down, let go with the stick out short of the rim, fires where it points")
open()
aim(90)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown, "keys: every key released with the stick at the rim (rolling round the edge): nothing fires, still open")
check(press("PAD2", true) == nil and not ring.shown, "keys: then B closes it")
-- A release decides by where the stick is (under 0.6 it is let go), not by the keys still marked down.
open()
aim(100)
press("PADRSTICKRIGHT", true)
press("PADRSTICKDOWN", true)
aim(100, 0.55)
check(press("PADRSTICKDOWN", false) == "spell 639" and not ring.shown, "keys: diagonal, the other key's release lost, a release on the way back (0.55) fires")
open()
aim(100)
press("PADRSTICKRIGHT", true)
press("PADRSTICKDOWN", true)
aim(100, 0.7)
check(press("PADRSTICKDOWN", false) == nil and ring.shown, "keys: diagonal, one key up at 0.7 with the other down: open")
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "keys: then the last key up fires")
open()
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown, "keys: a key the ring never saw go down, let go centred: nothing to fire, still open")
check(press("PAD2", true) == nil and not ring.shown and not next(W.prio), "keys: then B closes it")
open()
aim(0, 0)
check(press("PAD1", true) == nil and press("PAD1", false) == nil and ring.shown, "keys: A with nothing aimed keeps the ring open")
aim(270)
check(press("PAD1", true) == nil and press("PAD1", false) == "macro /sit" and not ring.shown, "keys: A fires the slot aimed at (no stick keys)")
-- Cast on: Button release (r<id>c): the stick only aims. Let go, the pick stays lit; the button's release fires it, and
-- on a Toggle ring left open by its release, A does.
W.combat = false
assert(Rings.SetCast(heals.id, "button"))
check(ring.attrs[p .. "c"] == true and Rings.Get(heals.id).cast == "button", "cast on: Button release written for the snippets")
W.combat = true
open()
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown and ring.attrs["ps-pick"] == 3, "cast on button: the stick let go keeps the pick, nothing fires")
aim(180)
press("PADRSTICKDOWN", true)
aim(0, 0)
check(press("PADRSTICKDOWN", false) == nil and ring.shown and ring.attrs["ps-pick"] == 5, "cast on button: another slot aimed changes the pick")
check(press("PADDRIGHT", false) == "item item:6948" and not ring.shown, "cast on button: the button's release fires the pick")
open()
aim(90, 0.7)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown, "cast on button: a key let go short of the rim fires nothing")
check(press("PADDRIGHT", false) == "spell 639" and not ring.shown, "cast on button: the button's release fires where the stick points")
W.combat = false
assert(Rings.SetShow(heals.id, "toggle"))
W.combat = true
open()
check(press("PADDRIGHT", false) == nil and ring.shown, "cast on button, Toggle: the release centred opens the ring")
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown and ring.attrs["ps-pick"] == 3, "cast on button, Toggle: the stick let go keeps the pick")
check(press("PAD1", true) == nil and press("PAD1", false) == "spell 639" and not ring.shown, "cast on button, Toggle: A fires the pick")
W.combat = false
assert(Rings.SetShow(heals.id, "hold"))
assert(Rings.SetCast(heals.id, "stick"))
check(ring.attrs[p .. "c"] == nil and Rings.Get(heals.id).cast == nil, "cast on: Stick release stores nothing")
W.combat = true
open()
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PAD1", false) == "spell 639", "keys: A, stick centred, fires the kept pick")
open()
check(press("PAD2", true) == nil and not ring.shown and not next(W.prio), "keys: B closes, nothing fired")
open()
check(press("PADRSTICK", true) == nil and not ring.shown, "keys: the stick's press closes")
open()
check(press("PADDRIGHT", true) == nil and not ring.shown and press("PADDRIGHT", false) == nil, "keys: the ring's button again closes")
open()
cond("vehicleui", true)
check(not ring.shown and not next(W.prio), "keys: the guard closes and gives the keys back")
cond("vehicleui", false)
W.combat = false

-- The button and the stick let go together, in either order: the first release fires the pick, the second does
-- nothing. A stick key's release reaches the key button that took its press, bound or not by then.
W.combat = true
local function hold(degrees)
	aim(0, 0)
	press("PADDRIGHT", true)
	aim(degrees)
end
hold(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADDRIGHT", false) == "spell 639" and not ring.shown, "together: the button first, the stick already centred, its key still down: the kept pick fires")
check(keyUp("PADRSTICKRIGHT") == nil, "together: then the stick key's release does nothing")
hold(90)
press("PADRSTICKRIGHT", true)
check(press("PADDRIGHT", false) == "spell 639" and not ring.shown, "together: the button first, the stick still out: the slot it points at fires")
aim(0, 0)
check(keyUp("PADRSTICKRIGHT") == nil, "together: then the stick key's release does nothing")
hold(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "together: the stick key first fires")
check(press("PADDRIGHT", false) == nil, "together: then the button's release does nothing")
hold(100)
press("PADRSTICKRIGHT", true)
press("PADRSTICKDOWN", true)
aim(0, 0)
check(press("PADDRIGHT", false) == "spell 639" and not ring.shown, "together, diagonal: the button first fires the kept pick")
check(keyUp("PADRSTICKRIGHT") == nil and keyUp("PADRSTICKDOWN") == nil, "together, diagonal: both keys' releases do nothing")
hold(100)
press("PADRSTICKRIGHT", true)
press("PADRSTICKDOWN", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "together, diagonal: one key up with the stick centred fires the kept pick, the other still marked down")
check(press("PADDRIGHT", false) == nil and keyUp("PADRSTICKDOWN") == nil, "together, diagonal: then the button and the last key do nothing")
hold(100)
press("PADRSTICKRIGHT", true)
press("PADRSTICKDOWN", true)
check(press("PADRSTICKDOWN", false) == nil and ring.shown, "together, diagonal: one key up with the stick still out: open")
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "together, diagonal: both keys first: the last fires")
check(press("PADDRIGHT", false) == nil, "together, diagonal: then the button's release does nothing")
hold(0)
aim(0, 0)
check(press("PADDRIGHT", false) == nil and not ring.shown and not next(W.prio), "without stick keys: the button let go centred closes the ring, nothing fired")
W.combat = false
local logged = #printed
ns.commands.ringlog()
local lines = table.concat(printed, "\n", logged + 1)
check(lines:find("release ForeverControllerTweaks", 1, true) and lines:find("key PADRSTICKRIGHT up", 1, true) and lines:find("fire key slot 3", 1, true) and lines:find("close", 1, true), "ringlog: prints the opens, releases, stick keys and closes")
check(#Rings.Trace <= 40, "ringlog: keeps the last 40")

-- Every slot kind on every one of the 8 directions (the diagonals need two stick keys) fires from the key button and
-- from the ring's button, in each order the releases can come; one release always closes the ring.
local KEYS_AT = { [0] = { "UP" }, [45] = { "UP", "RIGHT" }, [90] = { "RIGHT" }, [135] = { "RIGHT", "DOWN" }, [180] = { "DOWN" }, [225] = { "DOWN", "LEFT" }, [270] = { "LEFT" }, [315] = { "LEFT", "UP" } }
local function want(i)
	local actionType, _, value = Rings.Attributes(Rings.Resolve(heals.slots[i]))
	return actionType .. " " .. tostring(actionType == "spell" and Actions.CastName(value) or value)
end
-- Two layouts: other kinds on the diagonals, then spells there (the reported case: Seal and Judgement stuck on the
-- diagonals while Jump, below, fired).
local LAYOUTS = { { "toy:54452", "mount:random", "face:jump", "macro:My Macro" }, { "spell:635", "mount:7", "spell:133", "spellgroup:Holy Light" } }
for _, show in ipairs(Rings.SHOWS) do
assert(Rings.SetShow(heals.id, show))
for _, layout in ipairs(LAYOUTS) do
for d, id in ipairs(layout) do assert(Rings.SetSlot(heals.id, 2 * d, Actions.Find(id))) end
W.combat = true
for i = 1, 8 do
	local degrees = (i - 1) * 45
	local keys, name = KEYS_AT[degrees], show .. ", slot " .. i .. " (" .. heals.slots[i].id .. ")"
	local function downs() for _, way in ipairs(keys) do press("PADRSTICK" .. way, true) end end
	-- The stick let go: the first key up finds it centred and fires; the other key and the button then do nothing.
	hold(degrees)
	downs()
	aim(0, 0)
	local first, late = press("PADRSTICK" .. keys[1], false), true
	for k = 2, #keys do late = late and keyUp("PADRSTICK" .. keys[k]) == nil end
	check(first == want(i) and not ring.shown and late and press("PADDRIGHT", false) == nil, "kinds: " .. name .. ", the stick let go fires it")
	if keys[2] then
		-- The other key first, the first key's release lost (an ApplyConfigs mid-aim): the centred release fires.
		hold(degrees)
		downs()
		aim(0, 0)
		check(press("PADRSTICK" .. keys[2], false) == want(i) and not ring.shown and press("PADDRIGHT", false) == nil, "kinds: " .. name .. ", the other key first, the other's release lost, fires it")
		-- One key let go with the stick still out (rolled to the other direction): open until the last.
		hold(degrees)
		downs()
		check(press("PADRSTICK" .. keys[1], false) == nil and ring.shown, "kinds: " .. name .. ", one key up with the stick out: open")
		aim(0, 0)
		check(press("PADRSTICK" .. keys[2], false) == want(i) and not ring.shown and press("PADDRIGHT", false) == nil, "kinds: " .. name .. ", then the last key up centred fires it")
	end
	-- The button let go with the stick out, then the keys.
	hold(degrees)
	downs()
	check(press("PADDRIGHT", false) == want(i) and not ring.shown, "kinds: " .. name .. ", the button let go fires it")
	for _, way in ipairs(keys) do check(keyUp("PADRSTICK" .. way) == nil, "kinds: " .. name .. ", then " .. way .. " up does nothing") end
	-- The button let go with the stick already centred and its keys still down: the kept pick.
	hold(degrees)
	downs()
	aim(0, 0)
	check(press("PADDRIGHT", false) == want(i) and not ring.shown, "kinds: " .. name .. ", the button let go centred fires the kept pick")
	-- No key's release comes at all: the button's release fires the kept pick (above), and a Toggle ring's A does.
	hold(degrees)
	downs()
	aim(0, 0)
	check(press("PAD1", false) == want(i) and not ring.shown, "kinds: " .. name .. ", every key's release lost, A fires the kept pick")
	press("PADDRIGHT", false)
end
W.combat = false
end
end
assert(Rings.SetShow(heals.id, "hold"))
W.combat = true
-- Orders a counter of the keys down got wrong, so the ring never closed.
hold(45)
press("PADRSTICKUP", true)
press("PADRSTICKUP", true)
press("PADRSTICKRIGHT", true)
press("PADRSTICKUP", false)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == want(2) and not ring.shown, "drift: a key pressed twice (no release between) still lets the last release fire")
press("PADDRIGHT", false)
hold(45)
press("PADRSTICKRIGHT", true)
check(press("PADRSTICKUP", false) == nil and ring.shown, "drift: a key the ring never saw go down, let go while another is down: still open")
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == want(2) and not ring.shown, "drift: then the last key down fires")
press("PADDRIGHT", false)
-- No stick keys at all (a push short of the game's key threshold): the button's release fires where the stick
-- points, or closes the ring centred; it never stays open.
hold(135)
check(press("PADDRIGHT", false) == want(4) and not ring.shown, "no keys: the button let go with the stick out fires that slot")
hold(135)
aim(0, 0)
check(press("PADDRIGHT", false) == nil and not ring.shown and not next(W.prio), "no keys: the button let go centred closes the ring, nothing fired")
W.combat = false
assert(Rings.SetShow(heals.id, "toggle"))
W.combat = true
hold(135)
aim(0, 0)
check(press("PADDRIGHT", false) == nil and ring.shown and not W.prio.PADDRIGHT, "no keys, Toggle: the button let go centred keeps the ring open; D-pad right isn't one of its keys, it stays the router's")
check(press("PAD2", true) == nil and not ring.shown, "no keys, Toggle: then B closes it")
W.combat = false
assert(Rings.SetShow(heals.id, "hold"))
for _, i in ipairs({ 2, 4, 6, 8 }) do assert(Rings.SetSlot(heals.id, i, nil)) end

-- GamePadStickAxisButtons: out of combat it stands on, as for a fight, while the Gamepad UI is on and a cell holds a
-- ring (heals on D-pad right): a ring opens with the keys already on, whatever modifier is held. The player's value is
-- saved and put back when no ring is on a cell, the Gamepad UI goes off, or at login after a /reload; never written
-- when it already holds the wanted value.
local AXIS = "GamePadStickAxisButtons"
-- The restore waits a frame, out of the click that closes the ring.
local function nextFrame() while afters[1] do table.remove(afters, 1)() end end
-- From here on the restore's waits are recorded.
local tickers = {}
C_Timer.NewTicker = function(_, fn)
	local t = { fn = fn }
	function t:Cancel() self.cancelled = true end
	tickers[#tickers + 1] = t
	return t
end
local function fire()
	aim(90)
	press("PADRSTICKRIGHT", true)
	aim(0, 0)
	return press("PADRSTICKRIGHT", false)
end
-- heals on D-pad right and the bottom face button, or on no cell.
local cells
do
	local dr, fb = ns.Face.CellEntry("DR", "T"), ns.Face.CellEntry("FB", "T")
	function cells(on)
		assert(ns.Face.SetCellEntry("DR", "T", on and dr or nil) and ns.Face.SetCellEntry("FB", "T", on and fb or nil))
		nextFrame()
	end
end
nextFrame()
W.cvars[AXIS], W.writes = "0", {}
local held = #holds
ns.Fire("FCT_READY")
check(W.cvars[AXIS] == "1" and ns.db.ringAxisSaved == "0" and #W.writes == 1, "axis: a ring on a cell: the keys stand on, the old value saved")
check(holds[held + 1][1] == true and holds[held + 1][2] == 0 and holds[#holds][1] == false and holds[#holds][2] == 1, "axis: Remap held around the write, then let go")
ns.Fire("FCT_READY")
check(#W.writes == 1 and lastHold() == false, "axis: already on: nothing written")
open()
local _, _, stillOpen = lastHold()
check(ring.shown and lastHold() == true and #W.writes == 1 and stillOpen(), "axis: a ring opens with the keys on: nothing written, Remap held while it aims")
check(fire() == "spell 639" and not ring.shown, "axis: the stick let go fires")
press("PADDRIGHT", false)
nextFrame()
check(W.cvars[AXIS] == "1" and #W.writes == 1 and lastHold() == false and not stillOpen(), "axis: closed: the keys stay on, Remap let go")
-- The case seen in game: a modifier the layout moves (L1 as the right modifier, PADRTRIGGER) held as the ring opens.
ns.Remap.Outputs = function() return { L1 = "PADRTRIGGER", L2 = "PADLTRIGGER", R1 = "PADLSHOULDER" } end
IsKeyDown = function(k) return k == "PADRTRIGGER" end
open()
check(fire() == "spell 639" and not ring.shown and #W.writes == 1, "moved: L1 held: the keys already on, the stick let go fires")
press("PADDRIGHT", false)
nextFrame()
-- A fight: already on at its start, still on after it.
ns.Fire("PLAYER_REGEN_DISABLED")
W.combat = true
check(W.cvars[AXIS] == "1" and #W.writes == 1 and applies[#applies][1] == "combat", "combat start: the keys already on, nothing written")
open()
check(fire() == "spell 639" and not ring.shown, "combat: a held ring opened in the fight uses the keys")
press("PADDRIGHT", false)
nextFrame()
W.combat = false
ns.Fire("PLAYER_REGEN_ENABLED")
check(W.cvars[AXIS] == "1" and #W.writes == 1, "combat end: still on, a ring on a cell")
-- No ring on a cell any more: put back, once a moved button held then is released (its release would come as another key).
cells(false)
check(W.cvars[AXIS] == "1" and #tickers == 1 and not tickers[1].cancelled, "no ring on a cell, L1 held: the restore waits")
tickers[1].fn()
check(W.cvars[AXIS] == "1" and not tickers[1].cancelled, "L1 still held: still waiting")
IsKeyDown = function() return false end
tickers[1].fn()
check(W.cvars[AXIS] == "0" and ns.db.ringAxisSaved == nil and #W.writes == 2 and tickers[1].cancelled and lastHold() == false, "released: put back, then Remap let go")
-- A ring back on a cell with L1 held: on only after its release. A ring opened meanwhile fires on its button.
IsKeyDown = function(k) return k == "PADRTRIGGER" end
cells(true)
check(W.cvars[AXIS] == "0" and #W.writes == 2 and #tickers == 2, "a ring back on a cell, L1 held: the keys wait")
open()
check(ring.shown and W.cvars[AXIS] == "0" and lastHold() == true, "opened meanwhile: the keys stay off, Remap held")
aim(90)
check(press("PADDRIGHT", false) == "spell 639" and not ring.shown, "opened meanwhile: the button's release fires")
nextFrame()
IsKeyDown = function() return false end
tickers[2].fn()
check(W.cvars[AXIS] == "1" and #W.writes == 3 and tickers[2].cancelled and lastHold() == false, "released: the keys stand on")
ns.Remap.Outputs = nil
-- A held button on its native key (L2 as the left modifier) doesn't hold them off.
cells(false)
IsKeyDown = function(k) return k == "PADLTRIGGER" end
ns.Remap.Outputs = function() return { L1 = "PADRTRIGGER", L2 = "PADLTRIGGER", R1 = "PADLSHOULDER" } end
cells(true)
check(W.cvars[AXIS] == "1" and #W.writes == 5, "moved: a held button on its native key leaves the keys on")
ns.Remap.Outputs, IsKeyDown = nil, function() return false end
-- The Gamepad UI off (a keyboard session): put back, and nothing at combat start; on again: on.
ns.Fire("INPUT_DEVICE_INTERFACE_TRANSITION", 0)
nextFrame()
check(W.cvars[AXIS] == "0" and #W.writes == 6, "Gamepad UI off: put back")
ns.Fire("PLAYER_REGEN_DISABLED")
W.combat = true
check(W.cvars[AXIS] == "0" and #W.writes == 6, "Gamepad UI off: no stick keys for the fight")
W.combat = false
ns.Fire("PLAYER_REGEN_ENABLED")
ns.Fire("INPUT_DEVICE_INTERFACE_TRANSITION", 1)
nextFrame()
check(W.cvars[AXIS] == "1" and #W.writes == 7, "Gamepad UI on: the keys stand on again")
-- No ring on any cell: nothing written at combat start, nor by a held ring opened in the fight (from elsewhere).
cells(false)
ns.Fire("PLAYER_REGEN_DISABLED")
W.combat = true
check(W.cvars[AXIS] == "0" and #W.writes == 8, "combat start: no ring on a cell, nothing written")
secure(ring.RunAttribute, ring, "_open", heals.id, "hold")
check(ring.shown and W.cvars[AXIS] == "0" and #W.writes == 8, "combat: keys off, a held ring opened in the fight writes nothing")
secure(ring.RunAttribute, ring, "_close")
nextFrame()
W.combat = false
ns.Fire("PLAYER_REGEN_ENABLED")
nextFrame()
check(W.cvars[AXIS] == "0" and #W.writes == 8, "combat end: nothing to put back")
-- After a /reload mid-ring a value is left saved: kept while a ring is on a cell, put back once none is or at login.
W.writes = {}
ns.db.ringAxisSaved, W.cvars[AXIS] = "0", "1"
cells(true)
ns.Fire("FCT_READY")
check(W.cvars[AXIS] == "1" and ns.db.ringAxisSaved == "0" and #W.writes == 0, "axis: a value left saved, a ring on a cell: still on, the player's value kept")
cells(false)
check(W.cvars[AXIS] == "0" and ns.db.ringAxisSaved == nil and #W.writes == 1, "axis: put back once no ring is on a cell")
ns.db.ringAxisSaved, W.cvars[AXIS] = "0", "1"
ns.Fire("FCT_READY")
check(W.cvars[AXIS] == "0" and ns.db.ringAxisSaved == nil and #W.writes == 2, "axis: a value left saved, no ring on a cell: put back at login")
ns.db.ringAxisSaved = "0"
ns.Fire("FCT_READY")
check(ns.db.ringAxisSaved == nil and #W.writes == 2, "axis: at login, already the saved value: cleared, not written")
-- A failed write: the ring still opens and A fires.
local setCVar = SetCVar
SetCVar = function() error("blocked") end
cells(true)
open()
aim(90)
check(ring.shown and W.cvars[AXIS] == "0" and press("PAD1", true) == nil and press("PAD1", false) == "spell 639", "axis: a failed write: the ring opens and A still fires")
nextFrame()
cells(false)
SetCVar = setCVar
check(W.cvars[AXIS] == "0" and ns.db.ringAxisSaved == nil and #W.writes == 2, "axis: after a failed write nothing is left to put back")

-- A temp value first (never saved: nothing to put back after a crash), read back.
local temps = {}
C_CVar = { SetTempCVar = function(k, v) temps[k] = v end, RemoveTempCVar = function(k) temps[k] = nil end }
local getCVar = GetCVar
GetCVar = function(k) return temps[k] or W.cvars[k] end
W.writes = {}
cells(true)
check(GetCVar(AXIS) == "1" and temps[AXIS] == "1" and #W.writes == 0 and ns.db.ringAxisSaved == nil and lastHold() == false, "temp: on as a temp value, nothing written or saved")
cells(false)
check(temps[AXIS] == nil and GetCVar(AXIS) == "0" and W.cvars[AXIS] == "0" and #W.writes == 2 and lastHold() == false, "temp: put back: removed, the saved value flipped and back (the controller refreshes)")
check(holds[#holds - 1][1] == true and holds[#holds - 1][2] == 0 and holds[#holds][2] == 2, "temp: Remap held before the flips, let go after")
-- A client that takes the call but doesn't apply it: removed again, the saved write instead.
local removed
C_CVar = { SetTempCVar = function() end, RemoveTempCVar = function(k) removed = k end }
W.writes = {}
cells(true)
check(removed == AXIS and W.cvars[AXIS] == "1" and ns.db.ringAxisSaved == "0" and #W.writes == 1, "temp: not read back: removed, the saved write instead")
cells(false)
check(W.cvars[AXIS] == "0" and ns.db.ringAxisSaved == nil and #W.writes == 2, "temp: then put back as before")
C_CVar, GetCVar = nil, getCVar
cells(true)

-- Remap's hold follows ps-mode, not the frame's show: a held ring opened over a touch ring already up, a touch ring
-- opened over a held one. A touch ring leaves the keys alone.
W.writes = {}
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
check(ring.shown and W.cvars[AXIS] == "1" and #W.writes == 0 and lastHold() == false, "mode: a touch ring: keys untouched, Remap free")
open()
_, _, stillOpen = lastHold()
check(ring.attrs["ps-mode"] == "hold" and lastHold() == true and stillOpen(), "mode: a held ring over the open touch ring: Remap held, its failsafe sees the ring open")
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
nextFrame()
check(ring.shown and W.cvars[AXIS] == "1" and #W.writes == 0 and lastHold() == false and not stillOpen(), "mode: a touch ring over the held one: Remap let go next frame, the keys on")
secure(ring.RunAttribute, ring, "_close")
-- Opened before the fight, closed in it: Remap held until it ends.
open()
W.combat = true
press("PAD2", true)
nextFrame()
check(lastHold() == true and stillOpen(), "combat: closed in combat: Remap still held")
W.combat = false
ns.Fire("PLAYER_REGEN_ENABLED")
check(W.cvars[AXIS] == "1" and lastHold() == false, "combat: after the fight Remap let go, the keys on")

do
	-- A Toggle ring left up at the pull closes, and Remap is let go before its combat apply: our config for the fight.
	assert(Rings.SetShow(heals.id, "toggle"))
	open()
	press("PADDRIGHT", false)
	check(ring.shown and ring.attrs["ps-mode"] == "hold" and lastHold() == true, "toggle up: Remap held")
	ns.Fire("PLAYER_REGEN_DISABLED")
	W.combat = true
	check(not ring.shown and not next(W.prio) and applies[#applies][3] == false and W.cvars[AXIS] == "1", "toggle up at the pull: closed, Remap let go before the apply, the keys on for the fight")
	nextFrame()
	W.combat = false
	ns.Fire("PLAYER_REGEN_ENABLED")
	assert(Rings.SetShow(heals.id, "hold"))

	-- Standing down closes an open held ring: the panel taking the pad (the header's apply), a Blizzard window taking it.
	open()
	ns.SetPanelOpen(true)
	check(not ring.shown and not next(W.prio), "panel open: the held ring closed, its keys given back")
	ns.SetPanelOpen(false)
	nextFrame()
	open()
	ns.Fire("FCT_PAD_FREE", false)
	check(not ring.shown and not next(W.prio), "a window takes the pad: the held ring closed")
	nextFrame()
	check(W.cvars[AXIS] == "1" and lastHold() == false, "stand-down: Remap let go, the keys still on (a ring on a cell)")

	-- One held ring at a time: a second ring's button pressed with the first open closes it first, and the first
	-- button's release fires nothing in the second.
	local second = assert(Rings.New())
	assert(Rings.SetShow(second.id, "hold") and Rings.SetSlot(second.id, 1, Actions.Find("spell:133")))
	assert(ns.Face.SetCellEntry("DL", "T", Actions.Find("ring:" .. second.id)))
	open()
	press("PADDLEFT", true)
	check(ring.shown and ring.attrs["ps-ring"] == second.id and ring.attrs["ps-opener"] == "ForeverControllerTweaksDpadLeft", "second ring: open, its opener kept")
	local trace = Rings.Trace
	check(trace[#trace - 1]:find(" close$") and trace[#trace]:find(" open " .. second.id .. " ", 1, true), "second ring: the first closed before it opened")
	aim(0)
	check(press("PADDRIGHT", false) == nil and ring.shown and ring.attrs["ps-ring"] == second.id, "the first button's release: nothing fired, the second ring stays")
	check(press("PADDLEFT", false) == "spell Fireball" and not ring.shown, "the second button's release fires it")
	nextFrame()
	assert(Rings.Delete(second.id))
end

-- The flyout pulse block: keyBlock up for the one stick event that nears a stick key's threshold, moving out, while a
-- game flyout is open, our keys are on and no ring of ours is open; it takes that stick key and goes down at once, and
-- never goes down while another key it took is still held (the game sends that key's up only to it).
do
	local watch, keyBlock = frames.ForeverControllerTweaksRingFlyoutWatch, frames.ForeverControllerTweaksRingFlyoutBlock
	local flyout = frame("GamepadSpellFlyout")
	flyout.shown = false
	ns.Fire("ADDON_LOADED", "Blizzard_GamepadActionBars")
	local function stick(name, x, y) watch.scripts.OnGamePadStick(watch, name, x, y) end
	-- Whether keyBlock was up to take the press or the release.
	local function key(k, isDown)
		if not keyBlock.shown then return false end
		keyBlock.scripts[isDown and "OnGamePadButtonDown" or "OnGamePadButtonUp"](keyBlock, k)
		return true
	end
	local function endFrame() if watch.shown then watch.scripts.OnUpdate(watch, 0) end end
	local function debugged(text) for _, line in ipairs(ns.db.debugLog) do if line:find(text, 1, true) then return true end end end
	ns.db.options.debug = true
	check(watch.stickOn and watch.propagate == true and not watch.padButtons and watch.strata == "BACKGROUND" and not watch.mouse, "flyout block: watch sees the sticks only and hands them on")
	check(keyBlock.padButtons and keyBlock.propagate == false and not keyBlock.stickOn and keyBlock.strata == "FULLSCREEN_DIALOG" and not keyBlock.mouse, "flyout block: keyBlock takes buttons, above the flyouts, no mouse")
	cells(true)
	check(W.cvars[AXIS] == "1" and not watch.shown and not keyBlock.shown, "flyout block: no flyout open: both down")
	flyout:Show()
	check(watch.shown and not keyBlock.shown, "flyout block: a flyout open: watch up, keyBlock down")
	stick("Right", 0, 0.2)
	check(not keyBlock.shown, "flyout block: a small push: nothing")
	stick("Right", 0, 0.4)
	check(keyBlock.shown, "flyout block: nearing the threshold, moving out: keyBlock up")
	check(key("PADRSTICKUP", true) and not keyBlock.shown and debugged("caught PADRSTICKUP, raised at 0.40"), "flyout block: the stick key caught, keyBlock down at once, logged with the value")
	endFrame()
	stick("Right", 0, 0.8)
	check(not keyBlock.shown, "flyout block: held out past it: no new pulse")
	stick("Right", 0, 0.45)
	check(not keyBlock.shown, "flyout block: coming back in: no pulse")
	stick("Right", 0, 0.1)
	stick("Right", 0, 0.42)
	check(keyBlock.shown, "flyout block: back under the release point, out again: up")
	endFrame()
	check(not keyBlock.shown and debugged("no PADRSTICKUP key this frame at 0.42"), "flyout block: no key that frame: down at its end, logged")
	-- The trigger in a pulse frame: taken, so keyBlock stays until its release, through the frame's end and the flyout's close.
	stick("Right", 0.45, 0.1)
	check(key("PADLTRIGGER", true) and debugged("held PADLTRIGGER"), "flyout block: L2 in the pulse frame: taken, logged")
	endFrame()
	check(keyBlock.shown, "flyout block: the frame's end: still up, L2 still down")
	check(key("PADRSTICKRIGHT", true) and keyBlock.shown, "flyout block: a stick key meanwhile: caught, still up for L2")
	flyout:Hide()
	check(keyBlock.shown and not watch.shown, "flyout block: the flyout closed: watch down, keyBlock up for L2's release")
	ns.commands.flyoutblock({ "off" })
	check(keyBlock.shown, "flyout block: switched off: keyBlock still up for L2's release")
	check(key("PADLTRIGGER", false) and not keyBlock.shown, "flyout block: L2's release goes to keyBlock, then down")
	ns.commands.flyoutblock({ "on" })
	-- Our keys off: no pulse.
	cells(false)
	flyout:Show()
	stick("Right", 0, 0.45)
	check(W.cvars[AXIS] == "0" and watch.shown and not keyBlock.shown, "flyout block: our keys off: no pulse")
	stick("Right", 0, 0)
	cells(true)
	-- A ring of ours open: its keys reach its bindings.
	open()
	stick("Right", 0, 0.45)
	check(ring.shown and not keyBlock.shown, "flyout block: a ring of ours open: no pulse")
	press("PAD2", true)
	nextFrame()
	stick("Right", 0, 0)
	stick("Right", 0, 0.45)
	check(not ring.shown and keyBlock.shown, "flyout block: our ring closed, the flyout still open: pulses again")
	endFrame()
	-- /fct flyoutblock: off for the session, on again.
	ns.commands.flyoutblock({ "off" })
	stick("Right", 0, 0)
	stick("Right", 0, 0.45)
	check(not watch.shown and not keyBlock.shown and printed[#printed]:find("off for this session", 1, true), "flyoutblock off: watch down, no pulse, said")
	ns.commands.flyoutblock({})
	check(printed[#printed]:find("off for this session", 1, true), "flyoutblock: no word: says the state, changes nothing")
	ns.commands.flyoutblock({ "on" })
	check(watch.shown and printed[#printed]:find("on for this session", 1, true), "flyoutblock on: watch up again")
	-- A flyout closed by a stick key that got past: logged as a leak.
	stick("Right", 0, 0)
	stick("Right", 0, 0.45)
	endFrame()
	stick("Right", 0, 0.6)
	flyout:Hide()
	check(not watch.shown and not keyBlock.shown and debugged("leaked? a flyout closed with PADRSTICKUP at 0.60"), "flyout block: a flyout closed with a stick out and no key caught: logged as a leak")
	ns.db.options.debug = false
end

-- Stale pick: a held ring opened with its stick already pushed ignores that slot until the stick re-centres or moves
-- to another one.
aim(90)
press("PADDRIGHT", true)
check(ring.shown and ring.attrs["ps-stale"] == 3 and Rings.Trace[#Rings.Trace]:find("stale=3", 1, true), "stale: opened with the stick on slot 3, the ringlog says so")
check(press("PADDRIGHT", false) == nil and not ring.shown, "stale: released still there: a Hold ring closes, nothing fired")
aim(90)
press("PADDRIGHT", true)
aim(180)
check(press("PADDRIGHT", false) == "item item:6948", "stale: moved to another slot, that one fires")
aim(90)
press("PADDRIGHT", true)
aim(180)
press("PADRSTICKDOWN", true)
aim(90)
check(press("PADDRIGHT", false) == "spell 639", "stale: moved off and back, slot 3 fires")
aim(90)
press("PADDRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == nil and ring.shown and ring.attrs["ps-stale"] == nil, "stale: its key released in the middle: still open, slot 3 aimable again")
aim(90)
press("PADRSTICKRIGHT", true)
aim(0, 0)
check(press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "stale: then a flick to slot 3 fires it")
press("PADDRIGHT", false)
aim(0, 0)
open()
check(ring.attrs["ps-stale"] == nil, "stale: opened centred, nothing ignored")
press("PAD2", true)
assert(Rings.SetShow(heals.id, "toggle"))
aim(90)
press("PADDRIGHT", true)
check(press("PADDRIGHT", false) == nil and ring.shown, "stale: a Toggle ring released still there stays open, nothing fired")
check(press("PAD2", true) == nil and not ring.shown, "stale: then B closes it")
assert(Rings.SetShow(heals.id, "hold"))
nextFrame()

-- An apply that fails is reported once; after one that works, the next failure is reported again.
ns.db.options.debug = true
local function failures()
	local n = 0
	for _, line in ipairs(ns.db.debugLog) do if line:find("rings apply failed", 1, true) then n = n + 1 end end
	return n
end
local function failApply()
	ring.SetAttribute = function() error("boom") end
	ns.Fire("FCT_ACTIVE_CHANGED")
	ring.SetAttribute = nil
end
failApply()
failApply()
check(failures() == 1, "failed: reported once while it keeps failing")
ns.Fire("FCT_ACTIVE_CHANGED")
failApply()
check(failures() == 2, "failed: after an apply that works, the next failure is reported")
ns.db.options.debug = false

-- Native sticks: while a held ring aims with one stick, the other stays the game's own analog stick. pass (BACKGROUND,
-- propagates) sees every stick event; block (TOOLTIP, doesn't) goes up only just before the aiming stick's virtual
-- twin. One frame of events as the game sends them: raw sticks in order, then their twins; each goes to block when it
-- is shown (kept from the game), else on through pass to the game. Then pass's OnUpdate ends the frame.
local pass, block = frames.ForeverControllerTweaksRingStickPass, frames.ForeverControllerTweaksRingStickBlock
local ORDER = { "Left", "Right", "Gyro" }
local function sticksFrame(raws, twins)
	local reached, events = {}, {}
	for _, raw in ipairs(ORDER) do if raws[raw] then events[#events + 1] = raw end end
	for _, raw in ipairs(ORDER) do if raws[raw] and twins ~= false then events[#events + 1] = Rings.TWIN[raw] end end
	for _, stick in ipairs(events) do
		if block.shown then
			block.scripts.OnGamePadStick(block, stick, 0, 1, 1)
		else
			if pass.shown then pass.scripts.OnGamePadStick(pass, stick, 0, 1, 1) end
			reached[stick] = true
		end
	end
	local blockUp = block.shown
	if pass.shown then pass.scripts.OnUpdate(pass, 1 / 30) end
	return reached, blockUp
end
check(pass.parent == UIParent and block.parent == UIParent and not pass.protected and not block.protected, "sticks: pass and block are our own insecure frames under UIParent")
check(pass.strata == "BACKGROUND" and pass.propagate == true and pass.stickOn == true and block.strata == "TOOLTIP" and block.propagate == false and block.stickOn == true, "sticks: pass propagates at BACKGROUND, block doesn't at TOOLTIP, both set up at load")
check(pass.mouse == false and block.mouse == false and pass.alpha == 0 and block.alpha == 0 and pass.w == 1 and block.h == 1 and not pass.padButtons and not block.padButtons, "sticks: no mouse, no buttons, invisible, 1 x 1")
check(not pass.shown and not block.shown, "sticks: both hidden with no ring")
nextFrame()
W.cvars[AXIS], W.writes = "0", {}
-- A right-stick ring.
open()
check(pass.shown and not block.shown, "right aim: pass up, block down")
local reached, blockUp = sticksFrame({ Left = true, Right = true })
check(reached.Movement and not reached.Camera and not blockUp and not block.shown, "right aim, both raw sticks: Movement reaches the game, Camera is swallowed, block down after")
reached = sticksFrame({ Right = true })
check(reached.Right and not reached.Camera, "right aim, only Right fired: block up at Right, Camera swallowed")
reached = sticksFrame({ Left = true, Right = true, Gyro = true })
check(reached.Movement and reached.Look and not reached.Camera, "right aim with the gyro: Look is left alone")
reached = sticksFrame({ Left = true })
check(reached.Movement and not block.shown, "right aim, only the left stick: it walks")
-- A twin that never came: the end of the frame takes block down and wipes the frame.
pass.scripts.OnGamePadStick(pass, "Right")
check(block.shown, "end of frame: block up at Right")
pass.scripts.OnUpdate(pass, 1 / 30)
check(not block.shown, "end of frame: block down though Camera never came")
pass.scripts.OnGamePadStick(pass, "Left")
pass.scripts.OnGamePadStick(pass, "Right")
check(not block.shown, "end of frame: Left fired, block waits for Movement")
pass.scripts.OnUpdate(pass, 1 / 30)
reached = sticksFrame({ Left = true })
check(reached.Movement and not block.shown, "end of frame: the wait is wiped, the next frame's Movement still walks")
-- The aiming stick still fires through its keys.
aim(90)
local flicked = press("PADRSTICKRIGHT", true) == nil
aim(90, 0.3)
check(flicked and press("PADRSTICKRIGHT", false) == "spell 639" and not ring.shown, "right aim: the ring aims with the right stick and fires")
check(not pass.shown and not block.shown, "closed with the stick near the middle: pass down")
nextFrame()
-- A stick already pushed as the ring opens keeps running natively: the keys come on at once.
W.sticks = { { x = 0, y = 0.9 }, { x = 0, y = 0 } }
press("PADDRIGHT", true)
check(ring.shown and W.cvars[AXIS] == "1" and pass.shown, "running as the ring opens: the keys on at once, the left stick still the game's")
reached = sticksFrame({ Left = true, Right = true })
check(reached.Movement and not reached.Camera, "running as the ring opens: Movement goes on")
press("PAD2", true)
nextFrame()
check(W.cvars[AXIS] == "1", "closed: the keys stay on, a ring on a cell")
-- A left-stick ring: Movement is swallowed, Camera goes on; a raw Right reaching block is harmless.
assert(Rings.SetStick(heals.id, "left"))
open()
reached, blockUp = sticksFrame({ Left = true, Right = true })
check(not reached.Movement and reached.Camera and not blockUp, "left aim: Movement swallowed, Camera reaches the game, block down after")
reached = sticksFrame({ Right = true })
check(reached.Camera, "left aim, only the right stick: the camera moves")
press("PAD2", true)
nextFrame()
assert(Rings.SetStick(heals.id, "right"))
-- Removed: nothing binds the free stick's keys to movement or the camera, and the free frames are gone.
local MOVES = { MOVEFORWARD = true, MOVEBACKWARD = true, STRAFELEFT = true, STRAFERIGHT = true, TURNLEFT = true, TURNRIGHT = true, PITCHUP = true, PITCHDOWN = true }
local function movesBound()
	for _, list in ipairs({ W.bindings, W.prio }) do
		for _, b in pairs(list) do if b.command and MOVES[b.command] then return true end end
	end
end
open()
local rightOpen = movesBound()
press("PAD2", true)
assert(Rings.SetStick(heals.id, "left"))
open()
local leftOpen = movesBound()
press("PAD2", true)
nextFrame()
check(not (rightOpen or leftOpen or movesBound()), "removed: no movement or camera binding, open or closed")
check(not (frames.ForeverControllerTweaksRingFree or frames.ForeverControllerTweaksRingFreeWatch or frames.ForeverControllerTweaksRingKeyWait or frames.ForeverControllerTweaksRingStickHold), "removed: the free frames and the old hold frame don't exist")
assert(Rings.SetStick(heals.id, "right"))
-- A touch ring aims with no stick: nothing shown.
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
check(ring.shown and not pass.shown and not block.shown, "touch: pass and block stay down")
secure(ring.RunAttribute, ring, "_close")
nextFrame()
aim(0, 0)

-- The Stick setting: stored per ring for the snippets; Left aims with the left stick wherever the ring opens, Dynamic
-- with the left on a face button and the right on a D-pad button. The release reads that stick only.
local function aimLeft(degrees)
	local a = math.rad(degrees)
	W.sticks = { { x = math.sin(a), y = math.cos(a) }, { x = 0, y = 0 } }
end
for _, stick in ipairs({ "left", "dynamic", "right" }) do
	assert(Rings.SetStick(heals.id, stick))
	check(ring.attrs[p .. "s"] == stick, "stick: " .. stick .. " stored for the snippets")
end
assert(Rings.SetStick(heals.id, "left"))
W.combat = true
press("PADDRIGHT", true)
check(ring.attrs["ps-aim"] == 1 and ring.attrs["ps-aimside"] == "left", "stick: left from a D-pad button aims with the left stick")
check(W.prio.PADLSTICKUP and W.prio.PADLSTICK and not W.prio.PADRSTICKUP, "keys: aiming left binds the left stick's keys")
aim(0)
check(press("PADDRIGHT", false) == nil and not ring.shown, "stick: left, the right stick doesn't pick: the release closes, nothing fired")
press("PADDRIGHT", true)
aimLeft(90)
check(press("PADDRIGHT", false) == "spell 639", "stick: left, the left stick picks")
W.combat = false
assert(Rings.SetStick(heals.id, "dynamic"))
W.combat = true
press("PADDRIGHT", true)
check(ring.attrs["ps-aim"] == 2 and ring.attrs["ps-aimside"] == "right", "stick: dynamic on a D-pad button aims with the right stick")
aim(90)
check(press("PADDRIGHT", false) == "spell 639", "stick: dynamic on D-pad right, the right stick picks")
press("PAD1", true)
check(ring.attrs["ps-aim"] == 1 and ring.attrs["ps-aimside"] == "left", "stick: dynamic on a face button aims with the left stick")
aim(90)
check(press("PAD1", false) == nil and not ring.shown, "stick: dynamic on a face button, the right stick doesn't pick")
press("PAD1", true)
aimLeft(0)
check(press("PAD1", false) == "spell Fireball", "stick: dynamic on a face button, the left stick picks")
W.combat = false
assert(Rings.SetStick(heals.id, "right"))
assert(ns.Face.SetCellEntry("DR", "T", nil))

-- On a back paddle without a role: the same route on RT's layer, armed through the paddle router's name (a handle
-- can't pass RunAttribute); a dynamic ring aims with the right stick there.
local realDevice = ns.Device.Current
ns.Device.Current = function() return { key = "054c/0ce6", raw = { P1 = { button = 16 } } } end
ns.Fire("FCT_LAYOUT_CHANGED", "device")
assert(ns.Face.Routable("P1", "R", ringEntry) and ns.Face.SetCellEntry("P1", "R", ringEntry))
local paddle1 = frames.ForeverControllerTweaksPaddle1
check(paddle1.attrs["ps-ring-right"] == heals.id and paddle1.attrs["frameref-rings"] == ring and ring.attrs["frameref-ForeverControllerTweaksPaddle1"] == paddle1 and W.bindings.PADPADDLE1, "paddle: the ring on its router, known to the ring by name")
W.combat = true
W.held = { [15] = true }
aim(0, 0)
check(press("PADPADDLE1", true) == nil and ring.shown and ring.attrs["ps-mode"] == "hold", "paddle: RT + paddle 1 opens the ring")
W.held = {}
aim(90)
check(press("PADPADDLE1", false) == "spell 639" and not ring.shown and paddle1.attrs.typerelease == "spell", "paddle: the release fires the aimed slot and closes")
check(press("PADPADDLE1", true) == false and not ring.shown, "paddle: no top cell, nothing opens")
W.combat = false
assert(Rings.SetStick(heals.id, "dynamic"))
W.combat = true
W.held = { [15] = true }
aim(0, 0)
press("PADPADDLE1", true)
check(ring.attrs["ps-aim"] == 2 and ring.attrs["ps-aimside"] == "right", "paddle: a dynamic ring aims with the right stick")
aim(90)
check(press("PADPADDLE1", false) == "spell 639", "paddle: dynamic, the right stick picks")
W.held = {}
W.combat = false
assert(Rings.SetStick(heals.id, "right"))
assert(ns.Face.SetCellEntry("P1", "R", nil))
check(W.bindings.PADPADDLE1 == nil, "paddle: given back, native")
ns.Device.Current = realDevice
ns.Fire("FCT_LAYOUT_CHANGED", "device")

-- After a held ring closes, its aiming stick is still pushed: the same pass and block keep that stick's twin from the
-- game until it is back near the middle (or a second has passed outside a cast), the other stick going on. Shown and
-- hidden in combat; the setup calls are never made there.
local stickCalls = 0
local realEnable, realPropagate = Frame.EnableGamePadStick, Frame.SetPropagateKeyboardInput
Frame.EnableGamePadStick = function(...) stickCalls = stickCalls + 1 return realEnable(...) end
Frame.SetPropagateKeyboardInput = function(...) stickCalls = stickCalls + 1 return realPropagate(...) end
W.combat = true
local function openHeld() secure(ring.RunAttribute, ring, "_open", heals.id, "hold") end
openHeld()
check(pass.shown, "combat: a held ring raises pass")
aim(90)
secure(ring.RunAttribute, ring, "_close")
check(not pass.shown, "combat: closed, pass down until the hold-off")
Rings.HoldStick("right", 2)
check(pass.shown and not block.shown, "hold-off: shown after a close with the right stick pushed")
reached = sticksFrame({ Left = true, Right = true })
check(reached.Movement and not reached.Camera, "hold-off: Camera kept, the left stick walks")
pass.scripts.OnUpdate(pass, 0.5)
check(pass.shown, "hold-off: still pushed, still held")
aim(0, 0)
pass.scripts.OnUpdate(pass, 1 / 60)
check(not pass.shown and not block.shown, "hold-off: back in the middle, both down")
Rings.HoldStick("right", 2)
check(not pass.shown, "hold-off: nothing while the stick is already in the middle")
aimLeft(90)
Rings.HoldStick("left", 1)
reached = sticksFrame({ Left = true, Right = true })
check(not reached.Movement and reached.Camera, "hold-off: aiming left, Movement kept, the camera moves")
pass.scripts.OnUpdate(pass, 0.6)
check(pass.shown, "hold-off: within the second")
pass.scripts.OnUpdate(pass, 0.5)
check(not pass.shown and not block.shown, "hold-off: a reading that never settles is let go after a second")
-- A ring opened again during a hold-off takes pass over: no timer while it is open.
aimLeft(90)
Rings.HoldStick("left", 1)
openHeld()
pass.scripts.OnUpdate(pass, 2)
check(pass.shown and pass.side == "right" and not pass.left, "hold-off: a ring opened again takes it over, no timer")
secure(ring.RunAttribute, ring, "_close")
nextFrame()
-- Through a cast (a heal aimed with the left stick): the second doesn't run while the player casts or channels; the
-- stick back in the middle still lets go; after the cast the cap runs on.
local castEvent = function(event) pass.scripts.OnEvent(pass, event, "player") end
aimLeft(90)
Rings.HoldStick("left", 1)
castEvent("UNIT_SPELLCAST_START")
pass.scripts.OnUpdate(pass, 2.5)
check(pass.shown, "hold-off cast: a 2.5 s cast keeps the left stick held")
castEvent("UNIT_SPELLCAST_SUCCEEDED")
castEvent("UNIT_SPELLCAST_STOP")
pass.scripts.OnUpdate(pass, 0.5)
check(pass.shown, "hold-off cast: after the cast the second starts running")
pass.scripts.OnUpdate(pass, 0.6)
check(not pass.shown, "hold-off cast: and the cap lets go a second after the cast ended")
Rings.HoldStick("left", 1)
castEvent("UNIT_SPELLCAST_CHANNEL_START")
castEvent("UNIT_SPELLCAST_SUCCEEDED")
pass.scripts.OnUpdate(pass, 5)
check(pass.shown, "hold-off cast: a channel keeps it too, its SUCCEEDED at the start ends nothing")
W.sticks[1] = { x = 0.1, y = 0 }
pass.scripts.OnUpdate(pass, 1 / 60)
check(not pass.shown, "hold-off cast: mid-channel, the stick back in the middle lets go")
castEvent("UNIT_SPELLCAST_CHANNEL_STOP")
aimLeft(90)
Rings.HoldStick("left", 1)
castEvent("UNIT_SPELLCAST_START")
ns.Fire("PLAYER_ENTERING_WORLD")
pass.scripts.OnUpdate(pass, 1.1)
check(not pass.shown, "hold-off cast: entering the world drops a cast whose stop never came")
aim(0, 0)
check(stickCalls == 0, "combat: opening, closing and the hold-off never call EnableGamePadStick or SetPropagateKeyboardInput")
Frame.EnableGamePadStick, Frame.SetPropagateKeyboardInput = realEnable, realPropagate
W.combat = false
nextFrame()

-- The snippet picks as Rings.SlotAt does, all round.
local target = frame("Target", "SecureActionButtonTemplate")
-- A handle can't be passed: the ring knows a button by a frame ref name, as Face sets one per router.
SecureHandlerSetFrameRef(ring, "Target", target)
secure(ring.RunAttribute, ring, "_open", heals.id, "hold")
aim(90)
secure(ring.RunAttribute, ring, "_release", target)
check(target.attrs.typerelease == nil and ring.shown, "snippet: a handle passed to RunAttribute arrives as nil: nothing armed, nothing closed")
secure(ring.RunAttribute, ring, "_close")
check(ring.attrs["frameref-ForeverControllerTweaksFaceBottom"] == frames.ForeverControllerTweaksFaceBottom and ring.attrs["frameref-ForeverControllerTweaksDpadRight"] == frames.ForeverControllerTweaksDpadRight, "face: the ring holds a frame ref to every router, by its name")
for degrees = 0, 359, 7 do
	aim(0, 0)
	secure(ring.RunAttribute, ring, "_open", heals.id, "hold")
	aim(degrees)
	secure(ring.RunAttribute, ring, "_release", "Target")
	local i = Rings.SlotAt(W.sticks[2].x, W.sticks[2].y, 8)
	check(target.attrs.typerelease == ring.attrs[p .. "t" .. i], "snippet: same pick as SlotAt at " .. degrees)
end
-- A release that didn't open a held ring does nothing.
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
secure(ring.RunAttribute, ring, "_release", "Target")
check(target.attrs.typerelease == nil and ring.shown, "snippet: a touch ring ignores a release")
secure(ring.RunAttribute, ring, "_close")

-- A vehicle takes the routed keys away: the ring closes.
secure(ring.RunAttribute, ring, "_open", heals.id, "hold")
cond("vehicleui", true)
check(not ring.shown and ring.attrs["ps-ring"] == nil, "guard: a vehicle closes the ring")
cond("vehicleui", false)

-- On a touch button: a tap opens, a tap on a slot fires it and closes, a tap outside closes.
assert(ns.Touch.Set("enabled", true))
assert(ns.Touch.SetEntry("left", 1, ringEntry))
local touch = ns.Touch.Button("left", 1)
check(touch.attrs["ps-ring-T"] == heals.id and touch.attrs["frameref-rings"] == ring, "touch: the ring on the button")
nextFrame()
W.combat = true
local writes = #W.writes
check(click(touch, true) == nil and ring.shown and ring.attrs["ps-mode"] == "touch", "touch: a tap opens")
check(W.cvars.GamePadStickAxisButtons == "1" and #W.writes == writes and lastHold() == false, "touch: a touch ring leaves GamePadStickAxisButtons and Remap alone")
local slot1 = frames.ForeverControllerTweaksRingSlot1
check(click(slot1, false) == "spell Fireball" and not ring.shown, "touch: a slot tap fires and closes")
click(touch, true)
check(click(touch, true) == nil and not ring.shown, "touch: a second tap on the button closes")
click(touch, true)
local catcher = frames.ForeverControllerTweaksRingCatcher
secure(run, catcher.env, "self,button,down", catcher.attrs._onclick, catcher, "LeftButton", false)
check(not ring.shown, "touch: a tap outside closes")
W.combat = false

-- Healer mode (design/healer-mode.md): spells, spell groups and items only; a 7-place ring per binding, always Hold,
-- Dynamic, Compact, each place on its unit; a native crossbar cell copies its slot's spell and gives it back when off.
check(Rings.HealerAllowed(Actions.Find("spell:133")) and Rings.HealerAllowed(Actions.Find("spellgroup:Holy Light")) and Rings.HealerAllowed(Actions.Find("item:6948")), "healer: spells, spell groups and items can")
check(select(2, Rings.HealerAllowed(Actions.Find("mount:7"))) == "This button holds a mount." and select(2, Rings.HealerAllowed(Actions.Find("game:sit"))) == "This button holds a game action." and select(2, Rings.HealerAllowed(nil)) == "This button is empty.", "healer: other kinds and an empty button can't, with why")
check(select(2, ns.Face.SetHealer("FB", "T", true)) == "This button holds a ring." and not ns.Face.CellEntry("FB", "T").healer, "healer: refused on a ring cell, nothing changed")
W.combat = true
check(select(2, ns.Face.SetHealer("FB", "T", false)) == "out of combat only", "healer: switched out of combat only")
W.combat = false

-- Shadow slots (Actions.lua, its own spec) stand in: a spell placed on one is slot 150.
local shadow, releaseShadow = Actions.Shadow, Actions.ReleaseShadow
Actions.Shadow, Actions.ReleaseShadow = function() return 150 end, function() return true end
local storage = {}
C_ActionBar.HasAction = function(slot) return storage[slot] ~= nil end
function GetActionInfo(slot) local a = storage[slot]; if a then return a[1], a[2] end end
storage[183] = { "spell", 133 }
check(select(2, ns.Face.SetHealer("DU", "T", true, 2)) == "This button is empty." and ns.Face.CellEntry("DU", "T") == nil, "healer: an empty native slot can't")
assert(ns.Face.SetHealer("DU", "T", true, 1))
local copy = ns.Face.CellEntry("DU", "T")
check(copy and copy.id == "spell:133" and copy.healer and copy.native and storage[183], "healer: a native cell copies its slot's spell, the slot kept")
local hid = "hspell133"
check(dpad.attrs["ps-ring-top-1"] == hid and W.bindings.PADDUP, "healer: the D-pad cell opens its healer ring")
local hp, units = "r" .. hid, true
for i, unit in ipairs(Rings.HealerUnits) do units = units and ring.attrs[hp .. "u" .. i] == unit and ring.attrs[hp .. "t" .. i] == "spell" and ring.attrs[hp .. "v" .. i] == 133 end
check(ring.attrs[hp .. "n"] == 7 and ring.attrs[hp .. "s"] == "dynamic" and ring.attrs[hp .. "h"] == "hold" and ring.attrs[hp .. "y"] == "compact" and units and ring.attrs[hp .. "u8"] == nil, "healer: 7 places on You, Party 1-4, Target, Focus, all the spell, Hold, Dynamic, Compact")
check(Rings.Healer(hid).healer and Rings.Healer(hid).icon == copy.icon, "healer: the ring the display draws")
-- The mouse on a Healer mode cell's crossbar button: a click opens its healer ring (as a touch ring, in combat too);
-- the hover shows the spell with a line for Healer mode.
local healCatcher = assert(ns.Face.Catcher("DU", "T"))
W.combat = true
click(healCatcher, false)
check(ring.shown and ring.attrs["ps-ring"] == hid and ring.attrs["ps-mode"] == "touch", "healer: a mouse click opens its healer ring")
secure(ring.RunAttribute, ring, "_close")
W.combat = false
local tipWas, lines = GameTooltip, {}
GameTooltip = { SetOwner = function() end, Show = function() end, SetSpellByID = function(_, id) lines[1] = "spell " .. id end, AddLine = function(_, text) lines[2] = text end }
healCatcher.scripts.OnEnter(healCatcher)
check(lines[1] == "spell 133" and lines[2] and lines[2]:find("Healer mode", 1, true) and not rawget(healCatcher, "UpdateTooltip"), "healer: the hover shows the spell and Healer mode")
GameTooltip = tipWas

-- In combat: a release on a unit casts there; missing, hostile, centred: nothing. Dead allies stay pickable.
W.units = { player = "friend", party1 = "friend", party3 = "dead", target = "hostile" }
W.combat = true
local STEP = 360 / 7
local function heal(at)
	aim(0, 0)
	press("PADDUP", true)
	if at then aim(at) end
	return press("PADDUP", false)
end
check(heal(0) == "spell 133" and dpad.attrs.unit == "player" and dpad.attrs.checkselfcast == nil and dpad.attrs.checkmouseovercast == nil, "healer: You, cast on the player, no self/mouseover cast checks")
check(heal(STEP) == "spell 133" and dpad.attrs.unit == "party1" and not ring.shown, "healer: Party 1")
check(heal(3 * STEP) == "spell 133" and dpad.attrs.unit == "party3", "healer: a dead ally is pickable")
check(heal(2 * STEP) == nil and not ring.shown and not next(W.prio), "healer: a missing Party 2, nothing cast, the ring closes")
check(heal(5 * STEP) == nil and heal(6 * STEP) == nil and heal() == nil and not ring.shown, "healer: hostile Target, no Focus, the centre: nothing")
aim(0, 0)
press("PADDUP", true)
check(dpad.attrs.unit == nil, "healer: the next press takes the unit off the button")
aim(STEP)
press("PADRSTICKRIGHT", true)
check(ring.attrs["ps-pick"] == 2, "healer: a stick key keeps Party 1")
aim(5 * STEP)
press("PADRSTICKLEFT", true)
check(ring.attrs["ps-pick"] == nil, "healer: rolled on to the hostile Target, the kept pick is dropped")
aim(0, 0)
check(press("PADDUP", false) == nil and not ring.shown, "healer: then let go, nothing cast")
check(Rings.HealerRing(Actions.Find("item:6948")) == nil and Rings.HealerRing(copy) == hid, "healer: in combat no new ring is written; a written one still opens")
W.combat = false
secure(ring.RunAttribute, ring, "_open", heals.id, "touch")
check(frames.ForeverControllerTweaksRingSlot1.attrs.unit == nil and frames.ForeverControllerTweaksRingSlot1.attrs.checkselfcast == true, "healer: an ordinary ring's slot has no unit, cast checks on")
secure(ring.RunAttribute, ring, "_close")

-- Last target (design/1.5.0.md 6): off by default; on, a binding's middle release casts on the place it last healed,
-- only while that unit can be helped. It remembers the place, per binding and character.
check(not ns.Face.CellEntry("DU", "T").healerLast and Rings.Healer(hid).middle == "cancel" and ring.attrs[hp .. "m"] == nil, "healer last: off by default")
check(select(2, ns.Face.SetHealerMiddle("DD", "T", "last")) == "Healer mode is off on this button.", "healer last: only on a button in Healer mode")
W.combat = true
check(select(2, ns.Face.SetHealerMiddle("DU", "T", "last")) == "out of combat only", "healer last: switched out of combat only")
W.combat = false
assert(ns.Face.SetHealerMiddle("DU", "T", "last"))
local lid = hid .. "_last"
check(ns.Face.CellEntry("DU", "T").healerLast and dpad.attrs["ps-ring-top-1"] == lid and ring.attrs["r" .. lid .. "m"] == "last" and Rings.Healer(lid).middle == "last", "healer last: the binding's own ring, its middle written")
W.combat = true
check(heal(STEP) == "spell 133" and dpad.attrs.unit == "party1" and ns.Face.CharDB().ringLast[lid][1] == 2, "healer last: a cast remembers the place")
check(heal() == "spell 133" and dpad.attrs.unit == "party1" and not ring.shown, "healer last: let go in the middle, cast on Party 1 again")
W.units.party1 = "hostile"
check(heal() == nil and not ring.shown, "healer last: the place can't be helped now, nothing cast")
W.units.party1 = nil
check(heal() == nil and not ring.shown, "healer last: the place is empty, nothing cast")
W.units.party1 = "friend"
check(heal(0) == "spell 133" and dpad.attrs.unit == "player" and heal() == "spell 133" and dpad.attrs.unit == "player", "healer last: aiming elsewhere moves it")
check(Rings.LiveIcon(lid) ~= nil and ns.Face.CellEntry("DU", "T").icon == copy.icon, "healer last: the button keeps the spell's icon")
W.combat = false
ns.Fire("PLAYER_ENTERING_WORLD")
check(ring.attrs["r" .. lid .. "l"] == 1, "healer last: the place restored after a reload")
assert(ns.Face.SetHealerMiddle("DU", "T", "cancel"))
check(not ns.Face.CellEntry("DU", "T").healerLast and dpad.attrs["ps-ring-top-1"] == hid, "healer last: off again, the plain healer ring")
W.combat = true
check(heal() == nil, "healer last: off, the middle casts nothing")
W.combat = false

-- Yourself: letting go in the middle (and A with nothing aimed) casts on the player, whoever was healed last. A third
-- middle, kept beside the specs flag ("on") so an older build reads Healer mode on with Cancel.
do
	check(select(2, ns.Face.SetHealerMiddle("DU", "T", "both")) == "unknown middle both", "yourself: only cancel, last or self")
	assert(ns.Face.SetHealerMiddle("DU", "T", "self"))
	local sid = hid .. "_self"
	local duRow = ns.Face.CharDB().cells[ns.Device.Current().key].DU.T
	local duStored = duRow[1] or duRow
	check(ns.Face.CellEntry("DU", "T").healerMiddle == "self" and dpad.attrs["ps-ring-top-1"] == sid and ring.attrs["r" .. sid .. "m"] == "self" and Rings.Healer(sid).middle == "self", "yourself: the binding's own ring, its middle written")
	check(not duStored.specs or duStored.specs[1] ~= "self", "yourself: never a specs value an older build would drop")
	W.combat = true
	check(heal() == "spell 133" and dpad.attrs.unit == "player" and not ring.shown, "yourself: let go in the middle, cast on you")
	check(heal(STEP) == "spell 133" and dpad.attrs.unit == "party1" and heal() == "spell 133" and dpad.attrs.unit == "player", "yourself: still you after healing Party 1")
	aim(0, 0)
	press("PADDUP", true)
	check(press("PAD1", true) == nil and press("PAD1", false) == "spell 133" and frames.ForeverControllerTweaksRingKey.attrs.unit == "player" and not ring.shown, "yourself: A with nothing aimed casts on you")
	press("PADDUP", false)
	W.combat = false
	assert(ns.Face.SetHealerMiddle("DU", "T", "last"))
	check(ns.Face.CellEntry("DU", "T").healerLast and not ns.Face.CellEntry("DU", "T").healerMiddle and dpad.attrs["ps-ring-top-1"] == lid, "yourself: Last target instead clears it")
	assert(ns.Face.SetHealerMiddle("DU", "T", "self"))
	assert(ns.Face.SetHealerMiddle("DU", "T", "cancel"))
	check(not ns.Face.CellEntry("DU", "T").healerMiddle and dpad.attrs["ps-ring-top-1"] == hid, "yourself: Cancel clears it, the plain healer ring")
end

-- After a cast: Stay open makes the healer ring a Toggle ring with stay: a press opens it, every cast fires and it
-- stays, aimed back at the middle; the button again or B closes it. Close (the default) is the Hold ring above.
do
	check(ring.attrs[hp .. "o"] == nil and Rings.Healer(hid).show == "hold" and not ns.Face.CellEntry("DU", "T").healerStay, "healer stay: off by default, a Hold ring")
	check(select(2, ns.Face.SetHealerStay("DD", "T", true)) == "Healer mode is off on this button.", "healer stay: only on a button in Healer mode")
	W.combat = true
	check(select(2, ns.Face.SetHealerStay("DU", "T", true)) == "out of combat only", "healer stay: switched out of combat only")
	W.combat = false
	assert(ns.Face.SetHealerStay("DU", "T", true))
	local tid = hid .. "_stay"
	check(ns.Face.CellEntry("DU", "T").healerStay and dpad.attrs["ps-ring-top-1"] == tid and ring.attrs["r" .. tid .. "h"] == "toggle" and ring.attrs["r" .. tid .. "o"] == true and Rings.Healer(tid).stay, "healer stay: the binding's own Toggle ring with stay")
	W.combat = true
	aim(0, 0)
	press("PADDUP", true)
	check(press("PADDUP", false) == nil and ring.shown and ring.attrs["ps-ring"] == tid, "healer stay: a press opens it and it stays")
	aim(STEP)
	press("PADRSTICKRIGHT", true)
	aim(0, 0)
	check(press("PADRSTICKRIGHT", false) == "spell 133" and frames.ForeverControllerTweaksRingKey.attrs.unit == "party1" and ring.shown, "healer stay: the stick let go casts on Party 1, the ring stays")
	check(press("PAD1", true) == nil and press("PAD1", false) == nil and ring.shown, "healer stay: A centred with Cancel casts nothing, the ring stays")
	aim(0)
	check(press("PAD1", true) == nil and press("PAD1", false) == "spell 133" and frames.ForeverControllerTweaksRingKey.attrs.unit == "player" and ring.shown, "healer stay: A casts on You, the ring stays")
	aim(0, 0)
	check(click(frames.ForeverControllerTweaksRingSlot4, false) == "spell 133" and ring.shown, "healer stay: a click casts on Party 3, the ring stays")
	check(click(frames.ForeverControllerTweaksRingSlot6, false) == false and ring.shown, "healer stay: a hostile Target clicked casts nothing, the ring stays")
	press("PADDUP", true)
	check(not ring.shown, "healer stay: the button again closes it")
	press("PADDUP", false)
	press("PADDUP", true)
	press("PADDUP", false)
	check(ring.shown and press("PAD2", true) == nil and not ring.shown, "healer stay: B closes it")
	W.combat = false
	assert(ns.Face.SetHealerStay("DU", "T", false))
	check(not ns.Face.CellEntry("DU", "T").healerStay and dpad.attrs["ps-ring-top-1"] == hid, "healer stay: Close, the plain Hold ring")
end

-- Off: the copy goes, the cell is native again; a routed entry keeps its action.
assert(ns.Face.SetHealer("DU", "T", false))
check(ns.Face.CellEntry("DU", "T") == nil and dpad.attrs["ps-ring-top-1"] == nil and storage[183], "healer off: the copy is dropped, the slot fires natively again")

-- Healer mode on a native cell is a flag per button, page and spec group, not tied to a spell: the ring casts whatever
-- the slot holds now, while the game calls it helpful.
local group, harmful, spellApi = 1, {}, C_Spell
C_SpecializationInfo = { GetActiveSpecGroup = function() return group end }
C_Spell = setmetatable({ IsSpellHelpful = function(id) return not harmful[id] end }, { __index = spellApi })
local function slotTo(spell)
	storage[183] = { "spell", spell }
	ns.Fire("ACTIONBAR_SLOT_CHANGED", 183)
	nextFrame()
end
local function specTo(n)
	group = n
	ns.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	nextFrame()
end
local function stored()
	local row = ns.Face.CharDB().cells[ns.Device.Current().key].DU
	return row and row.T and row.T[1]
end
slotTo(635)
assert(ns.Face.SetHealer("DU", "T", true, 1))
check(dpad.attrs["ps-ring-top-1"] == "hspell635" and ns.Face.CellEntry("DU", "T").healer and stored().specs[1] == "on" and stored().specs[2] == nil, "spec: Healer mode on in spec 1")
specTo(2)
check(dpad.attrs["ps-ring-top-1"] == nil and ns.Face.CellEntry("DU", "T") == nil and stored().specs[1] == "on", "spec: the same spell in spec 2 fires natively, spec 1's flag kept")
assert(ns.Face.SetHealer("DU", "T", true, 1))
assert(ns.Face.SetHealerMiddle("DU", "T", "last"))
check(dpad.attrs["ps-ring-top-1"] == "hspell635_last" and stored().specs[2] == "last" and stored().specs[1] == "on", "spec: spec 2 has its own flag and Last target")
assert(ns.Face.SetHealerMiddle("DU", "T", "self"))
check(dpad.attrs["ps-ring-top-1"] == "hspell635_self" and stored().specs[2] == "on" and stored().middles[2] == "self" and stored().middles[1] == nil, "spec: Yourself in spec 2, beside its on flag")
assert(ns.Face.SetHealerStay("DU", "T", true))
check(dpad.attrs["ps-ring-top-1"] == "hspell635_self_stay" and ns.Face.CellEntry("DU", "T").healerStay and stored().stays[2] == true and stored().stays[1] == nil, "spec: Stay open in spec 2 only")
specTo(1)
check(dpad.attrs["ps-ring-top-1"] == "hspell635" and not ns.Face.CellEntry("DU", "T").healerStay, "spec: spec 1 keeps Cancel and Close")
specTo(2)
assert(ns.Face.SetHealerMiddle("DU", "T", "last"))
check(stored().specs[2] == "last" and stored().middles == nil and dpad.attrs["ps-ring-top-1"] == "hspell635_last_stay", "spec: Last target again drops Yourself, Stay open kept")
assert(ns.Face.SetHealerMiddle("DU", "T", "self"))
assert(ns.Face.SetHealer("DU", "T", false, 1))
check(stored().specs[2] == nil and stored().middles == nil and stored().stays == nil and stored().specs[1] == "on", "spec: Healer mode off drops its Yourself and Stay open")
assert(ns.Face.SetHealer("DU", "T", true, 1))
assert(ns.Face.SetHealerMiddle("DU", "T", "last"))
specTo(1)
check(dpad.attrs["ps-ring-top-1"] == "hspell635" and not ns.Face.CellEntry("DU", "T").healerLast, "spec: back to spec 1, its own flag routes")
slotTo(133)
check(dpad.attrs["ps-ring-top-1"] == "hspell133" and ns.Face.CellEntry("DU", "T").id == "spell:133", "spec: a new heal dragged into a flagged slot casts through the healer ring")
harmful[639] = true
slotTo(639)
check(dpad.attrs["ps-ring-top-1"] == nil and ns.Face.CellEntry("DU", "T") == nil and stored().specs[1] == "on", "spec: a damage spell in a flagged slot fires natively, the flag kept")
check(select(2, ns.Face.SetHealer("DU", "T", true, 1)) == "This button holds a spell you can't cast on your group." and stored().specs[1] == "on", "spec: Healer mode can't go on over a damage spell")
slotTo(635)
check(dpad.attrs["ps-ring-top-1"] == "hspell635", "spec: a heal again, the ring again")
assert(ns.Face.SetHealer("DU", "T", false, 1))
check(dpad.attrs["ps-ring-top-1"] == nil and stored().specs[1] == nil and stored().specs[2] == "last", "spec: off in spec 1 leaves spec 2's flag")
W.combat = true
specTo(2)
check(dpad.attrs["ps-ring-top-1"] == nil, "spec: a swap in combat waits")
W.combat = false
ns.Fire("PLAYER_REGEN_ENABLED")
check(dpad.attrs["ps-ring-top-1"] == "hspell635_last", "spec: re-routed when combat ends")
assert(ns.Face.SetHealer("DU", "T", false, 1))
check(ns.Face.CellEntry("DU", "T") == nil and stored() == nil, "spec: the last flag off drops the entry")
-- A copy saved before 1.5.7 moves to the spec group active when it is first read.
ns.Face.CharDB().cells[ns.Device.Current().key].DU = { T = { { id = "spell:635", native = true, healer = true, healerLast = true } } }
check(ns.Face.CellEntry("DU", "T").healerLast and stored().specs[2] == "last" and stored().specs[1] == nil, "spec: an old copy moves to the active spec")
specTo(1)
check(ns.Face.CellEntry("DU", "T") == nil and dpad.attrs["ps-ring-top-1"] == nil, "spec: and only that one")
ns.Face.CharDB().cells[ns.Device.Current().key].DU = nil
C_SpecializationInfo, C_Spell, storage[183] = nil, spellApi, { "spell", 133 }
ns.Fire("FCT_LAYOUT_CHANGED", "layout")
assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("spell:133")))
assert(ns.Face.SetHealer("FB", "T", true))
check(ns.Face.CellEntry("FB", "T").healer and router.attrs["ps-ring-top"] == hid, "healer: a routed spell cell opens the ring")
-- The only held ring on a cell is a Healer mode binding: the stick keys go on for a fight, and stay on, all the same.
W.cvars.GamePadStickAxisButtons, W.writes = "0", {}
ns.Fire("PLAYER_REGEN_DISABLED")
check(W.cvars.GamePadStickAxisButtons == "1" and #W.writes == 1, "healer: a fight starts with the stick keys on")
ns.Fire("PLAYER_REGEN_ENABLED")
check(W.cvars.GamePadStickAxisButtons == "1" and #W.writes == 1, "healer: still on after it, a Healer mode binding on a cell")
assert(ns.Face.SetHealerMiddle("FB", "T", "last"))
assert(ns.Face.SetHealerStay("FB", "T", true))
check(ns.Face.CellEntry("FB", "T").healerStay == true and router.attrs["ps-ring-top"] == hid .. "_last_stay", "healer stay: a routed cell's own flag")
assert(ns.Face.SetHealer("FB", "T", false))
check(ns.Face.CellEntry("FB", "T").healerLast == nil and ns.Face.CellEntry("FB", "T").healerStay == nil, "healer off: Last target and Stay open go with it")
check(ns.Face.CellEntry("FB", "T").id == "spell:133" and not ns.Face.CellEntry("FB", "T").healer and router.attrs["ps-ring-top"] == nil, "healer off: a routed cell keeps its spell")
assert(ns.Face.SetCellEntry("FB", "T", ringEntry))
GamepadActionBarBindingUtil = nil
C_ActionBar.HasAction = function() return false end
function GetActionInfo() end

-- A touch button: a tap opens the healer ring; a tapped place casts on its unit, a missing one does nothing.
assert(ns.Touch.SetEntry("left", 2, Actions.Find("spell:133")))
check(select(2, ns.Touch.SetHealer("left", 1, "T", true)) == "This button holds a ring.", "touch healer: refused on a ring")
assert(ns.Touch.SetHealer("left", 2, "T", true))
local touch2 = ns.Touch.Button("left", 2)
check(touch2.attrs["ps-ring-T"] == hid and touch2.attrs["ps-action-T"] == nil and touch2.view.text.badge, "touch healer: the button opens the healer ring and wears the badge")
W.combat = true
click(touch2, true)
check(ring.shown and click(frames.ForeverControllerTweaksRingSlot3, false) == false and ring.shown, "touch healer: a missing Party 2 tapped: nothing, still open")
check(click(slot1, false) == "spell 133" and slot1.attrs.unit == "player" and not ring.shown, "touch healer: You tapped: cast on the player, closed")
W.combat = false
assert(ns.Touch.SetHealer("left", 2, "T", false))
check(touch2.attrs["ps-ring-T"] == nil and touch2.attrs["ps-action-T"] and not ns.Touch.Entry("left", 2).healer and not touch2.view.text.badge, "touch healer off: the spell on its slot again, no badge")
assert(ns.Touch.SetEntry("left", 2, nil))
Actions.Shadow, Actions.ReleaseShadow = shadow, releaseShadow
W.units = {}

-- Middle (design/1.5.0.md 1): Cancel by default; with Use last a Hold ring let go in the middle, or A with nothing
-- aimed, fires the slot this character fired last, and the ring's buttons show its icon. Every fire records the slot
-- (in combat, by the snippets); it is saved per character with the slot's action and dropped when that changes.
assert(Rings.SetStick(heals.id, "right"))
assert(Rings.SetShow(heals.id, "hold"))
check(heals.middle == "cancel" and ring.attrs[p .. "m"] == nil, "middle: Cancel by default, nothing written")
check(not Rings.SetMiddle(heals.id, "first") and heals.middle == "cancel", "middle: cancel or last only")
W.combat = true
check(select(2, Rings.SetMiddle(heals.id, "last")) == "Controller Tweaks changes rings out of combat only.", "middle: set out of combat only")
aim(0, 0)
press("PAD1", true)
aim(90)
check(press("PAD1", false) == "spell 639" and ring.attrs[p .. "l"] == 3, "last: a fire records its slot, in combat")
local function annLast() return ns.Face.CharDB().ringLast[heals.id] end
check(annLast()[1] == 3 and annLast()[2] == "spellgroup:Holy Light", "last: saved for this character with the slot's action")
press("PAD1", true)
aim(0, 0)
check(press("PAD1", false) == nil and not ring.shown, "last: with Cancel, let go in the middle: nothing")
check(Rings.LiveIcon(heals.id) == Rings.Icon(heals), "live icon: with Cancel, the ring's own")
W.combat = false
assert(Rings.SetMiddle(heals.id, "last"))
check(heals.middle == "last" and ring.attrs[p .. "m"] == "last" and ring.attrs[p .. "l"] == 3, "last: Use last written, the pick written back")
local hl = heals.slots[3].icon
check(Rings.LiveIcon(heals.id) == hl and ns.SlotView.EntryIcon(ns.Face.CellEntry("FB", "T")) == hl and touch.view.fallback == hl, "live icon: the last slot's on cells and touch buttons")
W.combat = true
press("PAD1", true)
check(press("PAD1", false) == "spell 639" and not ring.shown, "last: Hold let go in the middle fires the last slot")
press("PAD1", true)
aim(180)
check(press("PAD1", false) == "item item:6948" and annLast()[1] == 5 and touch.view.fallback == heals.slots[5].icon, "last: an aimed fire as before, now the last; the buttons follow in combat")
press("PAD1", true)
aim(45)
check(press("PAD1", false) == nil and ring.attrs[p .. "l"] == 5 and annLast()[1] == 5, "last: an empty slot fires nothing and isn't remembered")
aim(0, 0)
press("PAD1", true)
check(keyUp("PAD1") == "item item:6948" and not ring.shown and press("PAD1", false) == nil, "last: A with nothing aimed fires the last slot")
press("PAD1", true)
press("PAD2", true)
check(not ring.shown and press("PAD1", false) == nil, "last: B still cancels")
click(touch, true)
check(ring.shown and click(slot1, false) == "spell Fireball" and annLast()[1] == 1, "last: a tapped slot is remembered")
W.combat = false
assert(Rings.SetShow(heals.id, "toggle"))
W.combat = true
press("PAD1", true)
check(press("PAD1", false) == nil and ring.shown, "last: a Toggle ring's release only opens it")
check(press("PAD1", true) == nil and press("PAD1", false) == "spell Fireball" and not ring.shown, "last: A again (the ring's now) fires the last slot")
W.combat = false
assert(Rings.SetShow(heals.id, "hold"))
assert(Rings.SetSlot(heals.id, 1, Actions.Find("game:sit")))
check(annLast() == nil and ring.attrs[p .. "l"] == nil and Rings.LiveIcon(heals.id) == Rings.Icon(heals), "last: its slot changed, the pick is dropped")
W.combat = true
press("PAD1", true)
check(press("PAD1", false) == nil and not ring.shown, "last: no pick, the middle fires nothing")
W.combat = false
ns.Face.CharDB().ringLast[heals.id] = { 7, "game:sit" }
assert(Rings.SetCount(heals.id, 6))
check(annLast() == nil and ring.attrs[p .. "l"] == nil, "last: a slot past a smaller count is dropped")
assert(Rings.SetCount(heals.id, 8))
ns.Face.CharDB().ringLast[heals.id] = { 7, "game:sit" }
ns.Fire("PLAYER_ENTERING_WORLD")
check(ring.attrs[p .. "l"] == 7 and Rings.LiveIcon(heals.id) == heals.slots[7].icon, "last: restored after a reload while the slot holds it")
check(Rings.LiveIcon(999) == "Interface\\Icons\\INV_Misc_QuestionMark", "live icon: an unknown ring")
-- What the ring's face draws its cooldown from: the shown slot's spell or item, by id; nothing for macro text, the ring's
-- own icon, an empty or unknown ring.
do
	local function source() local kind, id = Rings.LiveSource(heals.id) return tostring(kind) .. " " .. tostring(id) end
	check(source() == "nil nil" and Rings.LiveSource(999) == nil, "source: a game action has none, nor an unknown ring")
	local picks, old = ns.Face.CharDB().ringLast, ns.Face.CharDB().ringLast[heals.id]
	picks[heals.id] = { 3, "spellgroup:Holy Light" }
	check(source() == "spell 639", "source: the last slot's spell, its top rank")
	picks[heals.id] = { 5, "item:6948" }
	check(source() == "item 6948", "source: another slot used, an item")
	picks[heals.id] = nil
	check(source() == "nil nil" and Rings.LiveIcon(heals.id) == heals.slots[1].icon, "source: no pick, the first slot's, here a game action: " .. source())
	assert(Rings.SetIcon(heals.id, 77))
	check(Rings.LiveIcon(heals.id) == 77 and source() == "nil nil", "source: the ring's own icon has none")
	assert(Rings.SetIcon(heals.id, nil))
	picks[heals.id] = old
	local empty = assert(Rings.New())
	check(Rings.LiveSource(empty.id) == nil, "source: an empty ring has none")
	assert(Rings.Delete(empty.id))
	ns.Fire("PLAYER_ENTERING_WORLD")
end
-- The marker hides on every button of a ring while it is open (ps-ring), and the touch buttons redraw.
check(touch.view.text.marker == true and not Rings.IsOpen(heals.id), "marker: on the touch button that opens the ring")
W.combat = true
press("PAD1", true)
check(Rings.IsOpen(heals.id) and touch.view.text.marker == false, "marker: hidden while the ring is open, in combat")
press("PAD1", false)
check(not Rings.IsOpen(heals.id) and touch.view.text.marker == true, "marker: back when it closes")
W.combat = false
-- A Dynamic ring opened from a stick press aims with the other stick.
assert(Rings.SetStick(heals.id, "dynamic"))
secure(ring.RunAttribute, ring, "_open", heals.id, "hold", "rstick")
local fromR3 = ring.attrs["ps-aimside"]
secure(ring.RunAttribute, ring, "_close")
secure(ring.RunAttribute, ring, "_open", heals.id, "hold", "lstick")
check(fromR3 == "left" and ring.attrs["ps-aimside"] == "right", "dynamic: R3 aims with the left stick, L3 with the right")
secure(ring.RunAttribute, ring, "_close")
assert(Rings.SetStick(heals.id, "right"))

-- The mouse on an open ring (the game's radial flyout): in every mode the slot under the pointer lights as the aim and
-- shows its tooltip, a left click fires it, a right click closes. A held ring's release (and A) fires the hovered slot
-- when the stick aims at nothing; the stick wins. The secure wraps keep ps-hover only for a pointer that moved.
-- The pointer moving onto or off a slot, as the game runs it: the secure wrap's snippet (only with motion), then the
-- slot's own scripts (View.lua hooks them).
local function enter(slot, motion)
	if motion then secure(run, slot.wraps.OnEnter.header.env, "self", slot.wraps.OnEnter.pre, slot) end
	hooked(slot, "OnEnter", motion)
end
local function leave(slot)
	secure(run, slot.wraps.OnLeave.header.env, "self", slot.wraps.OnLeave.pre, slot)
	hooked(slot, "OnLeave", true)
end
-- What View.lua draws with, as no-ops or recorders.
function Frame:CreateMaskTexture() return frame(nil, nil, self) end
function Frame:CreateFontString() return frame(nil, nil, self) end
function Frame:CreateAnimationGroup() return frame(nil, nil, self) end
function Frame:CreateAnimation() return frame(nil, nil, self) end
ns.UI = ns.UI or { ART = "", Glyph = function(parent) return frame(nil, nil, parent) end }
SOUNDKIT, RAID_CLASS_COLORS = {}, {}
local function color() return { GetRGB = function() return 1, 1, 1 end } end
NORMAL_FONT_COLOR, DISABLED_FONT_COLOR, HIGHLIGHT_FONT_COLOR = color(), color(), color()
function UnitExists(unit) return W.units[unit] ~= nil end
function UnitCanAssist(_, unit) return W.units[unit] == "friend" or W.units[unit] == "dead" end
function UnitIsDeadOrGhost(unit) return W.units[unit] == "dead" end
function UnitClass() return "Priest", "PRIEST" end
function UnitHealth() return 1 end
function UnitHealthMax() return 1 end
function SetPortraitTexture() end
function UnitGroupRolesAssigned() return "NONE" end
-- The tooltip: what it shows now, or nil.
local shownTip
GameTooltip = {
	IsOwned = function() return shownTip ~= nil end, Hide = function() shownTip = nil end, Show = function() end,
	SetUnit = function(_, unit) shownTip = "unit " .. unit end, SetSpellByID = function(_, id) shownTip = "spell " .. id end,
	SetItemByID = function(_, id) shownTip = "item " .. id end, SetText = function(_, text) shownTip = "text " .. text end,
}
function GameTooltip_SetDefaultAnchor() end
W.combat = false
assert(Rings.SetMiddle(heals.id, "cancel"))
assert(Rings.SetShow(heals.id, "hold"))
assert(Rings.SetStyle(heals.id, "full"))
local made, create = {}, CreateFrame
function CreateFrame(...) local f = create(...) made[#made + 1] = f return f end
loadModule("Rings", "View")
CreateFrame = create
local display
for _, f in ipairs(made) do if f.parent == ring and not display then display = f end end
local View = Rings.View
local function tick() display.scripts.OnUpdate(display, 0.01) end
local slot = {}
for i = 1, 8 do slot[i] = frames["ForeverControllerTweaksRingSlot" .. i] end
check(slot[3].wraps.OnEnter and slot[3].wraps.OnLeave and slot[3].wrap == slot[3].wraps.OnClick and slot[3].hooks.OnEnter, "mouse: the slots' OnEnter and OnLeave wrapped by the ring, View hooks them (a SetScript would drop the wrap)")

-- Hold, in combat: hover lights and shows the tooltip, leaving clears it; a pointer at rest aims nothing.
W.combat = true
aim(0, 0)
press("PAD1", true)
tick()
enter(slot[3], true)
tick()
check(ring.attrs["ps-hover"] == 3 and View.Focused() == 3 and shownTip == "spell 639", "mouse hold: slot 3 hovered: the aim's highlight and its spell's tooltip")
enter(slot[5], true)
tick()
check(View.Focused() == 5 and shownTip == "item 6948", "mouse hold: an item shows its item tooltip")
leave(slot[5])
tick()
check(ring.attrs["ps-hover"] == nil and View.Focused() == nil and shownTip == nil, "mouse hold: left, cleared")
enter(slot[7], true)
tick()
check(shownTip == "text Sit", "mouse hold: a game action shows its name")
leave(slot[7])
enter(slot[3], false)
tick()
check(ring.attrs["ps-hover"] == nil and View.Focused() == nil and shownTip == nil, "mouse hold: a pointer at rest under the opening ring aims nothing")
check(press("PAD1", false) == nil and not ring.shown, "mouse hold: let go with nothing aimed, nothing fires")

-- Hold release: the hovered slot fires with the stick centred; a pushed stick wins. A fires it too.
aim(0, 0)
press("PAD1", true)
enter(slot[3], true)
check(press("PAD1", false) == "spell 639" and not ring.shown and ring.attrs["ps-hover"] == nil, "mouse hold: let go with slot 3 hovered, stick centred: slot 3 fires, closed")
leave(slot[3])
press("PAD1", true)
enter(slot[3], true)
aim(180)
tick()
check(View.Focused() == 5 and shownTip == nil, "mouse hold: the stick's aim lights over the hovered slot, no tooltip")
check(press("PAD1", false) == "item item:6948" and not ring.shown, "mouse hold: stick pushed at slot 5, slot 3 hovered: slot 5 fires")
leave(slot[3])
aim(0, 0)
press("PAD1", true)
enter(slot[3], true)
check(keyUp("PAD1") == "spell 639" and not ring.shown and press("PAD1", false) == nil, "mouse hold: A with slot 3 hovered fires it")
leave(slot[3])

-- Click: a left click fires the slot, records it and closes; a right click only closes. In combat.
press("PAD1", true)
check(click(slot[3], false) == "spell 639" and ring.attrs[p .. "l"] == 3 and not ring.shown and press("PAD1", false) == nil, "mouse hold: a click on slot 3 fires it (_used), closes; the release then does nothing")
press("PAD1", true)
check(click(slot[3], false, nil, "RightButton") == false and not ring.shown and press("PAD1", false) == nil, "mouse hold: a right click closes, nothing fires")
W.combat = false

-- Toggle: the same hover; the release that opened it ignores the pointer; a click uses the slot.
assert(Rings.SetShow(heals.id, "toggle"))
W.combat = true
press("PAD1", true)
enter(slot[3], true)
check(press("PAD1", false) == nil and ring.shown, "mouse toggle: the opening release ignores a hovered slot")
tick()
check(View.Focused() == 3 and shownTip == "spell 639", "mouse toggle: slot 3 hovered: highlight and tooltip")
leave(slot[3])
tick()
check(View.Focused() == nil and shownTip == nil, "mouse toggle: left, cleared")
check(click(slot[3], false) == "spell 639" and not ring.shown, "mouse toggle: a click on slot 3 fires it, closes")
press("PAD1", true)
press("PAD1", false)
check(click(slot[3], false, nil, "RightButton") == false and not ring.shown, "mouse toggle: a right click closes")
W.combat = false

-- The cast fill: each slot and each healer place gets one (made in that order); a slot reports a spell group's top
-- rank (a spell's own id is the healer ring's below), nothing for an item, a game action or an empty slot, and joins a cast in progress when drawn.
local function castFill(i, healer) return castFills[2 * i - (healer and 0 or 1)] end
press("PAD1", true)
press("PAD1", false)
tick()
check(#castFills == 16 and castFill(3).parent.parent == slot[3] and castFill(3, true).parent.parent == slot[3], "cast fill: one per slot and one per healer place, on that slot")
check(castFill(3).spellOf() == 639, "cast fill: a spell group, its top rank")
check(castFill(5).spellOf() == nil and castFill(7).spellOf() == nil and castFill(2).spellOf() == nil, "cast fill: nothing for an item, a game action, an empty slot")
check(castFill(3).shape == "square" and castFill(3).size == 38 and castFill(3).joined == true, "cast fill: the full wheel's square 38 icon, joined on draw")
check(castFill(2, true).spellOf() == nil, "cast fill: a healer place in an action ring plays nothing")
press("PAD1", true)
press("PAD1", false)

-- Healer: hover shows the unit; a click on a place without a unit does nothing; on one with a unit, it heals there.
W.units = { player = "friend", party1 = "friend" }
W.combat = true
secure(ring.RunAttribute, ring, "_open", hid, "hold")
tick()
enter(slot[2], true)
tick()
check(View.Focused() == 2 and shownTip == "unit party1", "mouse healer: Party 1 hovered: the unit's tooltip")
leave(slot[2])
check(click(slot[3], false) == false and ring.shown, "mouse healer: a click on a missing Party 2: nothing, still open")
enter(slot[3], true)
check(secure(ring.RunAttribute, ring, "_hover") == false, "mouse healer: a hovered missing unit can't be the aim")
leave(slot[3])
check(click(slot[2], false) == "spell 133" and slot[2].attrs.unit == "party1" and not ring.shown, "mouse healer: a click on Party 1 heals Party 1")
display.scripts.OnHide(display)
check(shownTip == nil, "mouse healer: closed (the display hides with the ring), the tooltip goes")
secure(ring.RunAttribute, ring, "_open", hid, "hold")
tick()
check(castFill(2, true).spellOf() == 133 and castFill(1, true).spellOf() == nil and castFill(2, true).size == 36, "cast fill: a healer ring plays on the place picked last only, at a compact icon's 36")
check(castFill(2).spellOf() == nil, "cast fill: a healer ring's hidden action slots play nothing")
secure(ring.RunAttribute, ring, "_close")
display.scripts.OnHide(display)
W.units = {}

-- Touch: unchanged, a tap on a slot fires it; the hover lights and shows the tooltip.
click(touch, true)
tick()
enter(slot[3], true)
check(View.Focused() == 3, "mouse touch: the slot entered is focused")
tick()
check(shownTip == "spell 639", "mouse touch: with its tooltip")
leave(slot[3])
tick()
check(View.Focused() == nil and shownTip == nil, "mouse touch: left, cleared")
check(click(slot[1], false) == "game macrotext" or not ring.shown, "mouse touch: a tap fires and closes")
W.combat = false

-- Renames and icons follow on every binding; deleting a ring clears this character's bindings to it (rings are per
-- character since 1.5.2: another character's ring:<id> is its own ring).
assert(Rings.Rename(heals.id, "Big heals"))
local cell = ns.Face.CellEntry("FB", "T")
check(cell.name == "Open ring: Big heals" and ns.Touch.Entry("left", 1).name == "Open ring: Big heals", "bindings: renamed with the ring")
assert(Rings.SetIcon(heals.id, 77))
check(ns.Face.CellEntry("FB", "T").icon == 77 and Rings.Icon(heals) == 77, "bindings: the icon follows")
local other = assert(Rings.New())
ns.db.chars["Player-0-Bob"] = { cells = { ["054c/0ce6"] = { DD = { R = { id = "ring:" .. heals.id, name = "x" }, B = { id = "spell:133", name = "Fireball" } } } }, touch = { bars = { right = { [2] = { L = { id = "ring:" .. heals.id } } } } } }
ns.db.chars["Player-0-Cy"] = { cells = { ["054c/0ce6"] = { DU = { T = { id = "ring:" .. other.id } } } } }
check(Rings.BindingCount(heals.id) == 2, "delete: this character's bindings counted")
-- A paged cell's pages (ns.Cells): each page a binding of its own.
local annRows = ns.Face.CharDB().cells["054c/0ce6"]
annRows.DR = { L = { { id = "ring:" .. heals.id, name = "x" }, { id = "ring:" .. other.id, name = "y" } } }
annRows.DL = { B = { [3] = { id = "ring:" .. heals.id, name = "x" } } }
check(Rings.BindingCount(heals.id) == 4, "delete: a paged cell counted per page")
assert(Rings.Delete(heals.id))
check(annRows.DR.L[1] == nil and annRows.DR.L[2].id == "ring:" .. other.id and annRows.DL == nil, "delete: a page cleared, the other ring's page kept, an emptied page list and row dropped")
annRows.DR = nil
check(ns.Face.CellEntry("FB", "T") == nil and ns.Touch.Entry("left", 1) == nil, "delete: this character's bindings cleared")
local bob = ns.db.chars["Player-0-Bob"]
check(bob.cells["054c/0ce6"].DD.R.id == "ring:" .. heals.id and bob.touch.bars.right[2].L.id == "ring:" .. heals.id, "delete: another character's bindings (its own ring) untouched")
check(ns.db.chars["Player-0-Cy"].cells["054c/0ce6"].DU.T.id == "ring:" .. other.id, "delete: another ring's binding kept")
check(ring.attrs[p .. "n"] == nil and ring.attrs[p .. "t1"] == nil and ring.attrs[p .. "m"] == nil and ring.attrs[p .. "l"] == nil and router.attrs["ps-ring-top"] == nil and touch.attrs["ps-ring-T"] == nil, "delete: secure attributes gone")
check(ns.Face.CharDB().ringLast[heals.id] == nil, "delete: the last pick goes too")
check(Actions.Find("ring:" .. heals.id) == nil, "delete: gone from the catalog")
for _ = 2, Rings.MAX_RINGS do assert(Rings.New()) end
check(select(2, Rings.New()):find("most there can be", 1, true), "rings: at most " .. Rings.MAX_RINGS)

-- Repair: bad rings, ids, names, counts, icons and slots, and bindings to rings that are gone.
local db = {
	rings = { nextId = "x", list = {
		[1] = { id = 1, name = "  Heals  ", count = 99, stay = true, cast = "button", slots = { [1] = { id = "spell:133", name = "Fireball", icon = 1 }, [2] = "bad", [13] = { id = "spell:1" }, [3] = { id = "ring:1" }, [4] = { id = "item:6948", icon = {} }, [5] = { id = "rotation:1", name = "Rotation: Arms", icon = 1, kind = "rotation" } } },
		[2] = { id = 1, name = "dup" }, [3] = "junk", x = { id = 5 }, [4] = { id = 7, icon = {}, slots = "no", stick = "up", show = "press", style = "round", middle = "first", stay = "yes", cast = "stick" },
	} },
	ringMarker = "yes",
	chars = {
		["Player-0-Bob"] = { cells = { dev = { FB = { T = { id = "ring:9" }, L = { id = "spell:133" } } } }, touch = { bars = { left = { [1] = { T = { id = "ring:7" } } } } }, ringLast = { [1] = { 1, "spell:133" }, [9] = { 1, "spell:1" }, hspell133 = { 2, "spell:133" }, [7] = "bad", x = { 1, "a" }, [2] = { 0.5, "spell:1" } } },
		["Player-0-Cy"] = { ringLast = 5, cells = { dev = { DU = { T = { id = "spell:133", healer = true, healerLast = true, healerMiddle = "self", specs = { [1] = "on", [2] = "last", [3] = "x", s = "on" }, middles = { [1] = "self", [2] = "self", [3] = "self", x = "on" } }, B = { id = "spell:133", native = true, healer = true, healerMiddle = "self", specs = { [1] = "on" }, middles = { [2] = "self" } }, L = { id = "spell:133", healerLast = true, specs = "bad", healerStay = true, stays = { [1] = true } }, R = { id = "spell:133", healer = true, healerLast = 1, healerStay = 1 }, DD = { id = "spell:133", native = true, healer = true, healerStay = true, specs = { [1] = "on", [2] = "last" }, stays = { [1] = true, [2] = "yes", [3] = true } }, DL = { id = "spell:133", native = true, healer = true, specs = { [1] = "on" }, stays = "bad" } } } } },
	},
}
local fixes = {}
Rings.Repair(db, function(what) fixes[#fixes + 1] = what end)
local list = db.rings.list
check(#list == 2 and list[1].id == 1 and list[2].id == 7 and db.rings.nextId == 8, "repair: bad and duplicate rings dropped, next id past the last")
check(list[1].name == "Heals" and list[1].count == 8 and list[2].name == "Ring 7" and list[2].icon == nil and list[2].count == 8, "repair: names, counts and icons")
check(list[1].stick == "right" and list[2].stick == "right", "repair: a missing or unknown stick is Right")
check(list[1].show == "toggle" and list[2].show == "toggle", "repair: a missing or unknown Show is Toggle")
check(list[1].style == "full" and list[2].style == "full", "repair: a missing or unknown Style is Full")
check(list[1].middle == "cancel" and list[2].middle == "cancel", "repair: a missing or unknown Middle is Cancel")
check(list[1].stay == true and list[2].stay == nil, "repair: After a pick is Stay open (true) or Close (nil)")
check(list[1].cast == "button" and list[2].cast == nil, "repair: Cast on is Button release (\"button\") or Stick release (nil)")
local bobLast = db.chars["Player-0-Bob"].ringLast
local cy = db.chars["Player-0-Cy"].cells.dev.DU
check(cy.DD.healerStay == true and cy.L.healerStay == nil and cy.R.healerStay == nil, "repair: Stay open only true and only in Healer mode")
check(cy.DD.stays[1] == true and cy.DD.stays[2] == nil and cy.DD.stays[3] == nil and cy.L.stays == nil and cy.DL.stays == nil, "repair: a native Stay open only true, on a native cell, beside its group's flag")
check(db.ringMarker == nil and fixes[1] ~= nil, "repair: a bad ring marker setting is on again")
check(cy.T.healerLast == true and cy.L.healerLast == nil and cy.R.healerLast == nil, "repair: Last target only true and only in Healer mode")
check(cy.T.healerMiddle == nil and cy.B.healerMiddle == "self", "repair: Yourself only in Healer mode and not with Last target")
check(cy.T.middles[1] == "self" and cy.T.middles[2] == nil and cy.T.middles[3] == nil and cy.T.middles.x == nil and cy.B.middles == nil, "repair: a native Yourself only beside its group's on flag")
check(cy.T.specs[1] == "on" and cy.T.specs[2] == "last" and cy.T.specs[3] == nil and cy.T.specs.s == nil and cy.L.specs == nil, "repair: per spec Healer mode keeps on and last for a numbered group only")
check(bobLast[1][1] == 1 and bobLast.hspell133 and bobLast[9] == nil and bobLast[7] == nil and bobLast.x == nil and bobLast[2] == nil and db.chars["Player-0-Cy"].ringLast == nil, "repair: last picks of existing and healer rings kept, the rest dropped")
local s = list[1].slots
check(s[1].id == "spell:133" and s[1].kind == "spell" and s[2] == nil and s[3] == nil and s[13] == nil and s[4].icon == nil and s[4].name == "item:6948" and next(list[2].slots) == nil, "repair: slots")
local bobCells = db.chars["Player-0-Bob"].cells.dev.FB
check(bobCells.T == nil and bobCells.L.id == "spell:133" and db.chars["Player-0-Bob"].touch.bars.left[1].T.id == "ring:7", "repair: a binding to a missing ring dropped, the others kept")
check(s[5] == nil and table.concat(fixes, ","):find("rings.1.slots.5", 1, true), "repair: a rotation in a ring slot dropped")
check(#fixes >= 10, "repair: each fix reported (" .. #fixes .. ")")
local clean = {}
Rings.Repair(clean, function() error("a fresh db needs no repair") end)
check(clean.rings == nil, "repair: a fresh db gets no account list")
-- Per character: each record's own list, its bindings checked against it.
local per = { chars = {
	["Player-0-Bob"] = { rings = { nextId = "x", healerNames = "no", list = { { id = 3, name = "Mine", count = 6, slots = {} } } }, cells = { dev = { FB = { T = { id = "ring:3" }, L = { id = "ring:7" } } } }, touchBars = { p1 = { left = { [1] = { T = { id = "ring:7" } } } } } },
	["Player-0-Cy"] = { cells = { dev = { DU = { T = { id = "ring:3" } } } } },
} }
Rings.Repair(per, function() end)
local bobPer = per.chars["Player-0-Bob"]
check(bobPer.rings.healerNames == nil, "repair: the aimed-name switch is false or not there")
check(bobPer.rings.nextId == 4 and bobPer.cells.dev.FB.T.id == "ring:3" and bobPer.cells.dev.FB.L == nil and bobPer.touchBars.p1.left[1] == nil, "repair: per character, bindings to rings it lacks dropped (touch per profile too)")
check(per.chars["Player-0-Cy"].cells.dev.DU == nil and per.rings == nil, "repair: a character without rings keeps no ring binding")
local wide = { rings = { nextId = 2, list = { { id = 1, name = "Wide", count = 12, slots = {} } } } }
for i = 1, 12 do wide.rings.list[1].slots[i] = { id = "spell:" .. i } end
Rings.Repair(wide, function() end)
local kept = wide.rings.list[1]
check(kept.count == 8 and kept.slots[1].id == "spell:1" and kept.slots[8].id == "spell:8" and kept.slots[9] == nil and kept.slots[12] == nil, "repair: a saved 12-slot ring keeps its first 8")
kept.slots[2] = { id = "hold:peekmap", name = "Peek map", icon = 1 }
Rings.Repair(wide, function(what) error("a retired action is dropped quietly: " .. what) end)
check(kept.slots[2] == nil and kept.slots[3].id == "spell:3", "repair: a Peek map slot (until 1.5.7-beta.3) loads empty")

-- The native radial's look (design/rings.md 10): its geometry, the wheel composed for every count from pieces of the
-- 8-slot art that tile the circle once, the highlight pieces covering exactly their wedge, every mask width shipped,
-- and the secure pick's directions on the drawn wedge centres.
local GEO, ART = Rings.GEO, Rings.ART
check(GEO.SLOT_R == 130 and GEO.ICON == 38 and GEO.HL_R == 150 and GEO.WHEEL == 270, "look: the native radial's geometry")
local EPS = 1e-6
local function hasMask(width)
	local f = io.open(dir .. "/Art/" .. Rings.SectorFile(width), "rb")
	if f then f:close() end
	return f ~= nil
end
local function norm(a) return (a + 180) % 360 - 180 end
check(#Rings.WheelPieces(8) == 1 and Rings.WheelPieces(8)[1][3] == nil, "look: 8 slots draw the native wheel as is")
for n = Rings.MIN_SLOTS, Rings.MAX_SLOTS do
	local step, half = 360 / n, 180 / n
	if n ~= 8 then
		local spans, ok = {}, true
		for _, p in ipairs(Rings.WheelPieces(n)) do
			local turn, centre, width = p[1], p[2], p[3]
			ok = ok and hasMask(width)
			if p.divider then ok = ok and math.abs(norm(turn + ART.SEG / 2 - centre)) < EPS and width == 2 * ART.GAP
			else ok = ok and turn == centre and width <= ART.PIECE + EPS end
			spans[#spans + 1] = { (centre - width / 2) % 360, width }
		end
		table.sort(spans, function(a, b) return a[1] < b[1] end)
		local total = 0
		for k, sp in ipairs(spans) do
			total = total + sp[2]
			local nxt = spans[k + 1] and spans[k + 1][1] or spans[1][1] + 360
			ok = ok and math.abs(sp[1] + sp[2] - nxt) < 1e-3
		end
		check(ok and math.abs(total - 360) < 1e-3, "look: " .. n .. " slots, the wheel pieces tile the circle once, clear of the art's dividers, masks shipped")
	end
	local covered = true
	for i = 1, n do
		local theta = (i - 1) * step
		local dx, dy = Rings.Dir(n, i)
		covered = covered and math.abs(norm(math.deg((math.atan2 or math.atan)(dx, dy)) - theta)) < EPS
		covered = covered and Rings.SlotAt(math.sin(math.rad(theta + half - 0.01)), math.cos(math.rad(theta + half - 0.01)), n) == i
		local lo, hi = math.huge, -math.huge
		for _, p in ipairs(Rings.SegmentPieces(n, i)) do
			local at, centre, width = p[1], p[2] or p[1], p[3] or 2 * half
			if p[3] then covered = covered and hasMask(width) end
			-- Each piece keeps only its own art's wedge (gold edges SEG / 2 out from where it is placed).
			covered = covered and math.abs(norm(centre - at)) + width / 2 <= ART.SEG / 2 + EPS
			lo, hi = math.min(lo, norm(centre - width / 2 - theta)), math.max(hi, norm(centre + width / 2 - theta))
		end
		covered = covered and math.abs(lo + half) < EPS and math.abs(hi - half) < EPS
	end
	check(covered, "look: " .. n .. " slots, each highlight spans its wedge edge to edge; the pick's directions are the wedge centres")
end

-- Mounts: a journal mount and a spellbook one (a class mount) are cast by name, as the client ignores a mount's spell id; a
-- mount item is used. A ranked spell keeps its id, unless the journal says it is a mount.
do
	W.combat = false
	local item, name, known = C_Item.GetItemSpell, C_Spell.GetSpellName, C_Container.GetContainerItemInfo
	C_Item.GetItemSpell = function() return "Use" end
	C_Container.GetContainerItemInfo = function() return { itemID = 5656, itemName = "Brown Horse Bridle", iconFileID = 12 } end
	local count = #BOOK
	BOOK[count + 1] = { spellID = 13819, name = "Summon Warhorse", subName = "Summon" }
	ns.Fire("SPELLS_CHANGED")
	assert(Rings.Delete(Rings.List()[#Rings.List()].id))
	local stable = assert(Rings.New())
	for i, id in ipairs({ "mount:7", "spell:13819", "item:5656", "spell:635" }) do put(stable.id, i, id) end
	local slot = frames.ForeverControllerTweaksRingSlot1
	local function armed(i)
		secure(ring.RunAttribute, ring, "_arm", "slot1", "type", stable.id, i)
		local a = slot.attrs
		return tostring(a.type) .. " " .. tostring(a.spell or a.item)
	end
	check(armed(1) == "spell Swift Horse", "mounts: a journal mount by its spell's name: " .. armed(1))
	check(armed(2) == "spell Summon Warhorse", "mounts: a spellbook mount by name: " .. armed(2))
	check(armed(3) == "item item:5656", "mounts: a mount item is used: " .. armed(3))
	check(armed(4) == "spell 635", "mounts: a ranked spell keeps its id: " .. armed(4))
	check(stable.slots[1].id == "mount:7" and select(3, Rings.Attributes(Actions.Find("mount:7"))) == 4321, "mounts: stored by id, the display's id kept")
	C_MountJournal.GetMountFromSpell = function(id) return id == 635 and 9 or nil end
	C_Spell.GetSpellName = function(id) return id == 635 and "Holy Light" or nil end
	ns.Fire("PLAYER_ENTERING_WORLD")
	check(armed(4) == "spell Holy Light", "mounts: two spells of one name that are mounts, by name: " .. armed(4))
	check(armed(1) == "spell Horse", "mounts: without a spell name, the journal's: " .. armed(1))
	C_MountJournal.GetMountFromSpell, C_Spell.GetSpellName, C_Item.GetItemSpell, C_Container.GetContainerItemInfo = nil, name, item, known
	BOOK[count + 1] = nil
	assert(Rings.Delete(stable.id))
end

print = function() end
io.write(("rings_spec: %d checks passed (%s)\n"):format(checks, _VERSION))
