-- Forever Controller Tweaks "Healer mode" window: opened from More's Healer mode row on a Bindings cell or a touch button,
-- over the tab it came from (shown in its place, as Forever swaps its own panels; B goes back to that tab, its row
-- focused again). The button's spell as the round portrait, its name and the button's under the title, then the Tweaks
-- tab's inset, section headers and rows: This button (the Healer mode switch, Middle, After a cast) and
-- All Healer mode buttons (the aimed name under the ring, Rings.SetHealerNames). Opening and closing change nothing; the button's rows
-- write through the caller's setters (Face.SetHealer / SetHealerMiddle / SetHealerStay, or Touch.SetHealer), out of
-- combat only, as the More toggle did. A touch button has no middle or After a cast row: its ring is tapped.
local _, ns = ...
local UI = ns.UI
local L = UI.L

local H = {}
UI.HealerWindow = H

local GEO = UI.TweaksTab.GEO
local INSET_W, HEADER_W, ROW_W, ROW_H, ROW_PITCH, CONTROL_END, CHOICE_W = GEO.INSET_W, GEO.HEADER_W, GEO.ROW_W, GEO.ROW_H, GEO.ROW_PITCH, GEO.CONTROL_END, GEO.CHOICE_W
local PAD, TOP, NAME_Y, BUTTON_Y, HEADER_GAP, SECTION_GAP, INSET_FOOT = 24, 76, 33, 51, 50, 12, 16
local WIDTH = INSET_W + 2 * PAD
local MIDDLES = { "cancel", "last", "self" }
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local window, inset, spellName, buttonName, headers, rows
-- spec: { owner, region, title, entry = fn(), setHealer = fn(on), setMiddle = fn(middle) or nil, setStay = fn(stay) or nil }.
local spec

local function report(ok, err)
	if not ok and err then ns.log(err) end
	window:Refresh()
end

local function middleOf(entry)
	if entry.healerLast then return "last" end
	return entry.healerMiddle == "self" and "self" or "cancel"
end

local function middleChoices()
	local entry, labels, current = spec.entry(), {}, nil
	local middle = entry and middleOf(entry)
	for i, key in ipairs(MIDDLES) do
		labels[i] = L.HEALER_MIDDLE_NAMES[key]
		if key == middle then current = i end
	end
	return labels, current
end

local function toggleHealer()
	local entry = spec.entry()
	report(spec.setHealer(not (entry and entry.healer)))
end

local function toggleNames() report(ns.Rings.SetHealerNames(not ns.Rings.HealerNames())) end

local function pickMiddle(index)
	local entry = spec.entry()
	if not (entry and entry.healer) then return end
	report(spec.setMiddle(MIDDLES[index]))
end

local function stayChoices()
	local entry = spec.entry()
	return { L.HEALER_STAY_NAMES.close, L.HEALER_STAY_NAMES.stay }, entry and entry.healerStay and 2 or 1
end

local function pickStay(index)
	local entry = spec.entry()
	if not (entry and entry.healer) then return end
	report(spec.setStay(index == 2))
end

-- A Tweaks tab row: its label at the left, its control ending CONTROL_END in.
local function newRow(label, control)
	local row = CreateFrame("Button", nil, window)
	row:SetSize(ROW_W, ROW_H)
	row.wash = row:CreateTexture(nil, "BACKGROUND")
	row.wash:SetColorTexture(1, 1, 1, 0.1)
	row.wash:SetAllPoints()
	row.wash:Hide()
	row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.label:SetPoint("LEFT", 10, 0)
	row.label:SetText(label)
	row.control = control(row)
	row.control:SetPoint("LEFT", row, "LEFT", CONTROL_END - row.control:GetWidth(), 0)
	return row
end

local function rowFocus(row)
	return function(focused)
		row.wash:SetShown(focused)
		if row.control.SetFocused then row.control:SetFocused(focused) end
	end
end

-- Headers and rows top down, the hidden ones left out; the inset and the window follow the height.
local function place(sections)
	local x, y = PAD + (INSET_W - HEADER_W) / 2, TOP + SECTION_GAP
	for _, section in ipairs(sections) do
		local header = section[1]
		header:ClearAllPoints()
		UI.At(header, window, x, y)
		y = y + HEADER_GAP
		for _, row in ipairs(section[2]) do
			row:ClearAllPoints()
			UI.At(row, window, PAD + (INSET_W - ROW_W) / 2, y)
			y = y + ROW_PITCH
		end
		y = y + SECTION_GAP
	end
	local height = y - ROW_PITCH + ROW_H + INSET_FOOT - SECTION_GAP - TOP
	inset:SetHeight(height)
	window:SetHeight(TOP + height + PAD)
end

local function prompts() return { { "PAD1", L.SELECT }, { "PAD2", L.BACK } } end

