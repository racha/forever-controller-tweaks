-- Forever Controller Tweaks slot view: a gamepad crossbar slot drawn on our own frame from an action slot, with the native
-- slot's art, states and press. The glyph overlay's routed mirrors (Glyphs.lua) and the touch bars draw with it.
--
-- Art and geometry are the native gamepad slot's: atlases from Blizzard_GamepadActionBars/ActionBarButton.lua:92-113
-- (SetShapeToCircle / SetShapeToSquare, 235-310), anchors from ActionButtonTemplate.xml and UpdateButtonArtAnchoring
-- (504-531), shadow and checked distances, sizes and press from ActionBarStyles.lua. States are read with the native
-- slot's own calls on the native slot's events (ActionBarActionButtonMixin:OnEvent and its watcher frames). Nothing
-- here writes a Blizzard object or registers with a Blizzard manager; the proc glow is our own
-- ActionButtonSpellAlertTemplate frame, never the alert manager.
--
--   local view = ns.SlotView.New(parent)   -- a Frame, mouse off; the caller sizes and anchors it
--   view:SetShape("circle" | "square")     -- native slot art and mask for that shape
--   view:SetSlot(slot | nil, fallbackIcon) -- draws every state of that action slot; nil or empty: the fallback icon
--   view:SetSpell(spellID | nil, waiting)  -- without an action: that spell's cooldown and usable tint on the icon; waiting:
--                                             the icon is grey whatever the game says of it
--   view:SetSpell(id, nil, "spell" | "item") -- a ring's shown slot: that spell's or item's cooldown, no tint
--   view:SetPressed(pressed, byMouse)      -- the native press look; returns the body's y offset and size step
--   view:SetHovered(hovered)               -- the native mouse-over frame (the view has no mouse of its own)
--   view:SetReserved(reserved)             -- the reserved face slots' black disc under the icon (off by default)
--   view:Relevel()                         -- re-stacks the view's frames after its frame level changed
--
-- Everything is drawn on view.body, which the press moves inside the view, in the native slot's order
-- (design/native-slot.md 2): body (shadow, backdrop, icon, flash; the cooldowns at its level), the cast fill one
-- level up, view.art (frame, equipped, spell highlight, checked, hover) over that, the proc alert, then view.text
-- (count, range, and the caller's badges) on top as the native TextOverlayContainer. The regions are public
-- (view.icon, flash, border, checked, shadow, mask, backdrop, equipped, highlight, spellHighlight, cooldown, loc,
-- charge, text, count, range, alert) for a caller that draws a non-slot action (Glyphs' face-action mirrors).
-- view.rangeState is "normal" / "disabled" / nil (no range event yet) for a prompt drawn over the view, as RefreshRange
-- sets the native prompt.

local _, ns = ...
local SlotView = {}
ns.SlotView = SlotView

local style = GamepadActionBarStyleUtil or {}
local PRESS_DY = style.PUSHED_BUTTON_ANCHOR_OFFSET and style.PUSHED_BUTTON_ANCHOR_OFFSET.y or -2
local PRESS_DS = style.PUSHED_BUTTON_SIZE_OFFSET or -4
SlotView.PRESS_DY, SlotView.PRESS_DS = PRESS_DY, PRESS_DS

local CLAMP = "CLAMPTOBLACKADDITIVE"

-- The Healer mode badge (design/healer-mode.md 4): Forever's group-finder green cross, 14, out 4 past the frame's top
-- right, over everything on it. Made on first use; Bindings, Touch and the crossbar mirrors share it.
local BADGE_ATLAS, BADGE_SIZE, BADGE_OUT = "groupfinder-icon-role-micro-heal", 14, 4
SlotView.BADGE_ATLAS = BADGE_ATLAS
local function cornerBadge(frame, key, atlas, shown)
	local badge = frame[key]
	if not badge and not shown then return end
	if not badge then
		badge = frame:CreateTexture(nil, "OVERLAY", nil, 7)
		badge:SetAtlas(atlas)
		badge:SetSize(BADGE_SIZE, BADGE_SIZE)
		badge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", BADGE_OUT, BADGE_OUT)
		frame[key] = badge
	end
	badge:SetShown(shown)
end
function SlotView.HealerBadge(frame, shown) cornerBadge(frame, "healerBadge", BADGE_ATLAS, shown) end
-- The game's circular arrow in the same corner, on a settings cell that holds a rotation: never a Healer cell. In play the
-- slot has the spell after the next one instead (AfterBadge).
function SlotView.RotationMark(frame, shown) cornerBadge(frame, "rotationMark", "UI-RefreshButton", shown) end
-- The badge of the spell after a rotation's next one (AfterBadge): its size and how far under the top edge its centre is, as parts of the
-- slot's width, its least size in pixels, and its frame level, one over view.text (Relevel).
local AFTER_SCALE, AFTER_IN, AFTER_LEAST, AFTER_LEVEL = 0.4, 0.12, 16, 6
-- The ring marker (design/1.5.0.md 2): the game's crossbar flyout arrow (Blizzard_Flyout FlyoutButtonTemplate, the
-- action button template's Arrow) on a button that opens a ring, pointing up 4 over its top edge, under the Healer
-- badge. Made on first use.
local MARKER_ATLAS, MARKER_W, MARKER_H, MARKER_OUT = "UI-HUD-ActionBar-Flyout", 18, 7, 4
function SlotView.RingMarker(frame, shown)
	local marker = frame.ringMarker
	if not marker and not shown then return end
	if not marker then
		marker = frame:CreateTexture(nil, "OVERLAY", nil, 6)
		marker:SetAtlas(MARKER_ATLAS)
		marker:SetSize(MARKER_W, MARKER_H)
		marker:SetPoint("TOP", frame, "TOP", 0, MARKER_OUT)
		frame.ringMarker = marker
	end
	marker:SetShown(shown)
end

-- Whether a binding's entry wears the marker: it opens a ring, the setting is on (ns.db.ringMarker nil or true) and
-- that ring isn't open now (the game hides a flyout's arrow while it is out).
function SlotView.MarksRing(entry)
	local id = entry and entry.kind == "ring" and tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if not id or ns.db and ns.db.ringMarker == false then return false end
	return not (ns.Rings and ns.Rings.IsOpen(id))
end

local function rotationOf(entry) return entry and entry.kind == "rotation" and tonumber(tostring(entry.id):match("^rotation:(%d+)$")) end
function SlotView.IsRotation(entry) return not not rotationOf(entry) end

-- The icon a binding's entry shows: a ring's live icon (Rings.LiveIcon, the last used slot with Use last), a rotation's
-- next spell (Rotations.LiveIcon), else its own.
function SlotView.EntryIcon(entry)
	local id = entry and entry.kind == "ring" and tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if id and ns.Rings then return ns.Rings.LiveIcon(id) end
	local rotation = rotationOf(entry)
	if rotation and ns.Rotations then return ns.Rotations.LiveIcon(rotation) or entry.icon or "Interface\\Icons\\INV_Misc_QuestionMark" end
	return entry and entry.icon
end

-- The icon of the spell after a rotation's next one (Rotations.AfterIcon), nil for every other entry.
function SlotView.EntryAfter(entry)
	local rotation = rotationOf(entry)
	return rotation and ns.Rotations and ns.Rotations.AfterIcon(rotation) or nil
end

-- For SetSpell: the spell a rotation's icon is now, and whether it can't be cast yet (Rotations.LiveSpell, LiveWaiting); the
-- spell or item of the slot a ring shows, and which of the two it is (Rings.LiveSource); nil for every other entry.
function SlotView.EntrySpell(entry)
	local ring = entry and entry.kind == "ring" and tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if ring and ns.Rings then
		local kind, id = ns.Rings.LiveSource(ring)
		return id, nil, kind
	end
	local rotation = rotationOf(entry)
	if not (rotation and ns.Rotations) then return nil end
	return ns.Rotations.LiveSpell(rotation), ns.Rotations.LiveWaiting(rotation)
end

-- Mask inset (template CircleMask/SquareMask), drop shadow distance (collapsed style), checked distance (set on the
-- first expand and never reset, so every bar that has been focused shows it).
local MASK_INSET, SHADOW_DISTANCE, CHECKED_DISTANCE = 3, 4, 4
local FLASH_ATLAS, LOC_EDGE = "UI-HUD-ActionBar-IconFrame-Flash", "Interface\\Cooldown\\UI-HUD-ActionBar-LoC"
local SWIPE_ALPHA = 0.64
-- The template's SpellHighlightTexture: ADD at 0.4, pulsing 0 to 1 to 0 over 0.7 s (ActionButtonTemplate.xml:61-78).
local SPELL_HIGHLIGHT_ALPHA, SPELL_HIGHLIGHT_HALF = 0.4, 0.35
local SHAPES = {
	circle = {
		normal = "gamepad-actionbar-circleslot-border-normal", pushed = "gamepad-actionbar-circleslot-border-pressed",
		hover = "gamepad-actionbar-circleslot-border-hover",
		checked = "gamepad-actionbar-circleslot-border-selected", border = "gamepad-actionbar-circleslot-iconframe-border",
		shadow = "gamepad-actionbar-circleslot-dropshadow", mask = "CircleMask", swipe = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
		collapsed = style.CIRCULAR_BUTTON_COLLAPSED_SIZE or 30,
	},
	square = {
		normal = "gamepad-actionbar-squareslot-border-normal", pushed = "gamepad-actionbar-squareslot-border-pressed",
		hover = "gamepad-actionbar-squareslot-border-hover",
		checked = "gamepad-actionbar-squareslot-border-selected", border = "UI-HUD-ActionBar-IconFrame-Border",
		shadow = "gamepad-actionbar-squareslot-dropshadow", mask = "SquareMask", swipe = "Interface\\Buttons\\WHITE8X8",
		collapsed = style.SQUARE_BUTTON_COLLAPSED_SIZE or 32,
	},
}

-- What each event refreshes, as ActionBarActionButtonMixin:OnEvent (975-1107) and its watcher frames do. Item counts
-- also follow BAG_UPDATE_DELAYED, a cheap backstop for ACTIONBAR_SLOT_CHANGED.
local LOOK_EVENTS = {
	ACTIONBAR_SLOT_CHANGED = "all", PLAYER_ENTERING_WORLD = "all", UPDATE_SHAPESHIFT_FORM = "all", SPELL_UPDATE_ICON = "all",
	ACTIONBAR_UPDATE_STATE = "state", TRADE_SKILL_SHOW = "state", TRADE_SKILL_CLOSE = "state", COMPANION_UPDATE = "state",
	UNIT_ENTERED_VEHICLE = "state", UNIT_EXITED_VEHICLE = "state",
	ACTIONBAR_UPDATE_COOLDOWN = "cooldown", LOSS_OF_CONTROL_ADDED = "cooldown", LOSS_OF_CONTROL_UPDATE = "cooldown",
	ACTION_USABLE_CHANGED = "usable", PLAYER_MOUNT_DISPLAY_CHANGED = "usable",
	SPELL_UPDATE_CHARGES = "count", BAG_UPDATE_DELAYED = "count",
	PLAYER_ENTER_COMBAT = "flash", PLAYER_LEAVE_COMBAT = "flash", START_AUTOREPEAT_SPELL = "flash", STOP_AUTOREPEAT_SPELL = "flash",
	SPELL_ACTIVATION_OVERLAY_GLOW_SHOW = "glow", SPELL_ACTIVATION_OVERLAY_GLOW_HIDE = "glow",
}
-- What a slot has an event of its own for: only views that show a spell without one.
local SPELL_EVENTS = { SPELL_UPDATE_COOLDOWN = "cooldown", SPELL_UPDATE_USABLE = "usable", BAG_UPDATE_COOLDOWN = "cooldown" }
local KINDS = { "cooldown", "state", "usable", "count", "flash", "glow", "range", "mark" }

-- Every view; each enabled slot's last range event.
local views, rangeOf, rangeOn = {}, {}, {}
local driver, failed

local function setAtlas(texture, atlas)
	if texture.psAtlas == atlas then return end

	texture.psAtlas = atlas
	texture:SetAtlas(atlas)
end

-- d > 0 insets the region from the body's edges, d < 0 outsets it.
local function inset(region, body, d)
	region:ClearAllPoints()
	region:SetPoint("TOPLEFT", body, "TOPLEFT", d, -d)
	region:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -d, d)
