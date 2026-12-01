-- Stubbed WoW check of the native cast fill on our icons: lua tests/castfill_spec.lua
-- SlotView.CastFill on SlotView views (the crossbar mirrors and touch buttons are SlotViews): which icon plays on the
-- player's spellcast events, the cast / channel / empower art at the gamepad slot's sizes, the end burst, the
-- interrupt, joining a cast in progress, macros and items never playing, and secret payloads and times never reaching
-- a comparison or arithmetic. The ring slots' and healer places' spells are checked in rings_spec.lua.
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."

local fails = 0
local function check(cond, msg)
	if not cond then
		fails = fails + 1
		print("FAIL " .. msg)
	end
end

-- Secret values: issecretvalue knows them, and arithmetic, ordering, concatenation or length on one fails the spec.
local secrets = setmetatable({}, { __mode = "k" })
local touched = 0
local trap = function() touched = touched + 1 error("secret value used") end
local SECRET_MT = { __add = trap, __sub = trap, __mul = trap, __div = trap, __unm = trap, __lt = trap, __le = trap, __concat = trap, __len = trap, __eq = trap }
local function secret(name)
	local value = setmetatable({ name = name }, SECRET_MT)
	secrets[value] = true
	return value
end
function issecretvalue(value) return secrets[value] == true end

-- A recording mock: unknown methods (capitalised) store their last arguments in o.set[name].
local created = {}
local Mock = {}
Mock.__index = function(self, k)
	local fn = rawget(Mock, k)
	if fn or not tostring(k):match("^%u") then return fn end
	return function(o, ...) o.set[k] = { ... } end
end
local function mock(fields)
	local o = fields or {}
	o.shown, o.points, o.set, o.scripts = o.shown ~= false, {}, {}, {}
	return setmetatable(o, Mock)
end
function Mock:SetShown(v)
	local was = self.shown
	self.shown = not not v
	local script = self.scripts[self.shown and "OnShow" or "OnHide"]
	if was ~= self.shown and script then script(self) end
