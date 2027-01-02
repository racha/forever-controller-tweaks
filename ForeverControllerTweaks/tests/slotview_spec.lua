-- Stubbed WoW check of the slot view API: lua tests/slotview_spec.lua
-- New / SetShape / SetSlot / SetPressed against the native slot's art, states, events and press geometry.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."

local fails = 0
local function check(cond, msg)
	if not cond then
		fails = fails + 1
		print("FAIL " .. msg)
	end
end

function wipe(t) for k in pairs(t) do t[k] = nil end return t end

local created = {}
local Mock = {}
local NOOP = {}
for name in ("SetFrameStrata SetDesaturated SetColorTexture SetDrawBling SetDrawEdge SetEdgeTexture SetDrawSwipe SetSwipeColor SetUsingParentLevel SetJustifyH RegisterEvent AddMaskTexture SetTexCoord SetLooping SetOrder SetDuration SetSmoothing SetFromAlpha SetToAlpha"):gmatch("%S+") do NOOP[name] = function() end end
Mock.__index = function(_, k) return rawget(Mock, k) or NOOP[k] end
local function mock(fields)
	local o = setmetatable(fields or {}, Mock)
	o.shown, o.points = o.shown ~= false, {}
	return o
end
function Mock:SetShown(v)
	local was = self.shown
	self.shown = not not v
	if was ~= self.shown and self[self.shown and "OnShow" or "OnHide"] then self[self.shown and "OnShow" or "OnHide"](self) end