end

-- The spell after a rotation's next one: a small copy of the slot in its own shape, centred AFTER_IN of the width under the
-- middle of the body's top edge and moving with it. Drawn at the slot's own size and scaled, so mask and border keep their
-- proportions; never under AFTER_LEAST pixels. The crossbar calls this every frame: only a change does anything.
function SlotView.AfterBadge(view, icon)
	local badge, width = view.afterBadge, icon and view:GetWidth() or 0
	if width <= 0 then
		if badge and badge.drawn then
			badge.drawn = nil
			badge:Hide()
		end
		return
	end
	if badge and badge.drawn == icon and badge.shape == view.shape and badge.width == width then return end

	if not badge then
		badge = CreateFrame("Frame", nil, view.text)
		badge:EnableMouse(false)
		badge:SetFrameLevel(view:GetFrameLevel() + AFTER_LEVEL)
		badge.mask = badge:CreateMaskTexture()
		badge.icon, badge.border = badge:CreateTexture(nil, "ARTWORK"), badge:CreateTexture(nil, "OVERLAY")
		badge.icon:SetAllPoints(badge)
		badge.icon:AddMaskTexture(badge.mask)
		badge.border:SetAllPoints(badge)
		view.afterBadge = badge
	end
	if badge.shape ~= view.shape or badge.width ~= width then
		local shape = SHAPES[view.shape]
		local _, height = GetPhysicalScreenSize()
		height = math.max(height or 0, 768)
		local scale = math.max(AFTER_SCALE, AFTER_LEAST / (width * view:GetEffectiveScale() * height / 768))
		badge.shape, badge.width = view.shape, width
		badge.mask:SetAtlas(shape.mask, false, nil, nil, CLAMP, CLAMP)
		inset(badge.mask, badge, MASK_INSET)
		badge.border:SetAtlas(shape.normal)
		badge:SetSize(width, width)
		badge:SetScale(scale)
		badge:SetPoint("CENTER", view.body, "TOP", 0, -AFTER_IN * width / scale)
	end
	badge.drawn = icon
	badge.icon:SetTexture(icon)
	badge:Show()
end

local function secret(value) return issecretvalue and issecretvalue(value) or false end

local function setDuration(cooldown, duration)
	if duration then cooldown:SetCooldownFromDurationObject(duration, true) else cooldown:Clear() end
end

local function blink(view)
	view.flash:SetShown(view.flashing and math.floor(GetTime() / (ATTACK_BUTTON_FLASH_TIME or 0.4)) % 2 == 0)
end

