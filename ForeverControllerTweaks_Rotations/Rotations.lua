-- Forever Controller Tweaks rotations: a list of spells on one button. Each press casts the first ones that are due;
-- nothing is ever cast without a press. Per character, on any routed cell (Face.lua) or touch button (Touch.lua) that
-- holds the entry "rotation:<id>".
--
-- Storage: ns.db.chars[char].rotations = { nextId, list = { { id, name, icon, hunt, inForm, steps = { { id = <spell id>, name,
-- when, also } } } } }. A step's spell goes by name to the highest rank known; one the character doesn't know is kept
-- and skipped. hunt: true targets the next enemy when a fight leaves none. inForm: true keeps a druid's other
-- spells from ending a form, also with no cat or bear spell in the list. when, one of:
--   ready         off cooldown, usable and in range (which every other one needs too)
--   keep, self    its debuff isn't on the target, its buff isn't on the player; keep on a seal of Lists.JUDGED: what its
--                 Judgement leaves isn't on the target (judgeFirst)
--   proc:<id>     that buff is on the player
--   cp:<n>        n combo points; a finisher that leaves an effect also waits until that is gone
--   many:<n>, one n enemies or more, not more than one
--   rage, open, kick, boss   30 rage, once per fight, the target is casting, a boss or elite
--   pull, quick   before the fight, once; its cast takes under a third of its normal time
-- also: a second one, from cp, many, one, rage, kick and boss; both must be true.
--
-- Addon code may not read auras in a fight, and secure code can't read them at all, but secure code can ask whether a
-- frame is under the mouse. The game's own aura container shows a slot while an aura it filters for is up, so:
--   a light is a holder with such a container, whose slot carries a cover larger than the screen: aura up, holder
--   under the mouse. Its container can be told which unit to watch in a fight too.
--   a gate is three lights for any aura at all (a buff on the player, a debuff on the target, a debuff on the
--   player). Watching the real units it is on, watching a unit nobody has it is off: that carries a yes or no from here
--   into secure code. With no aura on anyone no light can come on: every gate reads as off, so the press can't know a
--   cooldown is running and moves down the list sooner (BLIND_MOST).
--
-- One protected frame (ForeverControllerTweaksRotation) holds each rotation as attributes: r<id>n steps, r<id>u hunt,
-- and per step i r<id>t<i> its macro line, f<i> a macro condition to meet, l<i> its light and k<i> whether that must be
-- "on" or "off", w<i> and a<i> gates that must be on, c<i> the gate that closes it, e<i> only swings after it (a spell due
-- again at once), h<i> channeled, x<i> cast on the next swing, j<i> a seal to be judged, b<i> never below such a seal in one
-- text. Its frame refs: l<n> the lights, g<n>-<1..3> the gates'.
--   _press(id) returns the macro text of one press. The button that was pressed sets it on itself: the game drops a macro
--              that clicks a button running another macro.
--   _lit(n)    whether gate n is on.
local ns = ForeverControllerTweaks
local Lists = ns.RotationLists
local Rotations = {}
ns.Rotations = Rotations

local MAX_ROTATIONS, MAX_STEPS, NAME_MAX = 20, 20, 24
Rotations.MAX_ROTATIONS, Rotations.MAX_STEPS, Rotations.NAME_MAX = MAX_ROTATIONS, MAX_STEPS, NAME_MAX
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local COMBAT = "Controller Tweaks changes rotations out of combat only."
local NONE = {}
local SHOWN = {
	ready = "When ready", keep = "Keep on target", self = "Keep on me", one = "1 enemy", rage = "30+ rage",
	open = "Once per fight", pull = "To start a fight", quick = "When nearly instant", kick = "Target is casting", boss = "Boss or elite",
}
-- The further conditions, up to Rotations.MAX_ALSO of them, each also as its opposite with a "!" before it: what they are called, the
-- numbers they come with, and the macro condition of those a press looks up by itself. boss is a boss or an elite: that is
-- what saved rotations mean by it.
Rotations.MAX_ALSO = 3
local ALSO = {
	combat = { "In a fight", "Out of a fight", macro = "combat" }, group = { "In a group", "Not in a group", macro = "group" },
	stealth = { "Stealthed", "Not stealthed", macro = "stealth" }, pet = { "I have a pet out", "No pet out", macro = "pet" },
	moving = { "While moving", "Standing still" }, aggro = { "I have aggro", "I don't have aggro" },
	hp = { "My health under %d%%", "My health %d%% or more", numbers = { 30, 50, 80 } },
	mana = { "My power under %d%%", "My power %d%% or more", numbers = { 20, 50, 80 } },
	cp = { "%d+ combo points", "Fewer than %d combo points", numbers = { 1, 2, 3, 4, 5 } }, rage = { "30+ rage", "Under 30 rage" },
	kick = { "Target is casting", "Target isn't casting" }, boss = { "Boss or elite", "Normal enemy" }, elite = { "Elite", "Not an elite" }, skull = { "Boss", "Not a boss" },
	player = { "Target is a player", "Target isn't a player" }, caster = { "Target is a caster", "Target isn't a caster" },
	thp = { "Target health under %d%%", "Target health %d%% or more", numbers = { 20, 35, 50, 80 } },
	kind = {
		"Target is %s", "Target isn't %s", numbers = { 1, 2, 3, 4, 5, 6, 7, 9 },
		names = { "a Beast", "Dragonkin", "a Demon", "an Elemental", "a Giant", "Undead", "a Humanoid", [9] = "Mechanical" },
	},
	many = { "%d+ enemies", "Fewer than %d enemies", numbers = { 2, 3, 4, 5 } }, one = { "1 enemy", "More than 1 enemy" },
}
-- Seconds. The game takes up to half a second of a spell early, so RECAST ahead of an effect's end loses nothing.
-- GCD is the game's 1.5 and a margin for the way of a cast to the server and back.
local GCD, RECAST, REFUSED_AFTER, IMMUNE, SETTLE = 1.6, 0.4, 0.3, 20, 0.12
-- An effect shows a moment after its cast; a cast longer than the global cooldown could go out twice in between.
-- SHOWING: for the icon and for a Judgement, how long the light of it can take.
local LANDING, SHOWING = 0.5, 1
-- For the icon: the global cooldown without GCD's margin, and how long a change that nothing explains must last.
local ICON_GCD, HOLD = 1.5, 0.15
local TICK, COUNT_EVERY = 0.1, 0.25
-- At the edge of range the answer changes with every step, and nameplates go when the camera turns.
local FAR_AFTER, COUNT_HOLD = 0.3, 2
-- How long before or after a press the game's reason belongs to it.
local REASON_WITHIN = 0.5
-- How many presses in a row may start with the same step before the next one gets a turn.
local LEAST_MOST, MOST_MOST, BLIND_MOST = 5, 40, 2

-- A value the game keeps secret in a fight raises an error when compared, joined or used as a key: it reads as nil here,
-- "the game didn't say".
local function plain(value)
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end
local function call(fn, ...)
	if not fn then return end
	local ok, a, b, c, d, e = pcall(fn, ...)
	if ok then return a, b, c, d, e end
end
local function ask(fn, ...) return plain((call(fn, ...))) end

local function rotationOf(id) return tonumber(tostring(id):match("^rotation:(%d+)$")) end
local function family(value) return tostring(value):match("^!?(%a+)") end
-- Two conditions of one kind never go together: "3+ enemies" and "1 enemy" can't both be true.
local function kindOf(value) return family(value) == "one" and "many" or family(value) end

---------------------------------------------------------------------------------------------------------------------
-- Spells

local function nameOf(id) return ask(C_Spell.GetSpellName, id) end

-- What the character casts for a spell id: its highest known rank, by name; nil when the character doesn't know it.
local function known(id, name)
	name = nameOf(id) or name
	local info = name and call(C_Spell.GetSpellInfo, name)
	if info and info.spellID then return info, name end
end

-- Seconds, nil when the game doesn't tell.
local function baseCooldown(id)
	local ms = ask(GetSpellBaseCooldown or C_Spell.GetSpellBaseCooldown, id)
	return ms and ms / 1000
end
local function class() return (select(2, call(UnitClass, "player"))) end

-- { [spell name] = true } for a list of ids, any rank.
local function named(ids)
	local out = {}
	for _, id in ipairs(ids) do
		local name = nameOf(id)
		if name then out[name] = true end
	end
	return out
end

local function setOf(ids)
	local out = {}
	for _, id in ipairs(ids) do out[id] = true end
	return out
end

-- The stance bar's place of a form or stance, given by spell ids.
local function formIndex(ids)
	for i = 1, ask(GetNumShapeshiftForms) or 0 do
		local _, _, _, here = call(GetShapeshiftFormInfo, i)
		for _, id in ipairs(ids) do if plain(here) == id then return i end end
	end
end

