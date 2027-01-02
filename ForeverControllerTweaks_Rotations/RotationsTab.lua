-- Forever Controller Tweaks "Rotations" side tab, built like the Rings tab: the rotations on the left (a row per
-- rotation, then New rotation), the selected one's spells on the right in the order a press tries them (then Add
-- spell), and its Target next enemy checkbox under them. A on a spell opens its menu, X removes it; X on a rotation
-- renames it. The menu, the conditions and the ready-made lists are the action picker's list mode, which explains the
-- focused entry beside it. Both columns scroll with the focus, so what is focused is kept here, not as a row.
local ns = ForeverControllerTweaks
local UI, Rotations = ns.UI, ns.Rotations
local L = UI.L

local S = {}
Rotations.SettingsTab = S

local STRINGS = {
	ROTATIONS_TAB = "Rotations", ROTATIONS_TITLE = "Controller Tweaks · Rotations",
	ROTATIONS_HINT = "One button casts the first spell on the list that is due. Tap it for every cast. Put a rotation on any button in Bindings or Touch.",
	ROTATIONS_LIST = "Your rotations", ROTATIONS_COUNT = "Rotations %d / %d",
	ROTATIONS_NEW = "New rotation", ROTATIONS_NEW_TIP = "Ready-made lists for your class, one from the spells you know, or an empty one.",
	ROTATIONS_BLANK = "Empty", ROTATIONS_BLANK_TIP = "A rotation without spells, to fill yourself.",
	ROTATIONS_NO_LIST = "No rotations yet. New rotation has ready-made lists for your class.", ROTATIONS_NO_SPELLS = "No spells yet. Add one with Add spell.",
	ROTATIONS_EDIT = "Edit spells", ROTATIONS_ROW_TIP = "%d spells, on %d button(s).",
	ROTATIONS_ROW_SPELLS = "%d spells.", ROTATIONS_NO_BUTTON = "Not on a button yet. Put it on one in Bindings or Touch.",
	ROTATIONS_ADD = "Add spell", ROTATIONS_ADD_TIP = "Adds a spell at the end of the list. A rotation holds up to %d.",
	ROTATIONS_UNKNOWN = "This character doesn't know this spell. It is skipped.", ROTATIONS_NO_NAME = "Unknown spell",
	ROTATIONS_WHEN = "When", ROTATIONS_WHEN_TIP = "What must be true for this spell to be cast.",
	ROTATIONS_ALSO = "And also", ROTATIONS_ALSO_TIP = "Up to 3 further conditions: the spell is cast only when all of them are true.",
	ROTATIONS_NONE = "Nothing else", ROTATIONS_NONE_TIP = "The first condition is enough. Unticks all the others.",
	ROTATIONS_GROUPS = { me = "Me", target = "Target", fight = "Fight" }, ROTATIONS_TICKED = "%d ticked",
	ROTATIONS_GROUP_TIPS = { me = "Aggro, health, power, moving, stealth, pet and group.", target = "Its health, its rank, what it is and whether it casts.", fight = "In or out of a fight, and how many enemies are near." },
	ROTATIONS_UP = "Move up", ROTATIONS_UP_TIP = "Tried one place sooner.", ROTATIONS_DOWN = "Move down", ROTATIONS_DOWN_TIP = "Tried one place later.",
	ROTATIONS_REMOVE = "Remove", ROTATIONS_REMOVE_TIP = "Takes the spell off this list.",
	ROTATIONS_HUNT = "Target next enemy", ROTATIONS_HUNT_TIP = "In a fight with no living target, a press targets the nearest enemy first.",
	ROTATIONS_RENAME = "Rename", ROTATIONS_RENAME_TITLE = "Rename rotation", ROTATIONS_RENAME_HINT = "Enter or the keyboard's Send saves, Escape or Close cancels.",
	ROTATIONS_DELETE = "Delete", ROTATIONS_DELETE_TEXT = "Delete the rotation \"%s\"?", ROTATIONS_DELETE_SUB = "It is on %d of this character's button(s): they will be cleared.",
	ROTATIONS_DELETE_TIP = "Deletes the rotation and clears every button that holds it.",
	ROTATIONS_COMBAT = "Controller Tweaks changes rotations out of combat only.",
	-- By a condition's kind (Rotations.lua).
	ROTATIONS_TIPS = {
		ready = "Casts when it is off cooldown, in range and you can pay for it.",
		keep = "Casts when its effect is missing from the target or about to run out.",
		judged = "Casts to be judged: when what its Judgement leaves is missing from the target. Then your other seal comes back.",
		self = "Casts when its buff is missing from you.",
		proc = "Casts while you have this buff.",
		cp = "Casts with this many combo points or more.",
		many = "Casts with this many enemies or more in range. Enemy nameplates must be on.",
		one = "Casts with no more than one enemy in range. Enemy nameplates must be on.",
		rage = "Casts with 30 rage or more.",
		open = "Casts once in every fight.",
		pull = "Casts only before the fight has started. Good for a long cast.",
		quick = "Casts when a buff has made it nearly instant.",
		kick = "Casts while the target is casting a spell.",
		boss = "Casts when the target is a boss or an elite.",
		elite = "Casts when the target is an elite, but not a boss.",
		skull = "Casts when the target is a boss: a skull instead of a level, or a world boss.",
		player = "Casts when the target is a player.",
		caster = "Casts when the target uses mana.",
		kind = "Casts when the target is of this kind. It can only be of one.",
		thp = "Casts while the target has less health than this.",
		hp = "Casts while you have less health than this.",
		mana = "Casts while you have less mana than this. It counts rage or energy when you use that.",
		aggro = "Casts while the target attacks you.",
		moving = "Casts while you move.",
		stealth = "Casts while you are stealthed.",
		pet = "Casts while your pet is out.",
		group = "Casts while you are in a party or raid.",
		combat = "Casts only in a fight.",
	},
	-- Of the opposites.
	ROTATIONS_NOT_TIPS = {
		cp = "Casts with fewer combo points than this.",
		many = "Casts with fewer enemies than this in range. Enemy nameplates must be on.",
		rage = "Casts with less than 30 rage.",
		kick = "Casts while the target isn't casting a spell.",
		boss = "Casts when the target is neither a boss nor an elite.",
		elite = "Casts when the target is a boss or a normal enemy.",
		skull = "Casts when the target is anything but a boss. An elite is fine.",
		player = "Casts when the target isn't a player.",
		caster = "Casts when the target doesn't use mana.",
		kind = "Casts when the target is of any other kind.",
		thp = "Casts while the target has this much health or more.",
		hp = "Casts while you have this much health or more.",
		mana = "Casts while you have this much mana or more. It counts rage or energy when you use that.",
		aggro = "Casts while the target doesn't attack you.",
		moving = "Casts while you stand still.",
		stealth = "Casts while you aren't stealthed.",
		pet = "Casts while you have no pet out.",
		group = "Casts while you are alone.",
		combat = "Casts only out of a fight.",
	},
	ROTATIONS_HIDDEN = "In dungeons the game can hide this from addons. The spell is skipped then.",
}
for key, text in pairs(STRINGS) do L[key] = text end