-- The calls of a native slot. Cooldowns are duration objects: in combat their values are secret, and SetCooldown
-- refuses secrets from addon code (the native slot is Blizzard code and passes them through).
local LOOK = {}
function LOOK.cooldown(view, slot)
	setDuration(view.cooldown, C_ActionBar.GetActionCooldownDuration(slot))
	setDuration(view.loc, C_ActionBar.GetActionLossOfControlCooldownDuration(slot))
	setDuration(view.charge, C_ActionBar.GetActionChargeDuration(slot))
end
function LOOK.state(view, slot)
	view.checked:SetShown((C_ActionBar.IsCurrentAction(slot) or C_ActionBar.IsAutoRepeatAction(slot)) and not C_ActionBar.IsAutoCastPetAction(slot))
end
local function tint(view, usable, noMana)
	if usable then view.icon:SetVertexColor(1, 1, 1) elseif noMana then view.icon:SetVertexColor(0.5, 0.5, 1) else view.icon:SetVertexColor(0.4, 0.4, 0.4) end
end
function LOOK.usable(view, slot) tint(view, C_ActionBar.IsUsableAction(slot)) end
-- The display count may be secret in combat; FontString:SetText takes it as is.
function LOOK.count(view, slot) view.count:SetText(C_ActionBar.GetActionDisplayCount(slot)) end
-- Attack and auto-repeat flash on and off every ATTACK_BUTTON_FLASH_TIME, like ActionButton's OnUpdate.
function LOOK.flash(view, slot)
	view.flashing = C_ActionBar.IsAttackAction(slot) and C_ActionBar.IsCurrentAction(slot) or C_ActionBar.IsAutoRepeatAction(slot)
	blink(view)
	if view.flashing and driver then driver:Show() end
end
function LOOK.glow(view, slot)
	local actionType, id = GetActionInfo(slot)
	local show = (actionType == "spell" or actionType == "macro") and id and C_SpellActivationOverlay.IsSpellOverlayed(id)
	local alert = view.alert
	if show and not alert:IsShown() then
		local width, height = view.body:GetSize()
		alert:SetSize(width * 1.4, height * 1.4)
		alert:SetPoint("CENTER", view.body, "CENTER")
		alert:Show()
		alert.ProcStartAnim:Play()
	elseif not show and alert:IsShown() then
		alert:Hide()
		alert.ProcStartAnim:Stop()
	end
end
-- RefreshRange: the dot shows while the action checks range (red out of range), and the prompt goes disabled unless
-- in range. Before the first ACTION_RANGE_CHECK_UPDATE the native slot shows neither.
function LOOK.range(view, slot)
	local state = rangeOf[slot]
	local checks = state and state.checks
	view.range:SetShown(checks)
	if checks then view.range:SetVertexColor((state.inRange and ACTIONBAR_HOTKEY_FONT_COLOR or RED_FONT_COLOR):GetRGB()) end
	view.rangeState = state and (checks and state.inRange and "normal" or "disabled") or nil
end

local function spellHighlight(view, shown)
	local texture = view.spellHighlight
	texture:SetShown(shown)
	if shown and not texture.pulse:IsPlaying() then texture.pulse:Play() elseif not shown then texture.pulse:Stop() end
end
-- UpdateSpellHighlightMark: the spellbook or talents point at this slot (GetOnBarHighlightMark, a secure read).
function LOOK.mark(view, slot) spellHighlight(view, not not (GetOnBarHighlightMark and GetOnBarHighlightMark(slot))) end

local function countdown(view) view.cooldown:SetHideCountdownNumbers(not (C_CVar and C_CVar.GetCVarBool or GetCVarBool)("countdownForCooldowns")) end

-- A spell without an action slot (SetSpell): its cooldown, the global one too, and its tint. A secret answer is no tint.
local SPELL_LOOK = {}
-- How long a spell must stay usable before its grey goes: at the edge of a resource the answer flickers.
local USABLE_AFTER = 0.1
-- An item has no duration object of its own: one is made from its times, none from secret ones.
local function itemDuration(view, item)
	local start, duration, enabled = C_Item.GetItemCooldown(item)
	if secret(start) or secret(duration) or secret(enabled) or not (start and enabled and duration and duration > 0) then return end
	view.itemTimer = view.itemTimer or C_DurationUtil.CreateDuration()
	view.itemTimer:SetTimeFromStart(start, duration)
	return view.itemTimer
end
function SPELL_LOOK.cooldown(view, spell)
	countdown(view)
	if view.source == "item" then return setDuration(view.cooldown, itemDuration(view, spell)) end
	local get = C_Spell and C_Spell.GetSpellCooldownDuration
	setDuration(view.cooldown, get and get(spell))
end
function SPELL_LOOK.usable(view, spell)
	-- A ring opens whatever its shown slot can do.
	if view.source then return tint(view, true) end
	if view.waiting then return tint(view, false) end
	local usable, noMana = C_Spell.IsSpellUsable(spell)
	if secret(usable) or secret(noMana) or usable == nil then usable = true end
	if usable and view.greyed then
		if view.back then return end
		local back = {}
		view.back = back
		return C_Timer.After(USABLE_AFTER, function()
			if view.back ~= back or view.looked then return end
			view.greyed, view.back = nil, nil
			tint(view, true)
		end)
	end
	view.greyed, view.back = not usable, nil
	tint(view, usable, noMana)
end
local function lookSpell(view, kind)
	for name, look in pairs(SPELL_LOOK) do if kind == "all" or kind == name then look(view, view.spell) end end
end

-- No action: the fallback icon, no states but a spell's.
local function clear(view)
	view.looked, view.flashing, view.rangeState = nil, nil, nil
	view.greyed, view.back = nil, nil
	view.icon:SetTexture(view.fallback)
	view.icon:SetVertexColor(1, 1, 1)
	view.cooldown:Clear()
	view.loc:Clear()
	view.charge:Clear()
	view.count:SetText("")
	view.range:Hide()
	view.equipped:Hide()
	view.checked:Hide()
	view.flash:Hide()
	spellHighlight(view, false)
	if view.alert:IsShown() then
		view.alert:Hide()
		view.alert.ProcStartAnim:Stop()
	end
	view.castFill:Refresh()
	if view.spell then lookSpell(view, "all") end
end

-- Range checks run only while a view shows a filled slot (native: RegisterFrame on show, UnregisterFrame on hide).
local function syncRange(view)
	local want = view:IsVisible() and view.looked and view.slot or nil
	local old = view.rangeSlot
	if old == want then return end

	view.rangeSlot = want
	if old then
		C_ActionBar.EnableActionRangeCheck(old, false)
		local still
		for _, other in ipairs(views) do still = still or other.rangeSlot == old end
		if not still then rangeOn[old], rangeOf[old] = nil, nil end
	end
	if want then
		rangeOn[want] = true
		C_ActionBar.EnableActionRangeCheck(want, true)
	end
end

-- The whole look, as the native slot's Update. view.generation counts these redraws and restyles, so a caller that
-- caches what it copied onto these regions knows they were rewritten.
local function draw(view)
	view.generation = (view.generation or 0) + 1
	local slot = view.slot
	if not (slot and C_ActionBar.HasAction(slot)) then
		clear(view)
		return syncRange(view)
	end

	view.looked = true
	view.icon:SetTexture(C_ActionBar.GetActionTexture(slot) or view.fallback)
	countdown(view)
	view.equipped:SetShown(C_ActionBar.IsEquippedAction(slot))
	for _, kind in ipairs(KINDS) do LOOK[kind](view, slot) end
	view.castFill:Refresh()
	syncRange(view)
end

