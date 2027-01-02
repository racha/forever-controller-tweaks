-- Stubbed WoW check of the rotations: lua tests/rotations_spec.lua
-- Rotations.lua and Lists.lua with the real Core, Face, Actions and Touch against a small game: aura containers whose
-- cover secure code can find under the mouse, a macro that stops at the line the game refuses, casts with their events,
-- the global cooldown and cooldowns, and secret values that raise when compared, joined or indexed. Covers the press,
-- lights and gates, the bookkeeping, every host (router, catcher, back button, touch), storage, edits and Repair.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."
local unpack = table.unpack or unpack

local W = { combat = false, held = {}, char = "Ann", class = "WARLOCK", clock = 100, auras = {}, units = {}, bindings = {}, form = 0, channel = false, power = {}, usable = {}, near = {}, casts = {}, containers = true, group = false, stealth = false, pet = false }

---------------------------------------------------------------------------------------------------------------------
-- Secret values: truthy, and an error in every other use Lua can tell about.
local function refuse() error("a secret value was used", 2) end
local SECRET = setmetatable({}, { __lt = refuse, __le = refuse, __concat = refuse, __index = refuse, __add = refuse, __sub = refuse, __unm = refuse, __call = refuse, __tostring = refuse, __len = refuse })
function issecretvalue(value) return rawequal(value, SECRET) end

---------------------------------------------------------------------------------------------------------------------
-- Secure code: only what WoW's restricted environment has, and no braces or functions in a snippet.
local function parse(text)
	for clause in text:gmatch("[^;]+") do
		local sets, value = clause:match("^%s*(%b[])%s*(.-)%s*$")
		if not sets then return (clause:gsub("^%s+", ""):gsub("%s+$", "")) end
		local unit, ok = "target", true
		for cond in sets:sub(2, -2):gmatch("[^,]+") do
			local who = W.units[unit]
			local kind, n = cond:match("^(%a+):?(.*)$")
			if cond:sub(1, 1) == "@" then unit = cond:sub(2)
			elseif cond == "combat" then ok = ok and W.combat
			elseif cond == "nocombat" then ok = ok and not W.combat
			elseif cond:match("^no") and W[cond:sub(3)] ~= nil then ok = ok and not W[cond:sub(3)]
			elseif cond == "group" or cond == "stealth" or cond == "pet" then ok = ok and W[cond]
			elseif cond == "exists" then ok = ok and who ~= nil
			elseif cond == "nodead" then ok = ok and not (who and who.dead)
			elseif cond == "harm" then ok = ok and who ~= nil and who.enemy == true
			elseif cond == "help" then ok = ok and who ~= nil and not who.enemy
			elseif kind == "form" or kind == "noform" then
				local match = false
				for one in n:gmatch("%d+") do match = match or tonumber(one) == W.form end
				ok = ok and match == (kind == "form")
			else error("condition " .. cond) end
		end
		if ok then return value end
	end
end
function SecureCmdOptionParse(text) return parse(text) end

local RESTRICTED = {
	format = string.format, tostring = tostring, tonumber = tonumber, select = select, math = math, ipairs = ipairs,
	strfind = string.find, strlen = string.len, SecureCmdOptionParse = SecureCmdOptionParse,
	PlayerIsChanneling = function() return W.channel end, GetGamePadState = function() return { buttons = W.held } end,
	GetBonusBarOffset = function() return 0 end, GetActionInfo = function() end, newtable = function(...) return { ... } end,
}
local function strictEnv()
	return setmetatable({}, { __index = function(_, k)
		local value = RESTRICTED[k]
		if value == nil and not (type(k) == "string" and k:match("^[A-Z_]+$")) then error("restricted environment has no " .. tostring(k), 2) end
		return value
	end })
end
local function compile(body, env)
	if setfenv then return setfenv(assert(loadstring(body, "snippet")), env) end
	return assert(load(body, "snippet", "t", env))
end
local function scrub(...)
	local n, out = select("#", ...), { ... }
	for i = 1, n do if type(out[i]) == "table" or type(out[i]) == "function" then out[i] = nil end end
	return unpack(out, 1, n)
end
local function run(env, sig, body, ...)
	assert(not body:find("[{}]") and not body:find("function"), "a brace or a function in a snippet")
	return compile("local " .. sig .. " = ...\n" .. body, env)(...)
end
local function secure(fn, ...)
	local was = W.secure
	W.secure = true
	local results = { pcall(fn, ...) }
	W.secure = was
	if not results[1] then error(results[2], 0) end
	return unpack(results, 2, 4)
end

