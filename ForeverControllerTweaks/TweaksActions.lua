-- Forever Controller Tweaks picker actions with buttons of their own (Actions.lua lists them; the plain-text ones,
-- Cancel, Ready check and Pull countdown, are only macro text there):
--   Look behind (hold)  the camera turns round while held (FlipCameraYaw, as the game's own flip binding does) and
--                       back on the release. A lost release (a window took the pad) is made good by the next press,
--                       and combat start turns it back. A tap from a touch button or ring is a toggle.
--   Track nearest quest the nearest quest by distance; again for the next nearest (C_SuperTrack).
--   Mark next           the next raid mark in kill order (skull, cross, square, moon, triangle, diamond, circle, star)
--                       on the target, then a press that clears it: a secure raidtarget button whose marker a secure
--                       snippet steps, so it works in combat too; back to skull after combat and when the group changes.
--   Best healing potion, Best mana potion, Best grenade, Best bandage
--                       a secure item button holding the best of that kind in the bags (Gear.Best's one pass, see
--                       Gear.Dirty), written out of combat on bag changes and when an item the game hadn't loaded
--                       arrives. A press with none says so in chat, out of combat. A bandage goes on a friendly
--                       target, else on yourself (an attribute driver, so in combat too).
--   Minimap zoom        our secure button clicks the minimap's own zoom-in button, then zoom-out once fully in, and
--                       back. Blizzard's button does the zooming; nothing of the minimap is written here.
--   Zoom in, Zoom out   the camera one step on the press (CameraZoomIn/Out); held, it keeps moving (MoveViewIn/
--                       OutStart) until the release, a fight starting, the world unloading or a window taking the pad
--                       (a lost release). A tap from a touch button or ring is one step.
--   Camera zoom (Tweaks) the tab's minus and plus move the camera now; nothing is saved.
local _, ns = ...
local Tweaks = ns.Tweaks
local Gear = Tweaks.Gear
local call, secret = Tweaks.Call, Tweaks.Secret

local T = {
	TRACKING = "Tracking: %s", NO_QUEST = "Track nearest quest: no quest with a place on the map.",
	NO_HEAL = "Best healing potion: no healing potion in your bags for your level.",
	NO_MANA = "Best mana potion: no mana potion in your bags for your level.",
	NO_GRENADE = "Best grenade: no grenade in your bags for your level.",
	NO_BANDAGE = "Best bandage: no bandage in your bags for your level.",
}
Tweaks.ActionsT = T

---------------------------------------------------------------------------------------------------------------------
-- Look behind.

local look = CreateFrame("Button", "ForeverControllerTweaksLookBehind", UIParent)
look:RegisterForClicks("AnyUp", "AnyDown")
local behind, spent

local function turn()
	if FlipCameraYaw then FlipCameraYaw(180) end
	behind = not behind
end

look:SetScript("OnClick", function(_, button, down)
	if button == "RightButton" then return turn() end
	if down then
		-- Still behind: the last release never came. This press only turns back, and its own release does nothing.
		spent = behind
		return turn()
	end
	if spent then spent = false return end
	if behind then turn() end
end)

ns.On("PLAYER_REGEN_DISABLED", function()
	if behind then turn() end
	spent = false
end)

---------------------------------------------------------------------------------------------------------------------
-- Track nearest quest.

local function nearest()
	local Q, list = C_QuestLog, {}
	if not Q then return list end
	for i = 1, call(Q.GetNumQuestLogEntries) or 0 do
		local info = call(Q.GetInfo, i)
		local distance = info and not info.isHeader and info.questID and call(Q.GetDistanceSqToQuest, info.questID)
		if distance and not secret(distance) then list[#list + 1] = { id = info.questID, title = info.title, distance = distance } end
	end
	table.sort(list, function(a, b) return a.distance < b.distance end)
	return list
end

function Tweaks.TrackNearest()
	local list = nearest()
	if not (list[1] and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then return ns.log(T.NO_QUEST) end
	local current, pick = call(C_SuperTrack.GetSuperTrackedQuestID), list[1]
	for i, quest in ipairs(list) do
		if quest.id == current then pick = list[i % #list + 1] end
	end
	C_SuperTrack.SetSuperTrackedQuestID(pick.id)
	ns.log(T.TRACKING:format(Tweaks.Name(pick.title)))
end

local track = CreateFrame("Button", "ForeverControllerTweaksTrackQuest", UIParent)
track:SetScript("OnClick", function() Tweaks.TrackNearest() end)

---------------------------------------------------------------------------------------------------------------------
-- Mark next: the snippet steps the mark on each release (the action's /click) before the button sets it. Skull down
-- to star, then marker 0, which the "set" action turns into SetRaidTarget(unit, 0): the mark is cleared.

local MARK_SNIPPET = [[
	if down then return end
	local i = self:GetAttribute("fct-next") or 1
	self:SetAttribute("marker", (9 - i) % 9)
	self:SetAttribute("fct-next", i % 9 + 1)
]]
local markHeader = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
local mark = Gear.SecureButton("ForeverControllerTweaksMarkNext")
mark:SetAttribute("type", "raidtarget")
mark:SetAttribute("action", "set")
mark:SetAttribute("unit", "target")
mark:SetAttribute("fct-next", 1)
mark:SetAttribute("marker", 8)
markHeader:WrapScript(mark, "OnClick", MARK_SNIPPET)

local function markFromSkull() if not InCombatLockdown() then mark:SetAttribute("fct-next", 1) end end
ns.On("PLAYER_REGEN_ENABLED", markFromSkull)
ns.On("GROUP_ROSTER_UPDATE", markFromSkull)

---------------------------------------------------------------------------------------------------------------------
-- Potions and grenades (in combat too: that is what they are for).
-- ponytail: told apart by English item and spell names ("Heal", "Mana", "Grenade"...); on another client language
-- nothing is found and the press says so.

local ITEM_CLASS, SUBCLASS = Enum and Enum.ItemClass or {}, Enum and Enum.ItemConsumableSubclass or {}
local CONSUMABLE, TRADE_GOODS = ITEM_CLASS.Consumable or 0, ITEM_CLASS.Tradegoods or 7
local POTION, BANDAGE = SUBCLASS.Potion or 1, SUBCLASS.Bandage or 7
-- Where explosives are filed: the consumables' "Explosives and Devices" (Generic 0) and Device (14), and the old
-- trade goods' Explosives (2). A grenade also has a use spell, which the reagents that share a name lack.
local EXPLOSIVE = { [CONSUMABLE] = { [SUBCLASS.Generic or 0] = true, [SUBCLASS.Device or 14] = true }, [TRADE_GOODS] = { [2] = true } }

-- A potion filed under another consumable subclass still counts when "Potion" is in its name (bandages and
-- Healthstones never are).
local function potionOf(word)
	return function(item)
		local name, spell = item.name, item.spell
		if item.classID ~= CONSUMABLE or item.subClassID ~= POTION and not name:find("Potion") then return false end
		return (spell:find(word) or name:find(word)) ~= nil
	end
end
function Tweaks.Explosive(item)
	local filed = EXPLOSIVE[item.classID]
	if not (filed and filed[item.subClassID] and item.spell ~= "") then return false end
	for _, word in ipairs({ "Grenade", "Bomb", "Dynamite", "Explosive" }) do
		if item.name:find(word) then return true end
	end
	return false
end
local function bandage(item) return item.classID == CONSUMABLE and item.subClassID == BANDAGE end
local KINDS = { heal = potionOf("Heal"), mana = potionOf("Mana"), grenade = Tweaks.Explosive, bandage = bandage }
for kind, fits in pairs(KINDS) do Gear.KINDS[kind] = fits end
local items = {
	heal = Gear.SecureButton("ForeverControllerTweaksHealPotion"),
	mana = Gear.SecureButton("ForeverControllerTweaksManaPotion"),
	grenade = Gear.SecureButton("ForeverControllerTweaksGrenade"),
	bandage = Gear.SecureButton("ForeverControllerTweaksBandage"),
}
Tweaks.ItemButtons = items
RegisterAttributeDriver(items.bandage, "unit", "[help]target;player")
local NONE = { heal = T.NO_HEAL, mana = T.NO_MANA, grenade = T.NO_GRENADE, bandage = T.NO_BANDAGE }
for kind, button in pairs(items) do
	button:SetScript("PreClick", function(self, _, down)
		Gear.ScanSkipped()
		if not down and (self.item or "") == "" and not InCombatLockdown() then ns.log(NONE[kind]) end
	end)
end

function Tweaks.RefreshItems(best)
	for kind, button in pairs(items) do Gear.SetItem(button, best[kind] and best[kind].id) end
end
Gear.ON_BEST[#Gear.ON_BEST + 1] = function(best) Tweaks.RefreshItems(best) end

---------------------------------------------------------------------------------------------------------------------
-- Minimap zoom: in step by step, then out, then in again. The direction turns at the ends (read out of combat).

local zoom = CreateFrame("Button", "ForeverControllerTweaksMinimapZoom", UIParent, "SecureActionButtonTemplate")
zoom:SetAttribute("type", "click")
zoom:SetAttribute("useOnKeyDown", false)
zoom:RegisterForClicks("AnyUp", "AnyDown")
local zoomingIn = true

zoom:SetScript("PreClick", function(self, _, down)
	if down or InCombatLockdown() or not (Minimap and Minimap.ZoomIn and Minimap.ZoomOut) then return end
	local level, levels = call(Minimap.GetZoom, Minimap), call(Minimap.GetZoomLevels, Minimap)
	if level and levels then
		if level >= levels - 1 then zoomingIn = false elseif level <= 0 then zoomingIn = true end
	end
	self:SetAttribute("clickbutton", zoomingIn and Minimap.ZoomIn or Minimap.ZoomOut)
end)
ns.On("PLAYER_ENTERING_WORLD", function()
	if not InCombatLockdown() and Minimap and Minimap.ZoomIn and not zoom:GetAttribute("clickbutton") then zoom:SetAttribute("clickbutton", Minimap.ZoomIn) end
end)

---------------------------------------------------------------------------------------------------------------------
-- Camera zoom: hold actions, and the Tweaks row.

-- A press that is still down this long keeps the camera moving.
local ZOOM_HOLD = 0.25
local ZOOMS = {
	ForeverControllerTweaksZoomIn = { step = "CameraZoomIn", start = "MoveViewInStart", stop = "MoveViewInStop" },
	ForeverControllerTweaksZoomOut = { step = "CameraZoomOut", start = "MoveViewOutStart", stop = "MoveViewOutStop" },
}
local moving, pressToken = nil, 0

local function camera(name, ...)
	local fn = _G[name]
	if fn then call(fn, ...) end
end

local function stopMoving()
	pressToken = pressToken + 1
	if moving then camera(moving.stop) end
	moving = nil
end

for name, zoomSpec in pairs(ZOOMS) do
	local button = CreateFrame("Button", name, UIParent)
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetScript("OnClick", function(_, mouseButton, down)
		if mouseButton == "RightButton" then return camera(zoomSpec.step, 1) end
		if not down then return stopMoving() end
		stopMoving()
		camera(zoomSpec.step, 1)
		local token = pressToken
		C_Timer.After(ZOOM_HOLD, function()
			if token ~= pressToken then return end
			moving = zoomSpec
			camera(zoomSpec.start)
		end)
	end)
end
ns.On("PLAYER_REGEN_DISABLED", stopMoving)
ns.On("PLAYER_LEAVING_WORLD", stopMoving)
ns.On("FCT_PAD_FREE", function(free) if not free then stopMoving() end end)

-- The camera's distance now in yards, or nil when the game doesn't say.
function Tweaks.CameraNow()
	local now = call(GetCameraZoom)
	if type(now) ~= "number" or secret(now) then return end
	return now
end

-- Moves the camera by yards: farther, or closer when negative. The game stops it at its own limits.
function Tweaks.ZoomBy(yards) camera(yards > 0 and "CameraZoomOut" or "CameraZoomIn", math.abs(yards)) end