-- The Rings tab's two content boxes, each under its section pill.
local LEFT_X, TOP_Y, LEFT_W, RIGHT_X, RIGHT_W, BOX_H, PILL_W = 24, 84, 300, 344, 832, 526, 197
local MARGIN, ROW_W, STEP_W, ROW_H, ROW_PITCH, LIST_Y = 16, 268, 800, 28, 30, TOP_Y + 58
-- Rows in view; the right column leaves the box's foot to Target next enemy.
local VISIBLE = { list = 15, steps = 14 }
-- A column's scroll bar, as on the Keyboard tab's quick messages: its left BAR_X in from the box's right; rows give up
-- BAR_ROOM while it shows.
local BAR_X, BAR_ROOM = 20, 16
-- In a spell's row: its number, icon and name, then its conditions from WHEN_X.
local NUMBER_W, ICON_X, NAME_X, WHEN_X = 24, 40, 70, 400

local window, countText, pill, emptyText, huntRow, renameBox
local rows, bars, tops = {}, {}, { list = 0, steps = 0 }
-- The focused column ("list", "steps" or "hunt"); onNew: New rotation is focused in the left one; line: the focused row
-- of the right one, a spell's place or one past the last for Add spell; place: the selected rotation's in the list.
local selected, column, onNew, line, place, drawing = nil, "list", false, 1, 1, false

