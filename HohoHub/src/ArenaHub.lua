--[[
	================================================================================
		ARENA HUB  ·  Premium LuaU Interface
		Version 4.1.0  ·  Pure LuaU  ·  No external UI libraries
	================================================================================

		QUICK START
		-----------
		Paste the whole file into your executor and execute it. The dashboard
		opens in the centre of the screen. Nothing else is required.

		CONTROLS
		--------
		RightShift ............ show / hide the interface
		Drag the header ....... move the window
		Click a nav item ...... switch page (Home / Pages / Credits)
		Click a feature card .. open Config / Misc / Settings

		SOURCE MAP
		----------
		01  Services & executor bridge
		02  Theme, icons & fonts
		03  Persistent settings store
		04  Utilities (instances, tweens, shadows)
		05  Accent + icon runtime
		06  Reusable components
		07  Application shell (window, header, nav, status bar)
		08  Pages (Home, Config, Misc, Settings, Credits)
		09  Navigation, key binds & boot

		This build is intentionally UI-only: it never touches gameplay, never
		requires a game-specific API and never loads third-party libraries.
	================================================================================
]]

--================================================================================
-- 01 · SERVICES & EXECUTOR BRIDGE
--================================================================================

local App = {}
local Settings = {}
local Components = {}
local Pages = {}
local Controls = {}
local Nav = {}
local AccentBindings = {}
local Shadows = {}
local IconWatchers = {}
local IconCache = {}

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local StatsService = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:WaitForChild("PlayerGui") or nil
local Camera = workspace.CurrentCamera

-- Executor capabilities are probed once, defensively. Every call site is
-- wrapped in pcall, so a missing function can never break the interface.
local Executor = {}
do
	local _, environment = pcall(function()
		local env = _G
		local ok, genv = pcall(function()
			return getgenv()
		end)
		if ok and type(genv) == "table" then
			env = genv
		end
		return env
	end)

	local function lookup(name)
		if type(environment) ~= "table" then
			return nil
		end
		local ok, value = pcall(function()
			return environment[name]
		end)
		if ok and type(value) == "function" then
			return value
		end
		return nil
	end

	if type(environment) == "table" then
		Executor.http = lookup("request") or lookup("http_request")
		Executor.writefile = lookup("writefile")
		Executor.readfile = lookup("readfile")
		Executor.isfile = lookup("isfile")
		Executor.isfolder = lookup("isfolder")
		Executor.makefolder = lookup("makefolder")
		Executor.getcustomasset = lookup("getcustomasset")
		Executor.setclipboard = lookup("setclipboard")

		local _, synTable = pcall(function()
			return environment.syn
		end)
		if type(synTable) == "table" then
			if type(synTable.request) == "function" then
				Executor.http = Executor.http or synTable.request
			end
			if type(synTable.protect_gui) == "function" then
				Executor.protectGui = synTable.protect_gui
			end
		end
	end
end

--================================================================================
-- 02 · THEME, ICONS & FONTS
--================================================================================

local Palette = {
	background = Color3.fromRGB(17, 17, 17),
	backgroundDeep = Color3.fromRGB(12, 12, 13),
	surface = Color3.fromRGB(23, 23, 24),
	surfaceRaised = Color3.fromRGB(30, 30, 32),
	surfaceHover = Color3.fromRGB(38, 38, 41),
	border = Color3.fromRGB(46, 46, 50),
	borderSoft = Color3.fromRGB(34, 34, 37),
	text = Color3.fromRGB(246, 246, 247),
	textMuted = Color3.fromRGB(154, 154, 162),
	textDim = Color3.fromRGB(108, 108, 116),
	accent = Color3.fromRGB(255, 32, 45),
	accentDark = Color3.fromRGB(150, 14, 24),
	success = Color3.fromRGB(52, 211, 153),
	warning = Color3.fromRGB(251, 191, 36),
}

-- Icons are served as monochrome SVGs from the public Iconify CDN and tinted
-- at runtime with ImageColor3, so every icon follows the accent colour.
-- See docs/assets.md for the full table and for the fallback strategy.
local function iconify(name, color)
	return "https://api.iconify.design/" .. name .. ".svg?color=" .. (color or "%23ffffff") .. "&height=64"
end

local Icons = {
	logo = { url = iconify("lucide:flame", "%23FF202D") },
	home = { url = iconify("lucide:house") },
	pages = { url = iconify("lucide:layout-grid") },
	credits = { url = iconify("lucide:users-round") },
	config = { url = iconify("lucide:sliders-horizontal") },
	misc = { url = iconify("lucide:box") },
	settings = { url = iconify("lucide:settings") },
	close = { url = iconify("lucide:x") },
	minimize = { url = iconify("lucide:minus") },
	restore = { url = iconify("lucide:square") },
	arrowRight = { url = iconify("lucide:arrow-right") },
	chevronDown = { url = iconify("lucide:chevron-down") },
	check = { url = iconify("lucide:check") },
	discord = { url = iconify("simple-icons:discord") },
	youtube = { url = iconify("simple-icons:youtube") },
	tiktok = { url = iconify("simple-icons:tiktok") },
	github = { url = iconify("simple-icons:github") },
	save = { url = iconify("lucide:save") },
	folder = { url = iconify("lucide:folder-open") },
	trash = { url = iconify("lucide:trash-2") },
	refresh = { url = iconify("lucide:rotate-ccw") },
	shield = { url = iconify("lucide:shield-check") },
	zap = { url = iconify("lucide:zap") },
	cpu = { url = iconify("lucide:cpu") },
	monitor = { url = iconify("lucide:monitor") },
	palette = { url = iconify("lucide:palette") },
	bell = { url = iconify("lucide:bell") },
	clipboard = { url = iconify("lucide:clipboard-copy") },
	link = { url = iconify("lucide:link-2") },
	terminal = { url = iconify("lucide:terminal") },
	keyboard = { url = iconify("lucide:keyboard") },
	info = { url = iconify("lucide:info") },
	user = { url = iconify("lucide:user-round") },
	globe = { url = iconify("lucide:globe") },
	sparkles = { url = iconify("lucide:sparkles") },
	gamepad = { url = iconify("lucide:gamepad-2") },
	layers = { url = iconify("lucide:layers") },
	gauge = { url = iconify("lucide:gauge") },
	activity = { url = iconify("lucide:activity") },
	lock = { url = iconify("lucide:lock-keyhole") },
	rows = { url = iconify("lucide:rows-3") },
}

local function fontFace(family, weight)
	local ok, result = pcall(Font.new, "rbxasset://fonts/families/" .. family .. ".json", weight)
	if ok then
		return result
	end
	return nil
end

local Faces = {
	title = fontFace("Montserrat", Enum.FontWeight.ExtraBold),
	titleSoft = fontFace("Montserrat", Enum.FontWeight.Bold),
	body = fontFace("GothamSSm", Enum.FontWeight.Medium),
	bodyBold = fontFace("GothamSSm", Enum.FontWeight.Bold),
	mono = fontFace("RobotoMono", Enum.FontWeight.Medium),
}

--================================================================================
-- 03 · PERSISTENT SETTINGS STORE
--================================================================================

local DEFAULT_SETTINGS = {
	accent = Palette.accent,
	uiScale = 1,
	animations = true,
	shadows = true,
	statusBar = true,
	fps = true,
	notifications = true,
	watermark = false,
	remoteIcons = true,
	loadOnLaunch = true,
	autoSave = true,
	profile = "Default",
}

for key, value in pairs(DEFAULT_SETTINGS) do
	Settings[key] = value
end

local Storage = {
	folder = "HohoHub",
	file = "HohoHub/settings.json",
	profiles = {},
	available = type(Executor.readfile) == "function" and type(Executor.writefile) == "function",
}

local function toHex(color)
	local function channel(value)
		return math.floor(math.clamp(value, 0, 1) * 255 + 0.5)
	end
	return string.format("#%02X%02X%02X", channel(color.R), channel(color.G), channel(color.B))
end

local function fromHex(value)
	if type(value) ~= "string" then
		return nil
	end
	local hex = value:gsub("#", "")
	if #hex ~= 6 then
		return nil
	end
	local r = tonumber(hex:sub(1, 2), 16)
	local g = tonumber(hex:sub(3, 4), 16)
	local b = tonumber(hex:sub(5, 6), 16)
	if not r or not g or not b then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

local function timestamp()
	local ok, value = pcall(function()
		return os.date("%Y-%m-%d %H:%M")
	end)
	if ok and type(value) == "string" then
		return value
	end
	return "saved"
end

local function snapshotSettings()
	return {
		accent = toHex(Settings.accent),
		uiScale = Settings.uiScale,
		animations = Settings.animations,
		shadows = Settings.shadows,
		statusBar = Settings.statusBar,
		fps = Settings.fps,
		notifications = Settings.notifications,
		watermark = Settings.watermark,
		remoteIcons = Settings.remoteIcons,
		loadOnLaunch = Settings.loadOnLaunch,
		autoSave = Settings.autoSave,
		profile = Settings.profile,
	}
end

local function applySnapshot(snapshot)
	if type(snapshot) ~= "table" then
		return
	end
	local color = fromHex(snapshot.accent)
	if color then
		Settings.accent = color
	end
	if type(snapshot.uiScale) == "number" then
		Settings.uiScale = math.clamp(snapshot.uiScale, 0.7, 1.3)
	end
	local booleans = { "animations", "shadows", "statusBar", "fps", "notifications", "watermark", "remoteIcons", "loadOnLaunch", "autoSave" }
	for _, key in ipairs(booleans) do
		if type(snapshot[key]) == "boolean" then
			Settings[key] = snapshot[key]
		end
	end
	if type(snapshot.profile) == "string" and #snapshot.profile > 0 then
		Settings.profile = snapshot.profile
	end
end

local function ensureFolder(path)
	if not Storage.available or type(Executor.makefolder) ~= "function" or type(Executor.isfolder) ~= "function" then
		return
	end
	local ok, exists = pcall(Executor.isfolder, path)
	if not ok or not exists then
		pcall(Executor.makefolder, path)
	end
end

function Storage.save()
	if not Storage.available then
		return false
	end
	local payload = {
		version = 1,
		settings = snapshotSettings(),
		profiles = Storage.profiles,
	}
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if not ok or type(encoded) ~= "string" then
		return false
	end
	ensureFolder(Storage.folder)
	local written = pcall(Executor.writefile, Storage.file, encoded)
	return written
end

function Storage.load()
	if not Storage.available or type(Executor.readfile) ~= "function" then
		return false
	end
	local ok, raw = pcall(Executor.readfile, Storage.file)
	if not ok or type(raw) ~= "string" or #raw == 0 then
		return false
	end
	local decodedOk, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not decodedOk or type(decoded) ~= "table" then
		return false
	end
	if type(decoded.settings) == "table" then
		if decoded.settings.loadOnLaunch ~= false then
			applySnapshot(decoded.settings)
		else
			-- Keep the "load on launch" flag itself so the user can flip it on.
			for _, key in ipairs({ "loadOnLaunch", "autoSave" }) do
				if type(decoded.settings[key]) == "boolean" then
					Settings[key] = decoded.settings[key]
				end
			end
		end
	end
	if type(decoded.profiles) == "table" then
		for name, profile in pairs(decoded.profiles) do
			if type(name) == "string" and type(profile) == "table" and type(profile.values) == "table" then
				Storage.profiles[name] = {
					savedAt = type(profile.savedAt) == "string" and profile.savedAt or "saved",
					values = profile.values,
				}
			end
		end
	end
	return true
end

function Storage.saveProfile(name)
	if type(name) ~= "string" then
		return false
	end
	local clean = name:gsub("^%s+", ""):gsub("%s+$", "")
	if #clean == 0 then
		return false
	end
	Storage.profiles[clean] = {
		savedAt = timestamp(),
		values = snapshotSettings(),
	}
	Settings.profile = clean
	Storage.save()
	return true
end

function Storage.loadProfile(name)
	local profile = Storage.profiles[name]
	if not profile then
		return false
	end
	applySnapshot(profile.values)
	Settings.profile = name
	if App.syncSettings then
		App.syncSettings()
	end
	return true
end

function Storage.deleteProfile(name)
	if Storage.profiles[name] then
		Storage.profiles[name] = nil
		Storage.save()
		return true
	end
	return false
end

function Storage.profileNames()
	local names = {}
	for name in pairs(Storage.profiles) do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return names
end

--================================================================================
-- 04 · UTILITIES
--================================================================================

local function create(className, props, children)
	local instance = Instance.new(className)
	local parent = nil
	local deferredFace = nil
	if props then
		for key, value in pairs(props) do
			if key == "Parent" then
				parent = value
			elseif key == "FontFace" then
				deferredFace = value
			else
				local ok = pcall(function()
					instance[key] = value
				end)
				if not ok then
					warn("[ArenaHub] Could not set " .. tostring(key) .. " on " .. className)
				end
			end
		end
	end
	if deferredFace then
		local ok = pcall(function()
			instance.FontFace = deferredFace
		end)
		if not ok and (instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox")) then
			pcall(function()
				instance.Font = Enum.Font.GothamBold
			end)
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent, radius)
	return create("UICorner", {
		CornerRadius = UDim.new(0, radius or 12),
		Parent = parent,
	})
end

local function stroke(parent, color, thickness, transparency)
	return create("UIStroke", {
		Color = color or Palette.border,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function gradient(parent, colorA, colorB, rotation, transparency)
	return create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, colorA),
			ColorSequenceKeypoint.new(1, colorB),
		}),
		Rotation = rotation or 90,
		Transparency = transparency or NumberSequence.new(0),
		Parent = parent,
	})
end

local function padding(parent, top, right, bottom, left)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, top or 0),
		PaddingRight = UDim.new(0, right or 0),
		PaddingBottom = UDim.new(0, bottom or 0),
		PaddingLeft = UDim.new(0, left or 0),
		Parent = parent,
	})
end

local function shade(color, factor)
	return Color3.new(
		math.clamp(color.R * factor, 0, 1),
		math.clamp(color.G * factor, 0, 1),
		math.clamp(color.B * factor, 0, 1)
	)
end

local function mix(colorA, colorB, alpha)
	return Color3.new(
		colorA.R + (colorB.R - colorA.R) * alpha,
		colorA.G + (colorB.G - colorA.G) * alpha,
		colorA.B + (colorB.B - colorA.B) * alpha
	)
end

local function lighter(color)
	return mix(color, Color3.new(1, 1, 1), 0.22)
end

local function animateDuration(duration)
	if Settings.animations == false then
		return 0.01
	end
	return duration or 0.22
end

local function tween(instance, props, duration, style, direction)
	local info = TweenInfo.new(
		animateDuration(duration),
		style or Enum.EasingStyle.Quint,
		direction or Enum.EasingDirection.Out
	)
	local tweenObject = TweenService:Create(instance, info, props)
	tweenObject:Play()
	return tweenObject
end

local function addShadow(frame, options)
	options = options or {}
	local radius = options.radius or 18
	local offset = options.offset or 10
	local shadow = create("Frame", {
		Name = "DropShadow",
		AnchorPoint = frame.AnchorPoint,
		Position = UDim2.new(
			frame.Position.X.Scale,
			frame.Position.X.Offset + (options.offsetX or 0),
			frame.Position.Y.Scale,
			frame.Position.Y.Offset + offset
		),
		Size = frame.Size,
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = options.transparency or 0.55,
		BorderSizePixel = 0,
		Visible = Settings.shadows,
		ZIndex = math.max((frame.ZIndex or 2) - 1, 0),
		Parent = frame.Parent,
	})
	corner(shadow, radius)
	table.insert(Shadows, shadow)
	return shadow
end

local function textLabel(parent, props)
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Enum.Font.Gotham,
		TextColor3 = Palette.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		RichText = false,
		Parent = parent,
	}
	local merged = {}
	for key, value in pairs(defaults) do
		merged[key] = value
	end
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return create("TextLabel", merged)
end

local function divider(parent, position, width, color)
	return create("Frame", {
		Position = position,
		Size = UDim2.new(0, width, 0, 1),
		BackgroundColor3 = color or Palette.borderSoft,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = parent,
	})
end

local function roundedFill(parent, props)
	local frame = create("Frame", props)
	corner(frame, props.Radius or 10)
	return frame
end

--================================================================================
-- 05 · ACCENT, ICON AND SHADOW RUNTIME
--================================================================================

local function onAccent(callback)
	table.insert(AccentBindings, callback)
	pcall(callback, Settings.accent)
end

local function refreshAccentBindings()
	for _, callback in ipairs(AccentBindings) do
		pcall(callback, Settings.accent)
	end
end

local function applyAccent(color)
	if typeof(color) ~= "Color3" then
		return
	end
	Settings.accent = color
	refreshAccentBindings()
	if Settings.autoSave then
		pcall(Storage.save)
	end
end

local function applyShadows()
	for _, shadow in ipairs(Shadows) do
		if shadow and shadow.Parent then
			shadow.Visible = Settings.shadows
		end
	end
end

local function downloadIcon(key)
	local asset = Icons[key]
	if not asset or not asset.url or IconCache[key] then
		return nil
	end
	if Settings.remoteIcons == false then
		return nil
	end
	if not (Executor.http and Executor.writefile and Executor.getcustomasset) then
		return nil
	end
	local ok = pcall(function()
		ensureFolder("HohoHub")
		ensureFolder("HohoHub/cache")
		local path = "HohoHub/cache/icon_" .. key .. ".svg"
		local needsDownload = true
		if type(Executor.isfile) == "function" then
			local fileOk, exists = pcall(Executor.isfile, path)
			needsDownload = not (fileOk and exists)
		end
		if needsDownload then
			local response = Executor.http({ Url = asset.url, Method = "GET" })
			local body = nil
			if type(response) == "table" then
				body = response.Body or response.body
			end
			if type(body) ~= "string" or #body == 0 then
				error("empty icon response")
			end
			Executor.writefile(path, body)
		end
		local custom = Executor.getcustomasset(path)
		if typeof(custom) == "string" and #custom > 0 then
			IconCache[key] = custom
		end
	end)
	if ok then
		return IconCache[key]
	end
	return nil
end

local iconUpgradeQueued = false

local function upgradeIcons()
	if iconUpgradeQueued then
		return
	end
	iconUpgradeQueued = true
	task.spawn(function()
		-- Let the window paint first, then swap icons in progressively.
		task.wait(0.35)
		local keys = {}
		for key in pairs(IconWatchers) do
			table.insert(keys, key)
		end
		table.sort(keys)
		for _, key in ipairs(keys) do
			if Settings.remoteIcons == false then
				break
			end
			local resolved = IconCache[key] or downloadIcon(key)
			if resolved then
				local labels = IconWatchers[key]
				for _, label in ipairs(labels) do
					if label and label.Parent then
						label.Image = resolved
					end
				end
			end
			task.wait(0.03)
		end
		iconUpgradeQueued = false
	end)
end

local function bindIcon(imageLabel, key)
	local asset = Icons[key]
	if not asset then
		return imageLabel
	end
	imageLabel.Image = IconCache[key] or asset.fallback or ""
	if asset.url and Settings.remoteIcons ~= false then
		if not IconWatchers[key] then
			IconWatchers[key] = {}
		end
		table.insert(IconWatchers[key], imageLabel)
		upgradeIcons()
	end
	return imageLabel
end

--================================================================================
-- 06 · REUSABLE COMPONENTS
--================================================================================

function Components.card(parent, props)
	props = props or {}
	local card = create("Frame", {
		Name = props.Name or "Card",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.fromOffset(200, 120),
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = props.Color or Palette.surface,
		BackgroundTransparency = props.Transparency or 0,
		BorderSizePixel = 0,
		ClipsDescendants = props.Clip == true,
		ZIndex = props.ZIndex or 2,
		Parent = parent,
	})
	corner(card, props.Radius or 16)
	if props.Stroke ~= false then
		stroke(card, props.StrokeColor or Palette.border, props.StrokeThickness or 1, props.StrokeTransparency or 0.05)
	end
	if props.Gradient then
		gradient(card, props.Gradient[1], props.Gradient[2], props.Gradient[3] or 90, props.Gradient[4])
	end
	if props.Shadow then
		addShadow(card, {
			radius = props.Radius or 16,
			offset = 8,
			transparency = 0.65,
		})
	end
	if props.Padding then
		padding(card, props.Padding[1], props.Padding[2], props.Padding[3], props.Padding[4])
	end
	return card
end

function Components.icon(parent, props)
	props = props or {}
	local size = props.Size or UDim2.fromOffset(16, 16)
	local image = create("ImageLabel", {
		Name = props.Name or "Icon",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ImageColor3 = props.Color or Palette.text,
		ImageTransparency = props.Transparency or 0,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = props.ZIndex or 3,
		Parent = parent,
	})
	bindIcon(image, props.Icon)
	return image
end

function Components.iconChip(parent, props)
	props = props or {}
	local size = props.Size or 44
	local chip = create("Frame", {
		Name = "IconChip",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Settings.accent,
		BackgroundTransparency = props.Transparency or 0.88,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 3,
		Parent = parent,
	})
	corner(chip, props.Radius or math.floor(size * 0.3))
	local chipStroke = stroke(chip, Settings.accent, 1, 0.7)
	local iconSize = math.floor(size * (props.IconScale or 0.48))
	local icon = Components.icon(chip, {
		Icon = props.Icon,
		Size = UDim2.fromOffset(iconSize, iconSize),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = (props.IconColor == "white") and Color3.new(1, 1, 1) or Settings.accent,
		ZIndex = (props.ZIndex or 3) + 1,
	})
	onAccent(function(color)
		chip.BackgroundColor3 = color
		chipStroke.Color = color
		if props.IconColor ~= "white" then
			icon.ImageColor3 = color
		end
	end)
	return chip, icon
end