-- The stance bar's places a druid's caster spells would leave, as a macro condition writes them; nil without any.
local function leftForms()
	local out, moonkin = {}, formIndex(Lists.CASTER_FORM)
	for i = 1, ask(GetNumShapeshiftForms) or 0 do if i ~= moonkin then out[#out + 1] = i end end
	return out[1] and table.concat(out, "/")
end

local function firstKnown(ids)
	for _, id in ipairs(ids or NONE) do
		local info = known(id)
		if info then return info.spellID end
	end
end

-- Lists.lua by spell name; made again with every apply, as a name can be missing until the game has loaded it.
local facts
local function learn()
	facts = { swing = named(Lists.SWING), channel = named(Lists.CHANNEL), ground = named(Lists.GROUND), cat = named(Lists.CAT), bear = named(Lists.BEAR), catForm = formIndex(Lists.CAT_FORM), bearForm = formIndex(Lists.BEAR_FORM), leftForms = leftForms(), anyForm = named(Lists.ANY_FORM), selfFinisher = named(Lists.SELF_FINISHERS), again = {}, dots = {}, shared = {}, together = {}, judged = {}, seals = named(Lists.SEALS), judgement = nameOf(Lists.JUDGEMENT), rage = firstKnown(Lists.RAGE[class()]) }
	for id, seconds in pairs(Lists.AGAIN) do facts.again[nameOf(id) or id] = seconds end
	for id in pairs(Lists.DOTS) do
		local name = nameOf(id)
		if name then
			facts.dots[name] = facts.dots[name] or {}
			facts.dots[name][id] = true
		end
	end
	for _, ids in ipairs(Lists.SHARED) do
		local set = setOf(ids)
		for name in pairs(named(ids)) do facts.shared[name] = set end
	end
	for _, def in ipairs(Lists.JUDGED) do for name in pairs(named(def.seals)) do facts.judged[name], facts.seals[name] = def, true end end
	for _, ids in ipairs(Lists.ONE_COOLDOWN) do
		local names = named(ids)
		for name in pairs(names) do facts.together[name] = names end
	end
end

-- A spell's cast time now, in milliseconds; nil when the game doesn't tell. slowest: the longest one seen, by id. Made
-- anew with new spells and talents.
local slowest = {}
local function castTime(name, id)
	local info = plain(call(C_Spell.GetSpellInfo, name))
	local now = info and plain(info.castTime)
	if now then slowest[id] = math.max(slowest[id] or 0, now) end
	return now
end
ns.On("SPELLS_CHANGED", function() slowest = {} end)

local function defaultWhen(id, name)
	learn()
	if facts.dots[name] or facts.shared[name] then return "keep" end
	if ask(C_Spell.IsSpellHelpful, id) and not ask(C_Spell.IsSpellHarmful, id) and (baseCooldown(id) or 0) == 0 then return "self" end
	return "ready"
end

---------------------------------------------------------------------------------------------------------------------
-- Storage

local function store(create)
	local char = ns.db and ns.Face and ns.Face.CharDB()
	if not char then return end
	if create and type(char.rotations) ~= "table" then char.rotations = { nextId = 1, list = {} } end
	return type(char.rotations) == "table" and char.rotations or nil
end

function Rotations.List()
	local rotations = store()
	return rotations and rotations.list or NONE
end

function Rotations.Get(id)
	for _, rotation in ipairs(Rotations.List()) do
		if rotation.id == id then return rotation end
	end
end

-- { id, name, icon } of the spell a step casts for this character, nil when it isn't known.
function Rotations.Resolve(step)
	local info, name = known(step.id, step.name)
	return info and { id = info.spellID, name = name, icon = info.iconID }
end

function Rotations.Icon(rotation)
	if rotation.icon then return rotation.icon end
	local first = rotation.steps[1]
	return first and ask(C_Spell.GetSpellTexture, first.id) or QUESTION
end

-- The icon of the step the next press would cast, or of the one that is ready next, by what the addon knows (think); nil
-- for a rotation this character doesn't have. Asked for every frame (Glyphs.lua): nothing but the lookup belongs here.
local icons, lives, afters, waits = {}, {}, {}, {}
function Rotations.LiveIcon(id) return icons[id] end
-- The id of the spell that icon is, nil while it is the rotation's own.
function Rotations.LiveSpell(id) return lives[id] end
-- Whether that spell can't go out with the next cast: it is ready later, lacks its cost or is only the last one shown.
function Rotations.LiveWaiting(id) return waits[id] or false end
-- The icon of the next different spell after that one, or the same one when no other comes soon. nil without a spell.
function Rotations.AfterIcon(id) return afters[id] end

local function title(rotation) return "Rotation: " .. rotation.name end

-- The catalog entries of the Rotations category (Actions.lua).
function Rotations.Entries()
	local out = {}
	for _, rotation in ipairs(Rotations.List()) do
		out[#out + 1] = { id = "rotation:" .. rotation.id, category = "Rotations", name = title(rotation), icon = Rotations.Icon(rotation), kind = "rotation", payload = rotation.id }
	end
	return out
end

-- Every stored binding of one character that holds a rotation, on cells and touch buttons. fn(entry, id): true drops it,
-- with the page list, row or button it leaves empty.
local function eachBinding(char, fn)
	local function drop(entry)
		local id = ns.Cells.IsEntry(entry) and rotationOf(entry.id)
		return id and fn(entry, id)
	end
	for _, rows in pairs(type(char.cells) == "table" and char.cells or NONE) do
		ns.Cells.EachCell(rows, function(code, layer, entry, page)
			if not drop(entry) then return end
			local row = rows[code]
			if page then row[layer][page] = nil end
			if not page or not next(row[layer]) then row[layer] = nil end
			if not next(row) then rows[code] = nil end
		end)
	end
	for _, bars in pairs(type(char.touchBars) == "table" and char.touchBars or NONE) do
		for _, list in pairs(type(bars) == "table" and bars or NONE) do
			for i, layers in pairs(type(list) == "table" and list or NONE) do
				for layer, entry in pairs(type(layers) == "table" and layers or NONE) do if drop(entry) then layers[layer] = nil end end
				if type(layers) == "table" and not next(layers) then list[i] = nil end
			end
		end
	end
end

-- How many of this character's bindings run this rotation (the delete confirmation says so).
function Rotations.BindingCount(id)
	local n = 0
	eachBinding(ns.Face.CharDB(), function(_, other) if other == id then n = n + 1 end end)
	return n
end

local apply

-- Every edit: the bindings' own copy of the name and icon follows, the secure attributes are written, the catalog and
-- the panels redraw. A binding to a rotation this character doesn't have stays as it is: it does nothing.
local function changed()
	eachBinding(ns.Face.CharDB(), function(entry, id)
		local rotation = Rotations.Get(id)
		if rotation then entry.name, entry.icon, entry.kind = title(rotation), Rotations.Icon(rotation), "rotation" end
	end)
	apply()
	ns.Fire("FCT_ROTATIONS_CHANGED")
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

-- The rotation to edit and, with i, its step; nil and a reason when it can't be edited now.
local function editable(id, i)
	if InCombatLockdown() then return nil, COMBAT end
	if not ns.db then return nil, "not loaded yet" end
	if id == nil then return true end
	local rotation = Rotations.Get(id)
	if not rotation then return nil, "unknown rotation " .. tostring(id) end
	if i ~= nil and not rotation.steps[i] then return nil, "unknown spell " .. tostring(i) end
	return rotation, i and rotation.steps[i]
end

local function cleanName(name)
	name = tostring(name or ""):gsub("[%c|]", ""):gsub("^%s+", ""):gsub("%s+$", "")
	return name:sub(1, NAME_MAX)
end

local function fits(def)
	for _, id in ipairs(def.needs or NONE) do if not known(id) then return false end end
	return not firstKnown(def.without)
end

-- A list's steps for this character: only the spells it knows.
local function stepsOf(defs)
	local steps = {}
	for _, def in ipairs(defs) do
		local info, spell = known(def[1])
		if info and fits(def) then steps[#steps + 1] = { id = def[1], name = spell, when = def[2], also = def[3] and { def[3] } } end
	end
	return steps
end

-- What a new rotation can start from: My spells, then every ready-made list of the class, as { key, name, tip, icon,
-- missing }. missing: the main spell's name while the character doesn't know it; true for My spells without any.
function Rotations.Available()
	local first = stepsOf(Lists.MINE[class()] or NONE)[1]
	local out = { { key = "mine", name = "My spells", tip = "Made from the spells you know now. Change it as you like.", icon = first and ask(C_Spell.GetSpellTexture, first.id) or QUESTION, missing = not first or nil } }
	for _, list in ipairs(Lists.READY[class()] or NONE) do
		local id = list.spell
		out[#out + 1] = { key = list.key, name = list.name, tip = list.tip, icon = ask(C_Spell.GetSpellTexture, id) or QUESTION, missing = not known(id) and (nameOf(id) or "its main spell") or nil }
	end
	return out
end

-- Why a list can't be used yet, nil when it can.
function Rotations.Missing(list)
	local missing = list.missing
	if missing == true then return "You don't know any of its spells yet." end
	return missing and ("Learn %s first."):format(missing)
end

-- A new rotation: a list's known spells (Available), or empty without a key. Returns the rotation, or nil and a reason.
function Rotations.New(listKey)
	local ok, err = editable()
	if not ok then return nil, err end
	local rotations = store(true)
	if not rotations then return nil, "no character yet" end
	if #rotations.list >= MAX_ROTATIONS then return nil, ("You have %d rotations, the most there can be. Delete one first."):format(MAX_ROTATIONS) end
	local made
	for _, list in ipairs(Rotations.Available()) do if list.key == listKey then made = list end end
	if listKey and not made then return nil, "unknown list " .. tostring(listKey) end
	local why = made and Rotations.Missing(made)
	if why then return nil, why end
	local defs = listKey == "mine" and Lists.MINE[class()] or NONE
	for _, list in ipairs(Lists.READY[class()] or NONE) do if list.key == listKey then defs = list.steps end end

	local taken, base, n = {}, made and made.name or "Rotation", 1
	for _, rotation in ipairs(rotations.list) do taken[rotation.name] = true end
	local name = base
	while taken[name] do
		n = n + 1
		name = base .. " " .. n
	end
	-- A binding kept from a rotation that is gone must not wake up as this one.
	local id = rotations.nextId
	while Rotations.BindingCount(id) > 0 do id = id + 1 end
	local rotation = { id = id, name = name, inForm = defs.inForm, steps = stepsOf(defs) }
	rotations.nextId = id + 1
	rotations.list[#rotations.list + 1] = rotation
	changed()
	return rotation
end

function Rotations.Rename(id, name)
	local rotation, err = editable(id)
	if not rotation then return nil, err end
	name = cleanName(name)
	if name == "" then return nil, "A rotation needs a name." end

	rotation.name = name
	return changed()
end

-- Deletes this character's rotation and every binding of its that runs it.
function Rotations.Delete(id)
	local rotation, err = editable(id)
	if not rotation then return nil, err end

	local list = store().list
	for i = #list, 1, -1 do if list[i] == rotation then table.remove(list, i) end end
	eachBinding(ns.Face.CharDB(), function(_, other) return other == id end)
	return changed()
end

-- entry: a spell from the catalog (Actions.lua), one rank or the group.
function Rotations.AddStep(id, entry)
	local rotation, err = editable(id)
	if not rotation then return nil, err end
	if #rotation.steps >= MAX_STEPS then return nil, ("A rotation holds %d spells."):format(MAX_STEPS) end
	local kind, value = tostring(entry and entry.id):match("^(%a+):(.+)$")
	local info = kind == "spellgroup" and call(C_Spell.GetSpellInfo, value)
	local spell = info and info.spellID or kind == "spell" and tonumber(value)
	local name = spell and nameOf(spell)
	if not name then return nil, "Only spells go in a rotation." end

	rotation.steps[#rotation.steps + 1] = { id = spell, name = name, when = defaultWhen(spell, name) }
	return changed()
end

function Rotations.RemoveStep(id, i)
	local rotation, step = editable(id, i)
	if not rotation then return nil, step end

	table.remove(rotation.steps, i)
	return changed()
end

function Rotations.MoveStep(id, from, to)
	local rotation, step = editable(id, from)
	if not rotation then return nil, step end
	if not rotation.steps[to] then return nil, "unknown place " .. tostring(to) end

	table.insert(rotation.steps, to, table.remove(rotation.steps, from))
	return changed()
end

local function validWhen(value)
	if type(value) ~= "string" then return false end
	return SHOWN[value] ~= nil or value:find("^proc:%d+$") ~= nil or value:find("^cp:[1-5]$") ~= nil or value:find("^many:[2-5]$") ~= nil
end
local function validAlso(value)
	local kind, n = tostring(value):match("^!?(%a+):?(%d*)$")
	local def = ALSO[kind]
	if type(value) ~= "string" or not def then return false end
	if not def.numbers then return n == "" and not value:find(":", 1, true) end
	for _, number in ipairs(def.numbers) do if n == tostring(number) then return true end end
	return false
end
function Rotations.Opposite(value) return value:match("^!(.+)$") or "!" .. value end

-- A list of further conditions as it can be saved beside a first one, nil for none; and the first one that had to go.
local function cleanAlso(list, when)
	local out, has, bad = {}, {}, nil
	for _, value in ipairs(list) do
		if validAlso(value) and kindOf(value) ~= kindOf(when) and not has[value] and not has[Rotations.Opposite(value)] and #out < Rotations.MAX_ALSO then
			out[#out + 1], has[value] = value, true
		else
			bad = bad or value
		end
	end
	return out[1] and out or nil, bad
end

function Rotations.SetWhen(id, i, value)
	local rotation, step = editable(id, i)
	if not rotation then return nil, step end
	if not validWhen(value) then return nil, "unknown condition " .. tostring(value) end

	step.when = value
	step.also = cleanAlso(step.also or NONE, value)
	return changed()
end

-- list: the further conditions, all of which must hold; nil for none.
function Rotations.SetAlso(id, i, list)
	local rotation, step = editable(id, i)
	if not rotation then return nil, step end
	if #(list or NONE) > Rotations.MAX_ALSO then return nil, ("A spell takes %d further conditions. Untick one first."):format(Rotations.MAX_ALSO) end
	local also, bad = cleanAlso(list or NONE, step.when)
	if bad ~= nil then return nil, "unknown second condition " .. tostring(bad) end

	step.also = also
	return changed()
end

-- on: a press in a fight without a living target takes the next enemy first.
function Rotations.SetHunt(id, on)
	local rotation, err = editable(id)
	if not rotation then return nil, err end

	rotation.hunt = on and true or nil
	return changed()
end

-- A condition as the player reads it.
function Rotations.Label(value)
	local kind, n = tostring(value):match("^(%a+):(%d+)$")
	if kind == "proc" then return "With " .. (nameOf(tonumber(n)) or "a buff") end
	if SHOWN[value] then return SHOWN[value] end
	local def = validAlso(value) and ALSO[family(value)]
	if not def then return tostring(value) end
	local text = def[value:sub(1, 1) == "!" and 2 or 1]
	if family(value) == "mana" then text = text:gsub("power", ({ WARRIOR = "rage", ROGUE = "energy" })[class()] or "mana") end
	n = value:match("%d+$")
	return text:format(def.names and def.names[tonumber(n)] or n)
end

local function choices(values, current)
	local out, listed = {}, {}
	if current then values[#values + 1] = current end
	for _, value in ipairs(values) do
		if not listed[value] then out[#out + 1] = { value = value, label = Rotations.Label(value) } end
		listed[value] = true
	end
	return out
end

local function countValues(out)
	local mine = class()
	if mine == "ROGUE" or mine == "DRUID" then for n = 1, 5 do out[#out + 1] = "cp:" .. n end end
	for n = 2, 5 do out[#out + 1] = "many:" .. n end
	out[#out + 1] = "one"
	if mine == "WARRIOR" or mine == "DRUID" then out[#out + 1] = "rage" end
end

-- Whether "keep" on this step's spell waits for what its Judgement leaves (Lists.JUDGED).
function Rotations.IsJudged(step)
	local name = nameOf(step.id) or step.name
	for _, def in ipairs(Lists.JUDGED) do if named(def.seals)[name] then return true end end
	return false
end

-- The first conditions that make sense for a step's spell, as { value, label }; the one it has is always among them.
function Rotations.Conditions(step)
	local out, name = { "ready" }, nameOf(step.id) or step.name
	if ask(C_Spell.IsSpellHarmful, step.id) ~= false or Rotations.IsJudged(step) then out[#out + 1] = "keep" end
	if ask(C_Spell.IsSpellHelpful, step.id) ~= false then out[#out + 1] = "self" end
	for _, proc in ipairs(Lists.PROCS[class()] or NONE) do
		if proc[2] == true or named(proc[2])[name] then out[#out + 1] = "proc:" .. proc[1] end
	end
	castTime(step.id, step.id)
	if (slowest[step.id] or 0) > 0 then out[#out + 1] = "quick" end
	countValues(out)
	if ask(C_Spell.IsSpellHarmful, step.id) ~= false then out[#out + 1] = "pull" end
	for _, value in ipairs({ "open", "kick", "boss" }) do out[#out + 1] = value end
	return choices(out, step.when)
end

-- The further ones in the menu's order, each with its opposite, as { value, label, group }: none of the first one's kind, and
-- "1 enemy" is the opposite of "2+ enemies".
function Rotations.AlsoConditions(step)
	local mine, out = class(), {}
	local points, rage = mine == "ROGUE" or mine == "DRUID", mine == "WARRIOR" or mine == "DRUID"
	for _, group in ipairs({
		{ "me", "aggro", "hp", "mana", rage and "rage" or false, points and "cp" or false, "moving", "stealth", "pet", "group" },
		{ "target", "thp", "kick", "boss", "elite", "skull", "caster", "player", "kind" },
		{ "fight", "combat", "many", "one" },
	}) do
		for i = 2, #group do
			local kind = group[i]
			for _, n in ipairs(kind and kindOf(kind) ~= kindOf(step.when) and (ALSO[kind].numbers or { "" }) or NONE) do
				local value = kind .. (n ~= "" and ":" .. n or "")
				out[#out + 1] = { value = value, label = Rotations.Label(value), group = group[1] }
				if kind ~= "one" and value ~= "many:2" then out[#out + 1] = { value = "!" .. value, label = Rotations.Label("!" .. value), group = group[1] } end
			end
		end
	end
	return out
end

local function repairSteps(rotation, path, fix)
	local steps = {}
	if type(rotation.steps) ~= "table" then fix(path .. ".steps") end
	for i, step in ipairs(type(rotation.steps) == "table" and rotation.steps or NONE) do
		if #steps >= MAX_STEPS or type(step) ~= "table" or type(step.id) ~= "number" then
			fix(path .. ".steps." .. i)
		else
			if type(step.name) ~= "string" then step.name = nil end
			if not validWhen(step.when) then
				step.when = "ready"
				fix(path .. ".steps." .. i .. ".when")
			end
			-- Up to 1.5.8 it was one condition, not a list.
			local also = step.also
			if type(also) == "string" then also = { also } end
			local clean, bad = cleanAlso(type(also) == "table" and also or NONE, step.when)
			step.also = clean
			if bad ~= nil or also ~= nil and type(also) ~= "table" then fix(path .. ".steps." .. i .. ".also") end
			steps[#steps + 1] = step
		end
	end
	rotation.steps = steps
end

-- Every character's rotations into the shape above: broken ones are dropped, missing fields get their defaults, ids stay
-- unique. Bindings to a rotation that isn't there are kept. fix(path) per repair.
function Rotations.Repair(db, fix)
	for who, char in pairs(type(db.chars) == "table" and db.chars or NONE) do
		local rotations, base = type(char) == "table" and char.rotations, "chars." .. tostring(who) .. ".rotations"
		if rotations and type(rotations) ~= "table" then
			char.rotations = nil
			fix(base)
		elseif rotations then
			local list, seen, top = {}, {}, 0
			if type(rotations.list) ~= "table" then fix(base .. ".list") end
			for i, rotation in ipairs(type(rotations.list) == "table" and rotations.list or NONE) do
				local id = type(rotation) == "table" and rotation.id
				if type(id) ~= "number" or id < 1 or id % 1 ~= 0 or seen[id] or #list >= MAX_ROTATIONS then
					fix(base .. ".list." .. i)
				else
					local path, name = base .. "." .. id, type(rotation.name) == "string" and cleanName(rotation.name) or ""
					if name == "" or name ~= rotation.name then
						rotation.name = name ~= "" and name or "Rotation " .. id
						fix(path .. ".name")
					end
					if rotation.icon ~= nil and type(rotation.icon) ~= "string" and type(rotation.icon) ~= "number" then
						rotation.icon = nil
						fix(path .. ".icon")
					end
					rotation.hunt = rotation.hunt == true or nil
					rotation.inForm = rotation.inForm == true or nil
					repairSteps(rotation, path, fix)
					seen[id], top, list[#list + 1] = true, math.max(top, id), rotation
				end
			end
			rotations.list = list
			if type(rotations.nextId) ~= "number" or rotations.nextId % 1 ~= 0 or rotations.nextId <= top then
				rotations.nextId = top + 1
				fix(base .. ".nextId")
			end
		end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- The secure press

local LIT = [[
	local n = ...
	for k = 1, 3 do
		local light = self:GetFrameRef("g" .. n .. "-" .. k)
		if light and light:IsUnderMouse(true) then return true end
	end
	return false
]]

-- Two walks: which steps are due, then the lines of one press from the first of them down. The game stops a macro at a
-- line it refuses, so a first step that never goes out would hold up everything under it: after ps-most presses with the
-- same one and no cast in between (gate 2 changes with every cast, target and fight) the walk starts one further down, then
-- two. Presses during a cast or the global cooldown (gate 3) don't count. With no aura on anyone to light the gates, in a
-- fight, a new target doesn't start the count again and those presses do count.
local PRESS = [[
	local id = tostring((...))
	local p = "r" .. id
	local n = self:GetAttribute(p .. "n")
	if not n or PlayerIsChanneling() then return "" end

	local due, count, head = ",", 0, nil
	for i = 1, n do
		local ok = self:GetAttribute(p .. "t" .. i) ~= nil
		local form = ok and self:GetAttribute(p .. "f" .. i)
		if form and SecureCmdOptionParse(form) ~= "1" then ok = false end
		local kind = ok and self:GetAttribute(p .. "k" .. i)
		if kind then
			local light = self:GetFrameRef("l" .. self:GetAttribute(p .. "l" .. i))
			local lit = light and light:IsUnderMouse(true) or false
			if lit ~= (kind == "on") then ok = false end
		end
		local when = ok and self:GetAttribute(p .. "w" .. i)
		if when and not self:RunAttribute("_lit", when) then ok = false end
		for k = 1, 3 do
			local also = ok and self:GetAttribute(p .. "a" .. k .. "-" .. i)
			if also and not self:RunAttribute("_lit", also) then ok = false end
		end
		local shut = ok and self:GetAttribute(p .. "c" .. i)
		if shut and self:RunAttribute("_lit", shut) then ok = false end
		if ok then
			due = due .. i .. ","
			count = count + 1
			head = head or i
		end
	end

	local beat = self:RunAttribute("_lit", 2) and 1 or 0
	local tries, skip = 1, 0
	local most = self:RunAttribute("_lit", 1) and self:GetAttribute("ps-most") or self:GetAttribute("ps-blind")
	local first = id .. "-" .. (head or 0)
	if self:GetAttribute("ps-first") == first and self:GetAttribute("ps-beat") == beat then tries = self:GetAttribute("ps-tries") + (self:RunAttribute("_lit", 3) and 0 or 1) end
	self:SetAttribute("ps-first", first)
	self:SetAttribute("ps-beat", beat)
	self:SetAttribute("ps-tries", tries)
	if count > 1 and tries > most then skip = (tries - most) % count end

	local text, swung, order, led, sealed, filled = "", false, 0, nil, nil, nil
	if self:GetAttribute(p .. "u") and SecureCmdOptionParse("[@target,exists,nodead] 0; [combat] 1; 0") == "1" then text = "/targetenemy" end
	for i = 1, n do
		if strfind(due, "," .. i .. ",", 1, true) then
			order = order + 1
			local swing = self:GetAttribute(p .. "x" .. i)
			if order > skip and not (swing and swung) and (swing or not filled) and not (sealed and self:GetAttribute(p .. "b" .. i)) then
				local line = self:GetAttribute(p .. "t" .. i)
				local more = text == "" and line or text .. "\n" .. line
				if strlen(more) > 255 then break end
				text, swung, led, sealed = more, swung or swing, led or i, sealed or self:GetAttribute(p .. "j" .. i)
				if self:GetAttribute(p .. "h" .. i) then break end
				filled = filled or self:GetAttribute(p .. "e" .. i)
			end
		end
	end
	self:CallMethod("OnPress", id, led, count, text)
	return text
]]

-- The state driver looks every 0.2 s and sets state-look whenever it isn't what its conditions say. Giving it another
-- value here makes it set it again: a secure look at the lights five times a second, for the icon and the immune check,
-- which addon code can't take itself.
local LOOK = [[
	if newstate ~= "on" then return end
	self:SetAttribute("state-look", "seen")
	local lit = ","
	for n = 1, self:GetAttribute("ps-lights") or 0 do
		local light = self:GetFrameRef("l" .. n)
		if light and light:IsUnderMouse(true) then lit = lit .. n .. "," end
	end
	if lit ~= self:GetAttribute("ps-lit") then self:SetAttribute("ps-lit", lit) end
]]

local frame = CreateFrame("Frame", "ForeverControllerTweaksRotation", UIParent, "SecureHandlerStateTemplate")
frame:SetSize(1, 1)
function Rotations.Frame() return frame end

-- The last press decisions, gate and icon changes with their reasons: /fct rotlog prints the newest, a logout or /reload
-- saves them all.
local TRACE_MAX, TRACE_PRINT = 200, 40
local trace = {}
Rotations.Trace = trace
local logged
local function log(fmt, ...)
	local line = fmt:format(...)
	if line == logged then return end
	logged = line
	trace[#trace + 1] = ("%.3f "):format(GetTime()) .. line
	if #trace > TRACE_MAX then table.remove(trace, 1) end
end

---------------------------------------------------------------------------------------------------------------------
-- Lights and gates

local WATCH = { buff = { "player", "HELPFUL" }, debuff = { "player", "HARMFUL" }, mine = { "target", "HARMFUL|PLAYER" }, shared = { "target", "HARMFUL" } }
local SLOT = "fct"
-- lights[n] = { container, unit, kind, key, dark, spell }, gates[n] = { [1..3] = light, key, fn, on, tell, why }:
-- tell(why) is its line in the log, why what fn last gave, a reason in words for a gate that closes a spell.
local lights, gates = {}, {}

-- Made out of combat only and never given back: a light keeps its unit and filter, its spells can change.
local function newLight(kind, ref)
	local unit, filter = WATCH[kind][1], WATCH[kind][2]
	local holder = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
	holder:SetSize(1, 1)
	holder:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", -200, -200)
	SecureHandlerSetFrameRef(frame, ref, holder)
	local light = { unit = unit, kind = kind }
	-- A client that refuses any of this leaves the light dark: the press goes on as it does with no aura on anyone.
	local ok, err = pcall(function()
		local container = CreateFrame("AuraContainer", nil, holder, "CustomAuraContainerTemplate, SecureFrameTemplate")
		container:SetSize(1, 1)
		container:SetPoint("CENTER")
		container:SetUnit(unit)
		container:AddAuraSlot(SLOT, filter, { templateNames = { "SecureFrameTemplate" }, initializeFrame = function(slot)
			slot:SetSize(1, 1)
			slot:SetPoint("CENTER", container)
			slot:EnableMouse(false)
			local cover = CreateFrame("Frame", nil, slot, "SecureFrameTemplate")
			cover:SetSize(30000, 30000)
			cover:SetPoint("CENTER", UIParent)
		end })
		light.container = container
	end)
	if not ok then ns.debug("rotations: no light: %s", tostring(err)) end
	return light
end

-- A unit nobody has. Not "none": a container without a unit keeps what it showed last.
local function nobody() return ask(UnitExists, "raidpet40") and "boss8" or "raidpet40" end

-- The game doesn't look again at a "target" container when the target changes, so every look is asked for.
local function watch(light, on)
	local container = light.container
	if not container then return end
	pcall(container.SetUnit, container, on and light.unit or nobody())
	pcall(container.UpdateAllAuras, container)
end
local function watchGate(gate, on) for _, light in ipairs(gate) do watch(light, on) end end

-- Switched while the unit's auras were changing, a container can stay on the old answer: once more, through the other
-- one, a moment later.
local function setGate(gate, why)
	local on, new = not not why, gate.on == nil
	if gate.tell and gate.why ~= why and (on or not new) then log("%s", gate.tell(why)) end
	gate.why = why
	if gate.on == on then return end
	gate.on = on
	watchGate(gate, on)
	C_Timer.After(SETTLE, function()
		watchGate(gate, not gate.on)
		watchGate(gate, gate.on)
	end)
end
local function setDark(light, dark)
	if light.dark == dark then return end
	light.dark = dark
	watch(light, not dark)
	C_Timer.After(SETTLE, function()
		watch(light, light.dark)
		watch(light, not light.dark)
	end)
end

local function watchAll(unit)
	for _, light in ipairs(lights) do if light.key and (not unit or light.unit == unit) then watch(light, not light.dark) end end
	for _, gate in ipairs(gates) do
		for _, light in ipairs(gate.on ~= nil and gate or NONE) do if not unit or light.unit == unit then watch(light, gate.on) end end
	end
end

---------------------------------------------------------------------------------------------------------------------
-- What the addon knows: its own casts, ranges, enemies

-- By spell name, for the session: cooldowns = { at, till }, seen = { first, till } of a cooldown only the game told of,
-- learned = the seconds of one whose length it doesn't tell beforehand, refused = { till, n, immune }, fails, opened
-- (when), landed = { n, at, third (when) }, casts whose effect hasn't been seen yet, aimed = the target a cast was sent
-- at. ends[target][name] = when the effect runs out.
local cooldowns, seen, learned, refused, fails, opened, landed, aimed, ends = {}, {}, {}, {}, {}, {}, {}, {}, {}
-- sentAs[name] = the game's id of that cast: a failure clears aimed only when it is this one's.
local sentAs = {}
-- spells[name], made by apply: { id, name, icon, cast, castAt (when), free = no global cooldown, wait,
-- unknown = its wait isn't known yet, again, range, kinds, gauge, dot, swing, channel, light, lead, near, far, leftAt = when it began to be out of range, shut = why it
-- can't be cast now }. compiled[id] = { id, name, icon, near, far = one of its spells is in range, or out of it, steps =
-- { { i, spell, form, kind, light, when, also = the gates of the further conditions, state = the macro ones among those, shut,
-- filler, stays, once = its condition is used up by its cast, points = by a finisher's, text, seal, hold, opens, why = what
-- hold waits for, after } }, shown = the last spell shown since apply, next, since = a change of the icon that is held back,
-- and from when }, only the steps whose spell is known.
local spells, compiled = {}, {}
local casting, lastCast, sentAt, beat, pressed, active = nil, -10, -10, false, nil, nil
-- lookedAt: when the game was last asked whether that cast still runs. resets: raised by a new target, the end of a fight and
-- new rotations; what a press left running does nothing after it.
local lookedAt, resets = -10, 0
local lit, waiting = {}, false
-- enemies[gauge] = how many are in its range, counted[gauge][n] = when there were last n or more.
local enemies, counted, countedAt = {}, {}, -10
local moving, movedAt = false, -10
-- Why the game last refused a cast, one of REASONS' words.
local reason, reasonAt
-- What last happened that explains another icon, and when.
local cause, causeAt = nil, -10
-- When the next cast can go out, past the global cooldown and the cast under way. heldSince: from when a change of an icon
-- is held back.
local nextAt, heldSince = -10, nil
local function explain(what) cause, causeAt = what, GetTime() end

-- Seals to be judged by name, made by apply: { name, light = its debuff on the target, on = its buff, tries = Judgements
-- of it on this target that left nothing, at = the last one here }. judge: Judgement's spell, able: known, off cooldown and paid for; freshAt: when
-- that or the target last changed, targetAt: the target alone; sealed, sealedAt: the last seal cast.
local toJudge, judge, able, freshAt, targetAt, sealed, sealedAt = {}, nil, false, -10, -10, nil, -10
-- Until a light tells of the new target: LOOK's 0.2 s and a tick.
local FRESH, JUDGE_TRIES = 0.3, 3

-- A fight's GUIDs are secret in some places: then the current target is all there is, until it changes.
local function targetKey() return ask(UnitGUID, "target") or "target" end

local function busy() return casting ~= nil or GetTime() - lastCast < GCD end

-- The game reports a spell as cooling during the global cooldown too, and which of the two it is only holds while
-- SPELL_UPDATE_COOLDOWN is being handled. So its yes counts between casts, and is carried through the next one.
local function cooling(spell, now)
	local name = spell.name
	if spell.wait == 0 and not spell.unknown then return false end
	if spell.wait > 0 and (casting == name or (facts.together[casting] or NONE)[name]) then return true end
	local info = call(C_Spell.GetSpellCooldown, spell.id) or NONE
	local running = plain(info.isActive)
	if running == false then seen[name] = nil end
	-- Its cooldown only starts once something else happens, such as the buff it gave being used.
	if plain(info.isEnabled) == false then
		if spell.wait > 0 then cooldowns[name] = { at = now, till = now + spell.wait } end
		return true
	end
	-- One that began with its last cast and is longer than the global cooldown is the spell's own.
	local from, length = plain(info.startTime), plain(info.duration)
	if spell.unknown and spell.castAt and running and from and length and length > GCD and math.abs(from - spell.castAt) < 1 then
		learned[name], spell.wait, spell.unknown, cooldowns[name] = length, length, nil, { at = from, till = from + length }
	end
	local own = cooldowns[name]
	if own and now < own.till then
		-- Something reset it. The first moments don't count: the game starts a cooldown a little after the cast.
		if running ~= false or spell.again or now - own.at < 2 then return true end
		cooldowns[name] = nil
	end
	if not running or spell.again then return false end
	local last = seen[name]
	-- Sent, not confirmed: the global cooldown already runs.
	if busy() or now - sentAt < 0.5 then return last ~= nil and now < last.till end
	-- A global cooldown nobody told us of looks the same: until it has lasted longer than one, a yes holds for two.
	local first = last and last.first or now
	local till = now - first <= GCD and first + 2 * GCD or spell.wait > 0 and first + spell.wait or now + 2 * GCD
	seen[name] = { first = first, till = till }
	return true
end

-- Whether a spell can't be cast on the move. With its cast time kept secret, the longest one seen has to do.
local function needsStill(spell) return spell.channel or (castTime(spell.name, spell.id) or slowest[spell.id] or 0) > 0 end

-- The kind of creature an enemy target is, read by think; nil when there is none or the game doesn't say.
local targetKind
local function shutBy(spell, now)
	if targetKind and spell.kinds and not spell.kinds[targetKind] then return "wrong kind of target" end
	local out = refused[spell.name]
	if out and now < out.till then return "benched" end
	local land = landed[spell.name]
	if land and now - land.at < LANDING then return "just cast" end
	if cooling(spell, now) then return "cooldown" end
	if ask(C_Spell.IsSpellUsable, spell.id) == false then return "not usable" end
	if moving and needsStill(spell) then return "moving" end
end

-- For each rotation by itself: with all its spells out of range, range closes nothing and its first spell stays first.
local function measure(now)
	local target = ask(UnitExists, "target")
	for _, spell in pairs(spells) do
		local near
		if target and spell.range then near = ask(C_Spell.IsSpellInRange, spell.id, "target") end
		spell.leftAt = near == false and spell.near and (spell.leftAt or now) or nil
		if not spell.leftAt or now - spell.leftAt >= FAR_AFTER then spell.near, spell.far, spell.leftAt = near == true, near == false, nil end
	end
	for _, rotation in pairs(compiled) do
		rotation.near, rotation.far = false, false
		for _, step in ipairs(rotation.steps) do rotation.near, rotation.far = rotation.near or step.spell.near, rotation.far or step.spell.far end
	end
end

-- ponytail: counts nameplates, so enemy nameplates must be on and only those the game draws count; no other list of
-- nearby enemies exists for addons. A spell with no range and no known neighbour (Lists.NEAR, FAR) counts nobody.
local function countEnemies(now)
	if now - countedAt < COUNT_EVERY then return end
	countedAt = now
	for gauge in pairs(enemies) do enemies[gauge] = 0 end
	if not next(enemies) then return end
	for i = 1, 40 do
		local unit = "nameplate" .. i
		if ask(UnitExists, unit) and ask(UnitCanAttack, "player", unit) and ask(UnitAffectingCombat, unit) and not ask(UnitIsDead, unit) and not ask(UnitIsTapDenied, unit) then
			for gauge, n in pairs(enemies) do
				if ask(C_Spell.IsSpellInRange, gauge, unit) == true then enemies[gauge] = n + 1 end
			end
		end
	end
	for gauge, n in pairs(enemies) do
		counted[gauge] = counted[gauge] or {}
		for k = 2, n do counted[gauge][k] = now end
	end
end
-- Whether there were n enemies or more within the last COUNT_HOLD.
local function held(gauge, n, now)
	local at = (counted[gauge] or NONE)[n]
	local is = at ~= nil and now - at < COUNT_HOLD
	waiting = waiting or is
	return is
end
local function countAnew() counted, countedAt = {}, -10 end

local function isCasting(unit)
	for _, read in ipairs({ UnitCastingInfo or false, UnitChannelInfo or false }) do
		local name = read and call(read, unit)
		-- A secret name is still a cast.
		if issecretvalue and issecretvalue(name) or name ~= nil then return true end
	end
	return false
end

-- A cast whose end the game never told of would close its spell for good.
local function checkCast(now)
	lookedAt = now
	if casting and not isCasting("player") then casting = nil end
end

-- Whether a spell lacks the mana, rage or energy it costs; nil when the game doesn't tell.
local function lacks(id) return plain(select(2, call(C_Spell.IsSpellUsable, id))) end

-- Cast on the way in it counts for the fight that follows; when none does it is free again soon.
local function unopened(_, spell, now)
	local at = opened[spell.name]
	if not at then return true end
	if InCombatLockdown() then return false end

	local over = now - at > 5
	waiting = waiting or not over
	return over
end

local HOLDS
do
	-- "boss", "elite" or "normal"; nil without a target.
	local function rank()
		if not ask(UnitExists, "target") then return end
		local kind = ask(UnitClassification, "target")
		if kind == "worldboss" or ask(UnitLevel, "target") == -1 then return "boss" end
		return kind and ((kind == "elite" or kind == "rareelite") and "elite" or "normal")
	end

	-- Health and power are secret in a fight. The game lays them on a curve by itself, which is 0 from a threshold on, and it
	-- writes a 0 as no text at all: whether there is a text can be told without looking at a value.
	local curves, page = {}, nil
	local function curveOf(key, ...)
		if curves[key] then return curves[key] end
		local curve = C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Linear)
		for i = 1, select("#", ...), 2 do curve:AddPoint((select(i, ...)), (select(i + 1, ...))) end
		curves[key] = curve
		return curve
	end
	local function hasText(read, curve)
		page:SetText(C_StringUtil.TruncateWhenZero(read(curve)))
		local text = page:GetText()
		if not text then return false end
		return issecretvalue and issecretvalue(text) or text ~= ""
	end
	-- Two answers known beforehand are asked for first: a client that hides more than this one gives no answer, not a wrong one.
	local function measured(read, n)
		page = page or CreateFrame("Frame"):CreateFontString(nil, "ARTWORK", "GameFontNormal")
		if hasText(read, curveOf("never", 0, 0, 1, 0)) or not hasText(read, curveOf("always", 0, 100, 1, 100)) then return end
		return hasText(read, curveOf(n, 0, 100, n / 100 - 0.001, 100, n / 100, 0, 1, 0))
	end
	local function under(read, n)
		local ok, is = pcall(measured, read, n)
		if ok then return is end
	end

	-- Whether a condition holds: nil when the game doesn't tell.
	HOLDS = {
		cp = function(n)
			local points = ask(UnitPower, "player", 4)
			return points and points >= n
		end,
		-- The amount is secret in a fight; whether a spell lacks any is not (Lists.RAGE).
		rage = function()
			local rage = ask(UnitPower, "player", 1)
			if rage then return rage >= 30 end
			local short = facts.rage and lacks(facts.rage)
			if short ~= nil then return not short end
		end,
		many = function(n, spell, now) return held(spell.gauge, n, now) end,
		one = function(_, spell, now) return not held(spell.gauge, 2, now) end,
		kick = function() if ask(UnitExists, "target") then return isCasting("target") end end,
		boss = function()
			local is = rank()
			return is and is ~= "normal"
		end,
		elite = function()
			local is = rank()
			return is and is == "elite"
		end,
		skull = function()
			local is = rank()
			return is and is == "boss"
		end,
		player = function() if ask(UnitExists, "target") then return ask(UnitIsPlayer, "target") end end,
		-- ponytail: by the kind of power a creature has, as how much of it is secret: one with an empty mana bar is a caster too.
		caster = function()
			local power = ask(UnitPowerType, "target")
			if power and ask(UnitExists, "target") then return power == 0 end
		end,
		kind = function(n) return targetKind and targetKind == n end,
		moving = function() return ask(IsPlayerMoving) end,
		-- 2 and 3: it is on you. No number at all: you aren't in its fight.
		aggro = function()
			if ask(UnitCanAttack, "player", "target") ~= true or ask(UnitIsDead, "target") then return end
			local ok, threat = pcall(UnitThreatSituation, "player", "target")
			if ok and not (issecretvalue and issecretvalue(threat)) then return threat ~= nil and threat >= 2 end
		end,
		thp = function(n) if ask(UnitExists, "target") and not ask(UnitIsDead, "target") then return under(function(curve) return UnitHealthPercent("target", false, curve) end, n) end end,
		hp = function(n) return under(function(curve) return UnitHealthPercent("player", false, curve) end, n) end,
		mana = function(n) return under(function(curve) return UnitPowerPercent("player", nil, false, curve) end, n) end,
		open = unopened,
		-- Only its macro condition knows of a fight that starts this moment (compileStep).
		pull = function(_, spell, now) return casting ~= spell.name and unopened(nil, spell, now) end,
		quick = function(_, spell)
			local now, normal = castTime(spell.name, spell.id), slowest[spell.id] or 0
			return now ~= nil and normal > 0 and now <= normal * 0.3 and casting ~= spell.name
		end,
	}
end

-- For the icons, empty outside pickPair: the casts taken as done. at[name] = when that one ends, seal = the last seal among
-- them, marks = the seals judged, points = one of them spent the combo points, far = effects may run out meanwhile.
local as = { at = {}, marks = {} }

-- The lights are up to 0.2 s behind: the last seal cast tells sooner which one is on.
local function sealOn(seal, now)
	if as.seal then return as.seal == seal.name end
	if sealed and sealed ~= seal.name then return false end
	return lit[seal.on] or sealed ~= nil and now - sealedAt < LANDING
end
-- Judged on this target just now, whatever the lights say yet. One that is resisted is tried again after that.
local function judged(seal, now) return as.marks[seal] or seal.at ~= nil and now - seal.at < SHOWING end
local function shows(seal, now) return now - targetAt >= FRESH and lit[seal.light] or false end
local function marked(seal, now) return judged(seal, now) or shows(seal, now) end
local function canJudge()
	if as.at[facts.judgement] then return false end
	return able or as.seal ~= nil and toJudge[as.seal] ~= nil
end
local function applies(step)
	if step.state and SecureCmdOptionParse(step.state) ~= "1" then return false end
	for _, gate in ipairs(step.also) do if not gates[gate].on then return false end end
	return true
end

-- A rotation with a seal kept on the target: that seal, its Judgement, then the others. step.hold(now) closes a step
-- on top of its spell's own reasons; step.opens(now) is what a seal waits for besides Judgement.
-- ponytail: of two such seals only the upper one whose second condition holds is cast: they would take turns.
local function judgeFirst(steps)
	local keeps = {}
	for _, step in ipairs(steps) do if step.seal then keeps[#keeps + 1] = step end end
	if not keeps[1] then return end

	for _, step in ipairs(steps) do
		local name = step.spell.name
		if step.seal then
			step.why = "its seal is on or can't be judged"
			step.opens = function(now)
				if step.seal.tries >= JUDGE_TRIES or sealOn(step.seal, now) or judged(step.seal, now) then return false end
				for _, keep in ipairs(keeps) do
					if keep == step then return true end
					if applies(keep) then return false end
				end
			end
			step.hold = function(now) return not canJudge() or not step.opens(now) end
		elseif name == facts.judgement then
			step.after, step.why = true, "waits for a seal"
			-- _press keeps it out of the seal's own press. This is for the moment after a change, in which a light can still
			-- show the old target's debuff there and the seal before would be judged.
			step.hold = function(now)
				if now - freshAt >= FRESH then return false end
				for _, keep in ipairs(keeps) do
					if keep.i < step.i and applies(keep) and not keep.spell.shut and not keep.hold(now) and not marked(keep.seal, now) then return true end
				end
			end
		elseif facts.seals[name] then
			step.after, step.why = true, "waits for Judgement"
			step.hold = function(now)
				for _, keep in ipairs(keeps) do
					local seal = keep.seal
					if canJudge() and seal.tries < JUDGE_TRIES and applies(keep) and sealOn(seal, now) and not marked(seal, now) then return true end
				end
			end
		end
	end
end

-- Energy comes back by itself: a rogue's second builder (Sinister Strike) would use it up before there is enough for the
-- first (Mutilate). It waits, once the first has been cast: without daggers that never is.
local function saveEnergy(steps)
	if class() ~= "ROGUE" then return end
	local first
	for _, step in ipairs(steps) do
		local before = first
		if step.filler and before then
			step.why = "saves energy for " .. before.name
			step.hold = function() return before.castAt ~= nil and before.shut == "not usable" and lacks(before.id) == true end
		end
		if step.filler then first = first or step.spell end
	end
end

-- A block: a file has room for 200 locals.
local show
do
	-- How long an event explains a change of the icon, and how far ahead the small one looks.
	local EXPLAINS, AHEAD = 0.3, 30

	-- Whether its form, its effect and its conditions let a step be cast. over: its effect has run out by then.
	local function wanted(step, over)
		local name = step.spell.name
		if step.form and SecureCmdOptionParse(step.form) ~= "1" then return false end
		if as.at[name] and not over and (step.kind or step.once) or as.points and step.points then return false end
		-- One seal at a time: the assumed one ends the others.
		local on = (lit[step.light] or false) and not (as.seal and facts.seals[name] and not step.seal)
		local land = landed[name]
		if step.kind == "off" and land and GetTime() - land.at < SHOWING then on = true end
		if step.kind and not over and on ~= (step.kind == "on") then return false end
		return (not step.when or gates[step.when].on) and applies(step)
	end

	-- Whether nothing but its spell's own shut closes a step.
	local function isFree(rotation, step, now, over)
		local spell = step.spell
		return wanted(step, over) and not (spell.far and rotation.near or moving and needsStill(spell) or step.hold and step.hold(now))
	end

	-- The seal a press casts once Judgement is ready, instead of Judgement.
	local function sealBefore(rotation, judging, now)
		for _, step in ipairs(rotation.steps) do
			if step == judging then return end
			if step.seal and not step.spell.shut and wanted(step) and step.opens(now) then return step end
		end
	end

	-- When the cooldown ends that an assumed cast starts, for its own spell and those sharing it.
	local function assumedTill(spell)
		if spell.wait == 0 and not spell.unknown then return end
		for name, at in pairs(as.at) do
			if name == spell.name or (facts.together[name] or NONE)[spell.name] then return spell.unknown and math.huge or at + (spells[name] or spell).wait end
		end
	end

	-- When an effect that is on has to be cast again, nil when it isn't on or its end isn't known.
	local function runsOut(step, now)
		local spell = step.spell
		local at = as.at[spell.name]
		if not as.far or step.kind ~= "off" or not (at or lit[step.light] or landed[spell.name]) then return end
		local ends = at and spell.dot > 0 and at + spell.dot or not at and (ends[targetKey()] or NONE)[spell.name]
		return ends and math.max(now, ends - spell.cast - (spell.lead or 0) - RECAST) or nil
	end

	-- From when a step can be cast, if only its own cooldown closes it, and the step a press casts then. shutBy stops at the
	-- cooldown, so what it looks at after that is looked at here. Without a seal Judgement isn't usable: the seal comes first.
	local function readyAt(rotation, step, now)
		local spell = step.spell
		local shut, judging, at = spell.shut, spell.name == facts.judgement, assumedTill(spell)
		local over = runsOut(step, now)
		if over and shut == "just cast" then shut = nil end
		if not at and shut == "cooldown" then
			at = cooldowns[spell.name] and cooldowns[spell.name].till
			if not at or at <= now then return end
		elseif not at and shut and not (shut == "not usable" and judging and as.seal and not lacks(spell.id)) then
			return
		end
		if not isFree(rotation, step, now, over) then return end
		local seal = judging and sealBefore(rotation, step, now)
		if at and ask(C_Spell.IsSpellUsable, spell.id) == false and (not seal and not (judging and as.seal) or lacks(spell.id)) then return end
		return math.max(at or now, over or now), seal or step
	end

	-- The first step that can be cast by at, or by soon when its spell has no global cooldown; else the one that is ready first,
	-- the higher of two at once, else the first that only lacks its cost. Returns the step, when it is ready and which of the
	-- three it is.
	local function pick(rotation, now, soon, at)
		local first, best
		for _, step in ipairs(rotation.steps) do
			local spell = step.spell
			local ready, cast = readyAt(rotation, step, now)
			if ready and ready <= (spell.free and soon or at) then return cast, ready, "due" end
			if ready and ready < (best or math.huge) then first, best = cast, ready end
		end
		if first then return first, best, "ready next" end
		for _, step in ipairs(rotation.steps) do
			local spell = step.spell
			if spell.shut == "not usable" and lacks(spell.id) and isFree(rotation, step, now) then return step, at, "lacks its cost" end
		end
	end

	local function assume(name, at, step, now)
		if name == facts.judgement then
			for _, seal in pairs(toJudge) do if sealOn(seal, now) then as.marks[seal] = true end end
		end
		as.at[name] = at
		if facts.seals[name] then as.seal = name end
		as.points = as.points or step and step.points
	end

	-- The first other spell that comes once a step is cast, from its moment on; its own repeats are played through. When none
	-- comes in time it is what the press after this one casts, nil when nothing is known.
	local function follow(rotation, now, step, ready, soon, at)
		local spell, nextOne = step.spell, nil
		while true do
			local out = math.max(ready, spell.free and soon or at)
			assume(spell.name, out + spell.cast, step, now)
			soon = spell.free and out or out + math.max(ICON_GCD, spell.cast)
			at = math.max(at, soon)
			local rule
			step, ready, rule = pick(rotation, now, soon, at)
			nextOne = nextOne or step
			if not step or math.max(ready, soon) - now > AHEAD then return nextOne end
			if step.spell ~= spell then return step end
			if rule == "lacks its cost" then return nextOne end
			if spell.wait == 0 and not step.kind then
				-- A filler goes on until something above it is ready.
				local first
				for _, other in ipairs(rotation.steps) do
					if other == step then break end
					local till = readyAt(rotation, other, now)
					if till and till > soon and (not first or till < first) then first = till end
				end
				if not first or first - now > AHEAD then return nextOne end
				soon, at, ready = first, math.max(at, first), first
				step = pick(rotation, now, soon, at)
				if not step then return nextOne end
				if step.spell ~= spell then return step end
			end
		end
	end

	-- A rotation's spell for the next cast, and the next other one after it.
	local function pickPair(rotation, now, at)
		if casting then assume(casting, at, nil, now) end
		local step, ready, rule = pick(rotation, now, now, at)
		as.far = true
		local after = step and follow(rotation, now, step, ready, now, at)
		as = { at = {}, marks = {} }
		return step, after, rule
	end

	-- Draws what pickPair chose. A change that nothing explains waits: a value that flickers for a moment changes nothing.
	show = function(id, rotation, now)
		local step, after, rule = pickPair(rotation, now, math.max(now, nextAt))
		local shown = step and step.spell or rotation.shown or NONE
		local follower = after and after.spell or shown
		local icon, afterIcon, wait = shown.icon or rotation.icon, follower.icon, rule ~= "due"
		if icons[id] == icon and lives[id] == shown.id and afters[id] == afterIcon and waits[id] == wait then
			rotation.since = nil
			return false
		end

		local why = now - causeAt <= EXPLAINS and cause or waits[id] and not wait and "ready"
		if not why and icons[id] then
			-- By the spell itself where that changes: the small icon alone doesn't start the wait anew.
			local new = lives[id] ~= shown.id and shown.id or afterIcon
			if not rotation.since or rotation.next ~= new then rotation.since, rotation.next = now, new end
			if now - rotation.since < HOLD then
				heldSince = rotation.since
				waiting = true
				return false
			end
		end
		rotation.since = nil
		icons[id], lives[id], afters[id], waits[id] = icon, shown.id, afterIcon, wait
		if step then rotation.shown = shown end
		log("%s icon: %s (%s), then %s [%s]", rotation.name, shown.name or "its own", rule or "kept", follower.name or "none", why or "held")
		return true
	end
end

-- The one place that decides: every gate, the lights kept dark for an early recast, the icons. Runs on what happens
-- and ten times a second while there is a fight, an enemy targeted or a wait running.
local ticker = CreateFrame("Frame", nil, UIParent)
ticker:Hide()
local function think()
	if not next(compiled) then return ticker:Hide() end
	local now = GetTime()
	if casting and now - lastCast >= 1 and now - lookedAt >= 1 then checkCast(now) end
	moving = ask(IsPlayerMoving) == true
	if moving then movedAt = now end
	countEnemies(now)
	measure(now)
	-- What only time changes keeps the ticker going; for the rest the game has an event.
	waiting = busy() or facts.polls ~= nil
	targetKind = ask(UnitCanAttack, "player", "target") == true and plain(select(2, call(UnitCreatureType, "target"))) or nil
	for _, spell in pairs(spells) do
		spell.shut = shutBy(spell, now)
		waiting = waiting or spell.leftAt ~= nil or spell.shut ~= nil and spell.shut ~= "not usable" and spell.shut ~= "moving"
	end
	local was = able
	able = judge ~= nil and not cooling(judge, now) and lacks(judge.id) ~= true
	if able and not was then freshAt = now end
	for _, seal in pairs(toJudge) do if shows(seal, now) then seal.tries = 0 end end
	for _, gate in ipairs(gates) do if gate.fn then setGate(gate, gate.fn(now) or false) end end

	local left = ends[targetKey()] or NONE
	for _, light in ipairs(lights) do
		local spell = light.key and light.spell
		local over = spell and left[spell.name]
		if spell then setDark(light, over ~= nil and over - now < spell.cast + (spell.lead or 0) + RECAST) end
	end
	-- Cast three times and never seen: the target is immune, or another player's stronger one is in its place.
	-- ponytail: a cast that missed counts too; the combat log could tell, but addons can't read it in a fight.
	for name, land in pairs(landed) do
		local n = spells[name] and spells[name].light
		if not n or lit[n] then
			landed[name] = nil
		elseif land.third and now - land.third > 1.5 and not lights[n].dark then
			landed[name], refused[name] = nil, { till = now + IMMUNE, n = 3, immune = true }
			log("%s benched %d s: its effect never shows", name, IMMUNE)
		end
	end

	local moved = false
	for id, rotation in pairs(compiled) do moved = show(id, rotation, now) or moved end
	if moved then ns.Fire("FCT_ROTATION_ICON") end
	ticker:SetShown(InCombatLockdown() or waiting or ask(UnitCanAttack, "player", "target") == true)
end

local since = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
	since = since + elapsed
	if since < TICK and not (heldSince and GetTime() - heldSince >= HOLD) then return end
	since, heldSince = 0, nil
	think()
end)

frame:HookScript("OnAttributeChanged", function(_, name, value)
	if name ~= "ps-lit" then return end
	lit = {}
	for n in tostring(plain(value) or ""):gmatch("%d+") do lit[tonumber(n)] = true end
	think()
end)

-- _press counts its tries from one again when gate 2 isn't as the last press found it.
local function startAnew()
	beat = not (pressed and pressed.beat)
	if not InCombatLockdown() then frame:SetAttribute("ps-first", nil) end
end

-- What the game says when no spell of any kind could have been cast, or none that is like the one pressed: a spell isn't
-- to blame. By the game's own strings, so in every language: { words for the log, whether another spell may still go out,
-- the strings' names }.
local REASONS, HELD = {}, nil
local MOVING = { "moving", true, "SPELL_FAILED_MOVING", "ERR_NOT_WHILE_MOVING", "SPELL_FAILED_FALLING", "ERR_NOT_WHILE_FALLING" }
for _, def in ipairs({
	{ "not facing", false, "SPELL_FAILED_UNIT_NOT_INFRONT", "ERR_BADATTACKFACING" },
	{ "no line of sight", false, "SPELL_FAILED_LINE_OF_SIGHT" },
	MOVING,
	{ "stunned", false, "SPELL_FAILED_STUNNED", "ERR_GENERIC_STUNNED" },
	{ "feared or confused", false, "SPELL_FAILED_FLEEING", "SPELL_FAILED_CONFUSED" },
	{ "not in control", false, "SPELL_FAILED_CHARMED", "SPELL_FAILED_POSSESSED", "SPELL_FAILED_NOT_IN_CONTROL" },
	{ "dead", false, "SPELL_FAILED_CASTER_DEAD", "SPELL_FAILED_CASTER_DEAD_FEMALE", "ERR_PLAYER_DEAD", "SPELL_FAILED_NOT_WHILE_GHOST" },
	{ "on a taxi", false, "SPELL_FAILED_NOT_ON_TAXI" },
	{ "silenced", true, "SPELL_FAILED_SILENCED" },
	{ "pacified", true, "SPELL_FAILED_PACIFIED" },
}) do
	for i = 3, #def do
		local text = _G[def[i]]
		if text then REASONS[text] = def end
	end
end
-- "Can't do that while %s": the state's name is only in the message.
if SPELL_FAILED_PREVENTED_BY_MECHANIC then HELD = "^" .. SPELL_FAILED_PREVENTED_BY_MECHANIC:gsub("%%%d?%$?s", "\1"):gsub("%p", "%%%0"):gsub("\1", ".+") .. "$" end

-- What it says when a spell can never be cast on this target for what the target is, such as Exorcism on a beast.
local WRONG_KIND, wrongAt = {}, nil
for _, name in ipairs({
	"SPELL_FAILED_BAD_TARGETS", "SPELL_FAILED_CUSTOM_ERROR_53", "SPELL_FAILED_TARGET_IS_PLAYER", "SPELL_FAILED_TARGET_NOT_PLAYER",
	"SPELL_FAILED_TARGET_IS_PLAYER_CONTROLLED", "SPELL_FAILED_TARGET_IS_TRIVIAL",
}) do
	if _G[name] then WRONG_KIND[_G[name]] = true end
end

-- The last press began with a spell that is for another kind of target: out until the target changes or the fight ends
-- (forget). One that is on its way or went out isn't the one the message is about.
-- ponytail: one failed press per target, for spells that aren't in Lists.KINDS or when the game keeps the kind secret.
local function wrongKind()
	local name = pressed and pressed.name
	local spell = name and spells[name]
	if not (spell and wrongAt) or pressed.resets ~= resets or wrongAt < pressed.at or wrongAt - pressed.at > REASON_WITHIN then return end
	if aimed[name] or (spell.castAt or 0) >= pressed.at or refused[name] and refused[name].till == math.huge then return end
	refused[name], fails[name] = { till = math.huge, n = 3, immune = true }, nil
	log("%s benched: wrong kind of target", name)
	think()
end

ns.On("UI_ERROR_MESSAGE", function(_, message)
	message = plain(message)
	if message and WRONG_KIND[message] then
		wrongAt = GetTime()
		return wrongKind()
	end
	local why = message and (REASONS[message] or HELD and message:find(HELD) and { "can't act", true })
	if why then reason, reasonAt = why, GetTime() end
end)

-- A press that failed for a reason of the player's own benches nothing. When no other spell could have gone out either,
-- the count of tries starts anew, so the press after it begins with the first step again.
local function excused(name, at)
	local spell, why = spells[name], nil
	if refused[name] and refused[name].till == math.huge then return true end
	if reason and math.abs(reasonAt - at) <= REASON_WITHIN then why = reason end
	-- In case the game keeps its message to itself.
	if not why and spell and at - movedAt < REASON_WITHIN and needsStill(spell) then why = MOVING end
	if not why then return false end
	if pressed and pressed.name == name and not pressed.excused then
		pressed.excused = true
		log("press failed: %s, nothing benched", why[1])
		if not why[2] then
			startAnew()
			think()
		end
	end
	return true
end

-- Out for 2, 4, then 8 s, unless nothing else could have been cast.
local function refuse(name, why)
	local spell, now, rotation = spells[name], GetTime(), compiled[active] or NONE
	local out = refused[name] or { till = 0, n = 0 }
	if not spell or spell.swing or rotation.far and not rotation.near or now < out.till or not (pressed and pressed.name == name and pressed.count > 1) then return end
	out.n = math.min(out.n + 1, 3)
	out.till, refused[name], fails[name] = now + 2 ^ out.n, out, nil
	log("%s benched %d s: %s", name, 2 ^ out.n, why)
	think()
end

-- Seconds between presses, the player's own: most presses in a row with one first step is what fits the longest cast.
local pace = 0.2
local function allowTries()
	local longest = 0
	for _, spell in pairs(spells) do longest = math.max(longest, spell.cast) end
	frame:SetAttribute("ps-most", math.max(LEAST_MOST, math.min(MOST_MOST, math.ceil(math.max(3, longest + 2) / pace))))
end

-- _press calls this: id, the step its text starts with, how many were due, the text.
function frame:OnPress(id, first, count, text)
	local now, rotation = GetTime(), compiled[tonumber(id)]
	if not rotation then return end
	active = rotation.id
	if pressed and now - pressed.at < 1 then pace = pace * 0.8 + math.max(now - pressed.at, 0.05) * 0.2 end
	local name
	for _, step in ipairs(rotation.steps) do if step.i == first then name = step.spell.name end end
	explain("press")
	pressed = { at = now, name = name, count = count, busy = busy(), beat = beat, resets = resets }
	log("%s, %d due: %s", rotation.name, count, text == "" and "nothing" or (text:gsub("\n", " | ")))
	if not name then
		-- Everything turned down: start over instead of doing nothing. On the move it is the moving that closes the rest, and
		-- a spell for another kind of target stays out.
		for _, step in ipairs(moving and NONE or rotation.steps) do
			local out = refused[step.spell.name]
			if out and out.till < math.huge then refused[step.spell.name] = nil end
		end
		return think()
	end
	if pressed.busy then return end
	local at = resets
	C_Timer.After(REFUSED_AFTER, function() if resets == at and sentAt < now and not busy() and not excused(name, now) then refuse(name, "no cast") end end)
end

local function forget()
	refused, fails, landed = {}, {}, {}
	resets = resets + 1
	startAnew()
	for _, seal in pairs(toJudge) do seal.tries = 0 end
end

-- A cast starts its own cooldown and that of every spell sharing it, also when the cast one is on another button.
local function startCooldowns(name, id, now)
	local spell = spells[name]
	local wait = spell and spell.wait or baseCooldown(id) or 0
	for other in pairs(facts.together[name] or { [name] = true }) do
		local long = wait > 0 and wait or spells[other] and spells[other].wait or 0
		seen[other] = nil
		if long > 0 then cooldowns[other] = { at = now, till = now + long } end
	end
end

local CASTS = {
	UNIT_SPELLCAST_SENT = function(name, _, cast)
		sentAt, aimed[name], sentAs[name] = GetTime(), targetKey(), cast
	end,
	UNIT_SPELLCAST_START = function(name)
		casting, lastCast = name, GetTime()
		nextAt = lastCast + ICON_GCD
		for _, read in ipairs({ UnitCastingInfo or false, UnitChannelInfo or false }) do
			local till = read and plain((select(5, call(read, "player"))))
			if till then
				nextAt = math.max(nextAt, till / 1000)
				return
			end
		end
		if spells[name] then nextAt = math.max(nextAt, lastCast + spells[name].cast) end
	end,
	UNIT_SPELLCAST_SUCCEEDED = function(name, id)
		local now, spell = GetTime(), spells[name]
		-- The global cooldown runs from the start of a cast, so only an instant one starts it here.
		local instant = casting ~= name
		if not instant then casting = nil end
		if facts.seals[name] then sealed, sealedAt = name, now end
		-- Procs and automatic shots succeed too, without having been sent.
		if aimed[name] == nil then return end
		local key = aimed[name]
		aimed[name], fails[name] = nil, nil
		startAnew()
		if instant then lastCast = now end
		if instant and not (spell and spell.free) then nextAt = now + ICON_GCD end
		if refused[name] and not refused[name].immune then refused[name] = nil end
		startCooldowns(name, id, now)
		-- One that was on its way when the target changed tells nothing of the new one.
		local here = key == targetKey()
		if here and name == facts.judgement then
			for _, seal in pairs(toJudge) do if sealed == seal.name or sealOn(seal, now) then seal.tries, seal.at = seal.tries + 1, now end end
		end
		if not spell then return end
		opened[name], spell.castAt = now, now
		if key and spell.dot > 0 then
			ends[key] = ends[key] or {}
			ends[key][name] = now + spell.dot
		end
		if spell.light and (here or lights[spell.light].kind == "buff") then
			local land = landed[name] or { n = 0 }
			land.n, land.at, landed[name] = land.n + 1, now, land
			if land.n == 3 then land.third = now end
		end
	end,
	UNIT_SPELLCAST_FAILED = function(name, _, cast)
		if cast and sentAs[name] == cast then aimed[name] = nil end
		if busy() or not pressed or pressed.resets ~= resets then return end
		-- The game's reason can come right after this.
		local now, at = GetTime(), resets
		C_Timer.After(0, function()
			-- One the server turned down was still on its way when its message came.
			if resets == at and name == pressed.name then wrongKind() end
			if resets ~= at or excused(name, now) then return end
			fails[name] = (fails[name] or 0) + 1
			if fails[name] >= 2 then refuse(name, "refused twice") end
		end)
	end,
	UNIT_SPELLCAST_INTERRUPTED = function(name, _, cast)
		if cast and sentAs[name] == cast then aimed[name] = nil end
		if casting == name then casting, nextAt = nil, GetTime() end
	end,
	-- A channel can end early.
	UNIT_SPELLCAST_STOP = function(name) if casting == name then casting, nextAt = nil, math.min(nextAt, lastCast + ICON_GCD) end end,
}
CASTS.UNIT_SPELLCAST_FAILED_QUIET, CASTS.UNIT_SPELLCAST_CHANNEL_START = CASTS.UNIT_SPELLCAST_FAILED, CASTS.UNIT_SPELLCAST_START
CASTS.UNIT_SPELLCAST_CHANNEL_STOP = CASTS.UNIT_SPELLCAST_STOP

local ear = CreateFrame("Frame")
for event in pairs(CASTS) do ear:RegisterUnitEvent(event, "player") end
-- SENT carries the target's name before the cast's id.
ear:SetScript("OnEvent", function(_, event, _, a, b, c)
	if not next(compiled) then return end
	local cast, id = plain(a), plain(b)
	if event == "UNIT_SPELLCAST_SENT" then cast, id = plain(b), plain(c) end
	local name = id and nameOf(id)
	if not name then return end
	explain("cast")
	CASTS[event](name, id, cast)
	think()
end)

-- What can open a spell while nothing else happens: mana coming back, a cooldown running out. The ticker does the rest,
-- however many of these there are.
local function wake() if next(compiled) then ticker:Show() end end
ns.On("SPELL_UPDATE_USABLE", wake)
ns.On("SPELL_UPDATE_COOLDOWN", wake)
local power = CreateFrame("Frame")
power:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
power:SetScript("OnEvent", wake)

---------------------------------------------------------------------------------------------------------------------
-- Writing the rotations for the press, out of combat

local told
local function spellOf(step)
	local info, name = known(step.id, step.name)
	if not info or spells[name] then return info and spells[name] end
	local id = info.spellID
	castTime(name, id)
	local cast, cooldown, again = (plain(info.castTime) or 0) / 1000, baseCooldown(id) or learned[name], facts.again[name]
	local spell = { id = id, name = name, icon = info.iconID, cast = cast, again = again, swing = facts.swing[name], channel = facts.channel[name], ground = facts.ground[name] }
	spell.wait = (cooldown or 0) > 0 and cooldown or again and again - cast or 0
	spell.unknown = not cooldown or nil
	if spell.unknown and not told then
		told = true
		ns.log("The game doesn't say how long the cooldown of " .. name .. " is. Rotations learn it from your casts.")
	end
	spell.free = plain((select(2, call(GetSpellBaseCooldown or C_Spell.GetSpellBaseCooldown, id)))) == 0 or spell.swing or name == facts.judgement
	spell.kinds = Lists.KINDS[ask(C_Spell.GetOverrideSpell, id) or id]
	spell.range = ask(C_Spell.SpellHasRange, id) == true
	spell.dot = Lists.DOTS[id] or 0
	local mine = class()
	spell.gauge = spell.range and not spell.ground and id or firstKnown((spell.ground and Lists.FAR or Lists.NEAR)[mine]) or 0
	spells[name] = spell
	return spell
end

local function lightFor(kind, ids, spell)
	local list = {}
	for id in pairs(ids) do list[#list + 1] = id end
	table.sort(list)
	local key, free = kind .. ":" .. table.concat(list, ","), nil
	for n, light in ipairs(lights) do
		if light.key == key then
			light.spell = light.spell or spell
			return n
		end
		if not light.key and light.kind == kind then free = free or n end
	end
	local n = free or #lights + 1
	local light = lights[n] or newLight(kind, "l" .. n)
	lights[n] = light
	light.key, light.spell, light.dark = key, spell, nil
	if light.container then pcall(light.container.SetAuraSlotCandidateFilters, light.container, SLOT, { includeSpellIDs = ids }) end
	watch(light, true)
	return n
end

local function gateFor(key, fn, tell)
	local free
	for n, gate in ipairs(gates) do
		if gate.key == key then
			gate.fn, gate.tell = fn, tell
			return n
		end
		if not gate.key then free = free or n end
	end
	local n = free or #gates + 1
	gates[n] = gates[n] or { newLight("buff", "g" .. n .. "-1"), newLight("shared", "g" .. n .. "-2"), newLight("debuff", "g" .. n .. "-3") }
	gates[n].key, gates[n].fn, gates[n].tell, gates[n].on, gates[n].why = key, fn, tell, nil, nil
	return n
end

local function conditionGate(value, spell)
	local kind, n = family(value), tonumber(value:match("%d+$"))
	local holds = HOLDS[kind]
	if not holds then return end
	local counts = kind == "many" or kind == "one"
	local about = counts and ":" .. spell.gauge or (kind == "open" or kind == "pull" or kind == "quick") and ":" .. spell.name or ""
	if counts then enemies[spell.gauge] = enemies[spell.gauge] or 0 end
	local label = Rotations.Label(value)
	if about ~= "" and not counts then label = spell.name .. ", " .. label end
	local opposite = value:sub(1, 1) == "!"
	return gateFor(value .. about, function(now)
		local is = holds(n, spell, now)
		if is == nil then return false end
		return not is == opposite
	end, function(on)
		return label .. (on and " on" or " off") .. (counts and (", %d counted"):format(enemies[spell.gauge] or 0) or "")
	end)
end

-- Every attribute of the last apply that this one doesn't write again is cleared.
local written, writing = {}, {}
local function put(key, value)
	if value == nil then return end
	writing[key] = true
	frame:SetAttribute(key, value)
end

-- A place no stance bar has: a cat spell of a druid without the form is never due.
local NO_FORM = 9
-- Conditions the cast itself doesn't end: such a spell without a cooldown is due again at once, and no other one that
-- takes the global cooldown gets a turn under it.
local STAYS = { ready = true, many = true, one = true, rage = true, kick = true, boss = true }
local function compileStep(step, spell, formed)
	local out = { spell = spell }
	local name, when = spell.name, step.when
	local conditions, sequence = {}, false
	local own, cat, bear = formIndex({ spell.id }), facts.catForm, facts.bearForm
	if own then
		conditions[1] = "noform:" .. own
	elseif facts.cat[name] then
		conditions[1] = "form:" .. (cat or NO_FORM)
	elseif facts.bear[name] then
		conditions[1] = "form:" .. (bear or NO_FORM)
	elseif formed and facts.leftForms and not facts.anyForm[name] then
		conditions[1] = "noform:" .. facts.leftForms
	end

	local lasting = family(when) == "cp" and (facts.dots[name] or facts.selfFinisher[name])
	if own then
		when = "ready"
	elseif when == "keep" or lasting and not facts.selfFinisher[name] then
		-- The debuff has the id of the rank that was cast; an effect that isn't in Lists.lua is taken to have the spell's.
		local judged = facts.judged[name]
		local shared = judged and setOf(judged.debuffs) or facts.shared[name]
		local ids = shared or facts.dots[name] or {}
		if not shared then ids[spell.id] = true end
		conditions[#conditions + 1] = "harm,nodead"
		out.kind, out.light, sequence = "off", lightFor(shared and "shared" or "mine", ids, not shared and when == "keep" and spell or nil), true
		if judged then
			judge = judge or spellOf({ id = Lists.JUDGEMENT })
			toJudge[name] = toJudge[name] or { name = name, light = out.light, on = lightFor("buff", setOf(judged.seals)), tries = 0 }
			out.seal = toJudge[name]
		end
	elseif when == "self" or lasting then
		out.kind, out.light, sequence = "off", lightFor("buff", { [spell.id] = true }), true
	elseif when == "pull" then
		conditions[#conditions + 1] = "nocombat"
	elseif family(when) == "proc" then
		out.kind, out.light = "on", lightFor("buff", { [tonumber(when:match("%d+"))] = true })
		-- The buff is used up when the cast ends: without this a press during it would queue a second one.
		if spell.cast > 0 then out.when = gateFor("not casting " .. name, function() return casting ~= name end) end
	end
	-- A seal's own cast leaves nothing on the target: its tries count Judgements instead.
	if out.kind == "off" and not out.seal then spell.light = out.light end
	out.when = out.when or conditionGate(when, spell)
	out.also = {}
	local state = {}
	for _, value in ipairs(step.also or NONE) do
		local macro = ALSO[family(value)].macro
		if macro then
			state[#state + 1] = (value:sub(1, 1) == "!" and "no" or "") .. macro
			conditions[#conditions + 1] = state[#state]
		else
			out.also[#out.also + 1] = conditionGate(value, spell)
		end
		out.points = out.points or value:find("^cp") ~= nil or nil
		-- ponytail: nothing tells of these outside a fight, so the ticker never rests while a rotation has one.
		if macro or family(value) == "hp" then facts.polls = true end
	end
	out.state = state[1] and "[" .. table.concat(state, ",") .. "] 1; 0" or nil
	out.form = conditions[1] and "[" .. table.concat(conditions, ",") .. "] 1; 0" or nil
	out.stays = STAYS[family(when)] and not own and spell.wait == 0 and not spell.unknown and not spell.swing or nil
	out.once = out.kind == "on" or when == "open" or when == "pull" or when == "quick" or nil
	out.points = out.points or family(when) == "cp" or nil
	out.filler = out.stays and when == "ready" and not step.also or nil
	-- A sequence of one spell does nothing while its cast is on the way, so a mashed button never casts it twice; the
	-- seconds let it go again after a cast that came to nothing. The circle of a ground spell: the first line brings it
	-- up at the target, the second puts it down.
	if sequence then out.text = ("/castsequence reset=target/%d %s"):format(3 + math.ceil(spell.cast), name)
	elseif spell.ground then out.text = ("/cast [@target,harm,nodead] %s\n/cast [@target,harm,nodead] %s"):format(name, name)
	else out.text = "/cast " .. name end
	return out
end

local function compile(rotation)
	local out, formed, lead = { id = rotation.id, name = rotation.name, icon = Rotations.Icon(rotation), steps = {} }, rotation.inForm, nil
	for _, step in ipairs(rotation.steps) do
		local spell = spellOf(step)
		formed = formed or spell and (facts.cat[spell.name] or facts.bear[spell.name])
	end
	local p = "r" .. rotation.id
	for i, step in ipairs(rotation.steps) do
		local spell = spellOf(step)
		if spell then
			local made = compileStep(step, spell, formed)
			made.i = i
			out.steps[#out.steps + 1] = made
			if made.filler then lead = lead or spell.cast end
		end
	end
	judgeFirst(out.steps)
	saveEnergy(out.steps)
	for _, step in ipairs(out.steps) do
		local spell, hold = step.spell, step.hold
		-- ponytail: a spell with a range has a gate in every rotation it is in, three containers each; share them between
		-- rotations of the same spells if many rotations turn out slow.
		local key = "shut " .. spell.name .. (hold and (", %d.%d"):format(rotation.id, step.i) or spell.range and ", " .. rotation.id or "")
		step.shut = gateFor(key, function(now)
			return spell.shut or spell.far and out.near and "out of range" or hold and hold(now) and step.why
		end, function(why) return spell.name .. (why and " closed: " .. why or " open") end)
		for letter, value in pairs({ t = step.text, f = step.form or false, k = step.kind or false, l = step.light or false, w = step.when or false, c = step.shut, e = step.stays or false, h = spell.channel or false, x = spell.swing or false, j = step.seal ~= nil, b = step.after or false }) do
			if value then put(p .. letter .. step.i, value) end
		end
		for k, gate in ipairs(step.also) do put(p .. "a" .. k .. "-" .. step.i, gate) end
	end
	-- An effect must be recast before the spell cast in between would let it run out.
	for _, step in ipairs(out.steps) do step.spell.lead = math.max(step.spell.lead or 0, lead or 0) end
	put(p .. "n", #rotation.steps)
	put(p .. "u", rotation.hunt)
	compiled[rotation.id] = out
end

local setUp, pending
local function setup()
	if setUp then return end
	setUp = true
	frame:SetAttribute("_lit", LIT)
	frame:SetAttribute("_press", PRESS)
	frame:SetAttribute("_onstate-look", LOOK)
	frame:SetAttribute("ps-blind", BLIND_MOST)
	RegisterStateDriver(frame, "look", "[combat] on; [harm,nodead] on; [help,nodead] on; off")
end

local function applyNow()
	if InCombatLockdown() then
		pending = true
		return
	end
	if not ns.db then return end
	pending = nil
	spells, compiled, enemies, writing, toJudge, judge = {}, {}, {}, {}, {}, nil
	countAnew()
	resets = resets + 1
	explain("rotation")
	for _, light in ipairs(lights) do light.key = nil end
	for _, gate in ipairs(gates) do gate.key, gate.fn, gate.tell = nil, nil, nil end
	-- Characters without a rotation get no lights, no driver and no ticker.
	if #Rotations.List() > 0 then
		setup()
		learn()
		-- LIT's gate 1: on whenever a light can come on at all. Gate 2: the other way round after every cast. Gate 3: a cast
		-- or the global cooldown runs.
		gateFor("always", function() return true end)
		gateFor("beat", function() return beat end)
		gateFor("busy", busy)
		for _, rotation in ipairs(Rotations.List()) do compile(rotation) end
		put("ps-lights", #lights)
		allowTries()
	end
	for key in pairs(written) do if not writing[key] then frame:SetAttribute(key, nil) end end
	written = writing
	for id in pairs(icons) do if not compiled[id] then icons[id], lives[id], afters[id], waits[id] = nil, nil, nil, nil end end
	-- The lights may have new numbers: what was seen by the old ones is void.
	lit = {}
	frame:SetAttribute("ps-lit", nil)
	frame:SetAttribute("ps-first", nil)
	think()
	ns.debug("rotations: %d written, %d lights, %d gates", #Rotations.List(), #lights, #gates)
end

-- A Lua error must not stop later applies.
local failed
function apply()
	local ok, err = pcall(applyNow)
	if ok then failed = nil end
	if ok or failed then return end
	failed = true
	ns.debug("rotations apply failed: %s", tostring(err))
end

ns.On("FCT_READY", function()
	local fixes = {}
	Rotations.Repair(ns.db, function(what) fixes[#fixes + 1] = what end)
	for _, what in ipairs(fixes) do ns.debug("db repaired %s", what) end
	if #fixes > 0 then ns.log(("repaired %d damaged rotation setting%s"):format(#fixes, #fixes == 1 and "" or "s")) end
end)
ns.On("PLAYER_ENTERING_WORLD", function()
	casting = nil
	apply()
	-- A container set up behind the loading screen can miss the auras that arrive with the world.
	for _, delay in ipairs({ 1, 4 }) do C_Timer.After(delay, function() watchAll() end) end
end)
-- New ranks and talents change what a step casts; one apply per frame.
local queued
ns.On("FCT_CATALOG_CHANGED", function(event)
	if queued or not (ns.Actions.TEXT_EVENTS[event] and next(Rotations.List())) then return end
	queued = true
	C_Timer.After(0, function()
		queued = nil
		apply()
	end)
end)

ns.On("PLAYER_TARGET_CHANGED", function()
	if not next(compiled) then return end
	forget()
	countAnew()
	-- Out of range of the new one counts at once.
	for _, spell in pairs(spells) do spell.near = false end
	ends.target = nil
	targetAt = GetTime()
	freshAt = targetAt
	explain("target")
	for _, seal in pairs(toJudge) do seal.at = nil end
	-- A cast on its way to a target without a GUID can no longer be told from one at the new target.
	for name, key in pairs(aimed) do if key == "target" then aimed[name] = false end end
	watchAll("target")
	think()
end)
-- The lockdown starts after this event, so think would still rest without an enemy targeted.
ns.On("PLAYER_REGEN_DISABLED", function()
	explain("fight")
	ticker:SetShown(next(compiled) ~= nil)
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	forget()
	countAnew()
	checkCast(GetTime())
	opened, ends = {}, {}
	explain("fight")
	if pending then return apply() end
	if not next(compiled) then return end
	allowTries()
	think()
end)
for _, event in ipairs({ "UPDATE_SHAPESHIFT_FORM", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_UNGHOST" }) do ns.On(event, function() think() end) end
-- A cast that death cut short may never be told to have stopped.
for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE" }) do
	ns.On(event, function()
		checkCast(GetTime())
		think()
	end)
end

function ns.commands.rotlog()
	if not trace[1] then return ns.log("rotlog: nothing yet. Press a button with a rotation, then type /fct rotlog.") end
	for i = math.max(1, #trace - TRACE_PRINT + 1), #trace do ns.log("rotlog: " .. trace[i]) end
end
ns.On("PLAYER_LOGOUT", function() if ns.db then ns.db.rotLog = trace end end)
