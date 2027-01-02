-- Forever Controller Tweaks face router: moves Interact, Inspect, Back and Jump between the face buttons, and runs any
-- catalog entry on any face or D-pad button, or on a back paddle without a role, per crossbar layer (a "cell").
--
-- Each routed key is bound (a non-priority override, so Blizzard's window binding sets still win) to a secure macro button. Its snippet reads the held pad buttons, picks the layer, and writes
-- `/click <Blizzard button> LeftButton 1` on press and `/click <Blizzard button> LeftButton` on release, which keeps
-- Interact hold-to-loot and Jump's release (verified in game). Unmodified face presses go to the reserved top-bar
-- button of the chosen action; other presses go to the native slot of that physical key on the bar Blizzard would
-- activate, so they behave exactly as without the addon.
-- A cell can instead hold a catalog entry (Actions.lua), stored per character and controller: a face action is a
-- click of its reserved top-bar button on that layer; anything a slot holds sits in its own shadow action slot
-- (Actions.Shadow) and fires with type "action" like Blizzard's buttons (ps-action-<layer>); when no shadow slot can
-- be placed it runs its secure macro text instead (ps-entry-<layer>). A cell with a crossbar slot holds its entry per
-- crossbar page (ps-<kind>-<layer>-<page>): the press finds the page shown from the layer's native slot button, and a
-- page without an entry fires that slot natively. The cells without one (the paddles, the stick presses, the reserved
-- top-bar face slots) hold one entry for every page. A click catcher over the cell's crossbar slot takes mouse clicks,
-- hover and gamepad focus.
-- A back paddle has no crossbar slot: only its cells route (a layer without one does nothing), and only while the
-- paddle has no role, so it still outputs PADPADDLEn. The stick presses (L3, R3) are the same, without roles: bound
-- only while a cell holds an entry, so an unused one keeps its native Auto-run or Ping.
-- Auto-run (a bind entry, Actions.WHOLE) runs only from a key bound to its command, and a binding is the key's on every
-- bar: no snippet can rebind with the bar, as no restricted code sees a bar modifier change. So it takes the whole
-- button: one of these without crossbar slots, stored on all four of its cells, and the header binds the key to the
-- command instead of the router (ps-cmd<i>). The command runs on the press only.
-- The header owns the bindings and drops them in vehicles, override/possess bars and pet battles, in combat too.
local _, ns = ...
local Layout, Cells = ns.Layout, ns.Cells
local pageCount, isEntry = Cells.PageCount, Cells.IsEntry

local ACTION_SLOT = { interact = 5, inspect = 6, back = 7, jump = 8 }
-- The game's default bindings (bar slots 1-8), used only when the core binding context can't be read.
local ASSUMED_SLOT = { PADDLEFT = 1, PADDUP = 2, PADDRIGHT = 3, PADDDOWN = 4, PAD3 = 5, PAD4 = 6, PAD2 = 7, PAD1 = 8 }
-- Cells use the Bindings grid's ids: row codes (face positions first, in Layout.FACE_POSITIONS order, as the router
-- index; the paddles and stick presses last, so Glyphs' ps-key1..8 stay the crossbar keys) and layers T/L/R/B (top,
-- left, right, bottom bar).
local CODES = { "FB", "FR", "FL", "FT", "DU", "DL", "DR", "DD", "P1", "P2", "P3", "P4", "L3", "R3" }
local CODE_KEY = {
	FB = "PAD1", FR = "PAD2", FL = "PAD3", FT = "PAD4", DU = "PADDUP", DL = "PADDLEFT", DR = "PADDRIGHT", DD = "PADDDOWN",
	P1 = "PADPADDLE1", P2 = "PADPADDLE2", P3 = "PADPADDLE3", P4 = "PADPADDLE4", L3 = "PADLSTICK", R3 = "PADRSTICK",
}
local CODE_POS = { FB = "bottom", FR = "right", FL = "left", FT = "top" }
local POS_CODE = { bottom = "FB", right = "FR", left = "FL", top = "FT" }
local ROUTER_NAME = { DU = "DpadUp", DL = "DpadLeft", DR = "DpadRight", DD = "DpadDown", P1 = "Paddle1", P2 = "Paddle2", P3 = "Paddle3", P4 = "Paddle4", L3 = "LeftStick", R3 = "RightStick" }
local PADDLES = { P1 = true, P2 = true, P3 = true, P4 = true }
-- Buttons without a crossbar slot: the paddles and the stick presses. Paddle roles (PaddleFree) stay paddle-only.
local NO_SLOT = { P1 = true, P2 = true, P3 = true, P4 = true, L3 = true, R3 = true }
-- A router's kind for a ring's Dynamic stick (Rings.lua): a face button and R3 aim with the left stick, the rest with
-- the right one.
local KIND = { L3 = "lstick", R3 = "rstick" }
local CELL_LAYERS = { "T", "L", "R", "B" }
local CELL_LAYER = { T = "top", L = "left", R = "right", B = "bottom" }
local CELL_BAR = { T = "topBar", L = "leftBar", R = "rightBar", B = "bottomBar" }
local CORE_CTX = Enum.BindingContext and Enum.BindingContext.GamepadModeInGameCore or 9
local BARS = { left = "leftBar", right = "rightBar", bottom = "bottomBar", friendly = "friendlyTargetingBar", hostile = "hostileTargetingBar", shortcuts = "shortcutsBar" }
local MOD_ROLES = { "leftmod", "rightmod" }
local TARGET_LAYERS = { friendly = true, hostile = true, shortcuts = true }
-- Blizzard checks the possess bar before the stance bar (PageUnit.overrideBars). The stance bar is up while a bonus
-- bar is (StanceBar.lua UpdateStanceBarState, HasBonusActionBar): the press tests GetBonusBarOffset(), since the plain
-- macro option [bonusbar] answers no in Forever even in stealth or a form; condition (a state driver's) is the
-- numbered one.
local OVERRIDES = {
	{ kind = "pet", bar = "possessBar", cvar = "GamepadPossessBarOverride", condition = "[pet]" },
	{ kind = "stance", bar = "stanceBar", cvar = "GamepadStanceBarOverride", condition = "[bonusbar:1/2/3/4/5]" },
}
local GUARD = "[vehicleui][overridebar][possessbar][bonusbar:5][petbattle] native; "
local BAR_RETRIES = 10

-- Same order as PageUnit:ActionBarModKeyDownStateCheck: crossbar modifiers (held only) win, then a targeting bar in
-- place of the top bar. Targeting bars latch with the modifier-toggle option and follow Blizzard's own rules when one
-- of two held modifiers is let go (HoldBindings.lua:87-96, 127-200), and a bar shows exactly while it is active
-- (StaticOverrideActionBar ActivateOverrideBar), so the shown bar decides, not the held buttons.
-- An override bar takes its layer's presses as Blizzard decides (IsBarActivelyOverridingActionBar): while its condition
-- holds and on its page, however it is drawn. Its visibility lags or differs (compact layout, hidden empty bars, the
-- frame after a shapeshift), and a hidden stance bar sent the press to the normal bar, casting out of form. A page
-- change re-IDs every pageable button to its storage slot on that page, so the layer's own button tells the page:
-- the override bar's, and a routed cell's (ps-page-<layer>-<page>, out of combat) for its entry on that page.
local ROUTER_SNIPPET = [[
	local name, layer, slot, suffix = nil, nil, nil, ""
	if down then
		-- A healer ring's release armed this button with a unit; no other route may cast on it.
		self:SetAttribute("unit", nil)
		local state = GetGamePadState()
		local held = state and state.buttons
		layer = "top"
		if held then
			local lm, rm = held[self:GetAttribute("ps-ileftmod") or 0], held[self:GetAttribute("ps-irightmod") or 0]
			if lm and rm then layer = "bottom"
			elseif lm then layer = "left"
			elseif rm then layer = "right" end
		end
		if layer == "top" then
			for _, kind in ipairs(TARGET_KINDS) do
				local shown = self:GetFrameRef("bar-" .. kind)
				if shown and shown:IsVisible() then
					layer = kind
					break
				end
			end
		end
		name = self:GetAttribute("ps-" .. layer)
		for _, kind in ipairs(OVERRIDE_KINDS) do
			local here = self:GetAttribute("ps-" .. kind .. "layer") == layer
			local on = here and (kind == "stance" and (GetBonusBarOffset() or 0) > 0 or kind ~= "stance" and SecureCmdOptionParse(self:GetAttribute("ps-" .. kind .. "if")))
			local button = on and self:GetFrameRef(kind)
			if button then
				-- No page to compare (the special page, a reserved slot): the bar's visibility, as before.
				local page, normal = self:GetAttribute("ps-" .. kind .. "page"), self:GetFrameRef(kind .. "page")
				if page and normal and normal:GetID() == page or not page and button:IsVisible() then
					name, layer = button:GetName(), kind
					break
				end
			end
		end
		-- No page found (the special page, an override bar's layer, a cell without a crossbar slot): the page-less ones.
		-- The stance bar's button is its layer's native one: its ID is its storage slot.
		local native = self:GetFrameRef(layer == "stance" and "stance" or "slot-" .. layer)
		local shown = native and native:GetID()
		for page = 1, shown and PAGES or 0 do
			if shown == self:GetAttribute("ps-page-" .. layer .. "-" .. page) then
				suffix = "-" .. page
				break
			end
		end
		name = self:GetAttribute("ps-click-" .. layer .. suffix) or name
		slot = self:GetAttribute("ps-action-" .. layer .. suffix)
		if slot then name = "action"
		elseif self:GetAttribute("ps-entry-" .. layer .. suffix) then name = "entry"
		elseif self:GetAttribute("ps-rotation-" .. layer .. suffix) then name = "rotation"
		elseif self:GetAttribute("ps-ring-" .. layer .. suffix) then name = "ring"
		else
			-- Since 11.0.2 a macro can't /click a button that runs another macro (dropped without an error), so a
			-- player macro in the native slot fires as that slot, as Blizzard's button would. Anything else keeps the
			-- /click: the button's flyout radial and press dent. ID 0: an empty or reserved slot.
			local id = native and native:GetName() == name and native:GetID() or 0
			if id > 0 and GetActionInfo(id) == "macro" then name, slot = "action", id end
		end
		self:SetAttribute("ps-cur", name)
		self:SetAttribute("ps-curlayer", name and layer or nil)
		-- Rings.lua finds the router that opened a held ring by it.
		self:SetAttribute("ps-curring", name == "ring" and self:GetAttribute("ps-ring-" .. layer .. suffix) or nil)
	else
		name, layer = self:GetAttribute("ps-cur"), "release"
		self:SetAttribute("ps-curlayer", nil)
	end
	if self:GetAttribute("ps-debug") then self:SetAttribute("ps-route", format("%s %s %s %s", self:GetAttribute("ps-pos"), down and "down" or "up", layer, tostring(name))) end
	if not name then return false end
	-- A ring (Rings.lua): the press opens it (or closes it, open), the release fires the slot the stick points at.
	if name == "ring" then
		local rings = self:GetFrameRef("rings")
		self:SetAttribute("type", nil)
		self:SetAttribute("typerelease", nil)
		if rings and down then rings:RunAttribute("_open", self:GetAttribute("ps-curring"), "hold", self:GetAttribute("ps-kind"), self:GetAttribute("ps-key")) end
		if rings and not down then rings:RunAttribute("_release", self:GetName()) end
		return
	end
	-- A shadow slot, or a macro's native slot: the pair Blizzard's action buttons use, UseAction on press and
	-- ReleaseAction on release (hold-to-cast, empower). The release keeps what the press set.
	-- The cast checks only on that route: on a macro press they'd look up a stale or default action.
	if name == "action" then
		if down then
			self:SetAttribute("type", "action")
			self:SetAttribute("typerelease", "actionrelease")
			self:SetAttribute("action", slot)
			self:SetAttribute("checkselfcast", true)
			self:SetAttribute("checkfocuscast", true)
			self:SetAttribute("checkmouseovercast", true)
		end
		return
	end
	self:SetAttribute("type", "macro")
	self:SetAttribute("typerelease", "macro")
	self:SetAttribute("checkselfcast", nil)
	self:SetAttribute("checkfocuscast", nil)
	self:SetAttribute("checkmouseovercast", nil)
	if name == "entry" then
		self:SetAttribute("macrotext", down and self:GetAttribute("ps-entry-" .. layer .. suffix) or "")
		return
	end
	-- A rotation (Rotations.lua) answers with the text of this one press.
	if name == "rotation" then
		local rotations = down and self:GetFrameRef("rotations")
		self:SetAttribute("macrotext", rotations and rotations:RunAttribute("_press", self:GetAttribute("ps-rotation-" .. layer .. suffix)) or "")
		return
	end
	self:SetAttribute("macrotext", "/click " .. name .. (down and " LeftButton 1" or " LeftButton"))
]]

local Face = {}
ns.Face = Face

-- Shared with Actions.lua and Touch.lua. Press and release in one click, for the reserved buttons that act on press
-- (Jump, Back, Interact) or release (Inspect): a "click" type only sends the release.
Face.CLICK_BOTH = "/click %s LeftButton 1\n/click %s LeftButton"
function Face.ClickBoth(name) return Face.CLICK_BOTH:format(name, name) end
-- Self, focus and mouseover cast modifiers, as Blizzard's action buttons set them (ActionButton.lua OnLoad).
Face.CHECK_CASTS = { "checkselfcast", "checkfocuscast", "checkmouseovercast" }

-- Records are keyed by the character's GUID. Forever has no realms and every character has a first and a second name;
-- UnitName gives only the first, which other characters share, so 1.5.1's "Name-Realm" and "Name-" keys were shared
-- by every character of that first name. nil while the game doesn't give it (or gives a secret).
local function secret(value) return issecretvalue and issecretvalue(value) end

local function charKey()
	local guid = UnitGUID and UnitGUID("player")
	if secret(guid) or type(guid) ~= "string" or guid == "" then return end
	return guid
end

-- The first name, kept in the record for display only.
local function firstName()
	local name = UnitName and UnitName("player")
	if secret(name) or type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return end
	return name
end

local function isGuid(key) return type(key) == "string" and key:find("^Player%-") ~= nil end

local NONE = {}

local function isSpell(id) return type(id) == "string" and (id:find("^spell:") or id:find("^spellgroup:")) ~= nil end

-- Every spell id an old record holds: its cells and touch buttons in every profile (and 1.5.1's touch.bars), and the
-- slots of the rings those open.
function Face.SpellsOf(record)
	local out, rings = {}, {}
	local function take(_, _, entry)
		local id = type(entry) == "table" and entry.id
		if isSpell(id) then out[#out + 1] = id end
		local ring = tonumber(tostring(id):match("^ring:(%d+)$"))
		if ring then rings[ring] = true end
	end
	local function grid(rows)
		for _, row in pairs(type(rows) == "table" and rows or NONE) do
			for _, entry in pairs(type(row) == "table" and row or NONE) do take(nil, nil, entry) end
		end
	end
	local function sides(bars) for _, list in pairs(type(bars) == "table" and bars or NONE) do grid(list) end end
	for _, rows in pairs(type(record.cells) == "table" and record.cells or NONE) do Cells.EachCell(rows, take) end
	for _, bars in pairs(type(record.touchBars) == "table" and record.touchBars or NONE) do sides(bars) end
	sides(type(record.touch) == "table" and record.touch.bars)
	local list = type(record.rings) == "table" and type(record.rings.list) == "table" and record.rings.list or NONE
	for _, ring in ipairs(list) do
		if type(ring) == "table" and rings[ring.id] then
			for _, slot in pairs(type(ring.slots) == "table" and ring.slots or NONE) do
				if type(slot) == "table" and isSpell(slot.id) then out[#out + 1] = slot.id end
			end
		end
	end
	return out
end

-- ponytail: an old record is this character's when it holds a spell and this character knows every spell in it. A
-- low-level twin of the same first name and class can claim wrongly; the upgrade is a one-time Yes/No dialog.
function Face.Owns(record, known)
	local spells = Face.SpellsOf(record)
	if not spells[1] then return false end
	for _, id in ipairs(spells) do
		if not known(id) then return false end
	end
	return true
end

-- The old records of this first name ("Name-Realm", "Name-"), newest first: by the latest sync stamp of their sections,
-- else "Name-" (1.5.1 wrote the newest sessions there) before the others.
local function candidates(chars, name, stamps)
	local out = {}
	for key in pairs(chars) do
		if not isGuid(key) and type(key) == "string" and key:match("^(.*)%-[^%-]*$") == name then out[#out + 1] = key end
	end
	local newest = {}
	for _, key in ipairs(out) do
		newest[key] = 0
		for section, at in pairs(stamps or NONE) do
			local owner = type(section) == "string" and (section:match("^t?b:(.+):[^:]+$") or section:match("^[tpr]:(.+)$"))
			if owner == key and type(at) == "number" and at > newest[key] then newest[key] = at end
		end
	end
	table.sort(out, function(a, b)
		if newest[a] ~= newest[b] then return newest[a] > newest[b] end
		local ea, eb = a:sub(-1) == "-", b:sub(-1) == "-"
		if ea ~= eb then return ea end
		return a < b
	end)
	return out
end

-- Fill-only, all the way down: what the record lacks comes from old, so a table made early for this character (an
-- empty cells[profile] from the first apply, empty touch sides) still gets the old record's contents. An entry
-- ({ id, ... }) or a slot record ({ holds, ... }) is one value: two different actions are never mixed field by field.
-- Rings merge per ring id.
local function single(value) return type(value) ~= "table" or type(value.id) == "string" or type(value.holds) == "string" end

local function fillInto(own, old)
	for key, value in pairs(old) do
		local mine = own[key]
		if mine == nil then
			own[key] = value
		elseif type(mine) == "table" and type(value) == "table" and not single(mine) and not single(value) then
			fillInto(mine, value)
		end
	end
end

local function fill(own, old)
	for field, value in pairs(old) do
		if field == "rings" and type(value) == "table" and type(own.rings) == "table" then
			own.rings.list = type(own.rings.list) == "table" and own.rings.list or {}
			local have = {}
			for _, ring in ipairs(own.rings.list) do have[ring.id] = true end
			for _, ring in ipairs(type(value.list) == "table" and value.list or NONE) do
				if type(ring) == "table" and not have[ring.id] then own.rings.list[#own.rings.list + 1], have[ring.id] = ring, true end
			end
			if type(value.nextId) == "number" and (type(own.rings.nextId) ~= "number" or own.rings.nextId < value.nextId) then own.rings.nextId = value.nextId end
		elseif field == "profiles" and type(value) == "table" and type(own.profiles) == "table" then
			-- A profile is one unit: two layouts are never mixed role by role.
			for id, profile in pairs(value) do if own.profiles[id] == nil then own.profiles[id] = profile end end
		else
			fillInto(own, { [field] = value })
		end
	end
end

-- Claims every old record of this first name that Face.Owns, newest first, into chars[key]; claimed records are
-- removed, ambiguous ones left alone. known(id): this character knows that spell. Returns the claimed keys. The
-- profiles come along; a character still on a profile without bindings (the Default made at its first login, before
-- the spellbook let the claim run) moves to the newest claimed record's profile.
function Face.ClaimOld(chars, key, name, known, stamps)
	local own, claimed = chars[key], {}
	if type(own) ~= "table" or not name then return claimed end
	local adopt
	for _, old in ipairs(candidates(chars, name, stamps)) do
		local record = chars[old]
		if type(record) == "table" and Face.Owns(record, known) then
			adopt = adopt or type(record.profile) == "string" and record.profile or nil
			fill(own, record)
			chars[old] = nil
			claimed[#claimed + 1] = old
		end
	end
	local P, mine = ns.Profile, own.profile
	local empty = not (type(mine) == "string" and type(own.profiles) == "table" and own.profiles[mine]) or P and P.BindingsIn(own, mine) == 0
	if adopt and empty and type(own.profiles) == "table" and own.profiles[adopt] then own.profile = adopt end
	return claimed
end

-- A key is learned the first time it reads (PLAYER_LOGIN, else a world entry, else a short retry, which refreshes
-- everything). The claim waits for the spellbook (Actions' catalog has spells), out of combat, once per session.
local knownKey, learn, cellCache, claimTried
local RETRIES = 10

local function spellbookReady()
	for _, category in ipairs(ns.Actions.Catalog()) do
		for _, entry in ipairs(category.entries) do
			if entry.kind == "spell" or entry.kind == "spellgroup" then return true end
		end
	end
	return false
end

local function tryClaim()
	if claimTried or not (knownKey and ns.db and ns.Actions) or InCombatLockdown() then return end
	local chars = ns.db.chars
	local own = chars and chars[knownKey]
	if not (own and own.name) or not candidates(chars, own.name)[1] then
		claimTried = true
		return
	end
	if not spellbookReady() then return end

	claimTried = true
	local stamps = type(ns.db.sync) == "table" and ns.db.sync.stamps or nil
	local claimed = Face.ClaimOld(chars, knownKey, own.name, function(id) return ns.Actions.Find(id) ~= nil end, stamps)
	if not claimed[1] then return ns.debug("face: old records of %s left alone (not this character's spells)", own.name) end
	ns.debug("face: claimed %s", table.concat(claimed, ", "))
	-- The account macros those records used are this character's now (Actions' registry keeps a macro while used).
	for _, info in pairs(type(ns.db.macros) == "table" and ns.db.macros or NONE) do
		for _, old in ipairs(type(info.chars) == "table" and claimed or NONE) do
			if info.chars[old] then info.chars[old], info.chars[knownKey] = nil, true end
		end
	end
	cellCache = nil
	ns.Fire("FCT_RINGS_CHANGED")
	ns.Fire("FCT_LAYOUT_CHANGED", "device")
end

local function learnLater(left)
	if knownKey or left < 1 or not C_Timer then return end
	C_Timer.After(1, function()
		if learn() then
			ns.Fire("FCT_LAYOUT_CHANGED", "device")
			return tryClaim()
		end
		learnLater(left - 1)
	end)
end

function learn()
	local key = ns.db and charKey()
	if not key or key == knownKey then return false end

	knownKey, claimTried, cellCache = key, nil, nil
	ns.db.chars = type(ns.db.chars) == "table" and ns.db.chars or {}
	local char = type(ns.db.chars[key]) == "table" and ns.db.chars[key] or {}
	ns.db.chars[key] = char
	char.name = firstName() or char.name
	return true
end

ns.On("PLAYER_LOGIN", function()
	learn()
	tryClaim()
end)
ns.On("PLAYER_ENTERING_WORLD", function()
	if not learn() and not knownKey then learnLater(RETRIES) end
	tryClaim()
end)
ns.On("FCT_CATALOG_CHANGED", function() tryClaim() end)
ns.On("PLAYER_REGEN_ENABLED", function() tryClaim() end)

-- This character's table in ns.db.chars[GUID], and its key; nil before the GUID is known.
function Face.CharDB()
	local key = charKey() or knownKey
	if not (ns.db and key) then return nil end

	ns.db.chars = ns.db.chars or {}
	ns.db.chars[key] = ns.db.chars[key] or { name = firstName() }
	return ns.db.chars[key], key
end

-- An apply in progress, or any slot write (Actions.Busy), holds off a nested apply; the one that follows covers it.
local busy


-- Routed cells per character and profile: ns.db.chars[char].cells[profileId][code][layer] = { id, name, icon, kind },
-- or a page list of them for a cell with a crossbar slot (ns.Cells.Paged; a migrated profile's id is its old device key,
-- Profile.lua). The profile is the character's, whatever the pad.
-- Written out of combat only (the router attributes follow on the next apply). Older stores move in once: the
-- account-wide ns.db.faceEntries to the first character seen, a character's faceEntries[deviceKey][pos] to the
-- base layer of that face button.
local function resolveCells(create)
	local device, char = ns.Device.Current(), Face.CharDB()
	if not (device and char) then return nil, false end
	if ns.db.faceEntries then
		char.faceEntries = char.faceEntries or ns.db.faceEntries
		ns.db.faceEntries = nil
	end
	char.cells = char.cells or {}
	for deviceKey, list in pairs(char.faceEntries or {}) do
		if ns.Profile then ns.Profile.Adopt(char, deviceKey) end
		local byCode = char.cells[deviceKey] or {}
		char.cells[deviceKey] = byCode
		for pos, entry in pairs(list) do
			local code = POS_CODE[pos]
			if code then
				byCode[code] = byCode[code] or {}
				byCode[code].T = byCode[code].T or { id = entry.id, name = entry.name, icon = entry.icon, kind = ns.Actions.KindOf(entry) }
			end
		end
	end
	char.faceEntries = nil
	local id = device.key
	if ns.Profile then id = select(2, (create and ns.Profile.Ensure or ns.Profile.Current)()) end
	if not id then return nil, true end
	local list = char.cells[id]
	if not list and create then
		list = {}
		char.cells[id] = list
	end
	return list, true
end

-- Glyphs reads cells many times a second, so the resolved table is kept (false: none yet for this device) until the
-- layout, the device or the character changes.
local function cells(create)
	if cellCache == nil or (create and not cellCache) then
		local list, known = resolveCells(create)
		if not known then return nil end
		cellCache = list or false
	end
	return cellCache or nil
end

local function entryText(entry)
	return entry and (ns.Actions and ns.Actions.TextFor(entry.id) or entry.text)
end

local storageSlot

-- A cell's stored entry on page (nil for a page-less cell); a native cell's Healer mode flags as stored. A paged cell
-- still holding one entry (not expanded yet) has it on every page.
local function storedAt(list, code, layer, page)
	local row = list and list[code]
	local value = type(row) == "table" and row[layer]
	if isEntry(value) then return value end
	if not (page and type(value) == "table" and Cells.Paged(code, layer)) then return nil end
	return isEntry(value[page]) and value[page] or nil
end

-- The active spec group; 1 when the game can't say.
local function specGroup()
	local ok, group = pcall(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)
	return ok and not secret(group) and type(group) == "number" and group or 1
end

-- Healer mode on a native cell (native = true; the game's slot holds the action) is a flag per spec group:
-- specs[group] = "on", or "last" with Last target. Yourself in the middle is "on" there and middles[group] = "self"
-- beside it: 1.5.7's Repair drops any other specs value, so an older build reads it as on with Cancel. After a cast:
-- Stay open is stays[group] = true beside either. The entry's id,
-- name and icon are the slot's action when it was last turned on, kept for display and for older versions (which read
-- healer and healerLast); the ring casts whatever the slot holds now. A copy saved before 1.5.7 has no specs: it moves
-- to the spec group active when it is first read.
local function specsOf(entry)
	if type(entry.specs) ~= "table" then entry.specs = { [specGroup()] = entry.healerLast and "last" or "on" } end
	return entry.specs
end

-- A native cell's middle in group: "last", "self" or "cancel"; nil while Healer mode is off there.
local function nativeMiddle(entry, group)
	local mode = specsOf(entry)[group]
	if mode == "last" then return "last" end
	if not mode then return nil end
	return type(entry.middles) == "table" and entry.middles[group] == "self" and "self" or "cancel"
end

local function copySpecs(entry)
	local out = {}
	for group, mode in pairs(specsOf(entry)) do out[group] = mode end
	return out
end

-- A copy of a native cell's per group table (field: "middles" or "stays") with group's set to value (nil clears it);
-- nil when none is left.
local function groupsWith(entry, field, group, value)
	local out = {}
	for key, flag in pairs(type(entry[field]) == "table" and entry[field] or NONE) do out[key] = flag end
	out[group] = value
	return next(out) and out or nil
end

-- A native cell's live action can open the healer ring: a kind Healer mode takes (Rings.HealerAllowed), and for a
-- spell, one the game calls helpful, so a damage spell dragged into a flagged slot fires natively.
local function healerFits(found)
	if not (found and ns.Rings and ns.Rings.HealerAllowed(found)) then return false end
	if not isSpell(found.id) then return true end

	local name = found.id:match("^%a+:(.+)$")
	local ok, helpful = pcall(C_Spell and C_Spell.IsSpellHelpful, tonumber(name) or name)
	return not ok or secret(helpful) or helpful ~= false
end

-- views[entry] = { slot action id, spec mode, stay, view or false }: Glyphs reads cells many times a second and Find walks
-- the catalog. Dropped on layout and catalog changes.
local WEAK = { __mode = "k" }
local views = setmetatable({}, WEAK)

-- What a native cell reads as now: an entry for the slot's live action with healer (healerLast or healerMiddle, healerStay)
-- from the active spec group's flag; nil when the flag is off or the live action can't open the healer ring (the slot
-- fires natively).
local function nativeView(entry, code, layer, page)
	local group = specGroup()
	local mode = page and nativeMiddle(entry, group)
	if not mode then return nil end
	local slot = storageSlot(code, layer, page)
	local id = slot and ns.Actions.CurrentId(slot)
	if not id or secret(id) then return nil end

	local stay = type(entry.stays) == "table" and entry.stays[group] and true or nil
	local seen = views[entry]
	if seen and seen[1] == id and seen[2] == mode and seen[3] == stay then return seen[4] or nil end
	local found = ns.Actions.Find(id)
	local view = healerFits(found) and { id = found.id, name = found.name, icon = found.icon, kind = ns.Actions.KindOf(found), native = true, healer = true, healerLast = mode == "last" or nil, healerMiddle = mode == "self" and "self" or nil, healerStay = stay }
	views[entry] = { id, mode, stay, view or false }
	return view or nil
end

-- A cell's entry on page, as everything reads it (routing, Face.CellEntry for the panel and glyphs, SetHealerMiddle): a
-- native cell reads as its live view.
local function cellAt(list, code, layer, page)
	local entry = storedAt(list, code, layer, page)
	if entry and entry.native then return nativeView(entry, code, layer, page) end
	return entry
end

-- What every native cell routes now; a slot or spec change that alters it re-routes (the slot events below).
local routedLive = ""
local function liveKey(list)
	local parts = {}
	Cells.EachCell(list, function(code, layer, entry, page)
		local view = entry.native and nativeView(entry, code, layer, page)
		if view then parts[#parts + 1] = code .. layer .. tostring(page) .. view.id .. (view.healerLast and "+" or view.healerMiddle and "*" or "") .. (view.healerStay and "!" or "") end
	end)
	table.sort(parts)
	return table.concat(parts, " ")
end

-- Sets a cell's entry on page (ignored for a page-less cell); the other pages keep theirs.
local function setCell(list, code, layer, page, entry)
	local row = list[code] or {}
	if Cells.Paged(code, layer) then
		local pages = {}
		for p = 1, pageCount() do pages[p] = storedAt(list, code, layer, p) end
		pages[page] = entry
		entry = next(pages) and pages or nil
	end
	row[layer] = entry
	list[code] = next(row) and row or nil
end

-- The crossbar page shown (PageUnit:GetCurrentPage, read only), nil on the special page; 1 when the bars can't tell.
-- For display: the router reads the page from the native buttons' IDs at the press.
function Face.ShownPage()
	local unit = GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
	local ok, page = pcall(unit and unit.GetCurrentPage, unit)
	if not (ok and type(page) == "number") then return 1 end
	return page >= 1 and page <= pageCount() and page or nil
end

-- True when this entry on this cell must go through the router: a face button's base layer (its storage slot is
-- reserved for the face actions), or an entry no storage slot can hold (a face action) on any layer. Everything
-- else goes into the cell's storage slot (Actions.Assign), D-pad base layer included. A paddle has no storage slot.
function Face.Routable(code, layer, entry)
	if not (CODE_KEY[code] and CELL_LAYER[layer]) then return false end
	if NO_SLOT[code] or layer == "T" and CODE_POS[code] then return true end
	return not not (entry and not ns.Actions.SLOT_KINDS[ns.Actions.KindOf(entry)])
end

-- True when a button can take a whole-button entry (Auto-run): it has no crossbar slots to lose.
function Face.WholeAllowed(code) return not not NO_SLOT[code] end

-- The command a button's cells hold as a whole-button entry (any cell: a synced copy may hold it on some only), or nil.
local function wholeCommand(list, code)
	local row = NO_SLOT[code] and list and list[code]
	for _, layer in ipairs(type(row) == "table" and CELL_LAYERS or NONE) do
		local whole = isEntry(row[layer]) and ns.Actions.WHOLE[row[layer].id]
		if whole then return whole.command end
	end
end

-- True when a back paddle carries its cells: it has no role (so it still outputs PADPADDLEn) and this pad has it.
function Face.PaddleFree(code)
	local device = PADDLES[code] and ns.Device.Current()
	return not not (device and device.raw and device.raw[code] and not Layout.Roles()[code])
end

-- The routed entry { id, name, icon, kind } on a cell, or nil: on page (default the page shown) for a paged cell.
-- Callers must not modify it.
function Face.CellEntry(code, layer, page)
	return cellAt(cells(), code, layer, page or Face.ShownPage())
end

-- True when a cell holds an entry on any page.
function Face.AnyEntry(code, layer)
	for page = 1, Cells.Paged(code, layer) and pageCount() or 1 do
		if cellAt(cells(), code, layer, page) then return true end
	end
	return false
end

-- A paged cell's page for an edit (default 1), nil for a page-less one.
local function editPage(code, layer, page) return Cells.Paged(code, layer) and (page or 1) or nil end

local function nativeSlot(key)
	local ok, action = pcall(GetBindingAction, key, nil, CORE_CTX)
	local slot = tonumber((ok and action or ""):match("^GAMEPADACTIONBUTTON(%d)$"))
	return slot or ASSUMED_SLOT[key]
end

local BAR_INDEX = { T = 1, L = 2, R = 3, B = 4 }

-- A cell's storage slot on a crossbar page; nil for the reserved top-bar face slots, the paddles, or without the
-- Gamepad action bars.
function storageSlot(code, layer, page)
	local util = GamepadActionBarBindingUtil
	local storage = util and util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID
	if not storage or NO_SLOT[code] or (layer == "T" and CODE_POS[code]) then return end

	local ok, slot = pcall(storage, page, (BAR_INDEX[layer] - 1) * ns.Actions.PER_BAR + nativeSlot(CODE_KEY[code]))
	return ok and slot or nil
end

-- A routed entry sits over its page's storage slot: shown around it and fired natively when the router stands down.
-- page: the page being edited, whose slot is emptied whatever it holds; with oursOnly only the addon's own FCT: macro
-- goes, never the player's action. The other pages' slots belong to their own entries, or fire natively, so they stay.
-- page nil: every page, ours only (an entry kept for every page before 1.5.5). The reserved top-bar face slots and
-- the paddles have none.
local function clearUnder(code, layer, page, oursOnly)
	local Actions = ns.Actions
	oursOnly = oursOnly or not page
	for p = page or 1, page or Actions.STANDARD_PAGES do
		local slot = storageSlot(code, layer, p)
		if slot and (oursOnly and Actions.Ours(slot) or not oursOnly and C_ActionBar.HasAction(slot)) then
			local cleared, err = Actions.Clear(slot)
			if not cleared then return nil, err end
		end
	end
	return true
end

-- entry = { id, name, icon[, kind] } (a passed text is ignored: it is built from the id) or nil to give the cell
-- back (a face button's base layer goes back to its face action). page (1-3, default 1): the crossbar page shown while
-- editing; a paged cell changes there only. Fires FCT_LAYOUT_CHANGED("layout").
function Face.SetCellEntry(code, layer, entry, page)
	if InCombatLockdown() then return nil, "out of combat only" end
	if not (CODE_KEY[code] and CELL_LAYER[layer]) then return nil, "unknown cell " .. tostring(code) .. " " .. tostring(layer) end
	if page ~= nil and not (type(page) == "number" and page >= 1 and page <= ns.Actions.STANDARD_PAGES and page % 1 == 0) then return nil, "unknown page " .. tostring(page) end
	if entry and not Face.Routable(code, layer, entry) then return nil, tostring(entry.name) .. " goes into this button's crossbar slot, not the router" end
	-- An addon's Lua key binding: restricted code can't run a binding command, and the layer is known only at the
	-- press, too late to bind the key to it.
	if entry and entry.disabled then return nil, entry.note end
	if entry and PADDLES[code] and not Face.PaddleFree(code) then return nil, "this paddle has a role; set its role to None to use it for actions" end
	local whole = entry and ns.Actions.WHOLE[entry.id]
	if whole and not NO_SLOT[code] then return nil, ns.Actions.WHOLE_NOTE end
	local list = cells(true)
	if not list then return nil, "no controller found" end

	page = editPage(code, layer, page)
	local new = entry and { id = entry.id, name = entry.name, icon = entry.icon, kind = ns.Actions.KindOf(entry) }
	-- A slot kind gets its shadow slot now (a full range is refused here); anything else gives the cell's slot back.
	-- With the Gamepad UI off, nothing is written; the next apply while it is on places or releases the slot.
	local Actions = ns.Actions
	if ns.Active() then
		local done, ok, err = pcall(function()
			if new and Actions.SLOT_KINDS[new.kind] then return Actions.Shadow(code, layer, new) end
			return Actions.ReleaseShadow(code, layer)
		end)
		if not done then return nil, "Controller Tweaks couldn't place the action: " .. tostring(ok) end
		if not ok then return nil, err end
	end
	-- After the shadow slot: a slot kind placed there had an empty cursor, so this can't fail half way.
	if new then
		local ok, err = clearUnder(code, layer, page)
		if not ok then return nil, err end
	end
	-- A whole-button entry fills every bar of the button; anything else put there, or clearing, empties them all first.
	if whole or wholeCommand(list, code) then
		for _, other in ipairs(CELL_LAYERS) do setCell(list, code, other, nil, whole and new or nil) end
	end
	if not whole then setCell(list, code, layer, page, new) end
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

-- Healer mode on a native cell (its crossbar slot on page fires the action): turns the active spec group's flag on or
-- off; the slot stays as it is. On needs a slot action the healer ring can cast; the last flag off drops the entry.
local function setNativeHealer(list, code, layer, page, entry, on)
	local group = specGroup()
	if not on and not (entry and specsOf(entry)[group]) then return true end
	local slot = page and storageSlot(code, layer, page)
	local id = slot and ns.Actions.CurrentId(slot)
	local found = id and not secret(id) and ns.Actions.Find(id)
	if on then
		local ok, err = ns.Rings.HealerAllowed(found or nil)
		if not ok then return nil, err end
		if not healerFits(found) then return nil, "This button holds a spell you can't cast on your group." end
	end

	local new, specs = {}, entry and copySpecs(entry) or {}
	for key, value in pairs(entry or NONE) do new[key] = value end
	specs[group] = on and (specs[group] or "on") or nil
	if on then new.id, new.name, new.icon, new.kind = found.id, found.name, found.icon, ns.Actions.KindOf(found) end
	new.native, new.healer, new.specs = true, true, specs
	if on then new.healerLast = specs[group] == "last" or nil end
	if not on then new.middles, new.stays = groupsWith(new, "middles", group, nil), groupsWith(new, "stays", group, nil) end
	setCell(list, code, layer, page, next(specs) and new or nil)
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

-- Healer mode on a cell (Rings.HealerRing): the cell opens a ring of the group. A routed entry gets healer = true. A
-- cell without one (or a native one) is native: its crossbar slot on page (default 1) keeps its action and Healer mode
-- is a flag per spec group (setNativeHealer). A paged cell changes on that page only. Fires FCT_LAYOUT_CHANGED("layout").
function Face.SetHealer(code, layer, on, page)
	if InCombatLockdown() then return nil, "out of combat only" end
	if not (CODE_KEY[code] and CELL_LAYER[layer]) then return nil, "unknown cell " .. tostring(code) .. " " .. tostring(layer) end
	if not ns.Rings then return nil, "Healer mode needs the Rings module (Forever Controller Tweaks - Rings) turned on." end
	local list = cells(true)
	if not list then return nil, "no controller found" end

	page = editPage(code, layer, page)
	local entry = storedAt(list, code, layer, page)
	if not entry or entry.native then return setNativeHealer(list, code, layer, page, entry, on) end
	if on then
		local ok, err = ns.Rings.HealerAllowed(entry)
		if not ok then return nil, err end
	end

	local new = {}
	for key, value in pairs(entry) do new[key] = value end
	new.healer = on or nil
	if not on then new.healerLast, new.healerMiddle, new.healerStay = nil, nil, nil end
	setCell(list, code, layer, page, new)
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

-- A Healer mode cell's middle (design/1.5.0.md 6), what letting go in the middle casts: "cancel" nothing, "last" the
-- place it last healed (healerLast = true; a native cell's active spec group "last"), "self" the player
-- (healerMiddle = "self"; a native cell's middles[group]). Only on a cell in Healer mode now, on page (default 1) for a
-- paged cell. Fires FCT_LAYOUT_CHANGED("layout").
local MIDDLES = { cancel = true, last = true, self = true }
function Face.SetHealerMiddle(code, layer, middle, page)
	if InCombatLockdown() then return nil, "out of combat only" end
	if not MIDDLES[middle] then return nil, "unknown middle " .. tostring(middle) end
	local list = cells(true)
	page = editPage(code, layer, page)
	local shown = cellAt(list, code, layer, page)
	if not (shown and shown.healer) then return nil, "Healer mode is off on this button." end

	local entry, new = storedAt(list, code, layer, page), {}
	for key, value in pairs(entry) do new[key] = value end
	new.healerLast = middle == "last" or nil
	if entry.native then
		local group = specGroup()
		new.specs = copySpecs(entry)
		new.specs[group] = middle == "last" and "last" or "on"
		new.middles = groupsWith(entry, "middles", group, middle == "self" and "self" or nil)
	else
		new.healerMiddle = middle == "self" and "self" or nil
	end
	setCell(list, code, layer, page, new)
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

-- A Healer mode cell's After a cast: stay true keeps its ring open after each cast (a Toggle ring with Stay open,
-- Rings.HealerRing), false closes it (a Hold ring). healerStay = true; a native cell's stays[group]. Only on a cell in
-- Healer mode now, on page (default 1) for a paged cell. Fires FCT_LAYOUT_CHANGED("layout").
function Face.SetHealerStay(code, layer, stay, page)
	if InCombatLockdown() then return nil, "out of combat only" end
	local list = cells(true)
	page = editPage(code, layer, page)
	local shown = cellAt(list, code, layer, page)
	if not (shown and shown.healer) then return nil, "Healer mode is off on this button." end

	local entry, new = storedAt(list, code, layer, page), {}
	for key, value in pairs(entry) do new[key] = value end
	if entry.native then new.stays = groupsWith(entry, "stays", specGroup(), stay and true or nil) else new.healerStay = stay and true or nil end
	setCell(list, code, layer, page, new)
	ns.Fire("FCT_LAYOUT_CHANGED", "layout")
	return true
end

local APPLY_SNIPPET = ([[
	self:ClearBindings()
	local routed = self:GetAttribute("state-face") == "routed" and self:GetAttribute("ps-enabled")
	for i = 1, self:GetAttribute("ps-catchers") or 0 do
		local catcher = self:GetFrameRef("catcher" .. i)
		if catcher and routed and catcher:GetAttribute("ps-on") then catcher:Show() elseif catcher then catcher:Hide() end
	end
	-- Standing down (state change or ps-enabled off) ends any held press for Face.Pressed, and closes an open held ring:
	-- it would keep A, B and the stick keys bound, and the remap frozen.
	if not routed then
		for i = 1, %d do
			local router = self:GetFrameRef("router" .. i)
			if router then router:SetAttribute("ps-curlayer", nil) end
		end
		local rings = self:GetFrameRef("rings")
		if rings and rings:GetAttribute("ps-mode") == "hold" then rings:RunAttribute("_close") end
		return
	end
	for i = 1, %d do
		local key, command = self:GetAttribute("ps-key" .. i), self:GetAttribute("ps-cmd" .. i)
		if key and command then self:SetBinding(false, key, command)
		elseif key then self:SetBindingClick(false, key, self:GetAttribute("ps-router" .. i), "LeftButton") end
	end
]]):format(#CODES, #CODES)
-- A state change drops a press in flight, so a later release can't go to the button it was aimed at.
local ONSTATE_SNIPPET = ([[
	for i = 1, %d do
		local router = self:GetFrameRef("router" .. i)
		if router then router:SetAttribute("ps-cur", nil) end
	end
]]):format(#CODES) .. APPLY_SNIPPET

-- A catcher, before each click: a paged cell's takes the route of the page its native slot shows (ps-<field>-<page>).
-- A ring route (ring: its id) opens it as a touch tap does, drawn at this button. On the release: opened on the press,
-- the release would land on the open ring's own catcher and close it again. Any other button does nothing here; with a
-- ring open, the ring's catcher takes the click and closes it.
-- A rotation route (rotation: its id) asks for its text on the press and keeps it through the release: a mouse click
-- fires on that. CATCHER_AFTER then empties it.
local CATCHER_FIELDS = { "type", "typerelease", "action", "macrotext", "checkselfcast", "checkfocuscast", "checkmouseovercast", "ring", "rotation" }
local CATCHER_SNIPPET = [[
	if not down and button == "LeftButton" and self:GetAttribute("rotation") then return nil, "fired" end
	if self:GetAttribute("ps-paged") then
		local native, page = self:GetFrameRef("native"), 0
		local shown = native and native:GetID()
		for p = 1, shown and PAGES or 0 do
			if shown == self:GetAttribute("ps-page" .. p) then
				page = p
				break
			end
		end
		for _, field in ipairs(CATCHER_FIELDS) do self:SetAttribute(field, self:GetAttribute("ps-" .. field .. "-" .. page)) end
	end
	local rotation = self:GetAttribute("rotation")
	if rotation then
		if button ~= "LeftButton" then return false end
		local rotations = self:GetFrameRef("rotations")
		self:SetAttribute("macrotext", rotations and rotations:RunAttribute("_press", rotation) or "")
		return
	end
	local ring = self:GetAttribute("ring")
	if not ring then return end
	local rings = self:GetFrameRef("rings")
	if rings and button == "LeftButton" and not down then rings:RunAttribute("_toggle", ring, self:GetName(), self:GetAttribute("ps-kind"), self:GetAttribute("ps-layer")) end
	return false
]]
local CATCHER_AFTER = [[ self:SetAttribute("macrotext", "") ]]

local header = CreateFrame("Frame", "ForeverControllerTweaksFaceHeader", UIParent, "SecureHandlerStateTemplate")
local routers = {}
for i, code in ipairs(CODES) do
	local pos = CODE_POS[code]
	local name = "ForeverControllerTweaks" .. (pos and "Face" .. pos:gsub("^%l", string.upper) or ROUTER_NAME[code])
	local router = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	router:SetSize(1, 1)
	router:EnableMouse(false)
	router:RegisterForClicks("AnyDown", "AnyUp")
	routers[i] = router
end

-- Snippets and state drivers are protected calls, so they wait for the first out-of-combat apply.
local setUp
local function setup()
	if setUp then return end
	setUp = true

	header:Execute("OVERRIDE_KINDS = newtable('pet', 'stance'); TARGET_KINDS = newtable('shortcuts', 'friendly', 'hostile'); PAGES = " .. pageCount())
	header:Execute("CATCHER_FIELDS = newtable('" .. table.concat(CATCHER_FIELDS, "', '") .. "')")
	header:SetAttribute("_onstate-face", ONSTATE_SNIPPET)
	for i, router in ipairs(routers) do
		-- Read at the press: a state driver lags a shapeshift by up to a throttle.
		for _, override in ipairs(OVERRIDES) do router:SetAttribute("ps-" .. override.kind .. "if", override.kind ~= "stance" and override.condition .. " on" or nil) end
		router:SetAttribute("ps-pos", CODE_POS[CODES[i]] or CODES[i])
		-- A dynamic ring aims with the stick of the hand that isn't on the button (Rings.lua); a paddle, like a
		-- D-pad button, with the right one; a stick press with the other stick.
		router:SetAttribute("ps-kind", CODE_POS[CODES[i]] and "face" or PADDLES[CODES[i]] and "paddle" or KIND[CODES[i]] or "dpad")
		router:SetAttribute("type", "macro")
		router:SetAttribute("typerelease", "macro")
		router:SetAttribute("pressAndHoldAction", true)
		header:WrapScript(router, "OnClick", ROUTER_SNIPPET)
		header:SetAttribute("ps-router" .. i, router:GetName())
		SecureHandlerSetFrameRef(header, "router" .. i, router)
	end
end

-- The ring arms the router by name: RunAttribute can't carry a frame handle. On the first apply with the Rings
-- module loaded, which may come after setup: an apply can run while the core loads, before any module.
local ringsLinked
local function linkRings()
	if ringsLinked or not ns.Rings then return end
	ringsLinked = true
	SecureHandlerSetFrameRef(header, "rings", ns.Rings.Frame())
	for _, router in ipairs(routers) do
		SecureHandlerSetFrameRef(router, "rings", ns.Rings.Frame())
		SecureHandlerSetFrameRef(ns.Rings.Frame(), router:GetName(), router)
	end
end

-- The same for the Rotations module: every router asks its frame for the text of a press.
local rotationsLinked
local function linkRotations()
	if rotationsLinked or not ns.Rotations then return end
	rotationsLinked = true
	for _, router in ipairs(routers) do SecureHandlerSetFrameRef(router, "rotations", ns.Rotations.Frame()) end
end

-- The per-press route line costs an insecure hook on every press, so it exists only once debug was on and the
-- snippet writes ps-route only while it is on.
local hooked
local function syncDebug()
	local on = ns.db and ns.db.options.debug or nil
	if on and not hooked then
		hooked = true
		for _, router in ipairs(routers) do
			router:HookScript("OnAttributeChanged", function(_, name, value)
				if name == "ps-route" then ns.debug("face %s combat=%s", value, tostring(InCombatLockdown())) end
			end)
		end
	end
	for _, router in ipairs(routers) do router:SetAttribute("ps-debug", on) end
end

local function bars()
	local frame = GamepadMainActionBarFrame
	return frame and frame.PageUnit and frame.PageUnit.actionBars
end

local function button(actionBars, barKey, slot)
	local bar = actionBars[barKey]
	return bar and bar.actionButtons and bar.actionButtons[slot]
end

-- The reserved top-bar button a face action ("jump", "back"...) clicks, or nil without the Gamepad action bars.
function Face.ActionButton(action)
	local actionBars = bars()
	return actionBars and ACTION_SLOT[action] and button(actionBars, "topBar", ACTION_SLOT[action])
end

-- Router key per CODES index (ps-key<i>) for every routed cell as of the last apply, also while the window holds the
-- pad and the router is off. Glyphs reads it; callers must not modify it.
Face.planKeys = {}

-- Click catchers: our own secure button over each crossbar slot that shows a routed cell, so a mouse click, hover
-- and gamepad focus reach the routed action. A child of the native slot button: it follows its visibility, scale
-- and press dent, and sits one frame level above it (a child's default level). Made and set out of combat; shown by the header's snippets
-- only while routed, over a paged cell while any page has an entry (a page change in combat can't show or hide it).
-- Keyed "code/layer".
local catchers, catcherCount, shadowOf = {}, 0, {}
local L = { HEALER_TIP = "Opens Healer mode: pick who in your group to cast it on." }

-- The page a native slot button shows: the page of ids ({ [page] = storage slot }) its ID is, else 0.
local function pageOf(native, ids)
	local id = native and native:GetID()
	for page, slot in pairs(ids or NONE) do if id == slot then return page end end
	return 0
end

-- A ring cell's tooltip (only Rings makes a ring route): its entry's name ("Open ring: <name>"); a Healer mode
-- binding, its spell or item and a line for Healer mode.
local function ringTip(entry)
	local actionType, _, value = ns.Rings.Attributes(entry.healer and ns.Actions.Find(entry.id))
	if actionType == "spell" then GameTooltip:SetSpellByID(value)
	elseif actionType == "item" then GameTooltip:SetItemByID(tonumber(tostring(value):match("%d+")))
	else GameTooltip:SetText(entry.name) end
	if entry.healer then GameTooltip:AddLine(L.HEALER_TIP, nil, nil, nil, true) end
	GameTooltip:Show()
end

-- Blizzard's tooltip for an action button (ActionBarActionButtonMixin:SetTooltip), on the shadow slot; over a paged
-- cell's page without an entry, the native slot's own action; a ring route, ringTip; a rotation route, its name.
local function catcherTooltip(self)
	local parent = self:GetParent()
	local page = self.ids and pageOf(parent, self.ids)
	local route = (self.routes or NONE)[page or 0]
	local ring = route and route[1] == "ring" and route[4]
	local rotation = route and route[1] == "rotation" and route[3]
	local slot = self.shadow or page and not route and parent and parent:GetID()
	if not ring and not rotation and (not slot or slot == 0) then return end
	if GetCVar("UberTooltips") == "1" then GameTooltip_SetDefaultAnchor(GameTooltip, self) else GameTooltip:SetOwner(self, "ANCHOR_RIGHT") end
	if ring then
		self.UpdateTooltip = nil
		return ringTip(ring)
	end
	if rotation then
		self.UpdateTooltip = nil
		GameTooltip:SetText(rotation)
		return GameTooltip:Show()
	end
	self.UpdateTooltip = GameTooltip:SetAction(slot) and catcherTooltip or nil
end

local function catcherLeave(self)
	self.UpdateTooltip = nil
	if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

-- A ring route's click opens the ring from the catcher's snippet, and the open is drawn at the catcher: both frames
-- know the other (the ring frame by the catcher's name, as RunAttribute can't carry a handle). Out of combat.
local function linkCatcher(catcher)
	if ns.Rotations and not catcher.rotationsLinked then
		catcher.rotationsLinked = true
		SecureHandlerSetFrameRef(catcher, "rotations", ns.Rotations.Frame())
	end
	if catcher.ringsLinked or not ns.Rings then return end
	catcher.ringsLinked = true
	SecureHandlerSetFrameRef(catcher, "rings", ns.Rings.Frame())
	SecureHandlerSetFrameRef(ns.Rings.Frame(), catcher:GetName(), catcher)
end

local function catcherFor(actionBars, code, layer, slot)
	local key = code .. "/" .. layer
	local catcher = catchers[key]
	if InCombatLockdown() then return catcher end
	local target = button(actionBars, CELL_BAR[layer], slot)
	if not target then return catcher end
	if catcher then linkCatcher(catcher) end
	-- The key's native slot moved (a rebind, or the assumed slot before the bindings could be read).
	if catcher then
		if catcher:GetParent() ~= target then
			catcher:SetParent(target)
			catcher:ClearAllPoints()
			catcher:SetAllPoints(target)
			SecureHandlerSetFrameRef(catcher, "native", target)
		end
		return catcher
	end

	catcher = CreateFrame("Button", "ForeverControllerTweaksCatcher" .. code .. layer, target, "SecureActionButtonTemplate")
	catcher:SetAllPoints(target)
	SecureHandlerSetFrameRef(catcher, "native", target)
	-- What the ring's open reads from the router on a pad press: the cell's kind and layer.
	catcher:SetAttribute("ps-kind", CODE_POS[code] and "face" or "dpad")
	catcher:SetAttribute("ps-layer", CELL_LAYER[layer])
	linkCatcher(catcher)
	header:WrapScript(catcher, "OnClick", CATCHER_SNIPPET, CATCHER_AFTER)
	catcher:RegisterForClicks("AnyUp", "LeftButtonDown", "RightButtonDown")
	catcher:SetScript("OnEnter", catcherTooltip)
	-- A post-hook on our own frame: one debug line per mouse click, to tell a catcher click from a pad press.
	catcher:HookScript("OnClick", function(self, mouseButton, down)
		if not ns.db.options.debug then return end
		ns.debug("face catcher %s/%s %s %s: %s", code, layer, mouseButton, down and "down" or "up", tostring(self:GetAttribute("type") == "action" and "action " .. tostring(self:GetAttribute("action")) or self:GetAttribute("ring") and "ring " .. tostring(self:GetAttribute("ring")) or self:GetAttribute("macrotext")))
	end)
	catcher:SetScript("OnLeave", catcherLeave)
	catcher:Hide()
	catcherCount = catcherCount + 1
	SecureHandlerSetFrameRef(header, "catcher" .. catcherCount, catcher)
	header:SetAttribute("ps-catchers", catcherCount)
	catchers[key] = catcher
	return catcher
end

-- A catcher's attributes for route = { how, value } as the router runs it.
-- A face action's reserved button acts on press (Jump, Back, Interact) or release (Inspect), and a "click" type only
-- sends the release, so the catcher clicks it down and up, as Actions' game commands do. No route (a paged cell's
-- page without an entry): a click of the native slot (clickbutton), as if the catcher weren't there.
local function catcherFields(route, actionBars)
	local how, value = route and route[1], route and route[2]
	if not how then return { type = "click" } end
	local click = how == "click" and button(actionBars, "topBar", ACTION_SLOT[value])
	local name = click and click:GetName()
	-- A hold action's button, clicked once from a catcher: its toggle (RightButton).
	local text = name and Face.ClickBoth(name) or how == "text" and value or how == "hold" and "/click " .. value .. " RightButton" or how == "rotation" and "" or nil
	local out = { type = how == "action" and "action" or text and "macro" or nil, macrotext = text, ring = how == "ring" and value or nil, rotation = how == "rotation" and value or nil }
	if how == "action" then out.typerelease, out.action = "actionrelease", value end
	for _, check in ipairs(Face.CHECK_CASTS) do out[check] = how == "action" or nil end
	return out
end

-- routes = { [page] = { how, value, name, entry } } (page 0: a cell without a crossbar slot), or nil to stand the
-- catcher down. ids = { [page] = storage slot } of a paged cell: its OnClick wrap takes the page its native slot shows
-- at each click; the attributes set here are the page shown now.
local function aimCatcher(catcher, routes, actionBars, ids)
	local paged = routes and routes[0] == nil
	for page = 0, pageCount() do
		local fields = paged and catcherFields(routes[page], actionBars) or NONE
		for _, field in ipairs(CATCHER_FIELDS) do catcher:SetAttribute("ps-" .. field .. "-" .. page, fields[field]) end
		catcher:SetAttribute("ps-page" .. page, paged and ids[page] or nil)
	end
	local now = routes and (routes[0] or routes[pageOf(catcher:GetParent(), ids)])
	local fields = routes and catcherFields(now, actionBars) or NONE
	for _, field in ipairs(CATCHER_FIELDS) do catcher:SetAttribute(field, fields[field]) end
	catcher:SetAttribute("clickbutton", paged and catcher:GetParent() or nil)
	catcher:SetAttribute("ps-paged", paged or nil)
	catcher:SetAttribute("ps-on", routes and true or nil)
	catcher.routes, catcher.ids = routes, paged and ids or nil
	catcher.shadow = routes and routes[0] and routes[0][1] == "action" and routes[0][2] or nil
end

-- The layer ("top", "left", "right", "bottom") an override bar replaces per its CVar, false for None, nil when unknown;
-- then its page, nil for the special page.
local function overrideLayer(cvar)
	local enum, value = Enum[cvar], tonumber(GetCVar(cvar))
	if not (enum and value) then return nil end

	for name, v in pairs(enum) do
		if v == value then
			if name == "None" then return false end
			local where = name:match("(%u%l+)Bar$")
			return where and where:lower(), tonumber(name:match("^Page(%d+)"))
		end
	end
end

-- The storage slot a pageable button holds on this page, as Blizzard's page change sets its ID.
local function storageId(page, normal)
	local util = GamepadActionBarBindingUtil
	local get = util and util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID
	local unit = get and normal.GetGamepadPageUnitSlotID and normal:GetGamepadPageUnitSlotID()
	if not unit then return end

	local ok, id = pcall(get, page, unit)
	return ok and id or nil
end

local function sameFace(face)
	for pos, action in pairs(Layout.NATIVE_FACE) do
		if face[pos] ~= action then return false end
	end
	return true
end

-- GetGamePadState().buttons indexes of the crossbar modifiers, { leftmod, rightmod }; Touch.lua picks layers by them too.
local function modifierIndexes()
	local out = {}
	for _, role in ipairs(MOD_ROLES) do
		local index = C_GamePad.ButtonBindingToIndex(Layout.RoleKey(role))
		out[role] = index and index + 1
	end
	return out
end
Face.ModifierIndexes = modifierIndexes

-- The button a "click" or "hold" route clicks: a face action's reserved top-bar button, our hold button.
local function clickTarget(route, actionBars)
	local how, value = route and route[1], route and route[2]
	if how == "hold" then return value end
	local target = how == "click" and button(actionBars, "topBar", ACTION_SLOT[value])
	return target and target:GetName() or nil
end

-- How a routed cell runs: ("click", face action), ("hold", our hold button's name: clicked down on the press and up
-- on the release, like a face action), ("ring", ring id, a healer ring's too), ("rotation", its id) or ("text", secure
-- macro text); nil when the entry no longer resolves, and for a Healer mode copy without the Rings module (its slot
-- fires natively).
local function resolve(entry)
	local healer = entry.healer and ns.Rings and ns.Rings.HealerRing(entry)
	if healer then return "ring", healer end
	if entry.native then return end
	local action = tostring(entry.id):match("^face:(%a+)$")
	if action then return ACTION_SLOT[action] and "click", action end
	local hold = tostring(entry.id):match("^hold:(%a+)$")
	if hold then
		local name = ns.Actions and ns.Actions.HoldButton(hold)
		return name and "hold", name
	end
	local ring = tonumber(tostring(entry.id):match("^ring:(%d+)$"))
	if ring then
		if ns.Rings and ns.Rings.Get(ring) then return "ring", ring end
		return
	end
	local rotation = tonumber(tostring(entry.id):match("^rotation:(%d+)$"))
	if rotation then
		if ns.Rotations and ns.Rotations.Get(rotation) then return "rotation", rotation end
		return
	end
	local text = entryText(entry)
	if text then return "text", text end
end

-- Writes one router's targets (unresolved collects the override kinds it could not resolve); returns the key's slot
-- in a bar, nil for a paddle: it has none, so it has no native target, no targeting layer and no override bar.
local function aim(router, actionBars, code, action, mods, unresolved)
	local slot = not NO_SLOT[code] and nativeSlot(CODE_KEY[code]) or nil
	for layer, barKey in pairs(BARS) do
		local target = slot and button(actionBars, barKey, slot)
		router:SetAttribute("ps-" .. layer, target and target:GetName() or nil)
		if TARGET_LAYERS[layer] and target then SecureHandlerSetFrameRef(router, "bar-" .. layer, target) end
		-- The snippet reads the slot a native target fires, to run a macro there without /click.
		if target then SecureHandlerSetFrameRef(router, "slot-" .. layer, target) end
	end
	-- Top: a face button's chosen face action, a D-pad button's own top-bar slot.
	local top = slot and button(actionBars, "topBar", action and ACTION_SLOT[action] or slot)
	router:SetAttribute("ps-top", top and top:GetName() or nil)
	-- A face button's top target is a reserved button: its scripts act, not a slot.
	if top and not action then SecureHandlerSetFrameRef(router, "slot-top", top) end
	for role, index in pairs(mods) do router:SetAttribute("ps-i" .. role, index) end

	for _, override in ipairs(slot and OVERRIDES or {}) do
		local kind, layer, page = override.kind, overrideLayer(override.cvar)
		local target = layer and button(actionBars, override.bar, slot)
		if layer and not (target and target:IsProtected()) then layer = nil end
		if layer == nil then unresolved[kind] = true end
		router:SetAttribute("ps-" .. kind .. "layer", layer or nil)
		if layer then SecureHandlerSetFrameRef(router, kind, target) end
		local normal = layer and button(actionBars, layer == "top" and "topBar" or BARS[layer], slot)
		local id = page and normal and storageId(page, normal)
		router:SetAttribute("ps-" .. kind .. "page", id or nil)
		if id then SecureHandlerSetFrameRef(router, kind .. "page", normal) end
	end
	return slot
end

local driver, summary, retries, refresh = nil, "not applied yet", 0, nil

-- Back and Inspect used to be PS: game macros (Actions.LEGACY_FACE). Once per character, with the Gamepad UI on and
-- out of combat: routed cells with the old id become the face action, and crossbar slots holding the old macro become
-- routed cells on that page and are cleared, so the registry deletes the macro.
-- The 96 slots are scanned once; a write that failed (Clear, ReleaseShadow) is kept in legacyLeft for the session and
-- only those are tried again on the next applies, so the scan and its chat lines don't repeat.
local legacyLeft

local function retryLegacy(Actions)
	for what, cell in pairs(legacyLeft) do
		local ok = type(cell) == "table" and Actions.ReleaseShadow(cell[1], cell[2]) or type(cell) ~= "table" and Actions.Clear(what)
		if ok then legacyLeft[what] = nil end
	end
	return next(legacyLeft) == nil
end

local function migrateLegacyFace(char)
	local Actions, list = ns.Actions, cells(true)
	local legacy = Actions.LEGACY_FACE
	if not (legacy and list) then return false end
	if legacyLeft and next(legacyLeft) then return retryLegacy(Actions) end

	legacyLeft = {}
	local function faceEntry(oldID)
		local entry = Actions.Find(legacy[oldID])
		return entry and { id = entry.id, name = entry.name, icon = entry.icon, kind = "face" }
	end
	local changed, found = false, {}
	Cells.EachCell(list, function(code, layer, entry, page)
		if legacy[entry.id] then found[#found + 1] = { code, layer, entry, page } end
	end)
	for _, cell in ipairs(found) do
		local code, layer, entry, page = cell[1], cell[2], cell[3], cell[4]
		local new = faceEntry(entry.id) or entry
		-- A paged cell still holding one entry keeps it for every page.
		if Cells.Paged(code, layer) and not page then
			list[code][layer] = new
		else
			setCell(list, code, layer, page, new)
		end
		changed = true
		if not Actions.ReleaseShadow(code, layer) then legacyLeft[code .. "/" .. layer] = { code, layer } end
	end
	local util = GamepadActionBarBindingUtil
	local storage = util and util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID
	for page = 1, storage and Actions.STANDARD_PAGES or 0 do
		for _, code in ipairs(CODES) do
			for layer, barIndex in pairs(not NO_SLOT[code] and BAR_INDEX or {}) do
				local ok, slot = pcall(storage, page, (barIndex - 1) * Actions.PER_BAR + nativeSlot(CODE_KEY[code]))
				local oldID = ok and slot and Actions.CurrentId(slot)
				-- An unregistered PS: macro from an older build is taken on only when its body is the addon's own.
				if ok and slot and not legacy[oldID] then
					local adopted, foreign = Actions.AdoptLegacy(slot)
					oldID = adopted
					if foreign then ns.log(("your macro %s on page %d (%s, %s bar) isn't one Controller Tweaks wrote, so it was left as is. To route %s there, pick it again in the Bindings window (/fct)."):format(foreign, page, CODE_KEY[code], CELL_LAYER[layer], foreign:sub(4))) end
				end
				if oldID and legacy[oldID] then
					setCell(list, code, layer, page, storedAt(list, code, layer, page) or faceEntry(oldID))
					changed = true
					if not Actions.Clear(slot) then legacyLeft[slot] = true end
					ns.debug("face: %s on page %d moved from a macro slot to a routed cell %s/%s", oldID, page, code, layer)
				end
			end
		end
	end
	-- Panel and glyphs redraw; the refresh it asks for is covered by the apply running now.
	if changed then ns.Fire("FCT_LAYOUT_CHANGED", "layout") end
	return next(legacyLeft) == nil
end

-- Once per character: cells routed before SetCellEntry emptied the slot underneath may still have a FCT: macro there.
local function clearUnderRouted()
	local list = cells()
	if not (list and GamepadActionBarBindingUtil) then return false end

	local done = true
	Cells.EachCell(list, function(code, layer, entry, page)
		-- A Healer mode copy keeps its slot: Off gives the cell back to it.
		if not entry.native and not clearUnder(code, layer, page, true) then done = false end
	end)
	return done
end

-- ignorePanel: combat is starting and the settings screen closes in the same frame.
local function applyNow(ignorePanel)
	setup()
	linkRings()
	linkRotations()
	syncDebug()

	local face, actionBars = Layout.Face(), bars()
	local known = cells()
	local list = known or {}
	routedLive = liveKey(list)
	local ready = ns.Active() and (not sameFace(face) or next(list)) and actionBars and button(actionBars, "topBar", 5)
	local enabled = ready and (ignorePanel or not ns.panelOpen)
	local mods, unresolved, parts, short = modifierIndexes(), {}, {}, {}
	-- Shadow slots are written only with the Gamepad UI on (bars 6-8 are the player's otherwise), out of combat and
	-- not at combat start, and only with this pad's cells known: an unplugged or sleeping pad, or one without cells
	-- yet, keeps every slot and FCT: macro as they are. Combat start is also the player already in combat before the
	-- lockdown: the panel or detection closing in FCT_COMBAT_START re-applies through FCT_PANEL_OPEN, and a listener
	-- that runs before Face's own can't be flagged.
	local Actions = ns.Actions
	local starting = UnitAffectingCombat and UnitAffectingCombat("player")
	local writable = known and Actions and ns.Active() and not ignorePanel and not starting and not InCombatLockdown()
	if writable then
		ns.MigrateChar("legacyFaceDone", migrateLegacyFace)
		ns.MigrateChar("routedUnderDone", clearUnderRouted)
	end
	local pages = pageCount()
	for i, code in ipairs(CODES) do
		local router, key, pos = routers[i], CODE_KEY[code], CODE_POS[code]
		local action, label, routes = pos and face[pos], pos or code, {}
		local faceMoved = pos and action ~= Layout.NATIVE_FACE[pos]
		-- A paddle with a role keeps its cells, unrouted and without shadow slots, until it is freed again.
		local carried = not PADDLES[code] or Face.PaddleFree(code)
		local command = carried and wholeCommand(list, code)
		for _, cellLayer in ipairs(CELL_LAYERS) do
			-- routes[layer][page]: page 0 for a cell without a crossbar slot, one entry for every page.
			local paged, byPage, keep = Cells.Paged(code, cellLayer), {}, false
			for page = paged and 1 or 0, paged and pages or 0 do
				local entry = carried and not command and cellAt(list, code, cellLayer, page > 0 and page or nil) or nil
				local how, value
				if entry then how, value = resolve(entry) end
				-- A slot kind fires its shadow slot; placed now unless combat starts (else it stays macro text). Shadow
				-- slots are per cell, so a paged cell's (none since Face.Routable sends them to the storage slot) stays
				-- macro text.
				local slotKind = entry and Actions and Actions.SLOT_KINDS[Actions.KindOf(entry)]
				if how == "text" and slotKind and not paged then
					local slot = Actions.ShadowSlot(code, cellLayer, entry.id)
					if not slot and writable then slot = Actions.Shadow(code, cellLayer, entry) end
					if slot then how, value = "action", slot end
				end
				keep = keep or slotKind and not paged
				local where = label .. (cellLayer == "T" and "" or "/" .. cellLayer) .. (page > 0 and " page " .. page or "")
				if how then byPage[page] = { how, value, entry.name, entry } end
				if entry and not how then parts[#parts + 1] = string.format("%s entry %s unavailable", where, tostring(entry.id)) end
			end
			-- A cell that no longer holds a slot kind gives its shadow slot back.
			if writable and not keep then Actions.ReleaseShadow(code, cellLayer) end
			routes[cellLayer] = next(byPage) and byPage or nil
		end
		local wants = ready and (next(routes) or faceMoved or command)
		local moved = enabled and wants
		-- The keys the router would take with the window closed: the crossbar keeps drawing them while it is open.
		Face.planKeys[i] = wants and key or nil
		local slot = moved and aim(router, actionBars, code, action, mods, unresolved)
		for cellLayer, layer in pairs(CELL_LAYER) do
			local byPage = moved and routes[cellLayer] or NONE
			local native = slot and Cells.Paged(code, cellLayer) and button(actionBars, CELL_BAR[cellLayer], slot)
			local ids = {}
			for page = 0, pages do
				local route, suffix = byPage[page], page > 0 and "-" .. page or ""
				local how = route and route[1]
				router:SetAttribute("ps-entry-" .. layer .. suffix, how == "text" and route[2] or nil)
				router:SetAttribute("ps-action-" .. layer .. suffix, how == "action" and route[2] or nil)
				router:SetAttribute("ps-ring-" .. layer .. suffix, how == "ring" and route[2] or nil)
				router:SetAttribute("ps-rotation-" .. layer .. suffix, how == "rotation" and route[2] or nil)
				router:SetAttribute("ps-click-" .. layer .. suffix, clickTarget(route, actionBars))
				ids[page] = page > 0 and native and storageId(page, native) or nil
				if page > 0 then router:SetAttribute("ps-page-" .. layer .. suffix, ids[page]) end
			end
			local planned = wants and routes[cellLayer] or NONE
			shadowOf[code .. "/" .. cellLayer] = planned[0] and planned[0][1] == "action" and planned[0][2] or nil
			-- A moved face action on the base layer is a routed cell too.
			local shown = next(byPage) and byPage or slot and cellLayer == "T" and faceMoved and { [0] = { "click", action } }
			local catcher = shown and slot and catcherFor(actionBars, code, cellLayer, slot) or catchers[code .. "/" .. cellLayer]
			if catcher then aimCatcher(catcher, shown or nil, actionBars, ids) end
		end
		header:SetAttribute("ps-key" .. i, moved and key or nil)
		header:SetAttribute("ps-cmd" .. i, moved and command or nil)
		-- An open ring binds A and B but the key that opened it.
		router:SetAttribute("ps-key", moved and key or nil)
		if moved then
			local cellParts = { command and key .. "=" .. command or nil }
			for _, cellLayer in ipairs(command and NONE or CELL_LAYERS) do
				local byPage, cell = routes[cellLayer] or NONE, cellLayer == "T" and key or key .. "/" .. cellLayer
				local base = byPage[0] and byPage[0][3] or cellLayer == "T" and faceMoved and action
				if base then cellParts[#cellParts + 1] = cell .. "=" .. base end
				-- A paged cell the same on every page reads as one.
				local first, same = byPage[1] and byPage[1][3], true
				for page = 2, pages do same = same and (byPage[page] and byPage[page][3]) == first end
				for page = 1, first and same and 1 or pages do
					local what = byPage[page] and byPage[page][3]
					if what then cellParts[#cellParts + 1] = cell .. (same and "" or "@" .. page) .. "=" .. what end
				end
			end
			for _, part in ipairs(cellParts) do short[#short + 1] = part end
			parts[#parts + 1] = string.format("%s(%s%s) %s", label, key, slot and ", slot " .. slot or "", table.concat(cellParts, " "))
		end
	end

	-- An override bar whose layer can't be resolved sends the routed keys back to native while it can be active.
	local native = ""
	for _, override in ipairs(OVERRIDES) do
		if unresolved[override.kind] then native = native .. override.condition end
	end
	local states = GUARD .. (native ~= "" and native .. " native; " or "") .. "routed"
	header:SetAttribute("ps-enabled", not not enabled)
	if states ~= driver then RegisterStateDriver(header, "face", states) end
	driver = states

	header:Execute(APPLY_SNIPPET)
	summary = (enabled and "routed " or "off ") .. (#short > 0 and table.concat(short, " ") or "nothing moved")
	-- Shown in /fct status: the keys go back to native while that bar can be up.
	for _, override in ipairs(OVERRIDES) do
		if enabled and unresolved[override.kind] then summary = summary .. ("; %s bar unresolved: moved actions pause while %s"):format(override.kind, override.condition) end
	end
	-- The bars can appear a few frames after the Gamepad UI turns on.
	if not actionBars and ns.Active() and retries < BAR_RETRIES and C_Timer.After then
		retries = retries + 1
		C_Timer.After(0, refresh)
	end
	if not actionBars then ns.debug("face: Gamepad action bars not found (gamepad UI off?)") end
	ns.debug("face %s: %s; states %s", enabled and "routed" or "off", #parts > 0 and table.concat(parts, " ") or "nothing moved", states)
end

-- A Lua error must not leave busy set (it would freeze the router until /reload). Each one goes to the debug log; the
-- first after a working apply also gets one chat line, and the next apply runs normally.
local failed
local function apply(ignorePanel)
	if busy or (ns.Actions and ns.Actions.Busy()) then return end
	busy = true
	local ok, err = pcall(applyNow, ignorePanel)
	busy = false
	if ok then
		failed = nil
		return
	end

	local message = tostring(err):match("^[^\n]*"):gsub("^.-([%w_]+%.lua:%d+:)", "%1")
	ns.debug("face apply failed: %s", tostring(err))
	if not failed then ns.log("button routing skipped an update after an error (/reload to retry): " .. message) end
	failed = true
end

-- A short state for /fct selftest, e.g. "routed PAD1=interact PAD3=jump PADDUP/L=jump, state routed".
function Face.State()
	local shown = 0
	for _, catcher in pairs(catchers) do
		if catcher:GetAttribute("ps-on") then shown = shown + 1 end
	end
	local shadow = ns.Actions and ns.Actions.ShadowState and ns.Actions.ShadowState() or "none"
	return string.format("%s, state %s, shadow %s, catchers %d", summary, tostring(header:GetAttribute("state-face")), shadow, shown)
end

-- Whether the routers hold their keys (the Gamepad UI on, cells to route, the panel closed or combat starting), as of
-- the last apply.
function Face.Routed() return not not header:GetAttribute("ps-enabled") end

-- The shadow action slot a routed cell fires, or nil (as of the last apply).
function Face.Slot(code, layer) return shadowOf[code .. "/" .. tostring(layer)] end

-- The routed cells of this character and pad whose entry fires from a shadow slot: { code, layer, id } each (a paddle
-- with a role and Healer mode cells fire none). Actions.lua gives them back their slots after lost settings.
function Face.ShadowNeeds()
	local list, out = cells(), {}
	for _, code in ipairs(CODES) do
		local carried = not PADDLES[code] or Face.PaddleFree(code)
		for _, layer in ipairs(CELL_LAYERS) do
			local entry = carried and not Cells.Paged(code, layer) and cellAt(list, code, layer)
			if entry and not entry.healer and not entry.native and ns.Actions.SLOT_KINDS[ns.Actions.KindOf(entry)] then out[#out + 1] = { code = code, layer = layer, id = entry.id } end
		end
	end
	return out
end

-- Every entry of this character a shadow slot could hold, in every profile, whatever this machine's pad, roles or
-- Healer mode: { code, layer, id, pad } each (pad: the profile id). A synced bars 6-8 slot is freed only when none of them wants its action (another
-- machine may play on that pad).
function Face.AllShadowNeeds()
	local char, out = Face.CharDB(), {}
	for pad, list in pairs(char and type(char.cells) == "table" and char.cells or {}) do
		for code, row in pairs(type(list) == "table" and list or {}) do
			for layer, entry in pairs(type(row) == "table" and row or {}) do
				if type(entry) == "table" and type(entry.id) == "string" and ns.Actions.SLOT_KINDS[ns.Actions.KindOf(entry)] then out[#out + 1] = { code = code, layer = layer, id = entry.id, pad = pad } end
			end
		end
	end
	return out
end

-- True while this key's router is held down and its press went to this layer (T/L/R/B); a stance or pet bar that
-- took the press, a state change and a stand-down all read false. Readable in combat. Glyphs presses its mirror by it.
function Face.Pressed(code, layer)
	for i, c in ipairs(CODES) do
		if c == code then return CELL_LAYER[layer] ~= nil and routers[i]:GetAttribute("ps-curlayer") == CELL_LAYER[layer] end
	end
	return false
end

-- The click catcher over a routed cell's crossbar slot, or nil while it has none.
function Face.Catcher(code, layer)
	local catcher = catchers[code .. "/" .. tostring(layer)]
	return catcher and catcher:GetAttribute("ps-on") and catcher or nil
end

-- For testers in /fct status: what the stance test reads now, beside the macro options and Blizzard's own rule, and
-- the stance bar's layer and page from its CVar.
function Face.FormLine()
	local function read(fn, ...)
		local ok, value = pcall(fn, ...)
		return ok and tostring(value) or "n/a"
	end
	local has = C_ActionBar and C_ActionBar.HasBonusActionBar
	local layer, page = overrideLayer("GamepadStanceBarOverride")
	return ("form: GetBonusBarOffset %s, [bonusbar] %s, [bonusbar:1/2/3/4/5] %s, HasBonusActionBar %s, stance bar on %s page %s"):format(
		read(GetBonusBarOffset), read(SecureCmdOptionParse, "[bonusbar] on"), read(SecureCmdOptionParse, "[bonusbar:1/2/3/4/5] on"),
		has and read(has) or "n/a", layer == false and "none" or tostring(layer), page and tostring(page) or "special")
end

local statusCommand = ns.commands.status
function ns.commands.status(args)
	if statusCommand then statusCommand(args) end
	ns.log(Face.FormLine())
end

-- Applies now when the pad is free, so the queue isn't used for nothing.
function refresh()
	if not InCombatLockdown() and ns.padFree() then return apply() end
	ns.whenPadFree("face router", apply)
end

-- The settings screen owns the pad while open.
ns.On("FCT_PANEL_OPEN", function() refresh() end)

-- /fct debug on|off adds or drops the per-press route line.
local debugCommand = ns.commands.debug
function ns.commands.debug(args)
	debugCommand(args)
	refresh()
end

-- Registered before the refresh handlers below, so they read the new cells.
local function dropCells()
	cellCache = nil
	views = setmetatable({}, WEAK)
end
ns.On("PLAYER_ENTERING_WORLD", dropCells)
ns.On("FCT_LAYOUT_CHANGED", dropCells)
ns.On("FCT_ACTIVE_CHANGED", dropCells)
ns.On("PLAYER_ENTERING_WORLD", refresh)
ns.On("FCT_ACTIVE_CHANGED", function()
	retries = 0
	refresh()
end)
-- Fires synchronously before the lockdown starts: the last chance to apply for the fight.
ns.On("FCT_COMBAT_START", function() if ns.padFree() then apply(true) end end)
-- Closing a Blizzard window clears its SetOverrideBinding(UIParent, false, key, "") masks, which can leave ours
-- masked too; binding again restores them (out of combat; in combat it waits for the end).
ns.On("FCT_PAD_FREE", function(free) if free then refresh() end end)
-- Actions.lua clears its spellbook cache first, then sends this.
ns.On("FCT_CATALOG_CHANGED", function(event)
	views = setmetatable({}, WEAK)
	local list = ns.Actions.TEXT_EVENTS[event] and cells()
	if list and next(list) then refresh() end
end)
ns.On("GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED", refresh)
ns.On("GAMEPAD_POSSESS_BAR_OVERRIDE_CHANGED", refresh)
-- "remap" only reports which config is applied; the router reads native key names either way.
ns.On("FCT_LAYOUT_CHANGED", function(reason) if reason ~= "remap" then refresh() end end)

-- A spec swap or a dragged spell changes what a native Healer mode cell casts, or whether it opens the ring at all:
-- re-route through the layout path when it does, once per frame, and in combat when it ends.
local slotsQueued, slotsAfterCombat
local function slotsChanged()
	slotsQueued = nil
	if InCombatLockdown() then
		slotsAfterCombat = true
		return
	end

	slotsAfterCombat = nil
	local list = cells()
	if list and liveKey(list) ~= routedLive then ns.Fire("FCT_LAYOUT_CHANGED", "layout") end
end
for _, event in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE" }) do
	ns.On(event, function()
		if slotsQueued then return end
		slotsQueued = true
		C_Timer.After(0, slotsChanged)
	end)
end
ns.On("PLAYER_REGEN_ENABLED", function() if slotsAfterCombat then slotsChanged() end end)