function Components.pill(parent, props)
	props = props or {}
	local height = props.Height or 22
	local pill = create("Frame", {
		Name = "Pill",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.fromOffset(props.Width or 90, height),
		BackgroundColor3 = props.Color or Settings.accent,
		BackgroundTransparency = props.Transparency or 0.88,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	corner(pill, height / 2)
	if props.Stroke ~= false then
		local pillStroke = stroke(pill, props.StrokeColor or Settings.accent, 1, props.StrokeTransparency or 0.65)
		if props.StrokeColor == nil then
			onAccent(function(color)
				pillStroke.Color = color
			end)
		end
	end
	local offset = 9
	if props.Icon then
		local dot = Components.icon(pill, {
			Icon = props.Icon,
			Size = UDim2.fromOffset(props.IconSize or 11, props.IconSize or 11),
			Position = UDim2.new(0, offset, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = props.TextColor or Settings.accent,
			ZIndex = (props.ZIndex or 4) + 1,
		})
		if props.TextColor == nil then
			onAccent(function(color)
				dot.ImageColor3 = color
			end)
		end
		offset = offset + (props.IconSize or 11) + 6
	end
	local label = textLabel(pill, {
		Position = UDim2.fromOffset(offset, 0),
		Size = UDim2.new(1, -(offset + 8), 1, 0),
		Text = props.Text or "",
		TextSize = props.TextSize or 10,
		TextColor3 = props.TextColor or Settings.accent,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	if props.TextColor == nil then
		onAccent(function(color)
			label.TextColor3 = color
		end)
	end
	return pill, label
end

function Components.button(parent, props)
	props = props or {}
	local width = props.Width or 120
	local height = props.Height or 38
	local variant = props.Variant or "ghost"
	local solid = variant == "solid"
	local danger = variant == "danger"
	local baseColor = Palette.surfaceRaised
	if solid then
		baseColor = Settings.accent
	elseif danger then
		baseColor = Color3.fromRGB(58, 22, 26)
	end
	local button = create("TextButton", {
		Name = props.Name or "Button",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.fromOffset(width, height),
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = baseColor,
		BackgroundTransparency = props.Transparency or 0,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	corner(button, props.Radius or 10)
	local buttonStroke = stroke(
		button,
		solid and Settings.accent or (danger and Color3.fromRGB(120, 40, 48) or Palette.border),
		1,
		solid and 0.35 or 0.2
	)
	if solid then
		local fill = gradient(button, Settings.accent, shade(Settings.accent, 0.62), 90)
		onAccent(function(color)
			fill.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, color),
				ColorSequenceKeypoint.new(1, shade(color, 0.62)),
			})
			button.BackgroundColor3 = color
			buttonStroke.Color = color
		end)
	end
	local hasIcon = props.Icon ~= nil
	local iconSize = props.IconSize or 14
	local icon = nil
	if hasIcon then
		icon = Components.icon(button, {
			Icon = props.Icon,
			Size = UDim2.fromOffset(iconSize, iconSize),
			Position = UDim2.new(0, 13, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = solid and Color3.new(1, 1, 1) or (danger and Color3.fromRGB(255, 130, 138) or Palette.text),
			ZIndex = (props.ZIndex or 4) + 1,
		})
	end
	local label = textLabel(button, {
		Position = UDim2.fromOffset(hasIcon and 32 or 0, 0),
		Size = UDim2.new(1, hasIcon and -42 or -12, 1, 0),
		Text = props.Text or "Button",
		TextSize = props.TextSize or 12.5,
		TextColor3 = solid and Color3.new(1, 1, 1) or (danger and Color3.fromRGB(255, 150, 156) or Palette.text),
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		TextXAlignment = hasIcon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	button.MouseEnter:Connect(function()
		if solid then
			tween(button, { BackgroundColor3 = shade(Settings.accent, 1.12) }, 0.16)
		else
			tween(button, { BackgroundColor3 = danger and Color3.fromRGB(76, 28, 33) or Palette.surfaceHover }, 0.16)
			buttonStroke.Transparency = 0
		end
		label.Position = UDim2.fromOffset(label.Position.X.Offset, -1)
	end)
	button.MouseLeave:Connect(function()
		tween(button, { BackgroundColor3 = solid and Settings.accent or baseColor }, 0.18)
		buttonStroke.Transparency = solid and 0.35 or 0.2
		label.Position = UDim2.fromOffset(label.Position.X.Offset, 0)
	end)
	if not props.Disabled then
		button.Activated:Connect(function()
			-- centred ripple
			local ripple = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = solid and Color3.new(1, 1, 1) or Settings.accent,
				BackgroundTransparency = 0.7,
				BorderSizePixel = 0,
				ZIndex = (props.ZIndex or 4) + 2,
				Parent = button,
			})
			corner(ripple, 1000)
			tween(ripple, { Size = UDim2.fromOffset(width * 1.6, width * 1.6), BackgroundTransparency = 1 }, 0.45)
			task.delay(0.5, function()
				if ripple and ripple.Parent then
					ripple:Destroy()
				end
			end)
			if props.OnClick then
				task.spawn(props.OnClick)
			end
		end)
	end
	return button
end

function Components.iconButton(parent, props)
	props = props or {}
	local size = props.Size or 32
	local button = create("TextButton", {
		Name = props.Name or "IconButton",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Palette.surfaceRaised,
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 6,
		Parent = parent,
	})
	corner(button, props.Radius or 9)
	local buttonStroke = stroke(button, Palette.border, 1, 1)
	local icon = Components.icon(button, {
		Icon = props.Icon,
		Size = UDim2.fromOffset(props.IconSize or 14, props.IconSize or 14),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = props.Color or Palette.textMuted,
		ZIndex = (props.ZIndex or 6) + 1,
	})
	button.MouseEnter:Connect(function()
		tween(button, {
			BackgroundColor3 = props.AccentHover and Settings.accent or Palette.surfaceRaised,
			BackgroundTransparency = 0,
		}, 0.15)
		buttonStroke.Transparency = props.AccentHover and 1 or 0.2
		icon.ImageColor3 = props.AccentHover and Color3.new(1, 1, 1) or Palette.text
	end)
	button.MouseLeave:Connect(function()
		tween(button, { BackgroundTransparency = 1 }, 0.18)
		buttonStroke.Transparency = 1
		icon.ImageColor3 = props.Color or Palette.textMuted
	end)
	if props.OnClick then
		button.Activated:Connect(function()
			task.spawn(props.OnClick)
		end)
	end
	return button
end

function Components.socialButton(parent, props)
	props = props or {}
	local size = props.Size or 34
	local button = create("TextButton", {
		Name = props.Name or "Social",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Palette.surfaceRaised,
		BackgroundTransparency = 0.15,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	corner(button, math.floor(size * 0.32))
	local buttonStroke = stroke(button, Palette.border, 1, 0.1)
	local icon = Components.icon(button, {
		Icon = props.Icon,
		Size = UDim2.fromOffset(props.IconSize or 15, props.IconSize or 15),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Palette.text,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	button.MouseEnter:Connect(function()
		tween(button, { BackgroundColor3 = Settings.accent, BackgroundTransparency = 0.05 }, 0.16)
		icon.ImageColor3 = Color3.new(1, 1, 1)
		buttonStroke.Color = Settings.accent
		buttonStroke.Transparency = 0
	end)
	button.MouseLeave:Connect(function()
		tween(button, { BackgroundColor3 = Palette.surfaceRaised, BackgroundTransparency = 0.15 }, 0.18)
		icon.ImageColor3 = Palette.text
		buttonStroke.Color = Palette.border
		buttonStroke.Transparency = 0.1
	end)
	if props.OnClick then
		button.Activated:Connect(function()
			task.spawn(props.OnClick)
		end)
	end
	return button
end

function Components.toggle(parent, props)
	props = props or {}
	local height = props.Height or 44
	local row = create("TextButton", {
		Name = props.Name or "Toggle",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.new(1, 0, 0, height),
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = Palette.surfaceRaised,
		BackgroundTransparency = 0.65,
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	corner(row, 10)
	local switchScale = props.Scale or 1
	local trackWidth = 38 * switchScale
	local trackHeight = 22 * switchScale
	local knobSize = 16 * switchScale
	local knobEdge = 3 * switchScale
	local knobOn = trackWidth - knobSize - knobEdge
	local reserved = trackWidth + 24

	local title = textLabel(row, {
		Position = UDim2.fromOffset(2, props.Desc and 5 or 0),
		Size = UDim2.new(1, -reserved, 0, props.Desc and 18 or height),
		Text = props.Text or "",
		TextSize = props.TextSize or 12.5,
		TextColor3 = Palette.text,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	if props.Desc then
		textLabel(row, {
			Position = UDim2.fromOffset(2, 23),
			Size = UDim2.new(1, -reserved, 0, 14),
			Text = props.Desc,
			TextSize = props.DescSize or 10.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = (props.ZIndex or 4) + 1,
		})
	end
	local track = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -2, 0.5, 0),
		Size = UDim2.fromOffset(trackWidth, trackHeight),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 1,
		Parent = row,
	})
	corner(track, trackHeight / 2)
	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, knobEdge, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
		BackgroundColor3 = Color3.fromRGB(214, 214, 220),
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 2,
		Parent = track,
	})
	corner(knob, knobSize / 2)

	local state = props.Value == true

	local function paint(instant)
		local onColor = Settings.accent
		if instant then
			track.BackgroundColor3 = state and onColor or Palette.border
			knob.Position = state and UDim2.new(0, knobOn, 0.5, 0) or UDim2.new(0, knobEdge, 0.5, 0)
			knob.BackgroundColor3 = state and Color3.new(1, 1, 1) or Color3.fromRGB(214, 214, 220)
		else
			tween(track, { BackgroundColor3 = state and onColor or Palette.border }, 0.18)
			tween(knob, {
				Position = state and UDim2.new(0, knobOn, 0.5, 0) or UDim2.new(0, knobEdge, 0.5, 0),
				BackgroundColor3 = state and Color3.new(1, 1, 1) or Color3.fromRGB(214, 214, 220),
			}, 0.2)
		end
	end

	local control = { row = row }
	function control.get()
		return state
	end
	function control.set(value, silent)
		local nextState = value == true
		if nextState == state then
			return
		end
		state = nextState
		paint(silent == true)
		if silent ~= true and props.OnChange then
			props.OnChange(state)
		end
	end

	paint(true)
	onAccent(function(color)
		if state then
			track.BackgroundColor3 = color
		end
	end)

	row.MouseEnter:Connect(function()
		tween(row, { BackgroundTransparency = 0.4 }, 0.15)
	end)
	row.MouseLeave:Connect(function()
		tween(row, { BackgroundTransparency = 0.65 }, 0.18)
	end)
	row.Activated:Connect(function()
		control.set(not state)
	end)
	return control
end

function Components.slider(parent, props)
	props = props or {}
	local sliderScale = props.Scale or 1
	local trackOffset = props.TrackOffset or 34
	local containerHeight = props.Height or 56
	local container = create("Frame", {
		Name = props.Name or "Slider",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, containerHeight),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	local title = textLabel(container, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0.7, 0, 0, 18),
		Text = props.Text or "",
		TextSize = props.TextSize or 12.5,
		TextColor3 = Palette.text,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	local valueLabel = textLabel(container, {
		Position = UDim2.new(0.3, 0, 0, 0),
		Size = UDim2.new(0.7, 0, 0, 18),
		Text = "",
		TextSize = (props.TextSize or 12.5) * 0.88,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = (props.ZIndex or 4) + 1,
	})
	local trackArea = create("Frame", {
		Name = "TrackArea",
		Position = UDim2.fromOffset(0, trackOffset),
		Size = UDim2.new(1, 0, 0, 14 * sliderScale),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 1,
		Parent = container,
	})
	local track = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 5 * sliderScale),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 1,
		Parent = trackArea,
	})
	corner(track, 3 * sliderScale)
	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 2,
		Parent = track,
	})
	corner(fill, 3 * sliderScale)
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(13 * sliderScale, 13 * sliderScale),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = (props.ZIndex or 4) + 3,
		Parent = trackArea,
	})
	corner(knob, (13 * sliderScale) / 2)
	local knobStroke = stroke(knob, Settings.accent, 2 * sliderScale, 0)
	onAccent(function(color)
		fill.BackgroundColor3 = color
		knobStroke.Color = color
	end)

	local min = props.Min or 0
	local max = props.Max or 100
	local step = props.Step
	local value = props.Value or min

	local function format(current)
		if props.Format then
			return props.Format(current)
		end
		if current == math.floor(current) then
			return tostring(current)
		end
		return string.format("%.2f", current)
	end

	local function ratio()
		if max == min then
			return 0
		end
		return math.clamp((value - min) / (max - min), 0, 1)
	end

	local function paint()
		local r = ratio()
		fill.Size = UDim2.new(r, 0, 1, 0)
		knob.Position = UDim2.new(r, 0, 0.5, 0)
		valueLabel.Text = format(value)
	end

	local control = { container = container }
	function control.get()
		return value
	end
	function control.set(nextValue, silent)
		if type(nextValue) ~= "number" then
			return
		end
		local clamped = math.clamp(nextValue, min, max)
		if step and step > 0 then
			clamped = min + math.floor((clamped - min) / step + 0.5) * step
		end
		value = clamped
		paint()
		if silent ~= true and props.OnChange then
			props.OnChange(value)
		end
	end

	local function updateFromX(x)
		local absolute = trackArea.AbsolutePosition
		local width = trackArea.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local r = math.clamp((x - absolute.X) / width, 0, 1)
		control.set(min + (max - min) * r)
	end

	local dragging = false
	trackArea.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			updateFromX(input.Position.X)
			local moveConnection, endConnection
			moveConnection = UserInputService.InputChanged:Connect(function(moveInput)
				if not dragging then
					return
				end
				if moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch then
					updateFromX(moveInput.Position.X)
				end
			end)
			endConnection = UserInputService.InputEnded:Connect(function(endInput)
				if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
					dragging = false
					if moveConnection then
						moveConnection:Disconnect()
					end
					if endConnection then
						endConnection:Disconnect()
					end
				end
			end)
		end
	end)
	trackArea.MouseEnter:Connect(function()
		tween(track, { BackgroundColor3 = Palette.surfaceHover }, 0.15)
	end)
	trackArea.MouseLeave:Connect(function()
		tween(track, { BackgroundColor3 = Palette.border }, 0.15)
	end)

	paint()
	return control
end

function Components.field(parent, props)
	props = props or {}
	local height = props.Height or 40
	local container = create("Frame", {
		Name = props.Name or "Field",
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Palette.backgroundDeep,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 4,
		Parent = parent,
	})
	corner(container, 10)
	local containerStroke = stroke(container, Palette.border, 1, 0.15)
	local left = 12
	if props.Icon then
		Components.icon(container, {
			Icon = props.Icon,
			Size = UDim2.fromOffset(props.IconSize or 14, props.IconSize or 14),
			Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = Palette.textDim,
			ZIndex = (props.ZIndex or 4) + 1,
		})
		left = 34
	end
	local box = create("TextBox", {
		Position = UDim2.fromOffset(left, 0),
		Size = UDim2.new(1, -(left + 12), 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = props.Text or "",
		PlaceholderText = props.Placeholder or "",
		PlaceholderColor3 = Palette.textDim,
		TextColor3 = Palette.text,
		TextSize = props.TextSize or 12.5,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = (props.ZIndex or 4) + 1,
		Parent = container,
	})
	box.Focused:Connect(function()
		containerStroke.Color = Settings.accent
		containerStroke.Transparency = 0.2
	end)
	box.FocusLost:Connect(function(enterPressed)
		containerStroke.Color = Palette.border
		containerStroke.Transparency = 0.15
		if props.OnSubmit then
			props.OnSubmit(box.Text, enterPressed == true)
		end
	end)
	return container, box
end

function Components.sectionLabel(parent, props)
	props = props or {}
	return textLabel(parent, {
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = props.Size or UDim2.new(1, 0, 0, 14),
		Text = props.Text or "",
		TextSize = props.TextSize or 9.5,
		TextColor3 = props.Color or Palette.textDim,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = props.ZIndex or 4,
	})
end

local toastStack = {}

local function toastMetrics()
	local available = 300
	local windowSize = App.window and App.window.AbsoluteSize
	if windowSize and typeof(windowSize) == "Vector2" and windowSize.X > 0 then
		available = windowSize.X
	end
	local width = math.clamp(available - 32, 240, App.mobile and 460 or 320)
	local scale = width / 300
	local inset = (App.toastInset or 0) + 18
	return {
		width = width,
		height = 56 * scale,
		step = 64 * scale,
		inset = inset,
		pad = 18 * scale,
		titleSize = 12 * scale,
		bodySize = 10.5 * scale,
		iconSize = 15 * scale,
		textOffset = 44 * scale,
	}
end

local function refreshToasts()
	local metrics = toastMetrics()
	for index, toast in ipairs(toastStack) do
		if toast and toast.Parent then
			tween(toast, {
				Position = UDim2.new(1, -metrics.inset, 1, -(metrics.inset + (index - 1) * metrics.step)),
				BackgroundTransparency = 0,
			}, 0.25)
		end
	end
end

function Components.notify(props)
	if Settings.notifications == false or not App.window then
		return nil
	end
	props = props or {}
	local kind = props.Kind or "info"
	local accent = Settings.accent
	local iconKey = "info"
	if kind == "success" then
		accent = Palette.success
		iconKey = "check"
	elseif kind == "warning" then
		accent = Palette.warning
		iconKey = "info"
	elseif kind == "error" then
		accent = Palette.accent
		iconKey = "info"
	end
	local metrics = toastMetrics()
	local toast = create("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -metrics.inset, 1, -(metrics.inset - 12)),
		Size = UDim2.fromOffset(metrics.width, metrics.height),
		BackgroundColor3 = Palette.surfaceRaised,
		BorderSizePixel = 0,
		ZIndex = 160,
		Parent = App.window,
	})
	corner(toast, 12)
	stroke(toast, accent, 1, 0.55)
	local accentBar = create("Frame", {
		Position = UDim2.new(0, 0, 0, 12),
		Size = UDim2.fromOffset(3, math.max(24, metrics.height - 24)),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 161,
		Parent = toast,
	})
	corner(accentBar, 3)
	Components.icon(toast, {
		Icon = iconKey,
		Size = UDim2.fromOffset(metrics.iconSize, metrics.iconSize),
		Position = UDim2.new(0, metrics.pad, 0, metrics.height / 2 - metrics.iconSize / 2),
		Color = accent,
		ZIndex = 162,
	})
	textLabel(toast, {
		Position = UDim2.fromOffset(metrics.textOffset, 10),
		Size = UDim2.new(1, -(metrics.textOffset + 14), 0, metrics.height * 0.34),
		Text = props.Title or "Arena Hub",
		TextSize = metrics.titleSize,
		TextColor3 = Palette.text,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 162,
	})
	textLabel(toast, {
		Position = UDim2.fromOffset(metrics.textOffset, metrics.height * 0.52),
		Size = UDim2.new(1, -(metrics.textOffset + 14), 0, metrics.height * 0.36),
		Text = props.Message or "",
		TextSize = metrics.bodySize,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 162,
	})
	table.insert(toastStack, 1, toast)
	while #toastStack > 3 do
		local oldest = table.remove(toastStack)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end
	refreshToasts()

	task.delay(props.Duration or 3.4, function()
		for index, item in ipairs(toastStack) do
			if item == toast then
				table.remove(toastStack, index)
				break
			end
		end
		if toast.Parent then
			tween(toast, { BackgroundTransparency = 1 }, 0.25)
			task.delay(0.28, function()
				if toast.Parent then
					toast:Destroy()
				end
			end)
			refreshToasts()
		end
	end)
	return toast
end

function Components.confirm(props)
	props = props or {}
	if App.modal and App.modal.Parent then
		App.modal:Destroy()
	end
	local overlay = create("Frame", {
		Name = "Modal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 200,
		Parent = App.window,
	})
	corner(overlay, 18)
	App.modal = overlay
	local windowWidth = 1280
	local windowSize = App.window and App.window.AbsoluteSize
	if windowSize and typeof(windowSize) == "Vector2" and windowSize.X > 0 then
		windowWidth = windowSize.X
	end
	local dialogWidth = 368
	if App.mobile then
		dialogWidth = math.clamp(windowWidth - 40, 280, 440)
	end
	local dialogHeight = 172
	local buttonWidth = (dialogWidth - 58) / 2

	local dialog = create("Frame", {
		Name = "Dialog",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(dialogWidth, dialogHeight),
		BackgroundColor3 = Palette.surface,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 201,
		Parent = overlay,
	})
	corner(dialog, 16)
	stroke(dialog, Palette.border, 1, 0)
	Components.iconChip(dialog, {
		Icon = props.Icon or "info",
		Size = 40,
		Position = UDim2.fromOffset(22, 22),
		ZIndex = 202,
	})
	textLabel(dialog, {
		Position = UDim2.fromOffset(74, 22),
		Size = UDim2.new(1, -96, 0, 20),
		Text = props.Title or "Are you sure?",
		TextSize = 15,
		TextColor3 = Palette.text,
		FontFace = Faces.titleSoft,
		Font = Enum.Font.GothamBold,
		ZIndex = 202,
	})
	textLabel(dialog, {
		Position = UDim2.fromOffset(74, 42),
		Size = UDim2.new(1, -96, 0, 30),
		Text = props.Message or "",
		TextSize = 11,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 202,
	})
	Components.button(dialog, {
		Text = props.CancelText or "Cancel",
		Width = buttonWidth,
		Height = 38,
		Position = UDim2.fromOffset(22, 108),
		ZIndex = 203,
		OnClick = function()
			overlay:Destroy()
		end,
	})
	Components.button(dialog, {
		Text = props.ConfirmText or "Confirm",
		Variant = "solid",
		Width = buttonWidth,
		Height = 38,
		Position = UDim2.new(1, -22 - buttonWidth, 0, 108),
		ZIndex = 203,
		OnClick = function()
			overlay:Destroy()
			if props.OnConfirm then
				task.spawn(props.OnConfirm)
			end
		end,
	})
	local animateIn = function()
		dialog.Size = UDim2.fromOffset(dialogWidth - 28, dialogHeight - 12)
		overlay.BackgroundTransparency = 1
		tween(overlay, { BackgroundTransparency = 0.45 }, 0.2)
		tween(dialog, { Size = UDim2.fromOffset(dialogWidth, dialogHeight) }, 0.24, Enum.EasingStyle.Back)
	end
	animateIn()
	return overlay
end

function Components.pageHeader(parent, props)
	props = props or {}
	local header = create("Frame", {
		Name = "PageHeader",
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = parent,
	})
	textLabel(header, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, -240, 0, 30),
		Text = props.Title or "",
		TextSize = 24,
		TextColor3 = Palette.text,
		FontFace = Faces.titleSoft,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	textLabel(header, {
		Position = UDim2.fromOffset(1, 30),
		Size = UDim2.new(1, -240, 0, 18),
		Text = props.Subtitle or "",
		TextSize = 11.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 4,
	})
	if props.Badge then
		local pill = Components.pill(header, {
			Text = props.Badge,
			Icon = props.BadgeIcon,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 6),
			Width = props.BadgeWidth or 128,
			Height = 24,
			TextSize = 10,
			ZIndex = 4,
		})
		pill.Visible = true
	end
	return header
end

function Components.kbd(parent, props)
	props = props or {}
	local chip = create("Frame", {
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Position = props.Position or UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(props.Width or 64, props.Height or 22),
		BackgroundColor3 = Palette.backgroundDeep,
		BorderSizePixel = 0,
		ZIndex = props.ZIndex or 5,
		Parent = parent,
	})
	corner(chip, 6)
	stroke(chip, Palette.border, 1, 0.1)
	textLabel(chip, {
		Size = UDim2.fromScale(1, 1),
		Text = props.Text or "",
		TextSize = props.TextSize or 10,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = (props.ZIndex or 5) + 1,
	})
	return chip
end

--================================================================================
-- 07 · APPLICATION SHELL
--================================================================================

local function guiParent()
	local ok, hui = pcall(function()
		return gethui()
	end)
	if ok and typeof(hui) == "Instance" then
		return hui
	end
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and core then
		return core
	end
	return PlayerGui
end

local function copyText(text, label)
	if type(Executor.setclipboard) == "function" then
		local ok = pcall(Executor.setclipboard, text)
		if ok then
			Components.notify({
				Title = "Copied to clipboard",
				Message = (label or "Text") .. " is ready to paste.",
				Kind = "success",
			})
			return true
		end
	end
	Components.notify({
		Title = "Clipboard unavailable",
		Message = "This executor does not expose setclipboard.",
		Kind = "warning",
	})
	return false
