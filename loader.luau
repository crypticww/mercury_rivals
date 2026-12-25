local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local env = getgenv()
if env.__MercuryStop then pcall(env.__MercuryStop) end
local Repo = "https://raw.githubusercontent.com/crypticww/mercury-lib/main/"
local Library, ThemeManager, SaveManager = loadstring(game:HttpGet(Repo .. "loader.lua"))(Repo)
local Options, Toggles = Library.Options, Library.Toggles
env.__MercuryStop = function() Library:Unload() end
local Window = Library:CreateWindow({ Title = "Mercury", Footer = "Rivals", ToggleKeybind = Enum.KeyCode.RightControl })
local Tabs = {
	Aim = Window:AddTab({ Name = "Aim", Icon = "crosshair", SubTabs = true }),
	Visuals = Window:AddTab({ Name = "Visuals", Icon = "eye", SubTabs = true }),
	ESP = Window:AddTab("ESP", "box"),
	Mods = Window:AddTab("Mods", "zap"),
	Player = Window:AddTab("Player", "user"),
	Experimental = Window:AddTab("Experimental", "skull"),
	Notifications = Window:AddTab({ Name = "Notifications", Icon = "bell", SubTabs = true }),
	Misc = Window:AddTab({ Name = "Misc", Icon = "ellipsis", SubTabs = true }),
	Settings = Window:AddTab("Settings", "settings"),
}
local Assist = Tabs.Aim:AddSubTab("Aim Assist", "crosshair")
local Sticky = Tabs.Aim:AddSubTab("Sticky Aim", "lock")
local Silent = Tabs.Aim:AddSubTab("Silent Aim", "target")
local Trig = Tabs.Aim:AddSubTab("Triggerbot", "mouse-pointer-click")
local Config = Tabs.Aim:AddSubTab("Settings", "sliders-horizontal")
local WorldTab = Tabs.Visuals:AddSubTab("World", "globe")
local WeaponTab = Tabs.Visuals:AddSubTab("Weapon", "swords")
local syncShotHook, applyStats, syncSpeed, drawEsp
local server = {}
local PARTS = { "Head", "Torso", "Closest" }
local function curve(...) return { Text = "Pull by distance", MaxX = 400, MaxY = 1, Rounding = 2, Default = { ... },
	Tooltip = "X: pixels from the target. Y: pull strength (1 = snap). Drag points, click to add, right click to remove" } end
local Main = Assist:AddLeftGroupbox("Aim Assist", "crosshair")
Main:AddToggle("Aim", { Text = "Enabled" }):AddKeyPicker("AimKey", { Default = "MB2", Mode = "Hold", Text = "Aim Assist" })
Main:AddDropdown("Part", { Text = "Aim part", Values = PARTS, Default = "Head" })
Main:AddSlider("Fov", { Text = "FOV", Default = 150, Min = 20, Max = 600, Suffix = "px" })
Main:AddGraph("Speed", curve({ 0, 0.06 }, { 50, 0.12 }, { 150, 0.17 }, { 300, 0.22 }, { 400, 0.25 }))
Main:AddSlider("Pred", { Text = "Prediction", Default = 0, Min = 0, Max = 300, Suffix = "ms" })
Main:AddSlider("Scale", { Text = "Mouse scale", Default = 1.44, Min = 0.1, Max = 4, Rounding = 2, Suffix = "x",
	Tooltip = "Measured at FOV 100 on one account's sensitivity (1.44); raise it if aim undershoots, lower it if it overshoots. Sticky Aim only starts from this and then measures the real value" })
local Human = Assist:AddRightGroupbox("Humanize", "user")
Human:AddSlider("Reaction", { Text = "Reaction delay", Default = 150, Min = 0, Max = 400, Suffix = "ms" })
Human:AddSlider("Jitter", { Text = "Jitter", Default = 0.8, Min = 0, Max = 4, Rounding = 1, Suffix = "px" })
Human:AddSlider("Curve", { Text = "Path curve", Default = 15, Min = 0, Max = 50, Suffix = "%" })
Human:AddSlider("Over", { Text = "Overshoot chance", Default = 20, Min = 0, Max = 100, Suffix = "%" })
Human:AddSlider("Spread", { Text = "Aim point spread", Default = 30, Min = 0, Max = 80, Suffix = "%" })
local PRESETS = {
	Off = { Reaction = 0, Jitter = 0, Curve = 0, Over = 0, Spread = 0 },
	Light = { Reaction = 80, Jitter = 0.4, Curve = 8, Over = 10, Spread = 15 },
	Natural = { Reaction = 150, Jitter = 0.8, Curve = 15, Over = 20, Spread = 30 },
	Heavy = { Reaction = 260, Jitter = 1.5, Curve = 30, Over = 40, Spread = 50 },
}
Human:AddSegmented("Preset", {
	Text = "Preset", Values = { "Off", "Light", "Natural", "Heavy" }, Default = "Natural",
	Callback = function(Name)
		for Id, Value in PRESETS[Name] do Options[Id]:SetValue(Value) end
	end,
})
local Lock = Sticky:AddLeftGroupbox("Sticky Aim", "lock")
Lock:AddToggle("Sticky", { Text = "Enabled" }):AddKeyPicker("StickyKey", { Default = "Z", Mode = "Toggle", Text = "Sticky Aim" })
Lock:AddDropdown("StickyPart", { Text = "Aim part", Values = PARTS, Default = "Head" })
Lock:AddSlider("StickyFov", { Text = "Lock-on FOV", Default = 200, Min = 20, Max = 600, Suffix = "px" })
Lock:AddSlider("StickyBreak", { Text = "Break distance", Default = 500, Min = 100, Max = 1000, Suffix = "px",
	Tooltip = "The lock drops if the target drifts farther than this from the crosshair" })
Lock:AddSlider("StickyGrace", { Text = "Wall grace", Default = 400, Min = 0, Max = 3000, Suffix = "ms",
	Tooltip = "How long the lock survives with the target behind a wall" })
Lock:AddSlider("StickySmooth", { Text = "Smoothness", Default = 4, Min = 1, Max = 60, Tooltip = "1 = fastest, higher = slower and smoother" })
Lock:AddSlider("StickyFollow", { Text = "Stickiness", Default = 100, Min = 0, Max = 100, Suffix = "%",
	Tooltip = "Copies the target's own movement, so the aim does not trail behind it. 0 = smoothed pull only" })
Lock:AddSlider("StickyPred", { Text = "Prediction", Default = 0, Min = 0, Max = 300, Suffix = "ms" })
local Quiet = Silent:AddLeftGroupbox("Silent Aim", "target")
Quiet:AddToggle("Silent", { Text = "Enabled", Callback = function() syncShotHook() end,
	Tooltip = "Redirects your shot to the target inside the FOV. Tested on range dummies, not on players" })
	:AddKeyPicker("SilentKey", { Default = "X", Mode = "Always", Text = "Silent Aim" })
Quiet:AddDropdown("SilentPart", { Text = "Aim part", Values = PARTS, Default = "Head" })
Quiet:AddSlider("SilentFov", { Text = "FOV", Default = 150, Min = 20, Max = 600, Suffix = "px",
	Tooltip = "Only shots fired with a target this close to the crosshair are redirected. Tested up to 200px" })
Quiet:AddSlider("SilentChance", { Text = "Hit chance", Default = 100, Min = 1, Max = 100, Suffix = "%",
	Tooltip = "Chance per shot that it is redirected" })
local manip = Quiet:AddToggle("Manip", { Text = "Manipulation", Risky = true,
	Tooltip = "Very obvious. Shoots through walls and around corners. \"Manipulated\" shows while it has a target" })
manip:AddGradientPicker("ManipGradient", { Title = "\"Manipulated\" color",
	Default = { Color3.fromRGB(255, 130, 130), Color3.fromRGB(190, 90, 255) } })
local manipLabel = manip:AddSettings()
manipLabel:AddDropdown("ManipFont", { Text = "Font", Values = { "UI", "System", "Plex", "Monospace" }, Default = "Plex" })
manipLabel:AddSlider("ManipSize", { Text = "Text size", Default = 16, Min = 10, Max = 40, Suffix = "px" })
manipLabel:AddSlider("ManipX", { Text = "Position X", Default = 0, Min = -600, Max = 600, Suffix = "px" })
manipLabel:AddSlider("ManipY", { Text = "Position Y", Default = 24, Min = -400, Max = 400, Suffix = "px" })
manipLabel:AddSlider("ManipScroll", { Text = "Gradient scroll", Default = 0, Min = 0, Max = 3, Rounding = 1, Suffix = "/s" })
local manipBox = Quiet:AddDependencyBox()
manipBox:AddSlider("ManipRange", { Text = "Range", Default = 16, Min = 5, Max = 16, Suffix = " studs",
	Tooltip = "How far from you a shot may start. The server rejects more than about 16" })
manipBox:SetupDependencies({ { Toggles.Manip, true } })
local Shoot = Trig:AddLeftGroupbox("Triggerbot", "mouse-pointer-click")
Shoot:AddToggle("Trigger", { Text = "Enabled",
	Tooltip = "Shoots when a target is under your crosshair or Silent Aim has one (guns without projectiles). Set the key to Hold to fire only while aiming" })
	:AddKeyPicker("TriggerKey", { Default = "MB2", Mode = "Always", Text = "Triggerbot" })
Shoot:AddDropdown("TriggerPart", { Text = "Shoot at", Values = { "Any", "Head", "Body" }, Default = "Any",
	Tooltip = "For your crosshair. Silent Aim targets use its own aim part" })
Shoot:AddToggle("AntiKatana", { Text = "Anti Katana", Default = true,
	Tooltip = "Holds fire on an enemy who is deflecting, and stops Silent Aim redirecting into them" })
local Timing = Trig:AddRightGroupbox("Humanize", "user")
Timing:AddSlider("TrigDelay", { Text = "Reaction delay", Default = 160, Min = 0, Max = 500, Suffix = "ms" })
Timing:AddSlider("TrigVary", { Text = "Random extra delay", Default = 70, Min = 0, Max = 300, Suffix = "ms",
	Tooltip = "Usually small, now and then large. The whole delay is shorter on a target you just shot" })
Timing:AddSlider("TrigChance", { Text = "React chance", Default = 93, Min = 50, Max = 100, Suffix = "%",
	Tooltip = "Chance it reacts at all when a target crosses your crosshair" })
Timing:AddSlider("TrigLinger", { Text = "Let-go delay", Default = 90, Min = 0, Max = 300, Suffix = "ms",
	Tooltip = "How long it keeps holding after the target leaves" })
Timing:AddSlider("TrigBurst", { Text = "Burst length", Default = 400, Min = 0, Max = 1500, Suffix = "ms",
	Tooltip = "Automatic guns, different every burst. 0 = hold while on target" })
Timing:AddSlider("TrigPause", { Text = "Pause between shots", Default = 120, Min = 0, Max = 600, Suffix = "ms",
	Tooltip = "After each click or burst, different every time" })
local TRIGGER_PRESETS = {
	Off = { TrigDelay = 0, TrigVary = 0, TrigChance = 100, TrigLinger = 0, TrigBurst = 0, TrigPause = 0 },
	Light = { TrigDelay = 90, TrigVary = 40, TrigChance = 98, TrigLinger = 50, TrigBurst = 600, TrigPause = 70 },
	Natural = { TrigDelay = 160, TrigVary = 70, TrigChance = 93, TrigLinger = 90, TrigBurst = 400, TrigPause = 120 },
	Heavy = { TrigDelay = 240, TrigVary = 120, TrigChance = 85, TrigLinger = 140, TrigBurst = 250, TrigPause = 200 },
}
Timing:AddSegmented("TrigPreset", {
	Text = "Preset", Values = { "Off", "Light", "Natural", "Heavy" }, Default = "Natural",
	Callback = function(Name)
		for Id, Value in TRIGGER_PRESETS[Name] do Options[Id]:SetValue(Value) end
	end,
})
local Targets = Config:AddLeftGroupbox("Targets", "users")
Targets:AddToggle("Players", { Text = "Players", Default = true })
Targets:AddToggle("Dummies", { Text = "Practice dummies", Default = true })
Targets:AddToggle("Team", { Text = "Team check", Default = true })
Targets:AddToggle("Wall", { Text = "Wall check", Default = true })
Targets:AddSlider("Dist", { Text = "Max distance", Default = 500, Min = 50, Max = 2000, Suffix = " studs" })
local Visuals = Config:AddRightGroupbox("FOV circles", "eye")
local CIRCLES = { "Circle", "StickyCircle", "SilentCircle" }
local function circleUI(id, text, from, to)
	local toggle = Visuals:AddToggle(id, { Text = text, Default = true })
	toggle:AddGradientPicker(id .. "Gradient", { Title = text .. " gradient", Default = { from, to } })
	local more = toggle:AddSettings()
	more:AddSlider(id .. "Thick", { Text = "Thickness", Default = 1.5, Min = 1, Max = 8, Rounding = 1, Suffix = "px" })
	more:AddSlider(id .. "Fill", { Text = "Fill", Default = 0, Min = 0, Max = 100, Suffix = "%" })
	more:AddSlider(id .. "Spin", { Text = "Gradient spin", Default = 0, Min = 0, Max = 360, Suffix = "°/s" })
end
circleUI("Circle", "Aim Assist", Color3.new(1, 1, 1), Color3.fromRGB(160, 160, 190))
circleUI("StickyCircle", "Sticky Aim", Color3.fromRGB(120, 220, 255), Color3.fromRGB(110, 130, 255))
circleUI("SilentCircle", "Silent Aim", Color3.fromRGB(255, 130, 130), Color3.fromRGB(190, 90, 255))
local Light = WorldTab:AddLeftGroupbox("Lighting", "sun")
local overrides = {}
local function override(inst, prop, toggle, get)
	table.insert(overrides, { inst = inst, prop = prop, toggle = toggle, get = get })
end
local function revealed(box, toggle, id, info)
	local dep = box:AddDependencyBox()
	dep:AddSlider(id, info)
	dep:SetupDependencies({ { Toggles[toggle], true } })
end
local function lightSlider(id, prop, text, info)
	Light:AddToggle(id, { Text = text })
	info.Text, info.Compact = "Value", true
	revealed(Light, id, id .. "Value", info)
	override(Lighting, prop, id, function() return Options[id .. "Value"].Value end)
end
local function lightColor(id, prop, text, default)
	Light:AddToggle(id, { Text = text }):AddColorPicker(id .. "Color", { Default = default, Title = text, Transparency = false })
	override(Lighting, prop, id, function() return Options[id .. "Color"].Value end)
end
lightSlider("Clock", "ClockTime", "Clock time", { Default = 14, Min = 0, Max = 24, Rounding = 1, Suffix = "h" })
lightSlider("Bright", "Brightness", "Brightness", { Default = 2, Min = 0, Max = 10, Rounding = 1 })
lightSlider("Exposure", "ExposureCompensation", "Exposure", { Default = 0, Min = -3, Max = 3, Rounding = 2 })
lightColor("Ambient", "Ambient", "Ambient", Color3.fromRGB(150, 130, 200))
lightColor("Outdoor", "OutdoorAmbient", "Outdoor ambient", Color3.fromRGB(150, 130, 200))
lightColor("Fog", "FogColor", "Fog", Color3.fromRGB(150, 160, 190))
revealed(Light, "Fog", "FogDistance", { Text = "Distance", Default = 500, Min = 50, Max = 3000, Suffix = " studs", Compact = true })
override(Lighting, "FogEnd", "Fog", function() return Options.FogDistance.Value end)
local Grade = WorldTab:AddRightGroupbox("Color Correction", "palette")
Grade:AddToggle("Grade", { Text = "Enabled" })
for _, name in { "Saturation", "Brightness", "Contrast" } do
	Grade:AddSlider("Grade" .. name, { Text = name, Default = 0, Min = -1, Max = 1, Rounding = 2 })
end
local Cam = WorldTab:AddRightGroupbox("Camera", "camera")
local fovBase, fovFix = 0, 1
Cam:AddToggle("FovChanger", { Text = "FOV changer", Callback = function() fovBase, fovFix = 0, 1 end })
revealed(Cam, "FovChanger", "CamFov", { Text = "FOV", Default = 110, Min = 30, Max = 120, Suffix = "°" })
Cam:AddToggle("Stretch", { Text = "Stretched resolution" })
revealed(Cam, "Stretch", "StretchScale", { Text = "Height", Default = 0.75, Min = 0.5, Max = 1.5, Rounding = 2, Suffix = "x",
	Tooltip = "Below 1 = wider, above 1 = taller" })
;(function()
	local Gfx = WorldTab:AddLeftGroupbox("Graphics", "gauge")
	local NONE = {}
	local KEEP = { [Enum.Material.SmoothPlastic] = true, [Enum.Material.Neon] = true, [Enum.Material.Glass] = true,
		[Enum.Material.ForceField] = true }
	local stores = { NoTextures = {}, NoEffects = {}, FarDetails = {} }
	local small = {}
	local function set(store, inst, prop, value)
		local old = inst[prop]
		if old == value then return end
		local saved = store[inst]
		if not saved then saved = {} store[inst] = saved end
		if saved[prop] == nil then saved[prop] = old == nil and NONE or old end
		inst[prop] = value
	end
	local function restore(store, inst)
		for prop, value in store[inst] do
			if value == NONE then value = nil end
			pcall(function() inst[prop] = value end)
		end
		store[inst] = nil
	end
	local function living(inst)
		local model = inst:FindFirstAncestorOfClass("Model")
		while model do
			if model:FindFirstChildOfClass("Humanoid") then return true end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return inst:FindFirstAncestor("ViewModels") ~= nil
	end
	local apply = {
		NoTextures = function(d, store)
			if d:IsA("Texture") or d:IsA("Decal") then
				if not living(d) then set(store, d, "Transparency", 1) end
			elseif d:IsA("BasePart") and not d:IsA("Terrain") and not KEEP[d.Material] and not living(d) then
				if not d.CustomPhysicalProperties then set(store, d, "CustomPhysicalProperties", PhysicalProperties.new(d.Material)) end
				set(store, d, "Material", Enum.Material.SmoothPlastic)
			end
		end,
		NoEffects = function(d, store)
			if d:IsA("ParticleEmitter") then
				set(store, d, "Enabled", false)
				set(store, d, "Lifetime", NumberRange.new(0))
				d:Clear()
			elseif d:IsA("Beam") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
				set(store, d, "Enabled", false)
			end
		end,
		FarDetails = function(d)
			if d:IsA("BasePart") and d.Anchored and not d:IsA("Terrain") then
				local size = d.Size
				if size.X < 4 and size.Y < 4 and size.Z < 4 and not living(d) then small[d] = true end
			end
		end,
	}
	local function cull()
		local eye, range, store = Workspace.CurrentCamera.CFrame.Position, Options.FarDistance.Value, stores.FarDetails
		for part in small do
			if part.Parent == nil then
				small[part], store[part] = nil, nil
			elseif (part.Position - eye).Magnitude > range then
				set(store, part, "LocalTransparencyModifier", 1)
			elseif store[part] then
				restore(store, part)
			end
		end
	end
	local function switch(name, on)
		local store = stores[name]
		if on then
			for _, d in Workspace:GetDescendants() do pcall(apply[name], d, store) end
		else
			for inst in store do restore(store, inst) end
			if name == "FarDetails" then table.clear(small) end
		end
	end
	local quality
	local function lowQuality(on)
		local rendering = settings().Rendering
		if on then
			quality = quality or rendering.QualityLevel
			rendering.QualityLevel = Enum.QualityLevel.Level01
		elseif quality then
			rendering.QualityLevel, quality = quality, nil
		end
	end
	Gfx:AddToggle("LowQuality", { Text = "Low render quality", Callback = lowQuality,
		Tooltip = "The biggest boost: Roblox's lowest graphics level" })
	Gfx:AddToggle("NoTextures", { Text = "No textures", Callback = function(on) switch("NoTextures", on) end,
		Tooltip = "Plain colors on the map; players and your gun keep theirs" })
	Gfx:AddToggle("NoEffects", { Text = "No particles & trails", Callback = function(on) switch("NoEffects", on) end,
		Tooltip = "Also hides tracers and projectile trails" })
	Gfx:AddToggle("NoShadows", { Text = "No shadows" })
	override(Lighting, "GlobalShadows", "NoShadows", function() return false end)
	Gfx:AddToggle("FarDetails", { Text = "Hide far details", Callback = function(on) switch("FarDetails", on) end,
		Tooltip = "Hides small map pieces beyond the distance" })
	revealed(Gfx, "FarDetails", "FarDistance", { Text = "Distance", Default = 100, Min = 30, Max = 500, Suffix = " studs",
		Compact = true })
	Library:GiveSignal(Workspace.DescendantAdded:Connect(function(d)
		for name, fn in apply do
			if Toggles[name].Value then pcall(fn, d, stores[name]) end
		end
	end))
	local since, purge = 0, 0
	Library:GiveSignal(RunService.Heartbeat:Connect(function(dt)
		since += dt
		if since < 0.25 then return end
		since, purge = 0, purge + 1
		if Toggles.FarDetails.Value then cull() end
		if purge % 20 == 0 then
			for _, store in stores do
				for inst in store do
					if inst.Parent == nil then store[inst] = nil end
				end
			end
		end
	end))
	Library:OnUnload(function()
		for name in stores do switch(name, false) end
		lowQuality(false)
	end)
end)()
local ItemLibrary = require(ReplicatedStorage.Modules.ItemLibrary)
local CosmeticLibrary = require(ReplicatedStorage.Modules.CosmeticLibrary)
local function cosmetics(kind, gun)
	local list = {}
	for name, c in CosmeticLibrary.Cosmetics do
		if c.Type == kind and (not gun or c.ItemName == gun and ItemLibrary.ViewModels[name]) and not name:find("DEBUG") then
			table.insert(list, name)
		end
	end
	table.sort(list)
	table.insert(list, 1, "Default")
	return list
end
local guns = {}
for name in ItemLibrary.Items do table.insert(guns, name) end
table.sort(guns)
local picks, loading = {}, false
local function showGun()
	local gun = Options.SkinGun.Value
	if not gun then return end
	local pick = picks[gun] or {}
	loading = true
	Options.Skin:SetValues(cosmetics("Skin", gun))
	Options.Skin:SetValue(pick.skin or "Default")
	Options.Wrap:SetValue(pick.wrap or "Default")
	loading = false
end
local function choose(field, value)
	local gun = Options.SkinGun.Value
	if loading or not gun then return end
	picks[gun] = picks[gun] or {}
	picks[gun][field] = value ~= "Default" and value or nil
	loading = true
	Options.SkinData:SetValue(HttpService:JSONEncode(picks))
	loading = false
end
local Looks = WeaponTab:AddLeftGroupbox("Skins & wraps", "brush")
Looks:AddDropdown("SkinGun", { Text = "Weapon", Values = guns, Default = 1, Searchable = true, Callback = function() if Options.Skin then showGun() end end,
	Tooltip = "Follows the weapon you are holding" })
Looks:AddDropdown("Skin", { Text = "Skin", Values = { "Default" }, Default = 1, Searchable = true,
	Callback = function(v) choose("skin", v) end })
Looks:AddDropdown("Wrap", { Text = "Wrap", Values = cosmetics("Wrap"), Default = 1, Searchable = true,
	Callback = function(v) choose("wrap", v) end, Tooltip = "Hidden while the game's 'Wraps Disabled' setting is on" })
Looks:AddInput("SkinData", { Text = "Skin data", Visible = false, Callback = function(text)
	if loading then return end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, text)
	if ok and type(data) == "table" then
		picks = data
		showGun()
	end
end })
showGun()
local Preview = WeaponTab:AddGroupbox({ Side = "Right", Name = "Preview", IconName = "scan-eye", PopOut = true, PopOutWidth = 300 })
Preview:AddViewport("SkinPreview", { Height = 170, Interactive = true, Clone = false })
local caption = Preview:AddLabel("", true)
local Model = WeaponTab:AddRightGroupbox("Viewmodel", "move")
Model:AddToggle("Viewmodel", { Text = "Enabled" })
for _, axis in { "X", "Y", "Z" } do
	Model:AddSlider("Vm" .. axis, { Text = axis, Default = 0, Min = -3, Max = 3, Rounding = 2, Suffix = " studs" })
end
for _, axis in { "Yaw", "Pitch", "Roll" } do
	Model:AddSlider("Vm" .. axis, { Text = axis, Default = 0, Min = -180, Max = 180, Suffix = "°" })