-- The shape's art, from scratch (a caller may have drawn something else on these regions).
local function restyle(view)
	local shape, body = SHAPES[view.shape], view.body
	view.generation = (view.generation or 0) + 1
	view.mask:SetAtlas(shape.mask, false, nil, nil, CLAMP, CLAMP)
	view.maskAtlas = shape.mask
	inset(view.mask, body, MASK_INSET)
	view.shadow:SetAtlas(shape.shadow)
	inset(view.shadow, body, -SHADOW_DISTANCE)
	view.shadow:SetAlpha(1)
	view.shadow:Show()
	local icon = view.icon
	icon:ClearAllPoints()
	icon:SetAllPoints(body)
	icon:SetTexCoord(0, 1, 0, 1)
	icon:SetDesaturated(false)
	icon:SetAlpha(1)
	icon:Show()
	view.flash:SetAtlas(FLASH_ATLAS)
	inset(view.flash, body, 0)
	view.flash:SetAlpha(1)
	view.checked:SetAtlas(shape.checked)
	inset(view.checked, body, -CHECKED_DISTANCE)
	view.checked:SetAlpha(1)
	view.equipped:SetAtlas(shape.border)
	inset(view.equipped, body, 0)
	view.equipped:SetVertexColor(0, 1, 0, 0.5)
	-- NormalTexture / PushedTexture, HighlightTexture and SpellHighlightTexture: all points (UpdateButtonArtAnchoring).
	view.border.psAtlas = nil
	inset(view.border, body, 0)
	view.highlight:SetAtlas(shape.hover)
	inset(view.highlight, body, 0)
	view.spellHighlight:SetAtlas(shape.hover)
	inset(view.spellHighlight, body, 0)
	view.cooldown:SetSwipeTexture(shape.swipe)
	view.castFill.shape, view.castFill.collapsedAt = view.shape, shape.collapsed
end

---------------------------------------------------------------------------------------------------------------------
-- Cast fill: the native slot's cast animation (ActionButtonComponentTemplate.xml ActionButtonCastingAnimFrameTemplate
-- and ActionButtonInterruptTemplate) at the gamepad slot's size and shape (ActionBarButton.lua castingAnimData,
-- Set<Shape>CastingTextures, UpdateCastingAnimSizeAndPositioning, ApplyGamepadInterruptAnchorPoints), on any of our
-- icons: our own frames and animation groups from the same atlases, made on the first cast, one level over the parent
-- (above its icon, as the template's frame draws over the button's art). The template isn't
-- inherited: its mixin's OnHide writes the parent button's cooldown and calls ActionButton_UpdateCooldown on it.
-- An icon whose action is a spell plays while the player casts, channels or empowers that spell, as the native slot
-- matches the event's spellID (MatchesActiveButtonSpellID). The player's spellcast payloads and UnitCastingInfo /
-- UnitChannelInfo may be secret in combat, so nothing secret is compared or added: a secret spellID falls back on
-- C_Spell.IsCurrentSpell for a start (a secret answer counts as no), a secret stop or interrupt reaches the icons
-- playing that kind of cast, and a secret success reaches none (the STOP after it hides the fill, without the burst).
-- Secret times go to the animation untouched, as the duration object's own numbers, through a pcall: one it refuses
-- leaves the icon still.
--
--   local fill = SlotView.CastFill(parent, anchor, spellOf, cooldown, swipeAlpha)
--   fill.shape, fill.collapsedAt, fill.size  -- "circle" | "square"; collapsed at or under that size; a fixed size
--   fill:Refresh(join)  -- the spell may have changed; join: the icon (re)appeared, so join a cast in progress

local CAST, CHANNEL, EMPOWER = 1, 2, 3
local CAST_ART = {
	circle = {
		casting = "gamepad-actionbar-circleslot-casting", channel = "gamepad-actionbar-circleslot-channel", fillMask = "CircleMask",
		endMask = "gamepad-actionbar-circleslot-castend-mask", interrupt = "gamepad-actionbar-circleslot-interrupt",
		interruptMask = "gamepad-actionbar-circleslot-interrupt-mask", baseIn = 3, maskOut = 3,
	},
	square = {
		casting = "gamepad-actionbar-squareslot-casting", channel = "gamepad-actionbar-squareslot-channel", fillMask = "UI-HUD-ActionBar-IconFrame-Mask",
		endMask = "gamepad-actionbar-squareslot-castend-mask", interrupt = "gamepad-actionbar-squareslot-interrupt",
		interruptMask = "gamepad-actionbar-squareslot-interrupt_mask", baseIn = 1, maskOut = 4,
	},
}
-- castingAnimData: the inner glow's, fill's, fill mask's and end mask's size offsets, collapsed (true) or expanded.
local CAST_SIZE = { circle = { [true] = { -6, -6, -6, 2 }, [false] = { -8, -8, -6, 3 } }, square = { [true] = { -4, -4, 10, 11 }, [false] = { -6, -6, 10, 17 } } }
local CAST_FILL = { [false] = "gamepad-hud-actionbar-cast-fill", [true] = "gamepad-hud-actionbar-channel-fill" }
local CAST_DONE = { [false] = "gamepad-hud-actionbar-casting-complete-glow", [true] = "gamepad-hud-actionbar-channel-complete-glow" }
-- The gamepad atlases keep the template's art sizes (useAtlasSize on these, then SetAtlas without it).
local DONE_SIZE_OF, SWEEP, SWEEP_SIZE_OF = "UI-HUD-ActionBar-Casting-Complete-Glow", "gamepad-actionbar-interrupt-overlayglow", "UI-HUD-ActionBar-Interrupt-Highlight"
local CAST_STARTS = { UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_CHANNEL_START = true, UNIT_SPELLCAST_EMPOWER_START = true }
local CAST_ENDS = { UNIT_SPELLCAST_STOP = true, UNIT_SPELLCAST_CHANNEL_STOP = true, UNIT_SPELLCAST_EMPOWER_STOP = true }

local fills, casting, castFailed = {}, false, false

local function current(spell)
	local now = C_Spell and C_Spell.IsCurrentSpell and C_Spell.IsCurrentSpell(spell)
	return not secret(now) and now == true
end

-- Whether a cast's spellID is this spell: plain, compared; secret, the spell is current.
local function same(id, spell)
	if secret(id) then return current(spell) end
	return id == spell
end

-- Which kind of the player's cast in progress is this spell's, as UpdateCastingAnimation reads it; nil for none (or an
-- empower flag that is secret).
local function castKind(spell)
	local _, _, _, _, _, _, _, channelled, empowered = UnitChannelInfo("player")
	if same(channelled, spell) then
		if secret(empowered) then return end
		return empowered and EMPOWER or CHANNEL
	end
	if same(select(9, UnitCastingInfo("player")), spell) then return CAST end
end

-- Whether the times are known, the cast's length and how far in it is: plain times as the native Setup reads them,
-- secret ones as the duration object's own numbers.
local function castTimes(channel)
	local _, _, _, startMs, endMs = (channel and UnitChannelInfo or UnitCastingInfo)("player")
	if not (secret(startMs) or secret(endMs)) then
		if not (startMs and endMs) then return true, 0, 0 end
		return true, (endMs - startMs) / 1000, GetTime() - startMs / 1000
	end
	local get = channel and UnitChannelDuration or UnitCastingDuration
	local duration = get and get("player")
	if not duration then return false end
	return true, duration:GetTotalDuration(), duration:GetElapsedDuration()
end

local function atlasSize(texture, atlas)
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	if info then texture:SetSize(info.width, info.height) end
end

