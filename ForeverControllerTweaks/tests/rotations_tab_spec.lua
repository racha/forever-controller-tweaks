-- The Rotations tab on the full panel stub, driven with the pad: lua tests/rotations_tab_spec.lua
-- The core from its TOC (Glyphs aside), first without the module, then with it, on a warrior: a new rotation from a
-- ready-made list and an empty one, Add spell through the action picker, a spell's menu and both its conditions,
-- moving with the focus, scrolling, Target next enemy, rename, delete with a binding, combat, a spell not known.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."
local W = dofile(here .. "/panel_stub.lua")

local raw = { name = "Test Pad", vendorID = 0x045e, productID = 0x0b00, rawButtons = {}, rawAxes = {} }
for i = 0, 20 do raw.rawButtons[i] = false end
for i = 0, 9 do raw.rawAxes[i] = 0 end
W.raw = raw
Settings = setmetatable({}, { __index = function() return function() return {}, { AddInitializer = function() end } end end })
function CreateSettingsButtonInitializer() return {} end
function SecureCmdOptionParse() return "1" end
function SecureHandlerSetFrameRef(frame, label, ref) frame:SetAttribute("frameref-" .. label, ref) end

-- The warrior's spells by id: { name, rank, helpful, passive }, and the book, which a spell can leave.
local SPELLS = {
	[6673] = { "Battle Shout", nil, true }, [12294] = { "Mortal Strike" }, [78] = { "Heroic Strike", 1 }, [284] = { "Heroic Strike", 2 }, [772] = { "Rend" },
	[7384] = { "Overpower" }, [71] = { "Defensive Stance", nil, true }, [100] = { "Charge" }, [12295] = { "Tactical Mastery", nil, nil, true }, [2649] = { "Growl" }, [23881] = { "Bloodthirst" }, [20162] = { "Seal of the Crusader", nil, true },
}
local book = { 6673, 12294, 78, 284, 772, 7384, 71, 100, 12295 }
local function known(name)
	for i = #book, 1, -1 do if SPELLS[book[i]][1] == name then return book[i] end end
end
function UnitClass() return "Warrior", "WARRIOR" end
function GetSpellBaseCooldown() return 0, 1500 end
C_Spell = {
	GetSpellName = function(id) return SPELLS[id] and SPELLS[id][1] end,
	GetSpellSubtext = function(id) return SPELLS[id] and SPELLS[id][2] and "Rank " .. SPELLS[id][2] or "" end,
	GetSpellInfo = function(name)
		local id = known(name)
		return id and { name = name, spellID = id, iconID = id, castTime = 0 } or nil
	end,
	GetSpellTexture = function(id) return id end,
	IsSpellHarmful = function(id) return not SPELLS[id][3] end, IsSpellHelpful = function(id) return SPELLS[id][3] == true end,
	PickupSpell = function() end,
}
C_SpellBook = {
	GetNumSpellBookSkillLines = function() return 1 end,
	GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book } end,
	GetSpellBookItemInfo = function(slot, bank)
		local id = bank == 1 and 2649 or book[slot]
		return { spellID = id, name = SPELLS[id][1], subName = C_Spell.GetSpellSubtext(id), iconID = id }
	end,
	IsSpellBookItemPassive = function(slot, bank) return bank == 0 and SPELLS[book[slot]][4] == true end,
	HasPetSpells = function() return 1 end,
}
W.macros = { { name = "My macro", icon = 1, body = "/dance" } }

local ns = {}
for line in io.lines(dir .. "/ForeverControllerTweaks.toc") do
	if line:match("%.lua$") and not line:match("Glyphs%.lua") then assert(loadfile(dir .. "/" .. line))("ForeverControllerTweaks", ns) end
end
W.fire("ADDON_LOADED", "ForeverControllerTweaks")

local checks = 0
local function check(ok, msg)
	checks = checks + 1
	if not ok then error("FAIL: " .. msg, 2) end
end
local function same(got, wanted, msg) check(got == wanted, msg .. ": " .. tostring(got) .. ", wanted " .. tostring(wanted)) end
local UI, L = ns.UI, ns.UI.L

