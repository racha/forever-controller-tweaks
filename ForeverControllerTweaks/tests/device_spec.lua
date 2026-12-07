-- Stubbed WoW check of device selection with several pads (Steam virtual + physical): lua tests/device_spec.lua
local here = (arg and arg[0] or ""):match("^(.*)[/\\]") or "."
local dir = here .. "/.."

local now, active = 100, 1
local frames, tickers, lines = {}, {}, {}

local function newPad(name, vendorID, productID, labelStyle)
	local buttons = {}
	for i = 1, 22 do buttons[i] = false end
	return { name = name, vendorID = vendorID, productID = productID, labelStyle = labelStyle, rawButtons = buttons, rawAxes = {} }
end
-- 1 is the combined device: no raw state, as the DualSense run showed.
local pads = { [2] = newPad("Steam Virtual Gamepad", 0x28de, 0x11ff, "Letters"), [3] = newPad("DualSense", 0x054c, 0x0ce6, "Shapes") }
local ids = { 1, 2, 3 }

function CreateFrame()
	local f = { events = {} }
	function f:RegisterEvent(e) self.events[e] = true end
	function f:SetScript(name, fn) if name == "OnEvent" then self.onEvent = fn end end
	function f:Show() end
	function f:Hide() end
	frames[#frames + 1] = f
	return f
end
function print(msg) lines[#lines + 1] = msg end
function date() return "12:00:00 " end
function GetTime() return now end
function InCombatLockdown() return false end
function GetCVarBool() return false end
SlashCmdList = {}
Enum = { InputDeviceInterfaceType = { Mkb = 0, Gamepad = 1 } }
InputUtil = { IsGamepadUIEnabled = function() return true end }
C_Timer = { NewTicker = function(_, fn)
	local t = { fn = fn }
	function t:Cancel() self.cancelled = true end
	tickers[#tickers + 1] = t
	return t
end }
C_GamePad = {
	GetActiveDeviceID = function() return active end,
	GetCombinedDeviceID = function() return 1 end,
	GetAllDeviceIDs = function() return ids end,
	GetDeviceRawState = function(id)
		local pad = pads[id]
		if not pad then return nil end
		local copy = {}
		for k, v in pairs(pad) do copy[k] = v end
		return copy
	end,
	GetDeviceMappedState = function(id)
		local pad = pads[id]
		return { name = pad and pad.name or "combined", labelStyle = pad and pad.labelStyle or "Generic" }
	end,
}

local ns = {}
for _, file in ipairs({ "Core.lua", "Device.lua", "Profile.lua", "Layout.lua" }) do assert(loadfile(dir .. "/" .. file))("ForeverControllerTweaks", ns) end
-- Profiles are per character (Face.CharDB); Face.lua isn't loaded here.
ns.Face = { CharDB = function()
	ns.db.chars = ns.db.chars or {}
	ns.db.chars["Player-1-1"] = ns.db.chars["Player-1-1"] or {}
	return ns.db.chars["Player-1-1"], "Player-1-1"
end }

local deviceChanges = 0
ns.On("FCT_LAYOUT_CHANGED", function(reason) if reason == "device" then deviceChanges = deviceChanges + 1 end end)
local function fire(event, ...)
	for _, f in ipairs(frames) do
		if f.events[event] then f.onEvent(f, event, ...) end
	end
end
local function run()
	for _ = 1, 4 do
		now = now + 0.25
		for _, t in ipairs(tickers) do if not t.cancelled then t.fn() end end
	end
end
local function key() return ns.Device.Current() and ns.Device.Current().key end

ForeverControllerTweaksDB = { options = { debug = true } }
fire("ADDON_LOADED", "ForeverControllerTweaks")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")

-- First listed pad with a raw state; Steam's virtual pad is xbox through its Letters label style, SDL defaults.
local device = ns.Device.Current()
assert(device.key == "28de/11ff" and device.family == "xbox" and device.labelStyle == "Letters")
assert(device.raw.L1.button == 9 and device.raw.R1.button == 10 and device.raw.R2.axis == "RTrigger" and not device.hasPaddles)
local logged
for _, line in ipairs(ForeverControllerTweaksDB.debugLog) do logged = logged or line:find("name=Steam Virtual Gamepad vendor=28de product=11ff labelStyle=Letters", 1, true) end
assert(logged, "detection is in the debug log")

-- Input on the physical pad moves the addon to it; Steam mirroring the press keeps it there.
pads[3].rawButtons[1] = true
run()
assert(key() == "054c/0ce6" and ns.Device.Current().family == "playstation" and deviceChanges >= 2)
local changes = deviceChanges
pads[2].rawButtons[1] = true
run()
assert(key() == "054c/0ce6" and deviceChanges == changes, "both pressed: stays")
pads[3].rawButtons[1] = false
run()
assert(key() == "28de/11ff", "only the virtual pad pressed: moves back")
pads[2].rawButtons[1] = false

-- An active device with a raw state always wins.
active = 3
fire("GAME_PAD_ACTIVE_CHANGED", true)
pads[2].rawButtons[1] = true
run()
assert(key() == "054c/0ce6")
pads[2].rawButtons[1] = false
active = 1

-- The layout is the character's profile's, never the hardware entry's, whichever pad plays.
assert(ns.Layout.SetPreset("split"))
local P, DB = ns.Profile, ForeverControllerTweaksDB
local id = P.CurrentId()
assert(DB.chars["Player-1-1"].profiles[id].roles.L1 == "rightmod" and DB.devices["054c/0ce6"].roles == nil and DB.devices["28de/11ff"].roles == nil)
active = 3
fire("GAME_PAD_ACTIVE_CHANGED", true)
pads[2].rawButtons[1] = true
run()
pads[2].rawButtons[1] = false
assert(P.CurrentId() == id and ns.Layout.Roles().L1 == "rightmod", "another pad id: the same profile")
active = 1

-- Unknown vendor: its label style decides. Both earlier pads are unplugged.
pads[2], pads[3], pads[4] = nil, nil, newPad("8BitDo", 0x2dc8, 0x6001, "Shapes")
ids = { 1, 4 }
fire("GAME_PAD_CONNECTED")
assert(key() == "2dc8/6001" and ns.Device.Current().family == "playstation")
pads[4].labelStyle = "Reverse"
fire("GAME_PAD_ACTIVE_CHANGED", true)
assert(ns.Device.Current().family == "switch")

-- With the shared stubs: 0/1-based raw tables, learn rejection and cancel, and an unknown pad that needs setup.
local harness = dofile(here .. "/wow.lua")

-- held = 0-based raw button index, whatever base the pad's tables use.
local function learnPress(H, pad, phys, held, base)
	H.slash("learn " .. phys)
	H.run(0.2)
	pad.rawButtons[held + base] = true
	H.run(0.8)
	pad.rawButtons[held + base] = false
	H.run(0.2)
end

for _, base in ipairs({ 0, 1 }) do
	local H = harness(dir, { pads = {} })
	local pad = H.newPad("Base " .. base, 0x054c, 0x0ce6, base)
	H.pads[1] = pad
	H.login()
	local Dev = H.ns.Device
	assert(Dev.RawBase() == base)
	learnPress(H, pad, "R1", 11, base)
	assert(H.said("R1 learned: raw button 11") and Dev.Current().raw.R1.button == 11, "base " .. base)

	-- Raw 9 is L1's: holding it for R1 is rejected, and both keep their inputs.
	learnPress(H, pad, "R1", 9, base)
	assert(H.said("that input already drives L1") and Dev.Current().raw.R1.button == 11 and Dev.Current().raw.L1.button == 9)
	assert(Dev.LearnCancel() and H.said("learn R1: cancelled"), "learning goes on after a rejection")
	assert(not Dev.LearnCancel(), "nothing left to cancel")
end

-- An unknown pad needs setup: nothing is written until it is learned (or detected).
local H = harness(dir, { pads = {} })
local unknown = H.newPad("Cheap Pad", 0x2dc8, 0x6001, 1)
unknown.labelStyle = "Generic"
H.pads[1] = unknown
local changes = 0
H.login()
H.ns.On("FCT_LAYOUT_CHANGED", function(reason) if reason ~= "remap" then changes = changes + 1 end end)
assert(H.ns.Device.NeedsSetup() and H.ns.Remap.State() == "needsSetup")
assert(H.ns.Layout.SetPreset("split"))
H.run()
assert(next(H.configs) == nil and H.ns.Remap.State() == "needsSetup", "no guessed config written")
learnPress(H, unknown, "L1", 9, 1)
assert(not H.ns.Device.NeedsSetup() and H.ns.db.devices["2dc8/6001"].confirmed and changes >= 2)
H.run()
assert(H.configs["2dc8/6001"] and H.ns.Remap.State() == "ours", "confirmed by learning: the layout applies")

-- A 0-based device list (as the raw tables can be) with the active device id giving no raw state: the pad at [0]
-- still resolves.
do
	local H0 = harness(dir, { pads = { [5] = harness(dir).newPad("Xbox Wireless Controller", 0x045e, 0x0b13) } })
	C_GamePad.GetActiveDeviceID = function() return 7 end
	C_GamePad.GetAllDeviceIDs = function() return { [0] = 5 } end
	H0.login()
	local device = H0.ns.Device.Current()
	assert(device and device.key == "045e/0b13" and device.deviceID == 5, "a pad listed at index 0 resolves")
	local report = table.concat(H0.ns.Device.Report(), "\n")
	assert(report:find("list {0=5}", 1, true) and report:find("device 5: raw ok name=Xbox Wireless Controller vendor=045e product=0b13", 1, true) and report:find("resolved: 045e/0b13", 1, true), "report: the list, the pad's raw state, the result")
end

-- No device gives a raw state (the game only maps it): nothing resolves, and /fct selftest says per device why.
do
	local H1 = harness(dir, { pads = { [5] = harness(dir).newPad("Xbox Wireless Controller", 0x045e, 0x0b13) } })
	C_GamePad.GetDeviceRawState = function() return nil end
	C_GamePad.GetDeviceMappedState = function(id) if id == 5 then return { name = "Xbox Wireless Controller", labelStyle = "Letters", buttonCount = 32 } end end
	H1.login()
	assert(H1.ns.Device.Current() == nil and H1.ns.Device.Refresh() == nil, "no raw state anywhere: no device")
	H1.slash("selftest")
	assert(H1.said("selftest: device 5: raw none; mapped name=Xbox Wireless Controller labelStyle=Letters buttons=32") and H1.said("selftest: resolved: none"), "selftest prints each device's raw and mapped state")
end

-- /fct buttons: a raw button prints once on its down edge with the game key it mapped to, a key prints as keyboard,
-- combat refuses, and it ends after 10 s.
do
	local HB = harness(dir)
	local create = CreateFrame
	function CreateFrame(...)
		local f = create(...)
		function f:EnableKeyboard(on) self.keyboard = on end
		function f:EnableGamePadButton(on) self.pad = on end
		function f:SetPropagateKeyboardInput(on) self.propagate = on end
		return f
	end
	local pad = HB.pads[1]
	pad.buttons = {}
	for i = 1, 32 do pad.buttons[i] = false end
	C_GamePad.GetDeviceMappedState = function(id) return id == 1 and { labelStyle = "Shapes", buttons = HB.copy(pad.buttons) } end
	C_GamePad.ButtonIndexToBinding = function(index) return index == 15 and "PADPADDLE1" or "PAD" .. index end
	HB.login()

	HB.combat = true
	HB.slash("buttons")
	assert(HB.said("buttons: out of combat only%.") and not HB.said("press each button"), "combat refuses")
	HB.combat = false

	HB.slash("buttons")
	assert(HB.said("buttons: press each button now %(10 s%)%."))
	local frame = HB.frames[#HB.frames]
	assert(frame.keyboard and frame.pad and frame.propagate and frame.shown)
	pad.rawButtons[17], pad.buttons[16] = true, true
	HB.run(1)
	assert(HB.count("buttons: raw button 16 %-> PADPADDLE1$") == 1, "held: printed once")
	pad.rawButtons[17], pad.buttons[16] = false, false
	pad.rawButtons[21] = true
	HB.run(0.2)
	pad.rawButtons[21] = false
	assert(HB.said("buttons: raw button 20 %-> %(nothing%)$"))
	frame.scripts.OnKeyDown(frame, "ENTER")
	frame.scripts.OnKeyDown(frame, "LSHIFT")
	frame.scripts.OnKeyDown(frame, "F13")
	frame.scripts.OnGamePadButtonDown(frame, "PAD6")
	assert(HB.said("buttons: key F13 %(keyboard%)$") and HB.said("buttons: game key PAD6$") and not HB.said("ENTER") and not HB.said("LSHIFT"))
	HB.run(9)
	assert(HB.said("buttons: done%.$") and not frame.shown and not frame.keyboard and not frame.pad, "stops after 10 s")
	pad.rawButtons[17] = true
	HB.run(0.2)
	assert(HB.count("buttons: raw button 16") == 1, "nothing after the stop")
	CreateFrame = create
end

io.stdout:write("device_spec: all checks passed\n")