end
;(function()
	local Chams = WeaponTab:AddLeftGroupbox("Chams", "pipette")
	local held = {}
	local shelved = {}
	local function theirs(inst, prop)
		local props = held[inst]
		if not props then props = {} held[inst] = props end
		local h, now = props[prop], inst[prop]
		if not h then
			props[prop] = { game = now, ours = now }
			return now
		end
		if now ~= h.ours then h.game, h.ours = now, now end
		return h.game
	end
	local function put(inst, prop, value)
		theirs(inst, prop)
		if inst[prop] ~= value then inst[prop] = value end
		held[inst][prop].ours = inst[prop]
	end
	local function release()
		for inst, props in held do
			for prop, h in props do
				pcall(function()
					if inst[prop] == h.ours then inst[prop] = h.game end
				end)
			end
		end
		for appearance, parent in shelved do pcall(function() appearance.Parent = parent end) end
		table.clear(held)
		table.clear(shelved)
	end
	local MATERIALS = { "Original", "ForceField", "Neon", "Glass", "SmoothPlastic", "Metal", "Foil" }
	local function controls(id, label, color)
		Chams:AddToggle(id, { Text = label, Callback = release })
		local dep = Chams:AddDependencyBox()
		dep:AddToggle(id .. "Paint", { Text = "Color", Default = true, Callback = release })
			:AddColorPicker(id .. "Color", { Default = color, Title = label .. " color", Transparency = false })
		dep:AddDropdown(id .. "Material", { Text = "Material", Values = MATERIALS, Default = "ForceField", Callback = release })
		dep:AddSlider(id .. "Fade", { Text = "Transparency", Default = 0, Min = 0, Max = 100, Suffix = "%", Compact = true })
		dep:SetupDependencies({ { Toggles[id], true } })
	end
	controls("ChamGun", "Gun", Color3.fromRGB(170, 90, 255))
	controls("ChamHand", "Hands", Color3.fromRGB(255, 80, 120))
	Chams:AddToggle("Blink", { Text = "Blink", Callback = release, Tooltip = "Fades your gun and hands in and out" })
	local blinking = Chams:AddDependencyBox()
	blinking:AddSlider("BlinkIntensity", { Text = "Intensity", Default = 100, Min = 10, Max = 100, Suffix = "%", Compact = true })
	blinking:AddSlider("BlinkSpeed", { Text = "Speed", Default = 2, Min = 0.5, Max = 10, Rounding = 1, Suffix = "/s", Compact = true })
	blinking:SetupDependencies({ { Toggles.Blink, true } })
	local function dress(d, pulse, blink)
		local isPart = d:IsA("BasePart")
		local skin = d:IsA("Decal")
		if not (isPart or skin or d:IsA("SpecialMesh") or d:IsA("SurfaceAppearance")) then return end
		local part = isPart and d or d.Parent
		local id = part:FindFirstAncestor("ItemVisual") and "ChamGun" or "ChamHand"
		local on = Toggles[id].Value
		if not (on or blink) or theirs(part, "Transparency") >= 1 then return end
		local paint = on and Toggles[id .. "Paint"].Value
		local material = on and Options[id .. "Material"].Value
		local plain = paint or (material and material ~= "Original")
		local floor = on and Options[id .. "Fade"].Value / 100 or 0
		local function faded(base)
			base = math.max(base, floor)
			return base + (1 - base) * pulse
		end
		if isPart then
			put(d, "Transparency", faded(theirs(d, "Transparency")))
			if paint then put(d, "Color", Options[id .. "Color"].Value) end
			if material and material ~= "Original" then put(d, "Material", Enum.Material[material]) end
			if plain and d:IsA("MeshPart") then put(d, "TextureID", "") end
		elseif skin then
			put(d, "Transparency", plain and 1 or faded(theirs(d, "Transparency")))
		elseif plain then
			if d:IsA("SpecialMesh") then
				put(d, "TextureId", "")
			else
				shelved[d] = part
				d.Parent = nil
			end
		end
	end
	local since = 0
	RunService:BindToRenderStep("MercuryChams", Enum.RenderPriority.Last.Value + 2, function(dt)
		local blink = Toggles.Blink.Value
		if not (blink or Toggles.ChamGun.Value or Toggles.ChamHand.Value) then return end
		local folder = Workspace:FindFirstChild("ViewModels")
		folder = folder and folder:FindFirstChild("FirstPerson")
		if not folder then return end
		local pulse = blink and (0.5 - 0.5 * math.cos(os.clock() * Options.BlinkSpeed.Value * 2 * math.pi))
			* Options.BlinkIntensity.Value / 100 or 0
		for _, d in folder:GetDescendants() do pcall(dress, d, pulse, blink) end
		since += dt
		if since > 5 then
			since = 0
			for inst in held do
				if inst.Parent == nil and not shelved[inst] then held[inst] = nil end
			end
			for appearance, parent in shelved do
				if parent.Parent == nil then shelved[appearance] = nil end
			end
		end
	end)
	Library:OnUnload(function()
		RunService:UnbindFromRenderStep("MercuryChams")
		release()
	end)
end)()
local Gun = Tabs.Mods:AddLeftGroupbox("Gun", "crosshair")
local Melee = Tabs.Mods:AddRightGroupbox("Melee", "sword")
local function update() applyStats() syncShotHook() end
local function mod(box, id, text, tip) box:AddToggle(id, { Text = text, Tooltip = tip, Callback = update }) end
local function amount(box, toggle, id, info)
	info.Default, info.Callback = info.Max, info.Callback or update
	local dep = box:AddDependencyBox()
	dep:AddSlider(id, info)
	dep:SetupDependencies({ { Toggles[toggle], true } })
end
mod(Gun, "NoRecoil", "No recoil", "No gun kick (and no camera kick on the Wildcat)")
mod(Gun, "NoSpread", "No spread", "Shots go where you point. Minigun, Uzi, Wildcat and shotguns need the crosshair on a target")
mod(Gun, "HipSniper", "Accurate noscope", "Sniper has no spread without aiming")
mod(Gun, "Pellets", "No shotgun spread", "Every pellet hits the target under your crosshair")
mod(Gun, "FullAuto", "Full auto", "Hold to keep firing, on every gun")
mod(Gun, "Rapid", "Rapid fire", "The server drops shots above about 1.5x")
amount(Gun, "Rapid", "FireRate", { Text = "Fire rate", Min = 1.1, Max = 1.5, Rounding = 2, Suffix = "x" })
mod(Gun, "NoVignette", "No scope vignette", "Removes the black scope overlay and blur. Zoom and crosshair lines stay")
mod(Melee, "FastMelee", "Fast melee", "The server drops swings above about 1.8x")
amount(Melee, "FastMelee", "SwingSpeed", { Text = "Swing speed", Min = 1.1, Max = 1.75, Rounding = 2, Suffix = "x" })
mod(Melee, "Reach", "Extended range", "Hit the target under your crosshair from further away (normal reach is about 6)")
amount(Melee, "Reach", "ReachDist", { Text = "Range", Min = 7, Max = 17, Suffix = " studs" })
mod(Tabs.Mods:AddRightGroupbox("Grenade", "target"), "Impact", "Explode on impact",
	"Grenades and flashbangs go off where they first hit. Throwing at something close hurts you")
local Movement = Tabs.Player:AddLeftGroupbox("Movement", "move")
local function speed() syncSpeed() end
Movement:AddToggle("SlideBoost", { Text = "Slide boost", Tooltip = "Faster, longer slide (walk forward, then crouch)" })
amount(Movement, "SlideBoost", "SlideMult", { Text = "Slide power", Min = 1.2, Max = 2, Rounding = 2, Suffix = "x" })
Movement:AddToggle("MoveSpeed", { Text = "Speed", Callback = speed })
amount(Movement, "MoveSpeed", "MoveSpeedMult", { Text = "Speed", Min = 1.1, Max = 1.5, Rounding = 2, Suffix = "x", Callback = speed })
Movement:AddToggle("Fly", { Text = "Fly", Risky = true, Tooltip = "WASD to steer, Space up, Left Ctrl down" })
	:AddKeyPicker("FlyKey", { Default = "V", Mode = "Always", Text = "Fly" })
amount(Movement, "Fly", "FlySpeed", { Text = "Fly speed", Min = 16, Max = 60, Suffix = " studs/s" })
Movement:AddToggle("Noclip", { Text = "Noclip", Risky = true, Tooltip = "Walk through walls" })
	:AddKeyPicker("NoclipKey", { Default = "N", Mode = "Always", Text = "Noclip" })
Movement:AddToggle("Bhop", { Text = "Bunny hop", Callback = speed, Tooltip = "Hold jump: every hop in the chain makes you faster" })
amount(Movement, "Bhop", "BhopMax", { Text = "Top speed", Min = 1.1, Max = 1.5, Rounding = 2, Suffix = "x", Callback = speed })
Movement:AddToggle("Strafe", { Text = "Air strafe", Tooltip = "Turn instantly in the air without losing speed" })
Movement:AddToggle("InfJump", { Text = "Infinite jump", Tooltip = "Every jump press in the air jumps again" })
Movement:AddToggle("DoubleJump", { Text = "Always double jump", Callback = update,
	Tooltip = "Double jump with any weapon, like with Fists" })
local Exp = Tabs.Experimental:AddLeftGroupbox("Experimental", "zap")
Exp:AddToggle("Exp", { Text = "Enabled", Risky = true,
	Tooltip = "The server sees you next to an enemy and attacking them, your screen stays where you are" })
	:AddKeyPicker("ExpKey", { Default = "B", Mode = "Always", Text = "Experimental" })
Exp:AddDropdown("ExpWeapon", { Text = "Weapon", Values = { "Primary", "Secondary", "Melee", "Knife" }, Default = "Primary" })
Exp:AddToggle("ExpUnder", { Text = "Attack from under the floor", Default = true,
	Tooltip = "Your body stays below their floor, where they can't see or shoot you" })
Exp:AddToggle("ExpCounter", { Text = "Counter exploiters", Default = true,
	Tooltip = "Go first for whoever is hurting you, teleporting, spinning or speeding. Waits for a void spammer to stop" })
Exp:AddToggle("ExpAdapt", { Text = "Adapt to other exploiters", Default = true,
	Tooltip = "Lures one who jumps to you into a kill zone; else a lost round switches weapon or tactic" })
Exp:AddToggle("ExpFast", { Text = "Overclock attacks", Default = true,
	Tooltip = "Attack faster than the weapon allows, as fast as the server still accepts" })
Exp:AddToggle("ExpSwap", { Text = "Swap guns when empty", Default = true })
local Void = Tabs.Experimental:AddRightGroupbox("Void spam", "move")
Void:AddToggle("VoidSpam", { Text = "Enable void spam", Default = true,
	Tooltip = "Hide far outside the map between attacks and whenever there is nothing to do" })
local voidTimes = Void:AddDependencyBox()
voidTimes:AddSlider("VoidHide", { Text = "Time hidden", Default = 250, Min = 50, Max = 1000, Suffix = "ms" })
voidTimes:AddSlider("VoidAttack", { Text = "Time attacking", Default = 200, Min = 50, Max = 1000, Suffix = "ms",
	Tooltip = "Longest each peek keeps firing. Slow weapons leave right after their shot" })
voidTimes:SetupDependencies({ { Toggles.VoidSpam, true } })
local View = Tabs.Experimental:AddRightGroupbox("Visualisation", "eye")
View:AddToggle("ExpStatus", { Text = "Status text", Default = true })
	:AddGradientPicker("ExpStatusGradient", { Default = { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }, Title = "Status text",
		Transparency = false })
View:AddToggle("ExpShow", { Text = "Show server position", Default = true, Tooltip = "Draws where the server sees you" })
local expView = View:AddDependencyBox()
expView:AddToggle("ExpBody", { Text = "Highlighter", Default = true })
	:AddGradientPicker("ExpFillGradient", { Default = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(170, 90, 255) },
		Title = "Highlighter fill, top to bottom", Transparency = { 0.6, 0.6 } })
	:AddGradientPicker("ExpLineGradient", { Default = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(170, 90, 255) },
		Title = "Highlighter outline, top to bottom" })
expView:AddToggle("ExpTracer", { Text = "Tracer", Default = true })
	:AddGradientPicker("ExpTracerGradient", { Default = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 80, 120) },
		Title = "Tracer, start to end" })
expView:AddToggle("ExpLabel", { Text = "Distance label", Default = true })
	:AddGradientPicker("ExpLabelGradient", { Default = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(255, 80, 120) },
		Title = "Distance label", Transparency = false })
expView:SetupDependencies({ { Toggles.ExpShow, true } })
local Menu = Tabs.Settings:AddRightGroupbox("Menu", "wrench")
Menu:AddLabel("Menu key"):AddKeyPicker("MenuKeybind", { Default = "RightControl", NoUI = true, Text = "Menu key" })
Library.ToggleKeybind = Options.MenuKeybind
Menu:AddToggle("AntiIdle", { Text = "Anti-idle", Default = true, Tooltip = "Stops Roblox kicking you after 20 minutes without input" })
Library:GiveSignal(LP.Idled:Connect(function()
	if not Toggles.AntiIdle.Value then return end
	local user = game:GetService("VirtualUser")
	user:CaptureController()
	user:ClickButton2(Vector2.zero)
end))
Menu:AddButton({ Text = "Unload", Risky = true, DoubleClick = true, Func = function() Library:Unload() end })
ThemeManager:SetFolder("Mercury")
SaveManager:SetFolder("Mercury/Rivals")
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "SkinGun", "Skin", "Wrap", "SoundName", "SoundSource", "SoundMine" })
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
ThemeManager:LoadDefault()
local MOUSE = { MB1 = Enum.UserInputType.MouseButton1, MB2 = Enum.UserInputType.MouseButton2, MB3 = Enum.UserInputType.MouseButton3 }
local cam = Workspace.CurrentCamera
local rand, exp = math.random, math.exp
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.RespectCanCollide = true
local function newMode(ids)
	ids.s = { model = nil, hid = nil, eng = 0, sw = 0, nextRoll = 0, rem = Vector2.zero, over = Vector2.zero,
		frac = Vector3.zero, speed = 1, curve = 1, rel = nil, sent = nil, yaw = 0, gain = 1 }
	return ids
end
local modes = {
	sticky = newMode({ on = "Sticky", key = "StickyKey", part = "StickyPart", fov = "StickyFov", pred = "StickyPred",
		smooth = "StickySmooth", follow = "StickyFollow", breakPx = "StickyBreak", grace = "StickyGrace", circle = "StickyCircle" }),
	assist = newMode({ on = "Aim", key = "AimKey", part = "Part", fov = "Fov", pred = "Pred", speed = "Speed",
		circle = "Circle" }),
}
local order = { modes.sticky, modes.assist }
local function gauss()
	return math.clamp(math.sqrt(-2 * math.log(math.max(rand(), 1e-9))) * math.cos(2 * math.pi * rand()), -2.5, 2.5)
end
local function trunc(x) return x >= 0 and math.floor(x) or math.ceil(x) end
local function keyHeld(kp)
	if kp.Mode == "Always" then return true end
	if kp.Mode ~= "Hold" then return kp:GetState() end
	local k = kp.Value
	if not k or k == "None" or UIS:GetFocusedTextBox() then return false end
	if MOUSE[k] then return UIS:IsMouseButtonPressed(MOUSE[k]) end
	local ok, down = pcall(function() return UIS:IsKeyDown(Enum.KeyCode[k]) end)
	return ok and down
end
local function eachTarget(fn, players, dummies, team)
	if players == nil then players, dummies, team = Toggles.Players.Value, Toggles.Dummies.Value, Toggles.Team.Value end
	if players then
		local mine = LP:GetAttribute("TeamID")
		for _, p in Players:GetPlayers() do
			if p ~= LP and p.Character and not (team and mine ~= nil and p:GetAttribute("TeamID") == mine) then
				fn(p.Character, p)
			end
		end
	end
	if dummies then
		for _, folder in Workspace:GetChildren() do
			if folder.Name == "ShootingRangeEntities" or folder.Name == "HurtEffect" then
				for _, m in folder:GetChildren() do
					if m:IsA("Model") and not Players:GetPlayerFromCharacter(m) then fn(m) end
				end
			end
		end
	end
end
local squash = Vector2.one
local function pickPart(model, kind, origin)
	if kind == "Head" then return model:FindFirstChild("Head") end
	if kind == "Torso" then return model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") end
	local best, bd
	for _, c in model:GetChildren() do
		if c:IsA("BasePart") and c.Name ~= "HumanoidRootPart" then
			local v = cam:WorldToViewportPoint(c.Position)
			if v.Z > 0 then
				local d = (Vector2.new(v.X, v.Y) - origin).Magnitude
				if not bd or d < bd then best, bd = c, d end
			end
		end
	end
	return best
end
local function info(model, origin, kind)
	if not model:IsDescendantOf(Workspace) then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	local part = pickPart(model, kind, origin)
	if not part or (part.Position - cam.CFrame.Position).Magnitude > Options.Dist.Value then return nil end
	local v = cam:WorldToViewportPoint(part.Position)
	if v.Z <= 0 or v.X ~= v.X or v.Y ~= v.Y then return nil end
	return { model = model, part = part, d = ((Vector2.new(v.X, v.Y) - origin) * squash).Magnitude }
end
local function visible(t, always)
	if not (always or Toggles.Wall.Value) then return true end
	local skip = { t.model }
	if LP.Character then table.insert(skip, LP.Character) end
	local vm = Workspace:FindFirstChild("ViewModels")
	if vm then table.insert(skip, vm) end
	rp.FilterDescendantsInstances = skip
	local o = cam.CFrame.Position
	return Workspace:Raycast(o, t.part.Position - o, rp) == nil
end
local function drop(s)
	s.model, s.hid, s.rel, s.sent, s.rem, s.over = nil, nil, nil, nil, Vector2.zero, Vector2.zero
end
local function acquire(s, t, now)
	s.model, s.hid, s.rel, s.sent = t.model, nil, nil, nil
	s.eng = now + Options.Reaction.Value * (0.6 + 0.8 * rand()) / 1000
	s.speed = 1 + gauss() * 0.1
	s.curve = rand() < 0.5 and -1 or 1
	s.nextRoll = 0
	s.over = rand() * 100 < Options.Over.Value and Vector2.new(gauss(), gauss()).Unit * 16 * (0.5 + rand()) or Vector2.zero
end
local function move(m, t, origin, dt, now)
	local s = m.s
	if now < s.eng then return end
	if now >= s.nextRoll then
		s.frac = Vector3.new(rand() * 2 - 1, rand() * 2 - 1, rand() * 2 - 1) * (Options.Spread.Value / 100)
		s.nextRoll = now + 0.5 + rand() * 0.4
	end
	local p = t.part.CFrame:PointToWorldSpace(s.frac * t.part.Size * 0.5)
	local pred = Options[m.pred].Value
	if pred > 0 then p += t.part.AssemblyLinearVelocity * (pred / 1000) end
	local v = cam:WorldToViewportPoint(p)
	if v.Z <= 0 then return end
	s.over *= exp(-dt * 5)
	local delta = Vector2.new(v.X, v.Y) + s.over + Vector2.new(gauss(), gauss()) * Options.Jitter.Value - origin
	local follow = Vector2.zero
	if m.follow then
		local look = cam.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		if s.sent then
			local turned = (s.yaw - yaw + math.pi) % (2 * math.pi) - math.pi
			local focal = cam.ViewportSize.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
			local gain = s.sent / turned / (focal * Options.Scale.Value * fovFix)
			if gain > 0.3 and gain < 3 then s.gain += (gain - s.gain) * 0.3 end
		end
		s.yaw, s.sent = yaw, nil
		local eye, root = cam.CFrame.Position, t.model:FindFirstChild("HumanoidRootPart") or t.part
		if s.rel and (root.Position - eye - s.rel).Magnitude < 200 * dt then
			local was, is = cam:WorldToViewportPoint(eye + s.rel), cam:WorldToViewportPoint(root.Position)
			if was.Z > 0 and is.Z > 0 then follow = Vector2.new(is.X - was.X, is.Y - was.Y) * (Options[m.follow].Value / 100) end
		end
		s.rel = root.Position - eye
	end
	local dist = delta.Magnitude
	local step = follow
	if dist >= 2 then
		local rate = (m.smooth and 120 / Options[m.smooth].Value or Options[m.speed]:GetValueAt(math.min(dist, 400)) * 120) * s.speed
		local pull = delta * (1 - exp(-dt * rate))
		local curve = Options.Curve.Value / 100
		if curve > 0 then pull += Vector2.new(-delta.Y, delta.X) / dist * pull.Magnitude * curve * s.curve end
		step += pull
	end
	s.rem += step * (Options.Scale.Value * fovFix * s.gain)
	local ix, iy = trunc(s.rem.X), trunc(s.rem.Y)
	if ix ~= 0 or iy ~= 0 then
		s.rem -= Vector2.new(ix, iy)
		mousemoverel(ix, iy)
		if math.abs(ix) >= 4 then s.sent = ix end
	end
end
local function run(m, origin, dt, now)
	local s = m.s
	local fov, kind = Options[m.fov].Value, Options[m.part].Value
	local lockFov = m.breakPx and Options[m.breakPx].Value or fov * 1.2
	local grace = m.grace and Options[m.grace].Value / 1000 or 0
	local cur = s.model and info(s.model, origin, kind)
	if cur and cur.d > lockFov then cur = nil end
	if cur then
		if visible(cur) then
			s.hid = nil
		else
			s.hid = s.hid or now
			if now - s.hid >= grace then cur = nil end
		end
	end
	if s.model and not cur then
		drop(s)
		s.sw = now + 0.25
	end
	if not s.model and now >= s.sw then
		local best
		eachTarget(function(mdl)
			local t = info(mdl, origin, kind)
			if t and t.d <= fov and (not best or t.d < best.d) and visible(t) then best = t end
		end)
		if best then
			acquire(s, best, now)
			cur = best
		end
	end
	if cur then move(m, cur, origin, dt, now) end
end
local function getOrigin()
	return UIS.MouseBehavior == Enum.MouseBehavior.LockCenter and cam.ViewportSize / 2 or UIS:GetMouseLocation()
end
local PlayerScripts = LP.PlayerScripts
local Fighters = require(PlayerScripts.Controllers.FighterController)
local K = {}
for i = 0, 5 do K[i] = string.char(i) end
local hitParams = RaycastParams.new()
hitParams.FilterType = Enum.RaycastFilterType.Include
local stats = { seen = 0, shaped = 0, picked = 0 }
env.MercurySilent = stats
local CollectionService = game:GetService("CollectionService")
local solid, inside = RaycastParams.new(), OverlapParams.new()
solid.FilterType, inside.FilterType = Enum.RaycastFilterType.Include, Enum.RaycastFilterType.Include
local function sees(a, b) return Workspace:Raycast(a, b - a, solid) == nil end
local bodies = RaycastParams.new()
bodies.FilterType = Enum.RaycastFilterType.Include
local function clear(a, b)
	local line = b - a
	return Workspace:Raycast(a, line, solid) == nil and Workspace:Spherecast(a, 0.5, line, solid) == nil
		and Workspace:Raycast(a, line, bodies) == nil