-- Module off: no tab and no command.
local function tabNames()
	local out = {}
	for i, spec in ipairs(UI.TABS) do out[i] = spec[2] end
	return table.concat(out, ",")
end
same(tabNames(), "Bindings,Tweaks,Settings", "module off: no Rotations tab")
check(not ns.Rotations and not ns.commands.rotations, "module off: no API, no command")

for _, module in ipairs({ "Rotations", "Rings" }) do
	local name = "ForeverControllerTweaks_" .. module
	local folder = dir .. "/../" .. name
	for line in io.lines(folder .. "/" .. name .. ".toc") do
		if line:match("%.lua$") then assert(loadfile(folder .. "/" .. line))(name, {}) end
	end
	W.fire("ADDON_LOADED", name)
end
W.fire("PLAYER_LOGIN")
W.fire("PLAYER_ENTERING_WORLD")
W.advance(2.5)
UI.CloseAll()
local Rotations = ns.Rotations
same(tabNames(), "Bindings,Rings,Rotations,Tweaks,Settings", "module on: the tab after Rings")

---------------------------------------------------------------------------------------------------------------------
-- Driving the tab

local w
local function press(...)
	for _, key in ipairs({ ... }) do W.press(w, key) W.advance(0.1) end
end
-- The nodes' rows in either column, as the player reads them.
local function left()
	local out = {}
	for _, node in ipairs(w.nodes) do
		local r = node.region
		if not r.step and not r.control then out[#out + 1] = r.name.text .. (r.lit.shown and "*" or "") end
	end
	return table.concat(out, "|")
end
local function right()
	local out = {}
	for _, node in ipairs(w.nodes) do
		local r = node.region
		if r.step then out[#out + 1] = r.number.text .. " " .. r.name.text .. (r.when.text ~= "" and " = " .. r.when.text or "") end
	end
	return table.concat(out, "|")
end
local function focused() return w.focus.region.name.text end
local function said(text)
	for _, line in ipairs(W.log) do if line:find(text, 1, true) then return true end end
	return false
end
local function shows(text)
	for _, fs in ipairs(w.strings) do if fs.text == text and fs.shown then return true end end
	return false
end
local function tooltip()
	for _, f in ipairs(W.frames) do
		if f.title and type(f.lines) == "table" and type(f.actions) == "table" and f.shown then
			local out = { f.title.text }
			for _, line in ipairs(f.lines) do if line.shown then out[#out + 1] = line.text end end
			return table.concat(out, "|")
		end
	end
end
local function footer()
	local out = {}
	for _, prompt in ipairs(w.footer.prompts) do if prompt:IsShown() then out[prompt.key] = prompt.label.text end end
	return out
end
-- The open picker's rows, the focused one with >, the current one with *.
local function picker()
	local out = {}
	for _, f in ipairs(W.frames) do
		if f.tick and f.highlight and f.index and f:IsVisible() then out[#out + 1] = (f.highlight.shown and ">" or "") .. f.name.text .. (f.tick.shown and "*" or "") end
	end
	return table.concat(out, "|")
end
-- Picks the open list's row with this name.
local function pick(name)
	for _ = 1, 40 do
		if (picker() .. "|"):gsub("%*", ""):find(">" .. name .. "|", 1, true) then return press("PAD1") end
		press("PADDDOWN")
	end
	error("not in the list: " .. name .. " in " .. picker(), 2)
end
local function steps(id)
	local out = {}
	for i, step in ipairs(Rotations.Get(id).steps) do out[i] = step.name .. ":" .. step.when .. (step.also and "+" .. table.concat(step.also, "+") or "") end
	return table.concat(out, " ")
end

---------------------------------------------------------------------------------------------------------------------
-- Empty, then new ones

SlashCmdList.FOREVERCONTROLLERTWEAKS("rotations")
w = UI.Current()
check(w and w.tabs.specs[w.tabs.index].rotations, "/fct rotations opens the tab")
UI.CloseAll()
ns.commands.rings()
UI.Current().tabs:Step(1)
check(UI.Current() == w, "R1 from Rings reaches the tab")
same(focused(), "New rotation", "none yet: opens on New rotation")
same(left(), "New rotation", "none yet: only New rotation")
same(right(), "", "none yet: nothing on the right")
check(shows(L.ROTATIONS_NO_LIST) and shows("Rotations 0 / 20") and shows(L.ROTATIONS_HINT), "none yet: the text, the count and the hint")
press("PADDRIGHT", "PADDDOWN", "PADDUP", "PAD3")
same(focused(), "New rotation", "none yet: the focus has nowhere to go")

press("PAD1")
same(picker(), ">My spells|Arms|Fury|Tank|Empty", "New rotation offers My spells, every list of the class, then Empty")
check(tooltip():find("Made from the spells you know now", 1, true), "My spells' tip: " .. tooltip())
local function offered(name)
	for _, f in ipairs(W.frames) do if f.tick and f.highlight and f.index and f:IsVisible() and f.name.text == name then return f end end
end
local fury, blank = offered("Fury"), offered("Empty")
check(fury.name.font == "GameFontDisable" and fury.note.text == "Learn Bloodthirst first." and fury.icon.desat == true and fury.icon.texture == 23881, "a list to learn first: greyed, with its icon and why")
check(offered("Arms").name.font == "GameFontHighlight" and offered("Arms").note.text == "" and offered("Arms").icon.texture == 12294 and blank.icon.texture, "the others not, all with an icon")
press("PADDDOWN")
check(tooltip():find("Rend stays up, then Overpower", 1, true), "with the list's tip: " .. tooltip())
pick("Fury")
check(w.modal and #Rotations.List() == 0 and picker() == "My spells|Arms|>Fury|Tank|Empty", "a greyed one can't be picked: " .. picker())
check(tooltip():find("Learn Bloodthirst first.", 1, true), "and says why: " .. tooltip())
press("PAD2")
check(not w.modal and UI.Current() == w and focused() == "New rotation", "B closes the list only, back on New rotation")
press("PAD1")
pick("Arms")
same(left(), "Arms*|New rotation", "the new rotation is selected")
same(focused(), "Arms", "and focused")
local arms = Rotations.List()[1].id
same(steps(arms), "Battle Shout:self Rend:keep Overpower:ready Mortal Strike:ready Heroic Strike:rage", "made from the ready-made list")
same(right(), "1 Battle Shout = Keep on me|2 Rend = Keep on target|3 Overpower = When ready|4 Mortal Strike = When ready|5 Heroic Strike = 30+ rage| Add spell", "its spells, then Add spell")
check(shows("Rotations 1 / 20"), "the count follows")
same(tooltip(), "Arms|5 spells.|Not on a button yet. Put it on one in Bindings or Touch.", "its tooltip says what to do next")

press("PADDDOWN", "PAD1")
pick("Empty")
same(left(), "Arms|Rotation*|New rotation", "an empty one, selected")
local empty = Rotations.List()[2].id
check(right() == " Add spell" and shows(L.ROTATIONS_NO_SPELLS), "no spells: Add spell and the text")
same(footer().PAD1 .. "|" .. footer().PAD3 .. "|" .. footer().PADLSHOULDER, "Edit spells|Rename|Rings", "footer on a rotation")
press("PADDUP")
check(left() == "Arms*|Rotation|New rotation" and right():find("Battle Shout", 1, true), "moving onto a row selects it")
press("PADDDOWN")

---------------------------------------------------------------------------------------------------------------------
-- Add spell

press("PADDRIGHT")
same(focused(), "Add spell", "right: into the spells")
press("PAD1")
same(picker(), ">Battle Shout|Charge|Defensive Stance|Heroic Strike|Mortal Strike|Overpower|Rend", "the picker: spells only, no passive, pet spell, item, macro, action, ring or clear row")
same(tostring(footer().PAD3) .. tostring(footer().PADRSHOULDER), "nilnil", "nothing to clear, one category")
press("PADDDOWN", "PAD3", "PADDRIGHT", "PADRSHOULDER")
check(picker():find("|>Charge|", 1, true), "Square, right and R1 do nothing in it: " .. picker())
press("PAD2")
check(#Rotations.Get(empty).steps == 0 and focused() == "Add spell", "backing out adds nothing, back on Add spell")
press("PAD1")
pick("Heroic Strike")
same(steps(empty), "Heroic Strike:ready", "a ranked spell is added without a ranks page")
check(focused() == "Heroic Strike" and not shows(L.ROTATIONS_NO_SPELLS), "and focused")
press("PADDDOWN", "PAD1")
pick("Rend")
press("PADDDOWN", "PAD1")
pick("Battle Shout")
same(steps(empty), "Heroic Strike:ready Rend:keep Battle Shout:self", "each at the end, with its default condition")
local addStep = Rotations.AddStep
Rotations.AddStep = function() return nil, "No room." end
press("PADDDOWN", "PAD1", "PAD1")
check(UI.DialogShown() and UI.Dialog().Text.text == "No room.", "a refused add shows the engine's reason")
Rotations.AddStep = addStep
press("PAD1")

---------------------------------------------------------------------------------------------------------------------
-- A spell's menu, its conditions, moving, removing

press("PADDUP", "PADDUP", "PADDUP")
same(focused(), "Heroic Strike", "up to the first spell")
same(footer().PAD1 .. "|" .. footer().PAD3, "Change|Remove", "footer on a spell")
press("PAD1")
same(picker(), ">When|And also|Move down|Remove", "the first spell's menu: no Move up")
pick("When")
check(picker():find("^>When ready%*|Keep on target|"), "When: the conditions, the current one marked and focused: " .. picker())
pick("3+ enemies")
same(steps(empty), "Heroic Strike:many:3 Rend:keep Battle Shout:self", "When is set")
same(focused(), "Heroic Strike", "the focus is back on the spell")
check(L.ROTATIONS_TIPS.many:find("Enemy nameplates must be on.", 1, true) and tooltip():find(L.ROTATIONS_TIPS.many, 1, true), "its tooltip explains the condition")
press("PAD1")
pick("When")
for _ = 1, 20 do if not picker():find(">To start a fight", 1, true) then press("PADDDOWN") end end
check(tooltip():find("Casts only before the fight has started. Good for a long cast.", 1, true), "To start a fight, in the list: " .. tooltip())
check(not picker():find("nearly instant", 1, true) and L.ROTATIONS_TIPS.quick, "When nearly instant isn't there for a spell that is always instant: " .. picker())
press("PAD2")
press("PAD1")
pick("And also")
same(picker(), ">Nothing else*|Me|Target|Fight", "And also: Nothing else first and current, then the groups")
press("PADDDOWN")
check(tooltip():find(L.ROTATIONS_GROUP_TIPS.me, 1, true), "a group's tip: " .. tooltip())
pick("Fight")
same(picker(), ">In a fight|Out of a fight", "none of the first one's kind")
pick("In a fight")
check(w.modal and picker() == ">In a fight*|Out of a fight", "ticked, and the list stays open: " .. picker())
same(steps(empty), "Heroic Strike:many:3+combat Rend:keep Battle Shout:self", "and saved")
check(right():find("1 Heroic Strike = 3+ enemies, In a fight", 1, true), "on the row at once: " .. right())
pick("Out of a fight")
same(picker(), "In a fight|>Out of a fight*", "its opposite takes its place")
same(steps(empty), "Heroic Strike:many:3+!combat Rend:keep Battle Shout:self", "one of the two only")
pick("Out of a fight")
same(picker(), "In a fight|>Out of a fight", "the same again unticks it")
pick("In a fight")
press("PAD2")
check(not w.modal and focused() == "Heroic Strike", "B: back on the spell")
press("PAD1")
pick("And also")
check(picker():find("^>Nothing else|Me|Target|Fight") and offered("Fight").note.text == "1 ticked" and offered("Fight").name.font == "GameFontHighlight" and offered("Me").note.text == "", "a group says how many are ticked: " .. picker())
pick("Target")
for _ = 1, 3 do press("PADDDOWN") end
check(tooltip():find(L.ROTATIONS_NOT_TIPS.thp, 1, true) and tooltip():find(L.ROTATIONS_HIDDEN, 1, true), "an opposite's own tip, and that dungeons can hide it: " .. tooltip())
pick("Target is Dragonkin")
check(picker():find(">Target is Dragonkin*", 1, true), "a line further down: the list stays on it: " .. picker())
pick("Boss or elite")
check(right():find("1 Heroic Strike = 3+ enemies, In a fight, Target is Dragonkin, Boss or elite", 1, true), "all on the row: " .. right())
pick("Target is casting")
check(UI.DialogShown() and UI.Dialog().Text.text == "A spell takes 3 further conditions. Untick one first." and not w.modal, "a fourth: refused, with the reason")
press("PAD1")
same(steps(empty), "Heroic Strike:many:3+combat+kind:2+boss Rend:keep Battle Shout:self", "and nothing changed")
check(tooltip():find(L.ROTATIONS_TIPS.many, 1, true) and tooltip():find(L.ROTATIONS_TIPS.combat, 1, true) and tooltip():find(L.ROTATIONS_TIPS.boss, 1, true), "the row's tooltip explains them all: " .. tooltip())
press("PAD1")
pick("And also")
pick("Target")
check(picker():find(">Target is Dragonkin*", 1, true), "opened again: on a ticked one: " .. picker())
pick("Boss or elite")
pick("Target is casting")
same(steps(empty), "Heroic Strike:many:3+combat+kind:2+kick Rend:keep Battle Shout:self", "one unticked: room for another")
press("PAD2")
for _, choice in ipairs(Rotations.AlsoConditions({ id = 78, when = "ready" })) do
	local no, kind = choice.value:match("^(!?)(%a+)")
	check((no == "!" and L.ROTATIONS_NOT_TIPS or L.ROTATIONS_TIPS)[kind], "a tip for " .. choice.value)
end
press("PAD1")
pick("And also")
pick("Nothing else")
same(steps(empty), "Heroic Strike:many:3 Rend:keep Battle Shout:self", "Nothing else clears them")

press("PAD1")
pick("Move down")
same(steps(empty), "Rend:keep Heroic Strike:many:3 Battle Shout:self", "moved down")
same(focused() .. w.focus.region.number.text, "Heroic Strike2", "the focus follows")
press("PAD1")
same(picker(), ">When|And also|Move up|Move down|Remove", "in the middle: the whole menu")
pick("Move down")
press("PAD1")
same(picker(), ">When|And also|Move up|Remove", "the last spell's menu: no Move down")
pick("Move up")
same(focused() .. w.focus.region.number.text, "Heroic Strike2", "and up")
press("PAD3")
check(steps(empty) == "Rend:keep Battle Shout:self" and not UI.DialogShown() and focused() == "Battle Shout", "Square removes it without asking, the next one focused")
press("PAD1")
pick("Remove")
same(steps(empty), "Rend:keep", "so does the menu's Remove")
press("PAD3")
check(#Rotations.Get(empty).steps == 1 and focused() == "Add spell", "Square on Add spell does nothing")
local rowOf = {}
for _, node in ipairs(w.nodes) do rowOf[node.region.name.text] = node.region end
rowOf["Add spell"]:Fire("OnClick", "RightButton")
check(not w.modal, "nor does a right click on it")
rowOf.Rend:Fire("OnEnter")
same(focused(), "Rend", "the mouse focuses a row")
press("PADDDOWN")
same(focused(), "Add spell", "and the D-pad goes on from there")
rowOf.Arms:Fire("OnEnter")
check(left() == "Arms*|Rotation|New rotation" and focused() == "Arms" and right():find("Overpower", 1, true), "the mouse on a rotation selects it")
rowOf.Rotation:Fire("OnEnter")
for _, node in ipairs(w.nodes) do rowOf[node.region.name.text] = node.region end
rowOf.Rend:Fire("OnClick", "LeftButton")
check(w.modal and picker() == ">When|And also|Remove", "a click opens its menu: " .. picker())
press("PAD2")

---------------------------------------------------------------------------------------------------------------------
-- Target next enemy

press("PADDDOWN", "PADDDOWN")
same(focused(), "Target next enemy", "down past Add spell")
press("PAD1")
check(Rotations.Get(empty).hunt == true and not Rotations.Get(arms).hunt and w.focus.region.control.check.shown, "ticked, for the selected rotation only")
press("PAD1")
check(not Rotations.Get(empty).hunt and not w.focus.region.control.check.shown, "and unticked")
press("PADDUP")
same(focused(), "Add spell", "up: back to the spells")
press("PADDLEFT")
same(focused(), "Rotation", "left: back to the rotation")

---------------------------------------------------------------------------------------------------------------------
-- A spell this character doesn't know, and one it learns with the tab open

press("PADDUP")
local all = book
book = { 6673, 78, 284, 772, 7384, 71, 100, 12295 }
W.fire("SPELLS_CHANGED")
W.advance(0.1)
local function mortal() for _, node in ipairs(w.nodes) do if node.region.name.text == "Mortal Strike" then return node end end end
local row = mortal().region
check(row.name.font == "GameFontDisable" and row.when.font == "GameFontDisable" and row.icon.desat == true, "a spell not known is greyed")
w:Focus(mortal())
same(tooltip(), "Mortal Strike|This character doesn't know this spell. It is skipped.", "and says so")
book = all
W.fire("SPELLS_CHANGED")
W.advance(0.1)
row = mortal().region
check(row.name.font == "GameFontHighlight" and row.when.font == "GameFontNormal" and not row.icon.desat, "learned with the tab open: normal again")

---------------------------------------------------------------------------------------------------------------------
-- 20 spells scroll, 20 rotations too

UI.CloseAll()
local long = assert(Rotations.New())
for i = 1, 20 do assert(Rotations.AddStep(long.id, { id = "spell:" .. (i % 2 == 0 and 772 or 78) })) end
Rotations.SettingsTab.Open(long.id)
same(focused(), long.name, "opened on a rotation: selected and focused")
local bars = {}
for _, f in ipairs(W.frames) do if f.arrows and f.parent == w then bars[f.x > 400 and "steps" or "list"] = f end end
check(bars.steps.shown and not bars.list.shown, "a scroll bar on the right only")
local function numbers() local first, last = right():match("^(%d+) "), right():match("|(%d+) [^|]*$") return first .. "-" .. last end
same(numbers(), "1-14", "14 in view")
press("PADDRIGHT")
for i = 2, 20 do
	press("PADDDOWN")
	same(w.focus.region.number.text, i, "down reaches spell " .. i)
end
same(numbers(), "7-20", "scrolled with the focus; no Add spell at 20")
press("PADDDOWN")
same(focused(), "Target next enemy", "then Target next enemy")
press("PADDUP")
same(w.focus.region.number.text, 20, "and back")
w.focus.region:Fire("OnMouseWheel", 1)
same(numbers() .. " " .. w.focus.region.number.text, "6-19 19", "the wheel scrolls, the focus moves into view")
bars.steps.arrows[1]:Click()
same(numbers(), "7-20", "the bar's arrow too")
press("PADDUP")
press("PAD1")
pick("Move up")
same(w.focus.region.number.text, 17, "a move in a scrolled list keeps the focus on the spell")
for _ = 1, 17 do press("PADDUP") end
same(numbers() .. " " .. w.focus.region.number.text, "1-14 1", "back up to the first")
press("PADDLEFT")

while #Rotations.List() < Rotations.MAX_ROTATIONS do assert(Rotations.New()) end
W.advance(0.1)
for _ = 1, 25 do press("PADDDOWN") end
same(focused(), "New rotation", "20 rotations: down reaches New rotation")
check(bars.list.shown and shows("Rotations 20 / 20"), "with a scroll bar")
press("PAD1")
check(UI.DialogShown() and UI.Dialog().Text.text:find("the most there can be", 1, true), "a 21st is refused with the engine's reason")
press("PAD1")
for i = #Rotations.List(), 3, -1 do assert(Rotations.Delete(Rotations.List()[i].id)) end
W.advance(0.1)
same(left(), "Arms|Rotation*|New rotation", "deleted elsewhere: the list follows, on the one left nearest")
for _ = 1, 5 do press("PADDUP") end
press("PADDDOWN")
same(focused(), "Rotation", "the focus on the second one")

---------------------------------------------------------------------------------------------------------------------
-- Rename

local function renameBox()
	for _, f in ipairs(W.frames) do if rawget(f, "ForeverControllerTweaksSave") and f:IsVisible() then return f end end
end
press("PAD3")
local edit = renameBox()
check(edit and not UI.Current() and edit:GetText() == "Rotation", "Square on a rotation: the window hides, our box asks")
edit:SetText("  Burst  ")
edit.ForeverControllerTweaksSave()
W.advance(0.1)
check(Rotations.Get(empty).name == "Burst" and UI.Current() == w and not edit:IsVisible() and focused() == "Burst", "saved, and back on it")
press("PAD3")
edit:SetText("   ")
edit:Fire("OnEnterPressed")
check(Rotations.Get(empty).name == "Burst" and said("A rotation needs a name.") and UI.Current() == w, "an empty name is refused")
press("PAD3")
edit:SetText(("x"):rep(40))
edit:Fire("OnEnterPressed")
same(#Rotations.Get(empty).name, Rotations.NAME_MAX, "a long one is cut")
press("PAD3")
edit:SetText("Nope")
edit:Fire("OnEscapePressed")
check(Rotations.Get(empty).name ~= "Nope" and UI.Current() == w, "Escape keeps the name")
W.advance(0.1)

---------------------------------------------------------------------------------------------------------------------
-- More: rename, delete with its buttons

assert(ns.Face.SetCellEntry("P1", "L", { id = "rotation:" .. empty, name = "Rotation: x", icon = 5, kind = "rotation" }, 1))
W.advance(0.1)
check(tooltip():find("1 spells, on 1 button(s).", 1, true) and not tooltip():find("Not on a button", 1, true), "on a button: the tooltip counts it: " .. tooltip())
press("PADDRIGHT", "PAD4")
check(picker():find(L.ROTATIONS_RENAME_TITLE .. "|Delete|", 1, true) and picker():find(L.SETUP_GUIDE, 1, true), "Triangle: Rename, Delete, then the common entries: " .. picker())
pick("Delete")
local dialog = UI.Dialog()
check(dialog.Text.text:find(Rotations.Get(empty).name, 1, true) and dialog.SubText.text:find("on 1 of", 1, true), "asks, with the name and the number of buttons")
press("PAD2")
check(Rotations.Get(empty), "B keeps it")
press("PAD4")
pick("Delete")
press("PAD1")
check(not Rotations.Get(empty) and not ns.Face.CellEntry("P1", "L"), "deleted, its button cleared")
check(left() == "Arms*|New rotation" and focused() == "Arms", "the one beside it is selected: " .. left())

---------------------------------------------------------------------------------------------------------------------
-- Combat

local before = steps(arms)
local function refused(what, act)
	W.log = {}
	act()
	W.advance(0.1)
	check(steps(arms) == before and #Rotations.List() == 1 and not Rotations.Get(arms).hunt and not w.modal, what .. ": nothing changed")
	check(said("Controller Tweaks changes rotations out of combat only."), what .. ": says why")
end
local byName = {}
for _, node in ipairs(w.nodes) do byName[node.region.name.text] = node.region end
W.combat = true
refused("combat, New rotation", function() byName["New rotation"]:Click() end)
refused("combat, a spell", function() byName.Overpower:Click() end)
refused("combat, removing", function() byName.Overpower:Click("RightButton") end)
refused("combat, Add spell", function() byName["Add spell"]:Click() end)
refused("combat, Target next enemy", function() byName["Target next enemy"]:Click() end)
refused("combat, renaming", function() byName.Arms:Click("RightButton") end)
check(not renameBox(), "combat: no rename box")
W.combat = false

-- A fight closes whatever is open; the tab opens again after it.
local function fight()
	W.fire("PLAYER_REGEN_DISABLED")
	W.combat = true
	W.advance(0.1)
	check(not UI.Current() and not w.modal and not renameBox() and not UI.DialogShown(), "a fight closes it")
	W.combat = false
	W.fire("PLAYER_REGEN_ENABLED")
	W.advance(1)
	Rotations.SettingsTab.Open()
	same(focused(), "Arms", "opened again on the rotation")
end
fight()
press("PADDRIGHT", "PAD1")
check(w.modal, "a spell's menu is open")
fight()
press("PADDRIGHT", "PAD1")
pick("When")
fight()
press("PADDDOWN", "PAD1")
check(w.modal, "the ready-made lists are open")
fight()
press("PADDRIGHT", "PADDDOWN", "PADDDOWN", "PADDDOWN", "PADDDOWN", "PADDDOWN", "PAD1")
check(picker():find("Charge", 1, true), "the spells are open")
fight()
press("PAD3")
check(renameBox(), "the rename box is open")
fight()
same(steps(arms), before, "and none of it changed anything")

press("PADDDOWN", "PAD1")
pick("My spells")
same(steps(Rotations.List()[2].id), "Battle Shout:self Overpower:ready Mortal Strike:ready Rend:keep Heroic Strike:rage", "My spells: from the spells known")
same(focused(), "My spells", "selected and focused")

-- A seal kept on the target is cast to be judged: its own words, in the When list and on its row.
book[#book + 1] = 20162
local seals = Rotations.New().id
assert(Rotations.AddStep(seals, { id = "spell:20162" }))
W.advance(0.1)
press("PADDDOWN", "PADDRIGHT")
check(focused() == "Seal of the Crusader" and tooltip():find("Casts when its buff is missing from you.", 1, true), "Keep on me: as any buff: " .. tostring(tooltip()))
press("PAD1")
pick("When")
for _ = 1, 20 do if not picker():find(">Keep on target", 1, true) then press("PADDDOWN") end end
check(tooltip():find("Casts to be judged: when what its Judgement leaves is missing from the target. Then your other seal comes back.", 1, true), "Keep on target of a seal, in the list: " .. tooltip())
press("PAD1")
check(steps(seals) == "Seal of the Crusader:keep" and tooltip():find("Casts to be judged", 1, true), "and on its row: " .. tooltip())
assert(Rotations.Delete(seals))
book[#book] = nil
W.advance(0.1)
press("PADDLEFT", "PADDUP", "PADDUP", "PADDDOWN")
same(focused(), "My spells", "back on My spells")

-- Every class before it has learned anything: all its lists are there, grey, and none can be picked.
local learnt = book
book = {}
press("PADDDOWN")
for class, count in pairs({ WARRIOR = 3, PALADIN = 2, HUNTER = 2, ROGUE = 3, PRIEST = 2, SHAMAN = 2, DRUID = 3, WARLOCK = 4, MAGE = 4 }) do
	function UnitClass() return class, class end
	press("PAD1")
	local lists = Rotations.Available()
	check(#lists == count + 1, class .. ": My spells and " .. count .. " lists")
	for i, list in ipairs(lists) do
		local row = offered(list.name)
		check(row.name.font == "GameFontDisable" and row.icon.desat == true, class .. ": " .. list.name .. " is grey")
		same(row.note.text, i == 1 and "You don't know any of its spells yet." or "Learn " .. list.missing .. " first.", class .. ": " .. list.name .. " says why")
		pick(list.name)
		check(w.modal and #Rotations.List() == 2, class .. ": " .. list.name .. " can't be picked")
	end
	press("PAD2")
end
book = learnt
function UnitClass() return "Warrior", "WARRIOR" end

press("PAD2")
check(not UI.Current(), "B closes the tab")
for _, line in ipairs(W.log) do check(not (line:find("error") or line:find("blocked")), "no error: " .. line) end
io.stdout:write("rotations_tab_spec: ", checks, " checks passed\n")