local function refresh()
	local entry = spec.entry()
	local on = not not (entry and entry.healer)
	window.portrait:SetTexture(entry and entry.icon or QUESTION)
	spellName:SetText(entry and entry.name or L.EMPTY)
	buttonName:SetText(spec.title or "")

	local nodes, thisRows = {}, { rows.healer }
	rows.healer.control:Set(on)
	nodes[1] = UI.Node(window, rows.healer, toggleHealer, { cursorX = 0, onFocus = rowFocus(rows.healer), tip = { title = L.HEALER_SWITCH, lines = { on and L.HEALER_ON_TIP or L.HEALER_OFF_TIP, spec.setMiddle and L.HEALER_SPEC_TIP or nil }, side = "right" } })

	local middle = rows.middle
	middle:SetShown(spec.setMiddle ~= nil)
	if spec.setMiddle then
		thisRows[2] = middle
		local labels, current = middleChoices()
		middle.control:Set(labels[current or 1])
		middle.control:SetAlpha(on and 1 or 0.5)
		middle.control:EnableMouse(on)
		middle.label:SetFontObject(on and "GameFontNormal" or "GameFontDisable")
		local lines = { L.HEALER_MIDDLE_TIP, on and L.CHOICE_TIP or L.HEALER_MIDDLE_GREY }
		nodes[2] = UI.Node(window, middle, function() if on then middle.control:Open() end end, { cursorX = 0, choice = on or nil, onFocus = rowFocus(middle), tip = { title = L.HEALER_MIDDLE, lines = lines, side = "right" } })
	end
	local stay = rows.stay
	stay:SetShown(spec.setStay ~= nil)
	if spec.setStay then
		thisRows[#thisRows + 1] = stay
		local labels, current = stayChoices()
		stay.control:Set(labels[current])
		stay.control:SetAlpha(on and 1 or 0.5)
		stay.control:EnableMouse(on)
		stay.label:SetFontObject(on and "GameFontNormal" or "GameFontDisable")
		local lines = { L.HEALER_STAY_TIP, on and L.CHOICE_TIP or L.HEALER_MIDDLE_GREY }
		nodes[#nodes + 1] = UI.Node(window, stay, function() if on then stay.control:Open() end end, { cursorX = 0, choice = on or nil, onFocus = rowFocus(stay), tip = { title = L.HEALER_STAY, lines = lines, side = "right" } })
	end
	rows.names.control:Set(ns.Rings.HealerNames())
	nodes[#nodes + 1] = UI.Node(window, rows.names, toggleNames, { cursorX = 0, onFocus = rowFocus(rows.names), tip = { title = L.HEALER_NAMES, lines = { L.HEALER_NAMES_TIP }, side = "right" } })
	place({ { headers.this, thisRows }, { headers.all, { rows.names } } })
	UI.Fit(window)
	window:SetNodes(nodes)
	if not UI.DialogShown() then window:SetPrompts(prompts()) end
end

-- Back to the tab it opened from, the row it opened on focused again.
local function back()
	local owner, region = spec.owner, spec.region
	UI.Show(owner)
	for _, node in ipairs(owner:IsShown() and owner.nodes or {}) do
		if node.region == region then return owner:Focus(node) end
	end
end

local function build()
	window = UI.NewWindow(WIDTH, TOP)
	window:SetTitle(L.HEALER_TITLE)
	UI.AddPortrait(window, QUESTION)
	spellName = UI.Text(window, "GameFontHighlight", UI.PORTRAIT_CLEAR, NAME_Y, "", WIDTH - UI.PORTRAIT_CLEAR - PAD)
	spellName:SetWordWrap(false)
	buttonName = UI.Text(window, "GameFontDisableSmall", UI.PORTRAIT_CLEAR, BUTTON_Y, "", WIDTH - UI.PORTRAIT_CLEAR - PAD)
	buttonName:SetWordWrap(false)
	inset = UI.Inset(window, PAD, TOP, INSET_W, ROW_H)
	headers = { this = UI.SectionHeader(window, 0, 0, HEADER_W, L.HEALER_THIS), all = UI.SectionHeader(window, 0, 0, HEADER_W, L.HEALER_ALL) }
	rows = {
		healer = newRow(L.HEALER_SWITCH, function(row) return UI.Checkbox(row, toggleHealer) end),
		middle = newRow(L.HEALER_MIDDLE, function(row) return UI.Dropdown(row, CHOICE_W, { options = middleChoices, pick = pickMiddle }) end),
		stay = newRow(L.HEALER_STAY, function(row) return UI.Dropdown(row, CHOICE_W, { options = stayChoices, pick = pickStay }) end),
		names = newRow(L.HEALER_NAMES, function(row) return UI.Checkbox(row, toggleNames) end),
	}
	rows.healer:SetScript("OnClick", toggleHealer)
	rows.names:SetScript("OnClick", toggleNames)

	window.OnRefresh = refresh
	window.OnFocusChanged = function() if not UI.DialogShown() then window:SetPrompts(prompts()) end end
	window.OnBack = back
	window.OnKey = function(_, key) return key == "PAD4" end
end

-- Opens the window for one button (spec above), out of combat.
function H.Open(open)
	if InCombatLockdown() then return ns.log(L.COMBAT) end
	if not window then build() end
	spec = open
	UI.Show(window)
end

function H.Window() return window end