local function castTexture(frame, blend)
	local texture = frame:CreateTexture(nil, "ARTWORK")
	if blend then texture:SetBlendMode(blend) end
	return texture
end

local function animate(group, kind, target, order, duration)
	local anim = group:CreateAnimation(kind)
	anim:SetTarget(target)
	anim:SetOrder(order)
	anim:SetDuration(duration)
	return anim
end

local function fade(group, target, order, delay)
	local anim = animate(group, "Alpha", target, order, 0.25)
	anim:SetStartDelay(delay)
	anim:SetSmoothing("OUT")
	anim:SetFromAlpha(1)
	anim:SetToAlpha(0)
end

local stopCast

-- The template's frames: Fill (inner glow, the masked fill sliding across, CastingAnim), EndBurst (the masked glow ring
-- scaling out, FinishCastAnim) and the InterruptDisplay (the shape's interrupt art fading after 1s, the masked sweep
-- dropping through).
local function buildCast(fill)
	local parent, anchor = fill.parent, fill.anchor
	local cast = CreateFrame("Frame", nil, parent)
	cast:SetAllPoints(anchor)
	cast:Hide()
	cast.glow, cast.bar, cast.mask = castTexture(cast), castTexture(cast, "ADD"), cast:CreateMaskTexture()
	cast.bar:AddMaskTexture(cast.mask)
	cast.anim = cast:CreateAnimationGroup()
	cast.slide = animate(cast.anim, "Translation", cast.bar, 0, 0)
	cast.slide:SetEndDelay(0.5)
	fade(cast.anim, cast.bar, 2, 0)
	fade(cast.anim, cast.glow, 2, 0)
	cast.ring, cast.ringMask = castTexture(cast, "ADD"), cast:CreateMaskTexture()
	cast.ring:AddMaskTexture(cast.ringMask)
	cast.ring:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	atlasSize(cast.ring, DONE_SIZE_OF)
	cast.ring:SetScale(0.25)
	cast.ring:Hide()
	cast.burst = cast:CreateAnimationGroup()
	local grow = animate(cast.burst, "Scale", cast.ring, 0, 0.5)
	grow:SetSmoothing("OUT")
	grow:SetScaleFrom(0, 0)
	grow:SetScaleTo(5, 5)
	cast.anim:SetScript("OnFinished", function()
		cast.ring:Show()
		cast.burst:Play()
	end)
	cast.burst:SetScript("OnFinished", function()
		cast:Hide()
		stopCast(fill, false, fill.kind)
	end)
	cast:SetScript("OnHide", function()
		cast.ring:Hide()
		if fill.cooldown then fill.cooldown:SetSwipeColor(0, 0, 0, fill.swipeAlpha) end
	end)

	local irq = CreateFrame("Frame", nil, parent)
	irq:SetAllPoints(anchor)
	irq:Hide()
	irq.base, irq.sweep, irq.mask = castTexture(irq), castTexture(irq, "ADD"), irq:CreateMaskTexture()
	irq.sweep:AddMaskTexture(irq.mask)
	irq.sweep:SetAtlas(SWEEP)
	atlasSize(irq.sweep, SWEEP_SIZE_OF)
	irq.anim = irq:CreateAnimationGroup()
	fade(irq.anim, irq.base, 1, 1)
	irq.drop = animate(irq.anim, "Translation", irq.sweep, 1, 0.5)
	irq.anim:SetScript("OnFinished", function() irq:Hide() end)
	irq:SetScript("OnShow", function() irq.anim:Play() end)
	irq:SetScript("OnHide", function() irq.anim:Stop() end)
	cast.irq = irq
	fill.cast = cast
	return cast
end

local function castSize(fill)
	local size, anchor = fill.size, fill.anchor
	if size then return size, size end
	return anchor:GetWidth(), anchor:GetHeight()
end

-- SetupCastingAnim for this shape and kind, sized to the icon (a channel fills from the right).
local function layoutCast(fill, cast, channel)
	local art, anchor = CAST_ART[fill.shape] or CAST_ART.circle, fill.anchor
	local w, h = castSize(fill)
	local offsets = CAST_SIZE[fill.shape == "square" and "square" or "circle"][w <= (fill.collapsedAt or 0)]
	local x = channel and w or -w
	cast.glow:SetAtlas(channel and art.channel or art.casting, true)
	cast.glow:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	cast.glow:SetSize(w + offsets[1], h + offsets[1])
	cast.bar:SetAtlas(CAST_FILL[channel])
	cast.bar:ClearAllPoints()
	cast.bar:SetPoint("CENTER", anchor, "CENTER", x, 0)
	cast.bar:SetSize(w + offsets[2], h + offsets[2])
	cast.slide:SetOffset(-x, 0)
	cast.mask:SetAtlas(art.fillMask, false, nil, nil, CLAMP, CLAMP)
	cast.mask:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	cast.mask:SetSize(w + offsets[3], h + offsets[3])
	cast.ring:SetAtlas(CAST_DONE[channel])
	cast.ringMask:SetAtlas(art.endMask, false, nil, nil, CLAMP, CLAMP)
	cast.ringMask:SetPoint("CENTER", anchor, "CENTER", 0, 0)
	cast.ringMask:SetSize(w + offsets[4], h + offsets[4])
end

local function layoutInterrupt(fill, irq)
	local art, anchor = CAST_ART[fill.shape] or CAST_ART.circle, fill.anchor
	local _, h = castSize(fill)
	irq.base:SetAtlas(art.interrupt)
	inset(irq.base, anchor, art.baseIn)
	irq.mask:SetAtlas(art.interruptMask, false, nil, nil, CLAMP, CLAMP)
	inset(irq.mask, anchor, -art.maskOut)
	irq.sweep:SetPoint("CENTER", anchor, "CENTER", 0, h)
	irq.drop:SetOffset(0, -(h * 2 + h * 0.5))
end

-- PlaySpellCastAnim / Setup: from the start, or (join) at the cast's progress now.
local function playCast(fill, kind, join)
	local cast = fill.cast or buildCast(fill)
	local channel = kind == CHANNEL
	cast.irq:Hide()
	cast.ring:Hide()
	cast.burst:Stop()
	cast.anim:Stop()
	layoutCast(fill, cast, channel)
	local known, total, elapsed = castTimes(kind ~= CAST)
	local ok = known and pcall(cast.slide.SetDuration, cast.slide, total)
	if ok and join then ok = pcall(cast.anim.Play, cast.anim, false, elapsed) elseif ok then ok = pcall(cast.anim.Play, cast.anim) end
	if not ok then
		fill.kind = nil
		return cast:Hide()
	end
	if fill.cooldown then fill.cooldown:SetSwipeColor(0, 0, 0, 0) end
	fill.kind = kind
	cast:Show()
end

-- StopSpellCastAnim: forced, gone at once; else the fill finishes into the end burst.
function stopCast(fill, force, kind)
	local cast = fill.cast
	if not cast or fill.kind ~= kind then return end

	fill.kind = nil
	if force then return cast:Hide() end
	if not cast.anim:IsPlaying() then return end
	cast.anim:Stop()
	cast.ring:Show()
	cast.burst:Play()
end

-- PlaySpellInterruptedAnim.
local function interrupted(fill)
	local cast = fill.cast or buildCast(fill)
	stopCast(fill, true, fill.kind)
	layoutInterrupt(fill, cast.irq)
	cast.irq:Hide()
	cast.irq:Show()
end