local function report(ok, err)
	if ok then return true end
	if err then UI.Dialog():Open(window, { text = err, buttons = { L.CLOSE } }) end
end

local function editable()
	if not InCombatLockdown() then return true end
	ns.log(L.ROTATIONS_COMBAT)
end

-- What dungeons can hide.
local HIDDEN = { aggro = true, kind = true, thp = true, hp = true, mana = true }
local function tipOf(value, step)
	local no, kind = value:match("^(!?)(%a+)")
	local tip = (no == "!" and L.ROTATIONS_NOT_TIPS or L.ROTATIONS_TIPS)[value == "keep" and Rotations.IsJudged(step) and "judged" or kind]
	return HIDDEN[kind] and tip .. " " .. L.ROTATIONS_HIDDEN or tip
end

local function conditions(step)
	local out = { Rotations.Label(step.when) }
	for _, value in ipairs(step.also or {}) do out[#out + 1] = Rotations.Label(value) end
	return table.concat(out, ", ")
end

-- How many rows the right column has: the spells, then Add spell while there is room for one.
local function stepRows(rotation) return rotation and math.min(#rotation.steps + 1, Rotations.MAX_STEPS) or 0 end

local function choose(id)
	column, onNew = "list", id == nil
	if not id or id == selected then return end
	selected, line, tops.steps = id, 1, 0
	return true
end

---------------------------------------------------------------------------------------------------------------------
-- Edits

-- A list in the picker's look. On the right it opens under its row, at the conditions, or over it in the lower half.
local function openList(row, title, entries, current)
	local under = row.step and (row.i <= VISIBLE.steps / 2 and { "TOPRIGHT", row, "BOTTOMRIGHT", 0, -4 } or { "BOTTOMRIGHT", row, "TOPRIGHT", 0, 4 })
	UI.ActionPicker.Open({ window = window, cell = row, point = under or nil, list = { title = title, entries = entries, current = current, onPick = function(entry) entry.run() end } })
end

local function newRotation()
	if not editable() then return end
	-- Full: the engine refuses with its reason.
	if #Rotations.List() >= Rotations.MAX_ROTATIONS then return report(Rotations.New()) end
	local entries = {}
	local function offer(list)
		local why = Rotations.Missing(list)
		entries[#entries + 1] = { id = list.key or "empty", name = list.name, icon = list.icon, detail = list.tip, note = why, disabled = why ~= nil, run = function()
			local rotation, err = Rotations.New(list.key)
			if rotation then choose(rotation.id) end
			report(rotation, err)
		end }
	end
	for _, list in ipairs(Rotations.Available()) do offer(list) end
	offer({ name = L.ROTATIONS_BLANK, tip = L.ROTATIONS_BLANK_TIP, icon = Rotations.Icon({ steps = {} }) })
	openList(rows.list[#Rotations.List() + 1 - tops.list], L.ROTATIONS_NEW, entries)
end

local function addSpell(row)
	if not editable() then return end
	UI.ActionPicker.Open({ window = window, cell = row, rotation = { id = selected } })
end

local function removeStep(i) if editable() then report(Rotations.RemoveStep(selected, i)) end end

local function moveStep(i, to)
	if report(Rotations.MoveStep(selected, i, to)) then line = to end
end

local function openConditions(row, i)
	local step = Rotations.Get(selected).steps[i]
	local entries = {}
	for _, choice in ipairs(Rotations.Conditions(step)) do
		local value = choice.value
		entries[#entries + 1] = { id = value, name = choice.label, detail = tipOf(value, step), run = function() report(Rotations.SetWhen(selected, i, value)) end }
	end
	openList(row, L.ROTATIONS_WHEN, entries, step.when)
end

-- The further conditions of one group, to tick. The list ticks every entry with the current id, so the ticked ones all have
-- TICKED for theirs. A choice closes it: it opens again on the same line. at: that line.
local TICKED = "ticked"
local function openGroup(row, i, group, at)
	local step = Rotations.Get(selected).steps[i]
	local also, entries = step.also or {}, {}
	for _, choice in ipairs(Rotations.AlsoConditions(step)) do
		local value, place, on = choice.value, #entries + 1, false
		local left = {}
		for _, one in ipairs(also) do
			if one == value then on = true elseif one ~= Rotations.Opposite(value) then left[#left + 1] = one end
		end
		if not on then left[#left + 1] = value end
		if choice.group == group then
			entries[place] = { id = on and TICKED or value, name = choice.label, detail = tipOf(value, step), run = function()
				if not report(Rotations.SetAlso(selected, i, left)) then return end
				window:Refresh()
				openGroup(row, i, group, place)
			end }
		end
	end
	openList(row, L.ROTATIONS_GROUPS[group], entries, TICKED)
	if at and window.modal then UI.ActionPicker.Focus(at) end
end

local function openAlso(row, i)
	local step = Rotations.Get(selected).steps[i]
	local entries, ticked, order = { { id = "none", name = L.ROTATIONS_NONE, detail = L.ROTATIONS_NONE_TIP, run = function() report(Rotations.SetAlso(selected, i, nil)) end } }, {}, {}
	local has = {}
	for _, value in ipairs(step.also or {}) do has[value] = true end
	for _, choice in ipairs(Rotations.AlsoConditions(step)) do
		local group = choice.group
		if not ticked[group] then ticked[group], order[#order + 1] = 0, group end
		if has[choice.value] then ticked[group] = ticked[group] + 1 end
	end
	for _, group in ipairs(order) do
		local n = ticked[group]
		entries[#entries + 1] = { id = group, name = L.ROTATIONS_GROUPS[group], detail = L.ROTATIONS_GROUP_TIPS[group], note = n > 0 and L.ROTATIONS_TICKED:format(n) or nil, live = true, run = function() openGroup(row, i, group) end }
	end
	openList(row, L.ROTATIONS_ALSO, entries, not step.also and "none" or nil)
end

local function openStep(row, i)
	if not editable() then return end
	local steps = Rotations.Get(selected).steps
	local entries = {
		{ id = "when", name = L.ROTATIONS_WHEN, detail = L.ROTATIONS_WHEN_TIP, run = function() openConditions(row, i) end },
		{ id = "also", name = L.ROTATIONS_ALSO, detail = L.ROTATIONS_ALSO_TIP, run = function() openAlso(row, i) end },
	}
	if i > 1 then entries[#entries + 1] = { id = "up", name = L.ROTATIONS_UP, detail = L.ROTATIONS_UP_TIP, run = function() moveStep(i, i - 1) end } end
	if i < #steps then entries[#entries + 1] = { id = "down", name = L.ROTATIONS_DOWN, detail = L.ROTATIONS_DOWN_TIP, run = function() moveStep(i, i + 1) end } end
	entries[#entries + 1] = { id = "remove", name = L.ROTATIONS_REMOVE, detail = L.ROTATIONS_REMOVE_TIP, run = function() removeStep(i) end }
	openList(row, row.name:GetText(), entries)
end

local function toggleHunt()
	local rotation = Rotations.Get(selected)
	if rotation and editable() then report(Rotations.SetHunt(rotation.id, not rotation.hunt)) end
end

local function delete()
	local rotation = Rotations.Get(selected)
	if not (rotation and editable()) then return end
	local count = Rotations.BindingCount(rotation.id)
	UI.Dialog():Open(window, {
		text = string.format(L.ROTATIONS_DELETE_TEXT, rotation.name), sub = count > 0 and string.format(L.ROTATIONS_DELETE_SUB, count) or nil,
		buttons = { L.ROTATIONS_DELETE, L.CANCEL }, back = 2, on1 = function()
			column, onNew = "list", false
			report(Rotations.Delete(rotation.id))
		end,
	})
end

---------------------------------------------------------------------------------------------------------------------
-- Rename: our own box over the world, with the window hidden, so the on-screen keyboard takes the pad.

local function closeRename(save)
	local box = renameBox
	local id, text = box.id, box.edit:GetText()
	box:Hide()
	if save then
		local ok, err = Rotations.Rename(id, text)
		if not ok then ns.log(err) end
	end
	if not InCombatLockdown() then S.Open(id) end
end

local function buildRename()
	local box = CreateFrame("Frame", "ForeverControllerTweaksRotationRename", UIParent)
	box:SetSize(360, 112)
	box:SetPoint("TOP", UIParent, "TOP", 0, -96)
	box:SetFrameStrata("DIALOG")
	box:EnableMouse(true)
	local bottom = box:CreateTexture(nil, "BACKGROUND", nil, -7)
	bottom:SetAtlas("UI-DialogBox-Background-Dark")
	bottom:SetPoint("TOPLEFT", 7, -7)
	bottom:SetPoint("BOTTOMRIGHT", -7, 7)
	local top = box:CreateTexture(nil, "BACKGROUND", nil, -4)
	top:SetAtlas(GameDialogBackgroundTop or "UI-DiamondDialogBox-Border")
	top:SetAllPoints()
	local title = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOP", 0, -18)
	title:SetText(L.ROTATIONS_RENAME_TITLE)
	local edit = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
	edit:SetSize(280, 24)
	edit:SetPoint("TOP", 0, -42)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(Rotations.NAME_MAX)
	-- The on-screen keyboard's Send and Close call these (its V.OWN prefix; no need for the Keyboard module).
	edit.ForeverControllerTweaksSave = function() closeRename(true) end
	edit.ForeverControllerTweaksCancel = function() closeRename(false) end
	edit:SetScript("OnEnterPressed", edit.ForeverControllerTweaksSave)
	edit:SetScript("OnEscapePressed", edit.ForeverControllerTweaksCancel)
	local hint = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	hint:SetPoint("TOP", edit, "BOTTOM", 0, -10)
	hint:SetText(L.ROTATIONS_RENAME_HINT)
	box:SetScript("OnHide", function() edit:ClearFocus() end)
	box.edit = edit
	box:Hide()
	renameBox = box
end

local function rename()
	local rotation = Rotations.Get(selected)
	if not (rotation and editable()) then return end
	if not renameBox then buildRename() end
	UI.CloseAll()
	renameBox.id = rotation.id
	renameBox:Show()
	renameBox.edit:SetText(rotation.name)
	renameBox.edit:SetFocus()
	renameBox.edit:HighlightText()
end

ns.On("FCT_COMBAT_START", function() if renameBox and renameBox:IsShown() then renameBox:Hide() end end)

---------------------------------------------------------------------------------------------------------------------
-- Drawing

local function clampTop(top, name, count) return math.max(0, math.min(count - VISIBLE[name], top)) end

-- A bar or the wheel scrolls a column; its focus moves along into view, as in the keyboard's quick messages.
local function scroll(name, top)
	local list, rotation = Rotations.List(), Rotations.Get(selected)
	local count = name == "list" and #list + 1 or stepRows(rotation)
	top = clampTop(top, name, count)
	tops[name] = top
	if column == name then
		local at = name == "steps" and line or onNew and count or place
		at = math.max(top + 1, math.min(at, top + VISIBLE[name]))
		if name == "steps" then line = at else choose(list[at] and list[at].id) end
	end
	window:Refresh()
end

local function newRow(parentX, y, width, name)
	local row = CreateFrame("Button", nil, window)
	row:SetSize(width, ROW_H)
	UI.At(row, window, parentX + MARGIN, y)
	row.wash = row:CreateTexture(nil, "BACKGROUND")
	row.wash:SetColorTexture(1, 1, 1, 0.1)
	row.wash:SetAllPoints()
	row.wash:Hide()
	row.lit = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.lit:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	row.lit:SetBlendMode("ADD")
	row.lit:SetAllPoints()
	row.lit:Hide()
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(22, 22)
	row.icon:SetPoint("LEFT", 8, 0)
	row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.name:SetPoint("LEFT", 38, 0)
	row.name:SetPoint("RIGHT", -8, 0)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	if not name then return row end

	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	row:EnableMouseWheel(true)
	row:SetScript("OnMouseWheel", function(_, delta) scroll(name, tops[name] - delta) end)
	return row
end

local function newStepRow(i)
	local row = newRow(RIGHT_X, LIST_Y + (i - 1) * ROW_PITCH, STEP_W, "steps")
	row.i, row.step = i, true
	row.number = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.number:SetPoint("LEFT", 8, 0)
	row.number:SetWidth(NUMBER_W)
	row.number:SetJustifyH("RIGHT")
	row.icon:ClearAllPoints()
	row.icon:SetPoint("LEFT", ICON_X, 0)
	row.name:ClearAllPoints()
	row.name:SetPoint("LEFT", NAME_X, 0)
	row.name:SetWidth(WHEN_X - NAME_X - 16)
	row.when = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.when:SetPoint("LEFT", WHEN_X, 0)
	row.when:SetPoint("RIGHT", -10, 0)
	row.when:SetJustifyH("LEFT")
	row.when:SetWordWrap(false)
	row:SetScript("OnClick", function(self, button)
		column, line = "steps", self.at
		if button ~= "RightButton" then return self.select() end
		local rotation = Rotations.Get(selected)
		if rotation and rotation.steps[self.at] then removeStep(self.at) end
	end)
	return row
end

local function drawStep(row, step, at)
	row.at = at
	row.number:SetText(step and at or "")
	row.when:SetText(step and conditions(step) or "")
	local spell = step and Rotations.Resolve(step)
	local known = spell or not step
	row.icon:SetTexture(not step and "Interface\\Buttons\\UI-PlusButton-Up" or spell and spell.icon or Rotations.Icon({ steps = { step } }))
	row.icon:SetDesaturated(not known)
	row.name:SetText(not step and L.ROTATIONS_ADD or spell and spell.name or step.name or L.ROTATIONS_NO_NAME)
	row.name:SetFontObject(not known and "GameFontDisable" or step and "GameFontHighlight" or "GameFontNormal")
	row.number:SetFontObject(known and "GameFontNormal" or "GameFontDisable")
	row.when:SetFontObject(known and "GameFontNormal" or "GameFontDisable")
end

local function rotationTip(rotation)
	local count, buttons = #rotation.steps, Rotations.BindingCount(rotation.id)
	local lines = buttons > 0 and { L.ROTATIONS_ROW_TIP:format(count, buttons) } or { L.ROTATIONS_ROW_SPELLS:format(count), L.ROTATIONS_NO_BUTTON }
	return { title = rotation.name, lines = lines, actions = { { "PAD1", L.ROTATIONS_EDIT }, { "PAD3", L.ROTATIONS_RENAME } }, side = "right" }
end

local function stepTip(row, step)
	if not step then return { title = L.ROTATIONS_ADD, lines = { L.ROTATIONS_ADD_TIP:format(Rotations.MAX_STEPS) }, side = "right" } end
	local lines = { L.ROTATIONS_UNKNOWN }
	if Rotations.Resolve(step) then
		lines = { tipOf(step.when, step) }
		for _, value in ipairs(step.also or {}) do lines[#lines + 1] = tipOf(value, step) end
	end
	return { title = row.name:GetText(), lines = lines, actions = { { "PAD1", L.CHANGE }, { "PAD3", L.ROTATIONS_REMOVE } }, side = "right" }
end

local function prompts()
	local more, tab, close = { "PAD4", L.MORE }, UI.TabPrompt("rotations", -1), { "PAD2", L.CLOSE }
	local rotation = Rotations.Get(selected)
	if column == "steps" and rotation and rotation.steps[line] then return { { "PAD1", L.CHANGE }, { "PAD3", L.ROTATIONS_REMOVE }, more, tab, close } end
	if column == "list" and rotation and not onNew then return { { "PAD1", L.ROTATIONS_EDIT }, { "PAD3", L.ROTATIONS_RENAME }, more, tab, close } end
	return { { "PAD1", L.SELECT }, more, tab, close }
end

-- The first row shown: the focus kept in view in its own column, else where a bar or the wheel left it.
local function settle(name, at, count)
	local top = tops[name]
	if column == name then top = math.max(at - VISIBLE[name], math.min(top, at - 1)) end
	tops[name] = clampTop(top, name, count)
	local width = name == "list" and ROW_W or STEP_W
	if bars[name]:Set(tops[name], VISIBLE[name], count) then width = width - BAR_ROOM end
	for _, row in ipairs(rows[name]) do row:SetWidth(width) end
	return tops[name]
end

local function refresh()
	local list = Rotations.List()
	local found
	for i, rotation in ipairs(list) do if rotation.id == selected then found = i end end
	-- Deleted: the one that took its place.
	place = found or math.max(1, math.min(place, #list))
	local rotation = list[place]
	if not found then selected, line, tops.steps = rotation and rotation.id, 1, 0 end
	if not rotation then column, onNew = "list", true end
	local count = stepRows(rotation)
	line = math.max(1, math.min(line, count))

	countText:SetText(string.format(L.ROTATIONS_COUNT, #list, Rotations.MAX_ROTATIONS))
	pill:SetShown(rotation ~= nil)
	pill.text:SetText(rotation and rotation.name or "")
	emptyText:SetShown(not (rotation and rotation.steps[1]))
	emptyText:SetText(rotation and L.ROTATIONS_NO_SPELLS or L.ROTATIONS_NO_LIST)

	local nodes, want = {}, nil
	local at = onNew and #list + 1 or place
	local top = settle("list", at, #list + 1)
	for i, row in ipairs(rows.list) do
		local index = top + i
		local item = list[index]
		local id = item and item.id
		row.id = id
		row:SetShown(index <= #list + 1)
		if row:IsShown() then
			local lit = id ~= nil and id == selected
			row.lit:SetShown(lit)
			row.icon:SetTexture(item and Rotations.Icon(item) or "Interface\\Buttons\\UI-PlusButton-Up")
			row.name:SetText(item and item.name or L.ROTATIONS_NEW)
			row.name:SetFontObject((lit or not item) and "GameFontNormal" or "GameFontHighlight")
			local tip = item and function() return rotationTip(item) end
			local node = UI.Node(window, row, item and function() window:Move(1, 0) end or newRotation, {
				cursorX = 0, tip = tip or { title = L.ROTATIONS_NEW, lines = { L.ROTATIONS_NEW_TIP }, side = "right" },
				onFocus = function(on)
					row.wash:SetShown(on)
					if on and not drawing and choose(id) then window:Refresh() end
				end,
			})
			nodes[#nodes + 1] = node
			if column == "list" and index == at then want = node end
		end
	end

	top = settle("steps", line, count)
	for i, row in ipairs(rows.steps) do
		local index = top + i
		row:SetShown(index <= count)
		if row:IsShown() then
			local step = rotation.steps[index]
			drawStep(row, step, index)
			row.select = function() if step then openStep(row, index) else addSpell(row) end end
			local node = UI.Node(window, row, row.select, {
				cursorX = 0, tip = function() return stepTip(row, step) end,
				onFocus = function(on)
					row.wash:SetShown(on)
					if on and not drawing then column, line = "steps", index end
				end,
			})
			nodes[#nodes + 1] = node
			if column == "steps" and index == line then want = node end
		end
	end

	huntRow:SetShown(rotation ~= nil)
	if rotation then
		huntRow.control:Set(rotation.hunt)
		local node = UI.Node(window, huntRow, toggleHunt, {
			cursorX = 0, tip = { title = L.ROTATIONS_HUNT, lines = { L.ROTATIONS_HUNT_TIP }, side = "right" },
			onFocus = function(on)
				huntRow.wash:SetShown(on)
				if on and not drawing then column = "hunt" end
			end,
		})
		nodes[#nodes + 1] = node
		if column == "hunt" then want = node end
	end

	drawing = true
	window:SetNodes(nodes)
	window:Focus(want)
	drawing = false
	if not UI.DialogShown() then window:SetPrompts(prompts()) end
end

-- The D-pad: up/down through the focused column, scrolling it, and on from the last spell to Target next enemy;
-- left/right between the columns.
local function move(self, dx, dy, repeats)
	if self.modal then return self.modal:Move(dx, dy, repeats) end
	local list, count = Rotations.List(), stepRows(Rotations.Get(selected))
	if dx ~= 0 then
		if count == 0 or (dx > 0) == (column ~= "list") then return end
		column = dx > 0 and "steps" or "list"
	elseif column == "list" then
		local at = (onNew and #list + 1 or place) - dy
		if at < 1 or at > #list + 1 then return end
		choose(list[at] and list[at].id)
	elseif column == "hunt" then
		if dy < 0 then return end
		column, line = "steps", count
	else
		if line - dy < 1 then return end
		if line - dy > count then column = "hunt" else line = line - dy end
	end
	self:Refresh()
end

local function build()
	local geo = UI.Bindings.GEO
	local index
	for i, spec in ipairs(UI.TABS) do if spec.rotations then index = i end end
	window = UI.NewWindow(geo.WIDTH, geo.HEIGHT)
	window.tabs = UI.SideTabs(window, UI.TABS, index)
	window:SetTitle(L.ROTATIONS_TITLE)
	countText = UI.Text(window, "GameFontNormal", UI.PORTRAIT_CLEAR, 31, "")
	UI.Text(window, "GameFontDisableSmall", UI.PORTRAIT_CLEAR, 58, L.ROTATIONS_HINT)
	UI.Inset(window, LEFT_X, TOP_Y, LEFT_W, BOX_H)
	UI.Inset(window, RIGHT_X, TOP_Y, RIGHT_W, BOX_H)
	UI.SectionHeader(window, LEFT_X + (LEFT_W - PILL_W) / 2, TOP_Y + 12, PILL_W, L.ROTATIONS_LIST)
	pill = UI.SectionHeader(window, RIGHT_X + (RIGHT_W - PILL_W) / 2, TOP_Y + 12, PILL_W, "")
	pill.text:SetWidth(PILL_W - 24)
	pill.text:SetWordWrap(false)

	rows.list, rows.steps = {}, {}
	for i = 1, VISIBLE.list do
		local row = newRow(LEFT_X, LIST_Y + (i - 1) * ROW_PITCH, ROW_W, "list")
		row:SetScript("OnClick", function(self, button)
			choose(self.id)
			if onNew then return newRotation() end
			if button == "RightButton" then return rename() end
			window:Refresh()
		end)
		rows.list[i] = row
	end
	for i = 1, VISIBLE.steps do rows.steps[i] = newStepRow(i) end
	for name, right in pairs({ list = LEFT_X + LEFT_W, steps = RIGHT_X + RIGHT_W }) do
		bars[name] = UI.ScrollBar(window, VISIBLE[name] * ROW_PITCH - 2, function(top) scroll(name, top) end)
		UI.At(bars[name], window, right - BAR_X, LIST_Y)
	end
	emptyText = UI.CenterText(window, "GameFontDisable", RIGHT_X, LIST_Y + VISIBLE.steps * ROW_PITCH / 2, RIGHT_W, "")

	-- At the foot of the selected rotation's box, as Arrow on ring buttons is in the Rings tab's list.
	huntRow = newRow(RIGHT_X, TOP_Y + BOX_H - 34, ROW_W)
	huntRow.icon:Hide()
	huntRow.name:SetFontObject("GameFontNormal")
	huntRow.name:ClearAllPoints()
	huntRow.name:SetPoint("LEFT", 8, 0)
	huntRow.name:SetText(L.ROTATIONS_HUNT)
	huntRow.control = UI.Checkbox(huntRow, toggleHunt)
	huntRow.control:SetPoint("RIGHT", huntRow, "RIGHT", -8, 0)
	huntRow:SetScript("OnClick", toggleHunt)

	window.Move = move
	window.OnRefresh = refresh
	window.OnFocusChanged = function() if not drawing and not UI.DialogShown() then window:SetPrompts(prompts()) end end
	window.OnBack = function() UI.CloseAll() end
	window.OnKey = function(_, key)
		local rotation = Rotations.Get(selected)
		if key == "PAD3" and rotation then
			if column == "steps" and rotation.steps[line] then removeStep(line) end
			if column == "list" and not onNew then rename() end
			return true
		end
		if key ~= "PAD4" then return end
		UI.OpenMore(window, rotation and {
			{ id = "rotationrename", name = L.ROTATIONS_RENAME_TITLE, detail = L.ROTATIONS_RENAME_HINT, run = rename },
			{ id = "rotationdelete", name = L.ROTATIONS_DELETE, detail = L.ROTATIONS_DELETE_TIP, run = delete },
		})
		return true
	end
end

-- id: the rotation to show selected (the last one shown otherwise).
function S.Open(id)
	if not ns.db then return end
	if not window then build() end
	column, onNew, line = "list", false, 1
	if id then choose(id) end
	UI.Show(window)
end

-- An edit from elsewhere, or a spell learned or lost: its step greys or lights up.
ns.On("FCT_CATALOG_CHANGED", function(event)
	if window and window:IsShown() and (event == "SPELLS_CHANGED" or event == "FCT_ROTATIONS_CHANGED") then UI.RefreshSoon(window) end
end)

function ns.commands.rotations() S.Open() end

UI.AddTab({ "Interface\\Icons\\Ability_Rogue_SliceDice", L.ROTATIONS_TAB, function() S.Open() end, rotations = true, order = 4.5, prompt = L.ROTATIONS_TAB })