end
local function others(model)
	local list = {}
	eachTarget(function(other)
		if other == model then return end
		for _, name in { "HitboxHead", "HitboxBody" } do list[#list + 1] = other:FindFirstChild(name) end
	end, true, true, false)
	return list
end
local spots = {}
for r = 2, 16, 2 do
	for i = 0, 11 do
		local flat = Vector3.new(math.cos(i * math.pi / 6), 0, math.sin(i * math.pi / 6))
		table.insert(spots, flat * r)
		if r <= 8 then table.insert(spots, (flat + Vector3.yAxis).Unit * r) end
	end
	if r <= 8 then table.insert(spots, Vector3.yAxis * r) end
end
local lastSpot = setmetatable({}, { __mode = "k" })
local refused = setmetatable({}, { __mode = "k" })
local function judge(model, me, spot, them)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local before = hum and hum.Health
	if not before or before == math.huge then return end
	task.delay(LP:GetNetworkPing() * 2 + 0.3, function()
		local r = refused[model] or { n = 0 }
		refused[model] = r
		if hum.Health < before then r.n, r.spot = 0, nil return end
		r.n, r.spot, r.till = r.n + 1, spot, os.clock() + 3
		if r.n >= 2 then r.n, r.quiet, r.me, r.them = 0, os.clock() + 6, me, them end
	end)
end
local function originFor(me, model, point)
	local range = Options.ManipRange.Value + 0.01
	local root = model:FindFirstChild("HumanoidRootPart")
	local lead = root and root.AssemblyLinearVelocity * (LP:GetNetworkPing() + 0.05) or Vector3.zero
	local ahead = point + lead * math.min(1, 4 / math.max(lead.Magnitude, 0.001))
	local r = refused[model]
	local bad = r and r.spot and os.clock() < r.till and r.spot
	local function good(from)
		return (from - me).Magnitude <= range and not (bad and (from - me - bad).Magnitude < 1.5) and clear(from, point)
			and #Workspace:GetPartBoundsInRadius(from, 0.5, inside) == 0 and clear(from, ahead)
	end
	local wall = Workspace:Raycast(point, me - point, solid)
	if wall then
		local from = wall.Position + (point - wall.Position).Unit
		if good(from) then return from end
	end
	local last = lastSpot[model]
	if last and good(me + last) then return me + last end
	for _, offset in spots do
		if good(me + offset) then
			lastSpot[model] = offset
			return me + offset
		end
	end
end
local function parts(t)
	local m = t.model
	local other = if t.part.Name == "Head" then m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso")
		else m:FindFirstChild("Head")
	return { t.part, other }
end
local deflectUntil = setmetatable({}, { __mode = "k" })
local Katana = require(PlayerScripts.Modules.Items.Katana)
local startDeflect = Katana._StartDeflecting
function Katana._StartDeflecting(self, ...)
	deflectUntil[self.ClientFighter] = os.clock() + self.Info.DeflectDuration
	return startDeflect(self, ...)
end
Library:OnUnload(function() Katana._StartDeflecting = startDeflect end)
local function deflecting(model)
	if not Toggles.AntiKatana.Value then return false end
	local player = Players:GetPlayerFromCharacter(model)
	local fighter = player and Fighters:GetFighter(player)
	local item = fighter and fighter.EquippedItem
	if not (item and item.Name == "Katana") then return false end
	if os.clock() < (deflectUntil[fighter] or 0) or (item:Get("FOVOffset") or 0) > 0 then return true end
	local animator = item.ViewModel and item.ViewModel.Animator
	local track = animator and animator._animation_tracks and animator._animation_tracks.DeflectIdle
	return track ~= nil and track.IsPlaying and track.TimePosition < item.Info.DeflectDuration * track.Speed
end
local function silentTarget()
	local cursor, me = getOrigin(), cam.CFrame.Position
	local fov, kind = Options.SilentFov.Value, Options.SilentPart.Value
	local list = {}
	eachTarget(function(mdl)
		local t = info(mdl, cursor, kind)
		if t and t.d <= fov and not deflecting(mdl) then table.insert(list, t) end
	end)
	local fighter = Fighters.LocalFighter
	if not (list[1] and fighter) then return end
	table.sort(list, function(x, y) return x.d < y.d end)
	local map = CollectionService:GetTagged("RaycastWhitelist" .. (fighter:Get("EnvironmentID") or ""))
	solid.FilterDescendantsInstances, inside.FilterDescendantsInstances = map, map
	for _, t in list do
		for _, part in parts(t) do
			if sees(me, part.Position) then
				t.part = part
				return t
			end
		end
	end
	local item = fighter.EquippedItem
	if Toggles.Manip.Value and item and item.Info and item.Info.Type == "Gun" and not item.Info.IsProjectile
		and item:Get("Ammo") ~= 0 then
		for i = 1, math.min(3, #list) do
			local t = list[i]
			local r = refused[t.model]
			if r and os.clock() < (r.quiet or 0) and (me - r.me).Magnitude < 4
				and (t.part.Position - r.them).Magnitude < 4 then continue end
			bodies.FilterDescendantsInstances = others(t.model)
			for _, part in parts(t) do
				local from = originFor(me, t.model, part.Position)
				if from then
					t.part, t.from = part, from
					return t
				end
			end
		end
	end
	return not Toggles.Wall.Value and list[1] or nil
end
local function silentPick()
	if not Toggles.Silent.Value or not keyHeld(Options.SilentKey) or rand() * 100 >= Options.SilentChance.Value then return end
	return silentTarget()
end
local function redirect(shot, cam0)
	local t = silentPick()
	if not t then return end
	local hit = t.model:FindFirstChild(t.part.Name == "Head" and "HitboxHead" or "HitboxBody")
	if not hit then return end
	local from = t.from or Vector3.new(cam0[K[0]], cam0[K[1]], cam0[K[2]])
	hitParams.FilterDescendantsInstances = { hit }
	local res = Workspace:Raycast(from, (t.part.Position - from) * 2, hitParams)
	if not res then return end
	stats.picked, stats.last = stats.picked + 1, t.model
	if t.from then
		local me = cam.CFrame.Position
		judge(t.model, me, from - me, t.part.Position)
	end
	local rx, ry, rz = CFrame.lookAt(from, t.part.Position):ToOrientation()
	for _, c in { shot[K[0]], shot[K[1]] } do
		if type(c) == "table" then
			c[K[0]], c[K[1]], c[K[2]] = from.X, from.Y, from.Z
			c[K[3]], c[K[4]], c[K[5]] = rx, ry, rz
		end
	end
	local rel = hit.CFrame:ToObjectSpace(CFrame.new(res.Position))
	local ox, oy, oz = rel:ToOrientation()
	shot[K[2]] = hit
	shot[K[3]] = { [K[0]] = rel.X, [K[1]] = rel.Y, [K[2]] = rel.Z, [K[3]] = ox, [K[4]] = oy, [K[5]] = oz }
	return true, t.from ~= nil
end
local function pull(shot, reach)
	local part, off, c0 = shot[K[2]], shot[K[3]], shot[K[0]]
	if not (typeof(part) == "Instance" and part.Name:find("Hitbox") and off) then return end
	local hit = part.CFrame * Vector3.new(off[K[0]], off[K[1]], off[K[2]])
	local from = Vector3.new(c0[K[0]], c0[K[1]], c0[K[2]])
	local away = (hit - from).Magnitude
	if away > reach or away == 0 then return end
	local near = hit - (hit - from).Unit * math.min(3, away)
	for _, c in { shot[K[0]], shot[K[1]] } do
		c[K[0]], c[K[1]], c[K[2]] = near.X, near.Y, near.Z
	end
end
local lobAction = require(ReplicatedStorage.Modules.EnumLibrary):ToEnum("FinishAiming")
local function impact(action, payload)
	local fighter = Fighters.LocalFighter
	local item = fighter and fighter.EquippedItem
	local info, at = item and item.Info, payload[K[1]]
	if not (info and info.Type == "Throwable" and payload[K[3]] > 0 and type(at) == "table") then return end
	local from = CFrame.new(at[K[0]], at[K[1]], at[K[2]]) * CFrame.fromOrientation(at[K[3]], at[K[4]], at[K[5]])
	local kind = action == lobAction and "Lob" or "Throw"
	local low, high = info[kind .. "ForceMin"], info[kind .. "ForceMax"]
	local velocity = from.LookVector * (low + (high - low) * (payload[K[2]] or 0))
	local drop = Workspace.Gravity * 0.5 * info[kind .. "Gravity"]
	local map = CollectionService:GetTagged("RaycastWhitelist" .. (fighter:Get("EnvironmentID") or ""))
	eachTarget(function(model) table.insert(map, model) end)
	solid.FilterDescendantsInstances = map
	local last = from.Position
	for step = 1, 120 do
		local t = step * 0.05
		local point = from.Position + velocity * t - Vector3.new(0, drop * t * t, 0)
		local hit = Workspace:Raycast(last, point - last, solid)
		if hit then
			payload[K[3]] = math.max(t - 0.05 * (1 - hit.Distance / (point - last).Magnitude), 0.05)
			stats.fuse = payload[K[3]]
			return
		end
		last = point
	end
end
local function rewriteShot(object, action, payload)
	stats.seen += 1
	if Toggles.Impact.Value and type(payload) == "table" and type(payload[K[3]]) == "number" then
		return impact(action, payload)
	end
	local shot = type(payload) == "table" and payload[K[1]]
	local cam0 = type(shot) == "table" and shot[K[0]]
	if type(cam0) ~= "table" or not cam0[K[2]] then return end
	stats.shaped += 1
	local aimed, moved = redirect(shot, cam0)
	local item = Fighters.LocalFighter.EquippedItem
	local info = item and item.Info
	if not info then return end
	if info.Type == "Melee" then
		if Toggles.Reach.Value then pull(shot, Options.ReachDist.Value) end
	elseif info.Type == "Gun" and not info.IsProjectile then
		local still = Toggles.NoSpread.Value or (Toggles.HipSniper.Value and item.Name == "Sniper")
		if (still or aimed) and info.AimSpreadMultiplier == 0 and payload[K[2]] == nil then payload[K[2]] = true end
		if not moved and ((still and info.AimSpreadMultiplier ~= 0) or (Toggles.Pellets.Value and (info.ShootPellets or 1) > 1)) then
			pull(shot, math.huge)
		end
	end
end
local fireProbe = Instance.new("RemoteEvent")
local fire = fireProbe.FireServer
fireProbe:Destroy()
local origFire
local function hookShots(on)
	if on and not origFire then
		local orig
		orig = hookfunction(fire, newcclosure(function(self, ...)
			if not checkcaller() and typeof(self) == "Instance" and self.Name == "UseItem" then
				local ran, why = pcall(rewriteShot, ...)
				if not ran then stats.err = tostring(why) end
			end
			return orig(self, ...)
		end))
		origFire = orig
	elseif not on and origFire then
		hookfunction(fire, origFire)
		origFire = nil
	end
end
function syncShotHook()
	local on = false
	for _, id in { "Silent", "NoSpread", "HipSniper", "Pellets", "Reach", "Impact" } do on = on or Toggles[id].Value end
	hookShots(on)
end
Library:OnUnload(function() hookShots(false) end)
local factory = {}
for name, info in ItemLibrary.Items do
	factory[name] = table.clone(info)
	factory[name].Spam = info.InputSpammingEnabled and info.InputSpammingEnabled.StartShooting
end
function applyStats(off)
	local function on(id) return not off and Toggles[id].Value end
	local rate = on("Rapid") and Options.FireRate.Value or 1
	local swing = on("FastMelee") and Options.SwingSpeed.Value or 1
	for name, info in ItemLibrary.Items do
		local own = factory[name]
		local function put(field, changed, value)
			if own[field] ~= nil then info[field] = if changed then value else own[field] end
		end
		local function faster(field, by)
			if own[field] then info[field] = own[field] / by end
		end
		info.MaxDoubleJumps = if on("DoubleJump") then math.max(own.MaxDoubleJumps or 0, 1) else own.MaxDoubleJumps
		if info.Type == "Gun" then
			faster("ShootCooldown", rate)
			faster("BurstCooldown", rate)
			faster("QuickShotCooldown", rate)
			put("ShootRecoil", on("NoRecoil"), 0)
			put("ShootCameraDisplacementRecoil", on("NoRecoil"), Vector2.zero)
			put("ShootCameraDisplacementRecoilWhileAiming", on("NoRecoil"), Vector2.zero)
			put("ShootSpread", on("NoSpread") or (on("HipSniper") and name == "Sniper")
				or (on("Pellets") and (own.ShootPellets or 1) > 1), 0)
			if info.InputSpammingEnabled then
				info.InputSpammingEnabled.StartShooting = if on("FullAuto") then 0 else own.Spam
			end
		elseif info.Type == "Melee" then
			faster("AttackCooldown", swing)
			faster("HeavyAttackCooldown", swing)
		end
	end
end
Library:OnUnload(function() applyStats(true) end)
local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.ScreenInsets = true, false, Enum.ScreenInsets.None
local circles = {}
for _, id in CIRCLES do
	local ring = Instance.new("Frame")
	ring.AnchorPoint, ring.BorderSizePixel = Vector2.new(0.5, 0.5), 0
	ring.BackgroundColor3, ring.Visible = Color3.new(1, 1, 1), false
	Instance.new("UICorner", ring).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke", ring)
	stroke.Color = Color3.new(1, 1, 1)
	circles[id] = { ring = ring, stroke = stroke, gradients = { Instance.new("UIGradient", ring), Instance.new("UIGradient", stroke) } }
	ring.Parent = gui
end
gui.Parent = gethui()
local letters = {}
for char in ("Manipulated"):gmatch(".") do
	local d = Drawing.new("Text")
	d.Text, d.Outline, d.Visible = char, true, false
	table.insert(letters, d)
end
Library:OnUnload(function()
	gui:Destroy()
	for _, d in letters do d:Remove() end
end)
local function colorAt(sequence, t)
	local k = sequence.Keypoints
	for i = 2, #k do
		if t <= k[i].Time then
			return k[i - 1].Value:Lerp(k[i].Value, (t - k[i - 1].Time) / math.max(k[i].Time - k[i - 1].Time, 1e-6))
		end
	end
	return k[#k].Value
end
local function drawTag(show, origin, now)
	local width = 0
	for _, d in letters do
		d.Visible = show
		if show then
			d.Font, d.Size = Drawing.Fonts[Options.ManipFont.Value], Options.ManipSize.Value
			width += d.TextBounds.X
		end
	end
	if not show then return end
	local x, y = origin.X + Options.ManipX.Value - width / 2, origin.Y + Options.ManipY.Value
	for i, d in letters do
		local t = 1 - math.abs(((i - 1) / (#letters - 1) + now * Options.ManipScroll.Value) % 2 - 1)
		d.Position, d.Color = Vector2.new(x, y), colorAt(Options.ManipGradient.Value, t)
		x += d.TextBounds.X
	end
end
local function drawCircle(id, enabled, origin, radius, now)
	local c = circles[id]
	c.ring.Visible = enabled and Toggles[id].Value
	if not c.ring.Visible then return end
	local picker = Options[id .. "Gradient"]
	c.ring.Position, c.ring.Size = UDim2.fromOffset(origin.X, origin.Y), UDim2.fromOffset(radius * 2, radius * 2)
	c.ring.BackgroundTransparency = 1 - Options[id .. "Fill"].Value / 100
	c.stroke.Thickness = Options[id .. "Thick"].Value
	for _, g in c.gradients do
		g.Color, g.Transparency, g.Rotation = picker.Value, picker.Transparency, now * Options[id .. "Spin"].Value % 360
	end
end
local silentSeen, silentAt = nil, 0
local function silentNow(now)
	if now >= silentAt then
		silentAt = now + 0.05
		local t = Toggles.Silent.Value and keyHeld(Options.SilentKey) and silentTarget()
		silentSeen = t and (t.from or sees(cam.CFrame.Position, t.part.Position)) and t or nil
	end
	return silentSeen
end
local trig = { seen = 0, due = 0, after = 0, lastShot = 0 }
local function triggerTarget(now)
	local fighter = Fighters.LocalFighter
	local item = fighter and fighter.EquippedItem
	local info = item and item.Info
	if not (info and info.Type == "Gun" and not info.IsProjectile) then return end
	local list = CollectionService:GetTagged("RaycastWhitelist" .. (fighter:Get("EnvironmentID") or ""))
	local owners = {}
	eachTarget(function(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		for _, name in { "HitboxHead", "HitboxBody" } do
			local part = model:FindFirstChild(name)
			if part then
				owners[part] = model
				table.insert(list, part)
			end
		end
	end)
	solid.FilterDescendantsInstances = list
	local hit = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * Options.Dist.Value, solid)
	local model = hit and owners[hit.Instance]
	if model and deflecting(model) then return false end
	local want = Options.TriggerPart.Value
	if model and (want == "Any" or hit.Instance.Name == "Hitbox" .. want) then return model, info end
	local t = silentNow(now)
	if t and not deflecting(t.model) then return t.model, info end
end
local function letGo(now)
	mouse1release()
	trig.releaseAt = nil
	trig.after = now + trig.cooldown + Options.TrigPause.Value / 1000 * (0.6 + 0.8 * rand())
end
local function trigger(now, live)
	local model, info
	if live and Toggles.Trigger.Value and keyHeld(Options.TriggerKey) and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
		model, info = triggerTarget(now)
	end
	local blocked = model == false or (trig.model ~= nil and deflecting(trig.model))
	local linger = Options.TrigLinger.Value / 1000
	if model then
		if model ~= trig.model or now - trig.seen > linger + 0.1 then
			local wait = (Options.TrigDelay.Value + math.abs(gauss()) * Options.TrigVary.Value) / 1000
			if model == trig.lastModel and now - trig.lastShot < 1.5 then wait *= 0.6 end
			trig.model, trig.due, trig.react = model, now + wait, rand() * 100 < Options.TrigChance.Value
		end
		trig.seen = now
	end
	if trig.releaseAt then
		if not live or blocked or now >= trig.releaseAt or now - trig.seen > linger then letGo(now) end
	elseif model and trig.react and now >= trig.due and now >= trig.after
		and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		local auto = info.InputSpammingEnabled and info.InputSpammingEnabled.StartShooting
		local burst = Options.TrigBurst.Value / 1000
		local hold = if not auto then 0.04 + rand() * 0.06
			elseif burst > 0 then burst * (0.6 + 0.8 * rand())
			else math.huge
		trig.releaseAt, trig.cooldown = now + hold, auto and 0 or info.ShootCooldown or 0
		trig.lastModel, trig.lastShot = model, now
		mouse1press()
	end
end
Library:OnUnload(function() if trig.releaseAt then mouse1release() end end)
local glide = { at = os.clock(), offset = Vector2.zero }
local function aimPoint()
	local origin, now, goal = getOrigin(), os.clock(), Vector2.zero
	if Toggles.CrosshairFollow and Toggles.CrosshairFollow.Value then
		local model = server.target
		local part = model and model.Parent and model:FindFirstChild("Head")
		if not part then
			local t = silentNow(now)
			part = t and t.part.Parent and t.part
		end
		if part then
			local at, onScreen = cam:WorldToViewportPoint(part.Position)
			if onScreen then goal = Vector2.new(at.X, at.Y) - origin end
		end
	end
	glide.offset = glide.offset:Lerp(goal, 1 - exp(-(now - glide.at) * 25))
	glide.at = now
	return origin + glide.offset
end
local function frame(dt)
	local now = os.clock()
	local origin, aim = getOrigin(), aimPoint()
	drawCircle("SilentCircle", Toggles.Silent.Value, aim, Options.SilentFov.Value, now)
	local bang = Toggles.Manip.Value and silentNow(now)
	drawTag(bang and bang.from and true or (Library.Toggled and manipLabel.Popup.IsOpen) or false, aim, now)
	local live = not Library.Toggled and isrbxactive()
	local sticking = false
	for _, m in order do
		local on = Toggles[m.on].Value
		drawCircle(m.circle, on, aim, Options[m.fov].Value, now)
		if on and live and not sticking and keyHeld(Options[m.key]) then
			run(m, origin, dt, now)
			sticking = m.s.model ~= nil
		else
			drop(m.s)
		end
	end
	trigger(now, live)
end
local function hold(o)
	local current = o.inst[o.prop]
	if Toggles[o.toggle].Value then
		if o.game == nil or current ~= o.wrote then o.game = current end
		o.inst[o.prop] = o.get(o.game)
		o.wrote = o.inst[o.prop]
	elseif o.game ~= nil then
		o.inst[o.prop] = o.game
		o.game = nil
	end
end
local fovHold = { prop = "FieldOfView", toggle = "FovChanger", get = function(game)
	fovBase = math.max(fovBase, game)
	local want = math.min(Options.CamFov.Value * game / fovBase, 120)
	fovFix = math.tan(math.rad(want) / 2) / math.tan(math.rad(game) / 2)
	return want
end }
local grade = Instance.new("ColorCorrectionEffect")
grade.Enabled = false
grade.Parent = Lighting
local clean, stretched
local function unstretch()
	if stretched and cam.CFrame == stretched then cam.CFrame = clean end
	stretched = nil
end
local function world()
	for _, o in overrides do hold(o) end
	fovHold.inst = cam
	hold(fovHold)
	grade.Enabled = Toggles.Grade.Value
	grade.Saturation, grade.Brightness, grade.Contrast = Options.GradeSaturation.Value, Options.GradeBrightness.Value, Options.GradeContrast.Value
end
local lastErr
local function guard(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and err ~= lastErr then
		lastErr = err
	end
end
;(function()
	local Tab, rgb = Tabs.ESP, Color3.fromRGB
	local PINK, VIOLET, WHITE, BLACK = rgb(255, 105, 160), rgb(140, 120, 255), Color3.new(1, 1, 1), Color3.new()
	local function gradient(on, id, title, colors, transparency)
		return on:AddGradientPicker(id, { Default = colors, Title = title, Transparency = transparency })
	end
	local function plain(color) return { color, color } end
	local General = Tab:AddLeftGroupbox("ESP", "box")
	General:AddToggle("Esp", { Text = "Enabled" })
	General:AddToggle("EspPlayers", { Text = "Players", Default = true })
	gradient(General:AddToggle("EspTeam", { Text = "Teammates" }), "EspTeamGradient", "Teammates", plain(rgb(90, 220, 120)))
	General:AddToggle("EspDummies", { Text = "Practice dummies", Default = true })
	gradient(General:AddToggle("EspHidden", { Text = "Own color behind walls" }), "EspHiddenGradient", "Behind walls",
		plain(rgb(255, 170, 60)))
	General:AddSlider("EspRange", { Text = "Max distance", Default = 1000, Min = 50, Max = 3000, Suffix = " studs" })
	General:AddSlider("EspMax", { Text = "Max targets", Default = 8, Min = 1, Max = 60,
		Tooltip = "Nearest first. Keeps the shooting range, with its many dummies, from costing FPS" })
	local About = Tab:AddLeftGroupbox("Text", "type")
	gradient(About:AddToggle("EspName", { Text = "Name", Default = true }), "EspNameGradient", "Name", plain(WHITE), false)
	gradient(About:AddToggle("EspWeapon", { Text = "Equipped weapon", Default = true }), "EspWeaponGradient", "Weapon",
		plain(WHITE), false)
	gradient(About:AddToggle("EspDistance", { Text = "Distance", Default = true }), "EspDistanceGradient", "Distance",
		plain(WHITE), false)
	About:AddDropdown("EspFont", { Text = "Font", Values = { "UI", "System", "Plex", "Monospace" }, Default = "UI" })
	About:AddSlider("EspTextSize", { Text = "Text size", Default = 14, Min = 10, Max = 24, Suffix = "px" })
	local Boxes = Tab:AddRightGroupbox("Box", "square")
	local box = Boxes:AddToggle("EspBox", { Text = "Box", Default = true })
	gradient(box, "EspBoxGradient", "Box, top to bottom", { PINK, VIOLET })
	local more = box:AddSettings()
	more:AddDropdown("EspBoxStyle", { Text = "Style", Values = { "Corners", "Full", "3D" }, Default = "Corners" })
	more:AddSlider("EspBoxThick", { Text = "Thickness", Default = 1, Min = 1, Max = 4, Suffix = "px" })
	more:AddSlider("EspBoxCorner", { Text = "Corner length", Default = 25, Min = 10, Max = 50, Suffix = "%" })
	more:AddToggle("EspBoxOutline", { Text = "Black outline", Default = true })
	gradient(Boxes:AddToggle("EspFill", { Text = "Gradient fill", Default = true }), "EspFillGradient", "Fill, top to bottom",
		{ PINK, VIOLET }, { 1, 0.6 })
	local health = Boxes:AddToggle("EspHealth", { Text = "Health bar", Default = true })
	gradient(health, "EspHealthGradient", "Health bar, empty to full",
		{ rgb(255, 70, 100), rgb(255, 200, 80), rgb(90, 255, 160) })
	more = health:AddSettings()
	more:AddDropdown("EspHealthSide", { Text = "Side", Values = { "Left", "Right", "Bottom" }, Default = "Left" })
	more:AddSlider("EspHealthWidth", { Text = "Width", Default = 4, Min = 2, Max = 8, Suffix = "px" })
	more:AddToggle("EspHealthRound", { Text = "Rounded", Default = true })
	gradient(more:AddToggle("EspHealthText", { Text = "Health number", Default = true }),
		"EspHealthNumberGradient", "Health number", plain(WHITE), false)
	gradient(more:AddToggle("EspHealthTrail", { Text = "Show damage taken", Default = true }),
		"EspDamageGradient", "Damage taken", plain(WHITE))
	local Body = Tab:AddRightGroupbox("Body", "user")
	local glow = Body:AddToggle("EspGlow", { Text = "Highlighter", Tooltip = "Their shape, also through walls" })
	gradient(gradient(glow, "EspGlowFillGradient", "Highlighter fill, top to bottom", plain(rgb(170, 90, 255)), { 0.65, 0.65 }),
		"EspGlowLineGradient", "Highlighter outline, top to bottom", plain(rgb(225, 195, 255)))
	more = glow:AddSettings()
	more:AddDropdown("EspGlowStyle", { Text = "Style", Values = { "Fill + outline", "Outline", "Fill" }, Default = "Fill + outline" })
	more:AddSlider("EspGlowThick", { Text = "Outline thickness", Default = 1, Min = 1, Max = 4, Suffix = "px" })
	more:AddToggle("EspGlowSoft", { Text = "Soft glow", Default = true })
	local skeleton = Body:AddToggle("EspSkeleton", { Text = "Skeleton" })
	gradient(skeleton, "EspSkeletonGradient", "Skeleton, top to bottom", plain(rgb(235, 235, 245)))
	skeleton:AddSettings():AddSlider("EspSkeletonThick", { Text = "Thickness", Default = 1, Min = 1, Max = 4, Suffix = "px" })
	local Lines = Tab:AddRightGroupbox("Lines", "activity")
	local tracer = Lines:AddToggle("EspTracer", { Text = "Tracer" })
	gradient(tracer, "EspTracerGradient", "Tracer, start to target", plain(PINK), { 0.2, 0.2 })
	more = tracer:AddSettings()
	more:AddDropdown("EspTracerFrom", { Text = "From", Values = { "Bottom", "Center", "Top", "Mouse" }, Default = "Bottom" })
	more:AddSlider("EspTracerThick", { Text = "Thickness", Default = 1, Min = 1, Max = 4, Suffix = "px" })
	more:AddToggle("EspTracerFade", { Text = "Fade towards the start", Default = true })
	local path = Lines:AddToggle("EspPath", { Text = "Path", Tooltip = "A trail of where they have been" })
	gradient(path, "EspPathGradient", "Path, oldest to newest", plain(rgb(120, 200, 255)))
	more = path:AddSettings()
	more:AddSlider("EspPathTime", { Text = "Length", Default = 2, Min = 0.5, Max = 6, Rounding = 1, Suffix = "s" })
	more:AddSlider("EspPathThick", { Text = "Thickness", Default = 2, Min = 1, Max = 4, Suffix = "px" })
	local arrows = Lines:AddToggle("EspArrows", { Text = "Off-screen arrows", Default = true,
		Tooltip = "Point the way to turn: someone behind you shows on the left or right" })
	gradient(arrows, "EspArrowGradient", "Arrows, back to tip", plain(PINK), { 0.15, 0.15 })
	more = arrows:AddSettings()
	more:AddSlider("EspArrowRadius", { Text = "Distance from centre", Default = 50, Min = 10, Max = 95, Suffix = "%" })
	more:AddSlider("EspArrowSize", { Text = "Size", Default = 16, Min = 8, Max = 32, Suffix = "px" })
	local layers = {}
	local function layer(kind, z, filled)
		local l = { kind = kind, z = z, filled = filled, used = 0, shown = 0 }
		table.insert(layers, l)
		return l
	end
	local BANDS, FILL, SOFT, EDGE, LINE = layer("Quad", 1, true), layer("Image", 2), layer("Line", 3), layer("Line", 4), layer("Line", 5)
	local PLATE, BAR, COVER, GHOST = layer("Image", 6), layer("Image", 7), layer("Square", 8, true), layer("Image", 8)
	local ARROW, TEXT = layer("Image", 9), layer("Text", 11)
	local function take(l)
		local n = l.used + 1
		l.used = n
		local o = l[n]
		if not o then
			local d = Drawing.new(l.kind)
			d.ZIndex = l.z
			if l.filled ~= nil then d.Filled = l.filled end
			o = { d = d }
			l[n] = o
		end
		if n > l.shown then o.d.Visible = true end
		return o
	end
	local function set(o, key, value)
		if o[key] ~= value then
			o[key] = value
			o.d[key] = value
		end
	end
	local function line(a, b, color, thick, alpha, l)
		local o = take(l or LINE)
		set(o, "From", a) set(o, "To", b) set(o, "Color", color) set(o, "Thickness", thick) set(o, "Transparency", alpha)
	end
	local function image(l, data, x, y, w, h, color, alpha, round)
		local o = take(l)
		set(o, "Data", data) set(o, "Position", Vector2.new(x, y)) set(o, "Size", Vector2.new(w, h))
		set(o, "Color", color) set(o, "Transparency", alpha) set(o, "Rounding", round or 0)
	end
	local function cover(x, y, w, h, color)
		local o = take(COVER)
		set(o, "Position", Vector2.new(x, y)) set(o, "Size", Vector2.new(w, h)) set(o, "Color", color)
	end
	local crcTable = {}
	for n = 0, 255 do
		local c = n
		for _ = 1, 8 do c = c % 2 == 1 and bit32.bxor(0xEDB88320, c // 2) or c // 2 end
		crcTable[n] = c
	end
	local function chunk(kind, data)
		local body, c = kind .. data, 0xFFFFFFFF
		for i = 1, #body do c = bit32.bxor(crcTable[bit32.band(bit32.bxor(c, body:byte(i)), 255)], c // 256) end
		return string.pack(">I4", #data) .. body .. string.pack(">I4", bit32.bxor(c, 0xFFFFFFFF))
	end
	local function png(w, h, pixel)
		local rows = {}
		for y = 0, h - 1 do
			table.insert(rows, "\0")
			for x = 0, w - 1 do
				local c, a = pixel(x, y)
				table.insert(rows, string.char(math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255), math.round(a * 255)))
			end
		end
		local raw, s1, s2 = table.concat(rows), 1, 0
		for i = 1, #raw do
			s1 = (s1 + raw:byte(i)) % 65521
			s2 = (s2 + s1) % 65521
		end
		return "\137PNG\r\n\26\n" .. chunk("IHDR", string.pack(">I4I4", w, h) .. "\8\6\0\0\0")
			.. chunk("IDAT", "\120\1\1" .. string.pack("<I2I2", #raw, 65535 - #raw) .. raw .. string.pack(">I4", s2 * 65536 + s1))
			.. chunk("IEND", "")
	end
	local SOLID = png(2, 2, function() return WHITE, 1 end)
	local ramps = {}
	local function index(t) return (math.clamp(t, 0, 1) * 32 + 0.5) // 1 end
	local function ramp(id)
		local picker, r = Options[id], ramps[id]
		if not r or r.value ~= picker.Value or r.fade ~= picker.Transparency then
			r = { value = picker.Value, fade = picker.Transparency, color = {}, alpha = {}, flat = true, even = true }
			for i = 0, 32 do
				local color, clear = picker:GetColorAt(i / 32)
				r.color[i], r.alpha[i] = color, 1 - clear
				r.even = r.even and r.alpha[i] == r.alpha[0]
				r.flat = r.flat and r.even and color == r.color[0]
			end
			ramps[id] = r
		end
		return r
	end
	local function tinted(own, tint)
		local r = own[tint]
		if not r then
			r = { color = tint.color, alpha = own.alpha, flat = own.even and tint.flat }
			own[tint] = r
		end
		return r
	end
	local function fillPicture(r)
		r.fill = r.fill or png(2, 64, function(_, y)
			local i = index(y / 63)
			return r.color[i], r.alpha[i]
		end)
		return r.fill
	end
	local function barPicture(r, flat)
		local key = flat and "row" or "column"
		r[key] = r[key] or png(flat and 64 or 2, flat and 2 or 64, function(x, y)
			local i = index(flat and x / 63 or 1 - y / 63)
			return r.color[i], r.alpha[i]
		end)
		return r[key]
	end
	local function toSegment(u, v, au, av, bu, bv)
		local du, dv = bu - au, bv - av
		local h = math.clamp(((u - au) * du + (v - av) * dv) / (du * du + dv * dv), 0, 1)
		return math.sqrt((u - au - du * h) ^ 2 + (v - av - dv * h) ^ 2)
	end
	local function arrowDepth(u, v, size)
		local d = math.min(toSegment(u, v, size, 0, 0, size * 0.6), toSegment(u, v, 0, size * 0.6, size * 0.35, 0))
		return (v < 0.6 * (size - u) and v > 0.6 * size - u * 0.6 / 0.35) and d or -d
	end
	assert(arrowDepth(12, 0, 16) > 0 and arrowDepth(2, 0, 16) < 0 and arrowDepth(2, 7, 16) > 0, "ESP arrow shape")
	local function arrowPicture(r, size, turn64)
		r.arrows = r.arrows or {}
		local key = size * 64 + turn64
		if not r.arrows[key] then
			local side = math.ceil(size * 1.6) + 4
			local dx, dy = math.cos(turn64 / 32 * math.pi), math.sin(turn64 / 32 * math.pi)
			r.arrows[key] = { side = side, data = png(side, side, function(x, y)
				local px, py = x + 0.5 - side / 2, y + 0.5 - side / 2
				local u = px * dx + py * dy + size / 2
				local d = arrowDepth(u, math.abs(py * dx - px * dy), size)
				local body, all = math.clamp(d + 0.5, 0, 1), math.clamp(d + 1.7, 0, 1)
				local i = index(u / size)
				return BLACK:Lerp(r.color[i], all > 0 and body / all or 0), all * r.alpha[i]
			end) }
		end
		return r.arrows[key]
	end
	local ADVANCE = {
		206, 214, 295, 444, 405, 615, 602, 173, 227, 227, 314, 514, 163, 301, 163, 293, 405, 405, 405, 405, 405, 405, 405,
		405, 405, 405, 163, 163, 514, 514, 514, 337, 718, 485, 431, 465, 527, 380, 367, 516, 534, 200, 268, 436, 354, 675,
		562, 567, 421, 567, 450, 399, 394, 517, 467, 702, 443, 416, 429, 227, 285, 227, 514, 312, 202, 383, 442, 347, 443,
		393, 235, 443, 425, 182, 182, 374, 182, 648, 425, 441, 442, 443, 261, 319, 255, 425, 360, 543, 345, 364, 340, 227,
		180, 227, 514 }
	assert(#ADVANCE == 95, "ESP letter widths")
	local SCALE = { UI = 0.98, System = 1.11, Plex = 1.28 }
	local endsOf = {}
	local function letterEnds(str)
		local ends = endsOf[str]
		if not ends then
			ends = {}
			for start in utf8.codes(str) do
				if start > 1 then table.insert(ends, start - 1) end
			end
			table.insert(ends, #str)
			endsOf[str] = ends
		end
		return ends
	end
	assert(#letterEnds("aé1") == 3 and letterEnds("aé1")[2] == 3, "ESP letters")
	local S, styles = {}, {}
	local function textWidth(str, size)
		if S.fontName == "Monospace" then return #letterEnds(str) * 0.531 * size end
		local sum = 0
		for _, code in utf8.codes(str) do sum += ADVANCE[code - 31] or 500 end
		return sum * SCALE[S.fontName] * size / 1000
	end
	local function write(str, at, size, color, depth, outline, centred)
		local o = take(TEXT)
		set(o, "Text", str) set(o, "Size", size) set(o, "Font", S.font) set(o, "Center", centred)
		set(o, "Outline", outline) set(o, "ZIndex", 11 + depth) set(o, "Position", at) set(o, "Color", color)
	end
	local function text(x, y, size, first, r1, second, r2)
		local str = second and first .. second or first
		y = math.floor(y)
		if r1.flat and (not second or r2.flat and r2.color[0] == r1.color[0]) then
			write(str, Vector2.new(math.floor(x), y), size, r1.color[0], 0, true, true)
			return
		end
		local at, last = Vector2.new(math.floor(x - textWidth(str, size) / 2), y), (second and r2 or r1).color[32]
		write(str, at, size, last, 0, true, false)
		write(str, at, size, last, 1, false, false)
		local depth = 2
		local function paint(part, r, from)
			local ends = letterEnds(part)
			local bands = r.flat and 1 or math.min(#ends, 10)
			for i = bands, 1, -1 do
				write(str:sub(1, from + ends[math.ceil(i * #ends / bands)]), at, size,
					r.color[index((i - 1) / math.max(bands - 1, 1))], depth, false, false)
				depth += 1
			end
		end
		if second then paint(second, r2, #first) end
		paint(first, r1, 0)
	end
	local BODY = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm",
		"RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
	local JOINT_UP = { 0, 0.8, 0, 0.6, 1, 0, 0.6, 1, 0, 1, 1, 0, 1, 1, 0 }
	local BONES = { { 1, 2 }, { 2, 3 }, { 2, 4 }, { 4, 5 }, { 5, 6 }, { 2, 7 }, { 7, 8 }, { 8, 9 },
		{ 3, 10 }, { 10, 11 }, { 11, 12 }, { 3, 13 }, { 13, 14 }, { 14, 15 } }
	local CORNERS, outlines = {}, {}
	for i = 0, 7 do CORNERS[i] = Vector3.new(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1) end
	local function turn(a, b, c) return (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) end
	for key = 0, 26 do
		if key ~= 13 then
			local side = Vector3.new(key % 3 - 1, key // 3 % 3 - 1, key // 9 - 1)
			local view, dots = CFrame.lookAt(side * 10, Vector3.zero), {}
			for i = 0, 7 do
				local p = view:PointToObjectSpace(CORNERS[i])
				table.insert(dots, { x = p.X / -p.Z, y = p.Y / -p.Z, i = i })
			end
			table.sort(dots, function(a, b) if a.x == b.x then return a.y < b.y end return a.x < b.x end)
			local hull = {}
			for pass = 1, 2 do
				local base = #hull
				for n = 1, 8 do
					local p = dots[pass == 1 and n or 9 - n]
					while #hull - base >= 2 and turn(hull[#hull - 1], hull[#hull], p) <= 1e-9 do table.remove(hull) end
					table.insert(hull, p)
				end
				table.remove(hull)
			end
			assert(#hull == (math.abs(side.X) + math.abs(side.Y) + math.abs(side.Z) == 1 and 4 or 6), "ESP box outline")
			for n, p in hull do hull[n] = p.i end
			outlines[key] = hull
		end
	end
	local list, memory, nextScan = {}, {}, 0
	local function scan(now)
		nextScan = now + 0.1
		table.clear(list)
		local eye, mine = cam.CFrame.Position, LP:GetAttribute("TeamID")
		eachTarget(function(model, player)
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if not (root and hum and hum.Health > 0) then return end
			local mate = player ~= nil and mine ~= nil and player:GetAttribute("TeamID") == mine
			if player and not Toggles[mate and "EspTeam" or "EspPlayers"].Value then return end
			local far = (root.Position - eye).Magnitude
			if far <= Options.EspRange.Value then
				local hidden = Toggles.EspHidden.Value and not visible({ model = model, part = model:FindFirstChild("Head") or root }, true)
				table.insert(list, { model = model, root = root, hum = hum, player = player, mate = mate, far = far, hidden = hidden })
			end
		end, Toggles.EspPlayers.Value or Toggles.EspTeam.Value, Toggles.EspDummies.Value, false)
		table.sort(list, function(a, b) return a.far < b.far end)
		for model in memory do
			if not model.Parent then memory[model] = nil end
		end
	end
	local PAINTED = { box = "EspBoxGradient", fill = "EspFillGradient", glow = "EspGlowFillGradient",
		glowLine = "EspGlowLineGradient", skeleton = "EspSkeletonGradient",
		tracer = "EspTracerGradient", path = "EspPathGradient", arrow = "EspArrowGradient" }
	local function read()
		S.max, S.size = Options.EspMax.Value, Options.EspTextSize.Value
		S.fontName = Options.EspFont.Value
		S.font = Drawing.Fonts[S.fontName]
		S.name, S.weapon, S.distance = Toggles.EspName.Value, Toggles.EspWeapon.Value, Toggles.EspDistance.Value
		S.box, S.boxStyle, S.thick = Toggles.EspBox.Value, Options.EspBoxStyle.Value, Options.EspBoxThick.Value
		S.corner, S.outline, S.fill = Options.EspBoxCorner.Value / 100, Toggles.EspBoxOutline.Value, Toggles.EspFill.Value
		S.health, S.barSide, S.barWidth = Toggles.EspHealth.Value, Options.EspHealthSide.Value, Options.EspHealthWidth.Value
		S.barRound, S.barText, S.barTrail = Toggles.EspHealthRound.Value, Toggles.EspHealthText.Value, Toggles.EspHealthTrail.Value
		S.glow, S.glowStyle, S.soft = Toggles.EspGlow.Value, Options.EspGlowStyle.Value, Toggles.EspGlowSoft.Value
		S.glowThick = Options.EspGlowThick.Value
		S.skeleton, S.boneThick = Toggles.EspSkeleton.Value, Options.EspSkeletonThick.Value
		S.tracer, S.tracerFrom, S.tracerThick = Toggles.EspTracer.Value, Options.EspTracerFrom.Value, Options.EspTracerThick.Value
		S.tracerFade = Toggles.EspTracerFade.Value
		S.path, S.pathThick = Toggles.EspPath.Value, Options.EspPathThick.Value
		S.arrows, S.arrowRadius = Toggles.EspArrows.Value, Options.EspArrowRadius.Value / 100
		S.arrowSize = Options.EspArrowSize.Value
		S.nameRamp, S.weaponRamp, S.distanceRamp = ramp("EspNameGradient"), ramp("EspWeaponGradient"), ramp("EspDistanceGradient")
		S.barRamp, S.numberRamp, S.damageRamp = ramp("EspHealthGradient"), ramp("EspHealthNumberGradient"), ramp("EspDamageGradient")
		table.clear(styles)
	end
	local function styleFor(e)
		local key = e.mate and "EspTeamGradient" or e.hidden and "EspHiddenGradient" or "normal"
		local st = styles[key]
		if not st then
			local tint = key ~= "normal" and ramp(key)
			st = {}
			for part, id in PAINTED do
				local own = ramp(id)
				st[part] = tint and tinted(own, tint) or own
			end
			styles[key] = st
		end
		return st
	end
	local view, mid = Vector2.zero, Vector2.zero
	local eye, ahead, across, above = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero
	local midX, midY, zoomX, zoomY, focal = 0, 0, 0, 0, 0
	local function project(point)
		local q = point - eye
		local depth = q:Dot(ahead)
		if depth < 0.5 then return end
		return midX + q:Dot(across) / depth * zoomX, midY - q:Dot(above) / depth * zoomY, depth
	end
	local count, polyX, polyY, polyN, polySign, polyBox, polyE = 0, {}, {}, {}, {}, {}, {}
	local function slot()
		polyX[count + 1], polyY[count + 1] = polyX[count + 1] or {}, polyY[count + 1] or {}
		return polyX[count + 1], polyY[count + 1]
	end
	local function addPolygon(n)
		local X, Y = slot()
		local E = polyE[count + 1] or {}
		polyE[count + 1] = E
		local area, x0, y0, x1, y1 = 0, math.huge, math.huge, -math.huge, -math.huge
		for k = 1, n do
			local m = k % n + 1
			local x, y, ex, ey = X[k], Y[k], X[m] - X[k], Y[m] - Y[k]
			E[k * 3 - 2], E[k * 3 - 1], E[k * 3] = ex, ey, 0.5 * math.sqrt(ex * ex + ey * ey)
			area += x * Y[m] - X[m] * y
			x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
		end
		if math.abs(area) < 1 then return end
		count += 1
		polyN[count], polySign[count] = n, area > 0 and 1 or -1
		polyBox[count] = polyBox[count] or {}
		local b = polyBox[count]
		b[1], b[2], b[3], b[4] = x0, y0, x1, y1
	end
	local function addPart(cf, half)
		local from = cf:PointToObjectSpace(eye)
		local outline = outlines[(from.X > half.X and 2 or from.X < -half.X and 0 or 1)
			+ (from.Y > half.Y and 6 or from.Y < -half.Y and 0 or 3) + (from.Z > half.Z and 18 or from.Z < -half.Z and 0 or 9)]
		if not outline then return end
		local f, r, u = cf:VectorToObjectSpace(ahead), cf:VectorToObjectSpace(across), cf:VectorToObjectSpace(above)
		local X, Y = slot()
		for k, corner in outline do
			local q = CORNERS[corner] * half - from
			local depth = q:Dot(f)
			if depth < 0.5 then return end
			X[k], Y[k] = midX + q:Dot(r) / depth * zoomX, midY - q:Dot(u) / depth * zoomY
		end
		addPolygon(#outline)
	end
	local function addHead(cf, half)
		local from = cf:PointToObjectSpace(eye)
		local flat = Vector3.new(from.X, 0, from.Z)
		if flat.Magnitude < 0.01 then return end
		local toward = flat.Unit * half.X * 1.08
		local side = Vector3.new(-toward.Z, 0, toward.X)
		local near = Vector3.new(0, from.Y > 0 and -half.Y or half.Y, 0) * 0.95
		local X, Y = slot()
		for k = 1, 10 do
			local angle = math.rad(k <= 5 and -135 + k * 45 or -180 + k * 45)
			local x, y = project(cf:PointToWorldSpace(toward * math.cos(angle) + side * math.sin(angle) + (k <= 5 and near or -near)))
			if not x then return end
			X[k], Y[k] = x, y
		end
		addPolygon(10)
	end
	local function clip(j, ax, ay, dx, dy, sign, first)
		local X, Y, E, s = polyX[j], polyY[j], polyE[j], polySign[j]
		local t0, t1 = 0, 1
		for k = 1, polyN[j] do
			local ex, ey, slack = E[k * 3 - 2], E[k * 3 - 1], E[k * 3]
			local near = (ex * (ay - Y[k]) - ey * (ax - X[k])) * s
			local rate = (ex * dy - ey * dx) * s
			if rate <= slack and rate >= -slack then
				if near < -slack then return end
				if near <= slack and first and (ex * dx + ey * dy) * s * sign > 0 then return end
			elseif rate > 0 then
				if -near / rate > t0 then t0 = -near / rate end
			elseif -near / rate < t1 then
				t1 = -near / rate
			end
		end
		if t1 - t0 > 0.001 then return t0, t1 end
	end
	local spanA, spanB = {}, {}
	local function outlineUnion(out)
		local n = 0
		local function keep(x1, y1, x2, y2)
			out[n + 1], out[n + 2], out[n + 3], out[n + 4] = x1, y1, x2, y2
			n += 4
		end
		for i = 1, count do
			local X, Y, corners = polyX[i], polyY[i], polyN[i]
			for k = 1, corners do
				local m = k % corners + 1
				local ax, ay, bx, by = X[k], Y[k], X[m], Y[m]
				local dx, dy, spans = bx - ax, by - ay, 0
				local lx, hx, ly, hy = math.min(ax, bx), math.max(ax, bx), math.min(ay, by), math.max(ay, by)
				for j = 1, count do
					local b = polyBox[j]
					if j ~= i and hx >= b[1] and lx <= b[3] and hy >= b[2] and ly <= b[4] then
						local t0, t1 = clip(j, ax, ay, dx, dy, polySign[i], i < j)
						if t0 then
							local at = spans
							while at > 0 and spanA[at] > t0 do
								spanA[at + 1], spanB[at + 1] = spanA[at], spanB[at]
								at -= 1
							end
							spanA[at + 1], spanB[at + 1] = t0, t1
							spans += 1
						end
					end
				end
				local done = 0
				for c = 1, spans do
					if spanA[c] > done + 0.01 then keep(ax + dx * done, ay + dy * done, ax + dx * spanA[c], ay + dy * spanA[c]) end
					done = math.max(done, spanB[c])
				end
				if done < 0.99 then keep(ax + dx * done, ay + dy * done, bx, by) end
			end
		end
		return n
	end
	local rows, rowLo, rowHi, rowSlopeLo, rowSlopeHi, rowOf = {}, {}, {}, {}, {}, {}
	local function spansAt(y)
		local n = 0
		for i = 1, count do
			local b = polyBox[i]
			if y >= b[2] and y <= b[4] then
				local X, Y, corners = polyX[i], polyY[i], polyN[i]
				local lo, hi, slopeLo, slopeHi = math.huge, -math.huge, 0, 0
				for k = 1, corners do
					local q = k % corners + 1
					local y0, y1 = Y[k], Y[q]
					if y0 ~= y1 and (y0 - y) * (y1 - y) <= 0 then
						local slope = (X[q] - X[k]) / (y1 - y0)
						local x = X[k] + slope * (y - y0)
						if x < lo then lo, slopeLo = x, slope end
						if x > hi then hi, slopeHi = x, slope end
					end
				end
				if hi > lo then
					local at = n
					while at > 0 and rowLo[at] > lo do
						rowLo[at + 1], rowHi[at + 1], rowSlopeLo[at + 1], rowSlopeHi[at + 1], rowOf[at + 1] =
							rowLo[at], rowHi[at], rowSlopeLo[at], rowSlopeHi[at], rowOf[at]
						at -= 1
					end
					rowLo[at + 1], rowHi[at + 1], rowSlopeLo[at + 1], rowSlopeHi[at + 1], rowOf[at + 1] = lo, hi, slopeLo, slopeHi, i
					n += 1
				end
			end
		end
		return n
	end
	local function fillUnion(out, step, from, to)
		table.clear(rows)
		for i = 1, count do
			for k = 1, polyN[i] do table.insert(rows, math.round(polyY[i][k])) end
		end
		if step then
			for y = from + step, to, step do table.insert(rows, math.round(y)) end
		end
		table.sort(rows)
		local size, top = 0, rows[1]
		for r = 2, #rows do
			local bottom = rows[r]
			if bottom - top >= 2 or r == #rows and bottom > top then
				local n, half = spansAt((top + bottom) / 2), (bottom - top) / 2
				local s = 1
				while s <= n do
					local left, right, reach = s, s, rowHi[s]
					while s < n and rowLo[s + 1] <= reach + 0.5 do
						s += 1
						if rowHi[s] > reach then reach, right = rowHi[s], s end
					end
					local a, b = polyBox[rowOf[left]], polyBox[rowOf[right]]
					local lean, tilt = rowSlopeLo[left] * half, rowSlopeHi[right] * half
					out[size + 1] = math.clamp(rowLo[left] - lean, a[1], a[3])
					out[size + 2] = math.clamp(reach - tilt, b[1], b[3])
					out[size + 3] = math.clamp(reach + tilt, b[1], b[3])
					out[size + 4] = math.clamp(rowLo[left] + lean, a[1], a[3])
					out[size + 5], out[size + 6] = top, bottom
					size += 6
					s += 1
				end
				top = bottom
			end
		end
		return size
	end
	do
		for i, xs in { { 0, 10, 10, 0 }, { 5, 15, 15, 5 } } do
			local X, Y = slot()
			for k = 1, 4 do X[k], Y[k] = xs[k], k > 2 and 10 or 0 end
			addPolygon(4)
		end
		local out, length, fill, area = {}, 0, {}, 0
		for i = 1, outlineUnion(out), 4 do length += math.sqrt((out[i + 2] - out[i]) ^ 2 + (out[i + 3] - out[i + 1]) ^ 2) end
		for i = 1, fillUnion(fill), 6 do
			area += (fill[i + 1] - fill[i] + fill[i + 2] - fill[i + 3]) / 2 * (fill[i + 5] - fill[i + 4])
		end
		assert(math.abs(length - 50) < 0.5, "ESP highlighter outline")
		assert(math.abs(area - 150) < 1, "ESP highlighter fill")
		count = 0
	end
	local function parts(e)
		if not e.parts then
			e.parts = {}
			for i, name in BODY do
				local part = e.model:FindFirstChild(name)
				if part then e.parts[i] = { part, part.Size / 2 } end
			end
		end
		return e.parts
	end
	local SHAPES = { { 2, 3 }, { 4 }, { 5, 6 }, { 7 }, { 8, 9 }, { 10 }, { 11, 12 }, { 13 }, { 14, 15 } }
	local raw = {}
	local function build(e, shape, st)
		count = 0
		local body = parts(e)
		if body[1] then addHead(body[1][1].CFrame, body[1][2]) end
		for _, pair in SHAPES do
			local main, below = body[pair[1]], pair[2] and body[pair[2]]
			if main then
				local cf, half = main[1].CFrame, main[2]
				if below then
					cf *= CFrame.new(0, -below[2].Y, 0)
					half += Vector3.new(0, below[2].Y, 0)
				end
				addPart(cf, half)
			end
		end
		local top, bottom = math.huge, -math.huge
		for i = 1, count do top, bottom = math.min(top, polyBox[i][2]), math.max(bottom, polyBox[i][4]) end
		local step = math.max((bottom - top) / 12, 6)
		shape.top, shape.tall = top, math.max(bottom - top, 1)
		shape.fillSize = count > 0 and S.glowStyle ~= "Outline" and fillUnion(shape.fill, not st.glow.flat and step, top, bottom) or 0
		local out, size = shape.lines, 0
		for i = 1, S.glowStyle ~= "Fill" and outlineUnion(raw) or 0, 4 do
			local x, y, dx, dy = raw[i], raw[i + 1], raw[i + 2] - raw[i], raw[i + 3] - raw[i + 1]
			local cuts = st.glowLine.flat and 1 or math.max(math.ceil(math.sqrt(dx * dx + dy * dy) / step), 1)
			for c = 1, cuts do
				local a, b = (c - 1) / cuts, c / cuts
				out[size + 1], out[size + 2], out[size + 3], out[size + 4] = x + dx * a, y + dy * a, x + dx * b, y + dy * b
				size += 4
			end
		end
		shape.lineSize = size
	end
	local function highlight(e, m, st, x, y, per, now)
		local shape = m.shape
		if not shape then
			shape = { fill = {}, lines = {}, made = 0 }
			m.shape = shape
		end
		if now - shape.made >= 1 / 40 then
			shape.made, shape.x, shape.y, shape.per = now, x, y, per
			build(e, shape, st)
		end
		local k = per / shape.per
		local ox, oy = x - shape.x * k, y - shape.y * k
		local fill, lines, top, tall = shape.fill, shape.lines, shape.top, shape.tall
		local paint = st.glow
		for i = 1, shape.fillSize, 6 do
			local high, low = math.round(oy + fill[i + 4] * k), math.round(oy + fill[i + 5] * k)
			local c = index(((fill[i + 4] + fill[i + 5]) / 2 - top) / tall)
			local o = take(BANDS)
			set(o, "PointA", Vector2.new(ox + fill[i] * k, high))
			set(o, "PointB", Vector2.new(ox + fill[i + 1] * k, high))
			set(o, "PointC", Vector2.new(ox + fill[i + 2] * k, low))
			set(o, "PointD", Vector2.new(ox + fill[i + 3] * k, low))
			set(o, "Color", paint.color[c])
			set(o, "Transparency", paint.alpha[c])
		end
		local edges, thick, soft = st.glowLine, S.glowThick, S.soft
		for i = 1, shape.lineSize, 4 do
			local a, b = Vector2.new(ox + lines[i] * k, oy + lines[i + 1] * k), Vector2.new(ox + lines[i + 2] * k, oy + lines[i + 3] * k)
			local c = index(((lines[i + 1] + lines[i + 3]) / 2 - top) / tall)
			local color, alpha = edges.color[c], edges.alpha[c]
			if soft then line(a, b, color, thick + 4, alpha * 0.25, SOFT) end
			line(a, b, color, thick, alpha)
		end
		if shape.fillSize > 0 or shape.lineSize > 0 then return oy + top * k, oy + (top + tall) * k end
	end
	local function shade(a, b, t0, t1, r, thick, pieces)
		if r.flat or t0 == t1 then pieces = 1 end
		for i = 1, pieces do
			local c = index(t0 + (t1 - t0) * (i - 0.5) / pieces)
			line(a:Lerp(b, (i - 1) / pieces), a:Lerp(b, i / pieces), r.color[c], thick, r.alpha[c])
		end
	end
	local jointX, jointY = {}, {}
	local function bones(e, st, top, height)
		table.clear(jointX)
		for i, p in parts(e) do
			jointX[i], jointY[i] = project(p[1].CFrame:PointToWorldSpace(Vector3.new(0, p[2].Y * JOINT_UP[i], 0)))
		end
		for _, bone in BONES do
			local a, b = bone[1], bone[2]
			if jointX[a] and jointX[b] then
				local from, to = Vector2.new(jointX[a], jointY[a]), Vector2.new(jointX[b], jointY[b])
				local t0, t1 = (jointY[a] - top) / height, (jointY[b] - top) / height
				if height >= 60 then line(from, to, BLACK, S.boneThick + 2, 0.6 * st.skeleton.alpha[index((t0 + t1) / 2)], EDGE) end
				shade(from, to, t0, t1, st.skeleton, S.boneThick, 2)
			end
		end
	end
	local function edge(a, b, t0, t1, st, outline, pieces)
		if outline then line(a, b, BLACK, S.thick + 2, 0.85 * st.box.alpha[index((t0 + t1) / 2)], EDGE) end
		shade(a, b, t0, t1, st.box, S.thick, pieces or 1)
	end
	local function snap(v)
		return S.thick % 2 == 1 and math.round(v) or math.floor(v) + 0.5
	end
	local function flatBox(left, top, right, bottom, st)
		left, top, right, bottom = snap(left), snap(top), snap(right), snap(bottom)
		local outline = S.outline and bottom - top >= 30
		if S.boxStyle == "Full" then
			local a, b, c, d = Vector2.new(left, top), Vector2.new(right, top), Vector2.new(left, bottom), Vector2.new(right, bottom)
			edge(a, b, 0, 0, st, outline)
			edge(c, d, 1, 1, st, outline)
			edge(a, c, 0, 1, st, outline, 8)
			edge(b, d, 0, 1, st, outline, 8)
		else
			local lx, ly, k = (right - left) * S.corner, (bottom - top) * S.corner, S.corner
			for _, x in { left, right } do
				local dx = x == left and lx or -lx
				local high, low = Vector2.new(x, top), Vector2.new(x, bottom)
				edge(high, Vector2.new(x + dx, top), 0, 0, st, outline)
				edge(high, Vector2.new(x, top + ly), 0, k, st, outline, 3)
				edge(low, Vector2.new(x + dx, bottom), 1, 1, st, outline)
				edge(low, Vector2.new(x, bottom - ly), 1, 1 - k, st, outline, 3)
			end
		end
	end
	local cornersOnScreen = {}
	local function solidBox(e, st)
		local at, look = e.root.Position, e.root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local cf = CFrame.lookAt(at, at + (flat.Magnitude > 0.01 and flat or Vector3.zAxis))
		for i = 0, 7 do
			local x, y = project(cf:PointToWorldSpace(CORNERS[i] * Vector3.new(1.8, 2.7, 1.1) - Vector3.new(0, 0.4, 0)))
			if not x then return end
			cornersOnScreen[i] = Vector2.new(x, y)
		end
		for i = 0, 7 do
			for _, bit in { 1, 2, 4 } do
				if i // bit % 2 == 0 then
					local high = i // 2 % 2 == 1 and 0 or 1
					edge(cornersOnScreen[i], cornersOnScreen[i + bit], high, bit == 2 and 0 or high, st, false, 4)
				end
			end
		end
	end
	local function healthBar(e, m, left, top, right, bottom, dt)
		local hum, width = e.hum, S.barWidth
		local health = hum.Health >= hum.MaxHealth and 1 or math.clamp(hum.Health / hum.MaxHealth, 0, 1)
		m.shown = m.shown and m.shown + (health - m.shown) * math.min(1, dt * 14) or health
		if math.abs(m.shown - health) < 0.003 then m.shown = health end
		m.lost = S.barTrail and math.max(m.shown, (m.lost or health) - dt * 0.4) or m.shown
		local flat = S.barSide == "Bottom"
		left, top, right, bottom = math.floor(left), math.floor(top), math.floor(right), math.floor(bottom)
		local length = flat and right - left or bottom - top
		local x = flat and left or S.barSide == "Left" and left - width - 4 or right + 5
		local y = flat and bottom + 4 or top
		local w, h = flat and length or width, flat and width or length
		local round = S.barRound and width // 2 or 0
		image(PLATE, SOLID, x - 1, y - 1, w + 2, h + 2, rgb(14, 14, 20), 0.85, S.barRound and round + 1 or 0)
		image(BAR, barPicture(S.barRamp, flat), x, y, w, h, WHITE, 1, round)
		local empty, ghost = length * (1 - m.shown), length * (m.lost - m.shown)
		local dark = empty - ghost
		if dark >= 0.5 then
			if flat then cover(x + length - dark, y, dark, width, rgb(14, 14, 20)) else cover(x, y, width, dark, rgb(14, 14, 20)) end
		end
		if ghost >= 0.5 then
			local gx, gy, gw, gh = x, y + dark, width, ghost
			if flat then gx, gy, gw, gh = x + length - empty, y, ghost, width end
			image(GHOST, barPicture(S.damageRamp, flat), gx, gy, gw, gh, WHITE, 1)
		end
		if S.barText and health < 1 then
			local str, size = tostring(math.ceil(hum.Health)), S.size - 2
			if flat then
				text(x + length + 14, y + width / 2 - size / 2, size, str, S.numberRamp)
			else
				text(S.barSide == "Left" and x - 12 or x + width + 12, y + math.clamp(empty - size / 2, 0, math.max(length - size, 0)),
					size, str, S.numberRamp)
			end
		end
		return flat and width + 5 or 0
	end
	local function tracerLine(x, y, top, bottom, st)
		local from = S.tracerFrom
		local origin = from == "Mouse" and UIS:GetMouseLocation()
			or Vector2.new(view.X / 2, from == "Top" and 0 or from == "Center" and view.Y / 2 or view.Y)
		local to = Vector2.new(x, from == "Bottom" and bottom or from == "Top" and top or y)
		local r = st.tracer
		local pieces = (S.tracerFade or not r.flat) and 8 or 1
		for i = 1, pieces do
			local c = index((i - 0.5) / pieces)
			local strength = S.tracerFade and 0.1 + 0.9 * i / pieces or 1
			line(origin:Lerp(to, (i - 1) / pieces), origin:Lerp(to, i / pieces), r.color[c], S.tracerThick, r.alpha[c] * strength)
		end
	end
	local function record(m, feet, now)
		local points, length = m.points, Options.EspPathTime.Value
		if not points then
			points = {}
			m.points = points
		end
		while points[1] and now - points[1].t > length do table.remove(points, 1) end
		local last = points[#points]
		if not last or (feet - last.at).Magnitude > 0.5 and now - last.t >= length / 15 then
			table.insert(points, { at = feet, t = now })
		end
	end
	local function trail(m, feet, r)
		local points = m.points
		local from, was
		for i = 1, #points + 1 do
			local at = points[i] and points[i].at or feet
			local x, y = project(at)
			local here = x and Vector2.new(x, y)
			local gap = was and (at - was).Magnitude or 0
			if from and here and gap > 0.05 and gap < 40 then
				local t = i / (#points + 1)
				line(from, here, r.color[index(t)], S.pathThick, r.alpha[index(t)] * t)
			end
			from, was = here, at
		end
	end
	local function arrow(e, st, m)
		local rel = cam.CFrame:PointToObjectSpace(e.root.Position)
		local look, to, dir = cam.CFrame.LookVector, e.root.Position - cam.CFrame.Position, nil
		if look.X * to.X + look.Z * to.Z < 0 then
			if math.abs(rel.X) > 1 or not m.side then m.side = rel.X < 0 and -1 or 1 end
			dir = Vector2.new(m.side, 0)
		else
			dir = Vector2.new(rel.X, -rel.Y) * squash
			dir = dir.Magnitude > 0.01 and dir.Unit or Vector2.yAxis
		end
		local picture = arrowPicture(st.arrow, S.arrowSize, math.floor(math.atan2(dir.Y, dir.X) / math.pi * 32 + 0.5) % 64)
		local corner = mid + dir * (view.Y / 2 * S.arrowRadius + S.arrowSize / 2) - Vector2.one * (picture.side / 2)
		image(ARROW, picture.data, math.floor(corner.X), math.floor(corner.Y), picture.side, picture.side, WHITE, 1)
	end
	local function bounds(at)
		local cx, cy, depth = project(at)
		if not cx or depth <= 1 then return end
		local per = focal / depth
		local w, h = 3.6 * per * squash.X, 5.4 * per * squash.Y
		local left, top = cx - w / 2, cy - 2.3 * per * squash.Y
		if left + w < 0 or left > view.X or top + h < 0 or top > view.Y then return end
		return cx, cy, depth, left, top, w, h
	end
	local drawn, pointed = 0, 0
	local function draw(e, now, dt)
		local root, hum = e.root, e.hum
		if not root.Parent or hum.Health <= 0 then return end
		local m = memory[e.model]
		if not m then
			m = {}
			memory[e.model] = m
		end
		local at = root.Position
		local feet = at - Vector3.new(0, 2.9, 0)
		if S.path then record(m, feet, now) else m.points = nil end
		local cx, cy, depth, left, top, w, h = bounds(at)
		if not cx then
			if S.arrows and pointed < S.max then
				pointed += 1
				arrow(e, styleFor(e), m)
			end
			return
		end
		if drawn >= S.max then return end
		drawn += 1
		local st, right, bottom = styleFor(e), left + w, top + h
		if S.path then trail(m, feet, st.path) end
		if S.glow then highlight(e, m, st, cx, cy, focal / depth, now) end
		if S.fill then image(FILL, fillPicture(st.fill), left, top, w, h, WHITE, 1) end
		if S.box then
			if S.boxStyle == "3D" then solidBox(e, st) else flatBox(left, top, right, bottom, st) end
		end
		local below = bottom + 4
		if S.health then below += healthBar(e, m, left, top, right, bottom, dt) end
		if S.skeleton then bones(e, st, top, h) end
		if S.tracer then tracerLine(cx, cy, top, bottom, st) end
		if S.name then text(cx, top - S.size - 4, S.size, e.player and e.player.DisplayName or e.model.Name, S.nameRamp) end
		local item
		if S.weapon and e.player then
			local fighter = Fighters:GetFighter(e.player)
			item = fighter and fighter.EquippedItem and fighter.EquippedItem.Name
		end
		local far = S.distance and math.floor((at - eye).Magnitude) .. " studs"
		if item and far then
			text(cx, below, S.size, item .. "  |  ", S.weaponRamp, far, S.distanceRamp)
		elseif item then
			text(cx, below, S.size, item, S.weaponRamp)
		elseif far then
			text(cx, below, S.size, far, S.distanceRamp)
		end
	end
	local mirror, double = {}, { parts = {} }
	local function drawServer(now)
		if server.status then
			text(mid.X, mid.Y + 80, S.size + 2, "experimental: " .. server.status, ramp("ExpStatusGradient"))
		end
		local spot, char = server.spot, LP.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not (spot and root and Toggles.ExpShow.Value) then return end
		local away = (spot.Position - root.Position).Magnitude
		local label = Toggles.ExpLabel.Value and ramp("ExpLabelGradient")
		if away >= 1e5 or away < 4 then
			if label then
				text(mid.X, mid.Y + 98, S.size,
					away < 4 and "server: where you are" or ("server: in the void, %.1fM studs away"):format(away / 1e6), label)
			end
			return
		end
		local words = ("server: %.0f studs"):format(away)
		local st = { glow = ramp("ExpFillGradient"), glowLine = ramp("ExpLineGradient"), tracer = ramp("ExpTracerGradient") }
		local cx, cy, depth, left, top, w, h = bounds(spot.Position)
		if cx then
			local bottom = top + h
			if Toggles.ExpBody.Value then
				for i, name in BODY do
					local part = char:FindFirstChild(name)
					double.parts[i] = part and { { CFrame = spot * root.CFrame:ToObjectSpace(part.CFrame) }, part.Size / 2 }
				end
				S.glowStyle, S.glowThick, S.soft = "Fill + outline", 1, true
				local high, low = highlight(double, mirror, st, cx, cy, focal / depth, now)
				if high then top, bottom = high, low end
			end
			if Toggles.ExpTracer.Value then
				S.tracerFrom, S.tracerThick, S.tracerFade = "Bottom", 2, true
				tracerLine(cx, cy, top, bottom, st)
			end
			if label then text(cx, top - S.size - 4, S.size, words, label) end
		elseif label then
			text(mid.X, mid.Y + 98, S.size, words, label)
		end
	end
	local last = os.clock()
	drawEsp = function()
		local now = os.clock()
		local dt = math.min(now - last, 0.1)
		last = now
		for _, l in layers do l.used = 0 end
		local esp, mirrored = Toggles.Esp.Value, server.spot or server.status
		if not esp then nextScan = 0 end
		if esp or mirrored then
			if esp and now >= nextScan then scan(now) end
			read()
			view = cam.ViewportSize
			mid = view / 2
			local cf = cam.CFrame
			focal = mid.Y / math.tan(math.rad(cam.FieldOfView) / 2)
			eye, ahead, across, above = cf.Position, cf.LookVector, cf.RightVector, cf.UpVector
			midX, midY, zoomX, zoomY = mid.X, mid.Y, focal * squash.X, focal * squash.Y
			drawn, pointed = 0, 0
			for _, e in (esp and list or {}) do
				if drawn >= S.max and pointed >= S.max then break end
				guard(draw, e, now, dt)
			end
			if mirrored then guard(drawServer, now) end
		end
		for _, l in layers do
			for i = l.used + 1, l.shown do l[i].d.Visible = false end
			l.shown = l.used
		end
	end
	Library:OnUnload(function()
		for _, l in layers do
			for _, o in ipairs(l) do o.d:Remove() end
		end
	end)
end)()
RunService:BindToRenderStep("Mercury", Enum.RenderPriority.Last.Value + 1, function(dt)
	unstretch()
	cam = Workspace.CurrentCamera
	if not cam then return end
	local k = Toggles.Stretch.Value and Options.StretchScale.Value or 1
	squash = Vector2.new(math.min(1 / k, 1), math.min(k, 1))
	guard(world)
	guard(frame, dt)
	guard(drawEsp)
	if k ~= 1 then
		clean = cam.CFrame
		cam.CFrame = clean * CFrame.new(0, 0, 0, squash.X, 0, 0, 0, squash.Y, 0, 0, 0, 1)
		stretched = cam.CFrame
	end
end)
Library:GiveSignal(RunService.Heartbeat:Connect(unstretch))
Library:OnUnload(function()
	RunService:UnbindFromRenderStep("Mercury")
	unstretch()
	for _, o in overrides do
		if o.game ~= nil then o.inst[o.prop] = o.game end
	end
	if fovHold.game then fovHold.inst.FieldOfView = fovHold.game end
	grade:Destroy()
end)
local ClientViewModel = require(PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem.ClientViewModel)
local Enums = require(ReplicatedStorage.Modules.EnumLibrary)
local viewModels = PlayerScripts.Modules.ViewModels
local function rebuild(item, skin)
	local old = item.ViewModel
	local module = viewModels:FindFirstChild(skin, true) or viewModels:FindFirstChild(item.Name, true)
	local class = module and require(module) or ClientViewModel
	local new = class.new({ Data = {
		[Enums:ToEnum("Name")] = skin,
		[Enums:ToEnum("Wrap")] = old:Get("Wrap"),
		[Enums:ToEnum("ObjectID")] = old:Get("ObjectID"),
	} }, item)
	if old._shirt_id then new:SetArmsData(old._shirt_id, old._left_arm_color, old._right_arm_color) end
	new:SetParent(old.Model.Parent)
	item.ViewModel = new
	if item.IsEquipped then new:Equip(true) end
	old:Unequip()
	old:Destroy()
end
local stock = setmetatable({}, { __mode = "k" })
local broken = setmetatable({}, { __mode = "k" })
local function dress()
	local fighter = Fighters.LocalFighter
	if not fighter then return end
	for _, item in fighter.Items do
		local vm = item.ViewModel
		if vm then
			stock[item] = stock[item] or { skin = vm.Name, wrap = vm:Get("Wrap") }
			local was, pick = stock[item], picks[item.Name] or {}
			local skin = pick.skin and ItemLibrary.ViewModels[pick.skin] and pick.skin or was.skin
			if vm.Name ~= skin and broken[item] ~= skin then
				broken[item] = skin
				rebuild(item, skin)
				broken[item], vm = nil, item.ViewModel
			end
			local wrap = was.wrap
			if pick.wrap then wrap = { Name = pick.wrap } end
			local current = vm:Get("Wrap")
			if (current and current.Name) ~= (wrap and wrap.Name) then
				vm:Set("Wrap", wrap)
				vm:_UpdateWrap()
			end
		end
	end
end
local PlayerData = require(PlayerScripts.Controllers.PlayerDataController)
local faked = setmetatable({}, { __mode = "k" })
local function real(entry, field)
	local mark = faked[entry] and faked[entry][field]
	if mark and entry[field] == mark.fake then return mark.real end
	return entry[field]
end
local function write(entry, field, name)
	local value, mark = real(entry, field), nil
	local want = value
	if name then
		local old = faked[entry] and faked[entry][field]
		mark = old and old.fake.Name == name and old or { fake = { Name = name } }
		mark.real, want = value, mark.fake
	end
	faked[entry] = faked[entry] or {}
	faked[entry][field] = mark
	if entry[field] == want then return false end
	entry[field] = want
	return true
end
local function relabel()
	local changed = false
	for _, entry in PlayerData:Get("WeaponInventory") do
		local pick = picks[entry.Name] or {}
		changed = write(entry, "Skin", pick.skin and ItemLibrary.ViewModels[pick.skin] and pick.skin) or changed
		changed = write(entry, "Wrap", pick.wrap) or changed
	end
	if changed then PlayerData.CurrentData:Replicate("WeaponInventory") end
end
local drawn = setmetatable({}, { __mode = "k" })
local function icons()
	local ui = Fighters.LocalFighter and Fighters.LocalFighter.FighterInterface
	if not ui then return end
	for _, group in { { ui.Hotbar._hotbar_slots, "Icon" }, { ui.EquippedDisplays._equipped_displays, "WeaponIcon" } } do
		for _, element in group[1] do
			local vm = element.ClientItem.ViewModel
			if vm and drawn[element] ~= vm then
				drawn[element] = vm
				element[group[2]].Image = vm:GetImage()
			end
		end
	end
end
local hidden = {}
local function vignette(show)
	if show then
		for frame in hidden do frame.Visible = true end
		table.clear(hidden)
		return
	end
	for _, item in Fighters.LocalFighter and Fighters.LocalFighter.Items or {} do
		local scope = item.ItemInterface and item.ItemInterface.Mouse and item.ItemInterface.Mouse.Scope
		if scope then
			for _, frame in { scope.CircleFrame, scope.BlurFrame } do
				if frame.Visible then hidden[frame], frame.Visible = true, false end
			end
		end
	end
end
local StaticViewModel = require(PlayerScripts.Modules.StaticModel.StaticViewModel)
local shown, preview
local function showPreview()
	local gun = Options.SkinGun.Value
	if not gun then return end
	local pick, data = picks[gun] or {}, PlayerData:GetWeaponData(gun)
	local skin, wrap = pick.skin, pick.wrap
	if not (skin and ItemLibrary.ViewModels[skin]) then
		local own = data and real(data, "Skin")
		skin = own and ItemLibrary.ViewModels[own.Name] and own.Name or gun
	end
	if not wrap then
		local own = data and real(data, "Wrap")
		wrap = own and CosmeticLibrary.Cosmetics[own.Name] and own.Name
	end
	local key = wrap and skin .. " + " .. wrap or skin
	if key == shown then return end
	shown = key
	local new
	task.spawn(guard, function()
		new = StaticViewModel.new(skin)
		new:DeleteAnimationContextSubModels("ShowInEquipment")
		if wrap then new:SetWrap({ Name = wrap }) end
	end)
	Options.SkinPreview:SetObject(new and new.Model)
	if new then
		local frame, size = new.Model:GetBoundingBox()
		local side = size.X < size.Z and frame.RightVector or frame.LookVector
		Options.SkinPreview:SetCameraCFrame(CFrame.lookAt(frame.Position + (side + Vector3.new(0, 0.15, 0)).Unit * size.Magnitude, frame.Position))
	end
	if preview then preview:Destroy() end
	preview = new and new.Model
	caption:SetText(key)
end
local held
local function weapon()
	local item = Fighters.LocalFighter and Fighters.LocalFighter.EquippedItem
	if item and item.Name ~= held then
		held = item.Name
		Options.SkinGun:SetValue(held)
	end
	task.spawn(guard, dress)
	task.spawn(guard, relabel)
	guard(icons)
	guard(showPreview)
	guard(vignette, not Toggles.NoVignette.Value)
end
Library:GiveSignal(RunService.Heartbeat:Connect(function() guard(weapon) end))
local setCFrame = ClientViewModel.SetCFrame
ClientViewModel.SetCFrame = function(self, cf)
	if Toggles.Viewmodel.Value and self.ClientItem.ClientFighter == Fighters.LocalFighter then
		local view = Workspace.CurrentCamera.CFrame
		local rel = view:ToObjectSpace(cf)
		cf = view * CFrame.new(rel.Position + Vector3.new(Options.VmX.Value, Options.VmY.Value, -Options.VmZ.Value))
			* CFrame.fromEulerAnglesYXZ(math.rad(Options.VmPitch.Value), math.rad(Options.VmYaw.Value), math.rad(Options.VmRoll.Value))
			* rel.Rotation
	end
	return setCFrame(self, cf)
end
Library:OnUnload(function()
	ClientViewModel.SetCFrame = setCFrame
	picks = {}
	task.spawn(guard, dress)
	task.spawn(guard, relabel)
	guard(icons)
	guard(vignette, true)
	if preview then preview:Destroy() end
end)
;(function()
	local SoundService = game:GetService("SoundService")
	local Utility = require(ReplicatedStorage.Modules.Utility)
	local SoundLibrary = require(ReplicatedStorage.Modules.SoundLibrary)
	local SAVE = "Mercury/Rivals/sounds.json"
	local built, mine = {
		{ "Neverlose", "8726881116" }, { "Game Stomp", "314390675" }, { "Game Stomp 2", "330595293" },
		{ "OSU", "7147454322" }, { "Bameware", "3124331820" }, { "Hitmarker", "160432334" }, { "Skeet", "4817809188" },
		{ "Rust", "5043539486" }, { "Lazer Beam", "130791043" }, { "Bow Hit", "1053296915" }, { "Bow", "3442683707" },
		{ "TF2 Hitsound", "3455144981" }, { "TF2 Critical", "296102734" },
	}, {}
	for _, file in { "[minecraft] XP gain", "[minecraft] bow ding", "[minecraft] button", "[minecraft] egg throw",
		"[minecraft] hitsound", "[minecraft] old hitsound", "aimbooster", "ben", "bonk", "brotato", "click", "kick",
		"money claim", "mouthsound", "pop", "quaver", "regulus", "satisfying click", "spiral knight", "tavern misc1c",
		"ting", "trident pierce", "water drop", "zelda" } do
		local path = "astral-dahood/sounds/" .. file .. ".wav"
		if isfile(path) then
			local name = file:gsub("^%[minecraft%] ", "MC ")
			table.insert(built, { name:sub(1, 1):upper() .. name:sub(2), path })
		end
	end
	pcall(function()
		for _, s in HttpService:JSONDecode(readfile(SAVE)) do
			if type(s[1]) == "string" and type(s[2]) == "string" then table.insert(mine, s) end
		end
	end)
	local function names(only)
		local out = {}
		for _, s in only or built do table.insert(out, s[1]) end
		if not only then
			for _, s in mine do table.insert(out, s[1]) end
		end
		return out
	end
	local function source(name)
		for _, list in { built, mine } do
			for _, s in list do
				if s[1] == name then return s[2] end
			end
		end
	end
	local assets = {}
	local function resolve(raw)
		if assets[raw] then return assets[raw] end
		local id
		if raw:match("^%d+$") then
			id = "rbxassetid://" .. raw
		elseif raw:match("^rbxasset") then
			id = raw
		else
			pcall(function()
				local path = raw
				if raw:match("^https?://") then
					path = ("Mercury/Rivals/sound_%d_%s.%s"):format(#raw, raw:gsub("%W", ""):sub(-40),
						raw:match("%.(%a%a%a)$") or "mp3")
					if not isfile(path) then writefile(path, game:HttpGet(raw)) end
				end
				if isfile(path) then id = getcustomasset(path) end
			end)
		end
		assets[raw] = id
		return id
	end
	local last = {}
	local function play(key, previewing)
		local now = os.clock()
		if not previewing and now - (last[key] or 0) < 0.03 then return end
		last[key] = now
		local raw = source(Options[key .. "Choice"].Value)
		local id = raw and resolve(raw)
		if not id then
			if previewing then Library:Toast("That sound could not be loaded", "Error") end
			return
		end
		local sound = Instance.new("Sound")
		sound.Name, sound.SoundId = "MercurySound", id
		sound.Volume = Options[key .. "Volume"].Value
		local speed = Options[key .. "Speed"].Value
		sound.PlaybackSpeed = speed
		local shift = Options[key .. "Pitch"].Value / speed
		if math.abs(shift - 1) > 0.01 then
			local effect = Instance.new("PitchShiftSoundEffect")
			effect.Octave = shift
			effect.Parent = sound
		end
		sound.Parent = SoundService
		sound.Ended:Connect(function() sound:Destroy() end)
		sound:Play()
		task.delay(20, sound.Destroy, sound)
	end
	local function preload(key)
		local raw = source(Options[key .. "Choice"].Value)
		if raw then task.spawn(resolve, raw) end
	end
	local Tab = Tabs.Notifications:AddSubTab("Sounds", "volume-2")
	local function soundBox(box, key, default, tip)
		box:AddToggle(key .. "Sound", { Text = "Custom sound", Tooltip = tip })
		box:AddToggle(key .. "Mute", { Text = "Mute original" })
		local dep = box:AddDependencyBox()
		dep:AddDropdown(key .. "Choice", { Text = "Sound", Values = names(), Default = default, Searchable = true,
			Callback = function() if Options[key .. "Choice"] then preload(key) end end })
		dep:AddSlider(key .. "Volume", { Text = "Volume", Default = 1, Min = 0, Max = 5, Rounding = 2, Compact = true })
		dep:AddSlider(key .. "Pitch", { Text = "Pitch", Default = 1, Min = 0.5, Max = 2, Rounding = 2, Suffix = "x",
			Compact = true })
		dep:AddSlider(key .. "Speed", { Text = "Speed", Default = 1, Min = 0.5, Max = 2, Rounding = 2, Suffix = "x",
			Compact = true })
		dep:AddButton({ Text = "Preview", Func = function() task.spawn(play, key, true) end })
		dep:SetupDependencies({ { Toggles[key .. "Sound"], true } })
		preload(key)
	end
	soundBox(Tab:AddLeftGroupbox("Hit", "crosshair"), "Hit", "Skeet", "When your shot lands")
	soundBox(Tab:AddRightGroupbox("Kill", "skull"), "Kill", "Neverlose", "When you eliminate someone")
	soundBox(Tab:AddLeftGroupbox("Shoot", "zap"), "Shoot", "Lazer Beam", "Every time your gun fires")
	soundBox(Tab:AddLeftGroupbox("Win", "trophy"), "Win", "OSU", "When you win a round or the match")
	local Mine = Tab:AddRightGroupbox("My sounds", "plus")
	local function refresh()
		for _, key in { "Hit", "Kill", "Shoot", "Win" } do
			local drop = Options[key .. "Choice"]
			local chosen = drop.Value
			drop:SetValues(names())
			drop:SetValue(source(chosen) and chosen or "Skeet")
		end
		Options.SoundMine:SetValues(names(mine))
		Options.SoundMine:SetValue(nil)
		pcall(writefile, SAVE, HttpService:JSONEncode(mine))
	end
	local function forget(name)
		for i = #mine, 1, -1 do
			if mine[i][1] == name then table.remove(mine, i) end
		end
	end
	Mine:AddInput("SoundName", { Text = "Name", Placeholder = "My sound" })
	Mine:AddInput("SoundSource", { Text = "Sound", Placeholder = "ID, link or file name" })
	Mine:AddButton({ Text = "Add sound", Func = function()
		local name, raw = Options.SoundName.Value:match("^%s*(.-)%s*$"), Options.SoundSource.Value:match("^%s*(.-)%s*$")
		if name == "" or raw == "" then return Library:Toast("Enter a name and a sound first", "Error") end
		for _, s in built do
			if s[1] == name then return Library:Toast("That name is taken", "Error") end
		end
		if not resolve(raw) then return Library:Toast("That sound could not be loaded", "Error") end
		forget(name)
		table.insert(mine, { name, raw })
		refresh()
		Library:Toast("Added " .. name, "Success")
	end })
	Mine:AddDropdown("SoundMine", { Text = "Your sounds", Values = names(mine), AllowNull = true })
	Mine:AddButton({ Text = "Delete selected", Risky = true, Func = function()
		local name = Options.SoundMine.Value
		if not name then return end
		forget(name)
		refresh()
	end })
	local kinds = {}
	for _, id in SoundLibrary.EliminationSounds do kinds[id] = "Kill" end
	for _, id in { 16810041280, 18221725850, 18239670056 } do kinds["rbxassetid://" .. id] = "Win" end
	local createSound = Utility.CreateSound
	local function hooked(self, id, volume, ...)
		local key = kinds[id]
		if not key then return createSound(self, id, volume, ...) end
		if Toggles[key .. "Sound"].Value then task.defer(play, key) end
		if not Toggles[key .. "Mute"].Value then return createSound(self, id, volume, ...) end
		local sound = createSound(self, id, 0, ...)
		if typeof(sound) == "Instance" then
			sound.Volume = 0
			sound:GetPropertyChangedSignal("Volume"):Connect(function() sound.Volume = 0 end)
		end
		return sound
	end
	local hitSound = ClientViewModel.PlayHitmarkerSound
	local function hookedHit(self, ...)
		if self.ClientItem.ClientFighter ~= Fighters.LocalFighter then return hitSound(self, ...) end
		if Toggles.HitSound.Value then task.defer(play, "Hit") end
		if not Toggles.HitMute.Value then return hitSound(self, ...) end
	end
	local viewSound = ClientViewModel.CreateSound
	local function hookedShot(self, id, volume, ...)
		local from = debug.info(2, "s")
		local callback = from and from:match("SoundCallbacks%.(.+)$")
		if callback and (callback:find("_shoot") or callback:find("_quickshot"))
			and self.ClientItem.ClientFighter == Fighters.LocalFighter then
			if Toggles.ShootSound.Value then task.defer(play, "Shoot") end
			if Toggles.ShootMute.Value then volume = 0 end
		end
		return viewSound(self, id, volume, ...)
	end
	guard(function()
		assert(viewSound, "ClientViewModel.CreateSound is gone")
		ClientViewModel.CreateSound = hookedShot
	end)
	guard(function() Utility.CreateSound = hooked end)
	guard(function()
		assert(hitSound, "ClientViewModel.PlayHitmarkerSound is gone")
		ClientViewModel.PlayHitmarkerSound = hookedHit
	end)
	Library:OnUnload(function()
		if Utility.CreateSound == hooked then Utility.CreateSound = createSound end
		if ClientViewModel.PlayHitmarkerSound == hookedHit then ClientViewModel.PlayHitmarkerSound = hitSound end
		if ClientViewModel.CreateSound == hookedShot then ClientViewModel.CreateSound = viewSound end
	end)
end)()
;(function()
	local RunService = game:GetService("RunService")
	local ItemInterface = require(PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem.ItemInterface)
	local Tab = Tabs.Notifications:AddSubTab("Messages", "bell")
	local function message(box, key, label, default, tip)
		box:AddToggle(key, { Text = label, Tooltip = tip })
		local dep = box:AddDependencyBox()
		dep:AddInput(key .. "Text", { Text = "Message", Default = default, Finished = true,
			Tooltip = "{name} {damage} {part} {health} {weapon}" })
		dep:SetupDependencies({ { Toggles[key], true } })
		return dep
	end
	local Hit = message(Tab:AddLeftGroupbox("Hit", "crosshair"), "HitNotify", "Notify on hit",
		"Hit {name} for {damage} on {part}", "When your shot or swing lands")
	Hit:AddToggle("HitStack", { Text = "Combine hits", Default = true, Tooltip = "Add up damage instead of a new card per bullet" })
	message(Tab:AddRightGroupbox("Kill", "skull"), "KillNotify", "Notify on kill", "Killed {name}", "When you eliminate someone")
	local Where = Tab:AddLeftGroupbox("Position", "move")
	local function place()
		local x, y = Options.NotifyX, Options.NotifyY
		if x and y then Library:SetNotifyPosition(x.Value, y.Value) end
	end
	Where:AddSlider("NotifyX", { Text = "Left to right", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%", Compact = true, Callback = place })
	Where:AddSlider("NotifyY", { Text = "Top to bottom", Default = 0, Min = 0, Max = 100, Rounding = 0, Suffix = "%", Compact = true, Callback = place })
	Where:AddSlider("NotifyTime", { Text = "Duration", Default = 3, Min = 1, Max = 10, Rounding = 1, Suffix = "s", Compact = true })
	local function fill(template, values)
		return (template:gsub("{(%a+)}", values))
	end
	assert(fill("Hit {name} for {damage} {x}", { name = "a%1", damage = 18 }) == "Hit a%1 for 18 {x}", "message template")
	local function card(text, icon)
		return Library:Notify({ Description = text, Icon = icon, Time = Options.NotifyTime.Value })
	end
	Where:AddButton({ Text = "Preview", Func = function()
		local sample = { name = "Player1", damage = 18, part = "Head", health = 132, weapon = "Assault Rifle" }
		card(fill(Options.HitNotifyText.Value, sample), "crosshair")
		sample.health = 0
		card(fill(Options.KillNotifyText.Value, sample), "skull")
	end })
	local stacked = {}
	local function expire(entry)
		local left = entry.ends - os.clock()
		if left > 0 then return task.delay(left, expire, entry) end
		entry.card:Destroy()
		if stacked[entry.model] == entry then stacked[entry.model] = nil end
	end
	local function hitCard(drop, values)
		if not Toggles.HitStack.Value then return card(fill(Options.HitNotifyText.Value, values), "crosshair") end
		local entry = stacked[drop.model]
		if entry then
			entry.damage += values.damage
			values.damage = entry.damage
			entry.card:ChangeDescription(fill(Options.HitNotifyText.Value, values))
		else
			entry = { model = drop.model, damage = values.damage }
			entry.card = Library:Notify({ Description = fill(Options.HitNotifyText.Value, values), Icon = "crosshair", Persist = true })
			stacked[drop.model] = entry
			task.delay(Options.NotifyTime.Value, expire, entry)
		end
		entry.ends = os.clock() + Options.NotifyTime.Value
		if values.health <= 0 then stacked[drop.model] = nil end
	end
	local watched, drops = {}, {}
	local function watch(model, player)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not hum or watched[hum] then return end
		local last = hum.Health
		watched[hum] = hum.HealthChanged:Connect(function(health)
			local now = os.clock()
			while drops[1] and now - drops[1].at > 1 do table.remove(drops, 1) end
			if health < last then
				table.insert(drops, { model = model, name = player and player.DisplayName or model.Name,
					lost = last - health, health = health, at = now })
			end
			last = health
		end)
	end
	local pending
	local function flush()
		local hits, victim = pending, nil
		pending = nil
		local best
		for i = #drops, 1, -1 do
			local drop = drops[i]
			if drop.at >= hits.at - 0.5 then
				local off = math.abs(drop.lost - hits.damage)
				if not best or off < best then victim, best = drop, off end
			end
		end
		if victim then
			for i = #drops, 1, -1 do
				if drops[i].model == victim.model then
					victim.health = math.min(victim.health, drops[i].health)
					table.remove(drops, i)
				end
			end
		end
		local item = Fighters.LocalFighter and Fighters.LocalFighter.EquippedItem
		local drop = victim or { name = "enemy", health = 1, model = "enemy" }
		local values = { name = drop.name, damage = math.round(hits.damage), part = hits.head and "Head" or "Body",
			health = math.max(math.round(drop.health), 0), weapon = item and item.Name or "?" }
		if Toggles.HitNotify.Value then hitCard(drop, table.clone(values)) end
		if Toggles.KillNotify.Value and drop.health <= 0 then card(fill(Options.KillNotifyText.Value, values), "skull") end
	end
	local damageEffect = ItemInterface.DamageEffect
	local function hooked(self, data, ...)
		if (Toggles.HitNotify.Value or Toggles.KillNotify.Value) and type(data) == "table" and type(data[K[0]]) == "number"
			and self.ClientItem.ClientFighter == Fighters.LocalFighter then
			pending = pending or { damage = 0, head = false, at = os.clock() }
			pending.damage += data[K[0]]
			pending.head = pending.head or data[K[1]] == true
		end
		return damageEffect(self, data, ...)
	end
	local nextScan = 0
	Library:GiveSignal(RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if pending and now - pending.at >= 0.1 then flush() end
		if now < nextScan or not (Toggles.HitNotify.Value or Toggles.KillNotify.Value) then return end
		nextScan = now + 0.5
		for hum, link in watched do
			if not hum:IsDescendantOf(game) then link:Disconnect() watched[hum] = nil end
		end
		eachTarget(watch, true, true, false)
	end))
	guard(function()
		assert(damageEffect, "ItemInterface.DamageEffect is gone")
		ItemInterface.DamageEffect = hooked
	end)
	place()
	Library:OnUnload(function()
		if ItemInterface.DamageEffect == hooked then ItemInterface.DamageEffect = damageEffect end
		for _, link in watched do link:Disconnect() end
	end)
end)()
;(function()
	local RunService = game:GetService("RunService")
	local WHITE, PINK, VIOLET = Color3.new(1, 1, 1), Color3.fromRGB(255, 105, 160), Color3.fromRGB(140, 120, 255)
	local Tab = Tabs.Visuals:AddSubTab("Other", "sparkles")
	local function ring(out, sides, radius, turn, inner)
		local n = inner and sides * 2 or sides
		local function point(i)
			local a = math.rad(turn) + i / n * math.pi * 2
			return Vector2.new(math.cos(a), math.sin(a)) * (inner and i % 2 == 1 and inner or radius)
		end
		for i = 0, n - 1 do table.insert(out, { point(i), point(i + 1) }) end
		return out
	end
	local function arms(gap, size, ...)
		local out = {}
		for _, d in { ... } do table.insert(out, { d.Unit * gap, d.Unit * (gap + size) }) end
		return out
	end
	local UP, DOWN, LEFT, RIGHT = Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0)
	local ORDER = { "Cross", "T", "X", "Chevron", "Circle", "Square", "Diamond", "Star", "Star of David" }
	local SHAPES = {
		Cross = function(size, gap) return arms(gap, size, UP, RIGHT, DOWN, LEFT) end,
		T = function(size, gap) return arms(gap, size, RIGHT, DOWN, LEFT) end,
		X = function(size, gap) return arms(gap, size, UP + RIGHT, DOWN + RIGHT, DOWN + LEFT, UP + LEFT) end,
		Chevron = function(size) return { { Vector2.new(-size, size), Vector2.zero }, { Vector2.zero, Vector2.new(size, size) } } end,
		Circle = function(size) return ring({}, 24, size, -90) end,
		Square = function(size) return ring({}, 4, size * 1.2, -135) end,
		Diamond = function(size) return ring({}, 4, size, -90) end,
		Star = function(size) return ring({}, 5, size, -90, size * 0.45) end,
		["Star of David"] = function(size) return ring(ring({}, 3, size, -90), 3, size, 90) end,
	}
	for _, name in ORDER do
		local segments = SHAPES[name](10, 4)
		assert(#segments > 0 and #segments <= 24, "crosshair shape " .. name)
	end
	local Box = Tab:AddLeftGroupbox("Crosshair", "crosshair")
	Box:AddToggle("Crosshair", { Text = "Custom crosshair" })
		:AddGradientPicker("CrosshairGradient", { Title = "Crosshair", Default = { PINK, VIOLET } })
	local dep = Box:AddDependencyBox()
	dep:AddDropdown("CrosshairShape", { Text = "Shape", Values = ORDER, Default = "Cross" })
	dep:AddSlider("CrosshairSize", { Text = "Size", Default = 10, Min = 2, Max = 60, Suffix = "px", Compact = true })
	dep:AddSlider("CrosshairGap", { Text = "Gap", Default = 4, Min = 0, Max = 30, Suffix = "px", Compact = true, Tooltip = "Cross, T and X" })
	dep:AddSlider("CrosshairThick", { Text = "Thickness", Default = 2, Min = 1, Max = 6, Suffix = "px", Compact = true })
	dep:AddSlider("CrosshairTurn", { Text = "Rotation", Default = 0, Min = 0, Max = 360, Suffix = "°", Compact = true })
	dep:AddSlider("CrosshairSpin", { Text = "Spin", Default = 0, Min = 0, Max = 360, Suffix = "°/s", Compact = true })
	dep:AddToggle("CrosshairPulse", { Text = "Pulse", Tooltip = "Grows and shrinks, gap included" })
	local pulsing = dep:AddDependencyBox()
	pulsing:AddSlider("CrosshairPulseSpeed", { Text = "Pulse speed", Default = 3, Min = 0.5, Max = 12, Rounding = 1, Compact = true })
	pulsing:AddSlider("CrosshairPulseAmount", { Text = "Pulse amount", Default = 50, Min = 5, Max = 90, Suffix = "%", Compact = true })
	pulsing:SetupDependencies({ { Toggles.CrosshairPulse, true } })
	dep:AddToggle("CrosshairDot", { Text = "Center dot" })
	dep:AddToggle("CrosshairOutline", { Text = "Outline", Default = true })
	dep:AddToggle("CrosshairHide", { Text = "Hide the game's crosshair", Default = true, Tooltip = "Hit markers stay" })
	dep:SetupDependencies({ { Toggles.Crosshair, true } })
	Box:AddToggle("CrosshairFollow", { Text = "Follow target",
		Tooltip = "Crosshair and FOV circles sit on your Silent Aim or Experimental target. Aiming is unchanged" })
	local function draw(kind, z)
		local d = Drawing.new(kind)
		d.ZIndex, d.Visible = z, false
		return d
	end
	local lines = {}
	for i = 1, 24 do
		lines[i] = { under = draw("Line", 20), over = draw("Line", 21) }
		lines[i].under.Color = Color3.new()
	end
	local dotUnder, dot = draw("Circle", 20), draw("Circle", 21)
	dotUnder.Filled, dot.Filled, dotUnder.Color = true, true, Color3.new()
	local function gameFrame()
		local fighter = Fighters.LocalFighter
		local item = fighter and fighter.EquippedItem
		local mouse = item and item.ItemInterface and item.ItemInterface.Mouse
		local crosshair = mouse and mouse.MouseCrosshair and mouse.MouseCrosshair.Crosshair
		return crosshair and crosshair.Frame
	end
	local hidden = {}
	local function restore()
		for layer, position in hidden do layer.Position = position end
		table.clear(hidden)
	end
	local home = {}
	local function update()
		local on, frame = Toggles.Crosshair.Value, gameFrame()
		if on and Toggles.CrosshairHide.Value and frame then
			for _, name in { "Foreground", "Background" } do
				local layer = frame:FindFirstChild(name)
				if layer and not hidden[layer] then
					for old in hidden do
						if not old.Parent then hidden[old] = nil end
					end
					hidden[layer], layer.Position = layer.Position, UDim2.fromScale(0, 100)
				end
			end
		elseif next(hidden) then
			restore()
		end
		local scope = frame and frame.Parent and frame.Parent:FindFirstChild("Scope")
		local show = on and (Library.Toggled or (frame ~= nil and frame.Visible and not (scope and scope.Visible)))
		local scale = 1
		if Toggles.CrosshairPulse.Value then
			scale += Options.CrosshairPulseAmount.Value / 100 * math.sin(os.clock() * Options.CrosshairPulseSpeed.Value * math.pi)
		end
		local centre, size, gap = aimPoint(), Options.CrosshairSize.Value * scale, Options.CrosshairGap.Value * scale
		if frame and (home[frame] or glide.offset.Magnitude > 0.5) then
			for old in home do
				if not old.Parent then home[old] = nil end
			end
			home[frame] = home[frame] or frame.Position
			local room = frame.Parent.AbsoluteSize
			frame.Position = home[frame] + UDim2.fromScale(glide.offset.X / room.X, glide.offset.Y / room.Y)
		end
		local segments = show and SHAPES[Options.CrosshairShape.Value](size, gap) or {}
		local angle = math.rad(Options.CrosshairTurn.Value + os.clock() * Options.CrosshairSpin.Value)
		local cos, sin = math.cos(angle), math.sin(angle)
		local function place(p) return centre + Vector2.new(p.X * cos - p.Y * sin, p.X * sin + p.Y * cos) end
		local colors, thick, outline = Options.CrosshairGradient.Value, Options.CrosshairThick.Value, Toggles.CrosshairOutline.Value
		for i, line in lines do
			local s = segments[i]
			line.over.Visible, line.under.Visible = s ~= nil, s ~= nil and outline
			if s then
				local a, b = place(s[1]), place(s[2])
				local cap = (b - a).Unit
				line.over.From, line.over.To, line.over.Thickness = a, b, thick
				line.under.From, line.under.To, line.under.Thickness = a - cap, b + cap, thick + 2
				line.over.Color = colorAt(colors, math.clamp(((a.Y + b.Y) / 2 - centre.Y) / (size + gap) / 2 + 0.5, 0, 1))
			end
		end
		local dotted = show and Toggles.CrosshairDot.Value
		dot.Visible, dotUnder.Visible = dotted, dotted and outline
		if dotted then
			dot.Position, dot.Radius, dot.Color = centre, thick, colorAt(colors, 0.5)
			dotUnder.Position, dotUnder.Radius = centre, thick + 1
		end
	end
	RunService:BindToRenderStep("MercuryCrosshair", Enum.RenderPriority.Last.Value + 3, update)
	local Bullets = Tab:AddRightGroupbox("Bullet tracers", "activity")
	Bullets:AddToggle("Bullet", { Text = "Custom tracers", Tooltip = "Guns that hit instantly" })
		:AddGradientPicker("BulletGradient", { Title = "Tracer", Default = { PINK, VIOLET } })
	local more = Bullets:AddDependencyBox()
	more:AddDropdown("BulletStyle", { Text = "Style", Values = { "Beam", "Glow", "Lightning" }, Default = "Glow" })
	more:AddSlider("BulletWidth", { Text = "Width", Default = 0.1, Min = 0.02, Max = 0.6, Rounding = 2, Compact = true })
	more:AddSlider("BulletTime", { Text = "Duration", Default = 0.8, Min = 0.1, Max = 4, Rounding = 1, Suffix = "s", Compact = true })
	more:AddToggle("BulletHide", { Text = "Hide the game's tracers", Default = true })
	more:SetupDependencies({ { Toggles.Bullet, true } })
	local queue, live = {}, {}
	local function piece(from, to, width, color, see)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = Workspace.Terrain, Workspace.Terrain
		a.WorldPosition, b.WorldPosition = from, to
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Width0, beam.Width1, beam.Color = width, width, color
		beam.FaceCamera, beam.LightEmission, beam.LightInfluence = true, 1, 0
		beam.Transparency = NumberSequence.new(see)
		beam.Parent = a
		table.insert(live, { a = a, b = b, beam = beam, see = see, born = os.clock(), life = Options.BulletTime.Value })
	end
	local function tracer(from, to)
		local style, width, colors = Options.BulletStyle.Value, Options.BulletWidth.Value, Options.BulletGradient.Value
		if style == "Lightning" then
			local last, steps = from, 10
			local jag = math.min((to - from).Magnitude / 25, 1.5)
			for i = 1, steps do
				local point = from:Lerp(to, i / steps)
				if i < steps then point += Vector3.new(rand() - 0.5, rand() - 0.5, rand() - 0.5) * jag end
				piece(last, point, width, ColorSequence.new(colorAt(colors, (i - 1) / steps), colorAt(colors, i / steps)), 0)
				last = point
			end
		elseif style == "Glow" then
			piece(from, to, width * 3, colors, 0.7)
			piece(from, to, width * 0.6, ColorSequence.new(WHITE), 0)
		else
			piece(from, to, width, colors, 0)
		end
	end
	local TracerEffect = require(PlayerScripts.Modules.TracerEffect)
	local play = TracerEffect.Play
	local function hooked(self, data, extra, options, ...)
		if Toggles.Bullet.Value and type(data) == "table" and data.IsLocal and type(options) == "table"
			and options.MuzzlePosition and data.RaycastResults then
			for _, hit in data.RaycastResults do
				if hit.Position then table.insert(queue, { options.MuzzlePosition, hit.Position }) end
			end
			if Toggles.BulletHide.Value then return end
		end
		return play(self, data, extra, options, ...)
	end
	guard(function()
		assert(play, "TracerEffect.Play is gone")
		TracerEffect.Play = hooked
	end)
	Library:GiveSignal(RunService.Heartbeat:Connect(function()
		for _, shot in queue do tracer(shot[1], shot[2]) end
		table.clear(queue)
		local now = os.clock()
		for i = #live, 1, -1 do
			local t = live[i]
			local age = (now - t.born) / t.life
			if age >= 1 then
				t.a:Destroy()
				t.b:Destroy()
				table.remove(live, i)
			else
				t.beam.Transparency = NumberSequence.new(t.see + (1 - t.see) * age)
			end
		end
	end))
	Library:OnUnload(function()
		if TracerEffect.Play == hooked then TracerEffect.Play = play end
		for _, t in live do t.a:Destroy() t.b:Destroy() end
		RunService:UnbindFromRenderStep("MercuryCrosshair")
		for _, line in lines do line.under:Remove() line.over:Remove() end
		dot:Remove()
		dotUnder:Remove()
		restore()
		for frame, position in home do frame.Position = position end
	end)
end)()
local Mech = require(PlayerScripts.Controllers.MechanicsController)
local walkSpeed, doubleJump = Mech._GetWalkSpeed, Mech.DoubleJumpRequest
local hop, wasAir = 1, false
function Mech._GetWalkSpeed(self, sliding)
	local result = walkSpeed(self, sliding)
	if Toggles.MoveSpeed.Value then result *= Options.MoveSpeedMult.Value end
	if sliding and Toggles.SlideBoost.Value then result *= Options.SlideMult.Value end
	if Toggles.Bhop.Value then result *= math.min(hop, Options.BhopMax.Value) end
	return result
end
function Mech.DoubleJumpRequest(self)
	if not Toggles.InfJump.Value then return doubleJump(self) end
	if self.LocalFighter and not self.LocalFighter:IsGrounded() then self:DoubleJump() end
end
function syncSpeed() task.spawn(guard, Mech._UpdateWalkSpeed, Mech) end
local lift, ghost = nil, {}
local function down(key) return UIS:IsKeyDown(Enum.KeyCode[key]) and 1 or 0 end
local function movement()
	local fighter, char = Fighters.LocalFighter, LP.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and Toggles.Noclip.Value and keyHeld(Options.NoclipKey) then
		for _, p in char:GetChildren() do
			if p:IsA("BasePart") and p.CanCollide then ghost[p], p.CanCollide = true, false end
		end
	elseif next(ghost) then
		for p in ghost do p.CanCollide = true end
		table.clear(ghost)
	end
	if root and Toggles.Fly.Value and keyHeld(Options.FlyKey) then
		if not (lift and lift.Parent == root) then
			lift = Instance.new("BodyVelocity")
			lift.MaxForce, lift.Parent = Vector3.one * 1e8, root
		end
		local way = Vector3.zero
		if not UIS:GetFocusedTextBox() then
			way = cam.CFrame.LookVector * (down("W") - down("S")) + cam.CFrame.RightVector.Unit * (down("D") - down("A"))
				+ Vector3.yAxis * (down("Space") - down("LeftControl"))
		end
		lift.Velocity = way.Magnitude > 0.1 and way.Unit * Options.FlySpeed.Value or Vector3.zero
		return
	elseif lift then
		lift:Destroy()
		lift = nil
	end
	if not (root and fighter and fighter.Entity) then return end
	local hum = fighter.Entity.Humanoid
	if Toggles.Strafe.Value and hum.FloorMaterial == Enum.Material.Air then
		local way = hum.MoveDirection
		if way.Magnitude > 0.01 then
			local v = root.AssemblyLinearVelocity
			local flat = way.Unit * math.max(Vector3.new(v.X, 0, v.Z).Magnitude, hum.WalkSpeed)
			root.AssemblyLinearVelocity = Vector3.new(flat.X, v.Y, flat.Z)
			fighter.Entity:AirborneRedirect()
		end
	end
end
Library:GiveSignal(RunService.PreSimulation:Connect(function() guard(movement) end))
Library:GiveSignal(RunService.Heartbeat:Connect(function()
	local fighter = Fighters.LocalFighter
	local hum = fighter and fighter.Entity and fighter.Entity.Humanoid
	if not hum then return end
	local air, before, jumping = hum.FloorMaterial == Enum.Material.Air, hop, false
	if Toggles.Bhop.Value then
		task.spawn(function() jumping = Mech:IsInputDown("Jump") end)
	end
	if not jumping then
		hop = 1
	elseif air and not wasAir then
		hop = math.min(hop + 0.1, Options.BhopMax.Value)
	end
	wasAir = air
	if hop ~= before then syncSpeed() end
end))
Library:OnUnload(function()
	rawset(Mech, "_GetWalkSpeed", nil)
	rawset(Mech, "DoubleJumpRequest", nil)
	syncSpeed()
	if lift then lift:Destroy() end
	for p in ghost do p.CanCollide = true end
end)
;(function()
	local SETTLE, HOP = 0.25, 0.03
	local LINGER = 0.15
	local LONG = 60
	local Duels = require(PlayerScripts.Controllers.DuelController)
	local EnumLibrary = require(ReplicatedStorage.Modules.EnumLibrary)
	local useItem = ReplicatedStorage.Remotes.Replication.Fighter.UseItem
	local camRemote = ReplicatedStorage.Remotes.Replication.Fighter.UpdateCameraRotation
	local CameraController = require(PlayerScripts.Controllers.CameraController)
	local function face(pitch, yaw)
		local function byte(a)
			return utf8.char(math.clamp(math.floor(a % (2 * math.pi) / (2 * math.pi) * 256 + 0.5), 0, 255))
		end
		camRemote:FireServer(byte(pitch) .. byte(yaw), nil)
	end
	local state = { equipAt = 0, reloadAt = 0, switchAt = 0, nextHit = 0, since = 0, ready = 0, swing = 0, at = Vector3.zero,
		stay = 0 }
	local seen = setmetatable({}, { __mode = "k" })
	local Indicators =
		require(PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.FighterInterface.DamageIndicators)
	local hurt = { at = -9 }
	local indicate = Indicators.Create
	function Indicators.Create(self, data, ...)
		local source = type(data) == "table" and data[K[2]]
		if source and data[K[0]] ~= 0 then hurt.source, hurt.at = source, tick() end
		return indicate(self, data, ...)
	end
	Library:OnUnload(function() Indicators.Create = indicate end)
	local sent = {}
	local function had(at)
		for i = #sent, 1, -1 do
			if sent[i][1] <= at then return sent[i][2] end
		end
	end
	local function nearest(at, now)
		local best, bd = nil, 20
		for i = #sent, 1, -1 do
			if now - sent[i][1] > 0.3 then break end
			local d = (at - sent[i][2]).Magnitude
			if d < bd then best, bd = sent[i][2], d end
		end
		return best
	end
	local function arrive(spot, now)
		if (spot.Position - state.at).Magnitude > LONG then state.ready = now + SETTLE + 2 * LP:GetNetworkPing() end
	end
	local function zoned(tag, at, margin)
		for _, part in CollectionService:GetTagged(tag) do
			local p, half = part.CFrame:PointToObjectSpace(at), part.Size / 2 + Vector3.one * margin
			if math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z then return true end
		end
		return false
	end
	local function deadly(at) return not zoned("OutOfBoundsSafePart", at, 0) and zoned("OutOfBoundsPart", at, 2) end
	local function voidSpot()
		return CFrame.new(-rand(800000, 8000000), rand(6000, 9000), -rand(800000, 8000000))
	end
	local SHIFTS = { Vector3.zero, Vector3.new(14, 0, 0), Vector3.new(-14, 0, 0), Vector3.new(0, 0, 14),
		Vector3.new(0, 0, -14) }
	local FACES = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
	local function trapSpot(offset, me)
		local best, top
		for _, part in CollectionService:GetTagged("OutOfBoundsPart") do
			if part:GetAttribute("KillDelay") ~= 0 then continue end
			local half = part.Size / 2
			for _, face in FACES do
				local into = -offset:Dot(part.CFrame:VectorToWorldSpace(face))
				if into <= 1.5 then continue end
				local near = part.CFrame:PointToObjectSpace(me):Max(Vector3.one - half):Min(half - Vector3.one)
				local at = part.CFrame * (near * (Vector3.one - face:Abs()) + half * face + face)
				local score = into - (at - me).Magnitude / 1000
				if (not top or score > top) and not zoned("OutOfBoundsPart", at, 0.5) and zoned("OutOfBoundsPart", at + offset, 0)
					and not zoned("OutOfBoundsSafePart", at + offset, 0) then
					best, top = at, score
				end
			end
		end
		return best
	end
	local function empty(item) return (item.Data.Ammo or 0) == 0 and (item.Data.AmmoReserve or 0) == 0 end
	local function pickItem(fighter, want)
		local guns = {}
		for _, item in fighter.Items do
			if want == "Melee" or want == "Knife" then
				if item.Info.Type == "Melee" and (want == "Melee" or item.Name == "Knife") then return item end
			elseif item.Info.Type == "Gun" and not item.Info.IsProjectile then
				guns[item.Data.ItemIndex] = item
			end
		end
		local slot = want == "Secondary" and 2 or 1
		local item, other = guns[slot], guns[3 - slot]
		if Toggles.ExpSwap.Value and item and empty(item) and other and not empty(other) then return other end
		return item
	end
	local PLANS = {
		{ weapon = "Primary" }, { weapon = "Knife" }, { weapon = "Secondary" },
		{ weapon = "Primary", hide = true }, { weapon = "Secondary", hide = true },
	}
	local foes = {}
	local function bestPlan(rows, current)
		local pick, top = current, -1
		for i = 1, #PLANS do
			local row = rows[i]
			local score = row and (row[1] + 1) / (row[1] + row[2] + 2) or 0.5
			if i == current then score += 0.001 end
			if score > top then pick, top = i, score end
		end
		return pick
	end
	local function learn(used, won)
		local foe = used.foe
		local rows = foe.rows[foe.weapon or "?"] or {}
		foe.rows[foe.weapon or "?"] = rows
		rows[used.plan] = rows[used.plan] or { 0, 0 }
		rows[used.plan][won and 1 or 2] += 1
	end
	local function meet(player)
		local foe = foes[player.UserId] or { player = player, plan = 1, rows = {} }
		foes[player.UserId], foe.player, state.foe = foe, player, foe
		local theirs = Fighters:GetFighter(player)
		local item = theirs and theirs.EquippedItem
		if item and item.Name ~= "Fists" and (item.Info.Type == "Gun" or item.Info.Type == "Melee") then
			foe.weapon = item.Name
		end
	end
	local function track(foe, at, now, home)
		local shown = nearest(at, now)
		local beside = shown ~= nil
		local near = beside or (at - home).Magnitude < 200
		if near and not foe.near then
			foe.near = now
			if beside then
				local offset = at - shown - Vector3.yAxis * 1.75
				if foe.offset and (offset - foe.offset).Magnitude > 1.5 then foe.fails = 0 end
				foe.offset = offset
			end
		elseif foe.near and not near then
			foe.stay, foe.near = (foe.stay or now - foe.near) * 0.7 + (now - foe.near) * 0.3, nil
		end
	end
	local function planFor(duel, fighter)
		local round = duel:Get("RoundNum")
		if state.planned ~= duel or state.round ~= round then
			state.planned, state.round, state.used = duel, round, nil
			local foe = state.foe
			if foe then foe.near = nil end
			state.trap = nil
			local theirs = foe and Fighters:GetFighter(foe.player)
			if theirs and theirs:Get("EnvironmentID") == fighter:Get("EnvironmentID") then
				foe.plan = bestPlan(foe.rows[foe.weapon or "?"] or {}, foe.plan)
				state.used = { foe = foe, plan = foe.plan }
			end
		end
		return Toggles.ExpAdapt.Value and state.used and PLANS[state.used.plan] or nil
	end
	local function score(duel)
		local team, mine, theirs = LP:GetAttribute("TeamID"), 0, 0
		for id, n in duel:Get("Scores") or {} do
			if id == team then mine = n else theirs = math.max(theirs, n) end
		end
		if state.scored == duel and (mine > state.mine or theirs > state.theirs) then
			local won, foe = mine > state.mine, state.foe
			if state.used then learn(state.used, won) end
			if foe and state.trap then
				foe.fails = won and 0 or (foe.fails or 0) + 1
			elseif foe and not won then
				foe.fails = 0
			end
			state.used, state.trap = nil, nil
		end
		state.scored, state.mine, state.theirs = duel, mine, theirs
	end
	local function watch(now)
		eachTarget(function(model)
			local head, root = model:FindFirstChild("HitboxHead"), model:FindFirstChild("HumanoidRootPart")
			if not (head and root) then return end
			local at, look = head.Position, root.CFrame.LookVector
			local t = seen[model]
			if not t then
				t = { at = at, look = look, mark = at, markAt = now, still = now, quick = 0, turns = 0,
					last = -9, prior = -9, fast = -9, turn = -9, spin = -9, hurt = -9 }
				seen[model] = t
			end
			if (at - t.at).Magnitude > 25 then
				t.prior, t.last, t.mark, t.markAt = t.last, now, at, now
			elseif now - t.markAt >= 0.5 then
				local speed = ((at - t.mark) * Vector3.new(1, 0, 1)).Magnitude / (now - t.markAt)
				t.quick = speed > 60 and t.quick + 1 or 0
				if t.quick >= 2 then t.fast = now end
				t.mark, t.markAt = at, now
			end
			if look:Dot(t.look) < 0.5 then
				t.turns = now - t.turn < 0.25 and t.turns + 1 or 1
				t.turn = now
				if t.turns >= 5 then t.spin = now end
			end
			t.at, t.look = at, look
			local player = Players:GetPlayerFromCharacter(model)
			local foe = player and foes[player.UserId]
			local mine = foe and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			if mine then track(foe, at, now, mine.Position) end
			local source = now - hurt.at < 0.5 and hurt.source
			if source then
				local body = typeof(source) == "Instance" and source:IsDescendantOf(model)
				local ok, from = pcall(function() return typeof(source) == "Vector3" and source or source.Position end)
				if body or ok and (at - from).Magnitude < 25 then t.hurt = hurt.at end
			end
		end)
	end
	local function threat(t, now)
		if now - t.hurt < 4 then return 2 end
		local spammer = now - t.last < 3 and t.last - t.prior < 3
		return (spammer or now - t.fast < 3 or now - t.spin < 3) and 1 or 0
	end
	local function pickTarget(me, duel, env, now)
		local best, bd, hiding, waiting
		eachTarget(function(model)
			local hum, head = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HitboxHead")
			if not (hum and hum.Health > 0 and head) then return end
			if model:FindFirstChildOfClass("ForceField") or deflecting(model) then return end
			local player = Players:GetPlayerFromCharacter(model)
			if player then
				local theirs = duel and Fighters:GetFighter(player)
				if not (theirs and theirs:Get("EnvironmentID") == env) then return end
			end
			local far, rank = (head.Position - me).Magnitude, 0
			local t = Toggles.ExpCounter.Value and seen[model]
			rank = t and threat(t, now) or 0
			if player and (rank > 0 or far > 5000) then meet(player) end
			if t then
				if far > 5000 or far > 30 and now - t.last < 0.05 and t.last - t.prior < 3 then
					hiding = true
					if rank == 2 or now - t.still < 4 then waiting = true end
					return
				end
				t.still = now
			end
			local d = rank > 0 and -2 * rank or far
			if model == state.target then d = rank > 0 and d - 1 or -1 end
			if not bd or d < bd then best, bd = model, d end
		end)
		if waiting and not (bd and bd <= -2) then best = nil end
		return best, hiding, best ~= nil and bd <= -2
	end
	local function spotFor(model, head, info, knife)
		local gun = info.Type == "Gun"
		local root = model:FindFirstChild("HumanoidRootPart") or head
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
		if Toggles.ExpUnder.Value then
			local floor = Workspace:Raycast(head.Position, Vector3.yAxis * -12, solid)
			local depth = floor and math.clamp(floor.Distance + 4, 8, 15) or 10
			local falloff = info.RaycastDamageDropoffStartDistance
			if falloff then depth = math.min(depth, math.max(falloff - 1, 6)) end
			local reach = not gun and (knife and info.HeavyAttackReach or info.AttackReach)
			if reach then depth = math.min(depth, reach - 1) end
			while depth > 4 and deadly(head.Position - Vector3.yAxis * depth) do depth -= 2 end
			local at = head.Position - Vector3.yAxis * depth
			local from = head.Position - look * (knife and 3 or 2)
			local over = head.Position + Vector3.yAxis * 2.5
			if gun and sees(head.Position, over) then from = over end
			return CFrame.new(at) * CFrame.Angles(math.rad(90), 0, 0), from, knife and CFrame.lookAt(from, head.Position)
				or nil
		end
		local over = head.Position + Vector3.yAxis * 3
		if gun and sees(head.Position, over + Vector3.yAxis * 1.75) then
			return CFrame.new(over) * CFrame.Angles(math.rad(90), 0, 0), over + Vector3.yAxis * 1.75
		end
		local at = head.Position - look * (gun and 3 or knife and 1.6 or 2.2) + Vector3.yAxis * (knife and 0.8 or 1)
		if knife then
			local from = head.Position - look * 3
			return CFrame.lookAt(at, head.Position), from, CFrame.lookAt(from, head.Position)
		end
		return CFrame.lookAt(at, head.Position), at
	end
	local function encode(cf)
		local rx, ry, rz = cf:ToOrientation()
		return { [K[0]] = cf.X, [K[1]] = cf.Y, [K[2]] = cf.Z, [K[3]] = rx, [K[4]] = ry, [K[5]] = rz }
	end
	local function hitData(from, part, camera)
		hitParams.FilterDescendantsInstances = { part }
		local res = Workspace:Raycast(from, (part.Position - from) * 2, hitParams)
		if not res then return end
		local view = encode(camera or CFrame.lookAt(from, part.Position))
		return { [K[0]] = view, [K[1]] = view, [K[2]] = part,
			[K[3]] = encode(part.CFrame:ToObjectSpace(CFrame.new(res.Position))) }
	end
	local function swingAnim(item, base)
		local tracks = item.ViewModel and item.ViewModel.Animator._animation_tracks or {}
		local count = 1
		while tracks[base .. (count + 1)] do count += 1 end
		state.swing = state.swing % count + 1
		return EnumLibrary:ToEnum(base .. state.swing)
	end
	local function reload(item)
		local id = item:Get("ObjectID")
		local r = { item:StartReloading() }
		if r[1] then useItem:FireServer(id, EnumLibrary:ToEnum(r[2]), { [K[1]] = r[3], [K[2]] = r[4] }, nil) end
	end
	local function pace(item, field, by)
		local own = Toggles.ExpFast.Value and factory[item.Name]
		return own and own[field] and math.min(item.Info[field], own[field] / by) or item.Info[field]
	end
	local function shotGap(item)
		return item.Name == "Shorty" and 0.18 or pace(item, "ShootCooldown", item.Name == "Sniper" and 1.25 or 1.45)
	end
	local function step(fighter, me, now)
		local duel = Duels:GetDuel(LP)
		local void = Toggles.VoidSpam.Value
		local function idle(why)
			state.since = 0
			if void then return voidSpot(), why end
			local last = state.target
			local hum = last and last.Parent and last:FindFirstChildOfClass("Humanoid")
			local head = hum and hum.Health > 0 and last:FindFirstChild("HitboxHead")
			if head and Toggles.ExpUnder.Value and (head.Position - me).Magnitude < 5000 then
				return CFrame.new(head.Position - Vector3.yAxis * 10), why
			end
			return nil, why
		end
		if duel and duel:Get("Status") ~= "RoundStarted" then
			state.since = 0
			return nil, "waiting for the round"
		end
		local plan = duel and planFor(duel, fighter)
		local foe = duel and Toggles.ExpAdapt.Value and state.foe
		local other = foe and foe.player.Parent and Fighters:GetFighter(foe.player)
		if not (other and other:Get("EnvironmentID") == fighter:Get("EnvironmentID")) then foe = nil end
		local peeker = foe and foe.stay and foe.stay < 0.09
		if foe and (peeker or foe.offset) and (foe.fails or 0) < 2 then
			local mine = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			local offset = foe.offset or Vector3.yAxis * 3
			local trap = state.trap or {}
			state.trap = trap
			if not trap.offset or (offset - trap.offset).Magnitude > 1.5 then
				trap.offset, trap.spots = offset, {}
				for _, shift in SHIFTS do
					table.insert(trap.spots, trapSpot(offset, me + shift))
				end
			end
			if mine and trap.spots[1] and not trap.failed then
				trap.hp, trap.since = trap.hp or mine.Health, trap.since or now
				local theirs = foe.player.Character and foe.player.Character:FindFirstChildOfClass("Humanoid")
				if now - trap.since > 30 or mine.Health <= trap.hp - 40 and theirs and mine.Health > theirs.Health then
					trap.failed = true
				else
					state.since, state.used = 0, nil
					return CFrame.new(trap.spots[math.random(#trap.spots)]), "trapping " .. foe.player.Name, true
				end
			end
		end
		if peeker then
			state.since = 0
			return voidSpot(), "out of reach of " .. foe.player.Name
		end
		local want = plan and plan.weapon or Options.ExpWeapon.Value
		local item = pickItem(fighter, want)
		if not item and plan then
			want = Options.ExpWeapon.Value
			item = pickItem(fighter, want)
		end
		if not item then return idle("no " .. want:lower() .. " weapon in your loadout") end
		if fighter.EquippedItem ~= item then
			if now >= state.equipAt then
				state.equipAt = now + 0.3
				task.spawn(fighter.EquipItem, fighter, item.Data.ItemIndex)
			end
			return idle("equipping " .. item.Name)
		end
		local info = item.Info
		local gun = info.Type == "Gun"
		if gun then
			if empty(item) then return idle("out of ammo") end
			local dry = (item.Data.Ammo or 0) == 0
			if dry and now >= state.reloadAt and now >= item._reload_cooldown then
				state.reloadAt = now + 0.5
				task.spawn(reload, item)
			end
			if dry or now < item._reload_cooldown and info.ReloadType ~= "Segmented" then return idle("reloading") end
		end
		state.nextHit = math.max(state.nextHit, (item._equip_cooldown or 0) + LP:GetNetworkPing(),
			(state.live or -1) + 1)
		local back = SETTLE + 2 * LP:GetNetworkPing()
		local env = fighter:Get("EnvironmentID") or ""
		local model, hiding, hunting = pickTarget(me, duel, env, now)
		if not model then
			if not hiding or (void and now + back < state.nextHit) then
				return idle(hiding and "hiding" or "no target")
			end
			state.since = 0
			local under = me + Vector3.new(rand(-3, 3), -8, rand(-3, 3))
			return Toggles.ExpUnder.Value and CFrame.new(under) or nil, "waiting for them to show"
		end
		if model ~= state.target then state.target, state.since = model, 0 end
		local hide = plan and plan.hide
		if hide or void and not hunting then
			if state.hidden then
				if now >= state.switchAt and now + back >= state.nextHit then
					state.hidden, state.shot, state.switchAt = false, false, now + back + Options.VoidAttack.Value / 1000
				end
			elseif now >= state.stay and (hunting and state.shot and state.nextHit > now + back
				or not hunting and (now >= state.switchAt or (state.shot and state.nextHit > state.switchAt))) then
				state.hidden, state.switchAt = true, now + Options.VoidHide.Value / 1000
			end
			if state.hidden then
				state.since = 0
				return voidSpot(), "hiding"
			end
		end
		solid.FilterDescendantsInstances = CollectionService:GetTagged("RaycastWhitelist" .. env)
		local head, knife = model.HitboxHead, want == "Knife" and item.Name == "Knife"
		local spot, from, camera = spotFor(model, head, info, knife)
		local falloff = info.RaycastDamageDropoffStartDistance
		local reach = not gun and (knife and info.HeavyAttackReach or info.AttackReach)
		local range = reach or falloff and falloff + 2 or 30
		local last, held = sent[#sent], had(now - 0.1 - 2 * LP:GetNetworkPing())
		local near = hunting and held and (held - head.Position).Magnitude <= range
			and (last[2] - head.Position).Magnitude <= range
		if near then spot = CFrame.new(last[2]) * spot.Rotation end
		arrive(spot, now)
		if state.since == 0 then state.since = now end
		if knife then
			local player = Players:GetPlayerFromCharacter(model)
			local theirs = player and Fighters:GetFighter(player)
			local turn = theirs and theirs:Get("CameraRotation")
			local _, yaw = (model:FindFirstChild("HumanoidRootPart") or head).CFrame:ToOrientation()
			face(0, turn and turn.Y or yaw)
			state.faced = true
		end
		local landed = near and 0 or HOP
		if falloff and not (held and (held - head.Position).Magnitude <= falloff + 2) then
			landed = 0.1 + 2 * LP:GetNetworkPing()
		end
		if now >= state.ready and now - state.since >= landed and now >= state.nextHit then
			local data = hitData(from, head, camera)
			if data then
				local action, args, pause = "StartShooting", { [K[1]] = data }, nil
				if gun then
					args[K[2]], pause = true, shotGap(item)
					if item.Name == "Revolver" then args[K[3]] = true end
				elseif knife then
					local stock = factory[item.Name]
					pause = math.max(info.HeavyAttackCooldown, stock and stock.HeavyAttackCooldown or 0)
					action, args[K[2]] = "StartAiming", swingAnim(item, "HeavyAttack")
				else
					args[K[2]], pause = swingAnim(item, "Attack"), pace(item, "AttackCooldown", 1.7)
				end
				useItem:FireServer(item:Get("ObjectID"), EnumLibrary:ToEnum(action), args, nil)
				state.nextHit, state.shot = now + pause, true
				if not gun then state.stay = now + LINGER end
				if gun and now < item._reload_cooldown then item._reload_cooldown = now end
			end
		end
		local using = plan and " with " .. item.Name .. (plan.hide and ", vanishing" or "") or ""
		return spot, (hunting and "hunting " or "attacking ") .. model.Name .. using
	end
	local function restore()
		if state.moved then
			state.moved.CFrame, state.moved = state.real, nil
		end
	end
	local function release()
		restore()
		if state.faced then
			state.faced = nil
			local fighter = Fighters.LocalFighter
			local mine = fighter and fighter:Get("IsSpectating") and CameraController.Rotation or Vector2.zero
			face(mine.X, mine.Y)
		end
		if state.root then
			sethiddenproperty(state.root, "PhysicsRepRootPart", nil)
			state.root = nil
		end
	end
	local function run()
		restore()
		local duel = Duels:GetDuel(LP)
		state.live = duel and duel:Get("Status") == "RoundStarted" and (state.live or tick()) or nil
		if duel then score(duel) end
		if Toggles.ExpCounter.Value then watch(tick()) end
		local char, fighter = LP.Character, Fighters.LocalFighter
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local spot, status, trapped
		if Toggles.Exp.Value and keyHeld(Options.ExpKey) and root and hum and hum.Health > 0 and fighter then
			local real = root.CFrame
			local now = tick()
			spot, status, trapped = step(fighter, real.Position, now)
			if spot and not trapped and deadly(spot.Position) then spot, status = nil, "kill zone there, staying put" end
			if spot then
				arrive(spot, now)
				state.real, state.moved, state.root = real, root, root
				sethiddenproperty(root, "PhysicsRepRootPart", Workspace.Terrain)
				root.CFrame = spot
			end
		end
		if not spot then
			release()
			state.since = 0
		end
		state.at = spot and spot.Position or root and root.Position or state.at
		table.insert(sent, { tick(), state.at })
		if #sent > 60 then table.remove(sent, 1) end
		server.spot = spot
		server.status = Toggles.ExpStatus.Value and status or nil
		server.target, server.doing = status and state.target or nil, status
	end
	RunService:BindToRenderStep("MercuryExperimental", Enum.RenderPriority.Camera.Value - 1, restore)
	Library:GiveSignal(RunService.Stepped:Connect(restore))
	Library:GiveSignal(RunService.Heartbeat:Connect(function() guard(run) end))
	Library:OnUnload(function()
		RunService:UnbindFromRenderStep("MercuryExperimental")
		release()
	end)
end)()
;(function()
	local RunService = game:GetService("RunService")
	local Card, Content, Header = Library:AddDraggableMenu("Target")
	Card.Visible = false
	Library:MakeDraggable(Card, Card)
	local scale, divider = Card:FindFirstChildOfClass("UIScale"), nil
	for _, child in Card:GetChildren() do
		if child:IsA("Frame") and child.LayoutOrder == 2 then divider = child end
	end
	assert(scale and divider, "the library's floating menu changed")
	local function new(class, props, colors)
		local object = Instance.new(class)
		for key, value in props do object[key] = value end
		if colors then Library:AddToRegistry(object, colors) end
		return object
	end
	local function label(parent, bold, color, size, props)
		props.BackgroundTransparency, props.TextSize, props.Parent = 1, size, parent
		props.TextXAlignment, props.TextTruncate = props.TextXAlignment or Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
		return new("TextLabel", props, { FontFace = bold and "BoldFont" or "Font", TextColor3 = color })
	end
	local function round(object, radius) new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = object }) end
	local body = new("Frame", { AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = Content })
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 1, Parent = body })
	local avatar = new("ImageLabel", { Size = UDim2.fromOffset(44, 44), BorderSizePixel = 0, Parent = top }, { BackgroundColor3 = "FieldColor" })
	round(avatar, 8)
	local initial = label(avatar, true, "AccentColor", 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local text = new("Frame", { BackgroundTransparency = 1, Parent = top })
	local name = label(text, true, "FontColor", 16, { Size = UDim2.new(1, 0, 0, 22) })
	local info = label(text, false, "MutedColor", 13, { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 20) })
	local health = new("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, LayoutOrder = 2, Parent = body })
	local rail = new("Frame", { Size = UDim2.new(1, -62, 0, 8), Position = UDim2.new(0, 0, 0.5, -4), BorderSizePixel = 0, Parent = health },
		{ BackgroundColor3 = "HoverColor" })
	round(rail, 4)
	local fill = new("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = rail })
	round(fill, 4)
	local gradient = new("UIGradient", { Parent = fill })
	local amount = label(health, false, "MutedColor", 13, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 56, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
	local doing = label(body, false, "AccentColor", 13, { Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 3 })
	local placed
	local function place()
		local x, y = Options.HudX, Options.HudY
		if not (x and y) then return end
		placed = UDim2.fromScale(x.Value / 100, y.Value / 100)
		Card.AnchorPoint, Card.Position = Vector2.new(x.Value / 100, y.Value / 100), placed
	end
	local PARTS = { "Title", "Avatar", "Health", "Distance", "Weapon", "Status" }
	local Box = Tabs.Experimental:AddLeftGroupbox("Target HUD", "user")
	Box:AddToggle("Hud", { Text = "Target HUD", Default = true, Tooltip = "Who Experimental is on. Open the menu to preview and drag it" })
		:AddGradientPicker("HudGradient", { Title = "Health bar", Default = { Color3.fromRGB(255, 80, 120), Color3.fromRGB(170, 90, 255) } })
	local dep = Box:AddDependencyBox()
	dep:AddDropdown("HudShow", { Text = "Show", Values = PARTS, Default = PARTS, Multi = true })
	dep:AddSlider("HudScale", { Text = "Size", Default = 100, Min = 60, Max = 180, Suffix = "%", Compact = true })
	dep:AddSlider("HudWidth", { Text = "Width", Default = 220, Min = 160, Max = 360, Suffix = "px", Compact = true })
	dep:AddSlider("HudSee", { Text = "Transparency", Default = 0, Min = 0, Max = 90, Suffix = "%", Compact = true })
	dep:AddSlider("HudX", { Text = "Left to right", Default = 50, Min = 0, Max = 100, Rounding = 1, Suffix = "%", Compact = true, Callback = place })
	dep:AddSlider("HudY", { Text = "Top to bottom", Default = 90, Min = 0, Max = 100, Rounding = 1, Suffix = "%", Compact = true, Callback = place })
	dep:SetupDependencies({ { Toggles.Hud, true } })
	place()
	Library:GiveSignal(RunService.RenderStepped:Connect(function()
		local on = Toggles.Hud.Value
		local model = on and server.target
		local hum = model and model.Parent and model:FindFirstChildOfClass("Humanoid")
		local preview = on and not hum and Library.Toggled
		Card.Visible = hum ~= nil or preview == true
		if not Card.Visible then return end
		if Card.Position ~= placed and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			local screen = Card.Parent
			local room, at = screen.AbsoluteSize - Card.AbsoluteSize, Card.AbsolutePosition - screen.AbsolutePosition
			Options.HudX:SetValue(math.clamp(at.X / math.max(room.X, 1) * 100, 0, 100))
			Options.HudY:SetValue(math.clamp(at.Y / math.max(room.Y, 1) * 100, 0, 100))
			place()
		end
		local show = Options.HudShow.Value
		local player = hum and Players:GetPlayerFromCharacter(model)
		local title, hp, max, distance, weapon, status = "Player1", 90, 150, 32, "Assault Rifle", "attacking Player1 (preview)"
		if hum then
			title, hp, max, status = player and player.DisplayName or model.Name, hum.Health, hum.MaxHealth, server.doing
			local me = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			local head = model:FindFirstChild("Head")
			distance = me and head and math.round((head.Position - me.Position).Magnitude)
			local fighter = player and Fighters:GetFighter(player)
			weapon = fighter and fighter.EquippedItem and fighter.EquippedItem.Name
		else
			player = LP
		end
		avatar.Visible, health.Visible, doing.Visible = show.Avatar == true, show.Health == true, show.Status == true
		avatar.Image = player and `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150` or ""
		initial.Text = player and "" or title:sub(1, 1):upper()
		text.Position = UDim2.fromOffset(show.Avatar and 54 or 0, 0)
		text.Size = UDim2.new(1, show.Avatar and -54 or 0, 1, 0)
		name.Text = title
		local details = {}
		if show.Distance and distance then table.insert(details, distance .. " studs") end
		if show.Weapon and weapon then table.insert(details, weapon) end
		info.Text = table.concat(details, " · ")
		local share = math.clamp(hp / math.max(max, 1), 0, 1)
		fill.Size, fill.Visible = UDim2.fromScale(share, 1), share > 0
		gradient.Color, gradient.Transparency = Options.HudGradient.Value, Options.HudGradient.Transparency
		amount.Text = math.ceil(hp) .. " HP"
		doing.Text = status or ""
		Header.Visible, divider.Visible = show.Title == true, show.Title == true
		body.Size = UDim2.fromOffset(Options.HudWidth.Value, 0)
		Card.BackgroundTransparency = Options.HudSee.Value / 100
		scale.Scale = Library.DPIScale * Options.HudScale.Value / 100
	end))
end)()
;(function()
	local Tab = Tabs.Misc:AddSubTab("Spoofer", "user-check")
	local Looks = Tab:AddLeftGroupbox("Visual (only you)", "eye")
	local Told = Tab:AddRightGroupbox("Device (everyone)", "smartphone")
	local repaint
	local function changed() repaint() end
	Looks:AddToggle("FakeName", { Text = "Name", Callback = changed, Tooltip = "Every player shows this name" })
	local nameBox = Looks:AddDependencyBox()
	nameBox:AddInput("FakeNameText", { Text = "Shown name", Default = "Mercury", Callback = changed })
	nameBox:SetupDependencies({ { Toggles.FakeName, true } })
	Looks:AddToggle("FakeLevel", { Text = "Level", Callback = changed, Tooltip = "Every player shows this level" })
	amount(Looks, "FakeLevel", "FakeLevelValue", { Text = "Level", Min = 0, Max = 9999, Callback = changed })
	Looks:AddToggle("FakeStreak", { Text = "Win streak", Callback = changed, Tooltip = "Every player shows this streak" })
	amount(Looks, "FakeStreak", "FakeStreakValue", { Text = "Win streak", Min = 0, Max = 9999, Callback = changed })
	local function nameWanted()
		local text = Options.FakeNameText.Value
		return Toggles.FakeName.Value and text ~= "" and text or nil
	end
	local function levelWanted() return Toggles.FakeLevel.Value and Options.FakeLevelValue.Value or nil end
	local function streakWanted() return Toggles.FakeStreak.Value and Options.FakeStreakValue.Value or nil end
	local holds, alive = {}, true
	local function hold(player, key, signal, read, write, wanted)
		holds[player] = holds[player] or {}
		if holds[player][key] then return end
		local h = { real = read() }
		function h.apply()
			local now, want = read(), wanted()
			if now ~= h.put then h.real = now end
			h.put = want
			if want == nil then want = h.real end
			if now ~= want then write(want) end
		end
		local link = signal:Connect(h.apply)
		function h.off()
			link:Disconnect()
			if h.put ~= nil and read() == h.put then write(h.real) end
		end
		holds[player][key] = h
		h.apply()
	end
	local reals = {}
	local function learn(name)
		if name == "" or table.find(reals, name) then return end
		table.insert(reals, name)
		table.sort(reals, function(a, b) return #a > #b end)
	end
	local function cover(player)
		learn(player.Name)
		learn(player.DisplayName)
		for _, pair in { { "Level", "Level", levelWanted }, { "StatisticDuelsWinStreak", "Win Streak", streakWanted } } do
			local attr, stat, wanted = pair[1], pair[2], pair[3]
			hold(player, "attribute " .. attr, player:GetAttributeChangedSignal(attr),
				function() return player:GetAttribute(attr) end, function(v) player:SetAttribute(attr, v) end, wanted)
			task.spawn(function()
				local board = player:WaitForChild("CustomLeaderstats", 30)
				local value = board and board:WaitForChild(stat, 30)
				if value and alive then
					hold(player, "board " .. stat, value.Changed,
						function() return value.Value end, function(v) value.Value = v end, wanted)
				end
			end)
		end
	end
	local function swap(text, real, with)
		local out, from = "", 1
		while true do
			local a, b = string.find(text, real, from, true)
			if not a then return out .. string.sub(text, from) end
			local whole = not string.find(string.sub(text, a - 1, a - 1) .. string.sub(text, b + 1, b + 1), "[%w_]")
			out ..= string.sub(text, from, a - 1) .. (whole and with or real)
			from = b + 1
		end
	end
	assert(swap("bob @bob bobby", "bob", "x") == "x @x bobby", "spoofer: name swap")
	local function faked(text)
		local want = nameWanted()
		if not want then return text end
		for _, real in reals do text = swap(text, real, "\1") end
		return (string.gsub(text, "\1", function() return want end))
	end
	local labels, added = {}, {}
	local function watch(label)
		if labels[label] or not (label:IsA("TextLabel") or label:IsA("TextButton")) then return end
		local s = {}
		function s.apply()
			local now = label.Text
			if now ~= s.put then s.real = now end
			s.put = faked(s.real)
			if now ~= s.put then label.Text = s.put end
		end
		s.link = label:GetPropertyChangedSignal("Text"):Connect(s.apply)
		s.gone = label.Destroying:Connect(function() labels[label] = nil end)
		labels[label] = s
		s.apply()
	end
	local function unwatch()
		for _, link in added do link:Disconnect() end
		table.clear(added)
		for label, s in labels do
			s.link:Disconnect()
			s.gone:Disconnect()
			if label.Text == s.put then label.Text = s.real end
		end
		table.clear(labels)
	end
	function repaint()
		for _, set in holds do
			for _, h in set do h.apply() end
		end
		if not nameWanted() then return unwatch() end
		if #added == 0 then
			for _, root in { LP.PlayerGui, Workspace } do
				table.insert(added, root.DescendantAdded:Connect(watch))
				for _, inst in root:GetDescendants() do watch(inst) end
			end
		end
		for _, s in labels do s.apply() end
	end
	for _, player in Players:GetPlayers() do cover(player) end
	Library:GiveSignal(Players.PlayerAdded:Connect(cover))
	Library:GiveSignal(Players.PlayerRemoving:Connect(function(player) holds[player] = nil end))
	local DEVICES = { PC = "MouseKeyboard", Phone = "Touch", Controller = "Gamepad", VR = "VR" }
	local Controls = require(PlayerScripts.Controllers.ControlsController)
	local device
	local function tell()
		ReplicatedStorage.Remotes.Replication.Fighter.SetControls:FireServer(device or Controls.CurrentControls)
	end
	Told:AddDropdown("SpoofDevice", { Text = "Show me as", Values = { "Real device", "PC", "Phone", "Controller", "VR" },
		Default = "Real device", Tooltip = "What everyone sees you playing on", Callback = function(pick)
			device = DEVICES[pick]
			tell()
		end })
	task.spawn(function()
		while alive do
			local fighter = Fighters.LocalFighter
			if device and fighter and fighter:Get("Controls") ~= device then tell() end
			task.wait(0.5)
		end
	end)
	local Wear = Tab:AddRightGroupbox("Avatar (only you see it)", "user")
	Wear:AddDropdown("AvatarFor", { Text = "Apply to", Values = { "Self", "Everyone" }, Multi = true, Default = {},
		Tooltip = "Everyone means all other players. Pick both to include yourself" })
	Wear:AddInput("AvatarId", { Text = "Roblox user ID", Numeric = true, Placeholder = "e.g. 156" })
	local BODY = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm",
		"RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
	local look
	local worn = {}
	local function loadLook()
		local id = tonumber(Options.AvatarId.Value)
		if not id then return Library:Toast("Enter a Roblox user ID", "Error") end
		local ok, model = pcall(function()
			local desc = Players:GetHumanoidDescriptionFromUserId(id)
			desc.HeightScale, desc.WidthScale, desc.DepthScale, desc.HeadScale = 1, 1, 1, 1
			desc.BodyTypeScale, desc.ProportionScale = 0, 0
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok then return Library:Toast("Couldn't load the avatar of user " .. id, "Error") end
		look = model
		Library:Toast("Avatar loaded", "Success")
	end
	Wear:AddButton({ Text = "Load avatar", Func = loadLook })
	local function clothes(inst)
		return inst:IsA("Accessory") or inst:IsA("Shirt") or inst:IsA("Pants") or inst:IsA("ShirtGraphic") or inst:IsA("BodyColors")
	end
	local function skin(inst) return inst:IsA("Decal") or inst:IsA("SurfaceAppearance") end
	local function dress(char, from)
		local undo, ours = {}, {}
		local function hide(inst)
			local parent = inst.Parent
			inst.Parent = nil
			table.insert(undo, function() inst.Parent = parent end)
		end
		local function add(inst, parent)
			ours[inst] = true
			inst.Parent = parent
			table.insert(undo, function() inst:Destroy() end)
		end
		local function strip()
			for _, inst in char:GetChildren() do
				if clothes(inst) and not ours[inst] then hide(inst) end
			end
		end
		strip()
		for _, name in BODY do
			local part, source = char:FindFirstChild(name), from:FindFirstChild(name)
			if part and source then
				local color = part.Color
				part.Color = source.Color
				table.insert(undo, function() part.Color = color end)
			end
		end
		local head, theirs = char:FindFirstChild("Head"), from:FindFirstChild("Head")
		if head and theirs then
			local mesh = head:Clone()
			mesh:ClearAllChildren()
			local texture, size = head.TextureID, head.Size
			table.insert(undo, function()
				head:ApplyMesh(mesh)
				head.TextureID, head.Size = texture, size
			end)
			head:ApplyMesh(theirs)
			head.TextureID, head.Size = theirs.TextureID, theirs.Size
			for _, inst in head:GetChildren() do
				local same = inst:IsA("Attachment") and theirs:FindFirstChild(inst.Name)
				if same then
					local was = inst.CFrame
					inst.CFrame = same.CFrame
					table.insert(undo, function() inst.CFrame = was end)
				elseif skin(inst) then
					hide(inst)
				end
			end
			for _, inst in theirs:GetChildren() do
				if skin(inst) then add(inst:Clone(), head) end
			end
		end
		for _, inst in from:GetChildren() do
			local handle = inst:IsA("Accessory") and inst:FindFirstChild("Handle")
			local weld = handle and handle:FindFirstChildOfClass("Weld")
			if weld then
				local first = weld.Part0 == handle
				local body = first and weld.Part1 or weld.Part0
				local target = body and char:FindFirstChild(body.Name)
				if target then
					local copy = inst:Clone()
					local h = copy.Handle
					h.CanCollide, h.CanQuery, h.CanTouch, h.Massless, h.Anchored = false, false, false, true, false
					local joint = h:FindFirstChildOfClass("Weld")
					local mine = h:FindFirstChildOfClass("Attachment")
					local there = mine and target:FindFirstChild(mine.Name)
					if there then
						joint.Part0, joint.C0, joint.Part1, joint.C1 = h, mine.CFrame, target, there.CFrame
					elseif first then joint.Part0, joint.Part1 = h, target
					else joint.Part0, joint.Part1 = target, h end
					add(copy, char)
				end
			elseif clothes(inst) and not inst:IsA("Accessory") then
				add(inst:Clone(), char)
			end
		end
		return { char = char, head = char:FindFirstChild("Head"), from = from, strip = strip, off = function()
			for i = #undo, 1, -1 do pcall(undo[i]) end
		end }
	end
	local function redress()
		local pick = Options.AvatarFor.Value
		for _, player in Players:GetPlayers() do
			local char = alive and look and (if player == LP then pick.Self else pick.Everyone) and player.Character
			local now = worn[player]
			if now and (now.char ~= char or now.from ~= look or now.head ~= char:FindFirstChild("Head")) then
				now.off()
				worn[player] = nil
			end
			if char and not worn[player] and char:FindFirstChild("Head") and char:FindFirstChild("HumanoidRootPart") then
				worn[player] = dress(char, look)
				task.wait()
			elseif worn[player] then
				worn[player].strip()
			end
		end
	end
	task.spawn(function()
		task.wait(1)
		if Options.AvatarId.Value ~= "" then loadLook() end
		while alive do
			local ran, why = pcall(redress)
			if not ran then  end
			task.wait(0.5)
		end
	end)
	Library:OnUnload(function()
		alive = false
		for _, now in worn do now.off() end
		if device then
			device = nil
			tell()
		end
		unwatch()
		for _, set in holds do
			for _, h in set do h.off() end
		end
	end)
end)()
SaveManager:LoadAutoloadConfig()
Library:Toast("Mercury loaded. RightControl opens the menu.", "Success")
env.MercuryState, env.MercuryLib = modes, Library