-- ActionBarActionButtonMixin:OnEvent's spellcast branches.
local CAST_EVENTS = {
	UNIT_SPELLCAST_START = function(fill) playCast(fill, CAST) end,
	UNIT_SPELLCAST_STOP = function(fill) stopCast(fill, true, CAST) end,
	UNIT_SPELLCAST_SUCCEEDED = function(fill) stopCast(fill, false, CAST) end,
	UNIT_SPELLCAST_INTERRUPTED = interrupted,
	UNIT_SPELLCAST_CHANNEL_START = function(fill) playCast(fill, CHANNEL) end,
	UNIT_SPELLCAST_CHANNEL_STOP = function(fill) stopCast(fill, false, CHANNEL) end,
	UNIT_SPELLCAST_EMPOWER_START = function(fill) playCast(fill, EMPOWER) end,
	UNIT_SPELLCAST_EMPOWER_STOP = function(fill, complete)
		if secret(complete) then return stopCast(fill, true, EMPOWER) end
		if complete then return stopCast(fill, false, EMPOWER) end
		interrupted(fill)
	end,
}

-- Whether an event about spellID is this icon's.
local function matches(fill, spellID, event)
	if not secret(spellID) then return fill.spell == spellID end
	if CAST_STARTS[event] then return current(fill.spell) end
	return event ~= "UNIT_SPELLCAST_SUCCEEDED" and fill.kind ~= nil
end

local function castEvent(event, spellID, complete)
	if CAST_STARTS[event] then casting = true elseif CAST_ENDS[event] then casting = false end
	for _, fill in ipairs(fills) do
		if fill.spell and fill.parent:IsVisible() and matches(fill, spellID, event) then CAST_EVENTS[event](fill, complete) end
	end
end

-- Our own frames only: an error hides every fill and stops them, with a debug line.
local function castGuarded(fn, ...)
	if castFailed then return end
	local ok, err = pcall(fn, ...)
	if ok then return end

	castFailed = true
	for _, fill in ipairs(fills) do if fill.cast then fill.cast:Hide() end end
	ns.debug("cast fill error: %s", tostring(err))
end

-- UpdateCastingAnimation, only while a cast is in progress (no reads otherwise).
local function refreshCast(fill, join)
	local spell = fill.spellOf()
	if not join and spell == fill.spell then return end

	fill.spell = spell
	local kind = spell and casting and castKind(spell)
	if kind then return playCast(fill, kind, true) end
	if fill.kind then stopCast(fill, true, fill.kind) end
end

local Fill = {}
function Fill:Refresh(join) castGuarded(refreshCast, self, join) end