end

local SOCIAL_LINKS = {
	{ Icon = "discord", Label = "Discord", Hint = "Community server", Url = "https://discord.gg/arenahub" },
	{ Icon = "youtube", Label = "YouTube", Hint = "Video guides", Url = "https://youtube.com/@arenahub" },
	{ Icon = "tiktok", Label = "TikTok", Hint = "Short clips", Url = "https://tiktok.com/@arenahub" },
}

local function newPage(name)
	local ok, group = pcall(Instance.new, "CanvasGroup")
	local page
	if ok and group then
		page = group
		page.Name = name
		page.BackgroundTransparency = 1
		page.GroupTransparency = 1
	else
		page = create("Frame", {
			Name = name,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
	end
	page.Size = UDim2.fromScale(1, 1)
	page.Position = UDim2.fromOffset(0, 0)
	page.Visible = false
	page.BorderSizePixel = 0
	page.Parent = App.pageHost
	Pages[name] = page
	return page
end

local function computeScale()
	if not Camera then
		Camera = workspace.CurrentCamera
	end
	local viewport = Vector2.new(1280, 720)
	if Camera then
		viewport = Camera.ViewportSize
	end
	local factor = math.min(viewport.X / 1040, viewport.Y / 760)
	local scale = math.clamp(factor, 0.6, 1.15) * Settings.uiScale
	local ceiling = math.min(viewport.X / 1010, viewport.Y / 670)
	return math.clamp(scale, 0.45, math.max(ceiling, 0.45))
end

local function buildInterface()
	if not PlayerGui and not guiParent() then
		return
	end
	local parent = guiParent()
	local existing = parent:FindFirstChild("ArenaHub")
	if existing then
		existing:Destroy()
	end

	local gui = create("ScreenGui", {
		Name = "ArenaHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 99,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local attached = pcall(function()
		gui.Parent = parent
	end)
	if not attached or not gui.Parent then
		gui.Parent = PlayerGui
	end
	if type(Executor.protectGui) == "function" then
		pcall(Executor.protectGui, gui)
	end
	App.gui = gui

	local root = create("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})
	App.root = root
	local uiScale = create("UIScale", { Scale = computeScale(), Parent = root })
	App.uiScale = uiScale

	-- Window ------------------------------------------------------------------
	local window = create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(960, 620),
		BackgroundColor3 = Palette.background,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		ZIndex = 2,
		Parent = root,
	})
	corner(window, 18)
	gradient(window, Palette.background, Palette.backgroundDeep, 90)
	local windowStroke = stroke(window, Settings.accent, 1, 0.62)
	addShadow(window, { radius = 18, offset = 16, transparency = 0.4 })
	onAccent(function(color)
		windowStroke.Color = color
	end)
	App.window = window

	-- Subtle top accent line
	local topLine = create("Frame", {
		Position = UDim2.new(0, 120, 0, 0),
		Size = UDim2.new(1, -240, 0, 1),
		BackgroundColor3 = Settings.accent,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = window,
	})
	onAccent(function(color)
		topLine.BackgroundColor3 = color
	end)

	-- Header ------------------------------------------------------------------
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = window,
	})
	App.header = header

	local headerLine = create("Frame", {
		Position = UDim2.new(0, 22, 0, 65),
		Size = UDim2.new(1, -44, 0, 1),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = header,
	})
	gradient(headerLine, Palette.border, Palette.border, 0, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	}))

	-- Logo
	local logoBox = create("Frame", {
		Name = "LogoMark",
		Position = UDim2.fromOffset(22, 16),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})
	corner(logoBox, 10)
	local logoFill = gradient(logoBox, Settings.accent, shade(Settings.accent, 0.55), 45)
	Components.icon(logoBox, {
		Icon = "logo",
		Size = UDim2.fromOffset(19, 19),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Color3.new(1, 1, 1),
		ZIndex = 7,
	})
	onAccent(function(color)
		logoBox.BackgroundColor3 = color
		logoFill.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(1, shade(color, 0.55)),
		})
	end)

	local wordmark = textLabel(header, {
		Position = UDim2.fromOffset(66, 13),
		Size = UDim2.fromOffset(160, 22),
		Text = "ARENA",
		TextSize = 18,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 6,
	})
	local wordmarkAccent = textLabel(header, {
		Position = UDim2.new(0, 66 + 74, 0, 13),
		Size = UDim2.fromOffset(60, 22),
		Text = "HUB",
		TextSize = 18,
		TextColor3 = Settings.accent,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 6,
	})
	onAccent(function(color)
		wordmarkAccent.TextColor3 = color
	end)
	textLabel(header, {
		Position = UDim2.fromOffset(67, 35),
		Size = UDim2.fromOffset(180, 12),
		Text = "P R E M I U M   I N T E R F A C E",
		TextSize = 7.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 6,
	})
	wordmark.Name = "Wordmark"

	-- Navigation (segmented control)
	local navBar = create("Frame", {
		Name = "Navigation",
		Position = UDim2.fromOffset(322, 15),
		Size = UDim2.fromOffset(316, 36),
		BackgroundColor3 = Palette.surface,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})
	corner(navBar, 12)
	stroke(navBar, Palette.border, 1, 0.3)
	padding(navBar, 3)
	Nav.buttons = {}
	Nav.order = { "Home", "Pages", "Credits" }
	Nav.icons = { Home = "home", Pages = "pages", Credits = "credits" }
	Nav.positions = { Home = 0, Pages = 104, Credits = 208 }

	local indicator = create("Frame", {
		Name = "Indicator",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0, 322 + 53, 0, 61),
		Size = UDim2.fromOffset(20, 2),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = 7,
		Parent = header,
	})
	corner(indicator, 2)
	onAccent(function(color)
		indicator.BackgroundColor3 = color
	end)
	Nav.indicator = indicator

	for _, name in ipairs(Nav.order) do
		local active = false
		local button = create("TextButton", {
			Name = name .. "Tab",
			Position = UDim2.fromOffset(Nav.positions[name] or 0, 0),
			Size = UDim2.fromOffset(100, 30),
			BackgroundColor3 = Palette.surfaceRaised,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ZIndex = 7,
			Parent = navBar,
		})
		corner(button, 9)
		local icon = Components.icon(button, {
			Icon = Nav.icons[name],
			Size = UDim2.fromOffset(13, 13),
			Position = UDim2.new(0, 15, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = Palette.textMuted,
			ZIndex = 8,
		})
		local label = textLabel(button, {
			Position = UDim2.fromOffset(34, 0),
			Size = UDim2.new(1, -42, 1, 0),
			Text = name,
			TextSize = 11.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 8,
		})
		Nav.buttons[name] = { button = button, icon = icon, label = label, active = false }
		button.MouseEnter:Connect(function()
			if not Nav.buttons[name].active then
				tween(button, { BackgroundTransparency = 0.6 }, 0.15)
				label.TextColor3 = Palette.text
				icon.ImageColor3 = Palette.text
			end
		end)
		button.MouseLeave:Connect(function()
			if not Nav.buttons[name].active then
				tween(button, { BackgroundTransparency = 1 }, 0.18)
				label.TextColor3 = Palette.textMuted
				icon.ImageColor3 = Palette.textMuted
			end
		end)
		button.Activated:Connect(function()
			if name == "Pages" then
				if App.toggleDropdown then
					App.toggleDropdown()
				end
			elseif Nav.show then
				Nav.show(name)
			end
		end)
	end

	-- Right side of the header
	local versionPill = create("Frame", {
		Name = "Version",
		Position = UDim2.fromOffset(766, 16),
		Size = UDim2.fromOffset(78, 26),
		BackgroundColor3 = Palette.surface,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})
	corner(versionPill, 8)
	stroke(versionPill, Palette.border, 1, 0.3)
	Components.icon(versionPill, {
		Icon = "sparkles",
		Size = UDim2.fromOffset(11, 11),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Color = Settings.accent,
		ZIndex = 7,
	})
	textLabel(versionPill, {
		Position = UDim2.fromOffset(26, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Text = "v4.1.0",
		TextSize = 10,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		ZIndex = 7,
	})

	local headerDivider = create("Frame", {
		Position = UDim2.fromOffset(852, 21),
		Size = UDim2.fromOffset(1, 22),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})

	local closeButton = Components.iconButton(header, {
		Name = "CloseButton",
		Icon = "close",
		Position = UDim2.fromOffset(906, 15),
		Size = 34,
		AccentHover = true,
		OnClick = function()
			Components.confirm({
				Title = "Close Arena Hub?",
				Message = "The interface will be removed. Run the script again to reopen it.",
				Icon = "close",
				ConfirmText = "Close",
				OnConfirm = function()
					if App.gui then
						App.gui:Destroy()
					end
				end,
			})
		end,
	})
	App.closeButton = closeButton

	local minimizeButton = Components.iconButton(header, {
		Name = "MinimizeButton",
		Icon = "minimize",
		Position = UDim2.fromOffset(868, 15),
		Size = 34,
		OnClick = function()
			if App.setMinimized then
				App.setMinimized(true)
			end
		end,
	})
	App.minimizeButton = minimizeButton

	local restoreButton = Components.iconButton(header, {
		Name = "RestoreButton",
		Icon = "restore",
		Position = UDim2.fromOffset(868, 15),
		Size = 34,
		OnClick = function()
			if App.setMinimized then
				App.setMinimized(false)
			end
		end,
	})
	restoreButton.Visible = false
	App.restoreButton = restoreButton

	-- Body --------------------------------------------------------------------
	local body = create("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, 66),
		Size = UDim2.new(1, 0, 0, 522),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = window,
	})
	padding(body, 18, 22, 8, 22)
	App.body = body

	local pageHost = create("Frame", {
		Name = "PageHost",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = body,
	})
	App.pageHost = pageHost

	-- Status bar --------------------------------------------------------------
	local statusBar = create("Frame", {
		Name = "StatusBar",
		Position = UDim2.fromOffset(14, 588),
		Size = UDim2.fromOffset(932, 24),
		BackgroundColor3 = Palette.backgroundDeep,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = window,
	})
	corner(statusBar, 8)
	stroke(statusBar, Palette.border, 1, 0.55)
	App.statusBar = statusBar

	local statusDot = create("Frame", {
		Position = UDim2.new(0, 11, 0.5, 0),
		Size = UDim2.fromOffset(6, 6),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Palette.success,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = statusBar,
	})
	corner(statusDot, 3)

	textLabel(statusBar, {
		Position = UDim2.fromOffset(23, 0),
		Size = UDim2.fromOffset(70, 24),
		Text = "Connected",
		TextSize = 9.5,
		TextColor3 = Palette.success,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 6,
	})
	local playerName = LocalPlayer and LocalPlayer.DisplayName or "Local session"
	textLabel(statusBar, {
		Position = UDim2.fromOffset(92, 0),
		Size = UDim2.fromOffset(220, 24),
		Text = string.upper(playerName),
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		ZIndex = 6,
	})
	textLabel(statusBar, {
		Position = UDim2.fromScale(0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(330, 24),
		Text = "Drag the header to move  ·  RightShift to hide  ·  UI-only build",
		TextSize = 9,
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
	})
	local fpsLabel = textLabel(statusBar, {
		Position = UDim2.new(1, -108, 0, 0),
		Size = UDim2.fromOffset(58, 24),
		Text = "-- FPS",
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = Settings.fps,
		ZIndex = 6,
	})
	App.fpsLabel = fpsLabel
	local pingLabel = textLabel(statusBar, {
		Position = UDim2.new(1, -46, 0, 0),
		Size = UDim2.fromOffset(34, 24),
		Text = "-- ms",
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 6,
	})
	App.pingLabel = pingLabel
	local fpsDivider = create("Frame", {
		Position = UDim2.new(1, -120, 0.5, 0),
		Size = UDim2.fromOffset(1, 10),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = statusBar,
	})
	App.statusDivider = fpsDivider

	-- Watermark (independent overlay)
	local watermark = create("Frame", {
		Name = "Watermark",
		Position = UDim2.fromOffset(18, 18),
		Size = UDim2.fromOffset(182, 30),
		BackgroundColor3 = Palette.background,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = Settings.watermark,
		ZIndex = 20,
		Parent = root,
	})
	corner(watermark, 9)
	local watermarkStroke = stroke(watermark, Settings.accent, 1, 0.55)
	local watermarkDot = create("Frame", {
		Position = UDim2.new(0, 11, 0.5, 0),
		Size = UDim2.fromOffset(6, 6),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = 21,
		Parent = watermark,
	})
	corner(watermarkDot, 3)
	textLabel(watermark, {
		Position = UDim2.fromOffset(25, 0),
		Size = UDim2.fromOffset(100, 30),
		Text = "ARENA HUB",
		TextSize = 10,
		TextColor3 = Palette.text,
		FontFace = Faces.titleSoft,
		Font = Enum.Font.GothamBold,
		ZIndex = 21,
	})
	textLabel(watermark, {
		Position = UDim2.new(1, -52, 0, 0),
		Size = UDim2.fromOffset(42, 30),
		Text = "v4.1",
		TextSize = 8.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	onAccent(function(color)
		watermarkStroke.Color = color
		watermarkDot.BackgroundColor3 = color
	end)
	App.watermark = watermark

	-- Pages dropdown ----------------------------------------------------------
	local dropdown
	local dropdownOpen = false
	local closeDropdown = function()
		if not dropdown or not dropdownOpen then
			return
		end
		dropdownOpen = false
		dropdown.Visible = false
	end
	App.closeDropdown = closeDropdown

	dropdown = create("CanvasGroup", {
		Name = "PagesMenu",
		Position = UDim2.fromOffset(322 + 104, 54),
		Size = UDim2.fromOffset(196, 158),
		BackgroundColor3 = Palette.surface,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ClipsDescendants = true,
		ZIndex = 60,
		Parent = header,
	})
	corner(dropdown, 14)
	stroke(dropdown, Palette.border, 1, 0)
	padding(dropdown, 8, 8, 8, 8)
	gradient(dropdown, Palette.surfaceRaised, Palette.surface, 90)

	local dropdownItems = {
		{ Name = "Config", Icon = "config", Desc = "Presets & profiles" },
		{ Name = "Misc", Icon = "misc", Desc = "Clipboard utilities" },
		{ Name = "Settings", Icon = "settings", Desc = "Appearance & UI" },
	}
	for index, item in ipairs(dropdownItems) do
		local row = create("TextButton", {
			Name = item.Name .. "MenuItem",
			Position = UDim2.fromOffset(0, (index - 1) * 46),
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundColor3 = Palette.surfaceHover,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ZIndex = 61,
			Parent = dropdown,
		})
		corner(row, 9)
		local itemIcon = Components.icon(row, {
			Icon = item.Icon,
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = Palette.textMuted,
			ZIndex = 62,
		})
		textLabel(row, {
			Position = UDim2.fromOffset(32, 6),
			Size = UDim2.new(1, -40, 0, 16),
			Text = item.Name,
			TextSize = 11.5,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 62,
		})
		textLabel(row, {
			Position = UDim2.fromOffset(32, 21),
			Size = UDim2.new(1, -40, 0, 14),
			Text = item.Desc,
			TextSize = 9,
			TextColor3 = Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 62,
		})
		row.MouseEnter:Connect(function()
			tween(row, { BackgroundTransparency = 0.35 }, 0.15)
			itemIcon.ImageColor3 = Settings.accent
		end)
		row.MouseLeave:Connect(function()
			tween(row, { BackgroundTransparency = 1 }, 0.18)
			itemIcon.ImageColor3 = Palette.textMuted
		end)
		row.Activated:Connect(function()
			closeDropdown()
			if Nav.show then
				Nav.show(item.Name)
			end
		end)
	end

	App.toggleDropdown = function()
		dropdownOpen = not dropdownOpen
		if dropdownOpen then
			dropdown.Visible = true
			dropdown.GroupTransparency = 1
			dropdown.Position = UDim2.fromOffset(322 + 104, 48)
			tween(dropdown, { GroupTransparency = 0, Position = UDim2.fromOffset(322 + 104, 54) }, 0.22)
		else
			closeDropdown()
		end
	end

	UserInputService.InputBegan:Connect(function(input)
		if not dropdownOpen then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local position = input.Position
			local absolute = dropdown.AbsolutePosition
			local size = dropdown.AbsoluteSize
			local inside = position.X >= absolute.X and position.X <= absolute.X + size.X
				and position.Y >= absolute.Y and position.Y <= absolute.Y + size.Y
			local pagesTab = Nav.buttons and Nav.buttons.Pages
			local overTab = false
			if pagesTab and pagesTab.button then
				local tabPosition = pagesTab.button.AbsolutePosition
				local tabSize = pagesTab.button.AbsoluteSize
				overTab = position.X >= tabPosition.X and position.X <= tabPosition.X + tabSize.X
					and position.Y >= tabPosition.Y and position.Y <= tabPosition.Y + tabSize.Y
			end
			if not inside and not overTab then
				closeDropdown()
			end
		end
	end)

	-- Drag --------------------------------------------------------------------
	local dragging = false
	local dragStart = nil
	local startPosition = nil
	local dragScale = 1

	local function clampWindow()
		local scale = uiScale.Scale
		if scale <= 0 then
			scale = 1
		end
		local viewport = Vector2.new(1280, 720)
		if Camera then
			viewport = Camera.ViewportSize
		end
		local absolute = window.AbsolutePosition
		local size = window.AbsoluteSize
		local margin = 90
		local offsetX, offsetY = 0, 0
		if absolute.X + size.X < margin then
			offsetX = margin - (absolute.X + size.X)
		elseif absolute.X > viewport.X - margin then
			offsetX = (viewport.X - margin) - absolute.X
		end
		if absolute.Y < 0 then
			offsetY = -absolute.Y
		elseif absolute.Y > viewport.Y - 44 then
			offsetY = (viewport.Y - 44) - absolute.Y
		end
		if offsetX ~= 0 or offsetY ~= 0 then
			window.Position = UDim2.new(
				window.Position.X.Scale,
				window.Position.X.Offset + offsetX / scale,
				window.Position.Y.Scale,
				window.Position.Y.Offset + offsetY / scale
			)
		end
	end

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPosition = window.Position
			dragScale = uiScale.Scale
			if dragScale <= 0 then
				dragScale = 1
			end
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					clampWindow()
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging or not dragStart or not startPosition then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			window.Position = UDim2.new(
				startPosition.X.Scale,
				startPosition.X.Offset + delta.X / dragScale,
				startPosition.Y.Scale,
				startPosition.Y.Offset + delta.Y / dragScale
			)
		end
	end)

	-- Minimise ----------------------------------------------------------------
	App.setMinimized = function(state)
		App.minimized = state == true
		body.Visible = not state
		statusBar.Visible = (not state) and Settings.statusBar
		minimizeButton.Visible = not state
		restoreButton.Visible = state == true
		tween(window, { Size = UDim2.fromOffset(960, state and 66 or 620) }, 0.3)
	end

	-- Responsive --------------------------------------------------------------
	local function watchCamera()
		if not Camera then
			return
		end
		Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			uiScale.Scale = computeScale()
		end)
	end
	watchCamera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		Camera = workspace.CurrentCamera
		watchCamera()
		uiScale.Scale = computeScale()
	end)

	App.applyScale = function(instant)
		local target = computeScale()
		if instant then
			uiScale.Scale = target
		else
			tween(uiScale, { Scale = target }, 0.25)
		end
	end
end

--================================================================================
-- 08 · PAGES
--================================================================================

-- HOME -------------------------------------------------------------------------
local function buildHome()
	local page = newPage("Home")

	-- Welcome column
	Components.pill(page, {
		Text = "PREMIUM DASHBOARD",
		Icon = "sparkles",
		Position = UDim2.fromOffset(0, 2),
		Width = 162,
		Height = 24,
		TextSize = 9,
		ZIndex = 4,
	})

	textLabel(page, {
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.fromOffset(380, 38),
		Text = "WELCOME TO",
		TextSize = 30,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})

	local hubTitle = textLabel(page, {
		Position = UDim2.fromOffset(0, 72),
		Size = UDim2.fromOffset(400, 52),
		Text = "ARENA HUB",
		TextSize = 42,
		TextColor3 = Settings.accent,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	local hubGradient = gradient(hubTitle, Settings.accent, mix(Settings.accent, Color3.fromRGB(120, 12, 20), 0.55), 90)
	onAccent(function(color)
		hubTitle.TextColor3 = color
		hubGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, lighter(color)),
			ColorSequenceKeypoint.new(0.55, color),
			ColorSequenceKeypoint.new(1, mix(color, Color3.fromRGB(110, 8, 16), 0.65)),
		})
	end)

	textLabel(page, {
		Position = UDim2.fromOffset(0, 128),
		Size = UDim2.fromOffset(372, 48),
		Text = "Thanks for using our services. A polished, lightweight dashboard built with pure LuaU — no libraries, no bloat, just clean design.",
		TextSize = 11.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.25,
		ZIndex = 4,
	})

	for index, social in ipairs(SOCIAL_LINKS) do
		Components.socialButton(page, {
			Icon = social.Icon,
			Position = UDim2.fromOffset((index - 1) * 44, 190),
			Size = 34,
			OnClick = function()
				copyText(social.Url, social.Label .. " link")
			end,
		})
	end

	local socialDivider = create("Frame", {
		Position = UDim2.fromOffset(142, 199),
		Size = UDim2.fromOffset(1, 16),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = page,
	})
	socialDivider.Name = "SocialDivider"

	textLabel(page, {
		Position = UDim2.fromOffset(154, 190),
		Size = UDim2.fromOffset(220, 16),
		Text = "FOLLOW FOR UPDATES",
		TextSize = 8,
		TextColor3 = Palette.textDim,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	textLabel(page, {
		Position = UDim2.fromOffset(154, 204),
		Size = UDim2.fromOffset(220, 18),
		Text = "120,000+ community members",
		TextSize = 10.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 4,
	})

	Components.button(page, {
		Text = "Explore Config",
		Icon = "config",
		Variant = "solid",
		Width = 158,
		Height = 36,
		Position = UDim2.fromOffset(0, 232),
		TextSize = 12,
		OnClick = function()
			if Nav.show then
				Nav.show("Config")
			end
		end,
	})
	Components.button(page, {
		Text = "Join Discord",
		Icon = "discord",
		Width = 142,
		Height = 36,
		Position = UDim2.fromOffset(168, 232),
		TextSize = 12,
		OnClick = function()
			copyText("https://discord.gg/arenahub", "Discord invite")
		end,
	})

	-- Hero panel
	local hero = Components.card(page, {
		Name = "HeroPanel",
		Position = UDim2.fromOffset(432, 0),
		Size = UDim2.fromOffset(484, 272),
		Radius = 18,
		Clip = true,
		StrokeColor = Settings.accent,
		StrokeTransparency = 0.72,
		Shadow = true,
		ZIndex = 2,
	})
	local heroGradient = gradient(hero, mix(Palette.surface, Settings.accent, 0.22), Palette.backgroundDeep, 55)
	onAccent(function(color)
		heroGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, mix(Palette.surface, color, 0.24)),
			ColorSequenceKeypoint.new(0.6, mix(Palette.background, color, 0.06)),
			ColorSequenceKeypoint.new(1, Palette.backgroundDeep),
		})
	end)

	local function ring(size, position, transparency, rotation)
		local frame = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			Rotation = rotation or 0,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = hero,
		})
		corner(frame, math.floor(size / 2))
		local ringStroke = stroke(frame, Settings.accent, 1, transparency)
		onAccent(function(color)
			ringStroke.Color = color
		end)
		return frame
	end

	ring(300, UDim2.fromOffset(392, 78), 0.86)
	ring(210, UDim2.fromOffset(392, 78), 0.92)
	local ringSmall = ring(126, UDim2.fromOffset(392, 78), 0.8)
	local ringTiny = ring(74, UDim2.fromOffset(392, 78), 0.72)

	-- Soft breathing pulse behind the artwork (circles cannot show rotation).
	task.spawn(function()
		local expanded = false
		while ringSmall.Parent and ringTiny.Parent do
			if Settings.animations == false then
				task.wait(0.8)
			else
				expanded = not expanded
				tween(ringSmall, { Size = UDim2.fromOffset(expanded and 136 or 120, expanded and 136 or 120) }, 2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				tween(ringTiny, { Size = UDim2.fromOffset(expanded and 80 or 68, expanded and 80 or 68) }, 2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(2.4)
			end
		end
	end)

	-- Diagonal decorative strokes
	for index = 1, 3 do
		local line = create("Frame", {
			Position = UDim2.fromOffset(300 + index * 26, -40),
			Size = UDim2.fromOffset(1, 340),
			Rotation = 24,
			BackgroundColor3 = Settings.accent,
			BackgroundTransparency = 0.82 + index * 0.03,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = hero,
		})
		line.Name = "DecorLine" .. index
	end

	-- Vertical year
	textLabel(hero, {
		Position = UDim2.fromOffset(38, 152),
		Size = UDim2.fromOffset(18, 78),
		Rotation = -90,
		Text = "2026",
		TextSize = 13,
		TextColor3 = Palette.textDim,
		FontFace = Faces.titleSoft,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})

	-- Headline
	local headline = textLabel(hero, {
		Position = UDim2.fromOffset(34, 40),
		Size = UDim2.fromOffset(320, 62),
		Text = "ARENA",
		TextSize = 52,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 5,
	})
	gradient(headline, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 205, 208), 90)
	create("UIStroke", {
		Color = Color3.fromRGB(0, 0, 0),
		Thickness = 1,
		Transparency = 0.55,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Parent = headline,
	})
	textLabel(hero, {
		Position = UDim2.fromOffset(36, 106),
		Size = UDim2.fromOffset(220, 30),
		Text = "UPDATE  V4.1",
		TextSize = 12,
		TextColor3 = Color3.new(1, 1, 1),
		FontFace = Faces.titleSoft,
		Font = Enum.Font.GothamBold,
		ZIndex = 5,
	})
	local fastLabel = textLabel(hero, {
		Position = UDim2.fromOffset(36, 128),
		Size = UDim2.fromOffset(220, 24),
		Text = "X10 FASTER",
		TextSize = 13,
		TextColor3 = Settings.accent,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 5,
	})
	onAccent(function(color)
		fastLabel.TextColor3 = color
	end)

	Components.pill(hero, {
		Text = "#1 FREE HUB",
		Position = UDim2.new(1, -122, 0, 16),
		Width = 106,
		Height = 22,
		TextSize = 8.5,
		Icon = "check",
		IconSize = 9,
		ZIndex = 6,
	})

	-- Hero artwork
	local glow = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(374, 148),
		Size = UDim2.fromOffset(190, 190),
		BackgroundColor3 = Settings.accent,
		BackgroundTransparency = 0.93,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = hero,
	})
	corner(glow, 95)
	local glowGradient = gradient(glow, Settings.accent, Palette.background, 90, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	}))
	onAccent(function(color)
		glow.BackgroundColor3 = color
		glowGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(1, Palette.background),
		})
	end)

	local pad = Components.icon(hero, {
		Icon = "gamepad",
		Size = UDim2.fromOffset(138, 138),
		Position = UDim2.fromOffset(305, 78),
		Color = Color3.fromRGB(255, 255, 255),
		Transparency = 0.04,
		ZIndex = 6,
	})
	pad.Name = "GamepadArt"
	local padBase = UDim2.fromOffset(305, 78)
	task.spawn(function()
		local up = true
		while pad.Parent do
			if Settings.animations == false or not pad.Visible then
				task.wait(0.6)
			else
				up = not up
				local offset = up and -4 or 4
				tween(pad, { Position = UDim2.fromOffset(padBase.X.Offset, padBase.Y.Offset + offset) }, 2.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				task.wait(2.1)
			end
		end
	end)

	local padStroke = create("Frame", {
		Position = UDim2.fromOffset(305, 78),
		Size = UDim2.fromOffset(138, 138),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = hero,
	})
	corner(padStroke, 40)
	stroke(padStroke, Settings.accent, 1, 0.85)

	-- Hero footer stats
	local stats = {
		{ Text = "120K+ PLAYERS", X = 36 },
		{ Text = "PURE LUAU", X = 158 },
		{ Text = "2026 READY", X = 258 },
	}
	for index, stat in ipairs(stats) do
		textLabel(hero, {
			Position = UDim2.fromOffset(stat.X, 226),
			Size = UDim2.fromOffset(120, 16),
			Text = stat.Text,
			TextSize = 8,
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 6,
		})
		if index > 1 then
			local dot = create("Frame", {
				Position = UDim2.fromOffset(stat.X - 14, 232),
				Size = UDim2.fromOffset(3, 3),
				BackgroundColor3 = Palette.textDim,
				BorderSizePixel = 0,
				ZIndex = 6,
				Parent = hero,
			})
			corner(dot, 2)
		end
	end

	-- Feature cards
	local cards = {
		{ Title = "CONFIG", Desc = "Configure your experience.", Icon = "config", Page = "Config", Meta = "PROFILES" },
		{ Title = "MISC", Desc = "Additional utilities.", Icon = "misc", Page = "Misc", Meta = "TOOLS" },
		{ Title = "SETTINGS", Desc = "Customize your interface.", Icon = "settings", Page = "Settings", Meta = "APPEARANCE" },
	}

	for index, info in ipairs(cards) do
		local baseX = (index - 1) * 310
		local baseY = 288
		local card = create("TextButton", {
			Name = info.Title .. "Card",
			Position = UDim2.fromOffset(baseX, baseY),
			Size = UDim2.fromOffset(296, 152),
			BackgroundColor3 = Palette.surface,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
			Parent = page,
		})
		corner(card, 14)
		local cardStroke = stroke(card, Settings.accent, 1, 0.6)
		gradient(card, Palette.surfaceRaised, Palette.surface, 90)
		addShadow(card, { radius = 14, offset = 8, transparency = 0.75 })
		onAccent(function(color)
			if cardStroke.Transparency >= 0.5 then
				cardStroke.Color = color
			end
		end)

		Components.iconChip(card, {
			Icon = info.Icon,
			Size = 44,
			Position = UDim2.new(1, -64, 0, 20),
			ZIndex = 4,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(20, 30),
			Size = UDim2.fromOffset(180, 22),
			Text = info.Title,
			TextSize = 18,
			TextColor3 = Palette.text,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			ZIndex = 4,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(20, 56),
			Size = UDim2.fromOffset(196, 30),
			Text = info.Desc,
			TextSize = 11,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			ZIndex = 4,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(20, 118),
			Size = UDim2.fromOffset(120, 14),
			Text = "OPEN  ·  " .. info.Meta,
			TextSize = 8,
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 4,
		})
		local arrow = Components.icon(card, {
			Icon = "arrowRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -38, 1, -26),
			Color = Palette.textMuted,
			ZIndex = 4,
		})

		card.MouseEnter:Connect(function()
			tween(card, {
				Position = UDim2.fromOffset(baseX, baseY - 3),
				BackgroundColor3 = Palette.surfaceRaised,
			}, 0.2)
			cardStroke.Color = Settings.accent
			cardStroke.Transparency = 0.15
			arrow.ImageColor3 = Settings.accent
			tween(arrow, { Position = UDim2.new(1, -34, 1, -26) }, 0.2)
		end)
		card.MouseLeave:Connect(function()
			tween(card, {
				Position = UDim2.fromOffset(baseX, baseY),
				BackgroundColor3 = Palette.surface,
			}, 0.22)
			cardStroke.Color = Settings.accent
			cardStroke.Transparency = 0.6
			arrow.ImageColor3 = Palette.textMuted
			tween(arrow, { Position = UDim2.new(1, -38, 1, -26) }, 0.22)
		end)
		card.Activated:Connect(function()
			if Nav.show then
				Nav.show(info.Page)
			end
		end)
	end

	-- Bottom strip
	local strip = create("Frame", {
		Name = "QuickTips",
		Position = UDim2.fromOffset(0, 456),
		Size = UDim2.fromOffset(916, 40),
		BackgroundColor3 = Palette.surface,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = page,
	})
	corner(strip, 12)
	stroke(strip, Palette.border, 1, 0.25)
	local tips = {
		{ Icon = "rows", Text = "Drag the header to move the window" },
		{ Icon = "keyboard", Text = "RightShift hides or shows the interface" },
		{ Icon = "shield", Text = "UI-only build · no game modifications" },
	}
	for index, tip in ipairs(tips) do
		local segment = create("Frame", {
			Position = UDim2.fromOffset((index - 1) * 305, 0),
			Size = UDim2.fromOffset(305, 40),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = strip,
		})
		if index > 1 then
			local segmentLine = create("Frame", {
				Position = UDim2.fromOffset(0, 12),
				Size = UDim2.fromOffset(1, 16),
				BackgroundColor3 = Palette.border,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = segment,
			})
			segmentLine.Name = "SegmentDivider"
		end
		Components.icon(segment, {
			Icon = tip.Icon,
			Size = UDim2.fromOffset(13, 13),
			Position = UDim2.new(0, 16, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = index == 3 and Palette.success or Palette.textMuted,
			ZIndex = 4,
		})
		textLabel(segment, {
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -50, 1, 0),
			Text = tip.Text,
			TextSize = 9.5,
			TextColor3 = index == 3 and Palette.textMuted or Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 4,
		})
	end

	return page
end

local function persist()
	if Settings.autoSave then
		pcall(Storage.save)
	end
end

local function controlHost(parent, position, size)
	return create("Frame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = parent,
	})