end
function Mock:Show() self:SetShown(true) end
function Mock:Hide() self:SetShown(false) end
function Mock:IsShown() return self.shown end
function Mock:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Mock:GetFrameLevel() return 3 end
function Mock:SetSize(w, h) self.w, self.h = w, h end
function Mock:GetSize() return self.w or 0, self.h or 0 end
function Mock:GetWidth() return self.w or 0 end
function Mock:SetScale(scale) self.scale = scale end
function Mock:GetEffectiveScale() return self.effective or 1 end
function Mock:EnableMouse(v) self.mouse = v end
function Mock:SetScript(name, fn) self[name] = fn end
function Mock:ClearAllPoints() self.points = {} end
function Mock:SetAllPoints(rel) self.points = { all = rel or self.parent } end
function Mock:SetPoint(point, rel, relPoint, x, y) self.points[point] = { rel, relPoint, x or 0, y or 0 } end
function Mock:SetAtlas(a) self.atlas, self.file = a, nil end
function Mock:SetTexture(f) self.file, self.atlas = f, nil end
function Mock:SetAlpha(a) self.alpha = a end
function Mock:SetText(t) self.text = t end
function Mock:SetVertexColor(r, g, b) self.color = string.format("%g %g %g", r, g, b) end
function Mock:SetSwipeTexture(t) self.swipe = t end
function Mock:SetHideCountdownNumbers(v) self.hideNumbers = v end
function Mock:SetCooldownFromDurationObject(d) self.duration = d end
function Mock:Clear() self.duration = nil end
function Mock:CreateTexture(_, layer, _, sub) return mock({ parent = self, layer = layer, sub = sub }) end
Mock.CreateMaskTexture, Mock.CreateFontString = Mock.CreateTexture, Mock.CreateTexture
function Mock:SetBlendMode(mode) self.blend = mode end
function Mock:SetFrameLevel(level) self.level = level end
function Mock:CreateAnimationGroup() return mock({ parent = self, anims = {}, playing = false }) end
function Mock:CreateAnimation(kind)
	local anim = mock({ kind = kind })
	self.anims[#self.anims + 1] = anim
	return anim
end
function Mock:Play() self.playing = true end
function Mock:Stop() self.playing = false end
function Mock:IsPlaying() return self.playing end

UIParent = mock({ name = "UIParent" })
function CreateFrame(_, _, parent, template)
	local f = mock({ parent = parent, template = template })
	if template == "ActionButtonSpellAlertTemplate" then f.ProcStartAnim = { Play = function(a) a.playing = true end, Stop = function(a) a.playing = false end } end
	created[#created + 1] = f
	return f
end
RANGE_INDICATOR, ATTACK_BUTTON_FLASH_TIME = "*", 0.4
RED_FONT_COLOR, ACTIONBAR_HOTKEY_FONT_COLOR = { GetRGB = function() return 1, 0.1, 0.1 end }, { GetRGB = function() return 0.6, 0.6, 0.6 end }
local clock = 100
function GetTime() return clock end
function GetCVarBool() return true end

local actions = { [5] = { texture = 135812, usable = true, cooldown = "cd5", charge = "ch5", loc = "loc5", count = "2", type = "spell", id = 133, equipped = true } }
local overlayed, rangeEnabled = { [133] = true }, {}
C_ActionBar = {
	HasAction = function(s) return actions[s] ~= nil end,
	GetActionTexture = function(s) return actions[s].texture end,
	GetActionCooldownDuration = function(s) return actions[s].cooldown end,
	GetActionLossOfControlCooldownDuration = function(s) return actions[s].loc end,
	GetActionChargeDuration = function(s) return actions[s].charge end,
	IsCurrentAction = function(s) return actions[s].current end,
	IsAutoRepeatAction = function(s) return actions[s].autoRepeat end,
	IsAutoCastPetAction = function() return false end,
	IsUsableAction = function(s) return actions[s].usable, actions[s].noMana end,
	GetActionDisplayCount = function(s) return actions[s].count end,
	IsAttackAction = function() return false end,
	IsEquippedAction = function(s) return actions[s].equipped end,
	EnableActionRangeCheck = function(s, on) rangeEnabled[s] = on or nil end,
}
function GetActionInfo(s) local a = actions[s] if a then return a.type, a.id end end
C_SpellActivationOverlay = { IsSpellOverlayed = function(id) return overlayed[id] end }
-- The on-bar highlight marks (ActionButton.lua) and the two functions SlotView post-hooks.
local marks, hooks = {}, {}
function GetOnBarHighlightMark(slot) return marks[slot] end
function ActionBarController_UpdateAllSpellHighlights() end
function ClearOnBarHighlightMarks() end
function hooksecurefunc(name, fn) hooks[name] = fn end
function GetBuildInfo() return "1.60.1", "71139" end

local lines = {}
local ns = { commands = {}, log = function(m) lines[#lines + 1] = m end, debug = function() end }
assert(loadfile(dir .. "/SlotView.lua"))("ForeverControllerTweaks", ns)
local driver, events
for _, f in ipairs(created) do
	if f.OnUpdate then driver = f end
	if f.OnEvent then events = f end
end
local function fire(event, ...) events.OnEvent(events, event, ...) end
local SlotView = ns.SlotView

-- New: our frame, mouse off, the native circle slot art on its body.
local parent = mock({ name = "Touch" })
local view = SlotView.New(parent)
local body = view.body
check(view.parent == parent and view.mouse == false and body.parent == view, "New: a child of the caller's frame, mouse off, art on its body")
check(view.maskAtlas == "CircleMask" and view.mask.points.TOPLEFT[3] == 3 and view.border.atlas == "gamepad-actionbar-circleslot-border-normal", "circle: CircleMask inset 3, normal frame")
check(view.shadow.atlas == "gamepad-actionbar-circleslot-dropshadow" and view.shadow.points.TOPLEFT[3] == -4 and view.checked.atlas == "gamepad-actionbar-circleslot-border-selected" and view.checked.points.TOPLEFT[3] == -4, "circle: drop shadow out 4, checked frame out 4")
check(view.cooldown.swipe:find("TempPortraitAlphaMask") and view.flash.atlas == "UI-HUD-ActionBar-IconFrame-Flash" and view.icon.points.all == body, "circle: round swipe, native flash, icon fills the body")
check(view.cooldown.points.TOPLEFT[1] == view.icon and view.cooldown.points.TOPLEFT[3] == 3 and view.charge.points.TOPLEFT[3] == 2, "cooldowns anchored to the icon as ActionButtonTemplate.xml (3, charges 2)")
view:SetShape("square")
check(view.maskAtlas == "SquareMask" and view.border.atlas == "gamepad-actionbar-squareslot-border-normal" and view.shadow.atlas == "gamepad-actionbar-squareslot-dropshadow", "square: SquareMask, square frame and shadow")
check(view.checked.atlas == "gamepad-actionbar-squareslot-border-selected" and view.cooldown.swipe:find("WHITE8X8") and view.equipped.atlas == "UI-HUD-ActionBar-IconFrame-Border", "square: checked frame, square swipe, square equipped border")

-- The frame and the layers over it (design/native-slot.md 2): the frame at all points of the body, on its own art
-- frame a level over the cast fill; the body keeps shadow, icon and flash.
local tl, br = view.border.points.TOPLEFT, view.border.points.BOTTOMRIGHT
check(tl and tl[1] == body and tl[3] == 0 and tl[4] == 0 and br and br[3] == 0 and br[4] == 0, "frame: anchored at all points of the body")
check(view.art.parent == body and view.border.parent == view.art and view.equipped.parent == view.art and view.checked.parent == view.art and view.border.layer == "OVERLAY", "frame, equipped and checked on the art frame, OVERLAY")
check(view.border.sub < view.equipped.sub and view.equipped.sub < view.spellHighlight.sub and view.spellHighlight.sub < view.checked.sub and view.checked.sub < view.highlight.sub, "art order: frame, equipped, spell highlight, checked, hover")
check(view.shadow.sub == -1 and view.icon.layer == "BACKGROUND" and view.flash.layer == "ARTWORK" and view.flash.sub == 1, "body: shadow, icon, flash at ARTWORK 1")
check(view.highlight.atlas == "gamepad-actionbar-squareslot-border-hover" and view.highlight.blend == "ADD" and view.highlight.points.TOPLEFT[3] == 0 and not view.highlight.shown, "hover frame: the shape's hover art at all points, ADD, hidden")
check(view.spellHighlight.atlas == "gamepad-actionbar-squareslot-border-hover" and view.spellHighlight.blend == "ADD" and view.spellHighlight.alpha == 0.4 and not view.spellHighlight.shown, "spell highlight: hover art, ADD at 0.4, hidden")
local pulse = view.spellHighlight.pulse.anims
check(#pulse == 2 and pulse[1].kind == "Alpha", "spell highlight: a two-step alpha pulse")
view:SetHovered(true)
check(view.highlight.shown, "SetHovered: the hover frame shows")
view:SetHovered(false)
check(not view.highlight.shown, "SetHovered(false): hidden")
check(not view.backdrop.shown, "backdrop: off by default (only the reserved face slots have it)")
view:SetReserved(true)
check(view.backdrop.shown, "SetReserved: the black disc under the icon")
view:SetReserved(false)
-- The stack over the view's level (3 in this mock): body, cast fill, art, alert, text.
check(body.level == 4 and view.art.level == 6 and view.alert.level == 7 and view.text.level == 8, "levels: body +1, art +3, alert +4, text +5")
view:SetShape("circle")
check(view.border.points.TOPLEFT[3] == 0 and view.highlight.atlas == "gamepad-actionbar-circleslot-border-hover", "circle: the frame still anchored, circle hover art")
view:SetShape("square")

-- SetSlot: every state of the action slot, with the native calls.
view:SetSize(40, 40)
view:SetSlot(5, 999)
check(view.icon.file == 135812 and view.cooldown.duration == "cd5" and view.loc.duration == "loc5" and view.charge.duration == "ch5", "SetSlot: icon, cooldown, loss-of-control and charge durations")
check(view.count.text == "2" and view.icon.color == "1 1 1" and view.equipped.shown and view.equipped.color == "0 1 0", "SetSlot: count, usable tint, equipped border")
check(view.alert.shown and view.alert.ProcStartAnim.playing and view.alert.w == 56 and not view.checked.shown and not view.flash.shown, "SetSlot: proc glow at 1.4x, not checked, no flash")
check(rangeEnabled[5] and not view.range.shown and view.rangeState == nil, "SetSlot: range check on, nothing shown before its first event")
-- The spellbook's on-bar marks: read when the game refreshes or clears them.
marks[5] = true
hooks.ActionBarController_UpdateAllSpellHighlights()
check(view.spellHighlight.shown and view.spellHighlight.pulse.playing, "spell highlight: the spellbook points at this slot, pulsing")
marks[5] = nil
hooks.ClearOnBarHighlightMarks()
check(not view.spellHighlight.shown and not view.spellHighlight.pulse.playing, "spell highlight: cleared with the marks")

-- Events: each refreshes its own kind at once; nothing is polled.
actions[5].usable, actions[5].noMana, actions[5].cooldown = false, true, "gcd"
fire("ACTION_USABLE_CHANGED")
check(view.icon.color == "0.5 0.5 1" and view.cooldown.duration == "cd5", "ACTION_USABLE_CHANGED: no-mana tint only")
fire("ACTIONBAR_UPDATE_COOLDOWN")
check(view.cooldown.duration == "gcd", "ACTIONBAR_UPDATE_COOLDOWN: the new (GCD) duration")
fire("ACTION_RANGE_CHECK_UPDATE", 5, false, true)
check(view.range.shown and view.range.color == "1 0.1 0.1" and view.rangeState == "disabled", "range: out of range, red dot, prompt disabled")
fire("ACTION_RANGE_CHECK_UPDATE", 5, true, true)
check(view.range.color == "0.6 0.6 0.6" and view.rangeState == "normal", "range: in range, grey dot")
fire("ACTION_RANGE_CHECK_UPDATE", 6, false, true)
check(view.rangeState == "normal", "range: another slot's event ignored")
overlayed[133], actions[5].current, actions[5].autoRepeat = nil, true, true
fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 133)
fire("ACTIONBAR_UPDATE_STATE")
fire("START_AUTOREPEAT_SPELL")
check(not view.alert.shown and view.checked.shown and view.flash.shown and driver.shown, "glow gone, checked, auto-repeat flash on, blink driver running")
clock = 100.4
driver.OnUpdate(driver, 0.4)
check(not view.flash.shown, "flash blinks off after ATTACK_BUTTON_FLASH_TIME")
actions[5].current, actions[5].autoRepeat = nil, nil
fire("STOP_AUTOREPEAT_SPELL")
driver.OnUpdate(driver, 0.1)
check(not view.flash.shown and not driver.shown, "flash stopped: driver idle")

-- Hidden: no range check, no refresh; shown again it looks again.
view:Hide()
check(not rangeEnabled[5], "hidden: range check off")
actions[5].count = "7"
fire("SPELL_UPDATE_CHARGES")
check(view.count.text == "2", "hidden: events not applied")
view:Show()
check(view.count.text == "7" and rangeEnabled[5], "shown again: full refresh, range check on")

-- Empty or nil slot: the fallback icon, no states, range check off.
actions[6] = nil
view:SetSlot(6, 999)
check(view.icon.file == 999 and view.cooldown.duration == nil and view.count.text == "" and not view.equipped.shown and not view.checked.shown and not rangeEnabled[5], "empty slot: fallback icon, no states, range off")
actions[6] = { texture = 4, usable = true, count = "" }
fire("ACTIONBAR_SLOT_CHANGED", 6)
check(view.icon.file == 4 and rangeEnabled[6], "ACTIONBAR_SLOT_CHANGED: the slot filled, drawn")
view:SetSlot(nil, 12)
check(view.icon.file == 12 and not rangeEnabled[6], "nil slot: fallback icon, range off")

-- SetPressed: the native press geometry (ActionBarStyles.lua:140-148) on the body; the view itself never moves.
local function pressed() return string.format("%g %g %s", body.w, body.points.CENTER[4], view.border.atlas:gsub("^gamepad%-actionbar%-", "")) end
view:SetShape("circle")
view:SetSize(30, 30)
local dy, ds = view:SetPressed(true)
check(pressed() == "26 -2 circleslot-border-pressed" and dy == -2 and ds == -4, "circle collapsed (30), pad press: 4 smaller, down 2, pushed frame (got " .. pressed() .. ")")
view:SetSize(38, 38)
view:SetPressed(true)
check(pressed() == "38 -2 circleslot-border-pressed", "circle expanded (38), pad press: size kept, down 2 (got " .. pressed() .. ")")
view:SetPressed(true, true)
check(pressed() == "38 0 circleslot-border-pressed", "mouse press (a tap): pushed frame only (got " .. pressed() .. ")")
view:SetPressed(false)
check(pressed() == "38 0 circleslot-border-normal", "released: at rest")
view:SetShape("square")
view:SetSize(32, 32)
view:SetPressed(true)
check(pressed() == "28 -2 squareslot-border-pressed", "square collapsed (32), pad press: 4 smaller, down 2 (got " .. pressed() .. ")")
view:SetSize(40, 40)
view.OnSizeChanged(view)
check(pressed() == "40 -2 squareslot-border-pressed", "resized to expanded (40) while pressed: the press follows the size (got " .. pressed() .. ")")
check(view.points.CENTER == nil, "the caller's anchor is never written")

-- A view without an action shows a spell's cooldown and tint, with the native calls.
do
	local SECRET = setmetatable({}, { __eq = function() error("compared") end, __lt = function() error("compared") end })
	function issecretvalue(value) return rawequal(value, SECRET) end
	local cooldowns, usable = { [686] = "s686", [172] = "s172" }, { true, false }
	C_Spell = { GetSpellCooldownDuration = function(id) return cooldowns[id] end, IsSpellUsable = function() return usable[1], usable[2] end }
	local v = SlotView.New(parent)
	v:SetSize(40, 40)
	v:SetSlot(nil, 1)
	check(v.cooldown.duration == nil and v.icon.color == "1 1 1", "spell: none set, a plain icon")
	v:SetSpell(686)
	check(v.cooldown.duration == "s686" and v.icon.color == "1 1 1" and v.cooldown.hideNumbers == false, "spell: its cooldown, countdown numbers by the setting")
	check(v.cooldown.swipe:find("TempPortraitAlphaMask"), "spell: a round sweep on a round slot")
	local calls = 0
	local real = { SetCooldownFromDurationObject = Mock.SetCooldownFromDurationObject, Clear = Mock.Clear, SetVertexColor = Mock.SetVertexColor, SetAtlas = Mock.SetAtlas, SetTexture = Mock.SetTexture }
	local function count(run)
		for name, fn in pairs(real) do Mock[name] = function(...) calls = calls + 1 return fn(...) end end
		calls = 0
		run()
		for name, fn in pairs(real) do Mock[name] = fn end
		return calls
	end
	check(count(function() v:SetSpell(686) v:SetSlot(nil, 1) end) == 0, "spell: the same again writes nothing: " .. calls)
	-- Only the icon changes: no new styling, but callers hear of it.
	local gen = v.generation
	check(count(function() v:SetSlot(nil, 2) end) == 1 and v.icon.file == 2 and v.generation > gen, "icon only: one write: " .. calls)
	check(count(function() v:SetSlot(nil, nil) end) > 1 and count(function() v:SetSlot(nil, 2) end) > 1, "icon only: to and from none it is styled again")
	check(v.cooldown.duration == "s686", "spell: kept over a full draw")
	v:SetSpell(172)
	check(v.cooldown.duration == "s172", "spell: another one's cooldown")
	cooldowns[172] = nil
	fire("SPELL_UPDATE_COOLDOWN")
	check(v.cooldown.duration == nil, "spell: SPELL_UPDATE_COOLDOWN: over")
	cooldowns[172] = "gcd"
	fire("ACTIONBAR_UPDATE_COOLDOWN")
	check(v.cooldown.duration == "gcd", "spell: ACTIONBAR_UPDATE_COOLDOWN")
	usable = { false, true }
	fire("SPELL_UPDATE_USABLE")
	check(v.icon.color == "0.5 0.5 1", "spell: too little mana")
	usable = { false, false }
	fire("ACTION_USABLE_CHANGED")
	check(v.icon.color == "0.4 0.4 0.4", "spell: not usable")
	-- Usable again only once that has lasted: at the edge of a resource the answer flickers.
	local timers = {}
	C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
	local function later() while timers[1] do table.remove(timers, 1)() end end
	check(count(function()
		usable = { true, false }
		fire("SPELL_UPDATE_USABLE")
	end) == 0 and #timers == 1, "spell: usable again: not at once")
	usable = { false, false }
	fire("SPELL_UPDATE_USABLE")
	later()
	check(v.icon.color == "0.4 0.4 0.4", "spell: a flicker leaves it grey")
	usable = { true, false }
	fire("SPELL_UPDATE_USABLE")
	fire("SPELL_UPDATE_USABLE")
	check(#timers == 1, "spell: one wait at a time")
	later()
	check(v.icon.color == "1 1 1", "spell: usable for longer")
	-- Waiting is grey whatever the game says, and gone at once.
	v:SetSpell(172, true)
	check(v.icon.color == "0.4 0.4 0.4" and v.cooldown.duration == "gcd", "waiting: grey, with its sweep")
	fire("SPELL_UPDATE_USABLE")
	check(v.icon.color == "0.4 0.4 0.4" and count(function() v:SetSpell(172, true) end) == 0, "waiting: stays, and the same again writes nothing")
	v:SetSlot(nil, 3)
	check(v.icon.color == "0.4 0.4 0.4", "waiting: kept with another icon")
	v:SetSlot(nil, 2)
	check(count(function() v:SetSpell(172, false) end) == 1 and v.icon.color == "1 1 1", "waiting: over: one write")
	v:SetSpell(nil, true)
	check(v.icon.color == "1 1 1", "waiting: no spell, no grey")
	v:SetSpell(172)
	for _, answer in ipairs({ { SECRET, SECRET }, { false, SECRET }, {} }) do
		usable = { false, false }
		fire("SPELL_UPDATE_USABLE")
		v.icon.color, usable = nil, answer
		fire("SPELL_UPDATE_USABLE")
		later()
		check(v.icon.color == "1 1 1", "spell: a secret or missing answer: no tint")
	end
	-- Hidden it waits, shown again it looks.
	v:Hide()
	cooldowns[172], usable = "later", { false, false }
	fire("SPELL_UPDATE_COOLDOWN")
	check(v.cooldown.duration == "gcd", "spell: hidden, nothing drawn")
	v:Show()
	check(v.cooldown.duration == "later" and v.icon.color == "0.4 0.4 0.4", "spell: shown again, it looks")
	v:SetSpell(nil)
	check(v.cooldown.duration == nil and v.icon.color == "1 1 1", "spell: taken away: a plain icon")
	-- An action has its own look, whatever spell is set.
	actions[7] = { texture = 4, usable = true, cooldown = "cd7", count = "" }
	v:SetSpell(172)
	v:SetSlot(7, 2)
	check(v.cooldown.duration == "cd7" and v.icon.color == "1 1 1", "spell: an action's own look")
	v:SetSlot(7, 3)
	check(v.icon.file == 4, "icon only: not over an action's icon")
	cooldowns[172] = "other"
	fire("SPELL_UPDATE_COOLDOWN")
	check(v.cooldown.duration == "cd7" and count(function() v:SetSpell(nil) end) == 0, "spell: nothing of it on an action")
	local usableAction, asked = C_ActionBar.IsUsableAction, 0
	C_ActionBar.IsUsableAction = function(...) asked = asked + 1 return usableAction(...) end
	fire("SPELL_UPDATE_USABLE")
	check(asked == 0, "spell: its events ask nothing of actions")
	C_ActionBar.IsUsableAction = usableAction
	C_Spell.GetSpellCooldownDuration = nil
	v:SetSlot(nil, 2)
	v:SetSpell(686)
	check(v.cooldown.duration == nil, "spell: a client without the call: no sweep, no error")
	v:Hide()
	C_Spell, C_Timer, issecretvalue, actions[7] = nil, nil, nil, nil
end

-- A ring's button shows the cooldown of the slot it shows, a spell's or an item's, without a tint; it follows that slot.
do
	local SECRET = setmetatable({}, { __eq = function() error("compared") end, __lt = function() error("compared") end, __le = function() error("compared") end })
	function issecretvalue(value) return rawequal(value, SECRET) end
	local cooldowns, item = { [172] = "s172", [118] = "s118" }, { 100, 60, true }
	C_Spell = { GetSpellCooldownDuration = function(id) return cooldowns[id] end, IsSpellUsable = function() return false, false end }
	C_Item = { GetItemCooldown = function(id) if id == 118 then return item[1], item[2], item[3] end end }
	C_DurationUtil = { CreateDuration = function() return { SetTimeFromStart = function(self, start, duration) self.time = start .. "+" .. duration end } end }
	local kind, id
	ns.Rings = { LiveSource = function(ring) if ring == 3 then return kind, id end end }
	local entry = { id = "ring:3", kind = "ring", icon = 8 }
	local v = SlotView.New(parent)
	v:SetSize(40, 40)
	v:SetSlot(nil, 1)
	local function shown(newKind, newId)
		kind, id = newKind, newId
		v:SetSpell(SlotView.EntrySpell(entry))
		local duration = v.cooldown.duration
		return type(duration) == "table" and duration.time or duration
	end
	check(shown("spell", 172) == "s172" and v.icon.color == "1 1 1" and v.cooldown.hideNumbers == false, "ring: its shown spell's sweep and countdown, no tint")
	cooldowns[172] = nil
	fire("SPELL_UPDATE_COOLDOWN")
	check(v.cooldown.duration == nil, "ring: the spell's cooldown over")
	cooldowns[172] = "s172"
	check(shown("item", 118) == "100+60", "ring: another slot, an item's sweep")
	item = { 200, 30, true }
	fire("BAG_UPDATE_COOLDOWN")
	check(v.cooldown.duration.time == "200+30", "ring: BAG_UPDATE_COOLDOWN")
	check(shown("spell", 118) == "s118" and shown("item", 118) == "200+30", "ring: a spell and an item of one number are told apart")
	for _, times in ipairs({ { 0, 0, true }, { 200, 30, false }, { SECRET, SECRET, true }, { 200, 30, SECRET }, {} }) do
		item = { 200, 30, true }
		fire("BAG_UPDATE_COOLDOWN")
		item = times
		fire("BAG_UPDATE_COOLDOWN")
		check(v.cooldown.duration == nil, "ring: an item that is ready, on hold, secret or unknown: no sweep")
	end
	shown("spell", 172)
	check(shown(nil, nil) == nil and v.icon.color == "1 1 1", "ring: a fixed icon or an empty slot: none")
	shown("spell", 172)
	ns.Rotations = { LiveSpell = function() return 172 end, LiveWaiting = function() return false end }
	v:SetSpell(SlotView.EntrySpell({ id = "rotation:3", kind = "rotation" }))
	check(v.icon.color == "0.4 0.4 0.4", "ring: a rotation after it with the same spell is tinted")
	ns.Rotations, ns.Rings = nil, nil
	check(SlotView.EntrySpell(entry) == nil, "ring: none without the module")
	v:Hide()
	C_Spell, C_Item, C_DurationUtil, issecretvalue = nil, nil, nil, nil
end

-- An error stops the refreshes with one chat line; the view keeps its last look.
view:SetPressed(false)
view:SetSlot(5, 999)
C_ActionBar.IsUsableAction = function() error("boom") end
fire("ACTION_USABLE_CHANGED")
check(lines[#lines] and lines[#lines]:find("stopped after an error"), "error: one chat line")
local count = #lines
fire("ACTION_USABLE_CHANGED")
check(#lines == count, "error: stays stopped, no repeat line")

-- The ring marker: the game's flyout arrow, 18 x 7, 4 over the frame's top, under the Healer badge; made on first use.
local holder = mock()
function holder:CreateTexture(_, layer, _, sub)
	local t = mock({ layer = layer, sub = sub })
	function t:SetAtlas(a) self.atlas = a end
	function t:SetPoint(p, _, rp, x, y) self.points[p] = { rp, x, y } end
	return t
end
ns.SlotView.RingMarker(holder, false)
check(holder.ringMarker == nil, "marker: nothing made while not shown")
ns.SlotView.RingMarker(holder, true)
local m = holder.ringMarker
check(m and m.atlas == "UI-HUD-ActionBar-Flyout" and m.w == 18 and m.h == 7 and m.layer == "OVERLAY" and m.sub == 6 and m.points.TOP[3] == 4 and m:IsShown(), "marker: the native flyout arrow over the top edge")
ns.SlotView.RingMarker(holder, false)
check(not m:IsShown(), "marker: hidden again")
-- Who wears it: a ring entry, on by default (nil), off with the setting false, hidden while that ring is open.
local ringEntry, open = { id = "ring:4", kind = "ring" }, nil
ns.Rings = { IsOpen = function(id) return id == open end, LiveIcon = function() end }
ns.db = {}
check(ns.SlotView.MarksRing(ringEntry) and not ns.SlotView.MarksRing({ id = "spell:1", kind = "spell", healer = true }) and not ns.SlotView.MarksRing(nil), "marker: rings only, on by default")
open = 4
check(not ns.SlotView.MarksRing(ringEntry), "marker: hidden while the ring is open")
open = nil
ns.db.ringMarker = false
check(not ns.SlotView.MarksRing(ringEntry), "marker: the setting turns it off")
ns.db, ns.Rings = nil, nil

-- The two marks in the top right corner: 14, out 4, over everything on the cell; each made on first use.
for _, one in ipairs({ { "HealerBadge", "healerBadge", "groupfinder-icon-role-micro-heal" }, { "RotationMark", "rotationMark", "UI-RefreshButton" } }) do
	local name, key, atlas = one[1], one[2], one[3]
	local cell = mock()
	SlotView[name](cell, false)
	check(cell[key] == nil, name .. ": nothing made while not shown")
	SlotView[name](cell, true)
	local mark = cell[key]
	local at = mark.points.TOPRIGHT
	check(mark.shown and mark.atlas == atlas and mark.w == 14 and mark.h == 14 and mark.layer == "OVERLAY" and mark.sub == 7 and at[1] == cell and at[3] == 4 and at[4] == 4, name .. ": the game's art on the corner")
	SlotView[name](cell, false)
	check(not mark.shown and not (cell.healerBadge and cell.rotationMark), name .. ": hidden again, the other one untouched")
end
check(SlotView.IsRotation({ id = "rotation:3", kind = "rotation" }) == true and SlotView.IsRotation({ id = "ring:3", kind = "ring" }) == false and SlotView.IsRotation({ id = "spell:3", kind = "spell", healer = true }) == false and SlotView.IsRotation(nil) == false, "rotation mark: rotations only, also without the module")

-- A binding's icon: a ring's live icon (Rings.LiveIcon) while the Rings module is loaded, else the entry's own.
check(ns.SlotView.EntryIcon({ id = "spell:133", icon = 7 }) == 7 and ns.SlotView.EntryIcon(nil) == nil, "entry icon: an action's own")
check(ns.SlotView.EntryIcon({ id = "ring:3", kind = "ring", icon = 8 }) == 8, "entry icon: a ring without the Rings module, the stored copy")
ns.Rings = { LiveIcon = function(id) return "live" .. id end }
check(ns.SlotView.EntryIcon({ id = "ring:3", kind = "ring", icon = 8 }) == "live3", "entry icon: a ring's live icon")
ns.Rings = nil

-- The spell after a rotation's next one: only while the Rotations module is loaded and has one.
local rotation = { id = "rotation:3", kind = "rotation", icon = 9 }
check(ns.SlotView.EntryAfter(rotation) == nil and ns.SlotView.EntryAfter(nil) == nil and ns.SlotView.EntryIcon(rotation) == 9, "after: nothing without the Rotations module")
ns.Rotations = { AfterIcon = function(id) return id == 3 and 686 or nil end, LiveIcon = function(id) return "live" .. id end }
check(ns.SlotView.EntryAfter(rotation) == 686 and ns.SlotView.EntryIcon(rotation) == "live3", "after: the rotation's")
check(ns.SlotView.EntryAfter({ id = "rotation:4", kind = "rotation" }) == nil and ns.SlotView.EntryAfter({ id = "spell:3", kind = "spell" }) == nil and ns.SlotView.EntryAfter({ id = "ring:3", kind = "ring" }) == nil, "after: none for a rotation without one, or for another entry")
ns.Rotations = nil

ns.Rotations = { LiveSpell = function(id) return id == 3 and 686 or nil end, LiveWaiting = function(id) return id == 3 end }
check(select(2, SlotView.EntrySpell(rotation)) == true and select(2, SlotView.EntrySpell({ id = "rotation:4", kind = "rotation" })) == false, "spell: and whether it waits")
check(SlotView.EntrySpell(rotation) == 686 and SlotView.EntrySpell({ id = "ring:3", kind = "ring" }) == nil and SlotView.EntrySpell(nil) == nil, "spell: a rotation's only")
ns.Rotations = nil
check(SlotView.EntrySpell(rotation) == nil, "spell: none without the module")
-- Its badge: a small slot in the view's shape on the body's top left corner.
local screen = 1440
function GetPhysicalScreenSize() return 2560, screen end
local slot = SlotView.New(parent)
slot:SetSize(38, 38)
local made = #created
SlotView.AfterBadge(slot, nil)
check(slot.afterBadge == nil and #created == made, "badge: nothing made without an icon")
SlotView.AfterBadge(slot, 686)
local badge = slot.afterBadge
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function placed() return badge.points.CENTER[1] == slot.body and badge.points.CENTER[2] == "TOP" and badge.points.CENTER[3] == 0 and near(badge.points.CENTER[4] * badge.scale, -0.12 * badge.w) end
check(badge and badge.shown and badge.parent == slot.text and badge.mouse == false and badge.icon.file == 686 and badge.icon.points.all == badge and badge.border.points.all == badge, "badge: over the slot's text layer, mouse off, icon and frame fill it")
check(badge.mask.atlas == "CircleMask" and badge.mask.points.TOPLEFT[3] == 3 and badge.border.atlas == "gamepad-actionbar-circleslot-border-normal" and badge.border.layer == "OVERLAY", "badge: the circle slot's own mask and frame")
check(badge.w == 38 and badge.scale == 0.4 and placed(), "badge: two fifths of the slot, at the middle of its top edge")
check(badge.level == 9, "badge: a level over the text")
slot.GetFrameLevel = function() return 20 end
slot:Relevel()
check(badge.level == 26 and slot.text.level == 25, "badge: follows the slot's level")
slot.GetFrameLevel = nil

-- The crossbar asks every frame: nothing is written while nothing changed.
local writes = 0
local function counted(run)
	local kept = {}
	for _, name in ipairs({ "SetAtlas", "SetTexture", "SetPoint", "SetSize", "SetScale", "SetShown", "Show", "Hide", "SetFrameLevel" }) do
		local real = Mock[name]
		kept[name] = real
		Mock[name] = function(...) writes = writes + 1 return real(...) end
	end
	writes = 0
	run()
	for name, real in pairs(kept) do Mock[name] = real end
	return writes
end
made = #created
check(counted(function() for _ = 1, 5 do SlotView.AfterBadge(slot, 686) end end) == 0, "badge: the same again does nothing (" .. writes .. ")")
SlotView.AfterBadge(slot, 172)
check(badge.icon.file == 172 and #created == made and slot.afterBadge == badge, "badge: another spell, the same frame")
slot:SetShape("square")
SlotView.AfterBadge(slot, 172)
check(badge.mask.atlas == "SquareMask" and badge.border.atlas == "gamepad-actionbar-squareslot-border-normal", "badge: square on a square slot")
slot:SetSize(52, 52)
SlotView.AfterBadge(slot, 172)
check(badge.w == 52 and badge.scale == 0.4 and placed(), "badge: follows the slot's width")
-- Never under 16 screen pixels; the UI is 768 units high at scale 1.
slot:SetSize(24, 24)
SlotView.AfterBadge(slot, 172)
check(badge.scale == 0.4, "badge: two fifths is enough on a large screen")
slot:SetSize(20, 20)
screen, slot.effective = 768, 0.8
SlotView.AfterBadge(slot, 172)
check(near(badge.scale * 20 * 0.8, 16) and placed(), "badge: 16 pixels at least (got " .. badge.scale * 16 .. ")")
SlotView.AfterBadge(slot, nil)
check(not badge.shown and counted(function() SlotView.AfterBadge(slot, nil) end) == 0, "badge: hidden without an icon, once")
SlotView.AfterBadge(slot, 172)
check(badge.shown and badge.icon.file == 172, "badge: back with the same spell")

-- /fct slotprobe: read only, safe without the Gamepad UI; it says what it couldn't find and how many lines it wrote.
ns.db = { options = {} }
local before = #lines
ns.commands.slotprobe()
check(#lines > before and lines[#lines]:find("^slotprobe: %d+ lines") and ns.db.options.debug == true, "slotprobe: runs, reports its line count, debug log on")
check(lines[before + 3]:find("no native square slot found"), "slotprobe: no crossbar, said so")
ns.db = nil

print(fails == 0 and "slotview_spec: all checks passed" or ("slotview_spec: " .. fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