function SlotView.CastFill(parent, anchor, spellOf, cooldown, swipeAlpha)
	local fill = { parent = parent, anchor = anchor, spellOf = spellOf, cooldown = cooldown, swipeAlpha = swipeAlpha, shape = "circle" }
	for name, fn in pairs(Fill) do fill[name] = fn end
	fills[#fills + 1] = fill
	return fill
end

local castEvents = CreateFrame("Frame")
castEvents:SetScript("OnEvent", function(_, event, _, _, spellID, complete)
	if event == "PLAYER_ENTERING_WORLD" then casting = false return end
	castGuarded(castEvent, event, spellID, complete)
end)
pcall(castEvents.RegisterEvent, castEvents, "PLAYER_ENTERING_WORLD")
for event in pairs(CAST_EVENTS) do pcall(castEvents.RegisterUnitEvent, castEvents, event, "player") end

---------------------------------------------------------------------------------------------------------------------

-- The spell a view's slot casts: a spell action's id; a macro, item or anything else plays nothing.
local function slotSpell(view)
	local slot = view.looked and view.slot
	if not slot then return end
	local actionType, id = GetActionInfo(slot)
	if secret(actionType) or secret(id) or actionType ~= "spell" then return end
	return id
end

local View = {}

function View:SetShape(shape)
	shape = SHAPES[shape] and shape or "circle"
	if self.shape == shape then return end

	self.shape = shape
	restyle(self)
	self:SetPressed(self.pressed, self.byMouse)
	draw(self)
	self.castFill:Refresh(true)
end

function View:SetSlot(slot, fallbackIcon)
	if self.drawn and self.slot == slot and self.fallback == fallbackIcon then return end

	-- Another icon in place of one, without an action: the rest is drawn already. Without an icon a caller draws its own on
	-- these regions, so to and from that all is styled again.
	local iconOnly = self.drawn and self.slot == slot and not self.looked and self.fallback and fallbackIcon
	self.drawn, self.slot, self.fallback = true, slot, fallbackIcon
	if iconOnly then
		self.generation = self.generation + 1
		return self.icon:SetTexture(fallbackIcon)
	end
	restyle(self)
	self:SetPressed(self.pressed, self.byMouse)
	draw(self)
end

function View:SetSpell(spell, waiting, source)
	waiting = spell and waiting or false
	local same = self.spell == spell and self.source == source
	if same and (self.waiting or false) == waiting then return end

	local kind = same and "usable" or "all"
	self.spell, self.waiting, self.source, self.greyed, self.back = spell, waiting, source, nil, nil
	if self.looked then return end
	if spell then return lookSpell(self, kind) end
	self.cooldown:Clear()
	self.icon:SetVertexColor(1, 1, 1)
end

-- The native press (MainActionBarFrame.lua:690-727 PressActionButton, ActionBarButton.lua:421-433 ApplyPressedStyle,
-- ActionBarStyles.lua:140-148): pushed frame art; a pad press also moves the slot down 2 and, only at the collapsed
-- size or smaller (an expanded slot keeps its size), makes it 4 smaller. A mouse click (a tap) shows the pushed frame
-- only: ApplyPressedStyle returns for mouse clicks (:422).
function View:SetPressed(pressed, byMouse)
	local shape, size = SHAPES[self.shape], self:GetWidth()
	local pad = pressed and not byMouse
	local dy, ds = pad and PRESS_DY or 0, pad and size <= shape.collapsed and PRESS_DS or 0
	self.pressed, self.byMouse = pressed, byMouse
	self.body:SetSize(size + ds, size + ds)
	self.body:SetPoint("CENTER", self, "CENTER", 0, dy)
	setAtlas(self.border, pressed and shape.pushed or shape.normal)
	return dy, ds
end

-- The HighlightTexture a CheckButton shows under the mouse; the caller's button tells us.
function View:SetHovered(hovered) self.highlight:SetShown(hovered) end

-- SetupNonBindableSlotBackdrop: only the reserved face slots (Interact, Inspect, Back, Jump) have the black disc.
function View:SetReserved(reserved) self.backdrop:SetShown(reserved) end

-- The stack over the view's level (see the header); only when that level changed. The cooldowns use their parent's
-- level, so they follow the body.
function View:Relevel()
	local base = self:GetFrameLevel()
	if self.levelAt == base then return end

	self.levelAt = base
	self.body:SetFrameLevel(base + 1)
	local cast = self.castFill.cast
	if cast then
		cast:SetFrameLevel(base + 2)
		cast.irq:SetFrameLevel(base + 2)
	end
	self.art:SetFrameLevel(base + 3)
	self.alert:SetFrameLevel(base + 4)
	self.text:SetFrameLevel(base + 5)
	if self.afterBadge then self.afterBadge:SetFrameLevel(base + AFTER_LEVEL) end
end

local function layer(view, drawLayer, subLevel, masked, frame)
	local texture = (frame or view.body):CreateTexture(nil, drawLayer, nil, subLevel)
	if masked then texture:AddMaskTexture(view.mask) end
	return texture
end

function SlotView.New(parent)
	local view = CreateFrame("Frame", nil, parent)
	-- Clicks and hover belong to the caller's button (a secure catcher or touch button) under or over the view.
	view:EnableMouse(false)
	for name, fn in pairs(View) do view[name] = fn end
	local body = CreateFrame("Frame", nil, view)
	view.body = body
	view.mask = body:CreateMaskTexture()
	-- The reserved slot look (MainActionBarFrame.lua SetupNonBindableSlotBackdrop): a black disc under the icon.
	view.backdrop = layer(view, "BACKGROUND", 0, true)
	view.backdrop:SetAllPoints(body)
	view.backdrop:SetColorTexture(0, 0, 0, 1)
	view.backdrop:Hide()
	view.shadow, view.icon, view.flash = layer(view, "BACKGROUND", -1), layer(view, "BACKGROUND", 1, true), layer(view, "ARTWORK", 1, true)
	-- The frame art sits a level over the cast fill, so the fill stays inside the frame's opening (design 2b).
	local art = CreateFrame("Frame", nil, body)
	art:SetAllPoints(body)
	view.art = art
	view.border, view.equipped = layer(view, "OVERLAY", 0, false, art), layer(view, "OVERLAY", 1, false, art)
	view.spellHighlight, view.checked = layer(view, "OVERLAY", 2, false, art), layer(view, "OVERLAY", 3, false, art)
	view.highlight = layer(view, "OVERLAY", 4, false, art)
	view.highlight:SetBlendMode("ADD")
	view.highlight:Hide()
	local spell = view.spellHighlight
	spell:SetBlendMode("ADD")
	spell:SetAlpha(SPELL_HIGHLIGHT_ALPHA)
	spell:Hide()
	spell.pulse = spell:CreateAnimationGroup()
	spell.pulse:SetLooping("REPEAT")
	for order, to in ipairs({ 1, 0 }) do
		local anim = spell.pulse:CreateAnimation("Alpha")
		anim:SetOrder(order)
		anim:SetDuration(SPELL_HIGHLIGHT_HALF)
		anim:SetSmoothing(order == 1 and "OUT" or "IN")
		anim:SetFromAlpha(1 - to)
		anim:SetToAlpha(to)
	end
	-- ActionButtonTemplate.xml's cooldowns, in its order and settings, anchored to the icon.
	local cooldown = CreateFrame("Cooldown", nil, body, "CooldownFrameTemplate")
	cooldown:SetDrawBling(false)
	cooldown:SetDrawEdge(false)
	cooldown:SetSwipeColor(0, 0, 0, SWIPE_ALPHA)
	local loc = CreateFrame("Cooldown", nil, body, "CooldownFrameTemplate")
	loc:SetDrawBling(false)
	loc:SetHideCountdownNumbers(true)
	loc:SetSwipeColor(0.17, 0, 0, 0.64)
	loc:SetEdgeTexture(LOC_EDGE)
	local charge = CreateFrame("Cooldown", nil, body, "CooldownFrameTemplate")
	charge:SetDrawSwipe(false)
	charge:SetHideCountdownNumbers(true)
	for frame, d in pairs({ [cooldown] = 3, [loc] = 3, [charge] = 2 }) do
		frame:SetPoint("TOPLEFT", view.icon, "TOPLEFT", d, -d)
		frame:SetPoint("BOTTOMRIGHT", view.icon, "BOTTOMRIGHT", -d, d)
		if frame.SetUsingParentLevel then frame:SetUsingParentLevel(true) end
	end
	local text = CreateFrame("Frame", nil, body)
	text:SetAllPoints(body)
	local count = text:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	count:SetJustifyH("RIGHT")
	count:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -5, 5)
	local range = text:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmallGray")
	range:SetText(RANGE_INDICATOR)
	range:SetSize(32, 10)
	range:SetPoint("CENTER", body, "CENTER", 10, 10)
	range:Hide()
	view.cooldown, view.loc, view.charge, view.text, view.count, view.range = cooldown, loc, charge, text, count, range
	view.alert = CreateFrame("Frame", nil, body, "ActionButtonSpellAlertTemplate")
	view.alert:Hide()
	view.castFill = SlotView.CastFill(body, body, function() return slotSpell(view) end, cooldown, SWIPE_ALPHA)
	-- A view that shows again looks again, like the native slot's OnShow Update; hidden, it stops its range check.
	view:SetScript("OnShow", function()
		view:Relevel()
		if view.drawn then draw(view) end
		view.castFill:Refresh(true)
	end)
	view:SetScript("OnHide", syncRange)
	view:SetScript("OnSizeChanged", function() view:SetPressed(view.pressed, view.byMouse) end)
	views[#views + 1] = view
	view:SetShape("circle")
	view:Relevel()
	return view
end

-- An event refreshes that kind on every shown view at once, as the native slot's OnEvent does (hidden views look
-- again when shown). Range events only reach views showing that slot, a spell's own events only views without an action.
local function refresh(kind, slot, spellOnly)
	for _, view in ipairs(views) do
		if (view.slot or view.spell) and view:IsVisible() and (not slot or view.rangeSlot == slot) then
			if view.spell and not view.looked and kind ~= "all" then
				lookSpell(view, kind)
			elseif kind == "all" then
				draw(view)
			elseif view.looked and not spellOnly then
				LOOK[kind](view, view.slot)
			end
		end
	end
end

-- The flash blinks while a shown view flashes; the driver stops when none does.
local function tick()
	local blinking
	for _, view in ipairs(views) do
		if view.flashing and view:IsVisible() then
			blink(view)
			blinking = true
		end
	end
	if not blinking then driver:Hide() end
end

-- Our own frames only, so an error puts nothing back: the views keep their last look and stop refreshing.
local function guarded(fn, ...)
	local ok, err = pcall(fn, ...)
	if ok then return end

	failed = true
	driver:Hide()
	ns.log("slot look stopped after an error (/reload to retry)")
	ns.debug("slot view error: %s", tostring(err))
end

driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function() guarded(tick) end)

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, arg1, inRange, checksRange)
	if failed then return end
	if event == "ACTION_RANGE_CHECK_UPDATE" then
		if not rangeOn[arg1] then return end
		rangeOf[arg1] = { inRange = inRange, checks = checksRange }
		return guarded(refresh, "range", arg1)
	end
	if (event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE") and arg1 ~= "player" then return end
	if event == "COMPANION_UPDATE" and arg1 ~= "MOUNT" then return end

	local kind = LOOK_EVENTS[event]
	if kind then return guarded(refresh, kind) end
	if SPELL_EVENTS[event] then guarded(refresh, SPELL_EVENTS[event], nil, true) end
end)
pcall(events.RegisterEvent, events, "ACTION_RANGE_CHECK_UPDATE")
for _, list in ipairs({ LOOK_EVENTS, SPELL_EVENTS }) do
	for event in pairs(list) do pcall(events.RegisterEvent, events, event) end
end
-- The spellbook and talents refresh the on-bar marks through the first, the crossbar clears them through the second
-- (PageUnit ClearSpellMappingHighlights); post-hooks read them, writing nothing back.
local function marksChanged() if not failed then guarded(refresh, "mark") end end
for _, name in ipairs({ "ActionBarController_UpdateAllSpellHighlights", "ClearOnBarHighlightMarks" }) do
	if _G[name] then hooksecurefunc(name, marksChanged) end
end