end

local function requestClose()
	Components.confirm({
		Title = "Close Arena Hub?",
		Message = "The interface will be removed from your screen. Run the script again to reopen it.",
		Icon = "close",
		ConfirmText = "Close",
		OnConfirm = function()
			if App.gui then
				App.gui:Destroy()
			end
		end,
	})
end

-- CONFIG -----------------------------------------------------------------------
local function buildConfig()
	local page = newPage("Config")

	Components.pageHeader(page, {
		Title = "Configuration",
		Subtitle = "Save, load and organise your interface presets.",
		Badge = "PROFILE SYSTEM",
		BadgeIcon = "save",
		BadgeWidth = 148,
	})

	local listCard = Components.card(page, {
		Name = "SavedList",
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.fromOffset(476, 432),
		Radius = 16,
		Shadow = true,
	})

	textLabel(listCard, {
		Position = UDim2.fromOffset(18, 16),
		Size = UDim2.new(1, -140, 0, 20),
		Text = "Saved configurations",
		TextSize = 13,
		TextColor3 = Palette.text,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	local countLabel = textLabel(listCard, {
		Position = UDim2.new(1, -126, 0, 16),
		Size = UDim2.fromOffset(108, 20),
		Text = "0 SAVED",
		TextSize = 9,
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
	})
	divider(listCard, UDim2.fromOffset(18, 48), 440)

	local scroll = create("ScrollingFrame", {
		Position = UDim2.fromOffset(16, 58),
		Size = UDim2.fromOffset(444, 352),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Palette.border,
		ScrollBarImageTransparency = 0.2,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 4,
		Parent = listCard,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = scroll,
	})

	local listFooter = textLabel(listCard, {
		Position = UDim2.fromOffset(18, 414),
		Size = UDim2.new(1, -36, 0, 14),
		Text = Storage.available and "Stored locally · HohoHub/settings.json" or "Memory only · executor has no file API",
		TextSize = 9,
		TextColor3 = Storage.available and Palette.textDim or Palette.warning,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		ZIndex = 4,
	})

	local function buildEmptyState()
		local empty = create("Frame", {
			Name = "EmptyState",
			Size = UDim2.new(1, -8, 0, 220),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 1,
			ZIndex = 4,
			Parent = scroll,
		})
		Components.iconChip(empty, {
			Icon = "folder",
			Size = 52,
			Position = UDim2.new(0.5, 0, 0, 42),
			AnchorPoint = Vector2.new(0.5, 0),
			Transparency = 0.9,
			ZIndex = 4,
		})
		textLabel(empty, {
			Position = UDim2.fromOffset(0, 108),
			Size = UDim2.new(1, 0, 0, 20),
			Text = "No presets yet",
			TextSize = 12,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 4,
		})
		textLabel(empty, {
			Position = UDim2.fromOffset(0, 128),
			Size = UDim2.new(1, 0, 0, 32),
			Text = "Save your current setup on the right\nto create your first preset.",
			TextSize = 10,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.2,
			ZIndex = 4,
		})
		return empty
	end

	local refreshList

	local function loadProfile(name)
		if Storage.loadProfile(name) then
			if App.syncSettings then
				App.syncSettings()
			end
			persist()
			Components.notify({
				Title = "Preset loaded",
				Message = "\"" .. name .. "\" is now active.",
				Kind = "success",
			})
			refreshList()
		end
	end

	local function deleteProfile(name)
		if Storage.deleteProfile(name) then
			persist()
			Components.notify({
				Title = "Preset deleted",
				Message = "\"" .. name .. "\" was removed.",
				Kind = "warning",
			})
			refreshList()
		end
	end

	refreshList = function()
		for _, child in ipairs(scroll:GetChildren()) do
			if child:IsA("TextButton") or child.Name == "EmptyState" then
				child:Destroy()
			end
		end
		local names = Storage.profileNames()
		countLabel.Text = #names .. " SAVED"
		if #names == 0 then
			buildEmptyState()
			return
		end
		for index, name in ipairs(names) do
			local profile = Storage.profiles[name]
			local row = create("TextButton", {
				Name = "Profile_" .. name,
				Size = UDim2.new(1, -8, 0, 58),
				BackgroundColor3 = Palette.surfaceRaised,
				BackgroundTransparency = 0.55,
				AutoButtonColor = false,
				Text = "",
				BorderSizePixel = 0,
				LayoutOrder = index,
				ZIndex = 4,
				Parent = scroll,
			})
			corner(row, 10)
			local rowStroke = stroke(row, Palette.border, 1, 0.3)
			Components.iconChip(row, {
				Icon = name == Settings.profile and "check" or "save",
				Size = 30,
				Position = UDim2.fromOffset(12, 14),
				Transparency = 0.9,
				ZIndex = 5,
			})
			textLabel(row, {
				Position = UDim2.fromOffset(54, 11),
				Size = UDim2.new(1, -160, 0, 18),
				Text = name,
				TextSize = 11.5,
				TextColor3 = Palette.text,
				FontFace = Faces.bodyBold,
				Font = Enum.Font.GothamBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 5,
			})
			textLabel(row, {
				Position = UDim2.fromOffset(54, 29),
				Size = UDim2.new(1, -160, 0, 16),
				Text = "Saved " .. (profile.savedAt or "earlier"),
				TextSize = 9,
				TextColor3 = Palette.textDim,
				FontFace = Faces.mono,
				Font = Enum.Font.Code,
				ZIndex = 5,
			})
			local deleteButton = Components.iconButton(row, {
				Icon = "trash",
				Size = 26,
				Position = UDim2.new(1, -38, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				IconSize = 12,
				Color = Palette.textDim,
				ZIndex = 6,
				OnClick = function()
					deleteProfile(name)
				end,
			})
			Components.iconButton(row, {
				Icon = "arrowRight",
				Size = 26,
				Position = UDim2.new(1, -70, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				IconSize = 12,
				Color = Palette.textMuted,
				ZIndex = 6,
				OnClick = function()
					loadProfile(name)
				end,
			})
			row.MouseEnter:Connect(function()
				tween(row, { BackgroundTransparency = 0.2 }, 0.15)
				rowStroke.Color = Settings.accent
				rowStroke.Transparency = 0.5
			end)
			row.MouseLeave:Connect(function()
				tween(row, { BackgroundTransparency = 0.55 }, 0.18)
				rowStroke.Color = Palette.border
				rowStroke.Transparency = 0.3
			end)
			row.Activated:Connect(function()
				loadProfile(name)
			end)
			deleteButton.Name = "Delete_" .. name
		end
	end

	local profileCard = Components.card(page, {
		Name = "ProfileCard",
		Position = UDim2.fromOffset(492, 64),
		Size = UDim2.fromOffset(424, 212),
		Radius = 16,
		Shadow = true,
	})
	Components.sectionLabel(profileCard, {
		Text = "ACTIVE PROFILE",
		Position = UDim2.fromOffset(18, 14),
	})
	local _, profileField = Components.field(profileCard, {
		Position = UDim2.fromOffset(18, 32),
		Size = UDim2.new(1, -36, 0, 38),
		Text = Settings.profile,
		Placeholder = "Profile name",
		Icon = "folder",
		OnSubmit = function(text)
			local clean = text:gsub("^%s+", ""):gsub("%s+$", "")
			if #clean > 0 then
				Settings.profile = clean
				persist()
			end
		end,
	})

	local autoSaveControl = Components.toggle(controlHost(profileCard, UDim2.fromOffset(18, 80), UDim2.new(1, -36, 0, 40)), {
		Text = "Auto-save changes",
		Value = Settings.autoSave,
		Height = 40,
		ZIndex = 4,
		OnChange = function(value)
			Settings.autoSave = value
			persist()
		end,
	})
	Controls.autoSave = autoSaveControl

	local loadOnLaunchControl = Components.toggle(controlHost(profileCard, UDim2.fromOffset(18, 122), UDim2.new(1, -36, 0, 40)), {
		Text = "Restore settings on launch",
		Value = Settings.loadOnLaunch,
		Height = 40,
		ZIndex = 4,
		OnChange = function(value)
			Settings.loadOnLaunch = value
			persist()
		end,
	})
	Controls.loadOnLaunch = loadOnLaunchControl

	Components.button(profileCard, {
		Text = "Save profile",
		Icon = "save",
		Variant = "solid",
		Width = 186,
		Height = 36,
		Position = UDim2.fromOffset(18, 170),
		TextSize = 11.5,
		OnClick = function()
			local name = profileField.Text
			if Storage.saveProfile(name) then
				profileField.Text = Settings.profile
				persist()
				Components.notify({
					Title = "Profile saved",
					Message = "\"" .. Settings.profile .. "\" captured your current settings.",
					Kind = "success",
				})
				refreshList()
			else
				Components.notify({
					Title = "Cannot save profile",
					Message = "Enter a profile name first.",
					Kind = "warning",
				})
			end
		end,
	})
	Components.button(profileCard, {
		Text = "Delete profile",
		Icon = "trash",
		Variant = "danger",
		Width = 186,
		Height = 36,
		Position = UDim2.new(1, -204, 0, 170),
		TextSize = 11.5,
		OnClick = function()
			if Storage.profiles[Settings.profile] then
				deleteProfile(Settings.profile)
			else
				Components.notify({
					Title = "Nothing to delete",
					Message = "Save a profile before removing it.",
					Kind = "warning",
				})
			end
		end,
	})

	local storageCard = Components.card(page, {
		Name = "StorageCard",
		Position = UDim2.fromOffset(492, 290),
		Size = UDim2.fromOffset(424, 206),
		Radius = 16,
		Shadow = true,
	})
	Components.sectionLabel(storageCard, {
		Text = "STORAGE",
		Position = UDim2.fromOffset(18, 14),
	})
	local pathBox = create("Frame", {
		Position = UDim2.fromOffset(18, 32),
		Size = UDim2.new(1, -36, 0, 34),
		BackgroundColor3 = Palette.backgroundDeep,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = storageCard,
	})
	corner(pathBox, 8)
	stroke(pathBox, Palette.border, 1, 0.2)
	Components.icon(pathBox, {
		Icon = "folder",
		Size = UDim2.fromOffset(13, 13),
		Position = UDim2.new(0, 10, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Color = Palette.textDim,
		ZIndex = 5,
	})
	textLabel(pathBox, {
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -40, 1, 0),
		Text = Storage.file,
		TextSize = 9.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		ZIndex = 5,
	})
	textLabel(storageCard, {
		Position = UDim2.fromOffset(18, 72),
		Size = UDim2.new(1, -36, 0, 16),
		Text = Storage.available and "File access detected · presets persist between sessions" or "No file access · presets are kept for this session",
		TextSize = 9.5,
		TextColor3 = Storage.available and Palette.success or Palette.warning,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 4,
	})
	Components.button(storageCard, {
		Text = "Copy path",
		Icon = "clipboard",
		Width = 186,
		Height = 34,
		Position = UDim2.fromOffset(18, 100),
		TextSize = 11,
		OnClick = function()
			copyText(Storage.file, "Settings path")
		end,
	})
	Components.button(storageCard, {
		Text = "Clear presets",
		Icon = "refresh",
		Variant = "danger",
		Width = 186,
		Height = 34,
		Position = UDim2.new(1, -204, 0, 100),
		TextSize = 11,
		OnClick = function()
			if next(Storage.profiles) == nil then
				Components.notify({
					Title = "No presets",
					Message = "There is nothing to clear yet.",
					Kind = "info",
				})
				return
			end
			Components.confirm({
				Title = "Clear all presets?",
				Message = "Every saved configuration will be removed. This cannot be undone.",
				Icon = "trash",
				ConfirmText = "Clear all",
				OnConfirm = function()
					Storage.profiles = {}
					persist()
					refreshList()
					Components.notify({
						Title = "Presets cleared",
						Message = "All saved configurations were removed.",
						Kind = "success",
					})
				end,
			})
		end,
	})
	textLabel(storageCard, {
		Position = UDim2.fromOffset(18, 146),
		Size = UDim2.new(1, -36, 0, 50),
		Text = "Presets capture the accent colour, UI scale, motion, shadows and interface toggles. They never touch gameplay settings.",
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.2,
		ZIndex = 4,
	})

	refreshList()
	return page
end

-- MISC -------------------------------------------------------------------------
local function buildMisc()
	local page = newPage("Misc")

	Components.pageHeader(page, {
		Title = "Misc",
		Subtitle = "Clipboard helpers and small conveniences for your session.",
		Badge = "UTILITIES",
		BadgeIcon = "box",
		BadgeWidth = 112,
	})

	local function actionTile(props)
		local tile = create("TextButton", {
			Name = props.Name or "Tile",
			Position = props.Position,
			Size = UDim2.fromOffset(451, 128),
			BackgroundColor3 = Palette.surface,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
			Parent = page,
		})
		corner(tile, 14)
		local tileStroke = stroke(tile, Palette.border, 1, 0.1)
		gradient(tile, Palette.surfaceRaised, Palette.surface, 90)
		addShadow(tile, { radius = 14, offset = 8, transparency = 0.78 })
		Components.iconChip(tile, {
			Icon = props.Icon,
			Size = 40,
			Position = UDim2.fromOffset(18, 18),
			ZIndex = 4,
		})
		textLabel(tile, {
			Position = UDim2.fromOffset(70, 22),
			Size = UDim2.new(1, -156, 0, 20),
			Text = props.Title,
			TextSize = 13,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 4,
		})
		textLabel(tile, {
			Position = UDim2.fromOffset(70, 42),
			Size = UDim2.new(1, -94, 0, 32),
			Text = props.Desc,
			TextSize = 10.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			ZIndex = 4,
		})
		Components.pill(tile, {
			Text = props.Action or "RUN",
			Position = UDim2.new(1, -74, 0, 18),
			Width = 56,
			Height = 20,
			TextSize = 8,
			ZIndex = 5,
		})
		textLabel(tile, {
			Position = UDim2.fromOffset(18, 100),
			Size = UDim2.new(1, -36, 0, 14),
			Text = props.Footer or "",
			TextSize = 8,
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 4,
		})
		local arrow = Components.icon(tile, {
			Icon = "arrowRight",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(1, -38, 1, -24),
			Color = Palette.textDim,
			ZIndex = 4,
		})
		tile.MouseEnter:Connect(function()
			tileStroke.Color = Settings.accent
			tileStroke.Transparency = 0.45
			arrow.ImageColor3 = Settings.accent
			tween(tile, { BackgroundColor3 = Palette.surfaceRaised }, 0.16)
		end)
		tile.MouseLeave:Connect(function()
			tileStroke.Color = Palette.border
			tileStroke.Transparency = 0.1
			arrow.ImageColor3 = Palette.textDim
			tween(tile, { BackgroundColor3 = Palette.surface }, 0.18)
		end)
		tile.Activated:Connect(function()
			task.spawn(props.OnClick)
		end)
		return tile
	end

	local jobId = "unknown"
	pcall(function()
		jobId = game.JobId
	end)
	if type(jobId) ~= "string" or #jobId == 0 then
		jobId = "local-session"
	end

	actionTile({
		Name = "JobTile",
		Position = UDim2.fromOffset(0, 64),
		Icon = "clipboard",
		Title = "Copy Job ID",
		Desc = "Grab the current server identifier to share or log your session.",
		Action = "COPY",
		Footer = "CLICK TO COPY · JOB ID",
		OnClick = function()
			copyText(jobId, "Job ID")
		end,
	})
	actionTile({
		Name = "DiscordTile",
		Position = UDim2.fromOffset(465, 64),
		Icon = "discord",
		Title = "Discord invite",
		Desc = "Join the community for releases, previews and support.",
		Action = "COPY",
		Footer = "CLICK TO COPY · INVITE LINK",
		OnClick = function()
			copyText("https://discord.gg/arenahub", "Discord invite")
		end,
	})
	actionTile({
		Name = "LoaderTile",
		Position = UDim2.fromOffset(0, 204),
		Icon = "terminal",
		Title = "Copy loader",
		Desc = "Copy the one-line loader so you can launch Arena Hub later.",
		Action = "COPY",
		Footer = "CLICK TO COPY · LOADSTRING",
		OnClick = function()
			copyText(
				"loadstring(game:HttpGet(\"https://raw.githubusercontent.com/z-7z/RandomGuis/main/HohoHub/src/ArenaHub.lua\"))()",
				"Loader"
			)
		end,
	})
	actionTile({
		Name = "NotifyTile",
		Position = UDim2.fromOffset(465, 204),
		Icon = "bell",
		Title = "Test notification",
		Desc = "Preview the toast notification used across the interface.",
		Action = "TEST",
		Footer = "CLICK TO SEND · TOAST",
		OnClick = function()
			Components.notify({
				Title = "Notifications are working",
				Message = "This is how Arena Hub talks to you.",
				Kind = "success",
			})
		end,
	})

	local keyCard = Components.card(page, {
		Name = "Keybinds",
		Position = UDim2.fromOffset(0, 344),
		Size = UDim2.fromOffset(916, 152),
		Radius = 16,
		Shadow = true,
	})
	textLabel(keyCard, {
		Position = UDim2.fromOffset(18, 16),
		Size = UDim2.new(1, -260, 0, 20),
		Text = "Keybinds & gestures",
		TextSize = 13,
		TextColor3 = Palette.text,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	textLabel(keyCard, {
		Position = UDim2.fromOffset(18, 34),
		Size = UDim2.new(1, -260, 0, 14),
		Text = "Everything is driven by the mouse, touch or a single key.",
		TextSize = 9.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 4,
	})
	local bindings = {
		{ Key = "RightShift", Label = "Show or hide the interface", X = 18 },
		{ Key = "Drag header", Label = "Move the window anywhere", X = 322 },
		{ Key = "Left click", Label = "Open pages and cards", X = 626 },
	}
	for _, binding in ipairs(bindings) do
		local row = create("Frame", {
			Position = UDim2.fromOffset(binding.X, 76),
			Size = UDim2.fromOffset(272, 56),
			BackgroundColor3 = Palette.backgroundDeep,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = keyCard,
		})
		corner(row, 10)
		stroke(row, Palette.border, 1, 0.35)
		Components.kbd(row, {
			Text = binding.Key,
			Width = binding.Key == "RightShift" and 92 or (binding.Key == "Drag header" and 104 or 84),
			Position = UDim2.fromOffset(12, 10),
			ZIndex = 5,
		})
		textLabel(row, {
			Position = UDim2.fromOffset(12, 34),
			Size = UDim2.new(1, -24, 0, 16),
			Text = binding.Label,
			TextSize = 9.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
	end

	return page
end

-- SETTINGS ---------------------------------------------------------------------
local function buildSettings()
	local page = newPage("Settings")

	Components.pageHeader(page, {
		Title = "Settings",
		Subtitle = "Tune the accent, motion and interface to your taste.",
		Badge = "LIVE PREVIEW",
		BadgeIcon = "palette",
		BadgeWidth = 128,
	})

	local appearance = Components.card(page, {
		Name = "Appearance",
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.fromOffset(451, 432),
		Radius = 16,
		Shadow = true,
	})
	local interfaceCard = Components.card(page, {
		Name = "Interface",
		Position = UDim2.fromOffset(465, 64),
		Size = UDim2.fromOffset(451, 432),
		Radius = 16,
		Shadow = true,
	})

	Components.sectionLabel(appearance, {
		Text = "ACCENT COLOR",
		Position = UDim2.fromOffset(18, 16),
	})

	local swatches = {
		{ Name = "Crimson", Color = Color3.fromRGB(255, 32, 45) },
		{ Name = "Rose", Color = Color3.fromRGB(255, 77, 109) },
		{ Name = "Violet", Color = Color3.fromRGB(168, 85, 247) },
		{ Name = "Ocean", Color = Color3.fromRGB(56, 189, 248) },
		{ Name = "Emerald", Color = Color3.fromRGB(52, 211, 153) },
		{ Name = "Amber", Color = Color3.fromRGB(251, 191, 36) },
	}
	local swatchControls = {}

	local function sameColor(a, b)
		return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
	end

	for index, swatch in ipairs(swatches) do
		local button = create("TextButton", {
			Name = swatch.Name .. "Swatch",
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromOffset(18 + (index - 1) * 46, 36),
			Size = UDim2.fromOffset(34, 34),
			BackgroundColor3 = swatch.Color,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = appearance,
		})
		corner(button, 10)
		local ring = stroke(button, Color3.new(1, 1, 1), 2, 1)
		local check = Components.icon(button, {
			Icon = "check",
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Color = Color3.new(1, 1, 1),
			ZIndex = 5,
		})
		check.ImageTransparency = 1
		table.insert(swatchControls, {
			color = swatch.Color,
			ring = ring,
			check = check,
			button = button,
		})
		button.MouseEnter:Connect(function()
			tween(button, { Size = UDim2.fromOffset(38, 38) }, 0.15)
			button.Position = UDim2.fromOffset(18 + (index - 1) * 46 - 2, 34)
		end)
		button.MouseLeave:Connect(function()
			tween(button, { Size = UDim2.fromOffset(34, 34) }, 0.18)
			button.Position = UDim2.fromOffset(18 + (index - 1) * 46, 36)
		end)
		button.Activated:Connect(function()
			applyAccent(swatch.Color)
		end)
	end

	local function refreshSwatches(color)
		for _, entry in ipairs(swatchControls) do
			local selected = sameColor(entry.color, color)
			entry.ring.Transparency = selected and 0 or 1
			entry.check.ImageTransparency = selected and 0 or 1
		end
	end
	onAccent(refreshSwatches)

	divider(appearance, UDim2.fromOffset(18, 84), 415)

	local scaleControl = Components.slider(controlHost(appearance, UDim2.fromOffset(18, 96), UDim2.new(1, -36, 0, 56)), {
		Text = "UI scale",
		Value = Settings.uiScale,
		Min = 0.7,
		Max = 1.3,
		Step = 0.05,
		Format = function(value)
			return string.format("%d%%", math.floor(value * 100 + 0.5))
		end,
		OnChange = function(value)
			Settings.uiScale = value
			if App.applyScale then
				App.applyScale()
			end
			persist()
		end,
	})
	Controls.uiScale = scaleControl

	divider(appearance, UDim2.fromOffset(18, 164), 415)
	Components.sectionLabel(appearance, {
		Text = "MOTION & DEPTH",
		Position = UDim2.fromOffset(18, 178),
	})

	local animationControl = Components.toggle(controlHost(appearance, UDim2.fromOffset(18, 196), UDim2.new(1, -36, 0, 42)), {
		Text = "Interface animations",
		Desc = "Page transitions, hover states and ripples.",
		Height = 42,
		Value = Settings.animations,
		OnChange = function(value)
			Settings.animations = value
			persist()
		end,
	})
	Controls.animations = animationControl

	local shadowControl = Components.toggle(controlHost(appearance, UDim2.fromOffset(18, 242), UDim2.new(1, -36, 0, 42)), {
		Text = "Drop shadows",
		Desc = "Soft depth behind panels and cards.",
		Height = 42,
		Value = Settings.shadows,
		OnChange = function(value)
			Settings.shadows = value
			applyShadows()
			persist()
		end,
	})
	Controls.shadows = shadowControl

	local function resetAppearance()
		Settings.animations = true
		Settings.shadows = true
		Settings.uiScale = 1
		Settings.accent = DEFAULT_SETTINGS.accent
		applyAccent(DEFAULT_SETTINGS.accent)
		applyShadows()
		if App.applyScale then
			App.applyScale(true)
		end
		if App.syncSettings then
			App.syncSettings()
		end
		persist()
		Components.notify({
			Title = "Appearance reset",
			Message = "Accent, scale and motion are back to default.",
			Kind = "success",
		})
	end

	divider(appearance, UDim2.fromOffset(18, 294), 415)
	Components.button(appearance, {
		Text = "Reset appearance",
		Icon = "refresh",
		Width = 196,
		Height = 36,
		Position = UDim2.fromOffset(18, 308),
		TextSize = 11,
		OnClick = resetAppearance,
	})
	textLabel(appearance, {
		Position = UDim2.fromOffset(18, 356),
		Size = UDim2.new(1, -36, 0, 56),
		Text = "Changes apply instantly. When auto-save is enabled they are written to your settings file, so your dashboard looks the same next session.",
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.2,
		ZIndex = 4,
	})

	Components.sectionLabel(interfaceCard, {
		Text = "WORKSPACE",
		Position = UDim2.fromOffset(18, 16),
	})

	local statusControl = Components.toggle(controlHost(interfaceCard, UDim2.fromOffset(18, 34), UDim2.new(1, -36, 0, 42)), {
		Text = "Status bar",
		Desc = "Session state, FPS and ping.",
		Height = 42,
		Value = Settings.statusBar,
		OnChange = function(value)
			Settings.statusBar = value
			if App.statusBar then
				App.statusBar.Visible = value and not App.minimized
			end
			persist()
		end,
	})
	Controls.statusBar = statusControl

	local fpsControl = Components.toggle(controlHost(interfaceCard, UDim2.fromOffset(18, 80), UDim2.new(1, -36, 0, 42)), {
		Text = "FPS counter",
		Desc = "Live frame rate in the status bar.",
		Height = 42,
		Value = Settings.fps,
		OnChange = function(value)
			Settings.fps = value
			if App.fpsLabel then
				App.fpsLabel.Visible = value
			end
			persist()
		end,
	})
	Controls.fps = fpsControl

	local watermarkControl = Components.toggle(controlHost(interfaceCard, UDim2.fromOffset(18, 126), UDim2.new(1, -36, 0, 42)), {
		Text = "Watermark",
		Desc = "Small on-screen badge with the version.",
		Height = 42,
		Value = Settings.watermark,
		OnChange = function(value)
			Settings.watermark = value
			if App.watermark then
				App.watermark.Visible = value
			end
			persist()
		end,
	})
	Controls.watermark = watermarkControl

	local notifyControl = Components.toggle(controlHost(interfaceCard, UDim2.fromOffset(18, 172), UDim2.new(1, -36, 0, 42)), {
		Text = "Notifications",
		Desc = "Toast messages for copies and presets.",
		Height = 42,
		Value = Settings.notifications,
		OnChange = function(value)
			Settings.notifications = value
			persist()
		end,
	})
	Controls.notifications = notifyControl

	divider(interfaceCard, UDim2.fromOffset(18, 224), 415)
	Components.sectionLabel(interfaceCard, {
		Text = "SYSTEM",
		Position = UDim2.fromOffset(18, 238),
	})
	local systemRows = {
		{ Label = "Build", Value = "4.1.0 · arena", Y = 256 },
		{ Label = "Renderer", Value = "Roblox LuaU", Y = 274 },
		{ Label = "Storage", Value = Storage.available and "file API" or "memory only", Y = 292 },
	}
	for _, row in ipairs(systemRows) do
		textLabel(interfaceCard, {
			Position = UDim2.fromOffset(18, row.Y),
			Size = UDim2.fromOffset(120, 14),
			Text = row.Label,
			TextSize = 9.5,
			TextColor3 = Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 4,
		})
		textLabel(interfaceCard, {
			Position = UDim2.new(1, -200, 0, row.Y),
			Size = UDim2.fromOffset(182, 14),
			Text = row.Value,
			TextSize = 9.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.mono,
			Font = Enum.Font.Code,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 4,
		})
	end

	divider(interfaceCard, UDim2.fromOffset(18, 318), 415)

	local function resetEverything()
		for key, value in pairs(DEFAULT_SETTINGS) do
			Settings[key] = value
		end
		applyAccent(DEFAULT_SETTINGS.accent)
		applyShadows()
		if App.applyScale then
			App.applyScale(true)
		end
		if App.syncSettings then
			App.syncSettings()
		end
		persist()
		Components.notify({
			Title = "Settings reset",
			Message = "Every preference is back to its factory value.",
			Kind = "success",
		})
	end

	Components.button(interfaceCard, {
		Text = "Close interface",
		Icon = "close",
		Variant = "danger",
		Width = 196,
		Height = 36,
		Position = UDim2.fromOffset(18, 332),
		TextSize = 11,
		OnClick = requestClose,
	})
	Components.button(interfaceCard, {
		Text = "Reset everything",
		Icon = "refresh",
		Width = 196,
		Height = 36,
		Position = UDim2.new(1, -214, 0, 332),
		TextSize = 11,
		OnClick = function()
			Components.confirm({
				Title = "Reset all settings?",
				Message = "Accent, scale, motion, shadows and interface toggles return to default.",
				Icon = "refresh",
				ConfirmText = "Reset",
				OnConfirm = resetEverything,
			})
		end,
	})
	textLabel(interfaceCard, {
		Position = UDim2.fromOffset(18, 380),
		Size = UDim2.new(1, -36, 0, 36),
		Text = "Keyboard: RightShift hides the interface. Your window position is kept while the session lasts.",
		TextSize = 9.5,
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.2,
		ZIndex = 4,
	})

	return page
end

-- CREDITS ----------------------------------------------------------------------
local function buildCredits()
	local page = newPage("Credits")

	Components.pageHeader(page, {
		Title = "Credits",
		Subtitle = "The people, the stack and the policies behind Arena Hub.",
		Badge = "TEAM OF 3",
		BadgeIcon = "credits",
		BadgeWidth = 108,
	})

	local hero = Components.card(page, {
		Name = "CreditsHero",
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.fromOffset(916, 150),
		Radius = 16,
		Clip = true,
		StrokeColor = Settings.accent,
		StrokeTransparency = 0.75,
		Shadow = true,
	})
	local heroGradient = gradient(hero, mix(Palette.surface, Settings.accent, 0.2), Palette.backgroundDeep, 40)
	onAccent(function(color)
		heroGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, mix(Palette.surface, color, 0.22)),
			ColorSequenceKeypoint.new(1, Palette.backgroundDeep),
		})
	end)
	Components.iconChip(hero, {
		Icon = "logo",
		Size = 56,
		Position = UDim2.fromOffset(26, 30),
		Transparency = 0.82,
		IconColor = "white",
		ZIndex = 5,
	})
	textLabel(hero, {
		Position = UDim2.fromOffset(98, 28),
		Size = UDim2.new(1, -400, 0, 30),
		Text = "ARENA HUB",
		TextSize = 24,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 5,
	})
	textLabel(hero, {
		Position = UDim2.fromOffset(100, 58),
		Size = UDim2.new(1, -400, 0, 18),
		Text = "Premium LuaU dashboard · version 4.1.0 · built from scratch",
		TextSize = 10.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 5,
	})
	local chips = {
		{ Text = "5 PAGES", Width = 76, X = 100 },
		{ Text = "0 LIBRARIES", Width = 96, X = 186 },
		{ Text = "UI ONLY", Width = 76, X = 292 },
	}
	for _, chip in ipairs(chips) do
		local chipFrame = create("Frame", {
			Position = UDim2.fromOffset(chip.X, 86),
			Size = UDim2.fromOffset(chip.Width, 22),
			BackgroundColor3 = Palette.surfaceRaised,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = hero,
		})
		corner(chipFrame, 6)
		stroke(chipFrame, Palette.border, 1, 0.3)
		textLabel(chipFrame, {
			Size = UDim2.fromScale(1, 1),
			Text = chip.Text,
			TextSize = 8,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.mono,
			Font = Enum.Font.Code,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 6,
		})
	end
	local year = textLabel(hero, {
		Position = UDim2.new(1, -220, 0, 20),
		Size = UDim2.fromOffset(200, 110),
		Text = "2026",
		TextSize = 76,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTransparency = 0.9,
		ZIndex = 4,
	})
	year.Name = "YearTag"

	local members = {
		{
			Name = "7z",
			Role = "FOUNDER · LEAD DEVELOPER",
			Desc = "Architecture, components and LuaU core.",
			Icon = "terminal",
			Link = "https://github.com/z-7z",
		},
		{
			Name = "Nova",
			Role = "INTERFACE DESIGNER",
			Desc = "Visual language, spacing and motion.",
			Icon = "palette",
			Link = "https://discord.gg/arenahub",
		},
		{
			Name = "Kairo",
			Role = "COMMUNITY LEAD",
			Desc = "Documentation, support and releases.",
			Icon = "discord",
			Link = "https://discord.gg/arenahub",
		},
	}
	for index, member in ipairs(members) do
		local card = Components.card(page, {
			Name = member.Name .. "Member",
			Position = UDim2.fromOffset((index - 1) * 310, 228),
			Size = UDim2.fromOffset(296, 168),
			Radius = 14,
			Shadow = true,
		})
		Components.iconChip(card, {
			Icon = member.Icon,
			Size = 50,
			Radius = 15,
			Position = UDim2.fromOffset(20, 20),
			Transparency = 0.86,
			ZIndex = 5,
		})
		Components.pill(card, {
			Text = index == 1 and "CORE" or (index == 2 and "DESIGN" or "COMMUNITY"),
			Position = UDim2.new(1, -80, 0, 22),
			Width = 62,
			Height = 20,
			TextSize = 7.5,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(20, 82),
			Size = UDim2.new(1, -40, 0, 22),
			Text = member.Name,
			TextSize = 15,
			TextColor3 = Palette.text,
			FontFace = Faces.titleSoft,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		local roleLabel = textLabel(card, {
			Position = UDim2.fromOffset(20, 102),
			Size = UDim2.new(1, -40, 0, 16),
			Text = member.Role,
			TextSize = 8,
			TextColor3 = Settings.accent,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		onAccent(function(color)
			roleLabel.TextColor3 = color
		end)
		textLabel(card, {
			Position = UDim2.fromOffset(20, 120),
			Size = UDim2.new(1, -40, 0, 16),
			Text = member.Desc,
			TextSize = 9.5,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
		Components.iconButton(card, {
			Icon = "link",
			Size = 24,
			Position = UDim2.new(1, -36, 1, -34),
			IconSize = 11,
			Color = Palette.textMuted,
			ZIndex = 6,
			OnClick = function()
				copyText(member.Link, member.Name .. " link")
			end,
		})
		Components.iconButton(card, {
			Icon = "globe",
			Size = 24,
			Position = UDim2.new(1, -66, 1, -34),
			IconSize = 11,
			Color = Palette.textMuted,
			ZIndex = 6,
			OnClick = function()
				copyText("https://github.com/z-7z/RandomGuis", "Repository")
			end,
		})
	end

	local linksBar = Components.card(page, {
		Name = "Community",
		Position = UDim2.fromOffset(0, 410),
		Size = UDim2.fromOffset(916, 86),
		Radius = 14,
		Shadow = true,
	})
	textLabel(linksBar, {
		Position = UDim2.fromOffset(20, 16),
		Size = UDim2.new(1, -420, 0, 20),
		Text = "Community & source",
		TextSize = 13,
		TextColor3 = Palette.text,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 4,
	})
	textLabel(linksBar, {
		Position = UDim2.fromOffset(20, 36),
		Size = UDim2.new(1, -420, 0, 34),
		Text = "Arena Hub is an original interface. It is UI-only, has no game hooks and is distributed for educational use.",
		TextSize = 9.5,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.2,
		ZIndex = 4,
	})
	local links = {
		{ Text = "GitHub", Icon = "github", Url = "https://github.com/z-7z/RandomGuis", X = 574 },
		{ Text = "Discord", Icon = "discord", Url = "https://discord.gg/arenahub", X = 690 },
		{ Text = "YouTube", Icon = "youtube", Url = "https://youtube.com/@arenahub", X = 806 },
	}
	for _, link in ipairs(links) do
		Components.button(linksBar, {
			Text = link.Text,
			Icon = link.Icon,
			Width = 108,
			Height = 36,
			Position = UDim2.fromOffset(link.X, 25),
			TextSize = 10.5,
			IconSize = 13,
			OnClick = function()
				copyText(link.Url, link.Text .. " link")
			end,
		})
	end

	return page
end

--================================================================================
-- 09 · MOBILE LAYOUT (touch devices)
--================================================================================

-- Touch devices do not get a scaled-down desktop canvas: they get a dedicated
-- layout with a bottom tab bar, vertically scrolling pages and type that stays
-- readable at any resolution.

local IS_TOUCH_DEVICE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local Mobile = {
	metrics = {},
	lastViewport = nil,
	scrolls = {},
}

local function computeMobileMetrics()
	if not Camera then
		Camera = workspace.CurrentCamera
	end
	local viewport = Vector2.new(1280, 720)
	if Camera then
		viewport = Camera.ViewportSize
	end
	-- Use the short side as the design basis so phone orientation does not change
	-- the type scale; widths are expressed with scale-based UDim2 values instead.
	local basis = math.min(viewport.X, viewport.Y)
	local metrics = {
		viewport = viewport,
		basis = basis,
		margin = math.clamp(basis * 0.014, 4, 16),
		pad = math.clamp(basis * 0.04, 12, 40),
		gap = math.clamp(basis * 0.026, 8, 22),
		body = math.clamp(basis / 46, 12, 26),
		small = math.clamp(basis / 66, 10, 19),
		title = math.clamp(basis / 25, 20, 46),
		radius = math.clamp(basis * 0.022, 8, 22),
		header = math.clamp(basis * 0.105, 52, 104),
		nav = math.clamp(basis * 0.118, 56, 112),
		icon = math.clamp(basis * 0.042, 16, 38),
		touch = math.clamp(basis * 0.085, 42, 84),
		scale = math.clamp(basis / 780, 1, 1.6),
	}
	Mobile.metrics = metrics
	Mobile.lastViewport = viewport
	return metrics
end

local function mobilePage(name)
	local M = Mobile.metrics
	local page = newPage(name)
	local scroll = create("ScrollingFrame", {
		Name = "Scroll",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Palette.border,
		ScrollBarImageTransparency = 0.35,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ZIndex = 4,
		Parent = page,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, M.gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = scroll,
	})
	local contentWidth = math.min(M.viewport.X * 0.94, 720)
	local sideInset = math.max(M.pad, math.floor((M.viewport.X - contentWidth) / 2))
	padding(scroll, M.pad * 0.5, sideInset, M.pad, M.pad)
	Mobile.scrolls[name] = scroll
	return page, scroll
end

local function mobileHeading(scroll, order, title, subtitle)
	local M = Mobile.metrics
	local frame = create("Frame", {
		Name = "Heading",
		Size = UDim2.new(1, 0, 0, M.title * 1.35 + M.small * 1.8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Parent = scroll,
	})
	textLabel(frame, {
		Size = UDim2.new(1, 0, 0, M.title * 1.35),
		Text = title,
		TextSize = M.title,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 5,
	})
	textLabel(frame, {
		Position = UDim2.fromOffset(0, M.title * 1.3),
		Size = UDim2.new(1, 0, 0, M.small * 1.8),
		Text = subtitle,
		TextSize = M.small,
		TextColor3 = Palette.textMuted,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LineHeight = 1.15,
		ZIndex = 5,
	})
	return frame
end

local function mobileCard(scroll, order, height)
	local M = Mobile.metrics
	return Components.card(scroll, {
		Size = UDim2.new(1, 0, 0, height),
		Radius = M.radius,
		LayoutOrder = order,
		Shadow = false,
		ZIndex = 3,
	})
end

local function mobileDivider(card, y, cp)
	return create("Frame", {
		Position = UDim2.fromOffset(cp, y),
		Size = UDim2.new(1, -cp * 2, 0, 1),
		BackgroundColor3 = Palette.borderSoft,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = card,
	})
end

-- HOME -------------------------------------------------------------------------
local function buildMobileHome()
	local M = Mobile.metrics
	local page, scroll = mobilePage("Home")
	local cp = M.pad * 0.85
	local order = 0

	-- Welcome ------------------------------------------------------------------
	order = order + 1
	do
		local block = create("Frame", {
			Name = "Welcome",
			Size = UDim2.new(1, 0, 0, M.title * 2.1 + M.small * 5.4),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Parent = scroll,
		})
		textLabel(block, {
			Size = UDim2.new(1, 0, 0, M.title * 1.05),
			Text = "WELCOME TO",
			TextSize = M.title * 0.58,
			TextColor3 = Palette.text,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 5,
		})
		local title = textLabel(block, {
			Position = UDim2.fromOffset(0, M.title * 0.85),
			Size = UDim2.new(1, 0, 0, M.title * 1.3),
			Text = "ARENA HUB",
			TextSize = M.title,
			TextColor3 = Settings.accent,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 5,
		})
		local titleGradient = gradient(title, Settings.accent, mix(Settings.accent, Color3.fromRGB(120, 12, 20), 0.55), 90)
		onAccent(function(color)
			title.TextColor3 = color
			titleGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, lighter(color)),
				ColorSequenceKeypoint.new(0.55, color),
				ColorSequenceKeypoint.new(1, mix(color, Color3.fromRGB(110, 8, 16), 0.65)),
			})
		end)
		textLabel(block, {
			Position = UDim2.fromOffset(0, M.title * 2.0),
			Size = UDim2.new(1, 0, 0, M.small * 5.4),
			Text = "A polished, lightweight dashboard built with pure LuaU — no libraries, no bloat, just clean design.",
			TextSize = M.small * 1.12,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.25,
			ZIndex = 5,
		})
	end

	-- Social shortcuts ---------------------------------------------------------
	order = order + 1
	do
		local size = M.touch * 0.86
		local row = create("Frame", {
			Name = "Socials",
			Size = UDim2.new(1, 0, 0, size),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Parent = scroll,
		})
		for index, social in ipairs(SOCIAL_LINKS) do
			Components.socialButton(row, {
				Icon = social.Icon,
				Size = size,
				IconSize = M.icon * 0.85,
				Position = UDim2.fromOffset((index - 1) * (size + M.gap * 0.5), 0),
				ZIndex = 5,
				OnClick = function()
					copyText(social.Url, social.Label .. " link")
				end,
			})
		end
		local labelX = 3 * (size + M.gap * 0.5) + M.gap * 0.3
		textLabel(row, {
			Position = UDim2.fromOffset(labelX, 0),
			Size = UDim2.new(1, -labelX, 0, size * 0.5),
			Text = "FOLLOW FOR UPDATES",
			TextSize = math.max(M.small * 0.88, 10.2),
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 5,
		})
		textLabel(row, {
			Position = UDim2.fromOffset(labelX, size * 0.48),
			Size = UDim2.new(1, -labelX, 0, size * 0.52),
			Text = "120,000+ members",
			TextSize = M.small * 0.95,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 5,
		})
	end

	-- Hero panel ---------------------------------------------------------------
	order = order + 1
	do
		local heroHeight = math.max(M.touch * 3.0, M.small * 11)
		local hero = mobileCard(scroll, order, heroHeight)
		hero.Name = "Hero"
		hero.ClipsDescendants = true
		local heroGradient = gradient(hero, mix(Palette.surface, Settings.accent, 0.22), Palette.backgroundDeep, 55)
		onAccent(function(color)
			heroGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, mix(Palette.surface, color, 0.24)),
				ColorSequenceKeypoint.new(0.6, mix(Palette.background, color, 0.06)),
				ColorSequenceKeypoint.new(1, Palette.backgroundDeep),
			})
		end)

		local glow = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.82, 0, 0.5, M.small * 0.6),
			Size = UDim2.fromOffset(M.touch * 1.9, M.touch * 1.9),
			BackgroundColor3 = Settings.accent,
			BackgroundTransparency = 0.93,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = hero,
		})
		corner(glow, M.touch)
		onAccent(function(color)
			glow.BackgroundColor3 = color
		end)

		local ringSize = M.touch * 2.45
		local ring = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.82, 0, 0.5, M.small * 0.6),
			Size = UDim2.fromOffset(ringSize, ringSize),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = hero,
		})
		corner(ring, ringSize / 2)
		local ringStroke = stroke(ring, Settings.accent, 1, 0.84)
		onAccent(function(color)
			ringStroke.Color = color
		end)

		Components.pill(hero, {
			Text = "#1 FREE HUB",
			Position = UDim2.fromOffset(cp, cp * 0.6),
			Width = M.touch * 1.32,
			Height = M.small * 1.95,
			TextSize = math.max(M.small * 0.78, 9.8),
			Icon = "check",
			IconSize = M.small * 0.65,
			ZIndex = 6,
		})

		local artSize = math.min(M.touch * 1.7, heroHeight - cp * 2)
		Components.icon(hero, {
			Icon = "gamepad",
			Size = UDim2.fromOffset(artSize, artSize),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, -cp - artSize, 0.5, M.small * 0.6),
			Color = Color3.new(1, 1, 1),
			Transparency = 0.05,
			ZIndex = 6,
		})

		local headlineSize = M.title * 0.92
		local headlineY = cp * 0.6 + M.small * 1.95 + M.gap * 0.5
		local headline = textLabel(hero, {
			Position = UDim2.fromOffset(cp, headlineY),
			Size = UDim2.new(1, -(cp * 2 + artSize), 0, headlineSize * 1.15),
			Text = "ARENA",
			TextSize = headlineSize,
			TextColor3 = Palette.text,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 6,
		})
		gradient(headline, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 205, 208), 90)

		local infoY = headlineY + headlineSize * 1.05
		textLabel(hero, {
			Position = UDim2.fromOffset(cp, infoY),
			Size = UDim2.new(1, -cp * 2, 0, M.body * 1.3),
			Text = "UPDATE  V4.1",
			TextSize = M.body * 0.78,
			TextColor3 = Color3.new(1, 1, 1),
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 6,
		})
		local fast = textLabel(hero, {
			Position = UDim2.fromOffset(cp, infoY + M.body * 1.15),
			Size = UDim2.new(1, -cp * 2, 0, M.body * 1.3),
			Text = "X10 FASTER",
			TextSize = M.body * 0.95,
			TextColor3 = Settings.accent,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 6,
		})
		onAccent(function(color)
			fast.TextColor3 = color
		end)

		textLabel(hero, {
			Position = UDim2.fromOffset(cp, heroHeight - cp * 0.9 - M.small * 1.2),
			Size = UDim2.new(1, -(cp * 2 + artSize + M.gap * 0.4), 0, M.small * 1.2),
			Text = "120K+ PLAYERS  ·  PURE LUAU",
			TextSize = math.max(M.small * 0.78, 9.8),
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
	end

	-- Primary action -----------------------------------------------------------
	order = order + 1
	Components.button(scroll, {
		Text = "Explore Config",
		Icon = "config",
		Variant = "solid",
		Size = UDim2.new(1, 0, 0, M.touch),
		LayoutOrder = order,
		TextSize = M.body * 0.85,
		IconSize = M.icon * 0.7,
		OnClick = function()
			if Nav.show then
				Nav.show("Config")
			end
		end,
	})

	-- Feature cards ------------------------------------------------------------
	local cards = {
		{ Title = "CONFIG", Desc = "Configure your experience.", Icon = "config", Page = "Config", Meta = "PROFILES" },
		{ Title = "MISC", Desc = "Additional utilities.", Icon = "misc", Page = "Misc", Meta = "TOOLS" },
		{ Title = "SETTINGS", Desc = "Customize your interface.", Icon = "settings", Page = "Settings", Meta = "APPEARANCE" },
	}
	for _, info in ipairs(cards) do
		order = order + 1
		local height = M.touch * 1.62
		local card = create("TextButton", {
			Name = info.Title .. "Card",
			Size = UDim2.new(1, 0, 0, height),
			LayoutOrder = order,
			BackgroundColor3 = Palette.surface,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
			Parent = scroll,
		})
		corner(card, M.radius)
		local cardStroke = stroke(card, Settings.accent, 1, 0.55)
		gradient(card, Palette.surfaceRaised, Palette.surface, 90)
		onAccent(function(color)
			cardStroke.Color = color
		end)

		local chipSize = M.touch * 0.8
		Components.iconChip(card, {
			Icon = info.Icon,
			Size = chipSize,
			Position = UDim2.fromOffset(cp, (height - chipSize) / 2),
			ZIndex = 5,
		})
		local textX = cp + chipSize + M.gap * 0.55
		textLabel(card, {
			Position = UDim2.fromOffset(textX, height * 0.22),
			Size = UDim2.new(1, -(textX + cp), 0, M.body * 1.35),
			Text = info.Title,
			TextSize = M.body * 1.05,
			TextColor3 = Palette.text,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(textX, height * 0.49),
			Size = UDim2.new(1, -(textX + cp + M.icon), 0, M.small * 2.3),
			Text = info.Desc,
			TextSize = M.small,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			ZIndex = 5,
		})
		Components.icon(card, {
			Icon = "arrowRight",
			Size = UDim2.fromOffset(M.icon * 0.65, M.icon * 0.65),
			Position = UDim2.new(1, -cp - M.icon * 0.65, 1, -cp * 0.6 - M.icon * 0.65),
			Color = Palette.textMuted,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.new(1, -cp - M.icon * 0.65 - M.small * 4.6, 1, -cp * 0.6 - M.icon * 0.65),
			Size = UDim2.fromOffset(M.small * 4.2, M.icon * 0.65),
			Text = info.Meta,
			TextSize = math.max(M.small * 0.78, 9.8),
			TextColor3 = Palette.textDim,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 5,
		})
		card.Activated:Connect(function()
			if Nav.show then
				Nav.show(info.Page)
			end
		end)
	end

	-- Tips ---------------------------------------------------------------------
	order = order + 1
	do
		local rowHeight = M.small * 2.3
		local tipsHeight = cp * 2 + rowHeight * 3
		local card = mobileCard(scroll, order, tipsHeight)
		local tips = {
			{ Icon = "rows", Text = "Tap and drag the list to scroll" },
			{ Icon = "keyboard", Text = "Use the bar below to switch pages" },
			{ Icon = "shield", Text = "UI-only build · no game modifications" },
		}
		for index, tip in ipairs(tips) do
			local y = cp + (index - 1) * rowHeight
			Components.icon(card, {
				Icon = tip.Icon,
				Size = UDim2.fromOffset(M.icon * 0.72, M.icon * 0.72),
				Position = UDim2.fromOffset(cp, y + rowHeight / 2 - M.icon * 0.36),
				Color = index == 3 and Palette.success or Palette.textMuted,
				ZIndex = 5,
			})
			textLabel(card, {
				Position = UDim2.fromOffset(cp + M.icon, y),
				Size = UDim2.new(1, -(cp * 2 + M.icon), 0, rowHeight),
				Text = tip.Text,
				TextSize = M.small,
				TextColor3 = Palette.textMuted,
				FontFace = Faces.body,
				Font = Enum.Font.Gotham,
				ZIndex = 5,
			})
		end
	end

	return page
end

-- CONFIG -----------------------------------------------------------------------
local function buildMobileConfig()
	local M = Mobile.metrics
	local page, scroll = mobilePage("Config")
	local cp = M.pad * 0.85
	local toggleHeight = M.touch * 0.95
	local fieldHeight = M.touch * 0.9
	local order = 0

	order = order + 1
	mobileHeading(scroll, order, "Configuration", "Save, load and organise your interface presets.")

	-- Profile card -------------------------------------------------------------
	order = order + 1
	do
		local cardHeight = cp * 2 + M.small * 2 + M.gap * 0.3 + fieldHeight + M.gap * 0.5 + toggleHeight * 2 + M.gap * 0.3 + M.touch * 2 + M.gap * 0.6
		local card = mobileCard(scroll, order, cardHeight)
		local y = cp
		Components.sectionLabel(card, {
			Text = "ACTIVE PROFILE",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 2
		local _, profileField = Components.field(card, {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, fieldHeight),
			Text = Settings.profile,
			Placeholder = "Profile name",
			Icon = "folder",
			IconSize = M.icon * 0.75,
			TextSize = M.body * 0.9,
			ZIndex = 5,
			OnSubmit = function(text)
				local clean = text:gsub("^%s+", ""):gsub("%s+$", "")
				if #clean > 0 then
					Settings.profile = clean
					persist()
				end
			end,
		})
		y = y + fieldHeight + M.gap * 0.5

		local autoSaveControl = Components.toggle(create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, toggleHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = card,
		}), {
			Text = "Auto-save changes",
			Value = Settings.autoSave,
			Size = UDim2.new(1, 0, 0, toggleHeight),
			Scale = M.scale,
			TextSize = M.body * 0.85,
			ZIndex = 5,
			OnChange = function(value)
				Settings.autoSave = value
				persist()
			end,
		})
		Controls.autoSave = autoSaveControl
		y = y + toggleHeight

		local loadControl = Components.toggle(create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, toggleHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = card,
		}), {
			Text = "Restore settings on launch",
			Value = Settings.loadOnLaunch,
			Size = UDim2.new(1, 0, 0, toggleHeight),
			Scale = M.scale,
			TextSize = M.body * 0.85,
			ZIndex = 5,
			OnChange = function(value)
				Settings.loadOnLaunch = value
				persist()
			end,
		})
		Controls.loadOnLaunch = loadControl
		y = y + toggleHeight + M.gap * 0.3

		Components.button(card, {
			Text = "Save profile",
			Icon = "save",
			Variant = "solid",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				if Storage.saveProfile(profileField.Text) then
					profileField.Text = Settings.profile
					persist()
					Components.notify({
						Title = "Profile saved",
						Message = "\"" .. Settings.profile .. "\" is ready.",
						Kind = "success",
					})
					if Mobile.refreshSaved then
						Mobile.refreshSaved()
					end
				else
					Components.notify({
						Title = "Cannot save profile",
						Message = "Enter a profile name first.",
						Kind = "warning",
					})
				end
			end,
		})
		y = y + M.touch + M.gap * 0.3

		Components.button(card, {
			Text = "Delete profile",
			Icon = "trash",
			Variant = "danger",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				if Storage.profiles[Settings.profile] then
					Storage.deleteProfile(Settings.profile)
					persist()
					if Mobile.refreshSaved then
						Mobile.refreshSaved()
					end
					Components.notify({
						Title = "Preset deleted",
						Message = "\"" .. Settings.profile .. "\" was removed.",
						Kind = "warning",
					})
				else
					Components.notify({
						Title = "Nothing to delete",
						Message = "Save a profile first.",
						Kind = "warning",
					})
				end
			end,
		})
	end

	-- Saved list ---------------------------------------------------------------
	local savedOrder = order + 1
	order = savedOrder

	Mobile.refreshSaved = function()
		if Mobile.savedCard and Mobile.savedCard.Parent then
			Mobile.savedCard:Destroy()
		end
		local names = Storage.profileNames()
		local rowHeight = M.touch * 1.3
		local emptyHeight = M.touch * 2.4
		local listHeight = #names > 0 and (#names * rowHeight + (#names - 1) * M.gap * 0.5) or emptyHeight
		local cardHeight = cp * 2 + M.small * 2.2 + M.gap * 0.4 + listHeight
		local card = mobileCard(scroll, savedOrder, cardHeight)
		card.Name = "SavedList"
		Mobile.savedCard = card

		textLabel(card, {
			Position = UDim2.fromOffset(cp, cp),
			Size = UDim2.new(1, -cp * 2 - M.small * 5, 0, M.small * 2),
			Text = "Saved configurations",
			TextSize = M.body * 0.9,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.new(1, -cp - M.small * 5, 0, cp),
			Size = UDim2.fromOffset(M.small * 5, M.small * 2),
			Text = #names .. " SAVED",
			TextSize = math.max(M.small * 0.78, 9.8),
			TextColor3 = Palette.textDim,
			FontFace = Faces.mono,
			Font = Enum.Font.Code,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 5,
		})

		local startY = cp + M.small * 2.2 + M.gap * 0.4
		if #names == 0 then
			Components.iconChip(card, {
				Icon = "folder",
				Size = M.touch * 0.8,
				Position = UDim2.new(0.5, 0, 0, startY),
				AnchorPoint = Vector2.new(0.5, 0),
				Transparency = 0.9,
				ZIndex = 5,
			})
			textLabel(card, {
				Position = UDim2.fromOffset(cp, startY + M.touch * 0.95),
				Size = UDim2.new(1, -cp * 2, 0, M.body * 1.4),
				Text = "No presets yet",
				TextSize = M.body * 0.85,
				TextColor3 = Palette.text,
				FontFace = Faces.bodyBold,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 5,
			})
			textLabel(card, {
				Position = UDim2.fromOffset(cp, startY + M.touch * 0.95 + M.body * 1.5),
				Size = UDim2.new(1, -cp * 2, 0, M.small * 2),
				Text = "Save your current setup above to create one.",
				TextSize = M.small,
				TextColor3 = Palette.textMuted,
				FontFace = Faces.body,
				Font = Enum.Font.Gotham,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = true,
				ZIndex = 5,
			})
			return
		end

		for index, name in ipairs(names) do
			local profile = Storage.profiles[name]
			local y = startY + (index - 1) * (rowHeight + M.gap * 0.5)
			local row = create("TextButton", {
				Name = "Profile_" .. name,
				Position = UDim2.fromOffset(cp, y),
				Size = UDim2.new(1, -cp * 2, 0, rowHeight),
				BackgroundColor3 = Palette.surfaceRaised,
				BackgroundTransparency = 0.35,
				AutoButtonColor = false,
				Text = "",
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = card,
			})
			corner(row, M.radius * 0.6)
			local rowStroke = stroke(row, Palette.border, 1, 0.3)

			local chipSize = M.touch * 0.62
			Components.iconChip(row, {
				Icon = name == Settings.profile and "check" or "save",
				Size = chipSize,
				Position = UDim2.fromOffset(M.gap * 0.5, (rowHeight - chipSize) / 2),
				Transparency = 0.9,
				ZIndex = 6,
			})
			textLabel(row, {
				Position = UDim2.fromOffset(M.gap * 0.5 + chipSize + M.gap * 0.4, rowHeight * 0.16),
				Size = UDim2.new(1, -(chipSize + M.touch * 1.8), 0, M.body * 1.3),
				Text = name,
				TextSize = M.body * 0.8,
				TextColor3 = Palette.text,
				FontFace = Faces.bodyBold,
				Font = Enum.Font.GothamBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 6,
			})
			textLabel(row, {
				Position = UDim2.fromOffset(M.gap * 0.5 + chipSize + M.gap * 0.4, rowHeight * 0.54),
				Size = UDim2.new(1, -(chipSize + M.touch * 1.8), 0, M.small * 1.4),
				Text = "Saved " .. (profile.savedAt or "earlier"),
				TextSize = math.max(M.small * 0.88, 10.2),
				TextColor3 = Palette.textDim,
				FontFace = Faces.mono,
				Font = Enum.Font.Code,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 6,
			})
			Components.iconButton(row, {
				Icon = "trash",
				Size = M.touch * 0.62,
				IconSize = M.icon * 0.6,
				Position = UDim2.new(1, -M.touch * 0.72, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				Color = Palette.textDim,
				ZIndex = 6,
				OnClick = function()
					Storage.deleteProfile(name)
					persist()
					if Mobile.refreshSaved then
						Mobile.refreshSaved()
					end
					Components.notify({
						Title = "Preset deleted",
						Message = "\"" .. name .. "\" was removed.",
						Kind = "warning",
					})
				end,
			})
			Components.iconButton(row, {
				Icon = "arrowRight",
				Size = M.touch * 0.62,
				IconSize = M.icon * 0.6,
				Position = UDim2.new(1, -M.touch * 1.45, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				Color = Palette.textMuted,
				ZIndex = 6,
				OnClick = function()
					if Storage.loadProfile(name) then
						if App.syncSettings then
							App.syncSettings()
						end
						persist()
						Components.notify({
							Title = "Preset loaded",
							Message = "\"" .. name .. "\" is now active.",
							Kind = "success",
						})
						if Mobile.refreshSaved then
							Mobile.refreshSaved()
						end
					end
				end,
			})
			row.Activated:Connect(function()
				if Storage.loadProfile(name) then
					if App.syncSettings then
						App.syncSettings()
					end
					persist()
					Components.notify({
						Title = "Preset loaded",
						Message = "\"" .. name .. "\" is now active.",
						Kind = "success",
					})
					if Mobile.refreshSaved then
						Mobile.refreshSaved()
					end
				end
			end)
			rowStroke.Transparency = 0.3
		end
	end
	Mobile.refreshSaved()

	-- Storage ------------------------------------------------------------------
	order = order + 1
	do
		local pathHeight = M.touch * 0.72
		local cardHeight = cp * 2 + M.small * 2 + M.gap * 0.4 + pathHeight + M.gap * 0.35 + M.small * 1.5 + M.gap * 0.4 + M.touch * 2 + M.gap * 0.4 + M.small * 4.4
		local card = mobileCard(scroll, order, cardHeight)
		local y = cp
		Components.sectionLabel(card, {
			Text = "STORAGE",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 2
		local pathBox = create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, pathHeight),
			BackgroundColor3 = Palette.backgroundDeep,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = card,
		})
		corner(pathBox, M.radius * 0.5)
		stroke(pathBox, Palette.border, 1, 0.2)
		Components.icon(pathBox, {
			Icon = "folder",
			Size = UDim2.fromOffset(M.icon * 0.6, M.icon * 0.6),
			Position = UDim2.new(0, M.gap * 0.5, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Color = Palette.textDim,
			ZIndex = 6,
		})
		textLabel(pathBox, {
			Position = UDim2.fromOffset(M.gap * 0.5 + M.icon * 0.7, 0),
			Size = UDim2.new(1, -(M.gap + M.icon), 1, 0),
			Text = Storage.file,
			TextSize = M.small * 0.85,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.mono,
			Font = Enum.Font.Code,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
		y = y + pathHeight + M.gap * 0.35

		textLabel(card, {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, M.small * 1.5),
			Text = Storage.available and "File access detected · presets persist" or "No file access · session only",
			TextSize = M.small * 0.85,
			TextColor3 = Storage.available and Palette.success or Palette.warning,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
		y = y + M.small * 1.5 + M.gap * 0.4

		Components.button(card, {
			Text = "Copy path",
			Icon = "clipboard",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				copyText(Storage.file, "Settings path")
			end,
		})
		y = y + M.touch + M.gap * 0.4

		Components.button(card, {
			Text = "Clear presets",
			Icon = "refresh",
			Variant = "danger",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				if next(Storage.profiles) == nil then
					Components.notify({
						Title = "No presets",
						Message = "There is nothing to clear yet.",
						Kind = "info",
					})
					return
				end
				Components.confirm({
					Title = "Clear all presets?",
					Message = "Every saved configuration will be removed.",
					Icon = "trash",
					ConfirmText = "Clear all",
					OnConfirm = function()
						Storage.profiles = {}
						persist()
						if Mobile.refreshSaved then
							Mobile.refreshSaved()
						end
						Components.notify({
							Title = "Presets cleared",
							Message = "All saved configurations were removed.",
							Kind = "success",
						})
					end,
				})
			end,
		})
		y = y + M.touch + M.gap * 0.4

		textLabel(card, {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, M.small * 4.4),
			Text = "Presets capture the accent colour, motion, shadows and interface toggles. They never touch gameplay settings.",
			TextSize = M.small * 0.9,
			TextColor3 = Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.2,
			ZIndex = 5,
		})
	end

	return page
end

-- MISC -------------------------------------------------------------------------
local function buildMobileMisc()
	local M = Mobile.metrics
	local page, scroll = mobilePage("Misc")
	local cp = M.pad * 0.85
	local order = 0

	order = order + 1
	mobileHeading(scroll, order, "Misc", "Clipboard helpers and small conveniences.")

	local function actionTile(props)
		order = order + 1
		local height = M.touch * 1.6
		local tile = create("TextButton", {
			Name = props.Name or "Tile",
			Size = UDim2.new(1, 0, 0, height),
			LayoutOrder = order,
			BackgroundColor3 = Palette.surface,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
			Parent = scroll,
		})
		corner(tile, M.radius)
		stroke(tile, Palette.border, 1, 0.15)
		gradient(tile, Palette.surfaceRaised, Palette.surface, 90)
		local chipSize = M.touch * 0.78
		Components.iconChip(tile, {
			Icon = props.Icon,
			Size = chipSize,
			Position = UDim2.fromOffset(cp, (height - chipSize) / 2),
			ZIndex = 5,
		})
		local textX = cp + chipSize + M.gap * 0.55
		textLabel(tile, {
			Position = UDim2.fromOffset(textX, height * 0.2),
			Size = UDim2.new(1, -(textX + cp), 0, M.body * 1.35),
			Text = props.Title,
			TextSize = M.body * 0.95,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(tile, {
			Position = UDim2.fromOffset(textX, height * 0.47),
			Size = UDim2.new(1, -(textX + cp), 0, M.small * 2.4),
			Text = props.Desc,
			TextSize = M.small,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			ZIndex = 5,
		})
		Components.pill(tile, {
			Text = props.Action or "COPY",
			Position = UDim2.new(1, -cp - M.touch * 1.1, 1, -cp * 0.5 - M.small * 1.9),
			Width = M.touch * 1.1,
			Height = M.small * 1.9,
			TextSize = math.max(M.small * 0.78, 9.8),
			ZIndex = 6,
		})
		tile.Activated:Connect(function()
			task.spawn(props.OnClick)
		end)
		return tile
	end

	local jobId = "local-session"
	pcall(function()
		if type(game.JobId) == "string" and #game.JobId > 0 then
			jobId = game.JobId
		end
	end)

	actionTile({
		Name = "JobTile",
		Icon = "clipboard",
		Title = "Copy Job ID",
		Desc = "Grab the current server identifier.",
		Action = "COPY",
		OnClick = function()
			copyText(jobId, "Job ID")
		end,
	})
	actionTile({
		Name = "DiscordTile",
		Icon = "discord",
		Title = "Discord invite",
		Desc = "Join the community for releases and support.",
		Action = "COPY",
		OnClick = function()
			copyText("https://discord.gg/arenahub", "Discord invite")
		end,
	})
	actionTile({
		Name = "LoaderTile",
		Icon = "terminal",
		Title = "Copy loader",
		Desc = "Copy the one-line loader for later.",
		Action = "COPY",
		OnClick = function()
			copyText(
				"loadstring(game:HttpGet(\"https://raw.githubusercontent.com/z-7z/RandomGuis/main/HohoHub/src/ArenaHub.lua\"))()",
				"Loader"
			)
		end,
	})
	actionTile({
		Name = "NotifyTile",
		Icon = "bell",
		Title = "Test notification",
		Desc = "Preview the toast style used everywhere.",
		Action = "TEST",
		OnClick = function()
			Components.notify({
				Title = "Notifications are working",
				Message = "This is how Arena Hub talks to you.",
				Kind = "success",
			})
		end,
	})

	order = order + 1
	do
		local rowHeight = M.small * 2.4
		local cardHeight = cp * 2 + M.body * 1.4 + M.small * 1.6 + M.gap * 0.4 + rowHeight * 3 + M.gap * 0.4
		local card = mobileCard(scroll, order, cardHeight)
		textLabel(card, {
			Position = UDim2.fromOffset(cp, cp),
			Size = UDim2.new(1, -cp * 2, 0, M.body * 1.4),
			Text = "Keybinds & gestures",
			TextSize = M.body,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(cp, cp + M.body * 1.35),
			Size = UDim2.new(1, -cp * 2, 0, M.small * 1.6),
			Text = "Touch, drag and tap — no keyboard needed.",
			TextSize = M.small,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
		local bindings = {
			{ Key = "Tap", Label = "Open pages and cards" },
			{ Key = "Drag", Label = "Scroll the current page" },
			{ Key = "RightShift", Label = "Show / hide (with keyboard)" },
		}
		local startY = cp + M.body * 1.35 + M.small * 1.6 + M.gap * 0.4
		for index, binding in ipairs(bindings) do
			local y = startY + (index - 1) * rowHeight
			Components.kbd(card, {
				Text = binding.Key,
				Width = M.touch * (binding.Key == "RightShift" and 1.75 or 1.2),
				Height = M.small * 2.2,
				TextSize = math.max(M.small * 0.88, 10.2),
				Position = UDim2.fromOffset(cp, y + rowHeight / 2 - M.small * 1.1),
				ZIndex = 5,
			})
			textLabel(card, {
				Position = UDim2.fromOffset(cp + M.touch * (binding.Key == "RightShift" and 2.05 or 1.5), y),
				Size = UDim2.new(1, -(cp * 2 + M.touch * (binding.Key == "RightShift" and 2.05 or 1.5)), 0, rowHeight),
				Text = binding.Label,
				TextSize = M.small * 0.95,
				TextColor3 = Palette.textMuted,
				FontFace = Faces.body,
				Font = Enum.Font.Gotham,
				ZIndex = 5,
			})
		end
	end

	return page
end

-- SETTINGS ---------------------------------------------------------------------
local function buildMobileSettings()
	local M = Mobile.metrics
	local page, scroll = mobilePage("Settings")
	local cp = M.pad * 0.85
	local toggleHeight = M.touch * 0.95
	local order = 0

	order = order + 1
	mobileHeading(scroll, order, "Settings", "Tune the accent, motion and interface to your taste.")

	-- Appearance ---------------------------------------------------------------
	order = order + 1
	do
		local availableWidth = M.viewport.X - M.margin * 2 - M.pad * 2 - cp * 2
		local swatchSize = math.clamp((availableWidth - M.gap * 2) / 6, M.touch * 0.45, M.touch * 0.7)
		local sliderHeight = math.max(M.touch * 0.95, M.small * 4.6)
		local resetHeight = M.touch
		local noteHeight = M.small * 4.6
		local cardHeight = cp * 2 + M.small * 2 + M.gap * 0.3 + swatchSize + M.gap * 0.8 + sliderHeight * 0.72 + M.gap * 0.5 + M.small * 3.6 + toggleHeight * 2 + M.gap * 0.3 + resetHeight + M.gap * 0.4 + noteHeight
		local card = mobileCard(scroll, order, cardHeight)
		local y = cp

		Components.sectionLabel(card, {
			Text = "ACCENT COLOR",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 2 + M.gap * 0.3

		local swatches = {
			{ Name = "Crimson", Color = Color3.fromRGB(255, 32, 45) },
			{ Name = "Rose", Color = Color3.fromRGB(255, 77, 109) },
			{ Name = "Violet", Color = Color3.fromRGB(168, 85, 247) },
			{ Name = "Ocean", Color = Color3.fromRGB(56, 189, 248) },
			{ Name = "Emerald", Color = Color3.fromRGB(52, 211, 153) },
			{ Name = "Amber", Color = Color3.fromRGB(251, 191, 36) },
		}
		local swatchControls = {}
		local spacing = math.min((availableWidth - swatchSize * 6) / 5, M.gap * 1.4)
		spacing = math.max(spacing, M.gap * 0.3)
		local rowWidth = swatchSize * 6 + spacing * 5
		local swatchStart = cp + math.max(0, (availableWidth - rowWidth) / 2)

		local function sameColor(a, b)
			return math.abs(a.R - b.R) < 0.02 and math.abs(a.G - b.G) < 0.02 and math.abs(a.B - b.B) < 0.02
		end

		for index, swatch in ipairs(swatches) do
			local button = create("TextButton", {
				Name = swatch.Name .. "Swatch",
				Position = UDim2.fromOffset(swatchStart + (index - 1) * (swatchSize + spacing), y),
				Size = UDim2.fromOffset(swatchSize, swatchSize),
				BackgroundColor3 = swatch.Color,
				AutoButtonColor = false,
				Text = "",
				BorderSizePixel = 0,
				ZIndex = 5,
				Parent = card,
			})
			corner(button, swatchSize * 0.3)
			local ring = stroke(button, Color3.new(1, 1, 1), 2, 1)
			local check = Components.icon(button, {
				Icon = "check",
				Size = UDim2.fromOffset(swatchSize * 0.45, swatchSize * 0.45),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Color = Color3.new(1, 1, 1),
				ZIndex = 6,
			})
			check.ImageTransparency = 1
			table.insert(swatchControls, { color = swatch.Color, ring = ring, check = check })
			button.Activated:Connect(function()
				applyAccent(swatch.Color)
			end)
		end
		local function refreshSwatches(color)
			for _, entry in ipairs(swatchControls) do
				local selected = sameColor(entry.color, color)
				entry.ring.Transparency = selected and 0 or 1
				entry.check.ImageTransparency = selected and 0 or 1
			end
		end
		onAccent(refreshSwatches)
		y = y + swatchSize + M.gap * 0.8

		-- Phones do not expose a UI-scale slider: typography and spacing are
		-- derived from the viewport, so the layout is already adaptive.
		local scaleRow = create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, sliderHeight * 0.72),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = card,
		})
		textLabel(scaleRow, {
			Size = UDim2.new(0.55, 0, 1, 0),
			Text = "UI scale",
			TextSize = M.body * 0.9,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(scaleRow, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.new(0.45, 0, 1, 0),
			Text = "ADAPTIVE",
			TextSize = M.small,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.mono,
			Font = Enum.Font.Code,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 5,
		})
		y = y + sliderHeight * 0.72 + M.gap * 0.5

		mobileDivider(card, y, cp)
		y = y + M.small * 1.8
		Components.sectionLabel(card, {
			Text = "MOTION & DEPTH",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 1.8

		local animationControl = Components.toggle(create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, toggleHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = card,
		}), {
			Text = "Interface animations",
			Value = Settings.animations,
			Size = UDim2.new(1, 0, 0, toggleHeight),
			Scale = M.scale,
			TextSize = M.body * 0.85,
			OnChange = function(value)
				Settings.animations = value
				persist()
			end,
		})
		Controls.animations = animationControl
		y = y + toggleHeight

		local shadowControl = Components.toggle(create("Frame", {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, toggleHeight),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = card,
		}), {
			Text = "Drop shadows",
			Value = Settings.shadows,
			Size = UDim2.new(1, 0, 0, toggleHeight),
			Scale = M.scale,
			TextSize = M.body * 0.85,
			OnChange = function(value)
				Settings.shadows = value
				applyShadows()
				persist()
			end,
		})
		Controls.shadows = shadowControl
		y = y + toggleHeight + M.gap * 0.3

		Components.button(card, {
			Text = "Reset appearance",
			Icon = "refresh",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				Settings.animations = true
				Settings.shadows = true
				Settings.uiScale = 1
				applyAccent(DEFAULT_SETTINGS.accent)
				applyShadows()
				if App.applyScale then
					App.applyScale(true)
				end
				if App.syncSettings then
					App.syncSettings()
				end
				persist()
				Components.notify({
					Title = "Appearance reset",
					Message = "Accent, scale and motion are back to default.",
					Kind = "success",
				})
			end,
		})
		y = y + M.touch + M.gap * 0.4

		textLabel(card, {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, noteHeight),
			Text = "Changes apply instantly and are saved to your settings file when auto-save is on.",
			TextSize = M.small * 0.9,
			TextColor3 = Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.2,
			ZIndex = 5,
		})
	end

	-- Workspace ----------------------------------------------------------------
	order = order + 1
	do
		local noteHeight = M.small * 3.4
		local systemRow = M.small * 1.8
		local cardHeight = cp * 2 + M.small * 2 + M.gap * 0.3 + toggleHeight * 4 + M.gap * 0.5 + M.small * 3.6 + systemRow * 3 + M.gap * 0.5 + M.touch * 2 + M.gap * 0.8 + noteHeight
		local card = mobileCard(scroll, order, cardHeight)
		local y = cp

		Components.sectionLabel(card, {
			Text = "WORKSPACE",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 2 + M.gap * 0.3

		local function settingToggle(key, title, onChange)
			local control = Components.toggle(create("Frame", {
				Position = UDim2.fromOffset(cp, y),
				Size = UDim2.new(1, -cp * 2, 0, toggleHeight),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Parent = card,
			}), {
				Text = title,
				Value = Settings[key],
				Size = UDim2.new(1, 0, 0, toggleHeight),
				Scale = M.scale,
				TextSize = M.body * 0.85,
				OnChange = onChange,
			})
			Controls[key] = control
			y = y + toggleHeight
			return control
		end

		settingToggle("statusBar", "Status bar", function(value)
			Settings.statusBar = value
			if App.statusBar then
				App.statusBar.Visible = value
			end
			persist()
		end)
		settingToggle("fps", "FPS counter", function(value)
			Settings.fps = value
			if App.fpsLabel then
				App.fpsLabel.Visible = value
			end
			persist()
		end)
		settingToggle("watermark", "Watermark", function(value)
			Settings.watermark = value
			if App.watermark then
				App.watermark.Visible = value
			end
			persist()
		end)
		settingToggle("notifications", "Notifications", function(value)
			Settings.notifications = value
			persist()
		end)

		y = y + M.gap * 0.5
		mobileDivider(card, y, cp)
		y = y + M.small * 1.8
		Components.sectionLabel(card, {
			Text = "SYSTEM",
			Position = UDim2.fromOffset(cp, y),
			TextSize = math.max(M.small * 0.88, 10.2),
			ZIndex = 5,
		})
		y = y + M.small * 1.8

		local systemRows = {
			{ Label = "Build", Value = "4.1.0 · mobile" },
			{ Label = "Renderer", Value = "Roblox LuaU" },
			{ Label = "Storage", Value = Storage.available and "file API" or "memory only" },
		}
		for _, row in ipairs(systemRows) do
			textLabel(card, {
				Position = UDim2.fromOffset(cp, y),
				Size = UDim2.new(0.5, 0, 0, systemRow),
				Text = row.Label,
				TextSize = M.small * 0.85,
				TextColor3 = Palette.textDim,
				FontFace = Faces.body,
				Font = Enum.Font.Gotham,
				ZIndex = 5,
			})
			textLabel(card, {
				Position = UDim2.new(0.5, 0, 0, y),
				Size = UDim2.new(0.5, -cp, 0, systemRow),
				Text = row.Value,
				TextSize = M.small * 0.85,
				TextColor3 = Palette.textMuted,
				FontFace = Faces.mono,
				Font = Enum.Font.Code,
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 5,
			})
			y = y + systemRow
		end

		y = y + M.gap * 0.5
		Components.button(card, {
			Text = "Close interface",
			Icon = "close",
			Variant = "danger",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = requestClose,
		})
		y = y + M.touch + M.gap * 0.4

		Components.button(card, {
			Text = "Reset everything",
			Icon = "refresh",
			Size = UDim2.new(1, -cp * 2, 0, M.touch),
			Position = UDim2.fromOffset(cp, y),
			TextSize = M.body * 0.8,
			IconSize = M.icon * 0.7,
			OnClick = function()
				Components.confirm({
					Title = "Reset all settings?",
					Message = "Accent, scale, motion and interface toggles return to default.",
					Icon = "refresh",
					ConfirmText = "Reset",
					OnConfirm = function()
						for key, value in pairs(DEFAULT_SETTINGS) do
							Settings[key] = value
						end
						applyAccent(DEFAULT_SETTINGS.accent)
						applyShadows()
						if App.applyScale then
							App.applyScale(true)
						end
						if App.syncSettings then
							App.syncSettings()
						end
						persist()
						Components.notify({
							Title = "Settings reset",
							Message = "Every preference is back to its factory value.",
							Kind = "success",
						})
					end,
				})
			end,
		})
		y = y + M.touch + M.gap * 0.4

		textLabel(card, {
			Position = UDim2.fromOffset(cp, y),
			Size = UDim2.new(1, -cp * 2, 0, noteHeight),
			Text = "On touch devices the interface adapts to your screen and every page scrolls vertically.",
			TextSize = M.small * 0.9,
			TextColor3 = Palette.textDim,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.2,
			ZIndex = 5,
		})
	end

	return page
end

-- CREDITS ----------------------------------------------------------------------
local function buildMobileCredits()
	local M = Mobile.metrics
	local page, scroll = mobilePage("Credits")
	local cp = M.pad * 0.85
	local order = 0

	order = order + 1
	mobileHeading(scroll, order, "Credits", "The people, the stack and the policies behind Arena Hub.")

	-- Hero ---------------------------------------------------------------------
	order = order + 1
	do
		local cardHeight = M.touch * 2.5
		local card = mobileCard(scroll, order, cardHeight)
		card.Name = "CreditsHero"
		card.ClipsDescendants = true
		local heroGradient = gradient(card, mix(Palette.surface, Settings.accent, 0.2), Palette.backgroundDeep, 40)
		onAccent(function(color)
			heroGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, mix(Palette.surface, color, 0.22)),
				ColorSequenceKeypoint.new(1, Palette.backgroundDeep),
			})
		end)

		local chipSize = M.touch * 0.85
		Components.iconChip(card, {
			Icon = "logo",
			Size = chipSize,
			Position = UDim2.fromOffset(cp, cp),
			Transparency = 0.82,
			IconColor = "white",
			ZIndex = 5,
		})
		local textX = cp + chipSize + M.gap * 0.55
		textLabel(card, {
			Position = UDim2.fromOffset(textX, cp),
			Size = UDim2.new(1, -(textX + cp), 0, M.body * 1.5),
			Text = "ARENA HUB",
			TextSize = M.body * 1.15,
			TextColor3 = Palette.text,
			FontFace = Faces.title,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(textX, cp + M.body * 1.45),
			Size = UDim2.new(1, -(textX + cp), 0, M.small * 2),
			Text = "Premium LuaU dashboard · v4.1.0",
			TextSize = M.small,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
		local chips = { { Text = "5 PAGES" }, { Text = "0 LIBRARIES" }, { Text = "UI ONLY" } }
		local chipX = cp
		for _, chip in ipairs(chips) do
			local chipLabel = textLabel(card, {
				Position = UDim2.fromOffset(chipX, cp + M.body * 1.45 + M.small * 2.4),
				Size = UDim2.fromOffset(M.small * 6.4, M.small * 1.9),
				Text = chip.Text,
				TextSize = math.clamp(M.small * 0.66, 8.5, 10.5),
				TextColor3 = Palette.textMuted,
				FontFace = Faces.mono,
				Font = Enum.Font.Code,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 6,
			})
			corner(chipLabel, 6)
			chipLabel.BackgroundColor3 = Palette.surfaceRaised
			chipLabel.BackgroundTransparency = 0.35
			chipLabel.BorderSizePixel = 0
			stroke(chipLabel, Palette.border, 1, 0.3)
			chipX = chipX + M.small * 6.4 + M.gap * 0.35
		end
	end

	-- Members ------------------------------------------------------------------
	local members = {
		{ Name = "7z", Role = "FOUNDER · LEAD DEVELOPER", Desc = "Architecture, components and LuaU core.", Icon = "terminal", Link = "https://github.com/z-7z" },
		{ Name = "Nova", Role = "INTERFACE DESIGNER", Desc = "Visual language, spacing and motion.", Icon = "palette", Link = "https://discord.gg/arenahub" },
		{ Name = "Kairo", Role = "COMMUNITY LEAD", Desc = "Documentation, support and releases.", Icon = "discord", Link = "https://discord.gg/arenahub" },
	}
	for _, member in ipairs(members) do
		order = order + 1
		local height = M.touch * 1.9
		local card = mobileCard(scroll, order, height)
		card.Name = member.Name .. "Member"
		local chipSize = M.touch * 0.78
		Components.iconChip(card, {
			Icon = member.Icon,
			Size = chipSize,
			Radius = M.radius * 0.8,
			Position = UDim2.fromOffset(cp, (height - chipSize) / 2),
			Transparency = 0.86,
			ZIndex = 5,
		})
		local textX = cp + chipSize + M.gap * 0.55
		textLabel(card, {
			Position = UDim2.fromOffset(textX, height * 0.18),
			Size = UDim2.new(1, -(textX + cp + M.touch * 1.5), 0, M.body * 1.35),
			Text = member.Name,
			TextSize = M.body,
			TextColor3 = Palette.text,
			FontFace = Faces.titleSoft,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		local role = textLabel(card, {
			Position = UDim2.fromOffset(textX, height * 0.18 + M.body * 1.25),
			Size = UDim2.new(1, -(textX + cp + M.touch * 1.5), 0, M.small * 1.3),
			Text = member.Role,
			TextSize = math.max(M.small * 0.78, 9.8),
			TextColor3 = Settings.accent,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		onAccent(function(color)
			role.TextColor3 = color
		end)
		textLabel(card, {
			Position = UDim2.fromOffset(textX, height * 0.18 + M.body * 1.25 + M.small * 1.5),
			Size = UDim2.new(1, -(textX + cp + M.touch * 0.4), 0, M.small * 1.4),
			Text = member.Desc,
			TextSize = M.small * 0.85,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			ZIndex = 5,
		})
		local memberIcon = M.touch * 0.6
		local memberIconGap = M.gap * 0.3
		Components.iconButton(card, {
			Icon = "link",
			Size = memberIcon,
			IconSize = M.icon * 0.55,
			Position = UDim2.new(1, -cp - memberIcon * 2 - memberIconGap, 0.5, -memberIcon / 2),
			Color = Palette.textMuted,
			ZIndex = 6,
			OnClick = function()
				copyText(member.Link, member.Name .. " link")
			end,
		})
		Components.iconButton(card, {
			Icon = "globe",
			Size = memberIcon,
			IconSize = M.icon * 0.55,
			Position = UDim2.new(1, -cp - memberIcon, 0.5, -memberIcon / 2),
			Color = Palette.textMuted,
			ZIndex = 6,
			OnClick = function()
				copyText("https://github.com/z-7z/RandomGuis", "Repository")
			end,
		})
	end

	-- Community ----------------------------------------------------------------
	order = order + 1
	do
		local buttonHeight = M.touch * 0.85
		local cardHeight = cp * 2 + M.body * 1.4 + M.small * 3.6 + M.gap * 0.5 + buttonHeight * 3 + M.gap * 0.4 * 2
		local card = mobileCard(scroll, order, cardHeight)
		card.Name = "Community"
		textLabel(card, {
			Position = UDim2.fromOffset(cp, cp),
			Size = UDim2.new(1, -cp * 2, 0, M.body * 1.4),
			Text = "Community & source",
			TextSize = M.body,
			TextColor3 = Palette.text,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			ZIndex = 5,
		})
		textLabel(card, {
			Position = UDim2.fromOffset(cp, cp + M.body * 1.35),
			Size = UDim2.new(1, -cp * 2, 0, M.small * 3.6),
			Text = "An original interface. UI-only, no game hooks, distributed for educational use.",
			TextSize = M.small * 0.9,
			TextColor3 = Palette.textMuted,
			FontFace = Faces.body,
			Font = Enum.Font.Gotham,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.2,
			ZIndex = 5,
		})
		local links = {
			{ Text = "GitHub", Icon = "github", Url = "https://github.com/z-7z/RandomGuis" },
			{ Text = "Discord", Icon = "discord", Url = "https://discord.gg/arenahub" },
			{ Text = "YouTube", Icon = "youtube", Url = "https://youtube.com/@arenahub" },
		}
		local y = cp + M.body * 1.35 + M.small * 3.6 + M.gap * 0.5
		for _, link in ipairs(links) do
			Components.button(card, {
				Text = link.Text,
				Icon = link.Icon,
				Size = UDim2.new(1, -cp * 2, 0, buttonHeight),
				Position = UDim2.fromOffset(cp, y),
				TextSize = M.body * 0.75,
				IconSize = M.icon * 0.65,
				OnClick = function()
					copyText(link.Url, link.Text .. " link")
				end,
			})
			y = y + buttonHeight + M.gap * 0.4
		end
	end

	return page
end

-- MOBILE SHELL -----------------------------------------------------------------
local function buildMobileShell()
	local parent = guiParent()
	local existing = parent:FindFirstChild("ArenaHub")
	if existing then
		existing:Destroy()
	end
	local gui = create("ScreenGui", {
		Name = "ArenaHub",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 99,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local attached = pcall(function()
		gui.Parent = parent
	end)
	if not attached or not gui.Parent then
		gui.Parent = PlayerGui
	end
	if type(Executor.protectGui) == "function" then
		pcall(Executor.protectGui, gui)
	end
	App.gui = gui
	App.mobile = true

	local M = Mobile.metrics

	local root = create("Frame", {
		Name = "Root",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	})
	App.root = root

	local window = create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -M.margin * 2, 1, -M.margin * 2),
		BackgroundColor3 = Palette.background,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		ZIndex = 2,
		Parent = root,
	})
	corner(window, M.radius)
	gradient(window, Palette.background, Palette.backgroundDeep, 90)
	local windowStroke = stroke(window, Settings.accent, 1, 0.62)
	onAccent(function(color)
		windowStroke.Color = color
	end)
	App.window = window
	App.toastInset = M.nav + M.gap
	App.minimized = false
	App.setMinimized = function() end
	App.applyScale = function() end
	App.closeDropdown = nil

	-- Header -------------------------------------------------------------------
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, M.header),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = window,
	})
	local headerLine = create("Frame", {
		Position = UDim2.new(0, M.pad * 0.6, 0, M.header - 1),
		Size = UDim2.new(1, -M.pad * 1.2, 0, 1),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = header,
	})
	gradient(headerLine, Palette.border, Palette.border, 0, NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	}))

	local logoSize = M.header * 0.46
	local logoX = M.pad * 0.7
	local logoBox = create("Frame", {
		Position = UDim2.fromOffset(logoX, (M.header - logoSize) / 2),
		Size = UDim2.fromOffset(logoSize, logoSize),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})
	corner(logoBox, logoSize * 0.28)
	local logoFill = gradient(logoBox, Settings.accent, shade(Settings.accent, 0.55), 45)
	Components.icon(logoBox, {
		Icon = "logo",
		Size = UDim2.fromOffset(logoSize * 0.55, logoSize * 0.55),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Color = Color3.new(1, 1, 1),
		ZIndex = 7,
	})
	onAccent(function(color)
		logoBox.BackgroundColor3 = color
		logoFill.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(1, shade(color, 0.55)),
		})
	end)

	local wordX = logoX + logoSize + M.gap * 0.5
	local wordSize = math.clamp(M.body * 1.05, 14, 30)
	textLabel(header, {
		Position = UDim2.fromOffset(wordX, M.header * 0.22),
		Size = UDim2.new(0.45, 0, 0, wordSize * 1.25),
		Text = "ARENA",
		TextSize = wordSize,
		TextColor3 = Palette.text,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 6,
	})
	local accentWord = textLabel(header, {
		Position = UDim2.fromOffset(wordX + wordSize * 4.2, M.header * 0.22),
		Size = UDim2.new(0.2, 0, 0, wordSize * 1.25),
		Text = "HUB",
		TextSize = wordSize,
		TextColor3 = Settings.accent,
		FontFace = Faces.title,
		Font = Enum.Font.GothamBold,
		ZIndex = 6,
	})
	onAccent(function(color)
		accentWord.TextColor3 = color
	end)
	textLabel(header, {
		Position = UDim2.fromOffset(wordX + 1, M.header * 0.22 + wordSize * 1.2),
		Size = UDim2.new(0.4, 0, 0, M.small * 1.1),
		Text = "MOBILE EDITION",
		TextSize = math.max(M.small * 0.78, 9.8),
		TextColor3 = Palette.textDim,
		FontFace = Faces.body,
		Font = Enum.Font.Gotham,
		ZIndex = 6,
	})

	local closeSize = math.clamp(M.header * 0.58, 34, 62)
	local closeButton = Components.iconButton(header, {
		Name = "CloseButton",
		Icon = "close",
		Position = UDim2.new(1, -M.pad * 0.7 - closeSize, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = closeSize,
		IconSize = closeSize * 0.42,
		AccentHover = true,
		ZIndex = 7,
		OnClick = requestClose,
	})
	App.closeButton = closeButton

	-- Compact status pill (FPS · ping)
	local pillWidth = math.clamp(M.small * 8.6, 96, 190)
	local statusPill = create("Frame", {
		Name = "StatusBar",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -M.pad * 0.7 - closeSize - M.gap * 0.4, 0.5, 0),
		Size = UDim2.fromOffset(pillWidth, M.small * 2.1),
		BackgroundColor3 = Palette.backgroundDeep,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = header,
	})
	corner(statusPill, M.small)
	stroke(statusPill, Palette.border, 1, 0.5)
	local statusDot = create("Frame", {
		Position = UDim2.new(0, M.small * 0.55, 0.5, 0),
		Size = UDim2.fromOffset(M.small * 0.42, M.small * 0.42),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Palette.success,
		BorderSizePixel = 0,
		ZIndex = 7,
		Parent = statusPill,
	})
	corner(statusDot, M.small)

	local fpsLabel = textLabel(statusPill, {
		Position = UDim2.fromOffset(M.small * 1.35, 0),
		Size = UDim2.new(0.5, -M.small, 1, 0),
		Text = "-- FPS",
		TextSize = math.max(M.small * 0.88, 10.2),
		TextColor3 = Palette.textMuted,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		Visible = Settings.fps,
		ZIndex = 7,
	})
	App.fpsLabel = fpsLabel
	local pingLabel = textLabel(statusPill, {
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0.5, -M.small * 0.55, 1, 0),
		Text = "-- ms",
		TextSize = math.max(M.small * 0.88, 10.2),
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 7,
	})
	App.pingLabel = pingLabel
	App.statusBar = statusPill

	-- Watermark ----------------------------------------------------------------
	local watermark = create("Frame", {
		Name = "Watermark",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, M.pad * 0.5, 1, -(M.nav + M.gap * 0.6)),
		Size = UDim2.fromOffset(M.small * 9, M.small * 2.2),
		BackgroundColor3 = Palette.background,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = Settings.watermark,
		ZIndex = 20,
		Parent = window,
	})
	corner(watermark, M.small)
	local watermarkStroke = stroke(watermark, Settings.accent, 1, 0.55)
	local watermarkDot = create("Frame", {
		Position = UDim2.new(0, M.small * 0.55, 0.5, 0),
		Size = UDim2.fromOffset(M.small * 0.45, M.small * 0.45),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Settings.accent,
		BorderSizePixel = 0,
		ZIndex = 21,
		Parent = watermark,
	})
	corner(watermarkDot, M.small)
	textLabel(watermark, {
		Position = UDim2.fromOffset(M.small * 1.25, 0),
		Size = UDim2.new(1, -M.small * 3.4, 1, 0),
		Text = "ARENA HUB",
		TextSize = math.max(M.small * 0.78, 9.8),
		TextColor3 = Palette.text,
		FontFace = Faces.bodyBold,
		Font = Enum.Font.GothamBold,
		ZIndex = 21,
	})
	textLabel(watermark, {
		Position = UDim2.new(1, -M.small * 3.1, 0, 0),
		Size = UDim2.new(0, M.small * 2.6, 1, 0),
		Text = "v4.1.0",
		TextSize = math.max(M.small * 0.78, 9.8),
		TextColor3 = Palette.textDim,
		FontFace = Faces.mono,
		Font = Enum.Font.Code,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	onAccent(function(color)
		watermarkStroke.Color = color
		watermarkDot.BackgroundColor3 = color
	end)
	App.watermark = watermark

	-- Page host ----------------------------------------------------------------
	local pageHost = create("Frame", {
		Name = "PageHost",
		Position = UDim2.fromOffset(0, M.header),
		Size = UDim2.new(1, 0, 1, -(M.header + M.nav)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = window,
	})
	App.pageHost = pageHost

	-- Bottom tab bar -----------------------------------------------------------
	local navBar = create("Frame", {
		Name = "NavBar",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, M.nav),
		BackgroundColor3 = Palette.surface,
		BorderSizePixel = 0,
		ZIndex = 6,
		Parent = window,
	})
	create("Frame", {
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Palette.border,
		BorderSizePixel = 0,
		ZIndex = 7,
		Parent = navBar,
	})

	local tabs = {
		{ Name = "Home", Icon = "home" },
		{ Name = "Config", Icon = "config" },
		{ Name = "Misc", Icon = "misc" },
		{ Name = "Settings", Icon = "settings" },
		{ Name = "Credits", Icon = "credits" },
	}
	local navWidth = math.min(M.viewport.X - M.margin * 2, 720)
	local navInner = create("Frame", {
		Name = "NavInner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(0, navWidth, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 7,
		Parent = navBar,
	})
	Nav.buttons = {}
	Nav.order = {}
	Nav.positions = {}
	for index, tab in ipairs(tabs) do
		local button = create("TextButton", {
			Name = tab.Name .. "Tab",
			Position = UDim2.new((index - 1) / #tabs, 0, 0, 0),
			Size = UDim2.new(1 / #tabs, 0, 1, 0),
			BackgroundColor3 = Palette.surfaceRaised,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = "",
			BorderSizePixel = 0,
			ZIndex = 7,
			Parent = navInner,
		})
		corner(button, M.radius * 0.55)
		local iconSize = M.icon * 0.85
		local icon = Components.icon(button, {
			Icon = tab.Icon,
			Size = UDim2.fromOffset(iconSize, iconSize),
			Position = UDim2.new(0.5, 0, 0, M.nav * 0.16),
			AnchorPoint = Vector2.new(0.5, 0),
			Color = Palette.textMuted,
			ZIndex = 8,
		})
		local label = textLabel(button, {
			Position = UDim2.fromOffset(0, M.nav * 0.16 + iconSize + M.gap * 0.2),
			Size = UDim2.new(1, 0, 0, M.small * 1.3),
			Text = tab.Name,
			TextSize = math.max(M.small * 0.88, 10.2),
			TextColor3 = Palette.textMuted,
			FontFace = Faces.bodyBold,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 8,
		})
		Nav.buttons[tab.Name] = { button = button, icon = icon, label = label, active = false }
		table.insert(Nav.order, tab.Name)
		button.Activated:Connect(function()
			if Nav.show then
				Nav.show(tab.Name)
			end
		end)
	end
	Nav.indicator = nil

	-- Orientation / viewport safety: scale-based widths handle rotation, only the
	-- page host and nav heights are fixed for this session.
end

local function buildMobile()
	computeMobileMetrics()
	buildMobileShell()
	if not App.pageHost then
		error("Arena Hub could not create its mobile page host")
	end
	buildMobileHome()
	buildMobileConfig()
	buildMobileMisc()
	buildMobileSettings()
	buildMobileCredits()
end

--================================================================================
-- 10 · NAVIGATION, KEY BINDS & BOOT
--================================================================================

local function markNavigation(navKey)
	if not Nav.buttons then
		return
	end
	for key, entry in pairs(Nav.buttons) do
		local active = key == navKey
		entry.active = active
		entry.label.TextColor3 = active and Settings.accent or Palette.textMuted
		entry.icon.ImageColor3 = active and Settings.accent or Palette.textMuted
		tween(entry.button, { BackgroundTransparency = active and 0.12 or 1 }, 0.22)
	end
	if Nav.indicator then
		local offset = Nav.positions[navKey] or 0
		tween(Nav.indicator, { Position = UDim2.new(0, 325 + offset + 50, 0, 61) }, 0.3)
	end
end

function Nav.show(name, options)
	options = options or {}
	local target = Pages[name]
	if not target then
		return
	end
	local navKey = name
	if not (Nav.buttons and Nav.buttons[name]) then
		if name == "Config" or name == "Misc" or name == "Settings" then
			navKey = "Pages"
		end
	end
	if App.minimized and App.setMinimized then
		App.setMinimized(false)
	end
	if App.closeDropdown then
		App.closeDropdown()
	end
	if Nav.current == target and Nav.pageName == name then
		markNavigation(navKey)
		-- Re-tapping the active bottom tab returns the page to the top.
		local scroll = Mobile and Mobile.scrolls and Mobile.scrolls[name]
		if scroll and scroll.Parent and scroll.CanvasPosition and scroll.CanvasPosition.Y > 0 then
			tween(scroll, { CanvasPosition = UDim2.new(0, 0, 0, 0) }, 0.25)
		end
		return
	end

	local animate = Settings.animations ~= false and options.instant ~= true
	local previous = Nav.current
	local isGroup = target.GroupTransparency ~= nil

	if previous and previous ~= target then
		if animate and previous.GroupTransparency ~= nil then
			tween(previous, {
				GroupTransparency = 1,
				Position = UDim2.fromOffset(-14, 0),
			}, 0.16, Enum.EasingStyle.Quad)
			task.delay(0.18, function()
				if previous ~= Nav.current then
					previous.Visible = false
					previous.GroupTransparency = 1
					previous.Position = UDim2.fromOffset(0, 0)
				end
			end)
		else
			previous.Visible = false
			previous.GroupTransparency = 1
			previous.Position = UDim2.fromOffset(0, 0)
		end
	end

	target.Visible = true
	if animate and isGroup then
		target.GroupTransparency = 1
		target.Position = UDim2.fromOffset(18, 0)
		tween(target, {
			GroupTransparency = 0,
			Position = UDim2.fromOffset(0, 0),
		}, 0.28, Enum.EasingStyle.Quint)
	else
		target.GroupTransparency = 0
		target.Position = UDim2.fromOffset(0, 0)
	end

	Nav.current = target
	Nav.pageName = name
	markNavigation(navKey)
end

function App.syncSettings()
	for key, control in pairs(Controls) do
		local value = Settings[key]
		if value ~= nil and control and type(control.set) == "function" then
			pcall(control.set, value, true)
		end
	end
	if App.statusBar then
		App.statusBar.Visible = Settings.statusBar and not App.minimized
	end
	if App.fpsLabel then
		App.fpsLabel.Visible = Settings.fps
	end
	if App.watermark then
		App.watermark.Visible = Settings.watermark
	end
	applyShadows()
	if App.applyScale then
		App.applyScale(true)
	end
	refreshAccentBindings()
end

local function currentNavKey()
	local name = Nav.pageName or "Home"
	if Nav.buttons and Nav.buttons[name] then
		return name
	end
	if name == "Config" or name == "Misc" or name == "Settings" then
		return "Pages"
	end
	return name
end

-- Apply accent to navigation highlights whenever the theme changes.
local function bindNavigationAccent()
	onAccent(function()
		markNavigation(currentNavKey())
	end)
end

local function startRuntime()
	if not App.gui then
		return
	end

	-- FPS meter ---------------------------------------------------------------
	local frames = 0
	local elapsed = 0
	local fpsConnection
	fpsConnection = RunService.RenderStepped:Connect(function(delta)
		if not App.gui or not App.gui.Parent then
			if fpsConnection then
				fpsConnection:Disconnect()
			end
			return
		end
		frames = frames + 1
		elapsed = elapsed + delta
		if elapsed >= 0.5 then
			local fps = math.floor(frames / elapsed + 0.5)
			if App.fpsLabel and App.fpsLabel.Parent then
				App.fpsLabel.Text = tostring(fps) .. " FPS"
			end
			frames = 0
			elapsed = 0
		end
	end)

	-- Ping meter --------------------------------------------------------------
	task.spawn(function()
		while App.gui and App.gui.Parent do
			local network = StatsService:FindFirstChild("Network")
			if network then
				local serverStats = network:FindFirstChild("ServerStatsItem")
				if serverStats then
					local pingStat = serverStats:FindFirstChild("Data Ping")
					if pingStat and App.pingLabel then
						local ok, value = pcall(function()
							return pingStat:GetValue()
						end)
						if ok and type(value) == "number" then
							App.pingLabel.Text = tostring(math.floor(value)) .. " ms"
						end
					end
				end
			end
			task.wait(2)
		end
	end)

	-- Global key binds --------------------------------------------------------
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.RightShift and App.root then
			App.root.Visible = not App.root.Visible
		end
	end)

	if App.gui then
		App.gui.Destroying:Connect(function()
			if fpsConnection then
				fpsConnection:Disconnect()
			end
		end)
	end

	-- Welcome toast -----------------------------------------------------------
	task.delay(1, function()
		local message = "RightShift hides the interface · drag the header to move."
		if IS_TOUCH_DEVICE then
			message = "Tap the tabs below to switch pages · swipe to scroll."
		end
		Components.notify({
			Title = "Arena Hub is ready",
			Message = message,
			Kind = "success",
		})
	end)
end

local function boot()
	pcall(Storage.load)

	local mode = "desktop"
	if IS_TOUCH_DEVICE then
		mode = "mobile"
		buildMobile()
	else
		buildInterface()
		if not App.pageHost then
			error("Arena Hub could not create its page host")
		end
		buildHome()
		buildConfig()
		buildMisc()
		buildSettings()
		buildCredits()
	end
	App.mode = mode

	bindNavigationAccent()
	if Nav.show then
		Nav.show("Home", { instant = true })
	end
	App.syncSettings()
	startRuntime()

	local environment = _G
	local okEnv, genv = pcall(function()
		return getgenv()
	end)
	if okEnv and type(genv) == "table" then
		environment = genv
	end
	environment.ArenaHub = {
		Version = "4.1.0",
		Pages = { "Home", "Config", "Misc", "Settings", "Credits" },
		Show = function(name)
			if Nav.show then
				Nav.show(name)
			end
		end,
		Toggle = function()
			if App.root then
				App.root.Visible = not App.root.Visible
			end
		end,
		Close = function()
			if App.gui then
				App.gui:Destroy()
			end
		end,
		Notify = function(title, message)
			Components.notify({
				Title = title or "Arena Hub",
				Message = message or "",
				Kind = "info",
			})
		end,
	}

	print("[Arena Hub] v4.1.0 initialised · 5 pages · " .. mode .. " layout · UI-only build")
end

local bootOk, bootError = pcall(boot)
if not bootOk then
	warn("[Arena Hub] startup error: " .. tostring(bootError))
end