end
function Mock:Show() self:SetShown(true) end
function Mock:Hide() self:SetShown(false) end
function Mock:IsShown() return self.shown end
function Mock:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Mock:GetFrameLevel() return 3 end
function Mock:SetSize(w, h) self.w, self.h = w, h end
function Mock:GetSize() return self.w or 0, self.h or 0 end
function Mock:GetWidth() return self.w or 0 end
function Mock:GetHeight() return self.h or 0 end
function Mock:SetScript(name, fn) self.scripts[name] = fn end
function Mock:ClearAllPoints() self.points = {} end
function Mock:SetAllPoints(rel) self.points = { all = rel or self.parent } end
function Mock:SetPoint(point, rel, relPoint, x, y) self.points[point] = { rel, relPoint, x or 0, y or 0 } end
function Mock:SetAtlas(a) self.atlas = a end
function Mock:SetTexture(f) self.file = f end
function Mock:SetText(t) self.text = t end
function Mock:SetSwipeColor(r, g, b, a) self.swipeAlpha = a end
function Mock:CreateTexture(_, layer) return mock({ parent = self, layer = layer }) end
Mock.CreateMaskTexture, Mock.CreateFontString = Mock.CreateTexture, Mock.CreateTexture
function Mock:CreateAnimationGroup() return mock({ parent = self, anims = {}, playing = false }) end
function Mock:CreateAnimation(kind)
	local anim = mock({ kind = kind })
	self.anims[#self.anims + 1] = anim
	return anim
end
function Mock:SetTarget(t) self.target = t end
function Mock:SetDuration(d)
	if secrets[d] and not durationTakesSecrets then error("secret duration refused") end
	self.duration = d
end
function Mock:SetOffset(x, y) self.offset = { x, y } end
function Mock:Play(reverse, offset)
	self.playing, self.offset = true, offset
	self.plays = (self.plays or 0) + 1
end
function Mock:Stop() self.playing = false end
function Mock:IsPlaying() return self.playing end
-- An animation group running to its end.
local function finish(group)
	group.playing = false
	group.scripts.OnFinished(group)
end

UIParent = mock({ name = "UIParent" })
function CreateFrame(_, _, parent, template)
	local f = mock({ parent = parent, template = template })
	if template == "ActionButtonSpellAlertTemplate" then f.ProcStartAnim = mock() end
	created[#created + 1] = f
	return f
end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
RANGE_INDICATOR, ATTACK_BUTTON_FLASH_TIME = "*", 0.4
RED_FONT_COLOR, ACTIONBAR_HOTKEY_FONT_COLOR = { GetRGB = function() return 1, 0, 0 end }, { GetRGB = function() return 1, 1, 1 end }
local clock = 100
function GetTime() return clock end
function GetCVarBool() return true end
durationTakesSecrets = false

-- Slots: 5 Shadow Bolt (686), 6 Fireball (133), 7 a macro and 8 an item both showing 686.
local actions = {
	[5] = { type = "spell", id = 686 }, [6] = { type = "spell", id = 133 }, [7] = { type = "macro", id = 686 }, [8] = { type = "item", id = 686 },
}
C_ActionBar = {
	HasAction = function(s) return actions[s] ~= nil end,
	GetActionTexture = function() return 1 end,
	GetActionCooldownDuration = function() end, GetActionLossOfControlCooldownDuration = function() end, GetActionChargeDuration = function() end,
	IsCurrentAction = function() return false end, IsAutoRepeatAction = function() return false end, IsAutoCastPetAction = function() return false end,
	IsUsableAction = function() return true end, GetActionDisplayCount = function() return "" end, IsAttackAction = function() return false end,
	IsEquippedAction = function() return false end, EnableActionRangeCheck = function() end,
}
function GetActionInfo(s) local a = actions[s] if a then return a.type, a.id end end
C_SpellActivationOverlay = { IsSpellOverlayed = function() return false end }
C_Texture = { GetAtlasInfo = function(atlas) return { width = #atlas, height = #atlas } end }

-- The player's cast now: kind "cast" | "channel" | nil, its spell, start and end (ms), empowered.
local now = {}
function UnitCastingInfo()
	if now.kind ~= "cast" then return end
	return "Name", "", 1, now.startMs, now.endMs, false, "guid", false, now.spell
end
function UnitChannelInfo()
	if now.kind ~= "channel" then return end
	return "Name", "", 1, now.startMs, now.endMs, false, false, now.spell, now.empowered
end
local currentSpell
C_Spell = { IsCurrentSpell = function(id) return id == currentSpell end }

local lines = {}
local ns = { commands = {}, log = function(m) lines[#lines + 1] = m end, debug = function(...) lines[#lines + 1] = string.format(...) end }
assert(loadfile(dir .. "/SlotView.lua"))("ForeverControllerTweaks", ns)
local castEvents
for _, f in ipairs(created) do
	if f.set.RegisterUnitEvent and not castEvents then castEvents = f end
end
check(castEvents ~= nil, "the spellcast events registered for the player")
local function fire(event, spellID, complete) castEvents.scripts.OnEvent(castEvents, event, "player", "guid", spellID, complete) end

local function newView(slot, size, shape)
	local view = ns.SlotView.New(UIParent)
	view:SetSize(size, size)
	view:SetShape(shape or "circle")
	view:SetPressed(false)
	view:SetSlot(slot, 1)
	return view
end
local mirror, touch, other = newView(5, 30), newView(5, 40, "square"), newView(6, 30)
local macro, item = newView(7, 30), newView(8, 30)
local function cast(view) return view.castFill.cast end
local function playing(view) local c = cast(view) return c and c.shown and c.anim.playing end

-- A cast of 686: both 686 icons fill over the event's duration; the Fireball, the macro and the item stay still.
now = { kind = "cast", spell = 686, startMs = 100000, endMs = 102500 }
fire("UNIT_SPELLCAST_START", 686)
check(playing(mirror) and playing(touch), "START 686: the mirror and the touch button play")
check(not cast(other) and not cast(macro) and not cast(item), "START 686: another spell, a macro and an item stay still (nothing made)")
local c = cast(mirror)
check(c.slide.duration == 2.5 and c.anim.offset == nil and c.slide.target == c.bar, "cast: the fill slides over the cast's 2.5s from the start")
check(c.glow.atlas == "gamepad-actionbar-circleslot-casting" and c.bar.atlas == "gamepad-hud-actionbar-cast-fill" and c.mask.atlas == "CircleMask", "cast: circle slot art")
check(c.glow.w == 24 and c.bar.w == 24 and c.mask.w == 24 and c.ringMask.w == 32, "cast: collapsed circle 30, castingAnimData offsets -6 -6 -6 +2")
check(c.bar.points.CENTER[3] == -30 and c.slide.offset[1] == 30, "cast: the fill starts one width left and slides right")
check(mirror.cooldown.swipeAlpha == 0, "cast: the cooldown swipe hidden while casting")
local t = cast(touch)
check(t.glow.atlas == "gamepad-actionbar-squareslot-casting" and t.mask.atlas == "UI-HUD-ActionBar-IconFrame-Mask" and t.ringMask.atlas == "gamepad-actionbar-squareslot-castend-mask", "cast: square slot art")
check(t.glow.w == 34 and t.bar.w == 34 and t.mask.w == 50 and t.ringMask.w == 57, "cast: expanded square 40, castingAnimData offsets -6 -6 +10 +17")
check(c.ring.atlas == "gamepad-hud-actionbar-casting-complete-glow" and c.ring.w == #"UI-HUD-ActionBar-Casting-Complete-Glow", "cast: the burst ring at the template's glow size")

-- Success: the fill ends into the end burst; the burst's end hides it and gives the swipe back.
fire("UNIT_SPELLCAST_SUCCEEDED", 686)
check(not c.anim.playing and c.ring.shown and c.burst.playing and mirror.castFill.kind == nil, "SUCCEEDED: the end burst")
fire("UNIT_SPELLCAST_STOP", 686)
check(c.shown and c.burst.playing, "STOP after SUCCEEDED: the burst carries on")
finish(c.burst)
check(not c.shown and mirror.cooldown.swipeAlpha == 0.64, "burst done: hidden, the swipe back")
finish(t.anim)
check(t.ring.shown and t.burst.playing, "a fill that runs out plays the burst itself")
finish(t.burst)

-- Channel: the channel art, filling from the right; its stop ends into the burst.
now = { kind = "channel", spell = 686, startMs = 100000, endMs = 104000 }
fire("UNIT_SPELLCAST_CHANNEL_START", 686)
check(playing(mirror) and c.glow.atlas == "gamepad-actionbar-circleslot-channel" and c.bar.atlas == "gamepad-hud-actionbar-channel-fill", "CHANNEL_START: the channel art")
check(c.bar.points.CENTER[3] == 30 and c.slide.offset[1] == -30 and c.slide.duration == 4 and c.ring.atlas == "gamepad-hud-actionbar-channel-complete-glow", "channel: from the right over 4s, the channel burst")
fire("UNIT_SPELLCAST_STOP", 686)
check(playing(mirror), "a cast's STOP leaves a channel")
fire("UNIT_SPELLCAST_CHANNEL_STOP", 686)
check(c.burst.playing and not c.anim.playing, "CHANNEL_STOP: the burst")
finish(c.burst)

-- Empower: the cast art; let go complete, the burst; cut short, the interrupt.
now = { kind = "channel", spell = 686, startMs = 100000, endMs = 103000, empowered = true }
fire("UNIT_SPELLCAST_EMPOWER_START", 686)
check(playing(mirror) and c.glow.atlas == "gamepad-actionbar-circleslot-casting" and c.slide.duration == 3 and c.bar.points.CENTER[3] == -30, "EMPOWER_START: the cast art from the left over the empower")
fire("UNIT_SPELLCAST_EMPOWER_STOP", 686, true)
check(c.burst.playing, "EMPOWER_STOP complete: the burst")
finish(c.burst)
fire("UNIT_SPELLCAST_EMPOWER_START", 686)
fire("UNIT_SPELLCAST_EMPOWER_STOP", 686, false)
check(not c.shown and c.irq.shown and c.irq.anim.playing and not c.burst.playing, "EMPOWER_STOP cut short: the interrupt, no burst")
c.irq:Hide()

-- Interrupted: gone at once, the interrupt art (fades after 1s, the sweep drops), no burst.
now = { kind = "cast", spell = 686, startMs = 100000, endMs = 102000 }
fire("UNIT_SPELLCAST_START", 686)
fire("UNIT_SPELLCAST_INTERRUPTED", 686)
local irq = c.irq
check(not c.shown and not c.burst.playing and irq.shown and irq.anim.playing, "INTERRUPTED: the fill gone, the interrupt shown, no burst")
check(irq.base.atlas == "gamepad-actionbar-circleslot-interrupt" and irq.mask.atlas == "gamepad-actionbar-circleslot-interrupt-mask" and irq.sweep.atlas == "gamepad-actionbar-interrupt-overlayglow", "interrupt: the circle slot's art")
check(irq.base.points.TOPLEFT[3] == 3 and irq.mask.points.TOPLEFT[3] == -3 and irq.sweep.points.CENTER[4] == 30 and irq.drop.offset[2] == -75, "interrupt: base in 3, mask out 3, the sweep from a height above down 2.5 heights")
finish(irq.anim)
check(not irq.shown, "interrupt: hidden when its animation ends")
fire("UNIT_SPELLCAST_STOP", 686)

-- An icon that shows mid-cast joins at the cast's progress; hidden icons take no events.
now = { kind = "cast", spell = 686, startMs = 99000, endMs = 103000 }
mirror:Hide()
fire("UNIT_SPELLCAST_START", 686)
check(not c.shown, "hidden: no fill")
clock = 101
mirror:Show()
check(playing(mirror) and c.slide.duration == 4 and c.anim.offset == 2, "shown mid-cast: joins 2s into the 4s cast")
fire("UNIT_SPELLCAST_STOP", 686)
check(not c.shown, "STOP: gone at once")
-- A page flip (the slot now Fireball) mid-cast stops; back to 686 joins again.
fire("UNIT_SPELLCAST_START", 686)
actions[5] = { type = "spell", id = 133 }
mirror.drawn = nil
mirror:SetSlot(5, 1)
check(not c.shown, "the slot's spell changes mid-cast: stopped")
actions[5] = { type = "spell", id = 686 }
mirror.drawn = nil
mirror:SetSlot(5, 1)
check(playing(mirror) and c.anim.offset == 2, "back to the casting spell: joins at the progress")
fire("UNIT_SPELLCAST_STOP", 686)

-- Secrets: a secret spellID starts only the icon whose spell is current; a secret stop reaches the icon playing; a
-- secret success, none. Secret times go to the animation untouched, or leave it still when it refuses them.
local id = secret("spellID")
currentSpell = 686
now = { kind = "cast", spell = id, startMs = secret("start"), endMs = secret("end") }
local total, elapsed = secret("total"), secret("elapsed")
function UnitCastingDuration() return { GetTotalDuration = function() return total end, GetElapsedDuration = function() return elapsed end } end
fire("UNIT_SPELLCAST_START", id)
check(not c.shown and not cast(other) and touched == 0, "secret times refused by the animation: still, nothing touched")
durationTakesSecrets = true
fire("UNIT_SPELLCAST_START", id)
check(playing(mirror) and c.slide.duration == total and not cast(other), "secret spellID: the current spell's icon plays the duration object's length; another stays still")
fire("UNIT_SPELLCAST_SUCCEEDED", id)
check(playing(mirror) and not c.burst.playing, "secret SUCCEEDED: no burst")
fire("UNIT_SPELLCAST_STOP", id)
check(not c.shown, "secret STOP: the playing icon stops")
mirror:Hide()
fire("UNIT_SPELLCAST_START", id)
mirror:Show()
check(playing(mirror) and c.anim.offset == elapsed, "secret cast info: an icon shown mid-cast joins at the duration object's elapsed")
fire("UNIT_SPELLCAST_INTERRUPTED", id)
check(not c.shown and c.irq.shown, "secret INTERRUPTED: the playing icon shows the interrupt")
c.irq:Hide()
fire("UNIT_SPELLCAST_STOP", id)
now = { kind = "channel", spell = id, startMs = secret("start"), endMs = secret("end"), empowered = secret("empowered") }
function UnitChannelDuration() return { GetTotalDuration = function() return total end, GetElapsedDuration = function() return elapsed end } end
fire("UNIT_SPELLCAST_EMPOWER_START", id)
fire("UNIT_SPELLCAST_EMPOWER_STOP", id, secret("complete"))
check(not c.shown and not c.irq.shown and not c.burst.playing, "secret EMPOWER_STOP result: stopped plainly, no burst or interrupt")
mirror:Hide()
fire("UNIT_SPELLCAST_EMPOWER_START", id)
mirror:Show()
check(not c.shown, "secret empowered flag: a mid-cast join stays still")
fire("UNIT_SPELLCAST_EMPOWER_STOP", id, true)
currentSpell = secret("isCurrent")
fire("UNIT_SPELLCAST_START", id)
check(not c.shown, "a secret IsCurrentSpell answer counts as no")
check(touched == 0, "no secret ever compared, ordered, added or joined")
check(not cast(macro) and not cast(item) and not cast(other), "the macro, the item and Fireball never played")
check(#lines == 0, "no errors (" .. tostring(lines[1]) .. ")")

print(fails == 0 and "castfill_spec: all checks passed" or ("castfill_spec: " .. fails .. " FAILED"))
os.exit(fails == 0 and 0 or 1)