---------------------------------------------------------------------------------------------------------------------
-- Frames
local frames, all, Frame = {}, {}, {}
Frame.__index = function(_, k) return Frame[k] or (type(k) == "string" and k:match("^%u") and function() end) or nil end
function CreateFrame(kind, name, parent, template)
	if kind == "AuraContainer" and not W.containers then error("no such frame type") end
	if W.combat and template and template:find("Secure") then error("ADDON_ACTION_BLOCKED CreateFrame") end
	local f = setmetatable({ kind = kind, name = name, parent = parent, attrs = {}, scripts = {}, hooks = {}, shown = true, children = {}, protected = template and template:find("Secure") ~= nil }, Frame)
	if name then _G[name], frames[name] = f, f end
	if parent then parent.children[#parent.children + 1] = f end
	all[#all + 1] = f
	f.env = strictEnv()
	return f
end
UIParent = CreateFrame("Frame", "UIParent")
function Frame:CreateTexture() return CreateFrame("Texture") end
function Frame:GetName() return self.name end
function Frame:GetParent() return self.parent end
function Frame:GetID() return self.id or 0 end
function Frame:IsProtected() return self.protected end
function Frame:SetSize(w, h) self.w, self.h = w, h end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:SetShown(on) self.shown = not not on end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:GetEffectiveAlpha() return 1 end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:HookScript(name, fn)
	self.hooks[name] = self.hooks[name] or {}
	table.insert(self.hooks[name], fn)
end
function Frame:RegisterUnitEvent(event, unit)
	assert(unit == "player", "only the player's casts")
	self.events = self.events or {}
	self.events[event] = true
end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:GetFrameRef(k)
	assert(W.secure, "GetFrameRef outside a snippet")
	return self.attrs["frameref-" .. k]
end
function Frame:SetAttribute(k, v)
	if W.combat and self.protected and not W.secure then error("ADDON_ACTION_BLOCKED SetAttribute " .. k) end
	assert(type(v) ~= "table" or k == "clickbutton", "SetAttribute with a table")
	self.attrs[k] = v
	for _, fn in ipairs(self.hooks.OnAttributeChanged or {}) do
		local was = W.secure
		W.secure = false
		fn(self, k, v)
		W.secure = was
	end
	local state = k:match("^state%-(.+)")
	local body = state and self.attrs["_onstate-" .. state]
	if body then secure(run, self.env, "self,stateid,newstate", body, self, state, v) end
end
function SecureHandlerSetFrameRef(f, label, ref)
	if W.combat then error("ADDON_ACTION_BLOCKED SecureHandlerSetFrameRef") end
	f.attrs["frameref-" .. label] = ref
end
function Frame:Execute(body)
	if W.combat then error("ADDON_ACTION_BLOCKED Execute") end
	secure(run, self.env, "self", body, self)
end
function Frame:RunAttribute(name, ...)
	assert(W.secure, "RunAttribute outside a snippet")
	local body = assert(self.attrs[name], "no snippet " .. name)
	assert(not body:find("[{}]") and not body:find("function"), "a brace or a function in a snippet")
	return scrub(compile("local self = ...\nreturn (function(...)\n" .. body .. "\nend)(select(2, ...))", self.env)(self, scrub(...)))
end
function Frame:CallMethod(name, ...)
	local was = W.secure
	W.secure = false
	self[name](self, scrub(...))
	W.secure = was
end
function Frame:WrapScript(target, script, pre, post)
	if W.combat then error("ADDON_ACTION_BLOCKED WrapScript") end
	target.wrap = script == "OnClick" and { header = self, pre = pre, post = post } or target.wrap
end
function Frame:ClearBindings() for key, bound in pairs(W.bindings) do if bound.owner == self then W.bindings[key] = nil end end end
function Frame:SetBindingClick(_, key, name, button) W.bindings[key] = { owner = self, name = name, button = button } end
function Frame:SetBinding() end
function ClearOverrideBindings(f) f:ClearBindings() end

-- The aura container: its slot is shown while the unit has an aura its filter takes. It hears of the auras of the unit
-- it watches, but not of another target behind the same token: only SetUnit to another one or UpdateAllAuras looks again.
local function wanted(container, aura)
	local harmful = container.filter:find("HARMFUL") ~= nil
	if (aura.harmful == true) ~= harmful or container.filter:find("PLAYER") and not aura.mine then return false end
	local ids = container.filters and container.filters.includeSpellIDs
	return not ids or ids[aura.id] == true
end
local function look(container)
	container.seen = false
	for _, aura in ipairs(W.auras[container.unit] or {}) do container.seen = container.seen or wanted(container, aura) end
end
function Frame:SetUnit(unit)
	assert(W.containers and type(unit) == "string" and unit ~= "none")
	if self.unit == unit then return end
	self.unit = unit
	if self.filter then look(self) end
end
function Frame:UpdateAllAuras()
	assert(W.containers)
	look(self)
end
function Frame:AddAuraSlot(key, filter, options)
	assert(self.kind == "AuraContainer" and not W.combat)
	self.key, self.filter, self.filters = key, filter, options.candidateFilters
	self.slot = CreateFrame("Frame", nil, self, table.concat(options.templateNames, ","))
	options.initializeFrame(self.slot)
	look(self)
end
function Frame:SetAuraSlotCandidateFilters(key, filters)
	assert(W.containers and key == self.key and not W.combat)
	self.filters = filters
	look(self)
end
function Frame:IsUnderMouse(recursive)
	assert(W.secure and recursive == true, "the lights are read in secure code, children too")
	local container = W.containers and self.children[1]
	if not (container and container.slot and container.seen) then return false end
	local cover = container.slot.children[1]
	return cover.protected and cover.w > 10000 and cover.h > 10000
end
local function aurasOf(unit, list)
	W.auras[unit] = list
	for _, f in ipairs(all) do if f.kind == "AuraContainer" and f.unit == unit then look(f) end end
end
local function addAura(unit, id, harmful, mine)
	local list = {}
	for _, aura in ipairs(W.auras[unit] or {}) do if aura.id ~= id then list[#list + 1] = aura end end
	list[#list + 1] = { id = id, harmful = harmful, mine = mine }
	aurasOf(unit, list)
end
local function dropAura(unit, id)
	local list = {}
	for _, aura in ipairs(W.auras[unit] or {}) do if aura.id ~= id then list[#list + 1] = aura end end
	aurasOf(unit, list)
end

local drivers = {}
function RegisterStateDriver(f, state, values)
	if W.combat then error("ADDON_ACTION_BLOCKED RegisterStateDriver") end
	drivers[#drivers + 1] = { f, state, values }
end
-- The game's state drivers, every 0.2 s: set whenever the attribute isn't what the conditions say.
local function drive()
	for _, d in ipairs(drivers) do
		local value = d[2] == "look" and parse(d[3]) or d[2] == "face" and "routed" or nil
		if value and d[1].attrs["state-" .. d[2]] ~= value then secure(d[1].SetAttribute, d[1], "state-" .. d[2], value) end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The game: spells by id as { name, cast seconds, cooldown, helpful, no range }; a character knows the ids in W.book.
local SPELLS = {
	[172] = { "Corruption" }, [6222] = { "Corruption" }, [980] = { "Bane of Agony" }, [686] = { "Shadow Bolt", 2.5 }, [348] = { "Immolate", 2 },
	[17962] = { "Conflagrate", 0, 10 }, [17941] = { "Shadow Trance" }, [706] = { "Demon Armor", 0, 0, true, true }, [5740] = { "Rain of Fire" }, [1949] = { "Hellfire", 0, 0, false, true },
	[18265] = { "Siphon Life" }, [6353] = { "Soul Fire", 4, 60 }, [440873] = { "Decimation" }, [5782] = { "Fear", 1.5 },
	[6673] = { "Battle Shout", 0, 0, true, true }, [12294] = { "Mortal Strike", 0, 6 }, [78] = { "Heroic Strike" }, [845] = { "Cleave" }, [772] = { "Rend" }, [7386] = { "Sunder Armor" },
	[7384] = { "Overpower", 0, 5 }, [5308] = { "Execute" }, [1680] = { "Whirlwind", 0, 10, false, true }, [71] = { "Defensive Stance", 0, 0, true, true }, [100] = { "Charge", 0, 15 },
	[768] = { "Cat Form", 0, 0, true, true }, [5487] = { "Bear Form", 0, 0, true, true }, [1082] = { "Claw" }, [1822] = { "Rake" }, [22568] = { "Ferocious Bite" }, [1079] = { "Rip" }, [6807] = { "Maul" }, [5176] = { "Wrath", 1.5 },
	[5171] = { "Slice and Dice", 0, 0, true, true }, [1752] = { "Sinister Strike" }, [2098] = { "Eviscerate" },
	[8042] = { "Earth Shock", 0, 6 }, [8050] = { "Flame Shock", 0, 6 }, [8056] = { "Frost Shock", 0, 6 }, [403] = { "Lightning Bolt", 2.5 },
}
local BOOKS = {
	WARLOCK = { 6222, 980, 686, 348, 17962, 706, 5740, 1949, 6353, 5782 },
	WARRIOR = { 6673, 12294, 78, 845, 772, 7386, 7384, 5308, 1680, 71, 100 },
	DRUID = { 768, 5487, 1082, 1822, 22568, 1079, 6807, 5176 },
	ROGUE = { 5171, 1752, 2098 },
	SHAMAN = { 8042, 8050, 8056, 403 },
}
local function castable(name)
	for _, id in ipairs(BOOKS[W.class]) do if SPELLS[id][1] == name or id == name then return id end end
end
local cooldown, gcdEnd, castEnd, sequence = {}, 0, nil, {}
C_Spell = {
	GetSpellName = function(id) return SPELLS[id] and SPELLS[id][1] end,
	GetSpellInfo = function(name)
		local id = castable(name)
		return id and { name = SPELLS[id][1], spellID = id, iconID = id, castTime = W.untimed and SECRET or (SPELLS[id][2] or 0) * 1000 } or nil
	end,
	GetSpellTexture = function(id) return id end,
	IsSpellHarmful = function(id) return not SPELLS[id][4] end,
	IsSpellHelpful = function(id) return SPELLS[id][4] == true end,
	SpellHasRange = function(id) return not SPELLS[id][5] end,
	IsSpellInRange = function(id, unit)
		if SPELLS[id] and SPELLS[id][5] or not W.units[unit] then return nil end
		if W.near[id] == false or W.units[unit].far then return false end
		return true
	end,
	IsSpellUsable = function(id)
		if W.usable[id] == SECRET then return SECRET, SECRET end
		-- "no": for another reason than what it costs.
		return W.usable[id] ~= false and W.usable[id] ~= "no", W.usable[id] == false
	end,
	-- isOnGCD only holds while SPELL_UPDATE_COOLDOWN is handled: reading it anywhere else is a mistake.
	GetSpellCooldown = function(id)
		if W.hidden then return { isActive = SECRET, startTime = SECRET, duration = SECRET } end
		local own = (cooldown[id] or 0) > W.clock
		local long = own and SPELLS[id][3] or 1.5
		local info = { isActive = own or gcdEnd > W.clock, startTime = W.plain and (own and cooldown[id] or gcdEnd) - long or SECRET, duration = W.plain and long or SECRET }
		return setmetatable(info, { __index = function(_, k) assert(k ~= "isOnGCD", "isOnGCD was read") end })
	end,
}
-- No global cooldown, neither to wait for nor to start.
local SWING = { ["Heroic Strike"] = true, Cleave = true, Maul = true, ["Raptor Strike"] = true }
local FREE = { Judgement = true, ["Shield Block"] = true, ["Sweeping Strikes"] = true, Riposte = true }
function GetSpellBaseCooldown(id)
	local name = SPELLS[id] and SPELLS[id][1]
	return (SPELLS[id] and SPELLS[id][3] or 0) * 1000, (SWING[name] or FREE[name]) and 0 or 1500
end
C_SpellBook = {
	GetNumSpellBookSkillLines = function() return 1 end,
	GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #BOOKS[W.class] } end,
	GetSpellBookItemInfo = function(slot, bank) local id = BOOKS[W.class][slot] return bank == 0 and id and { spellID = id, name = SPELLS[id][1], subName = "", iconID = id } or nil end,
	IsSpellBookItemPassive = function() return false end, HasPetSpells = function() return 0 end,
}
C_Item = {}
function UnitClass() return W.class, W.class end
function UnitExists(unit) return W.units[unit] ~= nil end
function UnitIsDead(unit) return W.units[unit] ~= nil and W.units[unit].dead == true end
function UnitCanAttack(_, unit) return W.units[unit] ~= nil and W.units[unit].enemy == true end
function UnitAffectingCombat(unit) return W.units[unit] ~= nil and W.units[unit].combat == true end
function UnitIsTapDenied(unit) return W.units[unit] ~= nil and W.units[unit].tapped == true end
function UnitClassification(unit) return W.units[unit] and (W.units[unit].class or "normal") end
function UnitLevel(unit) return W.units[unit] and (W.units[unit].level or 10) end
function UnitCastingInfo(unit)
	if unit == "player" and castEnd then return SPELLS[castEnd[2]][1], nil, nil, 0, castEnd[1] * 1000 end
	return W.units[unit] and W.units[unit].casting
end
function UnitChannelInfo(unit) if unit == "player" and W.channel then return "Channel" end end
function UnitPower(_, kind) return W.power[kind] or 0 end
function UnitName() return W.char end
function UnitGUID(unit)
	if unit == "player" then return "Player-0-" .. W.char end
	return W.units[unit] and W.units[unit].guid
end
function GetNormalizedRealmName() return "Realm" end
local FORMS = { DRUID = { 5487, 768 }, WARRIOR = { 71 } }
function GetNumShapeshiftForms() return #(FORMS[W.class] or {}) end
function GetShapeshiftFormInfo(i) return 1, false, true, FORMS[W.class][i] end
function InCombatLockdown() return W.combat end
function IsPlayerMoving() return W.moving == true end
-- The game's own texts, in another language.
SPELL_FAILED_UNIT_NOT_INFRONT, ERR_BADATTACKFACING, SPELL_FAILED_LINE_OF_SIGHT = "Das Ziel muss sich vor Euch befinden.", "Ihr blickt in die falsche Richtung!", "Ziel nicht im Sichtfeld"
SPELL_FAILED_MOVING, SPELL_FAILED_STUNNED, SPELL_FAILED_SILENCED, SPELL_FAILED_PREVENTED_BY_MECHANIC = "Nicht im Laufen", "Betäubt", "Zum Schweigen gebracht", "Das geht nicht (%1$s)!"
SPELL_FAILED_BAD_TARGETS = "Ungültiges Ziel"
function GetTime() return W.clock end
function date() return "" end
local printed = {}
function print(text) printed[#printed + 1] = text end
function IsKeyDown() return false end
function GetBindingAction() return "" end
Enum = { BindingContext = { GamepadModeInGameCore = 9 }, SpellBookSpellBank = { Player = 0, Pet = 1 } }
function GetCVar() return "0" end
function GetCVarBool() return false end
function SetCVar() return true end
SlashCmdList = {}
local timers = {}
C_Timer = { NewTicker = function() return { Cancel = function() end } end, After = function(delay, fn) timers[#timers + 1] = { W.clock + delay, fn } end }
InputUtil = { IsGamepadUIEnabled = function() return true end }
GamepadSharedUtility = { InputBindingManager = { IsOnlyCoreBindingSetActive = function() return true end } }
function GetNumMacros() return 0, 0 end
function GetNumBindings() return 0 end
function issecurevariable() return true end
function GetActionInfo() end
function GetCursorInfo() end
C_ActionBar = { HasAction = function() return false end, GetActionText = function() end }
C_GamepadUI = { GetFirstGamepadActionStorageSlotIndex = function() return 181 end }
local INDEX = { PADLTRIGGER = 13, PADRTRIGGER = 14 }
C_GamePad = { ButtonBindingToIndex = function(key) return INDEX[key] end, GetDeviceMappedState = function() return { buttons = W.held } end }
local top = { actionButtons = {} }
GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, id) return 181 + (page - 1) * 32 + id end }
for i = 1, 8 do
	local button = CreateFrame("Button", "TopButton" .. i, nil, "SecureActionButtonTemplate")
	button.id = 181 + i
	function button.GetGamepadPageUnitSlotID() return i end
	top.actionButtons[i] = button
end
GamepadMainActionBarFrame = { PageUnit = { actionBars = { topBar = top } } }
local tip = {}
GameTooltip = { SetOwner = function() end, SetText = function(_, text) tip.text = text end, Show = function() end, IsOwned = function() return false end }

---------------------------------------------------------------------------------------------------------------------
-- The addon
local ns = {}
local function loadCore(file) assert(loadfile(dir .. "/" .. file))("ForeverControllerTweaks", ns) end
loadCore("Core.lua")
loadCore("Layout.lua")
-- An apply that fails is caught and logged: here it fails the spec.
local broke, debug = nil, ns.debug
function ns.debug(fmt, ...)
	if fmt:find("failed") then broke = fmt:format(...) end
	return debug(fmt, ...)
end
local PAD = { key = "054c/0ce6", raw = { P1 = { button = 16 } } }
ns.Device = { Current = function() return PAD end, SwapTargets = function() return false end }
ns.SlotView = {
	New = function(parent)
		local view = CreateFrame("Frame", nil, parent)
		function view:SetSlot(_, icon) self.icon = icon end
		function view:SetSpell(spell) self.spell = spell end
		view.text = CreateFrame("Frame")
		return view
	end,
	HealerBadge = function() end, RingMarker = function() end, MarksRing = function() return false end,
	AfterBadge = function(view, icon) view.after = icon end,
	EntryAfter = function(entry) return entry and entry.kind == "rotation" and ns.Rotations.AfterIcon(tonumber(entry.id:match("%d+"))) or nil end,
	EntrySpell = function(entry) return entry and entry.kind == "rotation" and ns.Rotations.LiveSpell(tonumber(entry.id:match("%d+"))) or nil end,
	EntryIcon = function(entry) return entry and entry.kind == "rotation" and ns.Rotations.LiveIcon(tonumber(entry.id:match("%d+"))) or entry and entry.icon end,
}
ns.Remap = { Hold = function() end, ApplyNow = function() end }
loadCore("Face.lua")
loadCore("Actions.lua")
ns.Fire("ADDON_LOADED", "ForeverControllerTweaks")
local function loadModule(module, file) assert(loadfile(here .. "/../../ForeverControllerTweaks_" .. module .. "/" .. file .. ".lua"))("ForeverControllerTweaks_" .. module, {}) end
loadModule("Touch", "Touch")
loadModule("Rotations", "Lists")
loadModule("Rotations", "Rotations")
ns.Fire("PLAYER_ENTERING_WORLD")
local Rotations, Lists, Actions = ns.Rotations, ns.RotationLists, ns.Actions
local engine = frames.ForeverControllerTweaksRotation

local checks = 0
local function check(ok, msg)
	checks = checks + 1
	if not ok then
		for _, line in ipairs(Rotations.Trace) do io.stderr:write(line, "\n") end
		error("FAIL: " .. msg, 2)
	end
end

---------------------------------------------------------------------------------------------------------------------
-- Playing
local function castEvent(event, ...)
	for _, f in ipairs(all) do if f.events and f.events[event] then f.scripts.OnEvent(f, event, "player", ...) end end
end
local lands = {}
local function land(id, cast)
	castEvent("UNIT_SPELLCAST_SUCCEEDED", cast, id)
	castEvent("UNIT_SPELLCAST_STOP", cast, id)
	W.casts[#W.casts + 1] = SPELLS[id][1]
	cooldown[id] = W.clock + (SPELLS[id][3] or 0)
	if lands[SPELLS[id][1]] then lands[SPELLS[id][1]](id) end
end
local lastDrive = 0
local function advance(seconds)
	local stop = W.clock + seconds
	while W.clock < stop - 1e-9 do
		W.clock = W.clock + 0.05
		if castEnd and W.clock >= castEnd[1] then
			local id = castEnd[2]
			local cast = castEnd[3]
			castEnd = nil
			land(id, cast)
		end
		local due = {}
		for i = #timers, 1, -1 do if timers[i][1] <= W.clock then table.insert(due, 1, table.remove(timers, i)) end end
		for _, timer in ipairs(due) do timer[2]() end
		if W.clock - lastDrive >= 0.2 then
			lastDrive = W.clock
			drive()
		end
		for _, f in ipairs(all) do if f.scripts.OnUpdate and f:IsVisible() then f.scripts.OnUpdate(f, 0.05) end end
	end
	for _, rotation in ipairs(ns.Rotations and ns.Rotations.List() or {}) do
		local spell = Rotations.LiveSpell(rotation.id)
		check(spell == nil or spell == Rotations.LiveIcon(rotation.id), "the live spell is the live icon's")
		local waits = Rotations.LiveWaiting(rotation.id)
		check(type(waits) == "boolean" and (spell == nil) == (Rotations.AfterIcon(rotation.id) == nil) and (spell ~= nil or waits or not Rotations.LiveIcon(rotation.id)), "due without a spell, or not one small icon for every spell shown")
	end
end
-- One spell of a macro; false when the game refuses it, which ends the macro.
local casts = 0
local function cast(name)
	local id = assert(castable(name), "casting " .. name)
	casts = casts + 1
	local this = "cast" .. casts
	local swing = SWING[name] or FREE[name]
	local no = (not swing and (castEnd or gcdEnd > W.clock + 1e-6)) or (cooldown[id] or 0) > W.clock or W.usable[id] == false or W.usable[id] == "no" or W.refuse == name
	if W.says or W.moving and (SPELLS[id][2] or 0) > 0 then
		if W.saysFirst then ns.Fire("UI_ERROR_MESSAGE", 50, W.says) end
		castEvent("UNIT_SPELLCAST_FAILED", this, id)
		if W.says and not W.saysFirst then ns.Fire("UI_ERROR_MESSAGE", 50, W.says) end
		return false
	end
	if no then
		if W.late then castEvent("UNIT_SPELLCAST_SENT", "someone", this, id) end
		if not W.silent then castEvent("UNIT_SPELLCAST_FAILED", this, id) end
		return false
	end
	castEvent("UNIT_SPELLCAST_SENT", "someone", this, id)
	if not swing then gcdEnd = W.clock + 1.5 end
	local seconds = SPELLS[id][2] or 0
	if seconds > 0 then
		castEnd = { W.clock + seconds, id, this }
		castEvent("UNIT_SPELLCAST_START", this, id)
	else
		land(id, this)
	end
	return true
end
local function macro(text)
	assert(#text <= 255 and not text:find("/click"), "a macro the game takes: " .. text)
	for line in text:gmatch("[^\n]+") do
		local seq = line:match("^/castsequence reset=target/%d+ (.+)$")
		local name = seq or line:match("^/cast (.+)$")
		if name and not (seq and castEnd and SPELLS[castEnd[2]][1] == seq) then
			if not cast((name:gsub("^%b[]%s*", ""))) then return end
		end
	end
end
-- What a button does with a click: the snippet round it, and its macro when the click is one it fires on.
local function click(button, down, fires, mouse)
	local wrap, mouseButton = button.wrap, mouse or "LeftButton"
	local as, message = secure(run, wrap.header.env, "self,button,down", wrap.pre, button, mouseButton, down)
	if as == false then return false end
	local kind = fires and button.attrs[down and "type" or fires == "mouse" and "type" or "typerelease"]
	local fired = kind and kind .. ":" .. tostring(button.attrs.macrotext)
	if kind == "macro" then macro(button.attrs.macrotext) end
	if wrap.post and message ~= nil then secure(run, wrap.header.env, "self,message,button,down", wrap.post, button, message, mouseButton, down) end
	return fired
end
local function key(name, down) return click(frames[assert(W.bindings[name], name .. " isn't bound").name], down, "key") end
-- The text a press would get, without the press: the addon isn't told of one that then casts nothing.
local function again(id)
	local onPress = engine.OnPress
	engine.OnPress = nil
	local out = secure(engine.RunAttribute, engine, "_press", id)
	engine.OnPress = onPress
	return out
end
local function text(id)
	engine.attrs["ps-first"] = nil
	return again(id)
end
local function target(unit)
	W.units.target = unit
	W.auras.target = unit and unit.auras or nil
	ns.Fire("PLAYER_TARGET_CHANGED")
	advance(0.25)
end
local function fight(on)
	if on then
		ns.Fire("PLAYER_REGEN_DISABLED")
		W.combat = true
	else
		W.combat = false
		ns.Fire("PLAYER_REGEN_ENABLED")
	end
	advance(0.25)
end
local mobs = 0
local function mob(more)
	mobs = mobs + 1
	local out = { enemy = true, combat = true, guid = "Creature-" .. mobs }
	for k, v in pairs(more or {}) do out[k] = v end
	return out
end
local function become(class)
	if W.combat then fight(false) end
	W.class, W.form, W.usable, W.near, W.power, W.casts, W.refuse, lands = class, 0, {}, {}, {}, {}, nil, {}
	cooldown, gcdEnd, castEnd = {}, 0, nil
	W.units = { player = { guid = "Player" } }
	aurasOf("player", {})
	ns.db.chars["Player-0-Ann"].rotations = nil
	target(nil)
	ns.Fire("SPELLS_CHANGED")
	advance(5)
end
-- A rotation of { spell id, when, also } steps.
local function make(...)
	local rotation = assert(Rotations.New())
	for i, step in ipairs({ ... }) do
		assert(Rotations.AddStep(rotation.id, { id = "spell:" .. step[1] }))
		if step[2] then assert(Rotations.SetWhen(rotation.id, i, step[2])) end
		if step[3] then assert(Rotations.SetAlso(rotation.id, i, type(step[3]) == "string" and { step[3] } or step[3])) end
	end
	return rotation.id
end
local function logged(line)
	for _, one in ipairs(Rotations.Trace) do if one:find(line, 1, true) then return true end end
	return false
end
local function wipeLog() for i = #Rotations.Trace, 1, -1 do Rotations.Trace[i] = nil end end
-- Something on the player, so a light can come on at all.
local function buffed() addAura("player", 9999, false, true) end
local function count(name) local n = 0 for _, one in ipairs(W.casts) do if one == name then n = n + 1 end end return n end

local CORRUPTION, BOLT = "/castsequence reset=target/3 Corruption", "/cast Shadow Bolt"

---------------------------------------------------------------------------------------------------------------------
-- Storage and edits
do
	assert(ns.Face.CharDB(true))
	ns.db.chars["Player-0-Ann"] = ns.db.chars["Player-0-Ann"] or {}
	become("WARLOCK")
	local names = {}
	for _, list in ipairs(Rotations.Available()) do names[#names + 1] = list.key end
	check(table.concat(names, ",") == "mine,affliction,demonology,destruction,enemies", "Available: My spells, then every list of the class: " .. table.concat(names, ","))
	local made = assert(Rotations.New("affliction"))
	local ids = {}
	for _, step in ipairs(made.steps) do ids[#ids + 1] = step.id .. "=" .. step.when end
	check(made.name == "Affliction" and table.concat(ids, ",") == "686=pull,686=proc:17941,980=keep,172=keep,348=keep,686=ready", "a ready-made list keeps its order and leaves unknown spells out: " .. table.concat(ids, ","))
	check(Rotations.New("affliction").name == "Affliction 2" and Rotations.New().name == "Rotation" and Rotations.New().name == "Rotation 2", "names stay unique")
	check(select(2, Rotations.New("arms")) == "unknown list arms", "another class's list: refused")
	check(Rotations.Resolve(made.steps[4]).id == 6222 and Rotations.Resolve({ id = 6673, name = "Battle Shout" }) == nil, "a step resolves to the highest known rank, an unknown spell to nil")
	local id = made.id
	check(Rotations.AddStep(id, { id = "spellgroup:Corruption" }) and made.steps[7].when == "keep" and made.steps[7].id == 6222, "a new effect: Keep on target")
	check(Rotations.AddStep(id, { id = "spell:706" }) and made.steps[8].when == "self" and Rotations.AddStep(id, { id = "spell:686" }) and made.steps[9].when == "ready", "a new buff: Keep on me; anything else: When ready")
	check(select(2, Rotations.AddStep(id, { id = "item:6948" })) == "Only spells go in a rotation.", "spells only")
	check(Rotations.MoveStep(id, 8, 1) and made.steps[1].id == 706 and Rotations.RemoveStep(id, 1) and made.steps[1].id == 686 and #made.steps == 8, "move and remove")
	check(Rotations.SetWhen(id, 1, "many:3") and Rotations.SetAlso(id, 1, { "boss" }) and made.steps[1].also[1] == "boss", "a condition and a second one")
	check(not Rotations.SetAlso(id, 1, { "many:2" }) and not Rotations.SetAlso(id, 1, { "one" }) and not Rotations.SetAlso(id, 1, { "keep" }) and not Rotations.SetWhen(id, 1, "many:9") and not Rotations.SetWhen(id, 1, "proc:x"), "conditions that don't exist, or twice the same kind: refused")
	check(Rotations.SetWhen(id, 1, "boss") and made.steps[1].also == nil, "a first condition of the second one's kind drops that")
	check(Rotations.Rename(id, " |Boss\n ") and made.name == "Boss" and not Rotations.Rename(id, "  "), "rename")
	local labels = {}
	for _, choice in ipairs(Rotations.Conditions({ id = 686, when = "ready" })) do labels[#labels + 1] = choice.label end
	check(table.concat(labels, ",") == "When ready,Keep on target,With Shadow Trance,When nearly instant,2+ enemies,3+ enemies,4+ enemies,5+ enemies,1 enemy,To start a fight,Once per fight,Target is casting,Boss or elite", "conditions for a warlock's Shadow Bolt: " .. table.concat(labels, ","))
	local groups, seen = {}, {}
	for _, choice in ipairs(Rotations.AlsoConditions({ id = 686, when = "many:2" })) do
		local value, group = choice.value, choice.group
		if groups[#groups] ~= group then groups[#groups + 1] = group end
		check(not value:find("many") and not value:find("one") and not value:find("cp") and not value:find("rage"), "second conditions: none of the first one's kind, nor of another class: " .. value)
		check(choice.label ~= value and not choice.label:find("%d", 1, true) and not choice.label:find("%s", 1, true) and not seen[choice.label], "second conditions: each in words of its own: " .. choice.label)
		seen[choice.label] = true
		check(seen[choice.label] and Rotations.SetWhen(id, 2, "many:2") and Rotations.SetAlso(id, 2, { value }), "second conditions: the engine takes it: " .. value)
	end
	check(table.concat(groups, ",") == "me,target,fight" and seen["Target health 35% or more"] and seen["My mana under 20%"] and seen["Target isn't Undead"] and seen["Out of a fight"] and seen["Normal enemy"], "second conditions: in three groups")
	local fight = {}
	for _, choice in ipairs(Rotations.AlsoConditions({ id = 686, when = "ready" })) do if choice.group == "fight" then fight[#fight + 1] = choice.label end end
	check(table.concat(fight, ",") == "In a fight,Out of a fight,2+ enemies,3+ enemies,Fewer than 3 enemies,4+ enemies,Fewer than 4 enemies,5+ enemies,Fewer than 5 enemies,1 enemy", "second conditions: 1 enemy is the opposite of 2+: " .. table.concat(fight, ","))
	assert(Rotations.SetWhen(id, 2, "ready"))
	local list = { "combat", "!thp:20", "aggro" }
	check(Rotations.SetAlso(id, 2, list) and table.concat(made.steps[2].also, " ") == "combat !thp:20 aggro" and made.steps[2].also ~= list, "three further conditions")
	local ok, why = Rotations.SetAlso(id, 2, { "combat", "!thp:20", "aggro", "moving" })
	check(ok == nil and why == "A spell takes 3 further conditions. Untick one first." and #made.steps[2].also == 3, "a fourth: refused, the three stay: " .. tostring(why))
	for _, bad in ipairs({ { "combat", "!combat" }, { "combat", "combat" }, { "thp:21" }, { "thp" }, { "combat:" }, { "boss:3" }, { "!!pet" }, { "kind:8" }, { 7 }, { "open" }, { "!pull" } }) do check(not Rotations.SetAlso(id, 2, bad), "further conditions that don't exist, twice or with their opposite: refused: " .. tostring(bad[1])) end
	check(Rotations.SetWhen(id, 2, "cp:3") and #made.steps[2].also == 3 and Rotations.SetAlso(id, 2, { "combat", "kick" }) and Rotations.SetWhen(id, 2, "kick") and table.concat(made.steps[2].also, " ") == "combat", "a new first condition takes only the one of its kind away")
	check(Rotations.SetAlso(id, 2, nil) and made.steps[2].also == nil and Rotations.SetAlso(id, 2, {}) and made.steps[2].also == nil and Rotations.SetWhen(id, 2, "ready"), "none again")
	for _ = #Rotations.List() + 1, Rotations.MAX_ROTATIONS do assert(Rotations.New()) end
	check(select(2, Rotations.New()):find("20 rotations", 1, true), "20 rotations at most")
	for _ = #made.steps + 1, Rotations.MAX_STEPS do assert(Rotations.AddStep(id, { id = "spell:686" })) end
	check(not Rotations.AddStep(id, { id = "spell:686" }), "20 spells at most")

	W.combat = true
	local before = #made.steps
	for name, args in pairs({ New = {}, Rename = { id, "x" }, Delete = { id }, AddStep = { id, { id = "spell:686" } }, RemoveStep = { id, 1 }, MoveStep = { id, 1, 2 }, SetWhen = { id, 1, "ready" }, SetAlso = { id, 1, { "one" } }, SetHunt = { id, true } }) do
		local ok, why = Rotations[name](unpack(args))
		check(ok == nil and why == "Controller Tweaks changes rotations out of combat only.", "edits refused in combat: " .. name)
	end
	W.combat = false
	check(#made.steps == before and made.name == "Boss" and Rotations.Get(id) == made, "and nothing changed")
	-- Every ready-made list, My spells among them, is one the engine takes.
	for class, steps in pairs(Lists.MINE) do Lists.READY[class].mine = { key = "mine", name = "My spells", tip = "", steps = steps } end
	for class, lists in pairs(Lists.READY) do
		table.insert(lists, lists.mine)
		for _, list in ipairs(lists) do
			check(list.tip and #list.name <= Rotations.NAME_MAX and #list.steps <= Rotations.MAX_STEPS, class .. " " .. list.key)
			W.class = "ROGUE"
			for i, step in ipairs(list.steps) do
				assert(Rotations.SetWhen(id, 1, step[2]), class .. " " .. list.key .. " step " .. i)
				if step[3] then assert(Rotations.SetAlso(id, 1, { step[3] })) end
			end
		end
		lists[#lists], lists.mine = nil, nil
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The press
do
	become("WARLOCK")
	local id = make({ 172 }, { 348 }, { 17962 }, { 686 }, { 980 })
	buffed()
	target(mob())
	check(text(id) == CORRUPTION .. "\n/castsequence reset=target/5 Immolate\n/cast Conflagrate\n" .. BOLT, "press order: every due step from the top, and the filler ends the text: " .. text(id))
	addAura("target", 6222, true, true)
	check(text(id) == "/castsequence reset=target/5 Immolate\n/cast Conflagrate\n" .. BOLT, "a keep-up step whose light is lit is skipped")
	dropAura("target", 6222)
	addAura("target", 172, true, false)
	check(text(id):find("^/castsequence reset=target/3 Corruption\n"), "someone else's effect doesn't count; a dark light means cast again")
	addAura("target", 172, true, true)
	check(not text(id):find("Corruption"), "your own at a lower rank does")
	cooldown[17962] = W.clock + 10
	advance(0.1)
	check(text(id) == "/castsequence reset=target/5 Immolate\n" .. BOLT, "a lit gate (cooldown) skips the step")
	advance(10)
	check(text(id):find("Conflagrate"), "the gate goes off when the cooldown ends")
	W.usable[17962] = false
	advance(0.15)
	check(not text(id):find("Conflagrate"), "not usable: skipped")
	W.usable[17962], W.near[17962] = nil, false
	advance(0.5)
	check(not text(id):find("Conflagrate"), "out of range: skipped")
	W.units.target.far = true
	advance(0.5)
	check(text(id):find("Conflagrate") and text(id):find("^/castsequence reset=target/5 Immolate"), "everything out of range: range closes nothing")
	W.channel = true
	check(text(id) == "", "channeling: empty text")
	W.channel = false
	check(text(99) == "" and text("x") == "", "an unknown rotation: empty text")

	-- 255 characters: whole lines only.
	local long = make()
	for _ = 1, 20 do
		assert(Rotations.AddStep(long, { id = "spell:17962" }))
	end
	W.units.target.far, W.near = nil, {}
	advance(0.15)
	local out = text(long)
	check(#out <= 255 and #out > 220 and out:gsub("/cast Conflagrate\n?", "") == "", "never over 255 characters, no line cut: " .. #out)

	-- Nothing after a channel.
	local rain = make({ 5740, "one" }, { 17962 })
	check(text(rain) == "/cast [@target,harm,nodead] Rain of Fire\n/cast [@target,harm,nodead] Rain of Fire", "a ground channel: at the target, and nothing after it: " .. text(rain))
	-- With a buff.
	local proc = make({ 686, "proc:17941" }, { 172 })
	check(text(proc) == "", "With a buff: not without it (and Corruption is up)")
	addAura("player", 17941, false, true)
	check(text(proc) == BOLT, "With a buff: with it")
end

-- The same first step too often: the next one gets a turn, and a cast starts the count again.
do
	become("WARLOCK")
	local id = make({ 172 }, { 17962 }, { 686 })
	buffed()
	target(mob())
	local most = engine.attrs["ps-most"]
	check(most >= 5 and most <= 40, "most presses in a row: " .. tostring(most))
	for i = 1, most do check(again(id):find("^/castsequence reset=target/3 Corruption"), "press " .. i .. " of " .. most .. " still starts at the first") end
	check(again(id):find("^/cast Conflagrate"), "same first step too often: the next one first")
	check(again(id) == BOLT, "then the one after")
	check(again(id):find("^/castsequence reset=target/3 Corruption"), "and round again")
	secure(engine.RunAttribute, engine, "_press", id)
	castEvent("UNIT_SPELLCAST_SENT", "someone", "cast", 686)
	castEvent("UNIT_SPELLCAST_SUCCEEDED", "cast", 686)
	for _ = 1, most do check(again(id):find("^/castsequence reset=target/3 Corruption"), "a cast in between starts the count again") end
end

-- Swings, stances, enemies, rage, once per fight, kick, boss.
do
	become("WARRIOR")
	buffed()
	local id = make({ 78 }, { 845 }, { 12294 })
	target(mob())
	check(text(id) == "/cast Heroic Strike\n/cast Mortal Strike", "a second spell on the next swing is left out: " .. text(id))
	id = make({ 71 }, { 12294 })
	check(text(id) == "/cast Defensive Stance\n/cast Mortal Strike", "a stance: cast while not in it")
	W.form = 1
	check(text(id) == "/cast Mortal Strike", "and skipped while in it")
	id = make({ 6673 }, { 7386 }, { 772 })
	check(text(id) == "/castsequence reset=target/3 Battle Shout\n/castsequence reset=target/3 Sunder Armor\n/castsequence reset=target/3 Rend", "Keep on me and on target")
	addAura("player", 6673, false, true)
	addAura("target", 11597, true, false)
	check(text(id) == "/castsequence reset=target/3 Rend", "a shared debuff counts from anyone, at any rank")

	id = make({ 1680, "many:2" }, { 845, "rage", "many:2" }, { 78, "rage" })
	check(text(id) == "", "no enemies near, no rage")
	W.units.nameplate1, W.units.nameplate2, W.units.nameplate3 = mob(), mob({ tapped = true }), mob({ far = true })
	W.units.nameplate4, W.units.nameplate5 = mob({ combat = false }), mob({ dead = true })
	advance(0.3)
	check(text(id) == "", "one enemy: tapped, far, idle and dead ones don't count")
	W.units.nameplate2.tapped = nil
	advance(0.3)
	check(text(id) == "/cast Whirlwind", "two enemies: " .. text(id))
	W.power[1] = 30
	advance(0.15)
	check(text(id) == "/cast Whirlwind\n/cast Cleave", "both conditions of a step: 30 rage and two enemies")
	W.units.nameplate2 = nil
	advance(2.4)
	check(text(id) == "/cast Heroic Strike", "one enemy again")
	id = make({ 12294, "one" }, { 100, "open" }, { 7384, "kick" }, { 5308, "boss" })
	advance(0.1)
	check(text(id) == "/cast Mortal Strike\n/cast Charge", "1 enemy, once per fight: " .. text(id))
	W.units.target.casting, W.units.target.class = "Heal", "elite"
	fight(true)
	macro("/cast Charge")
	cooldown[100] = nil
	advance(16)
	check(text(id) == "/cast Mortal Strike\n/cast Overpower\n/cast Execute", "the target casts, is elite, and Charge had its turn: " .. text(id))
	fight(false)
	check(text(id):find("Charge"), "the next fight has its own")
end

-- Forms and combo points.
do
	become("DRUID")
	buffed()
	target(mob())
	local id = make({ 22568, "cp:5" }, { 1079, "cp:3" }, { 1822 }, { 6807 }, { 1082 }, { 5176 })
	check(text(id) == "/cast Wrath", "wrong form: cat and bear spells skipped, " .. text(id))
	W.form = 2
	check(text(id) == "/castsequence reset=target/3 Rake\n/cast Claw", "cat: its spells only")
	W.power[4] = 5
	advance(0.15)
	check(text(id) == "/cast Ferocious Bite\n/castsequence reset=target/3 Rip\n/castsequence reset=target/3 Rake\n/cast Claw", "combo points: " .. text(id))
	addAura("target", 1079, true, true)
	check(text(id) == "/cast Ferocious Bite\n/castsequence reset=target/3 Rake\n/cast Claw", "a finisher that leaves an effect waits until it is gone")
	W.form = 1
	check(text(id) == "/cast Maul", "bear: its spells only")
	become("ROGUE")
	buffed()
	target(mob())
	id = make({ 5171, "cp:2" }, { 1752 })
	W.power[4] = 2
	advance(0.15)
	check(text(id) == "/castsequence reset=target/3 Slice and Dice\n/cast Sinister Strike", "Slice and Dice")
	addAura("player", 5171, false, true)
	check(text(id) == "/cast Sinister Strike", "waits while it is up")
end

-- No light possible: nothing on the player or the target, or a game without the container.
do
	become("WARLOCK")
	local id = make({ 686, "proc:17941" }, { 17962, "many:2" }, { 172 }, { 17962 }, { 686 })
	target(mob())
	check(text(id) == CORRUPTION .. "\n/cast Conflagrate\n" .. BOLT, "no light can come on: conditions unmet, keep-up and ready steps still cast: " .. text(id))
	again(id)
	check(again(id) == "/cast Conflagrate\n" .. BOLT, "and the third press moves on, as the press can't see cooldowns")
	W.containers = false
	become("WARRIOR")
	local blind = make({ 772 }, { 1680, "many:2" }, { 7386 }, { 6673 }, { 71 }, { 5308 }, { 78 }, { 12294, "kick" }, { 7384 }, { 100 }, { 845 })
	target(mob())
	check(text(blind):find("^/castsequence reset=target/3 Rend\n"), "a game that refuses the containers: still casts: " .. text(blind))
	W.containers = true
end

---------------------------------------------------------------------------------------------------------------------
-- A fight, mashing the button 5 times a second
local function mash(name, seconds)
	for _ = 1, seconds / 0.2 do
		key(name, true)
		key(name, false)
		advance(0.2)
	end
end
do
	become("WARLOCK")
	local id = make({ 172 }, { 17962 }, { 686 })
	assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("rotation:" .. id)))
	buffed()
	local ends
	lands.Corruption = function(rank)
		addAura("target", rank, true, true)
		if ends then ends[#ends + 1] = W.clock end
	end
	target(mob())
	fight(true)
	ends = {}
	mash("PAD1", 40)
	local gap = ends[2] and ends[2] - ends[1]
	check(#ends >= 2 and gap >= 7 and gap <= 15.2, "Corruption: once, then again just before its 15 s are over (the stub never lets it drop): " .. tostring(gap))
	check(count("Conflagrate") >= 3 and count("Conflagrate") <= 4 and count("Shadow Bolt") >= 8, "the cooldown spell when ready, the filler between: " .. table.concat(W.casts, ","))
	-- Another target: its own effects; the light must be asked to look again.
	W.casts = {}
	target(mob())
	mash("PAD1", 5)
	check(count("Corruption") == 1, "a new target gets its effect once: " .. table.concat(W.casts, ","))
	-- A cast under way: no second one is sent.
	W.casts = {}
	check(not text(id):find("Corruption"), "its light is on again")

	-- Refused by the game (facing, line of sight): out for a moment, the rest goes on, then it recovers.
	target(mob())
	W.casts, W.refuse = {}, "Corruption"
	mash("PAD1", 6)
	check(count("Corruption") == 0 and count("Shadow Bolt") >= 1, "a step the game refuses doesn't hold up the others: " .. table.concat(W.casts, ","))
	W.refuse = nil
	mash("PAD1", 10)
	check(count("Corruption") >= 1, "and it comes back by itself")
	-- Without a word from the game, and by the server after the cast was sent (not behind the target).
	for _, how in ipairs({ "silent", "late" }) do
		target(mob())
		advance(4)
		W.casts, W.refuse, W[how] = {}, "Corruption", true
		mash("PAD1", 1)
		check(Rotations.Trace[#Rotations.Trace]:find("due: /cast Shadow Bolt"), "refused " .. how .. ": out after a second of presses: " .. Rotations.Trace[#Rotations.Trace])
		W.refuse, W[how] = nil, nil
	end
	-- Immune: cast three times, never seen.
	lands.Corruption = nil
	target(mob())
	W.casts = {}
	mash("PAD1", 25)
	check(count("Corruption") >= 3 and count("Corruption") <= 5, "an immune target: given up after three casts: " .. count("Corruption"))
	fight(false)

	-- An effect that shows only a moment after its cast: not cast a second time.
	local burn = make({ 348 })
	assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("rotation:" .. burn)))
	target(mob())
	fight(true)
	lands.Immolate = function(rank) C_Timer.After(0.3, function() addAura("target", rank, true, true) end) end
	W.casts = {}
	mash("PAD1", 5)
	check(count("Immolate") == 1 and not castEnd, "a late effect: cast once: " .. count("Immolate"))
	fight(false)

	-- Alone, a refused spell stays in.
	local only = make({ 686 })
	target(mob())
	assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("rotation:" .. only)))
	advance(5)
	W.refuse = "Shadow Bolt"
	for _ = 1, 10 do
		check(key("PAD1", true) == "macro:" .. BOLT and key("PAD1", false), "the only castable spell is never taken out")
		advance(0.4)
	end
	W.refuse = nil
end

---------------------------------------------------------------------------------------------------------------------
-- Cooldowns: the game says "cooling" of every spell during the global cooldown too.
do
	become("WARLOCK")
	local id = make({ 17962 }, { 686 })
	buffed()
	target(mob())
	fight(true)
	local function open() return text(id):find("Conflagrate", 1, true) ~= nil end
	local function stays(state, seconds, msg)
		for _ = 1, math.floor(seconds / 0.05 + 0.5) do
			advance(0.05)
			check(open() == state, msg)
		end
	end
	assert(cast("Shadow Bolt"))
	stays(true, 2.8, "a ready spell stays open through a cast and its global cooldown")
	assert(cast("Corruption"))
	stays(true, 2, "and through that of an instant spell of another button")
	-- Sent but not confirmed yet: the global cooldown already runs.
	castEvent("UNIT_SPELLCAST_SENT", "someone", "cast", 172)
	gcdEnd = W.clock + 1.5
	stays(true, 0.3, "a cast on its way to the server closes nothing")
	castEvent("UNIT_SPELLCAST_SUCCEEDED", "cast", 172)
	stays(true, 2, "nor once it is confirmed")

	-- Its own cooldown, one the addon didn't see start (a reload): closed from the end of the global cooldown on,
	-- through the casts after it, and open again when it is over.
	cooldown[17962] = W.clock + 12
	assert(cast("Corruption"))
	advance(1.8)
	check(not open(), "a cooldown it didn't see start: closed once the global cooldown is over")
	for _ = 1, 5 do
		assert(cast("Corruption"))
		stays(false, 1.65, "and it stays closed through the next casts")
	end
	advance(12 - 1.8 - 5 * 1.65 + 0.2)
	check(open(), "open when that cooldown is over")

	-- One that is reset.
	assert(cast("Conflagrate"))
	stays(false, 3, "its own cast closes it")
	cooldown[17962] = nil
	advance(0.2)
	check(open(), "a reset cooldown opens it again")

	-- A global cooldown nobody told of, then casts without a gap: closed for a moment, not until they end.
	gcdEnd = W.clock + 1.5
	advance(0.2)
	local shutFor = 0
	for _ = 1, 160 do
		-- Queued: the next one starts before a look between the two.
		if gcdEnd - W.clock < 0.12 then
			gcdEnd = W.clock + 1.5
			castEvent("UNIT_SPELLCAST_SENT", "someone", "cast", 172)
			castEvent("UNIT_SPELLCAST_SUCCEEDED", "cast", 172)
		end
		advance(0.05)
		if not open() then shutFor = shutFor + 0.05 end
	end
	check(shutFor < 3.5 and open(), "an unseen global cooldown doesn't keep a ready spell closed: " .. shutFor)
	fight(false)
	W.casts = {}
	target(mob())
	assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("rotation:" .. id)))
	cooldown[17962] = W.clock + 14
	fight(true)
	mash("PAD1", 13)
	check(count("Conflagrate") == 0 and count("Shadow Bolt") >= 4, "mashing with an unseen cooldown: the filler goes on: " .. table.concat(W.casts, ","))
	mash("PAD1", 5)
	check(count("Conflagrate") == 1, "and the spell goes out when it is ready: " .. table.concat(W.casts, ","))
	fight(false)
end

-- Spells that share one cooldown.
do
	become("SHAMAN")
	local id = make({ 8050, "keep" }, { 8042, "ready" }, { 403, "ready" })
	buffed()
	target(mob())
	fight(true)
	local FLAME = "/castsequence reset=target/3 Flame Shock\n/cast Earth Shock\n/cast Lightning Bolt"
	check(text(id) == FLAME, "both shocks are ready: " .. text(id))
	-- Hidden, so that only the addon's own clock can tell.
	W.hidden = true
	for _, name in ipairs({ "Flame Shock", "Frost Shock" }) do
		assert(cast(name))
		advance(0.6)
		check(text(id) == "/cast Lightning Bolt", name .. " closes the other shocks, itself a step or not: " .. text(id))
		advance(5)
		check(text(id) == "/cast Lightning Bolt", "for the whole cooldown: " .. text(id))
		advance(1)
		check(text(id) == FLAME, "and they open together: " .. text(id))
	end
	W.hidden = nil
	fight(false)
	local grouped, used = {}, {}
	for _, ids in ipairs(Lists.ONE_COOLDOWN) do for _, one in ipairs(ids) do grouped[one] = ids end end
	for _, lists in pairs(Lists.READY) do for _, list in ipairs(lists) do for _, step in ipairs(list.steps) do used[grouped[step[1]] or 0] = true end end end
	for _, ids in ipairs(Lists.ONE_COOLDOWN) do check(used[ids], "every shared cooldown is one a ready-made list has: " .. ids[1]) end
end

-- A game that doesn't tell how long a cooldown is.
do
	local real = GetSpellBaseCooldown
	local function told() return select(2, table.concat(printed, "\n"):gsub("cooldown of", "")) end
	printed = {}
	GetSpellBaseCooldown, C_Spell.GetSpellBaseCooldown = nil, real
	become("WARLOCK")
	local id = make({ 17962 }, { 686 }, { 172, "ready" })
	buffed()
	target(mob())
	check(text(id) == "/cast Conflagrate\n" .. BOLT and told() == 0, "the other function's answer counts as much: " .. text(id))
	for how, fn in pairs({ missing = false, ["without an answer"] = function() end }) do
		GetSpellBaseCooldown, C_Spell.GetSpellBaseCooldown = fn or nil, nil
		ns.Fire("SPELLS_CHANGED")
		advance(0.2)
		check(text(id) == "/cast Conflagrate\n" .. BOLT .. "\n/cast Corruption", how .. ": no spell ends the text as a filler: " .. text(id))
	end
	check(told() == 1, "said once: " .. told())
	fight(true)
	assert(cast("Shadow Bolt"))
	advance(1)
	check(text(id):find("Shadow Bolt"), "one without a cooldown can be queued during its own cast")
	advance(3)
	assert(cast("Conflagrate"))
	advance(2)
	check(not text(id):find("Conflagrate"), "not known yet: closed by the game's own answer")
	advance(9)
	check(text(id):find("Conflagrate"), "and open after it")
	W.plain = true
	assert(cast("Conflagrate"))
	advance(0.2)
	W.plain, W.hidden = nil, true
	advance(9)
	check(not text(id):find("Conflagrate"), "learned from a cast: its own clock closes it")
	advance(1)
	check(text(id):find("Conflagrate"), "until the 10 s are over")
	assert(cast("Conflagrate"))
	advance(9)
	check(not text(id):find("Conflagrate"), "the next cast starts the clock at once")
	advance(1.2)
	W.hidden = nil
	fight(false)
	ns.Fire("SPELLS_CHANGED")
	advance(0.2)
	assert(cast("Conflagrate"))
	W.hidden = true
	advance(5)
	check(not text(id):find("Conflagrate"), "what was learned outlives the next apply")
	W.hidden, GetSpellBaseCooldown = nil, real
end

---------------------------------------------------------------------------------------------------------------------
-- Secret values: everything the game may hide in a fight at once. "Not said" is a gate that stays off.
do
	become("WARRIOR")
	buffed()
	local id = make({ 12294 }, { 78, "rage" }, { 1680, "many:2" }, { 5308, "boss" }, { 7384, "kick" }, { 772 })
	assert(ns.Face.SetCellEntry("FB", "T", Actions.Find("rotation:" .. id)))
	local real = { UnitPower = UnitPower, UnitGUID = UnitGUID, UnitClassification = UnitClassification, UnitLevel = UnitLevel, UnitCastingInfo = UnitCastingInfo, UnitAffectingCombat = UnitAffectingCombat, UnitIsTapDenied = UnitIsTapDenied, range = C_Spell.IsSpellInRange, cooldown = C_Spell.GetSpellCooldown }
	local function hide() return SECRET end
	for name in pairs(real) do if _G[name] then _G[name] = hide end end
	function UnitGUID(unit) return unit == "player" and real.UnitGUID(unit) or SECRET end
	C_Spell.IsSpellInRange = hide
	C_Spell.GetSpellCooldown = function() return { isActive = SECRET, isOnGCD = SECRET, startTime = SECRET, duration = SECRET } end
	W.usable[12294] = SECRET
	W.units.nameplate1, W.units.nameplate2 = mob(), mob()
	target(mob())
	fight(true)
	mash("PAD1", 4)
	check(not broke, "secret values never compared: " .. tostring(broke))
	check(text(id):find("Rend") and count("Overpower") >= 1 and not text(id):find("Whirlwind") and not text(id):find("Execute") and not text(id):find("Heroic"), "secret: gates off, a hidden cast is still a cast: " .. text(id))
	check(count("Mortal Strike") == 1, "secret: the addon's own clock keeps the cooldown: " .. table.concat(W.casts, ","))
	W.usable[12294] = nil
	advance(0.15)
	check(text(id):find("Heroic Strike"), "secret rage: whether Mortal Strike lacks any tells")
	target(mob())
	fight(false)
	for name, fn in pairs(real) do if _G[name] then _G[name] = fn end end
	C_Spell.IsSpellInRange, C_Spell.GetSpellCooldown = real.range, real.cooldown
end

---------------------------------------------------------------------------------------------------------------------
-- Every host sets the press's text on itself and empties it on the release; one press asks once.
do
	become("WARLOCK")
	local id = make({ 17962 }, { 686 })
	assert(Rotations.SetHunt(id, true))
	local entry = Actions.Find("rotation:" .. id)
	check(entry.category == "Rotations" and entry.kind == "rotation" and entry.name == "Rotation: Rotation" and Actions.Describe(entry):find("^Rotation:"), "the catalog entry")
	buffed()
	target(mob())
	assert(ns.Face.SetCellEntry("FB", "T", entry) and ns.Face.SetCellEntry("P1", "R", entry) and ns.Face.SetCellEntry("P1", "T", entry) and ns.Face.SetCellEntry("DU", "T", entry))
	assert(ns.Touch.Set("enabled", true) and ns.Touch.SetEntry("left", 1, entry))
	local pressed, onPress = 0, engine.OnPress
	function engine:OnPress(...) pressed = pressed + 1 return onPress(self, ...) end
	fight(true)
	local TEXT = "macro:/cast Conflagrate\n" .. BOLT
	local function quiet() cooldown, gcdEnd, castEnd, pressed = {}, 0, nil, 0 advance(12) end
	for _, host in ipairs({ { "router", "PAD1" }, { "back button", "PADPADDLE1" } }) do
		local router = frames[W.bindings[host[2]].name]
		quiet()
		for _, check_ in ipairs(ns.Face.CHECK_CASTS) do secure(router.SetAttribute, router, check_, true) end
		check(key(host[2], true) == TEXT and pressed == 1, host[1] .. ": the press sets the text, asked once")
		check(not (router.attrs.checkselfcast or router.attrs.checkfocuscast or router.attrs.checkmouseovercast), host[1] .. ": no cast checks")
		check(router.attrs.macrotext ~= "" and key(host[2], false) == "macro:" and pressed == 1 and router.attrs.macrotext == "", host[1] .. ": the release empties it")
	end
	W.held = { [15] = true }
	quiet()
	check(key("PADPADDLE1", true) == TEXT and key("PADPADDLE1", false) == "macro:", "router: the right trigger's layer")
	W.held = {}
	-- A mouse click and a tap fire on the release: the text of the press is still there, and gone afterwards.
	local touch
	for _, f in ipairs(all) do if f.attrs["ps-rotation-T"] then touch = f end end
	for name, button in pairs({ catcher = assert(ns.Face.Catcher("FB", "T")), ["paged catcher"] = assert(ns.Face.Catcher("DU", "T")), touch = assert(touch) }) do
		quiet()
		check(click(button, true) == nil and button.attrs.macrotext ~= "" and pressed == 1, name .. ": the press sets the text")
		check(click(button, false, "mouse") == TEXT and pressed == 1, name .. ": the release fires it, asked once")
		check(button.attrs.macrotext == "" and button.attrs.type == "macro", name .. ": and it is empty after")
	end
	local catcher = ns.Face.Catcher("DU", "T")
	check(click(catcher, true, nil, "RightButton") == false and click(catcher, false, "mouse", "RightButton") == false, "catcher: another mouse button does nothing")
	catcher.scripts.OnEnter(catcher)
	check(tip.text == "Rotation: Rotation", "catcher: the tooltip names it")
	for _, line in ipairs(Rotations.Trace) do assert(not line:find("/click")) end
	engine.OnPress = onPress

	-- Next enemy, only without a living target in a fight.
	quiet()
	check(not text(id):find("targetenemy"), "a living target: kept")
	W.units.target.dead = true
	check(text(id):find("^/targetenemy\n/cast "), "a dead one in a fight: the next enemy first")
	W.units.target = nil
	check(text(id):find("^/targetenemy\n"), "none: the same")
	fight(false)
	check(not text(id):find("targetenemy"), "not out of a fight")

	-- The live icon, on a touch button too.
	target(mob())
	check(Rotations.LiveIcon(id) == 17962, "live icon: the first due step")
	local redraws = 0
	ns.On("FCT_ROTATION_ICON", function() redraws = redraws + 1 end)
	cooldown[17962] = W.clock + 3
	advance(0.5)
	check(Rotations.LiveIcon(id) == 686 and redraws == 1, "it moves on, with one redraw: " .. redraws)
	advance(1)
	check(redraws == 1, "and none while it stays")
	-- Drawn every frame: a lookup, no call to the game or into the store.
	local spellApi, get, icon = C_Spell, Rotations.Get, Rotations.Icon
	C_Spell, Rotations.Get, Rotations.Icon = nil, nil, nil
	local live, gone = Rotations.LiveIcon(id), Rotations.LiveIcon(999)
	C_Spell, Rotations.Get, Rotations.Icon = spellApi, get, icon
	check(live == 686 and gone == nil, "the live icon is a plain lookup, nil for an unknown rotation")
	W.usable[17962], W.usable[686] = false, false
	advance(0.2)
	check(Rotations.LiveIcon(id) == 686, "nothing due: the first that lacks only its cost")
	W.usable = {}
	advance(0.2)

	-- The log.
	printed = {}
	ns.commands.rotlog()
	check(#printed > 10 and #printed <= 40 and table.concat(printed, "\n"):find("Conflagrate", 1, true), "/fct rotlog: the last 40 lines at most")
	local kept = #Rotations.Trace
	for i = 1, 250 do Rotations.Trace[#Rotations.Trace + 1] = "line " .. i end
	printed = {}
	ns.commands.rotlog()
	check(#printed == 40 and printed[40]:find("line 250", 1, true) and printed[1]:find("line 211", 1, true), "/fct rotlog: forty of a long log, the newest")
	for i = #Rotations.Trace, kept + 1, -1 do Rotations.Trace[i] = nil end
	ns.Fire("PLAYER_LOGOUT")
	check(#ns.db.rotLog == kept and ns.db.rotLog[kept] == Rotations.Trace[kept], "a logout saves the whole log")

	-- Deleting clears its bindings and only those; one to a rotation that isn't here is kept and does nothing.
	local other = make({ 686 })
	assert(ns.Face.SetCellEntry("FL", "T", Actions.Find("rotation:" .. other)))
	local char = ns.db.chars["Player-0-Ann"]
	check(Rotations.BindingCount(id) >= 5 and Rotations.BindingCount(other) >= 1, "bindings counted: " .. Rotations.BindingCount(id))
	assert(Rotations.Rename(id, "Burst"))
	check(ns.Face.CellEntry("FB", "T").name == "Rotation: Burst", "bindings follow a rename")
	assert(Rotations.Delete(id))
	check(Rotations.BindingCount(id) == 0 and ns.Face.CellEntry("FB", "T") == nil and ns.Face.CellEntry("P1", "T") == nil and Rotations.BindingCount(other) >= 1, "deleting clears its bindings, no others")
	check(not W.bindings.PADPADDLE1 and engine.attrs["r" .. id .. "n"] == nil and engine.attrs["r" .. id .. "t1"] == nil, "its button is native again, nothing left to run")
	char.cells["054c/0ce6"].P1 = { T = { id = "rotation:77", name = "Rotation: Gone", kind = "rotation" } }
	assert(Rotations.Rename(other, "Still"))
	check(char.cells["054c/0ce6"].P1.T.id == "rotation:77" and not W.bindings.PADPADDLE1, "a binding to a missing rotation: kept, does nothing")
	char.rotations.nextId = 77
	check(Rotations.New().id == 78, "and a new rotation doesn't take its number")
end

-- A layout exported with a rotation on a button, imported by a character without that rotation: the real text both ways.
do
	loadCore("Profile.lua")
	loadCore("Sync.lua")
	C_EncodingUtil = {
		CompressString = function(s) return s end, DecompressString = function(s) return s end,
		EncodeBase64 = function(s) return (s:gsub(".", function(c) return ("%02X"):format(c:byte()) end)) end,
		DecodeBase64 = function(s) return (s:gsub("..", function(h) return string.char(tonumber(h, 16)) end)) end,
	}
	become("WARLOCK")
	local id = make({ 686 })
	local entry = Actions.Find("rotation:" .. id)
	assert(ns.Face.SetCellEntry("P1", "T", entry) and ns.Face.SetCellEntry("FB", "T", entry))
	buffed()
	target(mob())
	check(key("PADPADDLE1", true) == "macro:" .. BOLT, "here the button casts")
	key("PADPADDLE1", false)
	advance(5)
	local out = assert(ns.Sync.Export())
	check(out:find("^FCT%d+:%x+$"), "an export text")

	W.char = "Bob"
	W.units.player.guid = "Player-0-Bob"
	ns.Fire("PLAYER_ENTERING_WORLD")
	advance(5)
	local bob = ns.Face.CharDB(true)
	check(bob ~= ns.db.chars["Player-0-Ann"] and #Rotations.List() == 0 and ns.Face.CellEntry("P1", "T") == nil, "another character: no rotation, no binding")
	local payload, why = ns.Sync.ReadExport(out)
	check(payload, "the text is read: " .. tostring(why))
	W.casts = {}
	ns.Sync.Import(payload, { "bindings", "layout", "rings", "touch" })
	advance(2)
	for _, code in ipairs({ "P1", "FB" }) do
		local kept = ns.Face.CellEntry(code, "T")
		check(kept and kept.id == "rotation:" .. id and kept.kind == "rotation", "imported: the binding is kept: " .. code)
	end
	check(Rotations.Get(id) == nil and Rotations.LiveIcon(id) == nil, "without the rotation")
	target(mob())
	for _, name in ipairs({ "PADPADDLE1", "PAD1" }) do
		local fired = W.bindings[name] and { key(name, true), key(name, false) }
		check(not (fired and (fired[1] or fired[2])), "a press does nothing: " .. name)
	end
	check(#W.casts == 0 and not broke, "nothing cast, no error: " .. table.concat(W.casts, ",") .. tostring(broke))
	ns.Fire("PLAYER_LOGOUT")
	check(ns.Face.CellEntry("P1", "T").id == "rotation:" .. id, "and still kept at the logout")
	W.char = "Ann"
	W.units.player.guid = "Player"
	ns.Fire("PLAYER_ENTERING_WORLD")
	advance(5)
end

-- An edit's secure writes wait for the end of a fight that is on (a reload, new ranks).
do
	become("WARLOCK")
	local id = make({ 172 })
	buffed()
	target(mob())
	fight(true)
	Rotations.Get(id).steps[2] = { id = 686, name = "Shadow Bolt", when = "ready" }
	ns.Fire("SPELLS_CHANGED")
	advance(0.2)
	check(text(id) == CORRUPTION, "in combat: nothing written")
	fight(false)
	check(text(id) == CORRUPTION .. "\n" .. BOLT, "written after it")
end

---------------------------------------------------------------------------------------------------------------------
-- What New rotation starts from, for every class. The spells of 1.60.1.71619 as SPELLS has them; a character knows those
-- in its book, which can hold another id of the same name (the seal a paladin starts with).
do
	local DATA = {
		[10] = { "Blizzard" }, [71] = { "Defensive Stance", 0, 1, true, true }, [78] = { "Heroic Strike" }, [99] = { "Demoralizing Roar", 0, 0, false, true },
		[116] = { "Frostbolt", 1.5 }, [133] = { "Fireball", 1.5 }, [172] = { "Corruption", 2 }, [348] = { "Immolate", 2 }, [403] = { "Lightning Bolt", 1.5 },
		[421] = { "Chain Lightning", 2.5, 6 }, [585] = { "Smite", 1.5 }, [589] = { "Shadow Word: Pain" }, [678] = { "Holy Strike", 0, 10 }, [686] = { "Shadow Bolt", 1.7 },
		[703] = { "Garrote" }, [768] = { "Cat Form", 0, 0, true, true }, [770] = { "Faerie Fire" }, [772] = { "Rend" }, [779] = { "Swipe" }, [783] = { "Travel Form", 0, 0, true, true },
		[845] = { "Cleave" }, [879] = { "Exorcism", 0, 15 }, [980] = { "Bane of Agony" }, [1079] = { "Rip" }, [1082] = { "Claw" }, [1130] = { "Hunter's Mark" },
		[1160] = { "Demoralizing Shout", 0, 0, false, true }, [1464] = { "Slam", 1.5, 15 }, [1495] = { "Mongoose Bite", 0, 5 }, [1680] = { "Whirlwind", 0, 10, false, true },
		[1752] = { "Sinister Strike" }, [1822] = { "Rake" }, [1943] = { "Rupture" }, [1978] = { "Serpent Sting" }, [2098] = { "Eviscerate" }, [2120] = { "Flamestrike", 3 },
		[2136] = { "Fire Blast", 0, 8 }, [2565] = { "Shield Block", 0, 5, true, true }, [2643] = { "Multi-Shot", 0, 6 }, [2687] = { "Bloodrage", 0, 60, true, true },
		[2912] = { "Starfire", 3.5 }, [2944] = { "Devouring Plague", 0, 24 }, [2973] = { "Raptor Strike", 0, 6 }, [3044] = { "Arcane Shot", 0, 6 }, [5143] = { "Arcane Missiles" },
		[5171] = { "Slice and Dice", 0, 0, true }, [5176] = { "Wrath", 1.5 }, [5308] = { "Execute" }, [5487] = { "Bear Form", 0, 0, true, true }, [5570] = { "Insect Swarm" },
		[5740] = { "Rain of Fire" }, [6343] = { "Thunder Clap", 0, 6, false, true }, [6353] = { "Soul Fire", 6, 60 }, [6572] = { "Revenge", 0, 5 },
		[6673] = { "Battle Shout", 0, 0, true, true }, [6807] = { "Maul" }, [7384] = { "Overpower", 0, 5 }, [7386] = { "Sunder Armor" }, [8042] = { "Earth Shock", 0, 6 },
		[8050] = { "Flame Shock", 0, 6 }, [8092] = { "Mind Blast", 1.5, 8 }, [8921] = { "Moonfire" }, [11366] = { "Pyroblast", 6 }, [11426] = { "Ice Barrier", 0, 30, true, true },
		[12292] = { "Sweeping Strikes", 0, 30, true, true }, [12294] = { "Mortal Strike", 0, 6 }, [14251] = { "Riposte", 0, 6 }, [14278] = { "Ghostly Strike", 0, 20 },
		[14914] = { "Holy Fire", 3.5 }, [15407] = { "Mind Flay" }, [16511] = { "Hemorrhage" }, [16914] = { "Hurricane" }, [17364] = { "Stormstrike", 0, 8 },
		[17941] = { "Shadow Trance", 0, 0, false, true }, [17962] = { "Conflagrate", 0, 10 }, [18265] = { "Siphon Life" }, [19028] = { "Soul Link", 0, 0, true },
		[19306] = { "Counterattack", 0, 5 }, [19434] = { "Aimed Shot", 2, 6 }, [20154] = { "Seal of Righteousness", 0, 0, true, true },
		[20162] = { "Seal of the Crusader", 0, 0, true, true }, [20163] = { "Seal of Fury", 0, 0, true, true }, [20166] = { "Seal of Wisdom", 0, 0, true, true },
		[20271] = { "Judgement", 0, 10 }, [20375] = { "Seal of Command", 0, 0, true, true }, [20473] = { "Holy Shock", 0, 10 }, [20925] = { "Holy Shield", 0, 10, true, true },
		[21084] = { "Seal of Righteousness", 0, 0, true, true }, [22568] = { "Ferocious Bite" }, [23881] = { "Bloodthirst", 0, 6 }, [23922] = { "Shield Slam", 0, 6 },
		[24275] = { "Hammer of Wrath", 1, 6 }, [24858] = { "Moonkin Form", 0, 0, true, true }, [25780] = { "Righteous Fury", 0, 0, true, true },
		[26573] = { "Consecration", 0, 8, false, true }, [399956] = { "Mutilate" }, [400574] = { "Arcane Blast", 1.5 }, [400589] = { "Missile Barrage", 0, 0, false, true },
		[400613] = { "Living Bomb" }, [400640] = { "Ice Lance", 0, 8 }, [400669] = { "Fingers of Frost", 0, 0, false, true }, [401502] = { "Frostfire Bolt", 3 },
		[402174] = { "Penance", 0, 12 }, [402668] = { "Vampiric Touch", 1.5 }, [407632] = { "Hammer of the Righteous", 0, 6 }, [407995] = { "Primal Bite", 0, 6 },
		[408255] = { "Eclipse", 0, 0, false, true }, [408341] = { "Fire Nova", 0, 10 }, [408490] = { "Lava Burst", 2.5, 10 }, [408507] = { "Lava Lash", 0, 6 },
		[409433] = { "Chimera Shot", 0, 6 }, [412758] = { "Incinerate", 2.5 }, [414644] = { "Lacerate" }, [425204] = { "Void Plague", 0, 6 }, [427717] = { "Unstable Affliction", 1.5 },
		[440873] = { "Decimation", 0, 0, false, true }, [1293241] = { "Summon Hawk", 0, 6 }, [1309633] = { "Shadow Word: Death", 0, 18 }, [1310687] = { "Sniper Shot", 4, 15 },
		[1316697] = { "Wrack" }, [1316709] = { "Death Mark", 0, 10 }, [1317257] = { "Strider Kick", 0, 8 }, [1326079] = { "Arcane Wrath", 3.5, 6 }, [1329549] = { "Shank", 0, 10 },
	}
	local spellsWere, booksWere = {}, {}
	for id, spell in pairs(DATA) do spellsWere[id], SPELLS[id] = SPELLS[id] or false, spell end
	for class, ids in pairs(BOOKS) do booksWere[class] = ids end

	-- all: for one who knows every spell of the row; few: what a low-level character knows, and what it gets; lists: the
	-- class's own, with the spell each waits for.
	local CLASSES = {
		WARRIOR = { all = "6673 self, 5308 ready, 7384 ready, 23881 ready, 12294 ready, 1464 ready, 23922 ready, 6572 ready, 1680 many:2, 772 keep, 78 rage",
			knows = { 78, 6673 }, few = "6673 self, 78 rage", lists = "Arms: Mortal Strike, Fury: Bloodthirst, Tank: Defensive Stance" },
		PALADIN = { all = "24275 ready, 21084 self, 26573 many:3, 20473 ready, 678 ready, 20271 ready, 879 ready",
			knows = { 20154, 20271 }, few = "21084 self, 20271 ready", lists = "Damage: ok, Tank: Consecration" },
		HUNTER = { all = "19434 pull, 1130 keep, 1978 keep, 1495 ready, 2643 many:2, 409433 ready, 19434 ready, 3044 ready, 2973 ready",
			knows = { 2973, 1978 }, few = "1978 keep, 2973 ready", lists = "Ranged: Arcane Shot, Melee: ok" },
		ROGUE = { all = "5171 cp:1, 2098 cp:5, 14251 ready, 1329549 ready, 399956 ready, 1752 ready",
			knows = { 1752, 2098 }, few = "2098 cp:5, 1752 ready", lists = "Assassination: Mutilate, Combat: ok, Subtlety: Hemorrhage" },
		PRIEST = { all = "8092 pull, 402668 keep, 589 keep, 2944 keep, 425204 keep, 8092 ready, 1309633 ready, 15407 ready",
			knows = { 585, 589 }, few = "589 keep, 585 ready", lists = "Shadow: Mind Flay, Holy damage: ok" },
		SHAMAN = { all = "403 pull, 421 many:3, 408341 many:2, 8050 keep, 17364 ready, 408507 ready, 8042 ready",
			knows = { 403, 8042, 8050 }, few = "403 pull, 8050 keep, 403 ready", lists = "Enhancement: Stormstrike, Elemental: ok" },
		DRUID = { all = "5176 pull, 22568 cp:5, 1822 keep, 1082 ready, 407995 ready, 6807 ready, 8921 keep, 5570 keep, 2912 proc:408255, 5176 ready",
			knows = { 5176, 8921 }, few = "5176 pull, 8921 keep, 5176 ready", lists = "Cat: Cat Form, Bear: Bear Form, Balance: ok" },
		WARLOCK = { all = "686 pull, 686 proc:17941, 6353 proc:440873, 980 keep, 172 keep, 348 keep, 412758 ready",
			knows = { 686, 348 }, few = "686 pull, 686 proc:17941, 348 keep, 686 ready",
			lists = "Affliction: Corruption, Demonology: Soul Link, Destruction: ok, Many enemies: Rain of Fire" },
		MAGE = { all = "11366 pull, 2120 many:3, 10 many:3, 11366 quick, 5143 proc:400589, 400613 keep, 2136 ready, 133 ready",
			knows = { 133, 116 }, few = "133 pull, 133 ready", lists = "Arcane: Arcane Blast, Fire: ok, Frost: ok, Many enemies: Flamestrike" },
	}
	local function learnt(class, ids)
		BOOKS[class] = ids
		become(class)
	end
	local function written(rotation)
		local out = {}
		for i, step in ipairs(rotation.steps) do
			assert(step.name == DATA[step.id][1])
			out[i] = step.id .. " " .. step.when .. (step.also and "+" .. table.concat(step.also, "+") or "")
		end
		return table.concat(out, ", ")
	end
	for class, want in pairs(CLASSES) do
		local every = {}
		for _, def in ipairs(Lists.MINE[class]) do every[#every + 1] = def[1] end
		for _, list in ipairs(Lists.READY[class]) do every[#every + 1] = list.spell end
		learnt(class, every)
		local made = assert(Rotations.New("mine"))
		check(made.name == "My spells" and written(made) == want.all, class .. ": My spells with every spell known: " .. written(made))
		check(Rotations.New("mine").name == "My spells 2", class .. ": a second one")
		for _, list in ipairs(Rotations.Available()) do check(list.missing == nil and Rotations.Missing(list) == nil and list.icon and list.tip, class .. ": nothing missing, " .. list.key) end

		learnt(class, want.knows)
		check(written(assert(Rotations.New("mine"))) == want.few, class .. ": My spells at a low level: " .. written(Rotations.List()[1]))
		local offered, got = Rotations.Available(), {}
		check(offered[1].key == "mine" and offered[1].name == "My spells" and not offered[1].missing and offered[1].icon == tonumber(want.few:match("^%d+")), class .. ": My spells first, with its first spell's icon")
		for i, list in ipairs(Lists.READY[class]) do
			local offer = offered[i + 1]
			check(offer.key == list.key and offer.icon == list.spell, class .. ": " .. list.key .. " in its place, its main spell's icon")
			got[i] = offer.name .. ": " .. (offer.missing or "ok")
			local before = #Rotations.List()
			local rotation, why = Rotations.New(list.key)
			if offer.missing then check(not rotation and why == "Learn " .. offer.missing .. " first." and #Rotations.List() == before, class .. ": refused, " .. tostring(why))
			else check(rotation and rotation.name == list.name and rotation.steps[1], class .. ": " .. list.key .. " is made") end
		end
		check(#offered == #got + 1 and table.concat(got, ", ") == want.lists, class .. ": every list, with what it waits for: " .. table.concat(got, ", "))

		learnt(class, {})
		check(Rotations.Available()[1].missing == true and select(2, Rotations.New("mine")) == "You don't know any of its spells yet.", class .. ": My spells would be empty")
	end
	local name = SPELLS[12294]
	SPELLS[12294] = nil
	learnt("WARRIOR", { 78 })
	check(select(2, Rotations.New("arms")) == "Learn its main spell first.", "a name the game hasn't loaded: the reason still reads well")
	SPELLS[12294] = name

	-- A low-level rogue: no Slice and Dice, and the finisher at five points only.
	learnt("ROGUE", { 1752, 2098 })
	local id = assert(Rotations.New("mine")).id
	buffed()
	target(mob())
	W.power[4] = 4
	advance(0.15)
	check(text(id) == "/cast Sinister Strike", "rogue: four points, builds on: " .. text(id))
	W.power[4] = 5
	advance(0.15)
	check(text(id) == "/cast Eviscerate\n/cast Sinister Strike", "rogue: Eviscerate at five")

	-- Mutilate needs daggers: Sinister Strike under it is what a rogue with swords builds with.
	learnt("ROGUE", { 1752, 2098, 399956 })
	id = assert(Rotations.New("mine")).id
	buffed()
	target(mob())
	check(text(id) == "/cast Mutilate", "rogue: Mutilate first: " .. text(id))
	W.usable[399956] = false
	advance(0.15)
	check(text(id) == "/cast Sinister Strike", "rogue: Mutilate not usable, Sinister Strike: " .. text(id))

	-- A talent the character lacks: its step never comes up and holds nothing up.
	learnt("WARLOCK", { 686, 172 })
	id = assert(Rotations.New("mine")).id
	buffed()
	fight(true)
	target(mob())
	for i = 1, 3 do check(text(id) == "/castsequence reset=target/5 Corruption\n" .. BOLT, "warlock without Shadow Trance: the spells under it, press " .. i .. ": " .. text(id)) end

	-- A druid's forms: 1 bear, 2 cat, 3 travel, 4 moonkin.
	learnt("DRUID", { 1822, 1082, 6807, 22568, 8921, 5570, 2912, 5176, 5487, 768, 783, 24858 })
	FORMS.DRUID = { 5487, 768, 783, 24858 }
	id = assert(Rotations.New("mine")).id
	buffed()
	target(mob())
	W.power[4] = 5
	advance(0.15)
	local caster = "/castsequence reset=target/3 Moonfire\n/castsequence reset=target/3 Insect Swarm\n/cast Wrath"
	local function inForm(form)
		W.form = form
		return text(id)
	end
	check(inForm(0) == "/cast Wrath\n" .. caster, "druid without a form: Wrath to open, the caster spells: " .. inForm(0))
	check(inForm(3) == "" and not inForm(2):find("Wrath"), "Wrath to open doesn't end a form either: " .. inForm(3))
	fight(true)
	check(inForm(1) == "/cast Maul", "bear: Maul only: " .. inForm(1))
	check(inForm(2) == "/cast Ferocious Bite\n/castsequence reset=target/3 Rake\n/cast Claw", "cat: its own only: " .. inForm(2))
	check(inForm(3) == "", "travel form: nothing, it would end the form: " .. inForm(3))
	check(inForm(4) == caster, "moonkin: the caster spells: " .. inForm(4))
	addAura("player", 408255, false, true)
	check(inForm(0):find("/cast Starfire", 1, true) and not inForm(2):find("Starfire", 1, true), "Starfire with its buff, not in cat")
	-- Bear Form learned, Maul not yet.
	learnt("DRUID", { 8921, 5176, 5487 })
	FORMS.DRUID = { 5487 }
	id = assert(Rotations.New("mine")).id
	buffed()
	target(mob())
	check(inForm(0):find("Wrath") and inForm(1) == "", "My spells never ends a form, also without a spell for it: " .. inForm(1))
	id = assert(Rotations.New("balance")).id
	check(inForm(1):find("Wrath"), "Balance does: its spells are cast from any form")

	-- A paladin's Damage: Seal of the Crusader, its Judgement, then the seal that stays. A press every 0.3 s, as the
	-- player taps; W.casts tells what went out, with the seal it was judged with.
	local lag = 0.3
	local SEAL, sealOn, leaves, told = { [20162] = "Crusader", [20375] = "Command", [21084] = "Righteousness", [20166] = "Wisdom", [20163] = "Fury" }, nil, true, {}
	-- One seal at a time, and no Judgement without one.
	local function wear(id)
		for other in pairs(SEAL) do dropAura("player", other) end
		addAura("player", id, false, true)
		sealOn = SEAL[id]
		if W.usable[20271] == "no" then W.usable[20271] = nil end
	end
	local function paladin(ids, list)
		learnt("PALADIN", ids)
		sealOn, leaves, told = nil, true, {}
		W.usable[24275], W.usable[20271] = false, "no"
		for id, name in pairs(SEAL) do
			lands[SPELLS[id][1]] = function()
				wear(id)
				told[#told + 1] = name
			end
		end
		lands.Judgement = function()
			told[#told + 1] = "J:" .. tostring(sealOn)
			local mark = sealOn == "Crusader" and 21183 or sealOn == "Wisdom" and 20186
			if mark and leaves then timers[#timers + 1] = { W.clock + lag, function() addAura("target", mark, true, true) end } end
		end
		return list and make(unpack(list)) or assert(Rotations.New("retribution")).id
	end
	local function tap(id, seconds)
		told = {}
		for _ = 1, math.floor(seconds / 0.3 + 0.5) do
			macro(secure(engine.RunAttribute, engine, "_press", id))
			advance(0.3)
		end
		return table.concat(told, " ")
	end
	local FULL = { 24275, 20162, 20375, 21084, 20271 }
	local CRUSADER, COMMAND = "/castsequence reset=target/3 Seal of the Crusader", "/castsequence reset=target/3 Seal of Command"

	id = paladin(FULL)
	check(written(Rotations.Get(id)) == "20162 keep, 20271 ready, 20375 self, 24275 ready", "Damage: Righteousness only without Command: " .. written(Rotations.Get(id)))
	wear(20375)
	target(mob())
	check(text(id) == CRUSADER, "a new target, Command still on: the Crusader's seal and no Judgement with it: " .. text(id))
	check(Rotations.LiveIcon(id) == 20162, "and its icon")
	macro(text(id))
	check(text(id) == "/cast Judgement", "right after it: its Judgement, and Command waits: " .. text(id))
	advance(1.6)
	check(text(id) == "/cast Judgement" and Rotations.LiveIcon(id) == 20271, "also once the global cooldown is over: " .. text(id))
	macro(text(id))
	check(text(id) == COMMAND, "judged: Command, before the debuff shows: " .. text(id))
	macro(text(id))
	check(table.concat(told, " ") == "Crusader J:Crusader Command", "in that order: " .. table.concat(told, " "))
	check(tap(id, 7.5) == "", "Judgement cooling, the debuff there: nothing to cast: " .. table.concat(told, " "))
	check(tap(id, 15) == "J:Command J:Command", "then Command is judged, and the Crusader's seal isn't cast again: " .. table.concat(told, " "))

	-- Another target while Judgement cools: Command stays on until it is back.
	advance(3)
	cooldown[20271] = nil
	advance(3)
	id = paladin(FULL)
	buffed()
	target(mob())
	check(tap(id, 6) == "Crusader J:Crusader Command", "a mob: " .. table.concat(told, " "))
	target(mob())
	check(text(id) == "" and tap(id, 3) == "", "a new target, Judgement cooling: Command stays on: " .. table.concat(told, " "))
	check(tap(id, 6) == "Crusader J:Crusader Command", "until Judgement is back: " .. table.concat(told, " "))
	-- The seal still on from the last target counts.
	advance(12)
	target(mob())
	macro(text(id))
	check(sealOn == "Crusader", "the seal is on")
	advance(1)
	target(mob())
	told = {}
	check(text(id) == "/cast Judgement" and tap(id, 3) == "J:Crusader Command", "still on from the last target: judged at once: " .. table.concat(told, " "))
	-- A debuff that goes away is put back once Judgement is ready.
	advance(12)
	check(text(id) == "/cast Judgement", "the debuff is there: Command is judged")
	dropAura("target", 21183)
	check(text(id) == CRUSADER, "gone: the Crusader's seal, in the same moment: " .. text(id))

	-- The moment after a target change: a light can still show the last target's debuff, so no Judgement yet.
	addAura("target", 21183, true, true)
	advance(0.5)
	W.units.target = mob()
	ns.Fire("PLAYER_TARGET_CHANGED")
	check(text(id) == "", "a new target whose debuffs aren't known yet: Judgement waits: " .. text(id))
	advance(0.5)
	check(text(id) == "/cast Judgement", "the debuff is on it: judged: " .. text(id))

	-- Another paladin's debuff, at another rank.
	id = paladin(FULL)
	wear(20375)
	target(mob({ auras = { { id = 20300, harmful = true, mine = false } } }))
	advance(0.3)
	check(tap(id, 3) == "J:Command", "another paladin's debuff: no seal of the Crusader: " .. table.concat(told, " "))

	-- Never shows: three tries, then Command stays on for as long as the target lives.
	id = paladin(FULL)
	leaves = false
	buffed()
	target(mob())
	check(tap(id, 75):find("^Crusader J:Crusader Command Crusader J:Crusader Command Crusader J:Crusader Command J:Command J:Command J:Command") and not table.concat(told, " "):find("Crusader", 100, true), "never shows: three tries, then Command: " .. table.concat(told, " "))
	target(mob())
	advance(10)
	check(text(id) == CRUSADER, "the next target gets its own tries: " .. text(id))
	id = paladin(FULL)
	leaves = false
	target(mob())
	macro("/cast Seal of the Crusader")
	advance(2)
	castEvent("UNIT_SPELLCAST_SENT", "someone", "j1", 20271)
	target(mob())
	castEvent("UNIT_SPELLCAST_SUCCEEDED", "j1", 20271)
	check(tap(id, 75):find("^Command Crusader J:Crusader Command Crusader J:Crusader Command Crusader J:Crusader Command J:Command"), "a Judgement on its way when the target changed isn't one of them: " .. table.concat(told, " "))

	-- No light possible: nothing on the player, nothing on the target.
	id = paladin({ 20162, 20375, 20271 })
	target(mob())
	check(text(id):find("^/castsequence reset=target/3 Seal of the Crusader") and not text(id):find("Judgement"), "no aura on anyone: opens with it all the same: " .. text(id))
	check(tap(id, 6) == "Crusader J:Crusader Command", "and goes on: " .. table.concat(told, " "))
	id = paladin(FULL)
	target(mob())
	check(tap(id, 9):find("^Crusader J:Crusader Command"), "with Hammer of Wrath refused above it too: " .. table.concat(told, " "))

	-- Command not learned; Judgement cooling, not learned or not paid for.
	id = paladin({ 20162, 21084, 20271 })
	buffed()
	target(mob())
	check(tap(id, 6) == "Crusader J:Crusader Righteousness", "without Command: Righteousness: " .. table.concat(told, " "))
	id = paladin(FULL)
	buffed()
	cooldown[20271] = W.clock + 8
	target(mob())
	check(tap(id, 3) == "Command", "Judgement cooling: Command at once: " .. table.concat(told, " "))
	id = paladin({ 20162, 20375 }, { { 20162, "keep" }, { 20375, "self" } })
	buffed()
	target(mob())
	check(tap(id, 6) == "Command", "Judgement not learned: Command only: " .. table.concat(told, " "))
	id = paladin(FULL)
	W.usable[20271] = false
	buffed()
	target(mob())
	check(tap(id, 6) == "Command", "no mana for Judgement: Command only: " .. table.concat(told, " "))
	-- Out of range it can still come: the seal waits for it.
	id = paladin({ 20162, 20375, 20271, 678 })
	W.near[20271] = false
	buffed()
	target(mob())
	check(tap(id, 4) == "Crusader", "Judgement out of range: the seal stays on: " .. table.concat(told, " "))
	W.near[20271] = nil
	check(tap(id, 3) == "J:Crusader Command", "in range: " .. table.concat(told, " "))

	-- In a fight, with everything the game hides hidden.
	id = paladin(FULL)
	buffed()
	fight(true)
	W.hidden, W.usable[20271] = true, SECRET
	target(mob({ guid = SECRET }))
	check(tap(id, 9) == "Crusader J:Crusader Command", "in a fight, with secret values: " .. table.concat(told, " "))
	W.hidden = nil
	fight(false)

	-- A seal from another button, over the one to be judged and instead of it.
	id = paladin(FULL)
	buffed()
	target(mob())
	macro(text(id))
	advance(1.6)
	macro("/cast Seal of Command")
	check(tap(id, 6) == "Crusader J:Crusader Command", "Command by hand over it: starts over: " .. table.concat(told, " "))
	id = paladin(FULL)
	buffed()
	target(mob())
	macro("/cast Seal of the Crusader")
	check(tap(id, 3) == "J:Crusader Command", "its seal by hand: counts: " .. table.concat(told, " "))

	-- Its seal by hand, though the debuff is there: nothing to wait for.
	id = paladin(FULL)
	buffed()
	target(mob({ auras = { { id = 21183, harmful = true, mine = true } } }))
	advance(0.3)
	macro("/cast Seal of the Crusader")
	advance(0.3)
	check(text(id) == "/cast Judgement\n" .. COMMAND, "the debuff is there: Command replaces it: " .. text(id))
	-- Without a target the seal that stays goes up.
	id = paladin(FULL)
	buffed()
	check(text(id) == COMMAND, "no target: Command: " .. text(id))
	-- Judged from another button: the seal is cast for it all the same.
	id = paladin(FULL, { { 20162, "keep" }, { 20375, "self" } })
	buffed()
	target(mob())
	check(tap(id, 3) == "Crusader", "Judgement not on the list: the seal waits for it: " .. table.concat(told, " "))
	macro("/cast Judgement")
	check(tap(id, 6) == "Command", "judged by hand: Command: " .. table.concat(told, " "))

	-- What counts as a try: a Judgement of that seal which left nothing.
	id = paladin(FULL)
	buffed()
	target(mob())
	for i = 1, 4 do
		check(tap(id, 6) == "Crusader J:Crusader Command", "the debuff dropped, time " .. i .. ": " .. table.concat(told, " "))
		advance(4.5)
		dropAura("target", 21183)
	end
	id = paladin(FULL)
	W.usable[20162] = false
	buffed()
	target(mob())
	check(tap(id, 33) == "Command J:Command J:Command J:Command J:Command", "no mana for the seal: Command is judged: " .. table.concat(told, " "))
	W.usable[20162] = nil
	advance(12)
	check(text(id) == CRUSADER, "enough again: the seal: " .. text(id))
	id = paladin(FULL)
	cooldown[20271] = W.clock + 10
	buffed()
	target(mob())
	for _ = 1, 3 do
		macro("/cast Seal of the Crusader")
		advance(1.6)
		macro("/cast Seal of Command")
		advance(1.6)
	end
	advance(2.5)
	check(text(id) == CRUSADER, "its seal cast three times and never judged: no tries: " .. text(id))

	-- Judgement back this moment, the seal's step not open yet: a gate can be a moment late.
	id = paladin(FULL)
	wear(20375)
	target(mob())
	cooldown[20271] = W.clock + 5
	advance(0.5)
	cooldown[20271] = W.clock + 0.1
	local enemy = W.units.target
	for _ = 1, 10 do
		if Rotations.LiveIcon(id) == 20162 then break end
		advance(0.05)
	end
	enemy.enemy = false
	check(text(id) == "", "Judgement waits a moment too: " .. text(id))
	enemy.enemy = true
	-- A seal the game refuses doesn't keep Judgement back for good.
	id = paladin(FULL)
	wear(20375)
	W.refuse = "Seal of the Crusader"
	target(mob())
	check(tap(id, 6) == "J:Command", "the seal refused: Command is judged: " .. table.concat(told, " "))
	W.refuse = nil

	-- Two such seals: the upper one, as long as its second condition holds.
	id = paladin({ 20162, 20166, 20375, 20271 }, { { 20162, "keep", "boss" }, { 20166, "keep" }, { 20375, "self" }, { 20271, "ready" } })
	buffed()
	target(mob())
	check(tap(id, 15) == "Wisdom J:Wisdom Command J:Command", "no boss: the second seal: " .. table.concat(told, " "))
	advance(12)
	target(mob({ class = "worldboss" }))
	check(tap(id, 15) == "Crusader J:Crusader Command J:Command", "a boss: the first one only: " .. table.concat(told, " "))

	advance(12)
	id = paladin({ 20162, 20166, 20375, 20271 }, { { 20162, "keep", "group" }, { 20166, "keep" }, { 20375, "self" }, { 20271, "ready" } })
	buffed()
	target(mob())
	check(tap(id, 15) == "Wisdom J:Wisdom Command J:Command", "alone: the seal for a group doesn't hold up the second: " .. table.concat(told, " "))

	-- The icons: Judgement follows its seal, and while everything cools the spell that is ready first is shown.
	local function pair(rotation) return tostring(Rotations.LiveIcon(rotation)) .. " " .. tostring(Rotations.AfterIcon(rotation)) end
	local DAMAGE = { { 20162, "keep" }, { 20271, "ready" }, { 20375, "self" }, { 678, "ready" }, { 879, "ready" } }
	local function cooled(list)
		cooldown = {}
		local made = paladin({ 20162, 20375, 20271, 678, 879 }, list or DAMAGE)
		buffed()
		target(mob())
		return made
	end
	id = cooled()
	check(pair(id) == "20162 20271", "seal due: its Judgement in the small icon: " .. pair(id))
	W.near[20271] = false
	advance(0.7)
	check(pair(id) == "20162 678", "seal due, Judgement out of range: a press skips it then: " .. pair(id))
	W.near = {}
	id = cooled({ { 20162, "keep" }, { 20271, "ready", "boss" }, { 678, "ready" } })
	check(pair(id) == "20162 678", "seal due, Judgement for bosses only: the next one down: " .. pair(id))
	id = cooled()
	tap(id, 6)
	check(pair(id) == "20271 678", "all cooling, the debuff on: Judgement first, then Holy Strike, never the Crusader: " .. pair(id) .. ", " .. table.concat(told, " "))
	-- The debuff gone while Judgement cools: a press then casts the seal.
	dropAura("target", 21183)
	advance(0.5)
	check(pair(id) == "20162 20271", "Judgement ready first, no debuff: its seal, with Judgement after it: " .. pair(id))
	W.usable[20162] = false
	advance(0.3)
	check(pair(id) == "20271 678", "no mana for that seal: Judgement itself: " .. pair(id))
	W.usable[20162] = nil
	advance(6)
	check(pair(id) == "20162 20271" and text(id):find("Seal of the Crusader", 1, true), "and that is what the press casts: " .. pair(id) .. ", " .. text(id))
	id = cooled({ { 20271, "ready" }, { 20162, "keep" }, { 20375, "self" }, { 678, "ready" } })
	tap(id, 6)
	dropAura("target", 21183)
	advance(0.5)
	check(pair(id) == "20271 678", "Judgement above the seal: Judgement: " .. pair(id))
	id = cooled()
	leaves = false
	tap(id, 37.5)
	leaves = true
	check(pair(id):find("20271") and not pair(id):find("20162"), "three Judgements that left nothing: no seal any more: " .. pair(id))
	-- The debuff shows 0.6 s after its Judgement: the seal doesn't come back in between, on the icon or by a press.
	local resisted = false
	local function judgedOnce(what, list, early)
		id = cooled(list)
		leaves = not resisted
		macro(text(id))
		advance(1.6)
		-- It uses up the seal, which can be gone before the game says that Judgement went out.
		if early then
			dropAura("player", 20162)
			advance(0.25)
		end
		macro("/cast Judgement")
		dropAura("player", 20162)
		W.usable[20271] = "no"
		told = {}
		for _ = 1, early and 5 or 9 do
			check(Rotations.LiveIcon(id) ~= 20162, what .. ": the seal's icon stays away: " .. pair(id))
			macro(secure(engine.RunAttribute, engine, "_press", id))
			advance(0.1)
		end
		check(not table.concat(told, " "):find("Crusader"), what .. ": and no press casts it: " .. table.concat(told, " "))
	end
	lag = 0.6
	judgedOnce("late debuff", DAMAGE)
	judgedOnce("late debuff, seal gone first", { { 20162, "keep" }, { 20271, "ready" } }, true)
	judgedOnce("late debuff, nothing else due", { { 20162, "keep" }, { 20271, "ready" } })
	advance(1)
	check(pair(id) == "20271 20271", "late debuff: it is there, Judgement alone is left: " .. pair(id))
	lag = 0.3
	-- Resisted: from a second on the seal is due again.
	resisted = true
	judgedOnce("resisted", { { 20162, "keep" }, { 20271, "ready" } })
	advance(0.6)
	check(pair(id) == "20162 20271", "resisted: the seal again after a second: " .. pair(id))
	cooldown[20271] = nil
	advance(10)
	check(tap(id, 3) == "Crusader J:Crusader", "resisted: and Judgement is tried again: " .. table.concat(told, " "))
	-- A new target owes nothing to the last one's Judgement.
	judgedOnce("resisted, then a new target", { { 20162, "keep" }, { 20271, "ready" } }, true)
	target(mob())
	advance(0.3)
	check(Rotations.LiveIcon(id) == 20162, "a new target: its own seal at once: " .. pair(id))
	leaves = true

	-- A whole fight: with two spells left to cast, the small icon always has one.
	id = paladin({ 20162, 20375, 20271, 26573, 678 }, { { 20162, "keep" }, { 20375, "self" }, { 20271, "ready" }, { 26573, "many:2" }, { 678, "ready" } })
	cooldown = {}
	buffed()
	target(mob())
	fight(true)
	lag = 0.6
	local bare = {}
	for i = 1, 400 do
		-- Taps, then a pause, by turns.
		if i % 3 == 0 and i % 100 < 70 then macro(secure(engine.RunAttribute, engine, "_press", id)) end
		advance(0.1)
		local first, second = Rotations.LiveIcon(id), Rotations.AfterIcon(id)
		if not second or second == first then bare[#bare + 1] = ("%.1f: %s"):format(i / 10, pair(id)) end
	end
	check(#bare == 0, "a fight: the small icon never goes away: " .. table.concat(bare, ", "))
	check(table.concat(told, " "):find("Crusader J:Crusader Command", 1, true) and count("Holy Strike") > 1, "a fight: all of it was cast: " .. table.concat(told, " "))
	fight(false)
	lag = 0.3

	-- Judgement back before the due spell is through, no debuff: the small icon is the seal too.
	id = cooled()
	macro("/cast Seal of the Crusader")
	macro("/cast Judgement")
	advance(1.6)
	macro("/cast Seal of Command")
	advance(7.4)
	check(pair(id) == "678 20271", "Holy Strike due, Judgement nearly back: " .. pair(id))
	dropAura("target", 21183)
	advance(0.45)
	check(pair(id) == "678 20162", "and without the debuff its seal: " .. pair(id))
	-- Judgement has no global cooldown: it is shown when it can be cast, not when the global cooldown would let it. It
	-- starts none either.
	id = cooled({ { 20271, "ready" }, { 678, "ready" }, { 879, "ready" } })
	macro("/cast Seal of Command")
	advance(1.6)
	macro("/cast Judgement")
	check(Rotations.LiveIcon(id) == 678 and not Rotations.LiveWaiting(id), "no global cooldown: Holy Strike is due right after Judgement")
	advance(9)
	cooldown[678], cooldown[879] = nil, nil
	macro("/cast Holy Strike")
	check(Rotations.LiveIcon(id) == 879, "no global cooldown: Judgement back in a second isn't shown yet: " .. pair(id))
	advance(1.35)
	check(Rotations.LiveIcon(id) == 20271 and not Rotations.LiveWaiting(id), "no global cooldown: and within it, once it is back: " .. pair(id))
	id = cooled({ { 678, "ready" }, { 879, "ready" }, { 20271, "ready" } })
	macro("/cast Seal of Command")
	advance(1.6)
	macro("/cast Holy Strike")
	advance(SPELLS[678][3] - 1)
	macro("/cast Judgement")
	check(Rotations.LiveIcon(id) == 879, "no global cooldown: Judgement starts none, so Holy Strike isn't back in time: " .. pair(id))
	-- The seal, then what the small icon said.
	id = cooled()
	local said = Rotations.AfterIcon(id)
	macro("/cast Seal of the Crusader")
	advance(0.5)
	check(Rotations.LiveIcon(id) == said and said == 20271, "small icon: Judgement comes after its seal: " .. pair(id))
	-- Without any seal on, Judgement isn't usable; that seal still comes first.
	id = cooled({ { 20162, "keep" }, { 20271, "ready" }, { 879, "ready" } })
	tap(id, 6)
	dropAura("target", 21183)
	dropAura("player", 20162)
	W.usable[20271] = "no"
	advance(0.5)
	check(pair(id) == "20162 20271", "no seal on at all: the seal: " .. pair(id))
	W.usable[20271] = false
	advance(0.5)
	check(pair(id) == "879 879", "too little mana for Judgement: the next one that is ready: " .. pair(id))
	W.usable[20271] = nil

	-- Exorcism is for demons and undead: on anything else it is closed before a press, unless the game keeps the kind secret.
	function UnitCreatureType(unit) return "Wildtier", W.units[unit] and W.units[unit].kind end
	id = cooled({ { 879, "ready" }, { 678, "ready" } })
	check(text(id):find("^/cast Exorcism"), "kind not told: Exorcism is pressed: " .. text(id))
	for kind, open in pairs({ [1] = false, [3] = true, [6] = true, [7] = false, [10] = false }) do
		target(mob({ kind = kind }))
		check((text(id):find("Exorcism") ~= nil) == open and Rotations.LiveIcon(id) == (open and 879 or 678), "kind " .. kind .. ": " .. text(id))
		check(open or Rotations.AfterIcon(id) ~= 879, "kind " .. kind .. ": nor in the small icon")
	end
	target(mob({ kind = 1 }))
	target(mob({ kind = 6 }))
	check(text(id):find("^/cast Exorcism"), "a beast, then an undead: open again: " .. text(id))
	target(mob({ kind = 1 }))
	W.units.target.enemy = false
	advance(0.3)
	check(text(id):find("Exorcism"), "not an enemy: its kind closes nothing")
	-- Secret: the press, then the game's word on it.
	target(mob({ kind = SECRET }))
	check(text(id):find("^/cast Exorcism"), "a secret kind: pressed as before: " .. text(id))
	W.says = SPELL_FAILED_BAD_TARGETS
	macro(secure(engine.RunAttribute, engine, "_press", id))
	W.says = nil
	advance(0.3)
	check(not text(id):find("Exorcism") and Rotations.LiveIcon(id) == 678, "a secret kind: out after the message: " .. text(id))
	-- A rune makes it another spell of the same name, for any target.
	C_Spell.GetOverrideSpell = function(spell) return spell == 879 and 415068 or spell end
	id = cooled({ { 879, "ready" }, { 678, "ready" } })
	target(mob({ kind = 1 }))
	check(text(id):find("^/cast Exorcism"), "the rune's Exorcism: on a beast too: " .. text(id))
	C_Spell.GetOverrideSpell, UnitCreatureType = nil, nil

	-- The same seals without "keep" are as they were, next to a rotation that has it.
	id = paladin(FULL)
	local plainSeals = make({ 20375, "self" }, { 20271, "ready" })
	buffed()
	target(mob())
	wear(21084)
	advance(0.15)
	check(text(plainSeals) == COMMAND .. "\n/cast Judgement", "another rotation: its seal and Judgement in one press, as before: " .. text(plainSeals))
	macro(text(id))
	check(text(id) == "/cast Judgement", "each rotation waits by its own list: " .. text(id))
	check(text(plainSeals) == COMMAND .. "\n/cast Judgement", "and nothing waits for the other's seal: " .. text(plainSeals))
	check(Rotations.IsJudged({ id = 20166 }) and not Rotations.IsJudged({ id = 20375 }), "which seals")
	local function offers(spell)
		for _, choice in ipairs(Rotations.Conditions({ id = spell, when = "self" })) do if choice.value == "keep" then return true end end
	end
	check(offers(20162) and not offers(20375), "Keep on target is offered for a seal to be judged only")

	-- A fight with every ready-made list, for a character who knows all of it: a press every 0.3 s from out of combat, which
	-- starts half a second after the first cast lands. Effects land and run out, combo points come and go. The reactive
	-- spells stay dark. Swings are counted apart, and so is Shield Block: off the global cooldown, its place is the clock's.
	local REACTIVE = { 5308, 7384, 6572, 1495, 19306, 14251, 24275 }
	local BUILDS = { [1752] = 1, [399956] = 2, [16511] = 1, [1329549] = 1, [703] = 1, [14278] = 1, [1822] = 1, [1082] = 1 }
	local FINISHES = { [2098] = 0, [5171] = 20, [1943] = 10, [1316709] = 0, [1079] = 12, [22568] = 0 }
	local CHANNELS = { [10] = 8, [5740] = 8, [16914] = 10, [5143] = 3, [15407] = 3, [402174] = 2, [1316697] = 6 }
	FORMS.DRUID = { 5487, 768 }
	local running, walked, blocks = {}, {}, 0
	local function walk(class, key, near, casts, setup)
		local ids, list = {}, nil
		for _, one in ipairs(Lists.READY[class]) do if one.key == key then list = one end end
		for _, step in ipairs(list.steps) do ids[#ids + 1] = step[1] end
		ids[#ids + 1] = list.spell
		if class == "DRUID" then ids[#ids + 1], ids[#ids + 2] = 5487, 768 end
		learnt(class, ids)
		for _, spell in ipairs(REACTIVE) do W.usable[spell] = "no" end
		W.usable[17962], W.usable[20271] = "no", "no"
		W.power[1], W.form = 100, key == "bear" and 1 or key == "cat" and 2 or 0
		local id = assert(Rotations.New(key)).id
		local went, swings, started = {}, 0, false
		blocks = 0
		local function ends(unit, spell, seconds)
			local aura = {}
			running[unit .. spell] = aura
			timers[#timers + 1] = { W.clock + seconds, function() if running[unit .. spell] == aura then dropAura(unit, spell) end end }
		end
		lands = setmetatable({}, { __index = function(_, name) return function(spell)
			if SWING[name] then swings = swings + 1 return end
			if spell == 2565 then blocks = blocks + 1 return end
			went[#went + 1] = name
			if not started and not DATA[spell][4] and spell ~= 1130 then
				started = true
				timers[#timers + 1] = { W.clock + 0.5, function() W.combat = true end }
			end
			for _, together in ipairs(Lists.ONE_COOLDOWN) do
				local mine = false
				for _, other in ipairs(together) do mine = mine or other == spell end
				for _, other in ipairs(mine and together or {}) do cooldown[other] = cooldown[spell] end
			end
			W.usable[703] = "no"
			if BUILDS[spell] then W.power[4] = math.min((W.power[4] or 0) + BUILDS[spell], 5) end
			if FINISHES[spell] then W.power[4] = 0 end
			if CHANNELS[spell] then
				W.channel = true
				timers[#timers + 1] = { W.clock + CHANNELS[spell], function() W.channel = false end }
			end
			if SEAL[spell] then wear(spell)
			elseif spell == 20271 and sealOn == "Crusader" then addAura("target", 21183, true, true)
			elseif spell == 17962 then
				dropAura("target", 348)
				W.usable[17962] = "no"
			elseif DATA[spell][4] then
				addAura("player", spell, false, true)
				ends("player", spell, FINISHES[spell] or 60)
			else
				addAura("target", spell, true, true)
				ends("target", spell, FINISHES[spell] or Lists.DOTS[spell] or 30)
				if spell == 348 then W.usable[17962] = nil end
			end
		end end })
		buffed()
		for n = 1, near do W.units["nameplate" .. n] = mob() end
		target(W.units.nameplate1)
		advance(0.5)
		W.clock = math.ceil(W.clock)
		lastDrive = W.clock
		if setup then setup() end
		for _ = 1, 400 do
			if #went >= casts then break end
			macro(secure(engine.RunAttribute, engine, "_press", id))
			advance(0.3)
		end
		W.channel = false
		return table.concat(went, ", ", 1, math.min(casts, #went)), swings, id
	end
	-- { class, key, the first seven casts at one enemy, the first six among four where the list looks at groups }
	for _, want in ipairs({
		{ "WARRIOR", "arms", "Battle Shout, Rend, Mortal Strike, Slam, Mortal Strike, Rend, Mortal Strike", "Battle Shout, Rend, Sweeping Strikes, Mortal Strike, Whirlwind, Slam", true },
		{ "WARRIOR", "fury", "Battle Shout, Bloodthirst, Whirlwind, Bloodthirst, Whirlwind, Bloodthirst, Bloodthirst", "Battle Shout, Bloodthirst, Whirlwind, Bloodthirst, Whirlwind, Bloodthirst", true },
		{ "WARRIOR", "warriortank", "Battle Shout, Shield Slam, Sunder Armor, Sunder Armor, Sunder Armor, Sunder Armor, Shield Slam", "Battle Shout, Thunder Clap, Shield Slam, Demoralizing Shout, Sunder Armor, Sunder Armor", true },
		{ "PALADIN", "retribution", "Seal of the Crusader, Judgement, Seal of Command, Holy Strike, Holy Shock, Exorcism, Judgement", "Seal of the Crusader, Judgement, Seal of Command, Holy Strike, Consecration, Holy Shock" },
		{ "PALADIN", "paladintank", "Righteous Fury, Seal of Fury, Holy Shield, Holy Shock, Judgement, Holy Strike, Consecration", "Righteous Fury, Seal of Fury, Holy Shield, Consecration, Holy Shock, Judgement" },
		{ "HUNTER", "ranged", "Hunter's Mark, Sniper Shot, Serpent Sting, Summon Hawk, Chimera Shot, Aimed Shot, Summon Hawk", "Hunter's Mark, Sniper Shot, Multi-Shot, Serpent Sting, Summon Hawk, Chimera Shot" },
		{ "HUNTER", "melee", "Hunter's Mark, Aimed Shot, Summon Hawk, Strider Kick, Summon Hawk, Summon Hawk, Strider Kick", nil, true },
		{ "ROGUE", "assassination", "Garrote, Slice and Dice, Shank, Mutilate, Mutilate, Eviscerate, Mutilate" },
		{ "ROGUE", "slice", "Garrote, Slice and Dice, Shank, Sinister Strike, Sinister Strike, Sinister Strike, Sinister Strike" },
		{ "ROGUE", "rupture", "Garrote, Slice and Dice, Ghostly Strike, Shank, Hemorrhage, Rupture, Hemorrhage" },
		{ "PRIEST", "shadow", "Mind Blast, Vampiric Touch, Shadow Word: Pain, Devouring Plague, Void Plague, Shadow Word: Death, Mind Flay" },
		{ "PRIEST", "smite", "Holy Fire, Shadow Word: Pain, Penance, Mind Blast, Holy Fire, Smite, Smite" },
		{ "SHAMAN", "enhancement", "Flame Shock, Stormstrike, Lava Lash, Fire Nova, Earth Shock, Lava Lash, Stormstrike", "Fire Nova, Flame Shock, Stormstrike, Lava Lash, Earth Shock, Fire Nova" },
		{ "SHAMAN", "elemental", "Lightning Bolt, Flame Shock, Lava Burst, Lightning Bolt, Lightning Bolt, Lightning Bolt, Lightning Bolt", "Lightning Bolt, Flame Shock, Fire Nova, Chain Lightning, Lava Burst, Lightning Bolt" },
		{ "DRUID", "cat", "Faerie Fire, Rake, Claw, Claw, Claw, Claw, Rip" },
		{ "DRUID", "bear", "Faerie Fire, Primal Bite, Demoralizing Roar, Lacerate, Lacerate, Lacerate, Primal Bite", "Faerie Fire, Primal Bite, Demoralizing Roar, Swipe, Swipe, Swipe", true },
		{ "DRUID", "balance", "Wrath, Moonfire, Insect Swarm, Wrath, Wrath, Wrath, Moonfire", "Wrath, Moonfire, Insect Swarm, Hurricane, Moonfire, Insect Swarm" },
		{ "WARLOCK", "affliction", "Shadow Bolt, Bane of Agony, Corruption, Siphon Life, Unstable Affliction, Immolate, Wrack" },
		{ "WARLOCK", "demonology", "Soul Fire, Bane of Agony, Corruption, Immolate, Shadow Bolt, Shadow Bolt, Shadow Bolt" },
		{ "WARLOCK", "destruction", "Incinerate, Bane of Agony, Immolate, Corruption, Conflagrate, Immolate, Incinerate" },
		{ "WARLOCK", "enemies", "Corruption, Shadow Bolt, Shadow Bolt, Shadow Bolt, Shadow Bolt, Shadow Bolt, Corruption", "Rain of Fire, Rain of Fire, Rain of Fire, Rain of Fire, Rain of Fire, Rain of Fire" },
		{ "MAGE", "arcane", "Pyroblast, Fire Blast, Arcane Wrath, Arcane Blast, Arcane Blast, Fire Blast, Arcane Blast" },
		{ "MAGE", "fire", "Pyroblast, Living Bomb, Fire Blast, Frostfire Bolt, Frostfire Bolt, Living Bomb, Fire Blast" },
		{ "MAGE", "frost", "Frostbolt, Ice Barrier, Frostbolt, Frostbolt, Frostbolt, Frostbolt, Frostbolt", "Frostbolt, Ice Barrier, Blizzard, Blizzard, Blizzard, Blizzard" },
		{ "MAGE", "enemies", "Fireball, Fireball, Fireball, Fireball, Fireball, Fireball, Fireball", "Flamestrike, Blizzard, Flamestrike, Blizzard, Flamestrike, Blizzard" },
	}) do
		local class, key, single, group, swinging = unpack(want, 1, 5)
		for near, casts in pairs({ [1] = single, [4] = group }) do
			local _, commas = casts:gsub(",", "")
			local out, swings = walk(class, key, near, commas + 1)
			check(out == casts, class .. " " .. key .. ", " .. near .. " near: " .. out)
			check((swings > 0) == (swinging == true), class .. " " .. key .. ", " .. near .. " near, swings: " .. swings)
			check(key ~= "warriortank" or blocks > 1, "Shield Block goes out between the others: " .. blocks)
		end
		for _, list in ipairs(Lists.READY[class]) do walked[list] = walked[list] or list.key == key end
	end
	for class, lists in pairs(Lists.READY) do
		for _, list in ipairs(lists) do check(walked[list], class .. " " .. list.key .. " has its walk") end
		table.insert(lists, { key = "mine", steps = Lists.MINE[class] })
		for _, list in ipairs(lists) do
			for _, step in ipairs(list.steps) do
				local known = Lists.DOTS[step[1]] ~= nil or step[1] == 20162
				for _, ids in ipairs(Lists.SHARED) do for _, id in ipairs(ids) do known = known or id == step[1] end end
				check(step[2] ~= "keep" or known, class .. " " .. list.key .. ": how long " .. DATA[step[1]][1] .. " lasts")
			end
		end
		lists[#lists] = nil
	end

	-- Reactive spells, and spells that a buff lights up.
	local function lit(class, key, prepare)
		local _, _, id = walk(class, key, 1, 4, prepare)
		W.combat = true
		advance(6)
		if gcdEnd > W.clock then advance(1.6) end
		return id
	end
	for _, one in ipairs({
		{ "WARRIOR", "arms", 7384 }, { "WARRIOR", "arms", 5308 }, { "WARRIOR", "fury", 5308 }, { "WARRIOR", "warriortank", 6572 }, { "PALADIN", "retribution", 24275 },
		{ "HUNTER", "melee", 1495 }, { "HUNTER", "melee", 19306 }, { "ROGUE", "slice", 14251 },
	}) do
		local id = lit(one[1], one[2])
		check(not text(id):find(DATA[one[3]][1], 1, true), one[2] .. ": no " .. DATA[one[3]][1] .. " while the game doesn't light it up")
		W.usable[one[3]] = nil
		advance(0.15)
		check(text(id):find(DATA[one[3]][1], 1, true), one[2] .. ": " .. DATA[one[3]][1] .. " as soon as it does: " .. text(id))
	end
	for _, one in ipairs({
		{ "WARLOCK", "affliction", 17941, "Shadow Bolt" }, { "WARLOCK", "destruction", 17941, "Shadow Bolt" }, { "WARLOCK", "demonology", 440873, "Soul Fire" }, { "MAGE", "arcane", 400589, "Arcane Missiles" },
		{ "MAGE", "fire", 400589, "Arcane Missiles" }, { "MAGE", "frost", 400589, "Arcane Missiles" }, { "MAGE", "frost", 400669, "Ice Lance" }, { "DRUID", "balance", 408255, "Starfire" },
	}) do
		local id = lit(one[1], one[2])
		cooldown = {}
		advance(65)
		check(not text(id):find("/cast " .. one[4], 1, true), one[2] .. ": no " .. one[4] .. " without its buff: " .. text(id))
		addAura("player", one[3], false, true)
		check(text(id):find("/cast " .. one[4], 1, true), one[2] .. ": " .. one[4] .. " with " .. DATA[one[3]][1] .. ": " .. text(id))
	end

	-- To start a fight: once, before it has started.
	learnt("MAGE", { 11366, 133, 2136 })
	buffed()
	target(mob())
	id = make({ 11366, "pull" }, { 133, "ready" })
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "a pull goes first: " .. text(id))
	macro(again(id))
	advance(1)
	check(castEnd and text(id) == "/cast Fireball", "not a second time during its cast: " .. text(id))
	advance(5.1)
	check(count("Pyroblast") == 1 and text(id) == "/cast Fireball", "the bolt flies, no fight yet: on to the next step: " .. text(id))
	advance(5)
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "nothing came of it: free again: " .. text(id))
	W.combat = true
	check(text(id) == "/cast Fireball", "a fight that starts this moment, before the addon hears of it: " .. text(id))
	advance(20)
	check(text(id) == "/cast Fireball", "not for the rest of the fight: " .. text(id))
	fight(false)
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "the next fight: " .. text(id))
	macro(again(id))
	advance(2)
	fight(true)
	advance(5)
	fight(false)
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "a fight has ended: the pull is free: " .. text(id))
	local function values(choices)
		local out = {}
		for _, choice in ipairs(choices) do out[choice.value] = true end
		return out
	end
	check(values(Rotations.Conditions({ id = 11366, when = "ready" })).pull and values(Rotations.Conditions({ id = 2136, when = "ready" })).pull, "offered for every harmful spell")
	check(not values(Rotations.AlsoConditions({ id = 11366, when = "ready" })).pull and not values(Rotations.AlsoConditions({ id = 11366, when = "ready" })).quick, "a first condition only")

	-- When nearly instant: under a third of the longest cast time seen.
	local slow = SPELLS[11366][2]
	learnt("MAGE", { 11366, 133, 2136 })
	id = make({ 11366, "quick" }, { 133, "ready" })
	buffed()
	target(mob())
	fight(true)
	check(text(id) == "/cast Fireball", "its normal cast time: not due: " .. text(id))
	for _, one in ipairs({ { 0, true }, { 0.3, true }, { 0.31, false }, { 0.6, false } }) do
		SPELLS[11366][2] = slow * one[1]
		advance(0.15)
		check((text(id):find("Pyroblast", 1, true) ~= nil) == one[2], "a cast time of " .. one[1] .. " times the normal one: " .. text(id))
	end
	SPELLS[11366][2] = slow * 0.2
	W.untimed = true
	advance(0.15)
	check(text(id) == "/cast Fireball", "the game keeps the cast time to itself: not due: " .. text(id))
	W.untimed = nil
	advance(0.15)
	macro(again(id))
	advance(0.15)
	check(castEnd and castEnd[2] == 11366 and text(id) == "/cast Fireball", "not again while it is being cast: " .. text(id))
	advance(3)
	check(text(id):find("Pyroblast", 1, true), "still nearly instant after it: " .. text(id))
	SPELLS[11366][2] = slow
	advance(0.15)
	check(text(id) == "/cast Fireball", "the buff is gone: " .. text(id))
	fight(false)
	check(values(Rotations.Conditions({ id = 11366, when = "ready" })).quick and not values(Rotations.Conditions({ id = 2136, when = "ready" })).quick, "offered for a spell with a cast time only")
	-- Never seen without the buff: the normal time is what comes later.
	SPELLS[529] = { "Lightning Bolt", 0 }
	learnt("SHAMAN", { 529, 8042 })
	id = make({ 529, "quick" }, { 8042, "ready" })
	buffed()
	target(mob())
	check(text(id) == "/cast Earth Shock", "its normal time isn't known yet: " .. text(id))
	SPELLS[529][2] = 1.5
	advance(0.3)
	check(text(id) == "/cast Earth Shock", "its normal time: " .. text(id))
	SPELLS[529][2] = 0
	advance(0.15)
	check(text(id) == "/cast Lightning Bolt\n/cast Earth Shock", "instant by a buff: " .. text(id))
	SPELLS[529] = nil

	-- Steps of one spell go by their own conditions.
	learnt("MAGE", { 11366, 133 })
	id = make({ 11366, "pull" }, { 11366, "quick" }, { 133, "ready" })
	buffed()
	target(mob())
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "to start a fight: " .. text(id))
	fight(true)
	check(text(id) == "/cast Fireball", "in the fight: neither: " .. text(id))
	SPELLS[11366][2] = 0
	advance(0.15)
	check(text(id) == "/cast Pyroblast\n/cast Fireball", "in the fight, instant: " .. text(id))
	SPELLS[11366][2] = slow
	learnt("WARLOCK", { 686, 172 })
	id = make({ 686, "pull" }, { 686, "proc:17941" }, { 172, "keep" }, { 686, "ready" })
	buffed()
	target(mob())
	local CORRUPT = "/castsequence reset=target/5 Corruption\n/cast Shadow Bolt"
	check(text(id) == "/cast Shadow Bolt\n" .. CORRUPT, "Shadow Bolt to start: " .. text(id))
	fight(true)
	check(text(id) == CORRUPT, "in the fight: last: " .. text(id))
	addAura("player", 17941, false, true)
	check(text(id) == "/cast Shadow Bolt\n" .. CORRUPT, "with its buff: first: " .. text(id))

	-- Two spells to start a fight, each on its own.
	learnt("MAGE", { 11366, 133, 2136, 400640 })
	id = make({ 11366, "pull" }, { 133, "pull" })
	buffed()
	target(mob())
	macro(again(id))
	advance(6.2)
	check(text(id) == "/cast Fireball", "the first one cast, the second still due: " .. text(id))
	-- Fire Blast and Ice Lance share a cooldown.
	id = make({ 2136, "ready" }, { 400640, "ready" })
	macro("/cast Fire Blast")
	cooldown[400640] = cooldown[2136]
	advance(2)
	check(text(id) == "", "Fire Blast cast: Ice Lance cools down too: " .. text(id))

	-- Rage by what a spell costs, when the game keeps the amount to itself.
	for _, one in ipairs({ { "WARRIOR", { 78, 845 }, 845, 78, "Heroic Strike" }, { "DRUID", { 5487, 407995, 6807 }, 407995, 6807, "Maul" } }) do
		learnt(one[1], one[2])
		W.form = 1
		id = make({ one[4], "rage" })
		W.power[1] = SECRET
		buffed()
		target(mob())
		check(text(id) == "/cast " .. one[5], one[1] .. ": enough rage: " .. text(id))
		W.usable[one[3]] = false
		advance(0.15)
		check(text(id) == "", one[1] .. ": too little: " .. text(id))
		W.usable[one[3]] = "no"
		advance(0.15)
		check(text(id) == "/cast " .. one[5], one[1] .. ": dark for another reason than rage: " .. text(id))
	end

	-- A rogue's second builder leaves the energy to the first.
	learnt("ROGUE", { 399956, 1752 })
	id = make({ 399956, "ready" }, { 1752, "ready" })
	buffed()
	target(mob())
	W.usable[399956] = false
	advance(0.15)
	check(text(id) == "/cast Sinister Strike", "Mutilate never cast, as without daggers: " .. text(id))
	W.usable[399956] = nil
	advance(0.15)
	check(text(id) == "/cast Mutilate", "enough energy: " .. text(id))
	macro(again(id))
	W.usable[399956] = false
	advance(2)
	check(text(id) == "", "too little for Mutilate: nothing: " .. text(id))
	W.usable[399956] = "no"
	advance(0.15)
	check(text(id) == "/cast Sinister Strike", "not usable for another reason: " .. text(id))

	-- Mana doesn't come back that fast: the cheaper spell goes on.
	learnt("WARLOCK", { 686, 5782 })
	id = make({ 686, "ready" }, { 5782, "ready" })
	buffed()
	target(mob())
	macro(again(id))
	advance(3)
	W.usable[686] = false
	advance(0.15)
	check(text(id) == "/cast Fear", "a warlock without the mana for the first: the second: " .. text(id))

	-- Garrote from the front: the game refuses it, and the list goes on.
	learnt("ROGUE", { 703, 1752 })
	id = make({ 703, "keep" }, { 1752, "ready" })
	buffed()
	target(mob())
	W.refuse = "Garrote"
	for _ = 1, 8 do
		macro(secure(engine.RunAttribute, engine, "_press", id))
		advance(0.3)
	end
	check(count("Sinister Strike") > 0, "Garrote refused: the next step")
	W.refuse = nil
	for class in pairs(CLASSES) do BOOKS[class] = booksWere[class] end
	for spell, was in pairs(spellsWere) do SPELLS[spell] = was or nil end
	become("WARLOCK")
end

-- The next spell changes for a reason the player can see, and the log gives it.
do
	local function press(id, seconds)
		for _ = 1, math.floor(seconds / 0.2 + 0.5) do
			macro(secure(engine.RunAttribute, engine, "_press", id))
			advance(0.2)
		end
	end
	local ALL = "/cast Conflagrate\n/castsequence reset=target/3 Corruption\n" .. BOLT

	-- A refusal goes by the game's reason, in any language.
	for _, one in ipairs({
		{ SPELL_FAILED_UNIT_NOT_INFRONT, "not facing" }, { ERR_BADATTACKFACING, "not facing" }, { SPELL_FAILED_LINE_OF_SIGHT, "no line of sight" }, { SPELL_FAILED_STUNNED, "stunned" },
		{ SPELL_FAILED_SILENCED, "silenced" }, { "Das geht nicht (verwirrt)!", "can't act" }, { SPELL_FAILED_MOVING, "moving" },
	}) do
		for _, first in ipairs({ true, false }) do
			become("WARLOCK")
			local id = make({ 17962 }, { 172, "keep" }, { 686 })
			buffed()
			target(mob())
			wipeLog()
			W.says, W.saysFirst = one[1], first
			for _ = 1, 15 do
				press(id, 0.2)
				check(Rotations.LiveIcon(id) == 17962, one[2] .. ": the icon stays: " .. tostring(Rotations.LiveIcon(id)))
			end
			check(not logged("benched 2 s") and logged("press failed: " .. one[2] .. ", nothing benched"), one[2] .. ": nothing benched, and the log says so")
			W.says = nil
			advance(0.5)
			macro(again(id))
			check(count("Conflagrate") == 1, one[2] .. " no more: the first spell again")
		end
	end
	-- Unable to act, for longer than the presses that would give the next spell a turn: the first one goes first after it.
	-- Silenced, another spell may still go out, so the turns go on.
	for text, walks in pairs({ [SPELL_FAILED_STUNNED] = false, [SPELL_FAILED_UNIT_NOT_INFRONT] = false, [SPELL_FAILED_SILENCED] = true }) do
		become("WARLOCK")
		local id = make({ 17962 }, { 172, "keep" }, { 686 })
		buffed()
		target(mob())
		W.says = text
		local other = false
		for _ = 1, engine.attrs["ps-most"] * 2 do
			local out = secure(engine.RunAttribute, engine, "_press", id)
			other = other or not out:find("^/cast Conflagrate")
			macro(out)
			advance(0.4)
		end
		W.says = nil
		check(other == walks, text .. (walks and ": the next spell gets its turn" or ": every press starts with the first spell"))
	end
	-- Any other reason, or one the game keeps to itself: as without one.
	for _, says in ipairs({ "Außer Reichweite", SECRET }) do
		become("WARLOCK")
		local id = make({ 17962 }, { 172, "keep" }, { 686 })
		buffed()
		target(mob())
		wipeLog()
		W.says = says
		local lines = #printed
		press(id, 0.8)
		check(#printed == lines, "and no error: " .. tostring(printed[#printed]))
		check(Rotations.LiveIcon(id) ~= 17962 and (logged("Conflagrate benched 2 s: refused twice") or logged("Conflagrate benched 2 s: no cast")) and logged("Conflagrate closed: benched"), "no reason of the player's own: benched")
		W.says = nil
	end
	-- The wrong kind of target: out for good, after one press, whether the message or the failure comes first and whether the
	-- game or the server says no.
	for _, how in ipairs({ "first", "last", "late" }) do
		become("WARLOCK")
		local id = make({ 17962 }, { 172, "keep" }, { 686 })
		buffed()
		target(mob())
		fight(true)
		wipeLog()
		local said = 0
		local function wrong(seconds)
			for _ = 1, math.floor(seconds / 0.2 + 0.5) do
				local out = secure(engine.RunAttribute, engine, "_press", id)
				if out:find("^/cast Conflagrate") then
					said = said + 1
					if how == "late" then
						castEvent("UNIT_SPELLCAST_SENT", "someone", "wrong" .. said, 17962)
						ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
						castEvent("UNIT_SPELLCAST_FAILED", "wrong" .. said, 17962)
					else
						W.says, W.saysFirst = SPELL_FAILED_BAD_TARGETS, how == "first"
						macro("/cast Conflagrate")
						W.says = nil
					end
				else
					macro(out)
				end
				advance(0.2)
			end
		end
		wrong(0.2)
		check(said == 1 and Rotations.LiveIcon(id) == 6222 and Rotations.AfterIcon(id) ~= 17962, how .. ": the icon moves on after one press: " .. tostring(Rotations.LiveIcon(id)))
		check(logged("Conflagrate benched: wrong kind of target") and logged("Conflagrate closed: benched"), how .. ": the log says why")
		wrong(40)
		check(said == 1 and count("Corruption") >= 1 and count("Shadow Bolt") >= 5, how .. ": never again on this target, the others go on: " .. said)
		check(not logged("benched 2 s") and not logged("press failed"), how .. ": judged once")
		-- With nothing else to cast the press starts over, but not with this one.
		W.usable[6222], W.usable[686] = false, false
		advance(0.3)
		wrong(3)
		check(said == 1 and logged("0 due: nothing"), how .. ": also when nothing else is left: " .. said)
		W.usable = {}
		target(mob())
		check(Rotations.LiveIcon(id) == 17962, how .. ": a new target: tried again")
		wrong(0.2)
		check(said == 2 and Rotations.LiveIcon(id) ~= 17962, how .. ": and out again there: " .. said)
		fight(false)
		check(Rotations.LiveIcon(id) == 17962, how .. ": the fight over: tried again")
	end
	-- The message on its own, long after a press, or while the pressed spell went out: nobody's.
	do
		become("WARLOCK")
		local id = make({ 17962 }, { 686 })
		buffed()
		target(mob())
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		advance(0.2)
		check(Rotations.LiveIcon(id) == 17962, "wrong target, no press: nothing benched")
		W.says = SPELL_FAILED_LINE_OF_SIGHT
		press(id, 0.2)
		W.says = nil
		advance(0.5)
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		advance(0.2)
		check(Rotations.LiveIcon(id) == 17962, "wrong target, long after a press: nothing benched")
		press(id, 0.2)
		wipeLog()
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		advance(0.2)
		check(count("Conflagrate") == 1 and not logged("wrong kind"), "wrong target, but the spell went out: nothing benched")
		-- Still on its way: it may well arrive.
		target(mob())
		cooldown = {}
		advance(12)
		wipeLog()
		secure(engine.RunAttribute, engine, "_press", id)
		castEvent("UNIT_SPELLCAST_SENT", "someone", "way", 17962)
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		land(17962, "way")
		advance(0.2)
		check(not logged("wrong kind"), "wrong target while the spell is on its way: nothing benched")
		-- The target changed between the press and the message.
		cooldown = {}
		advance(12)
		secure(engine.RunAttribute, engine, "_press", id)
		W.units.target = mob()
		ns.Fire("PLAYER_TARGET_CHANGED")
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		advance(0.2)
		check(not logged("wrong kind"), "wrong target, but another one by now: nothing benched")
		-- Said twice, just after a stop, for a spell with a cast time: one line, and not the moving's fault.
		SPELLS[17962][2] = 1.5
		W.moving = true
		advance(0.2)
		W.moving = false
		advance(0.2)
		wipeLog()
		W.says = SPELL_FAILED_BAD_TARGETS
		macro(secure(engine.RunAttribute, engine, "_press", id))
		W.says = nil
		ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_BAD_TARGETS)
		advance(0.5)
		local lines = 0
		for _, line in ipairs(Rotations.Trace) do if line:find("wrong kind of target", 1, true) then lines = lines + 1 end end
		check(lines == 1 and not logged("press failed"), "wrong target, said twice: one line: " .. table.concat(Rotations.Trace, "\n"))
		SPELLS[17962][2] = 0
	end
	-- A reason from an earlier press doesn't count.
	become("WARLOCK")
	local id = make({ 17962 }, { 172, "keep" }, { 686 })
	buffed()
	target(mob())
	ns.Fire("UI_ERROR_MESSAGE", 1, SPELL_FAILED_LINE_OF_SIGHT)
	advance(0.8)
	W.refuse = "Conflagrate"
	press(id, 0.8)
	check(Rotations.LiveIcon(id) ~= 17962, "an old reason: benched all the same")
	W.refuse = nil

	-- Moving: no cast times, no channels, from the first step to the moment of the stop.
	local function move(on)
		W.moving = on
		ns.Fire(on and "PLAYER_STARTED_MOVING" or "PLAYER_STOPPED_MOVING")
	end
	become("WARLOCK")
	id = make({ 686 }, { 17962 }, { 172, "keep" })
	buffed()
	target(mob())
	wipeLog()
	check(Rotations.LiveIcon(id) == 686, "standing: the cast")
	move(true)
	check(Rotations.LiveIcon(id) == 17962 and text(id) == "/cast Conflagrate\n/castsequence reset=target/3 Corruption", "moving: the instant ones: " .. text(id))
	check(logged("Shadow Bolt closed: moving"), "and why")
	macro(again(id))
	check(count("Conflagrate") == 1, "a press casts the first of them")
	move(false)
	check(Rotations.LiveIcon(id) == 686 and logged("Shadow Bolt open"), "stopped: the cast at once")
	SPELLS[686][2] = 0
	move(true)
	advance(0.3)
	check(Rotations.LiveIcon(id) == 686, "made instant by a buff: stays, moving or not")
	W.untimed = true
	advance(0.3)
	check(Rotations.LiveIcon(id) ~= 686, "its cast time a secret: taken for its normal one")
	W.untimed, SPELLS[686][2] = nil, 1.5
	move(false)
	id = make({ 5740 }, { 172, "keep" })
	move(true)
	check(text(id) == "/castsequence reset=target/3 Corruption", "a channel is closed too: " .. text(id))
	-- Nothing instant: nothing is cast, and what is benched stays so.
	move(false)
	become("WARLOCK")
	id = make({ 17962 }, { 686 })
	buffed()
	target(mob())
	W.refuse = "Conflagrate"
	press(id, 0.4)
	move(true)
	press(id, 0.6)
	check(text(id) == "", "nothing instant is due: nothing: " .. text(id))
	W.refuse = nil
	move(false)
	-- The start of a step, before the gate has closed, with the game keeping its reason to itself.
	become("WARLOCK")
	id = make({ 686 }, { 17962 })
	buffed()
	target(mob())
	wipeLog()
	for _ = 1, 4 do
		local out = again(id)
		check(out:find("^/cast Shadow Bolt"), "standing between two steps: the cast: " .. out)
		secure(engine.RunAttribute, engine, "_press", id)
		W.moving, W.says = true, SECRET
		macro(out)
		advance(0.15)
		W.moving = false
		advance(0.45)
	end
	W.says = nil
	check(not logged("Shadow Bolt benched") and logged("press failed: moving, nothing benched"), "a cast lost to a step isn't benched")

	-- Out of combat without a target nothing is looked at; taking one looks at once.
	become("WARLOCK")
	id = make({ 686 }, { 17962 }, { 172 })
	buffed()
	W.moving, W.near[17962] = true, false
	target(mob())
	check(text(id) == "/castsequence reset=target/3 Corruption", "a target taken on the move: moving and range are up to date: " .. text(id))
	W.moving, W.near = false, {}

	-- Range: its edge doesn't flicker, coming back counts at once.
	become("WARLOCK")
	id = make({ 17962 }, { 172, "keep" })
	buffed()
	target(mob())
	wipeLog()
	for _ = 1, 5 do
		W.near[17962] = false
		advance(0.2)
		check(Rotations.LiveIcon(id) == 17962, "out of range for 0.2 s: still there")
		W.near[17962] = nil
		advance(0.15)
	end
	check(not logged("Conflagrate closed"), "and nothing in the log")
	W.near[17962] = false
	advance(0.6)
	check(Rotations.LiveIcon(id) == 6222 and logged("Conflagrate closed: out of range"), "out of it for longer: closed")
	W.near[17962] = nil
	advance(0.15)
	check(text(id):find("^/cast Conflagrate") and logged("Conflagrate open"), "back in range: at once")
	advance(0.15)
	check(Rotations.LiveIcon(id) == 17962, "and its icon, once that has lasted")
	W.near[17962] = false
	advance(0.4)
	wipeLog()
	W.usable[17962] = "no"
	advance(0.15)
	check(logged("Conflagrate closed: not usable"), "closed for another reason than before: that one too")
	W.usable, W.near = {}, {}
	advance(0.15)
	W.near[17962] = false
	W.units.target = mob()
	ns.Fire("PLAYER_TARGET_CHANGED")
	check(Rotations.LiveIcon(id) == 6222, "a new target out of its range: at once")
	-- Each rotation by its own spells.
	local alone = make({ 17962 }, { 5782 })
	W.near[17962], W.near[5782] = false, false
	advance(0.6)
	check(text(id) == "/castsequence reset=target/3 Corruption" and text(alone):find("^/cast Conflagrate"), "closed where another spell reaches, not where none does: " .. text(id) .. " and " .. text(alone))
	secure(engine.RunAttribute, engine, "_press", alone)
	advance(0.15)
	check(text(id) == "/castsequence reset=target/3 Corruption" and text(alone):find("^/cast Conflagrate"), "whichever was pressed last")
	wipeLog()
	W.refuse = "Conflagrate"
	press(alone, 0.8)
	check(not logged("benched"), "nothing in range: no spell is to blame")
	W.refuse, W.near = nil, {}

	-- Enemy counts hold when nameplates go.
	become("WARRIOR")
	id = make({ 1680, "many:3" }, { 7384, "one" }, { 772 })
	buffed()
	target(mob())
	fight(true)
	check(text(id):find("^/cast Overpower"), "no other enemy so far: 1 enemy at once: " .. text(id))
	for n = 1, 3 do W.units["nameplate" .. n] = mob() end
	advance(0.3)
	check(text(id):find("^/cast Whirlwind\n/cast[^\n]* Rend"), "three enemies: at once: " .. text(id))
	wipeLog()
	W.units.nameplate2, W.units.nameplate3 = nil, nil
	advance(1.6)
	check(text(id):find("^/cast Whirlwind\n/cast[^\n]* Rend"), "two of them out of view: holds: " .. text(id))
	advance(0.8)
	check(text(id):find("^/cast Overpower"), "gone for two seconds: " .. text(id))
	W.units.nameplate2, W.units.nameplate3 = mob(), mob()
	advance(0.3)
	W.units.target = mob()
	ns.Fire("PLAYER_TARGET_CHANGED")
	check(Rotations.LiveIcon(id) == 1680, "three enemies and another target: no gap in between")
	W.units.nameplate2, W.units.nameplate3 = nil, nil
	advance(2.4)
	check(logged("3+ enemies off, 1 counted") and logged("1 enemy on, 1 counted"), "with the count in the log")
	W.units.nameplate2, W.units.nameplate3 = mob(), mob()
	advance(0.3)
	check(text(id):find("^/cast Whirlwind") and not text(id):find("Overpower"), "back: at once")
	W.units.nameplate2, W.units.nameplate3 = nil, nil
	target(mob())
	check(text(id):find("^/cast Overpower"), "another target: counted anew: " .. text(id))
	W.units.nameplate2, W.units.nameplate3 = mob(), mob()
	advance(0.3)
	W.units.nameplate2, W.units.nameplate3 = nil, nil
	fight(false)
	check(text(id):find("^/cast Overpower"), "the fight is over: counted anew: " .. text(id))
	W.units.nameplate2, W.units.nameplate3 = mob(), mob()
	advance(0.3)
	W.units.nameplate1, W.units.nameplate2, W.units.nameplate3 = nil, nil, nil
	target(nil)
	advance(0.1)
	check(text(id):find("^/cast Overpower"), "no target, no fight: " .. text(id))
	id = make({ 1680, "many:2" }, { 7384, "one" })
	W.units.nameplate1, W.units.nameplate2 = mob(), mob()
	ns.Fire("PLAYER_TARGET_CHANGED")
	check(text(id) == "/cast Whirlwind", "two enemies without a target: " .. text(id))
	W.units.nameplate1, W.units.nameplate2 = nil, nil
	advance(2.4)
	check(text(id) == "/cast Overpower", "and the end of the hold isn't missed: " .. text(id))

	-- The log: one line for what repeats, none for what was open from the start.
	become("WARLOCK")
	wipeLog()
	id = make({ 17962 }, { 686 })
	check(not logged("open"), "a new rotation: no lines")
	buffed()
	target(mob())
	wipeLog()
	for _ = 1, 3 do secure(engine.RunAttribute, engine, "_press", id) end
	check(#Rotations.Trace == 1, "the same line isn't written twice in a row: " .. #Rotations.Trace)

	-- What the icon changed to, by which rule, and what comes after it.
	id = make({ 17962 }, { 6353 }, { 172, "keep" })
	check(Rotations.LiveSpell(id) == Rotations.LiveIcon(id) and Rotations.LiveSpell(999) == nil, "the live spell is the icon's")
	buffed()
	target(mob())
	wipeLog()
	addAura("target", 6222, true, true)
	macro("/cast Soul Fire")
	advance(4.2)
	macro("/cast Conflagrate")
	advance(3)
	check(logged("Rotation 2 icon: Conflagrate (due), then Conflagrate [cast]"), "icon log: due")
	check(logged("Rotation 2 icon: Conflagrate (ready next), then Conflagrate [cast]"), "icon log: ready next: " .. table.concat(Rotations.Trace, "\n"))
	local lines = #Rotations.Trace
	advance(3)
	check(#Rotations.Trace == lines, "icon log: nothing while it stays")
	W.usable[17962], W.usable[6353] = "no", "no"
	advance(0.3)
	check(Rotations.LiveSpell(id) == 17962 and Rotations.LiveWaiting(id), "icon log: kept, with its spell")
	W.usable[6222] = false
	dropAura("target", 6222)
	advance(0.5)
	check(logged("Rotation 2 icon: Corruption (lacks its cost), then Corruption [held]") and Rotations.LiveSpell(id) == 6222, "icon log: lacks its cost")
	W.usable = {}
	advance(0.3)
	become("WARLOCK")
	W.usable[17962] = "no"
	id = make({ 17962 })
	check(Rotations.LiveIcon(id) == 17962 and Rotations.LiveSpell(id) == nil, "nothing shown yet: the rotation's own icon, no spell: " .. tostring(Rotations.LiveIcon(id)) .. " " .. tostring(Rotations.LiveSpell(id)))
	W.usable = {}
	target(mob())
	check(Rotations.LiveIcon(id) == 17962 and Rotations.LiveSpell(id) == 17962, "then that spell itself, with the same icon")

	-- Death: a cast that never ends closes nothing for good, and a press with nothing due looks again.
	become("WARLOCK")
	id = make({ 17962 }, { 686 })
	buffed()
	target(mob())
	castEnd = { W.clock + 99, 17962, "cast" }
	castEvent("UNIT_SPELLCAST_START", "cast", 17962)
	advance(5)
	check(not text(id):find("Conflagrate"), "being cast")
	castEnd = nil
	for _, spell in ipairs({ 17962, 686 }) do W.usable[spell] = false end
	target(nil)
	ns.Fire("PLAYER_DEAD")
	check(text(id) == "", "dead: nothing")
	W.usable = {}
	advance(1)
	secure(engine.RunAttribute, engine, "_press", id)
	check(text(id) == "/cast Conflagrate\n" .. BOLT, "alive again: the next press has it all: " .. text(id))
	W.usable[17962] = false
	target(nil)
	W.usable = {}
	ns.Fire("PLAYER_ALIVE")
	check(text(id) == "/cast Conflagrate\n" .. BOLT, "or as soon as the game says so: " .. text(id))
end

-- What one press, cast or wait leaves behind never reaches the next target, fight or rotation.
do
	local function press(id) macro(secure(engine.RunAttribute, engine, "_press", id)) end
	local function conflagrate(...)
		become("WARLOCK")
		local id = make({ 17962 }, ...)
		buffed()
		target(mob())
		return id
	end

	-- Idle, without a target: what opens a spell again wakes the ticker.
	for _, how in ipairs({ "SPELL_UPDATE_USABLE", "SPELL_UPDATE_COOLDOWN", "UNIT_POWER_UPDATE" }) do
		become("WARLOCK")
		local id = make({ 17962 }, { 686 })
		buffed()
		W.usable[17962], W.usable[686] = false, false
		ns.Fire("PLAYER_TARGET_CHANGED")
		advance(3)
		check(text(id) == "", "no mana: nothing")
		W.usable = {}
		advance(1)
		if how == "UNIT_POWER_UPDATE" then castEvent(how, "MANA") else ns.Fire(how) end
		advance(0.15)
		check(text(id) == "/cast Conflagrate\n" .. BOLT, "wake: " .. how .. ": " .. text(id))
	end
	do
		local id = conflagrate({ 686 })
		local looks, usable = 0, C_Spell.IsSpellUsable
		target(nil)
		advance(5)
		C_Spell.IsSpellUsable = function(...) looks = looks + 1 return usable(...) end
		advance(2)
		check(looks == 0, "wake: idle, nothing is looked at: " .. looks)
		for _ = 1, 50 do castEvent("UNIT_POWER_UPDATE", "MANA") end
		check(looks == 0, "wake: fifty power events alone look at nothing: " .. looks)
		advance(0.05)
		advance(0.1)
		check(looks > 0 and looks <= 4, "wake: and are one look together: " .. looks)
		C_Spell.IsSpellUsable = usable
		check(text(id) ~= "", "wake: still there")
	end
	do
		become("WARRIOR")
		local id = make({ 100, "open" }, { 7384 })
		buffed()
		target(mob())
		macro("/cast Charge")
		cooldown = {}
		target(nil)
		advance(4)
		check(not text(id):find("Charge"), "wake: once per fight, cast on the way in")
		advance(12)
		check(text(id):find("Charge"), "wake: no fight came of it: free again without an event: " .. text(id))
	end

	do
		local id = conflagrate({ 686 })
		target(mob({ enemy = false }))
		W.near[17962] = false
		ns.Fire("PLAYER_STOPPED_MOVING")
		advance(0.5)
		check(Rotations.LiveIcon(id) == 686, "wake: the wait at the edge of range ends, whoever is targeted")
		W.near = {}
	end

	-- A press's own check, 0.3 s later.
	for what, reset in pairs({
		target = function() W.units.target = mob() ns.Fire("PLAYER_TARGET_CHANGED") end,
		fight = function() ns.Fire("PLAYER_REGEN_ENABLED") end,
		apply = function() ns.Fire("PLAYER_ENTERING_WORLD") end,
	}) do
		local id = conflagrate({ 686 })
		W.refuse, W.silent = "Conflagrate", true
		press(id)
		advance(0.1)
		reset()
		advance(0.4)
		check(Rotations.LiveIcon(id) == 17962, "old press: benches nothing after a new " .. what)
		press(id)
		advance(0.55)
		check(Rotations.LiveIcon(id) == 686, "old press: a new one does, after a new " .. what)
		W.refuse, W.silent = nil, nil
	end
	do
		local id = conflagrate({ 686 })
		W.refuse, W.silent = "Conflagrate", true
		press(id)
		W.units.target = mob()
		ns.Fire("PLAYER_TARGET_CHANGED")
		for _ = 1, 2 do
			castEvent("UNIT_SPELLCAST_FAILED", "late", 17962)
			advance(0.05)
		end
		check(Rotations.LiveIcon(id) == 17962, "old press: nor do its failures that arrive late")
		advance(2)
		press(id)
		castEvent("UNIT_SPELLCAST_FAILED", "late", 17962)
		castEvent("UNIT_SPELLCAST_FAILED", "late", 17962)
		W.units.target = mob()
		ns.Fire("PLAYER_TARGET_CHANGED")
		advance(0.1)
		check(Rotations.LiveIcon(id) == 17962, "old press: nor those of the same moment")
		W.refuse, W.silent = nil, nil
	end

	-- The count of tries.
	do
		local id = conflagrate({ 172 }, { 686 })
		local most = engine.attrs["ps-most"]
		local function mashed(times)
			for _ = 1, times do secure(engine.RunAttribute, engine, "_press", id) end
			return engine.attrs["ps-tries"]
		end
		advance(3)
		check(mashed(most) == most, "tries: they add up: " .. engine.attrs["ps-tries"])
		advance(1)
		W.units.target = mob()
		ns.Fire("PLAYER_TARGET_CHANGED")
		check(engine.attrs["ps-first"] == nil, "tries: forgotten with a new target")
		check(again(id):find("^/cast Conflagrate"), "tries: it begins with the first step")
		mashed(most)
		ns.Fire("PLAYER_REGEN_ENABLED")
		check(engine.attrs["ps-first"] == nil, "tries: and after a fight")
		mashed(most)
		ns.Fire("PLAYER_ENTERING_WORLD")
		check(engine.attrs["ps-first"] == nil, "tries: and with rotations written again")
		advance(5)
		fight(true)
		mashed(most)
		target(mob())
		check(again(id):find("^/cast Conflagrate") and engine.attrs["ps-tries"] == 1, "tries: in a fight, a new target starts them again: " .. engine.attrs["ps-tries"])
		-- A cast of 1.5 s and the global cooldown.
		macro(BOLT)
		advance(0.15)
		check(mashed(30) == 1, "tries: none count during a cast: " .. engine.attrs["ps-tries"])
		advance(3.5)
		cooldown = {}
		macro("/cast Corruption")
		advance(0.15)
		check(mashed(30) == 1, "tries: nor during the global cooldown: " .. engine.attrs["ps-tries"])
		advance(3)
		check(mashed(3) > 1, "tries: after it they do: " .. engine.attrs["ps-tries"])
		fight(false)
		macro("/cast Corruption")
		target(nil)
		advance(3)
		check(mashed(3) > 1, "tries: and without a target: " .. engine.attrs["ps-tries"])
	end

	-- A cast on its way when the target changes.
	do
		local id = conflagrate({ 348, "keep" }, { 686 })
		macro("/cast Immolate")
		advance(1)
		target(mob())
		advance(0.8)
		check(count("Immolate") == 1 and text(id):find("Immolate"), "late: Immolate landed on the old target: the new one still needs it: " .. text(id))
		macro("/cast Immolate")
		advance(2.1)
		check(count("Immolate") == 2 and not text(id):find("Immolate"), "late: landed on this one: waits to be seen: " .. text(id))
		become("WARRIOR")
		id = make({ 6673, "self" }, { 772 })
		local shout = SPELLS[6673][2]
		SPELLS[6673][2] = 1
		buffed()
		target(mob())
		macro("/cast Battle Shout")
		advance(0.5)
		target(mob())
		advance(0.3)
		check(count("Battle Shout") == 1 and not text(id):find("Battle Shout"), "late: a buff of one's own has no target: " .. text(id))
		SPELLS[6673][2] = shout
	end
	do
		-- A cast that failed, then a success nobody sent (a proc).
		local id = conflagrate({ 686 })
		for _, event in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
			castEvent("UNIT_SPELLCAST_SENT", "someone", "a1", 17962)
			castEvent(event, "a1", 17962)
			advance(2)
			castEvent("UNIT_SPELLCAST_SUCCEEDED", "a2", 17962)
			advance(0.15)
			check(text(id):find("Conflagrate"), "late: " .. event .. " ends what was sent: " .. text(id))
		end
		-- One pressed again during its own cast fails, the cast goes on.
		castEvent("UNIT_SPELLCAST_SENT", "someone", "b1", 17962)
		castEvent("UNIT_SPELLCAST_FAILED", "b2", 17962)
		castEvent("UNIT_SPELLCAST_SUCCEEDED", "b1", 17962)
		advance(0.15)
		check(not text(id):find("Conflagrate"), "late: another press's failure doesn't: " .. text(id))
	end

	-- An empty press starts its own rotation over.
	do
		local other = conflagrate({ 686 })
		local id = make({ 172 })
		W.refuse = "Conflagrate"
		for _ = 1, 2 do press(other) advance(0.2) end
		check(Rotations.LiveIcon(other) == 686, "empty press: benched")
		W.refuse = nil
		W.usable[6222] = false
		advance(0.15)
		press(id)
		check(Rotations.LiveIcon(other) == 686, "empty press: another rotation's bench stays")
	end

	-- The end of a cast that never came.
	for what, ask in pairs({
		waiting = function() advance(2.2) end,
		["waiting, without a target"] = function() target(nil) advance(2.2) end,
		fight = function() ns.Fire("PLAYER_REGEN_ENABLED") advance(0.15) end,
		dead = function() ns.Fire("PLAYER_DEAD") advance(0.15) end,
		alive = function() ns.Fire("PLAYER_ALIVE") advance(0.15) end,
	}) do
		local id = conflagrate({ 686 })
		castEnd = { W.clock + 99, 17962, "c1" }
		castEvent("UNIT_SPELLCAST_START", "c1", 17962)
		advance(0.5)
		check(not text(id):find("Conflagrate"), "lost end: being cast")
		castEnd = nil
		ask()
		check(text(id):find("^/cast Conflagrate"), "lost end: noticed by " .. what .. ": " .. text(id))
	end
	do
		local id = conflagrate({ 686 })
		castEnd = { W.clock + 99, 17962, "c1" }
		castEvent("UNIT_SPELLCAST_START", "c1", 17962)
		advance(4)
		check(not text(id):find("Conflagrate"), "lost end: a long cast isn't one")
		local cast, asked = UnitCastingInfo, 0
		function UnitCastingInfo(unit)
			if unit == "player" then asked = asked + 1 end
			return SECRET
		end
		castEnd = nil
		advance(4)
		check(not text(id):find("Conflagrate"), "lost end: a secret name is a cast")
		check(asked >= 3 and asked <= 4, "lost end: asked once a second: " .. asked)
		UnitCastingInfo = cast
		advance(2)
	end

	-- What a normal cast time is.
	do
		local slow = SPELLS[686][2]
		become("WARLOCK")
		SPELLS[686][2] = slow * 2
		local id = make({ 686, "quick" }, { 17962 })
		buffed()
		target(mob())
		SPELLS[686][2] = slow * 0.5
		advance(0.15)
		check(text(id):find("^" .. BOLT), "quick: a quarter of the longest seen")
		ns.Fire("SPELLS_CHANGED")
		advance(0.3)
		check(not text(id):find(BOLT, 1, true), "quick: new talents: the longest is found anew: " .. text(id))
		SPELLS[686][2] = 0
		ns.Fire("SPELLS_CHANGED")
		advance(0.3)
		check(not text(id):find(BOLT, 1, true), "quick: never seen with a cast time: not due: " .. text(id))
		SPELLS[686][2] = slow
		advance(0.15)
		SPELLS[686][2] = 0
		advance(0.15)
		check(text(id):find("^" .. BOLT), "quick: seen, and instant now")
		SPELLS[686][2] = slow
	end
end

-- The spell after the next one.
do
	local fired = 0
	ns.On("FCT_ROTATION_ICON", function() fired = fired + 1 end)
	local function new(...)
		become("WARLOCK")
		local id = make(...)
		buffed()
		target(mob())
		return id
	end
	local function pair(id) return tostring(Rotations.LiveIcon(id)) .. " " .. tostring(Rotations.AfterIcon(id)) end

	-- Nothing due: what is ready first, and what is after it.
	local kept = cooldown
	SPELLS[6353][3] = 12
	local id = new({ 6353 }, { 17962 }, { 172, "keep" })
	addAura("target", 6222, true, true)
	macro("/cast Soul Fire")
	advance(4.2)
	macro("/cast Conflagrate")
	advance(2)
	check(pair(id) == "17962 6353", "waiting: the one that is ready first, then the second: " .. pair(id))
	fired = 0
	advance(4)
	check(pair(id) == "17962 6353" and fired == 0, "waiting: nothing moves while it does: " .. pair(id) .. ", " .. fired)
	SPELLS[6353][3] = 60
	W.usable[6353] = "no"
	advance(0.3)
	check(pair(id) == "17962 17962", "waiting: one that isn't usable isn't next: " .. pair(id))
	W.usable[17962] = "no"
	advance(0.3)
	check(pair(id) == "17962 17962", "waiting: nothing known: the last icon stays, not the first spell's: " .. pair(id))
	W.usable[6222] = false
	dropAura("target", 6222)
	advance(0.5)
	check(pair(id) == "6222 6222", "waiting: no cooldown to wait for, too little mana: " .. pair(id))
	id = new({ 17962 }, { 172, "keep" }, { 686 })
	addAura("target", 6222, true, true)
	W.usable[17962], W.usable[6222], W.usable[686] = "no", false, false
	advance(0.5)
	check(pair(id) == "686 686", "waiting: not one that waits for more than its cost: " .. pair(id))
	W.usable = {}
	-- A tie goes to the higher one.
	local waits = { SPELLS[17962][3], SPELLS[6353][3], SPELLS[6353][2] }
	SPELLS[17962][3], SPELLS[6353][3], SPELLS[6353][2] = 10, 10, 0
	for _, order in ipairs({ { 6353, 17962 }, { 17962, 6353 } }) do
		cooldown = {}
		id = new({ order[1] }, { order[2] })
		for _, one in ipairs({ 17962, 6353 }) do
			castEvent("UNIT_SPELLCAST_SENT", "someone", "tie" .. one, one)
			castEvent("UNIT_SPELLCAST_SUCCEEDED", "tie" .. one, one)
		end
		cooldown[17962], cooldown[6353] = W.clock + 10, W.clock + 10
		advance(3)
		check(pair(id) == order[1] .. " " .. order[2], "waiting: a tie goes to the higher one: " .. pair(id))
	end
	SPELLS[17962][3], SPELLS[6353][3], SPELLS[6353][2] = unpack(waits)
	cooldown = {}
	-- A spell on its way: the end of its cooldown before this one tells nothing.
	id = new({ 17962 }, { 6353 })
	macro("/cast Soul Fire")
	advance(65)
	macro("/cast Conflagrate")
	advance(2)
	macro("/cast Soul Fire")
	advance(1)
	check(pair(id) == "17962 17962", "waiting: a spell on its way has no end yet: " .. pair(id))
	advance(5)
	cooldown = kept

	-- Next in line; a spell that stays due comes again itself.
	id = new({ 17962 }, { 172, "keep" }, { 686 })
	check(pair(id) == "17962 6222", "after: the next one down that is due: " .. pair(id))
	W.usable[6222] = false
	advance(0.3)
	check(pair(id) == "17962 686", "after: not one that isn't due: " .. pair(id))
	W.usable = {}
	id = new({ 172, "keep" }, { 686 })
	check(pair(id) == "6222 686", "after: a debuff, then the filler: " .. pair(id))
	addAura("target", 6222, true, true)
	advance(0.3)
	check(pair(id) == "686 686", "after: a filler that nothing follows: itself: " .. pair(id))
	id = new({ 686, "proc:17941" }, { 686 })
	addAura("player", 17941, false, true)
	advance(0.3)
	check(pair(id) == "686 686", "after: one spell on two lines: itself: " .. pair(id))
	W.usable[686] = false
	fired = 0
	advance(0.15)
	check(pair(id) == "686 686", "after: nothing due: the spell shown: " .. pair(id))

	-- Coming back: what follows the filler, however often that goes out before.
	local function cooling(...)
		local made = new({ 17962 }, ...)
		macro("/cast Conflagrate")
		advance(8)
		check(pair(made) == "686 17962", "after: past the filler's repeats: " .. pair(made))
		return made
	end
	id = cooling({ 686 })
	fired = 0
	advance(0.8)
	check(pair(id) == "686 17962" and fired == 0, "after: no redraw while it stays: " .. pair(id) .. ", " .. fired)
	-- One filler: itself again. The same with a spell more than half a minute away.
	id = new({ 686 })
	check(pair(id) == "686 686", "after: a lone filler: itself: " .. pair(id))
	cooldown = {}
	id = new({ 6353 }, { 686 })
	SPELLS[6353][3] = 60
	macro("/cast Soul Fire")
	advance(20)
	check(pair(id) == "686 686", "after: more than half a minute away: " .. pair(id))
	advance(20)
	check(pair(id) == "686 6353", "after: within half a minute: " .. pair(id))
	cooldown = {}
	for what, set in pairs({
		["not usable"] = function() W.usable[17962] = "no" end,
		["out of range"] = function() W.near[17962] = false end,
		moving = function() SPELLS[17962][2], W.moving = 1, true end,
	}) do
		id = cooling({ 686 }, { 172 })
		SPELLS[686][2] = 0
		set()
		advance(0.6)
		check(pair(id) == "686 686", "after: " .. what .. ": not coming back: " .. pair(id))
		W.usable, W.near, W.moving, SPELLS[17962][2], SPELLS[686][2] = {}, {}, false, 0, 1.5
	end
	become("WARLOCK")
	id = make({ 17962, "kick" }, { 686 })
	buffed()
	target(mob())
	macro("/cast Conflagrate")
	advance(8.7)
	check(pair(id) == "686 686", "after: its condition isn't met: " .. pair(id))
	W.units.target.casting = "Heal"
	advance(0.3)
	check(pair(id) == "686 17962", "after: and now it is: " .. pair(id))
	-- A cooldown the addon only guesses at has no end to count on.
	id = new({ 17962 }, { 686 })
	cooldown[17962] = W.clock + 1.4
	advance(0.3)
	check(pair(id) == "686 686", "after: a cooldown without a known end: " .. pair(id))
	-- Two on their way: the upper one. A long cast looks further ahead.
	id = new({ 17962 }, { 6353 }, { 686 })
	macro("/cast Conflagrate")
	advance(5.5)
	check(pair(id) == "6353 686", "after: Soul Fire is due: " .. pair(id))
	advance(1)
	check(pair(id) == "6353 17962", "after: back within its four seconds: " .. pair(id))
	-- One further down too, while a long cast leaves it the time to come back.
	id = new({ 6353 }, { 17962 }, { 686 })
	macro("/cast Conflagrate")
	advance(5.5)
	check(pair(id) == "6353 686", "after: a lower one still cooling: " .. pair(id))
	advance(1)
	check(pair(id) == "6353 17962", "after: a lower one back in time: " .. pair(id))
	-- An instant spell takes a global cooldown.
	SPELLS[686][2] = 0
	id = cooling({ 686 })
	advance(0.8)
	check(pair(id) == "686 17962", "after: back within a global cooldown: " .. pair(id))
	SPELLS[686][2] = 1.5
	-- Off cooldown, but the game refuses it: benched, its last cooldown says nothing.
	id = cooling({ 686 })
	advance(3)
	W.refuse = "Conflagrate"
	for _ = 1, 3 do
		macro(secure(engine.RunAttribute, engine, "_press", id))
		advance(0.2)
	end
	check(pair(id) == "686 686", "after: a benched one isn't coming back: " .. pair(id))
	W.refuse = nil
	-- To start a fight: not once it has begun.
	id = new({ 17962, "pull" }, { 686 })
	check(pair(id) == "17962 686", "after: before the fight: " .. pair(id))
	macro("/cast Conflagrate")
	fight(true)
	advance(8.5)
	check(pair(id) == "686 686", "after: in the fight: " .. pair(id))
	fight(false)
	-- A debuff needs someone to put it on.
	id = new({ 17962 }, { 172, "keep" }, { 686 })
	target(nil)
	check(pair(id) == "17962 686", "after: without a target: " .. pair(id))
	assert(Rotations.Delete(id))
	check(Rotations.LiveSpell(id) == nil and Rotations.LiveWaiting(id) == false, "a deleted rotation: no spell")
	check(Rotations.AfterIcon(id) == nil and Rotations.AfterIcon(999) == nil, "after: a deleted rotation: none")
end

-- The moment the next cast can go out decides, and what nothing explains is held back.
do
	local bolt = { SPELLS[686][2] }
	local function new(...)
		become("WARLOCK")
		local id = make(...)
		buffed()
		target(mob())
		return id
	end
	local function icons(n) local out = 0 for _, line in ipairs(Rotations.Trace) do if line:find(" icon: ", 1, true) then out = out + 1 end end return out == n, out end

	-- Ready half a second into the global cooldown: shown for all of it.
	SPELLS[686][2] = 0
	local id = new({ 17962 }, { 686 })
	macro("/cast Conflagrate")
	advance(9.5)
	check(Rotations.LiveIcon(id) == 686, "moment: not back yet, the filler can go out now")
	macro("/cast Shadow Bolt")
	for _ = 1, 30 do
		check(Rotations.LiveIcon(id) == 17962 and not Rotations.LiveWaiting(id), "moment: Conflagrate for the whole global cooldown")
		advance(0.05)
	end

	-- During a cast: what comes after it; a filler stays.
	SPELLS[686][2] = 2.5
	id = new({ 348, "keep" }, { 17962 }, { 686 })
	lands.Immolate = function() addAura("target", 348, true, true) end
	macro("/cast Immolate")
	for _ = 1, 38 do
		check(Rotations.LiveIcon(id) == 17962 and not Rotations.LiveWaiting(id), "moment: during Immolate what comes after it")
		advance(0.05)
	end
	id = new({ 686 })
	wipeLog()
	macro("/cast Shadow Bolt")
	advance(4)
	check(Rotations.LiveIcon(id) == 686 and not Rotations.LiveWaiting(id) and icons(0), "moment: a filler stays while it is cast")
	-- The game's own end of the cast, and a channel cut short.
	id = new({ 17962 }, { 686 })
	macro("/cast Conflagrate")
	advance(4)
	SPELLS[686][2] = 7
	macro("/cast Shadow Bolt")
	check(Rotations.LiveIcon(id) == 17962, "moment: back before a long cast ends")
	castEvent("UNIT_SPELLCAST_INTERRUPTED", "cast" .. casts, 686)
	castEnd = nil
	check(Rotations.LiveIcon(id) == 686, "moment: that cast interrupted: not back in time")
	id = new({ 17962 }, { 686 })
	macro("/cast Conflagrate")
	advance(5)
	W.channel, castEnd = true, { W.clock + 5, 5740, "rain" }
	castEvent("UNIT_SPELLCAST_CHANNEL_START", "rain", 5740)
	check(Rotations.LiveIcon(id) == 17962, "moment: back before the channel ends")
	W.channel, castEnd = nil, nil
	castEvent("UNIT_SPELLCAST_CHANNEL_STOP", "rain", 5740)
	check(Rotations.LiveIcon(id) == 686, "moment: the channel cut short: not back in time")
	SPELLS[686][2] = 2.5

	-- What the small icon says comes true.
	local function follows(what, id, times)
		for i = 1, times do
			local name, said = SPELLS[Rotations.LiveIcon(id)][1], Rotations.AfterIcon(id) or Rotations.LiveIcon(id)
			macro("/cast " .. name)
			advance(0.05)
			-- A filler goes on until the said one is ready.
			local again = SPELLS[Rotations.LiveIcon(id)][1] == name and Rotations.AfterIcon(id)
			check((again or Rotations.LiveIcon(id)) == said, ("small icon: %s, cast %d: %s after %s, said %s"):format(what, i, tostring(Rotations.LiveIcon(id)), name, tostring(said)))
			while castEnd or gcdEnd > W.clock do advance(0.05) end
			advance(0.4)
		end
	end
	follows("two cooldowns and a filler", new({ 17962 }, { 6353 }, { 686 }), 8)
	lands.Corruption = function() addAura("target", 6222, true, true) end
	-- An effect that shows late isn't due again in between, and what follows the filler is that effect once it runs out.
	local late = lands.Corruption
	lands.Corruption = function() timers[#timers + 1] = { W.clock + 0.7, late } end
	id = new({ 172, "keep" }, { 686 })
	macro("/cast Corruption")
	while castEnd do advance(0.05) end
	for _ = 1, 12 do
		local first, second = Rotations.LiveIcon(id), Rotations.AfterIcon(id)
		check(first == 686 and second == 6222, "after: a late effect is on, and next once it runs out: " .. first .. " " .. second)
		advance(0.1)
	end
	lands.Corruption = late
	follows("keep on target, then a filler", new({ 172, "keep" }, { 686 }), 3)
	become("WARRIOR")
	id = make({ 772, "open" }, { 7384 }, { 78 })
	buffed()
	target(mob())
	fight(true)
	follows("once per fight", id, 3)
	check(Rotations.LiveIcon(id) ~= 772, "small icon: once per fight is used")
	fight(false)

	-- Waiting or due.
	id = new({ 17962 })
	check(not Rotations.LiveWaiting(id), "waiting: due")
	macro("/cast Conflagrate")
	check(Rotations.LiveSpell(id) == 17962 and Rotations.LiveWaiting(id) and logged("Conflagrate (ready next), then Conflagrate [cast]"), "waiting: ready next")
	advance(8)
	check(Rotations.LiveWaiting(id), "waiting: all the while")
	advance(3)
	check(not Rotations.LiveWaiting(id), "waiting: and due again")
	W.usable[17962] = false
	advance(0.3)
	check(Rotations.LiveWaiting(id) and logged("Conflagrate (lacks its cost), then Conflagrate [held]"), "waiting: lacks its cost")
	W.usable[17962] = nil
	advance(0.1)
	check(not Rotations.LiveWaiting(id) and logged("Conflagrate (due), then Conflagrate [ready]"), "waiting: due again at once")
	W.usable[17962] = "no"
	advance(0.3)
	check(Rotations.LiveSpell(id) == 17962 and Rotations.LiveWaiting(id) and logged("Conflagrate (kept), then Conflagrate [held]"), "waiting: kept")
	W.usable = {}

	-- A cooldown that is on hold, such as until the buff is used, is no spell to cast.
	local answer = C_Spell.GetSpellCooldown
	id = new({ 17962 }, { 686 })
	C_Spell.GetSpellCooldown = function(spell) return spell == 17962 and { isEnabled = false, isActive = false, startTime = 0, duration = 0 } or answer(spell) end
	advance(3)
	check(text(id) == BOLT and Rotations.LiveIcon(id) == 686, "a cooldown on hold: not ready: " .. text(id))
	C_Spell.GetSpellCooldown = answer

	-- A flicker changes nothing; what lasts does.
	id = new({ 17962, "kick" }, { 686 })
	advance(1)
	for what, set in pairs({
		kick = function(on) W.units.target.casting = on and "Heal" or nil end,
		usable = function(on) W.usable[686] = on and "no" or nil end,
	}) do
		wipeLog()
		for _ = 1, 6 do
			set(true)
			advance(0.1)
			check(Rotations.LiveIcon(id) == 686 and not Rotations.LiveWaiting(id), "hold: nothing on a flicker: " .. what)
			set(false)
			advance(0.35)
		end
		check(icons(0), "hold: no line for a flicker: " .. what)
		set(true)
		advance(0.25)
		check(select(2, icons()) == 1 and Rotations.Trace[#Rotations.Trace]:find("[held]", 1, true), "hold: what lasts is drawn: " .. what)
		set(false)
		advance(1)
	end
	wipeLog()
	for _ = 1, 6 do
		W.near[686] = false
		advance(0.1)
		W.near[686] = nil
		advance(0.1)
	end
	check(icons(0), "hold: no line for the edge of range")

	-- A reason: drawn in the same think.
	W.units.target = mob({ casting = "Heal" })
	ns.Fire("PLAYER_TARGET_CHANGED")
	check(Rotations.LiveIcon(id) == 17962 and logged("[target]"), "explained: a new target")
	advance(1)
	W.units.target.casting = nil
	secure(engine.RunAttribute, engine, "_press", id)
	advance(0.1)
	check(Rotations.LiveIcon(id) == 686 and logged("[press]"), "explained: a press")
	advance(3)
	W.units.target.casting = "Heal"
	ns.Fire("PLAYER_REGEN_DISABLED")
	advance(0.1)
	check(Rotations.LiveIcon(id) == 17962 and logged("[fight]"), "explained: a fight")
	advance(1)
	macro("/cast Conflagrate")
	check(Rotations.LiveIcon(id) == 686 and logged("[cast]"), "explained: a cast")
	lands, SPELLS[686][2] = {}, bolt[1]
end

---------------------------------------------------------------------------------------------------------------------
-- The further conditions: each one, its opposite, and what the game keeps to itself
do
	-- Health and power are secret numbers: only the game's own calls can do anything with them.
	local meta, inside = getmetatable(SECRET), {}
	local function hide(value)
		local out = setmetatable({}, meta)
		inside[out] = value
		return out
	end
	local real, health, answers = issecretvalue, { player = 1, target = 1 }, true
	local power = 1
	function issecretvalue(value) return real(value) or type(value) == "table" and inside[value] ~= nil end
	Enum.LuaCurveType = { Linear = 0 }
	C_CurveUtil = { CreateCurve = function()
		local curve = { points = {} }
		function curve:SetType(kind) assert(kind == 0) end
		function curve:AddPoint(x, y)
			assert(not self.points[1] or x >= self.points[#self.points][1], "points in order")
			self.points[#self.points + 1] = { x, y }
		end
		return curve
	end }
	local function lay(curve, x)
		for i = 2, #curve.points do
			local a, b = curve.points[i - 1], curve.points[i]
			if x <= b[1] then return hide(a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])) end
		end
	end
	function UnitHealthPercent(unit, predicted, curve)
		assert(predicted == false)
		return lay(curve, health[unit])
	end
	function UnitPowerPercent(unit, kind, unmodified, curve)
		assert(unit == "player" and kind == nil and unmodified == false)
		return lay(curve, power)
	end
	C_StringUtil = { TruncateWhenZero = function(value) return hide(math.floor(inside[value])) end }
	function Frame:CreateFontString()
		local text = {}
		function text:SetText(value) self.value = value end
		function text:GetText()
			if answers == "text" then return hide("") end
			return answers and inside[self.value] ~= 0 and hide("x") or nil
		end
		return text
	end
	local threat = 3
	function UnitThreatSituation(unit, other)
		assert(unit == "player" and other == "target")
		if threat == "error" then error("not allowed") end
		return threat
	end
	function UnitIsPlayer(unit) return W.units[unit].player end
	function UnitPowerType(unit) return W.units[unit] and W.units[unit].power or 0 end
	function UnitCreatureType(unit) return "Wildtier", W.units[unit] and W.units[unit].kind end

	become("ROGUE")
	BOOKS.ROGUE[#BOOKS.ROGUE + 1] = 686
	buffed()
	local function on(value, more)
		local id = make({ 686, "ready", value })
		target(mob(more))
		local is = text(id) == BOLT
		check(is == (Rotations.LiveSpell(id) == 686 and not Rotations.LiveWaiting(id)), "conditions: the icon says what the press does: " .. (type(value) == "string" and value or table.concat(value, " ")))
		assert(Rotations.Delete(id))
		return is
	end
	-- { condition, met, not met, unknown }: what the target is, or a function to set something up.
	local function set(what) return function() what() return {} end end
	local none = false
	for _, one in ipairs({
		{ "combat", set(function() W.combat = true end), set(function() W.combat = false end) },
		{ "group", set(function() W.group = true end), set(function() W.group = false end) },
		{ "stealth", set(function() W.stealth = true end), set(function() W.stealth = false end) },
		{ "pet", set(function() W.pet = true end), set(function() W.pet = false end) },
		{ "aggro", set(function() threat = 2 end), set(function() threat = 1 end), set(function() threat = SECRET end) },
		{ "aggro", set(function() threat = 3 end), set(function() threat = nil end), set(function() threat = "error" end) },
		{ "elite", { class = "rareelite" }, { class = "elite", level = -1 }, { class = SECRET } },
		{ "elite", { class = "elite" }, { class = "rare" } },
		{ "skull", { class = "worldboss" }, { class = "elite" }, { class = SECRET } },
		{ "skull", { level = -1 }, {} },
		{ "boss", { class = "elite" }, {}, { class = SECRET } },
		{ "boss", { level = -1 }, { class = "rare" } },
		{ "player", { player = true }, { player = false }, { player = SECRET } },
		{ "caster", { power = 0 }, { power = 1 }, { power = SECRET } },
		{ "kind:6", { kind = 6 }, { kind = 7 }, { kind = SECRET } },
		{ "kind:6", { kind = 6 }, { kind = 1 }, {} },
		{ "thp:35", set(function() health.target = 0.3499 end), set(function() health.target = 0.35 end), set(function() answers = false end) },
		{ "thp:20", set(function() health.target = 0 end), set(function() health.target = 1 end), set(function() answers = "text" end) },
		{ "hp:50", set(function() health.player = 0.2 end), set(function() health.player = 0.51 end), set(function() answers = false end) },
		{ "mana:80", set(function() power = 0.79 end), set(function() power = 0.8 end), set(function() answers = false end) },
		{ "kick", { casting = "Heal" }, {} },
		{ "cp:3", set(function() W.power[4] = 3 end), set(function() W.power[4] = 2 end), set(function() W.power[4] = SECRET end) },
		{ "rage", set(function() W.power[1] = 30 end), set(function() W.power[1] = 29 end), set(function() W.power[1] = SECRET end) },
	}) do
		local value = one[1]
		for i, name in ipairs({ "met", "not met", "unknown" }) do
			local more = one[i + 1] or none
			if more then
				for _, form in ipairs({ value, "!" .. value }) do
					threat, answers, health.player, health.target, power, W.power = 3, true, 1, 1, 1, {}
					-- Edits are for between the fights; the conditions are read in one.
					local id = make({ 686, "ready", form })
					local given = type(more) == "function" and more() or more
					target(mob(given))
					advance(0.3)
					local is, want = text(id) == BOLT, i < 3 and (i == 1) == (form == value)
					check(is == want, ("condition %s, %s: %s"):format(form, name, tostring(is)))
					check((Rotations.LiveSpell(id) == 686 and not Rotations.LiveWaiting(id)) == want, ("condition %s, %s: its icon"):format(form, name))
					W.combat = false
					assert(Rotations.Delete(id))
				end
			end
		end
	end
	threat, answers, health.player, health.target, power, W.power, W.group, W.stealth, W.pet = 3, true, 1, 1, 1, {}, false, false, false

	-- Without a target neither form of what is about one.
	for _, value in ipairs({ "aggro", "elite", "skull", "boss", "player", "caster", "kind:6", "thp:50", "kick" }) do
		for _, form in ipairs({ value, "!" .. value }) do
			local id = make({ 686, "ready", form })
			target(nil)
			check(text(id) == "", "no target: " .. form)
			assert(Rotations.Delete(id))
		end
	end
	-- A client without the calls: no error, not met.
	local strings = C_StringUtil
	C_StringUtil = nil
	check(not on("hp:30") and not on("!hp:30") and not on("!mana:50"), "a client without the calls for health: not met, in both forms")
	C_StringUtil = strings

	-- All three must hold.
	local three = { "caster", "!hp:50", "kind:7" }
	check(on(three, { power = 0, kind = 7 }), "three: all of them")
	check(not on(three, { power = 1, kind = 7 }) and not on(three, { power = 0, kind = 6 }), "three: one of them missing")
	health.player = 0.4
	check(not on(three, { power = 0, kind = 7 }), "three: the middle one missing")
	health.player = 1
	-- On a dead target neither, and a finisher uses its points up.
	health.target = 0.1
	for _, value in ipairs({ "aggro", "!aggro", "thp:50", "!thp:50" }) do check(not on(value, { dead = true }), "a dead target: " .. value) end
	health.target, W.power[4] = 1, 3
	local finisher = make({ 2098, "ready", "cp:3" }, { 1752 })
	target(mob())
	check(Rotations.LiveSpell(finisher) == 2098 and Rotations.AfterIcon(finisher) == 1752, "combo points as a further condition: gone after the finisher")
	W.power = {}
	-- With a macro condition of the spell's own.
	W.group = true
	local id = make({ 5171, "self", { "group", "!moving" } })
	target(mob())
	check(text(id):find("Slice and Dice"), "beside Keep on me: " .. text(id))
	W.moving = true
	advance(0.3)
	check(text(id) == "", "moving: not")
	W.moving, W.group = false, false
	advance(0.3)
	check(text(id) == "", "alone: not")

	-- Between fights, without a target: what no event tells of is looked at all the same.
	id = make({ 686, "ready", "hp:50" }, { 1752 })
	target(nil)
	advance(2)
	health.player = 0.3
	advance(0.5)
	check(Rotations.LiveSpell(id) == 686, "health falls while nothing else happens")
	health.player = 1

	-- Gates: none for what a macro can say, one for each of the others, shared.
	local function gates()
		local n = 0
		for name in pairs(engine.attrs) do if name:match("^frameref%-g%d+%-1$") then n = n + 1 end end
		return n
	end
	become("WARLOCK")
	for _ = 1, 2 do make({ 686 }, { 172 }) end
	local before = gates()
	for _, rotation in ipairs(Rotations.List()) do for i = 1, 2 do assert(Rotations.SetAlso(rotation.id, i, { "combat", "!group", "pet" })) end end
	advance(0.5)
	check(gates() == before, "macro conditions: no gate more: " .. gates() - before)
	local used = {}
	for _, rotation in ipairs(Rotations.List()) do
		for i = 1, 2 do
			assert(Rotations.SetAlso(rotation.id, i, { "aggro", "combat", "thp:20" }))
		end
	end
	advance(0.5)
	for name, value in pairs(engine.attrs) do if name:match("^r%d+a%d%-%d+$") then used[value] = true end end
	local n = 0
	for _ in pairs(used) do n = n + 1 end
	check(n == 2, "two conditions on four spells: two gates: " .. n)

	-- The icon treats them as any condition: a flicker is nothing, a new target is.
	become("WARLOCK")
	id = make({ 17962, "ready", "aggro" }, { 686 })
	buffed()
	threat = 1
	target(mob())
	threat = 3
	advance(0.1)
	threat = 1
	advance(1)
	check(Rotations.LiveSpell(id) == 686, "icon: aggro for a moment changes nothing")
	threat = 3
	advance(0.5)
	check(Rotations.LiveSpell(id) == 17962 and Rotations.AfterIcon(id) == 686, "icon: aggro that lasts, and what comes after")

	-- All there is at once.
	for _ = 2, Rotations.MAX_ROTATIONS do make() end
	local all = Rotations.AlsoConditions({ id = 686, when = "ready" })
	local k = 0
	for _, rotation in ipairs(Rotations.List()) do
		while #rotation.steps < Rotations.MAX_STEPS do assert(Rotations.AddStep(rotation.id, { id = "spell:" .. BOOKS.WARLOCK[#rotation.steps % #BOOKS.WARLOCK + 1] })) end
	end
	advance(0.5)
	local bare = gates()
	for _, rotation in ipairs(Rotations.List()) do
		for i = 1, #rotation.steps do
			local list = {}
			while #list < 3 do
				k = k % #all + 1
				local value = all[k].value
				if value ~= rotation.steps[i].when and (rotation.steps[i].when ~= "one") then list[#list + 1] = value end
				if #list > 1 and list[#list] == Rotations.Opposite(list[#list - 1]) then list[#list] = nil end
			end
			assert(Rotations.SetAlso(rotation.id, i, list))
		end
	end
	advance(0.5)
	check(gates() - bare < 120, "a full setup: at most one gate per condition: " .. gates() - bare)
	become("WARLOCK")

	issecretvalue, C_CurveUtil, C_StringUtil, Enum.LuaCurveType = real, nil, nil, nil
	UnitHealthPercent, UnitPowerPercent, UnitThreatSituation, UnitIsPlayer, UnitPowerType, UnitCreatureType, Frame.CreateFontString = nil, nil, nil, nil, nil, nil, nil
	BOOKS.ROGUE[#BOOKS.ROGUE] = nil
end

---------------------------------------------------------------------------------------------------------------------
-- Repair
do
	local function repaired(rotations)
		local db, fixes = { chars = { Ann = { rotations = rotations, cells = { pad = { P1 = { T = { id = "rotation:9", name = "Gone" } } } } } } }, {}
		Rotations.Repair(db, function(what) fixes[#fixes + 1] = what end)
		return db.chars.Ann.rotations, fixes, db.chars.Ann
	end
	local good = { nextId = 3, list = { { id = 2, name = "A", icon = 5, hunt = true, inForm = true, steps = { { id = 172, name = "Corruption", when = "keep", also = { "boss", "!combat" } } } } } }
	local after, fixes = repaired(good)
	check(#fixes == 0 and table.concat(after.list[1].steps[1].also, " ") == "boss !combat" and after.list[1].hunt == true and after.list[1].inForm == true and after.list[1].icon == 5, "Repair leaves good ones alone: " .. table.concat(fixes, ", "))
	after, fixes = repaired({ nextId = 2, list = { { id = 1, name = "A", steps = { { id = 686, name = "Shadow Bolt", when = "pull", also = "quick" }, { id = 686, name = "Shadow Bolt", when = "quick", also = "pull" } } } } })
	local two = after.list[1].steps
	check(two[1].when == "pull" and two[2].when == "quick" and two[1].also == nil and two[2].also == nil and #fixes == 2, "pull and quick: kept as a first condition, dropped as a second: " .. table.concat(fixes, ", "))
	-- The one condition older versions saved, and lists that aren't right.
	after, fixes = repaired({ nextId = 2, list = { { id = 1, name = "A", steps = { { id = 686, name = "Shadow Bolt", when = "ready", also = "boss" } } } } })
	check(#fixes == 0 and #after.list[1].steps[1].also == 1 and after.list[1].steps[1].also[1] == "boss" and Rotations.Label("boss") == "Boss or elite", "an old single condition becomes a list, boss still means a boss or an elite")
	local function also(value, when)
		local got, fixed = repaired({ nextId = 2, list = { { id = 1, name = "A", steps = { { id = 686, name = "Shadow Bolt", when = when or "ready", also = value } } } } })
		return table.concat(got.list[1].steps[1].also or { "none" }, " "), #fixed
	end
	for _, one in ipairs({
		{ { "combat", "!combat", "pet" }, "combat pet" }, { { "!aggro", "aggro" }, "!aggro" }, { { "pet", "pet" }, "pet" }, { { "nope", "thp:20", 5, "thp:21" }, "thp:20" },
		{ { "combat", "group", "pet", "moving" }, "combat group pet" }, { { "many:3", "pet" }, "pet", "one" }, { 5, "none" }, { "nope", "none" }, { { "nope" }, "none" },
	}) do
		local got, fixed = also(one[1], one[3])
		check(got == one[2] and fixed == 1, "Repair, further conditions: " .. got .. ", wanted " .. one[2])
	end
	local got, fixed = also({})
	check(got == "none" and fixed == 0, "an empty list is none")
	local _, broken, char = repaired("nonsense")
	check(char.rotations == nil and #broken == 1 and char.cells.pad.P1.T.id == "rotation:9", "a broken store goes; a binding to a rotation that isn't there stays")
	after, fixes = repaired({ nextId = 1, list = {
		{ id = 4, name = "|cff", icon = {}, hunt = 1, inForm = 1, steps = { { id = 172, name = 5, when = "nope", also = "keep" }, "x", { id = "y" }, { id = 686, when = "many:2", also = "many:3" } } },
		{ id = 4, name = "Twice", steps = {} }, { id = "a" }, 7, { id = 5 },
	} })
	local first = after.list[1]
	check(#after.list == 2 and first.name == "cff" and first.icon == nil and first.hunt == nil and first.inForm == nil and after.nextId == 6, "names, icons, ids and the next id")
	check(#first.steps == 2 and first.steps[1].when == "ready" and first.steps[1].also == nil and first.steps[1].name == nil and first.steps[2].when == "many:2" and first.steps[2].also == nil, "steps and conditions")
	check(after.list[2].name == "Rotation 5" and #after.list[2].steps == 0 and #fixes > 5, "missing fields get defaults")
	check(#repaired({ list = 3 }).list == 0, "a list that isn't one")
end

check(not broke, "no apply failed: " .. tostring(broke))
io.stdout:write("rotations_spec: " .. checks .. " checks passed\n")