---------------------------------------------------------------------------------------------------------------------
-- /fct slotprobe (debug, read only): every region and child frame of one native crossbar slot per shape and of our
-- mirror on a slot beside it (else the active bar's first slot of that shape alone), plus the real size of every atlas
-- the slot uses, for design/native-slot.md 6. Only getters are called, each in a pcall; secret values print "secret".
-- The lines go to chat and the debug log (turned on, as selftest does).

local PROBE_NATIVE = {
	"icon", "IconMask", "CircleMask", "SquareMask", "CircleShadow", "SquareShadow", "CircleShadowFocus", "SquareShadowFocus", "SlotBackground",
	"SlotArt", "SpecialActionIcon", "Flash", "NormalTexture", "PushedTexture", "HighlightTexture", "CheckedTexture", "Border", "NewActionTexture",
	"SpellHighlightTexture", "PermaboundOverlay", "LevelLinkLockIcon", "CircleGlowFocus", "SquareGlowFocus", "RangeIndicator", "Name",
}
local PROBE_NATIVE_FRAMES = {
	"cooldown", "lossOfControlCooldown", "chargeCooldown", "TextOverlayContainer", "SpellCastAnimFrame", "InterruptDisplay",
	"TargetReticleAnimFrame", "AutoCastOverlay", "SpellActivationAlert",
}
local PROBE_OURS = { "shadow", "backdrop", "icon", "flash", "border", "equipped", "spellHighlight", "checked", "highlight", "count", "range" }
local PROBE_OURS_FRAMES = { "body", "cooldown", "loc", "charge", "art", "alert", "text" }
local PROBE_ATLASES = {
	"CircleMask", "SquareMask", "UI-HUD-ActionBar-IconFrame-Mask", FLASH_ATLAS, "gamepad-actionbar-focus-bg-circ", "gamepad-actionbar-focus-bg-square",
	"gamepad-actionbar-fx-circglw", "gamepad-actionbar-fx-squareglw", "gamepad-actionbar-circleslot-permabound",
	"gamepad-actionbar-squareslot-generic-dpadup-normal", "gamepad-actionbar-circleslot-xbox-a-normal",
}

local function show(...)
	local out = {}
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if secret(value) then out[i] = "secret"
		elseif type(value) == "number" then out[i] = tostring(math.floor(value * 100 + 0.5) / 100)
		elseif type(value) == "table" then out[i] = value.GetDebugName and value:GetDebugName() or "table"
		else out[i] = tostring(value) end
	end
	return table.concat(out, ",")
end

local function done(ok, ...)
	if not ok then return "err" end
	return show(...)
end

local function read(object, method, ...)
	local fn = object[method]
	if type(fn) ~= "function" then return "n/a" end
	return done(pcall(fn, object, ...))
end

local function points(object)
	local count = tonumber(read(object, "GetNumPoints")) or 0
	local out = {}
	for i = 1, count do out[i] = "[" .. read(object, "GetPoint", i) .. "]" end
	return table.concat(out, " ")
end

local function probeRegion(add, who, key, region)
	if not region then return add("%s.%s none", who, key) end
	add("%s.%s layer %s shown %s atlas %s file %s size %s alpha %s color %s blend %s desat %s masks %s text %s font %s points %s", who, key,
		read(region, "GetDrawLayer"), read(region, "IsShown"), read(region, "GetAtlas"), read(region, "GetTexture"), read(region, "GetSize"),
		read(region, "GetAlpha"), read(region, "GetVertexColor"), read(region, "GetBlendMode"), read(region, "IsDesaturated"),
		read(region, "GetNumMaskTextures"), read(region, "GetText"), read(region, "GetFont"), points(region))
end

local function probeFrame(add, who, key, frame)
	if not frame then return add("%s.%s none", who, key) end
	add("%s.%s frame level %s strata %s shown %s size %s scale %s effective %s alpha %s points %s", who, key, read(frame, "GetFrameLevel"),
		read(frame, "GetFrameStrata"), read(frame, "IsShown"), read(frame, "GetSize"), read(frame, "GetScale"), read(frame, "GetEffectiveScale"),
		read(frame, "GetAlpha"), points(frame))
end

local function probeNative(add, button)
	local who = read(button, "GetDebugName")
	add("native %s state %s checked %s action %s", who, read(button, "GetButtonState"), read(button, "GetChecked"), show(button.action))
	probeFrame(add, "native", "button", button)
	for _, key in ipairs(PROBE_NATIVE) do probeRegion(add, "native", key, button[key]) end
	for _, key in ipairs(PROBE_NATIVE_FRAMES) do probeFrame(add, "native", key, button[key]) end
end

local function probeMirror(add, view)
	add("mirror over %s shape %s slot %s looked %s", read(view.target, "GetDebugName"), view.shape, show(view.slot), show(view.looked))
	probeFrame(add, "mirror", "view", view)
	for _, key in ipairs(PROBE_OURS) do probeRegion(add, "mirror", key, view[key]) end
	for _, key in ipairs(PROBE_OURS_FRAMES) do probeFrame(add, "mirror", key, view[key]) end
	local cast = view.castFill.cast
	probeFrame(add, "mirror", "cast", cast)
end

local function isSquare(button)
	local mask = button.SquareMask
	local shown = mask and mask:IsShown()
	return not secret(shown) and shown == true
end

-- The shape's mirror if one shows, and a native slot of that shape it doesn't cover (its group first, else the active bar).
local function probeTargets(shape)
	local mirror, covered = nil, {}
	for _, view in ipairs(views) do
		if view.target and view:IsVisible() then
			covered[view.target] = true
			if not mirror and view.shape == shape then mirror = view end
		end
	end
	local unit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
	local bar = unit and unit.activeBar
	local groups = { mirror and mirror.target:GetParent() or false, bar and bar.Left or false, bar and bar.Right or false }
	for _, group in ipairs(groups) do
		for i = 1, group and 4 or 0 do
			local button = group["ActionButton" .. i]
			if button and not covered[button] and isSquare(button) == (shape == "square") then return button, mirror end
		end
	end
	return nil, mirror
end

local function inspect()
	local lines = 0
	local function add(fmt, ...)
		local line = string.format(fmt, ...)
		lines = lines + 1
		ns.log("slotprobe: " .. line)
		ns.debug("slotprobe %s", line)
	end
	add("build %s, Gamepad UI %s", show(select(2, GetBuildInfo())), show(ns.Active and ns.Active()))
	for _, shape in ipairs({ "square", "circle" }) do
		local native, mirror = probeTargets(shape)
		add("--- %s", shape)
		if native then probeNative(add, native) else add("no native %s slot found", shape) end
		if mirror then probeMirror(add, mirror) else add("no %s mirror shown", shape) end
	end
	local atlases, seen = {}, {}
	for _, list in ipairs({ PROBE_ATLASES, SHAPES.circle, SHAPES.square, CAST_ART.circle, CAST_ART.square, CAST_FILL, CAST_DONE }) do
		for _, atlas in pairs(list) do
			if type(atlas) == "string" and not atlas:find("\\", 1, true) and not seen[atlas] then
				seen[atlas] = true
				atlases[#atlases + 1] = atlas
			end
		end
	end
	table.sort(atlases)
	for _, atlas in ipairs(atlases) do
		local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
		add("atlas %s %s", atlas, info and show(info.width, info.height) or "missing")
	end
	return lines
end

function ns.commands.slotprobe()
	ns.db.options.debug = true
	local ok, result = pcall(inspect)
	if not ok then return ns.log("slotprobe stopped: " .. tostring(result)) end
	ns.log(string.format("slotprobe: %d lines, also in the debug log (ForeverControllerTweaksDB.debugLog after /reload; /fct debug off to stop)", result))
end
