--------------------------- SERVICES ---------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

--------------------------- SETTINGS ---------------------------
local skyEnabled = false
local noclipEnabled = true
local peekSky = false
local isMinimized = false
local currentTheme = "hud" -- "hud" (Foto 1) | "light" (Foto 2)

local SKY_HEIGHT = 650
local MIN_HEIGHT = 50
local MAX_HEIGHT = 10000

local WALK_SPEED = 16
local MIN_SPEED = 16
local MAX_SPEED = 500
local savedWalkSpeed = nil

local FLOOR_SIZE = Vector3.new(120, 2, 120)
local EMOTE_ANIM_ID = ""

local GHOST_TRANSPARENCY = 0.62
local GHOST_OUTLINE_COLOR = Color3.fromRGB(0, 255, 255)

local DEFAULT_DIST = 14
local MIN_DIST = 2.5
local MAX_DIST = 85
local MIN_PITCH = math.rad(-55)
local MAX_PITCH = math.rad(78)
local TOUCH_SENS = 0.0055
local MOUSE_SENS = 0.004
local ZOOM_STEP = 4.2

local startGroundY = nil
local lastGroundPos = nil
local skyFloorY = nil
local savedCamType = nil
local savedCamSubject = nil
local savedMinZoom = nil
local savedMaxZoom = nil
local savedCanCollide = {}

local activeTrack = nil
local skyFloor = nil

local dummyModel = nil
local dummyRigType = "R6"
local dummyParts = {}
local animPhase = 0

local floorConn = nil
local camConn = nil
local iconSpinConn = nil
local inputConnBegan = nil
local inputConnChanged = nil
local inputConnEnded = nil
local sliderInputChanged = nil
local sliderInputEnded = nil
local charConn = nil
local isRunning = true

local camYaw = 0
local camPitch = math.rad(14)
local camDist = DEFAULT_DIST
local activeTouches = {}
local lastPinchDist = nil
local rightMouseDragging = false
local lastMousePos = nil

local function clearTable(tbl)
	for k in pairs(tbl) do
		tbl[k] = nil
	end
end

--------------------------- HELPERS (EARLY) ---------------------------
local function clamp(val, minVal, maxVal)
	if val < minVal then return minVal end
	if val > maxVal then return maxVal end
	return val
end

local function getCharParts()
	local char = LocalPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	return char, hum, root
end

--------------------------- THEME TOKENS ---------------------------
local THEMES = {
	hud = {
		panelBg = Color3.fromRGB(10, 18, 28),
		panelTrans = 0.05,
		gradColors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 34, 52)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(8, 15, 24)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 32, 48)),
		}),
		strokeColor = Color3.fromRGB(24, 185, 255),
		strokeTrans = 0.15,
		cornerRadius = 4,
		accentColor = Color3.fromRGB(24, 185, 255),
		titleText = Color3.fromRGB(215, 248, 255),
		labelText = Color3.fromRGB(180, 215, 238),
		valueText = Color3.fromRGB(56, 225, 255),
		dividerColor = Color3.fromRGB(24, 185, 255),
		dividerTrans = 0.55,
		gridColor = Color3.fromRGB(24, 168, 245),
		gridTrans = 0.90,
		trackBg = Color3.fromRGB(14, 24, 36),
		trackStroke = Color3.fromRGB(24, 185, 255),
		fillGrad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 145, 225)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(72, 245, 255)),
		}),
		knobBg = Color3.fromRGB(220, 250, 255),
		miniBg = Color3.fromRGB(10, 20, 32),
		miniStroke = Color3.fromRGB(24, 205, 255),
		themeBtnBg = Color3.fromRGB(18, 56, 84),
		themeBtnLabel = "HUD",
		minBtnBg = Color3.fromRGB(20, 52, 74),
		closeBtnBg = Color3.fromRGB(130, 34, 52),
		offBg = Color3.fromRGB(115, 32, 48),
		offStroke = Color3.fromRGB(255, 95, 125),
		onBg = Color3.fromRGB(14, 120, 82),
		onStroke = Color3.fromRGB(56, 255, 185),
		neutralBg = Color3.fromRGB(20, 36, 54),
		neutralStroke = Color3.fromRGB(75, 155, 205),
		peekBg = Color3.fromRGB(145, 92, 22),
		peekStroke = Color3.fromRGB(255, 205, 85),
		resyncBg = Color3.fromRGB(18, 74, 122),
		resyncStroke = Color3.fromRGB(56, 205, 255),
		dropBg = Color3.fromRGB(130, 68, 24),
		dropStroke = Color3.fromRGB(255, 168, 72),
	},
	light = {
		panelBg = Color3.fromRGB(245, 248, 252),
		panelTrans = 0,
		gradColors = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 245, 250)),
		}),
		strokeColor = Color3.fromRGB(218, 226, 236),
		strokeTrans = 0,
		cornerRadius = 12,
		accentColor = Color3.fromRGB(22, 119, 255),
		titleText = Color3.fromRGB(24, 34, 52),
		labelText = Color3.fromRGB(92, 106, 128),
		valueText = Color3.fromRGB(22, 119, 255),
		dividerColor = Color3.fromRGB(226, 232, 240),
		dividerTrans = 0,
		gridColor = Color3.fromRGB(22, 119, 255),
		gridTrans = 1,
		trackBg = Color3.fromRGB(226, 233, 242),
		trackStroke = Color3.fromRGB(203, 213, 225),
		fillGrad = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 119, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 165, 233)),
		}),
		knobBg = Color3.fromRGB(255, 255, 255),
		miniBg = Color3.fromRGB(255, 255, 255),
		miniStroke = Color3.fromRGB(22, 119, 255),
		themeBtnBg = Color3.fromRGB(232, 242, 255),
		themeBtnLabel = "LITE",
		minBtnBg = Color3.fromRGB(235, 240, 247),
		closeBtnBg = Color3.fromRGB(254, 226, 226),
		offBg = Color3.fromRGB(239, 68, 68),
		offStroke = Color3.fromRGB(248, 113, 113),
		onBg = Color3.fromRGB(16, 185, 129),
		onStroke = Color3.fromRGB(52, 211, 153),
		neutralBg = Color3.fromRGB(255, 255, 255),
		neutralStroke = Color3.fromRGB(203, 213, 225),
		peekBg = Color3.fromRGB(245, 158, 11),
		peekStroke = Color3.fromRGB(251, 191, 36),
		resyncBg = Color3.fromRGB(22, 119, 255),
		resyncStroke = Color3.fromRGB(59, 130, 246),
		dropBg = Color3.fromRGB(249, 115, 22),
		dropStroke = Color3.fromRGB(251, 146, 60),
	},
}

--------------------------- GUI ---------------------------
local function getGuiParent()
	local ok, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and cg then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Parent = cg
			f:Destroy()
		end)
		if testOk then
			return cg
		end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local parentGui = getGuiParent()

pcall(function()
	local oldGui = parentGui:FindFirstChild("SkySyncPOVFinalGUI")
	if oldGui then
		oldGui:Destroy()
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "SkySyncPOVFinalGUI"
gui.ResetOnSpawn = false
gui.Parent = parentGui

local main = Instance.new("Frame")
main.Size = UDim2.new(0, 246, 0, 294)
main.Position = UDim2.new(0, 20, 0, 120)
main.BackgroundColor3 = THEMES.hud.panelBg
main.BackgroundTransparency = THEMES.hud.panelTrans
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, THEMES.hud.cornerRadius)
mainCorner.Parent = main

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = THEMES.hud.gradColors
mainGrad.Rotation = 135
mainGrad.Parent = main

local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 1.5
mainStroke.Color = THEMES.hud.strokeColor
mainStroke.Transparency = THEMES.hud.strokeTrans
mainStroke.Parent = main

-- Aksen HUD (Foto 1): corner brackets + grid tipis
local hudOverlay = Instance.new("Frame")
hudOverlay.Size = UDim2.new(1, 0, 1, 0)
hudOverlay.BackgroundTransparency = 1
hudOverlay.ZIndex = 1
hudOverlay.Parent = main

local function makeHudBracket(name, size, pos, anchor)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.new(0, 0)
	f.BackgroundColor3 = Color3.fromRGB(24, 185, 255)
	f.BorderSizePixel = 0
	f.ZIndex = 4
	f.Parent = hudOverlay
	return f
end

makeHudBracket("TL_H", UDim2.new(0, 26, 0, 3), UDim2.new(0, 0, 0, 0))
makeHudBracket("TL_V", UDim2.new(0, 3, 0, 18), UDim2.new(0, 0, 0, 0))
makeHudBracket("BR_H", UDim2.new(0, 34, 0, 3), UDim2.new(1, 0, 1, 0), Vector2.new(1, 1))
makeHudBracket("BR_V", UDim2.new(0, 3, 0, 16), UDim2.new(1, 0, 1, 0), Vector2.new(1, 1))

for i = 1, 6 do
	local hLine = Instance.new("Frame")
	hLine.Size = UDim2.new(1, 0, 0, 1)
	hLine.Position = UDim2.new(0, 0, i / 7, 0)
	hLine.BackgroundColor3 = THEMES.hud.gridColor
	hLine.BackgroundTransparency = THEMES.hud.gridTrans
	hLine.BorderSizePixel = 0
	hLine.ZIndex = 0
	hLine.Parent = hudOverlay
end

local topAccent = Instance.new("Frame")
topAccent.Size = UDim2.new(1, -24, 0, 2)
topAccent.Position = UDim2.new(0, 12, 0, 0)
topAccent.BackgroundColor3 = THEMES.hud.accentColor
topAccent.BorderSizePixel = 0
topAccent.ZIndex = 3
topAccent.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -118, 0, 28)
title.Position = UDim2.new(0, 12, 0, 6)
title.BackgroundTransparency = 1
title.Text = "SKY SYNC POV"
title.TextColor3 = THEMES.hud.titleText
title.Font = Enum.Font.GothamBlack
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 3
title.Parent = main

local function styleHeaderBtn(btn, radius)
	btn.Font = Enum.Font.GothamBold
	btn.BorderSizePixel = 0
	btn.ZIndex = 4
	local c = btn:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", btn)
	c.CornerRadius = UDim.new(0, radius)
	local s = btn:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", btn)
	s.Thickness = 1
	return c, s
end

local themeBtn = Instance.new("TextButton")
themeBtn.Size = UDim2.new(0, 44, 0, 24)
themeBtn.Position = UDim2.new(1, -106, 0, 8)
themeBtn.Text = "HUD"
themeBtn.TextSize = 10
themeBtn.Parent = main
local themeCorner, themeStroke = styleHeaderBtn(themeBtn, 5)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 24, 0, 24)
minBtn.Position = UDim2.new(1, -57, 0, 8)
minBtn.Text = "-"
minBtn.TextSize = 14
minBtn.Parent = main
local minCorner, minStroke = styleHeaderBtn(minBtn, 5)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -29, 0, 8)
closeBtn.Text = "X"
closeBtn.TextSize = 11
closeBtn.Parent = main
local closeCorner, closeStroke = styleHeaderBtn(closeBtn, 5)

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -20, 0, 1)
divider.Position = UDim2.new(0, 10, 0, 38)
divider.BackgroundColor3 = THEMES.hud.dividerColor
divider.BackgroundTransparency = THEMES.hud.dividerTrans
divider.BorderSizePixel = 0
divider.ZIndex = 3
divider.Parent = main

local function applyBtnStyle(btn, bg, strokeCol)
	btn.BackgroundColor3 = bg
	btn.BorderSizePixel = 0
	btn.ZIndex = 3
	local c = btn:FindFirstChildOfClass("UICorner") or Instance.new("UICorner", btn)
	c.CornerRadius = UDim.new(0, currentTheme == "light" and 8 or 3)
	local st = btn:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", btn)
	st.Thickness = 1
	st.Color = strokeCol
	st.Transparency = currentTheme == "light" and 0.35 or 0.15
end

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 36)
toggleBtn.Position = UDim2.new(0, 10, 0, 46)
toggleBtn.Text = "OFF"
toggleBtn.TextColor3 = Color3.new(1, 1, 1)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.Parent = main

local function createSlider(parent, yPos, labelText, minVal, maxVal, initialVal, suffix)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, -20, 0, 48)
	container.Position = UDim2.new(0, 10, 0, yPos)
	container.BackgroundTransparency = 1
	container.ZIndex = 3
	container.Parent = parent

	local topRow = Instance.new("Frame")
	topRow.Size = UDim2.new(1, 0, 0, 18)
	topRow.BackgroundTransparency = 1
	topRow.ZIndex = 3
	topRow.Parent = container

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.55, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 3
	lbl.Parent = topRow

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.45, 0, 1, 0)
	valLbl.Position = UDim2.new(0.55, 0, 0, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = tostring(initialVal) .. (suffix or "")
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 11
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.ZIndex = 3
	valLbl.Parent = topRow

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 11)
	track.Position = UDim2.new(0, 0, 0, 26)
	track.BorderSizePixel = 0
	track.Active = true
	track.ZIndex = 3
	track.Parent = container
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local tStroke = Instance.new("UIStroke")
	tStroke.Thickness = 1
	tStroke.Parent = track

	local ratio = clamp((initialVal - minVal) / (maxVal - minVal), 0, 1)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(ratio, 0, 1, 0)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Parent = fill

	local knob = Instance.new("TextButton")
	knob.Size = UDim2.new(0, 19, 0, 19)
	knob.Position = UDim2.new(ratio, -9, 0.5, -9)
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.ZIndex = 4
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local kStroke = Instance.new("UIStroke")
	kStroke.Thickness = 1.6
	kStroke.Parent = knob

	return {
		track = track,
		fill = fill,
		fillGrad = fillGrad,
		tStroke = tStroke,
		knob = knob,
		kStroke = kStroke,
		lbl = lbl,
		valLbl = valLbl,
		minVal = minVal,
		maxVal = maxVal,
		suffix = suffix or "",
		activeInput = nil,
	}
end

local heightSlider = createSlider(main, 90, "Tinggi", MIN_HEIGHT, MAX_HEIGHT, SKY_HEIGHT, "m")
local speedSlider = createSlider(main, 140, "Speed", MIN_SPEED, MAX_SPEED, WALK_SPEED, "")

local subRow = Instance.new("Frame")
subRow.Size = UDim2.new(1, -20, 0, 32)
subRow.Position = UDim2.new(0, 10, 0, 198)
subRow.BackgroundTransparency = 1
subRow.ZIndex = 3
subRow.Parent = main

local noclipBtn = Instance.new("TextButton")
noclipBtn.Size = UDim2.new(0.49, -2, 1, 0)
noclipBtn.Text = "NoClip: ON"
noclipBtn.Font = Enum.Font.GothamBold
noclipBtn.TextSize = 11
noclipBtn.Parent = subRow

local peekBtn = Instance.new("TextButton")
peekBtn.Size = UDim2.new(0.49, -2, 1, 0)
peekBtn.Position = UDim2.new(0.51, 2, 0, 0)
peekBtn.Text = "Peek: OFF"
peekBtn.Font = Enum.Font.GothamBold
peekBtn.TextSize = 11
peekBtn.Parent = subRow

local actionRow = Instance.new("Frame")
actionRow.Size = UDim2.new(1, -20, 0, 34)
actionRow.Position = UDim2.new(0, 10, 0, 240)
actionRow.BackgroundTransparency = 1
actionRow.ZIndex = 3
actionRow.Parent = main

local resyncBtn = Instance.new("TextButton")
resyncBtn.Size = UDim2.new(0.49, -2, 1, 0)
resyncBtn.Text = "Re-Sync"
resyncBtn.TextColor3 = Color3.new(1, 1, 1)
resyncBtn.Font = Enum.Font.GothamBold
resyncBtn.TextSize = 11
resyncBtn.Parent = actionRow

local dropBtn = Instance.new("TextButton")
dropBtn.Size = UDim2.new(0.49, -2, 1, 0)
dropBtn.Position = UDim2.new(0.51, 2, 0, 0)
dropBtn.Text = "Drop Here"
dropBtn.TextColor3 = Color3.new(1, 1, 1)
dropBtn.Font = Enum.Font.GothamBold
dropBtn.TextSize = 11
dropBtn.Parent = actionRow

--------------------------- FLOATING 3D LOGO (MINIMIZE) ---------------------------
local miniIcon = Instance.new("Frame")
miniIcon.Name = "SkySyncMini3D"
miniIcon.Size = UDim2.new(0, 56, 0, 56)
miniIcon.Position = UDim2.new(0, 24, 0, 130)
miniIcon.BackgroundColor3 = THEMES.hud.miniBg
miniIcon.BackgroundTransparency = 0.08
miniIcon.BorderSizePixel = 0
miniIcon.Active = true
miniIcon.Draggable = true
miniIcon.Visible = false
miniIcon.Parent = gui
Instance.new("UICorner", miniIcon).CornerRadius = UDim.new(1, 0)

local miniStroke = Instance.new("UIStroke")
miniStroke.Thickness = 1.8
miniStroke.Color = THEMES.hud.miniStroke
miniStroke.Parent = miniIcon

local vp = Instance.new("ViewportFrame")
vp.Size = UDim2.new(1, -6, 1, -6)
vp.Position = UDim2.new(0, 3, 0, 3)
vp.BackgroundTransparency = 1
vp.Ambient = Color3.fromRGB(160, 220, 255)
vp.LightColor = Color3.fromRGB(255, 255, 255)
vp.LightDirection = Vector3.new(-1, -1, -1)
vp.Parent = miniIcon

local vpCam = Instance.new("Camera")
vpCam.CFrame = CFrame.new(Vector3.new(0, 0.8, 4.2), Vector3.new(0, 0, 0))
vpCam.Parent = vp
vp.CurrentCamera = vpCam

local logoModel = Instance.new("Model")
logoModel.Parent = vp

local coreCube = Instance.new("Part")
coreCube.Size = Vector3.new(1.5, 1.5, 1.5)
coreCube.Anchored = true
coreCube.Material = Enum.Material.Neon
coreCube.Color = Color3.fromRGB(0, 225, 255)
coreCube.Parent = logoModel

local ringPart = Instance.new("Part")
ringPart.Size = Vector3.new(2.4, 0.22, 2.4)
ringPart.Anchored = true
ringPart.Material = Enum.Material.SmoothPlastic
ringPart.Color = Color3.fromRGB(22, 119, 255)
ringPart.Transparency = 0.25
ringPart.Parent = logoModel

local miniClickBtn = Instance.new("TextButton")
miniClickBtn.Size = UDim2.new(1, 0, 1, 0)
miniClickBtn.BackgroundTransparency = 1
miniClickBtn.Text = ""
miniClickBtn.ZIndex = 5
miniClickBtn.Parent = miniIcon

local spinAngle = 0
local function setIconSpin(enabled)
	if iconSpinConn then
		iconSpinConn:Disconnect()
		iconSpinConn = nil
	end
	if enabled then
		iconSpinConn = RunService.RenderStepped:Connect(function(dt)
			if not isRunning or not isMinimized then return end
			spinAngle = spinAngle + dt * 1.4
			coreCube.CFrame = CFrame.Angles(spinAngle * 0.65, spinAngle, math.rad(25))
			ringPart.CFrame = CFrame.Angles(math.rad(68), -spinAngle * 0.8, spinAngle * 0.3)
		end)
	end
end

--------------------------- THEME & BUTTON UPDATERS ---------------------------
local function applySliderTheme(slider, t)
	slider.lbl.TextColor3 = t.labelText
	slider.valLbl.TextColor3 = t.valueText
	slider.track.BackgroundColor3 = t.trackBg
	slider.tStroke.Color = t.trackStroke
	slider.fillGrad.Color = t.fillGrad
	slider.knob.BackgroundColor3 = t.knobBg
	slider.kStroke.Color = t.accentColor
end

local function updateButtons()
	local t = THEMES[currentTheme]
	local isLight = (currentTheme == "light")

	main.BackgroundColor3 = t.panelBg
	main.BackgroundTransparency = t.panelTrans
	mainGrad.Color = t.gradColors
	mainCorner.CornerRadius = UDim.new(0, t.cornerRadius)
	mainStroke.Color = t.strokeColor
	mainStroke.Transparency = t.strokeTrans

	hudOverlay.Visible = not isLight
	topAccent.Visible = not isLight
	topAccent.BackgroundColor3 = t.accentColor

	title.TextColor3 = t.titleText
	divider.BackgroundColor3 = t.dividerColor
	divider.BackgroundTransparency = t.dividerTrans

	themeBtn.Text = t.themeBtnLabel
	themeBtn.BackgroundColor3 = t.themeBtnBg
	themeBtn.TextColor3 = isLight and Color3.fromRGB(22, 119, 255) or Color3.fromRGB(165, 238, 255)
	themeCorner.CornerRadius = UDim.new(0, isLight and 7 or 4)
	themeStroke.Color = t.accentColor
	themeStroke.Transparency = isLight and 0.45 or 0.2

	minBtn.BackgroundColor3 = t.minBtnBg
	minBtn.TextColor3 = isLight and Color3.fromRGB(51, 65, 85) or Color3.new(1, 1, 1)
	minCorner.CornerRadius = UDim.new(0, isLight and 7 or 4)
	minStroke.Color = t.strokeColor
	minStroke.Transparency = isLight and 0.2 or 0.65

	closeBtn.BackgroundColor3 = t.closeBtnBg
	closeBtn.TextColor3 = isLight and Color3.fromRGB(185, 28, 28) or Color3.new(1, 1, 1)
	closeCorner.CornerRadius = UDim.new(0, isLight and 7 or 4)
	closeStroke.Color = isLight and Color3.fromRGB(252, 165, 165) or Color3.fromRGB(255, 120, 140)
	closeStroke.Transparency = 0.35

	applySliderTheme(heightSlider, t)
	applySliderTheme(speedSlider, t)

	if skyEnabled then
		toggleBtn.Text = "ON (Sync Sky)"
		applyBtnStyle(toggleBtn, t.onBg, t.onStroke)
	else
		toggleBtn.Text = "OFF"
		applyBtnStyle(toggleBtn, t.offBg, t.offStroke)
	end

	if noclipEnabled then
		noclipBtn.Text = "NoClip: ON"
		noclipBtn.TextColor3 = Color3.new(1, 1, 1)
		applyBtnStyle(noclipBtn, t.resyncBg, t.resyncStroke)
	else
		noclipBtn.Text = "NoClip: OFF"
		noclipBtn.TextColor3 = isLight and Color3.fromRGB(71, 85, 105) or Color3.fromRGB(210, 230, 245)
		applyBtnStyle(noclipBtn, t.neutralBg, t.neutralStroke)
	end

	if peekSky then
		peekBtn.Text = "Peek: SKY"
		peekBtn.TextColor3 = Color3.new(1, 1, 1)
		applyBtnStyle(peekBtn, t.peekBg, t.peekStroke)
	else
		peekBtn.Text = "Peek: OFF"
		peekBtn.TextColor3 = isLight and Color3.fromRGB(71, 85, 105) or Color3.fromRGB(210, 230, 245)
		applyBtnStyle(peekBtn, t.neutralBg, t.neutralStroke)
	end

	applyBtnStyle(resyncBtn, t.resyncBg, t.resyncStroke)
	applyBtnStyle(dropBtn, t.dropBg, t.dropStroke)

	miniIcon.BackgroundColor3 = t.miniBg
	miniStroke.Color = t.miniStroke

	main.Visible = not isMinimized
	miniIcon.Visible = isMinimized
	setIconSpin(isMinimized)
end

--------------------------- SPEED & HEIGHT HELPERS ---------------------------
local function applyWalkSpeed(newSpeed)
	newSpeed = clamp(math.floor(newSpeed + 0.5), MIN_SPEED, MAX_SPEED)
	WALK_SPEED = newSpeed

	local ratio = (WALK_SPEED - MIN_SPEED) / (MAX_SPEED - MIN_SPEED)
	speedSlider.fill.Size = UDim2.new(ratio, 0, 1, 0)
	speedSlider.knob.Position = UDim2.new(ratio, -9, 0.5, -9)
	speedSlider.valLbl.Text = tostring(WALK_SPEED) .. speedSlider.suffix

	local _, hum = getCharParts()
	if hum and skyEnabled then
		if savedWalkSpeed == nil then
			savedWalkSpeed = clamp(hum.WalkSpeed, 8, MAX_SPEED)
		end
		pcall(function()
			hum.WalkSpeed = WALK_SPEED
		end)
	end
end

local function restoreWalkSpeed()
	local _, hum = getCharParts()
	if hum and savedWalkSpeed ~= nil then
		pcall(function()
			hum.WalkSpeed = clamp(savedWalkSpeed, 8, MAX_SPEED)
		end)
	end
	savedWalkSpeed = nil
end

local function applyCustomHeight(newHeight)
	newHeight = clamp(math.floor(newHeight + 0.5), MIN_HEIGHT, MAX_HEIGHT)
	SKY_HEIGHT = newHeight

	local ratio = (SKY_HEIGHT - MIN_HEIGHT) / (MAX_HEIGHT - MIN_HEIGHT)
	heightSlider.fill.Size = UDim2.new(ratio, 0, 1, 0)
	heightSlider.knob.Position = UDim2.new(ratio, -9, 0.5, -9)
	heightSlider.valLbl.Text = tostring(SKY_HEIGHT) .. heightSlider.suffix

	if skyEnabled and startGroundY then
		local _, _, root = getCharParts()
		if root then
			local targetY = startGroundY + SKY_HEIGHT
			local newFloorY = targetY - 4.2
			ensureFloor(newFloorY, Vector3.new(root.Position.X, targetY, root.Position.Z))
			pcall(function()
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(root.Position.X, targetY, root.Position.Z) * root.CFrame.Rotation
			end)
		end
	end
end

local function setSliderFromX(slider, screenX, onValue)
	local absPos = slider.track.AbsolutePosition.X
	local absSize = slider.track.AbsoluteSize.X
	if absSize <= 1 then return end
	local ratio = clamp((screenX - absPos) / absSize, 0, 1)
	local val = slider.minVal + (ratio * (slider.maxVal - slider.minVal))
	onValue(val)
end

local function syncDraggableState()
	if main and main.Parent then
		main.Draggable = (heightSlider.activeInput == nil) and (speedSlider.activeInput == nil)
	end
end

local function bindSlider(slider, onValue)
	local function beginDrag(input)
		if not isRunning or isMinimized then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if slider.activeInput == nil then
				slider.activeInput = input
				syncDraggableState()
				setSliderFromX(slider, input.Position.X, onValue)
			end
		end
	end

	slider.track.InputBegan:Connect(beginDrag)
	slider.knob.InputBegan:Connect(beginDrag)
end

bindSlider(heightSlider, applyCustomHeight)
bindSlider(speedSlider, applyWalkSpeed)

sliderInputChanged = UserInputService.InputChanged:Connect(function(input)
	if not isRunning then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		if heightSlider.activeInput == input then
			setSliderFromX(heightSlider, input.Position.X, applyCustomHeight)
		elseif speedSlider.activeInput == input then
			setSliderFromX(speedSlider, input.Position.X, applyWalkSpeed)
		end
	end
end)

sliderInputEnded = UserInputService.InputEnded:Connect(function(input)
	if heightSlider.activeInput == input then
		heightSlider.activeInput = nil
	end
	if speedSlider.activeInput == input then
		speedSlider.activeInput = nil
	end
	syncDraggableState()
end)

--------------------------- DUMMY & CHARACTER HELPERS ---------------------------
local function destroyDummy()
	clearTable(dummyParts)
	if dummyModel then
		pcall(function()
			dummyModel:Destroy()
		end)
		dummyModel = nil
	end
end

local function makeDummyPart(parent, name, size, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = GHOST_TRANSPARENCY
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function createDefaultDummy(hum)
	destroyDummy()

	local model = Instance.new("Model")
	model.Name = "SkySyncDefaultDummy"

	local isR15 = hum and hum.RigType == Enum.HumanoidRigType.R15
	dummyRigType = isR15 and "R15" or "R6"

	local torsoCol = Color3.fromRGB(70, 145, 220)
	local limbCol = Color3.fromRGB(190, 210, 235)
	local headCol = Color3.fromRGB(235, 210, 175)

	if isR15 then
		dummyParts.UpperTorso = makeDummyPart(model, "UpperTorso", Vector3.new(2, 1.6, 1), torsoCol)
		dummyParts.LowerTorso = makeDummyPart(model, "LowerTorso", Vector3.new(2, 0.4, 1), torsoCol)
		dummyParts.Head = makeDummyPart(model, "Head", Vector3.new(1.2, 1.2, 1.2), headCol)
		dummyParts.LeftUpperArm = makeDummyPart(model, "LeftUpperArm", Vector3.new(1, 1.1, 1), limbCol)
		dummyParts.LeftLowerArm = makeDummyPart(model, "LeftLowerArm", Vector3.new(1, 0.9, 1), limbCol)
		dummyParts.RightUpperArm = makeDummyPart(model, "RightUpperArm", Vector3.new(1, 1.1, 1), limbCol)
		dummyParts.RightLowerArm = makeDummyPart(model, "RightLowerArm", Vector3.new(1, 0.9, 1), limbCol)
		dummyParts.LeftUpperLeg = makeDummyPart(model, "LeftUpperLeg", Vector3.new(1, 1.1, 1), limbCol)
		dummyParts.LeftLowerLeg = makeDummyPart(model, "LeftLowerLeg", Vector3.new(1, 0.9, 1), limbCol)
		dummyParts.RightUpperLeg = makeDummyPart(model, "RightUpperLeg", Vector3.new(1, 1.1, 1), limbCol)
		dummyParts.RightLowerLeg = makeDummyPart(model, "RightLowerLeg", Vector3.new(1, 0.9, 1), limbCol)
		model.PrimaryPart = dummyParts.UpperTorso
	else
		dummyParts.Torso = makeDummyPart(model, "Torso", Vector3.new(2, 2, 1), torsoCol)
		dummyParts.Head = makeDummyPart(model, "Head", Vector3.new(1.2, 1.2, 1.2), headCol)
		dummyParts.LeftArm = makeDummyPart(model, "LeftArm", Vector3.new(1, 2, 1), limbCol)
		dummyParts.RightArm = makeDummyPart(model, "RightArm", Vector3.new(1, 2, 1), limbCol)
		dummyParts.LeftLeg = makeDummyPart(model, "LeftLeg", Vector3.new(1, 2, 1), limbCol)
		dummyParts.RightLeg = makeDummyPart(model, "RightLeg", Vector3.new(1, 2, 1), limbCol)
		model.PrimaryPart = dummyParts.Torso
	end

	pcall(function()
		local hl = Instance.new("Highlight")
		hl.Name = "DummyOutline"
		hl.FillColor = GHOST_OUTLINE_COLOR
		hl.FillTransparency = 0.88
		hl.OutlineColor = GHOST_OUTLINE_COLOR
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
	end)

	model.Parent = workspace
	dummyModel = model
	animPhase = 0
end

local function updateDummyAnimation(dt, rootCF, horizSpeed, isAirborne, jumpOffset, groundPos)
	if not dummyModel or not dummyModel.Parent then return end

	local flatLook = Vector3.new(rootCF.LookVector.X, 0, rootCF.LookVector.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end
	local baseCF = CFrame.lookAt(Vector3.zero, flatLook)

	local speedRef = math.max(16, WALK_SPEED)
	local moveRatio = clamp(horizSpeed / speedRef, 0, 1.65)
	if moveRatio > 0.05 and not isAirborne then
		animPhase = animPhase + dt * (8.0 + moveRatio * 9.0)
	else
		animPhase = animPhase + dt * 1.6
	end

	local swing = isAirborne and 0.55 or (math.sin(animPhase) * 0.78 * clamp(moveRatio, 0, 1.25))
	local bob = isAirborne and 0 or (math.abs(math.cos(animPhase)) * 0.16 * clamp(moveRatio, 0, 1.25))

	local footClearance = (dummyRigType == "R15") and 2.55 or 2.15
	local hipOrigin = Vector3.new(0, footClearance + jumpOffset + bob, 0)

	if dummyRigType == "R15" then
		local torsoPos = hipOrigin + Vector3.new(0, 1.1, 0)
		local lowerPos = hipOrigin + Vector3.new(0, 0.2, 0)
		local headPos = torsoPos + Vector3.new(0, 1.4, 0)

		dummyParts.LowerTorso.CFrame = CFrame.new(lowerPos) * baseCF
		dummyParts.UpperTorso.CFrame = CFrame.new(torsoPos) * baseCF * CFrame.Angles(swing * 0.08, 0, 0)
		dummyParts.Head.CFrame = CFrame.new(headPos) * baseCF

		local armSwing = isAirborne and -1.1 or -swing
		local legSwing = isAirborne and 0.45 or swing

		local lUpper = CFrame.new(torsoPos + (baseCF.RightVector * -1.5) + Vector3.new(0, 0.25, 0)) * baseCF * CFrame.Angles(armSwing, 0, 0)
		dummyParts.LeftUpperArm.CFrame = lUpper
		dummyParts.LeftLowerArm.CFrame = lUpper * CFrame.new(0, -0.95, 0) * CFrame.Angles(math.max(-0.6, armSwing * 0.4), 0, 0)

		local rUpper = CFrame.new(torsoPos + (baseCF.RightVector * 1.5) + Vector3.new(0, 0.25, 0)) * baseCF * CFrame.Angles(-armSwing, 0, 0)
		dummyParts.RightUpperArm.CFrame = rUpper
		dummyParts.RightLowerArm.CFrame = rUpper * CFrame.new(0, -0.95, 0) * CFrame.Angles(math.max(-0.6, -armSwing * 0.4), 0, 0)

		local lLeg = CFrame.new(lowerPos + (baseCF.RightVector * -0.52) + Vector3.new(0, -0.5, 0)) * baseCF * CFrame.Angles(legSwing, 0, 0)
		dummyParts.LeftUpperLeg.CFrame = lLeg
		dummyParts.LeftLowerLeg.CFrame = lLeg * CFrame.new(0, -0.95, 0) * CFrame.Angles(math.abs(legSwing) * 0.25, 0, 0)

		local rLeg = CFrame.new(lowerPos + (baseCF.RightVector * 0.52) + Vector3.new(0, -0.5, 0)) * baseCF * CFrame.Angles(-legSwing, 0, 0)
		dummyParts.RightUpperLeg.CFrame = rLeg
		dummyParts.RightLowerLeg.CFrame = rLeg * CFrame.new(0, -0.95, 0) * CFrame.Angles(math.abs(-legSwing) * 0.25, 0, 0)
	else
		local torsoPos = hipOrigin + Vector3.new(0, 1.0, 0)
		local headPos = torsoPos + Vector3.new(0, 1.6, 0)
		local armSwing = isAirborne and -1.15 or -swing
		local legSwing = isAirborne and 0.45 or swing

		dummyParts.Torso.CFrame = CFrame.new(torsoPos) * baseCF * CFrame.Angles(swing * 0.06, 0, 0)
		dummyParts.Head.CFrame = CFrame.new(headPos) * baseCF
		dummyParts.LeftArm.CFrame = CFrame.new(torsoPos + (baseCF.RightVector * -1.5)) * baseCF * CFrame.Angles(armSwing, 0, 0)
		dummyParts.RightArm.CFrame = CFrame.new(torsoPos + (baseCF.RightVector * 1.5)) * baseCF * CFrame.Angles(-armSwing, 0, 0)
		dummyParts.LeftLeg.CFrame = CFrame.new(hipOrigin + (baseCF.RightVector * -0.5) + Vector3.new(0, -1.0, 0)) * baseCF * CFrame.Angles(legSwing, 0, 0)
		dummyParts.RightLeg.CFrame = CFrame.new(hipOrigin + (baseCF.RightVector * 0.5) + Vector3.new(0, -1.0, 0)) * baseCF * CFrame.Angles(-legSwing, 0, 0)
	end

	local minFloorY = groundPos.Y + 0.08
	local lowestOffset = 0
	for _, part in pairs(dummyParts) do
		if part and part.Parent then
			local bottomY = part.Position.Y - (part.Size.Y * 0.5)
			if bottomY < lowestOffset then
				lowestOffset = bottomY
			end
		end
	end

	local liftFix = 0
	if (groundPos.Y + lowestOffset) < minFloorY then
		liftFix = minFloorY - (groundPos.Y + lowestOffset)
	end

	local finalOrigin = groundPos + Vector3.new(0, liftFix, 0)
	for _, part in pairs(dummyParts) do
		if part and part.Parent then
			part.CFrame = part.CFrame + finalOrigin
		end
	end
end

local function stopEmote()
	if activeTrack then
		pcall(function()
			activeTrack:Stop()
			activeTrack:Destroy()
		end)
		activeTrack = nil
	end
end

local function playEmote(hum)
	stopEmote()
	if not hum or EMOTE_ANIM_ID == "" then return end
	pcall(function()
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		local anim = Instance.new("Animation")
		anim.AnimationId = EMOTE_ANIM_ID
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track:Play()
		activeTrack = track
	end)
end

local function restoreNoclip()
	for part, oldVal in pairs(savedCanCollide) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = oldVal
			end)
		end
		savedCanCollide[part] = nil
	end
end

local function applyNoclip(char, enable)
	if not enable or not char then
		restoreNoclip()
		return
	end
	for _, obj in ipairs(char:GetDescendants()) do
		if obj:IsA("BasePart") then
			if savedCanCollide[obj] == nil then
				savedCanCollide[obj] = obj.CanCollide
			end
			pcall(function()
				obj.CanCollide = false
			end)
		end
	end
end

local function destroyFloor()
	if floorConn then
		floorConn:Disconnect()
		floorConn = nil
	end
	if skyFloor then
		pcall(function()
			skyFloor:Destroy()
		end)
		skyFloor = nil
	end
	skyFloorY = nil
end

function ensureFloor(yPos, startPos)
	destroyFloor()
	skyFloorY = yPos

	local part = Instance.new("Part")
	part.Name = "SkySyncPOVFloor"
	part.Size = FLOOR_SIZE
	part.Anchored = true
	part.CanCollide = true
	part.Transparency = 1
	part.Position = Vector3.new(startPos.X, yPos, startPos.Z)
	part.Parent = workspace
	skyFloor = part

	floorConn = RunService.Heartbeat:Connect(function()
		if not isRunning or not skyEnabled then return end
		local char, _, root = getCharParts()
		if not char or not root then return end

		if noclipEnabled then
			applyNoclip(char, true)
			local minRootY = skyFloorY + 3.8
			if root.Position.Y < minRootY and root.AssemblyLinearVelocity.Y <= 0 then
				pcall(function()
					root.CFrame = CFrame.new(root.Position.X, minRootY, root.Position.Z) * root.CFrame.Rotation
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
				end)
			end
		end

		if skyFloor and skyFloor.Parent then
			pcall(function()
				skyFloor.Position = Vector3.new(root.Position.X, skyFloorY, root.Position.Z)
			end)
		end
	end)
end

local function isRightSideTouch(pos)
	local cam = workspace.CurrentCamera
	local viewportX = cam and cam.ViewportSize.X or 1280
	return pos.X >= (viewportX * 0.36)
end

local function disconnectCameraInputs()
	if inputConnBegan then inputConnBegan:Disconnect() inputConnBegan = nil end
	if inputConnChanged then inputConnChanged:Disconnect() inputConnChanged = nil end
	if inputConnEnded then inputConnEnded:Disconnect() inputConnEnded = nil end
	clearTable(activeTouches)
	lastPinchDist = nil
	rightMouseDragging = false
	lastMousePos = nil
end

local function connectCameraInputs()
	disconnectCameraInputs()

	inputConnBegan = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not isRunning or not skyEnabled or gameProcessed then return end
		if input.UserInputType == Enum.UserInputType.Touch then
			if isRightSideTouch(input.Position) then
				activeTouches[input] = input.Position
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightMouseDragging = true
			lastMousePos = input.Position
		end
	end)

	inputConnChanged = UserInputService.InputChanged:Connect(function(input)
		if not isRunning or not skyEnabled then return end

		if input.UserInputType == Enum.UserInputType.MouseWheel then
			camDist = clamp(camDist - (input.Position.Z * ZOOM_STEP), MIN_DIST, MAX_DIST)
			return
		end

		if input.UserInputType == Enum.UserInputType.Touch then
			if activeTouches[input] ~= nil then
				local prev = activeTouches[input]
				local curr = input.Position
				local delta = curr - prev
				activeTouches[input] = curr

				local touchesList = {}
				for _, pt in pairs(activeTouches) do
					table.insert(touchesList, pt)
				end

				if #touchesList >= 2 then
					local dNow = (touchesList[1] - touchesList[2]).Magnitude
					if lastPinchDist and lastPinchDist > 1 then
						local pinchDelta = (lastPinchDist - dNow) * 0.085
						camDist = clamp(camDist + pinchDelta, MIN_DIST, MAX_DIST)
					end
					lastPinchDist = dNow
				else
					lastPinchDist = nil
					camYaw = camYaw - (delta.X * TOUCH_SENS)
					camPitch = clamp(camPitch + (delta.Y * TOUCH_SENS), MIN_PITCH, MAX_PITCH)
				end
			end
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and rightMouseDragging then
			if lastMousePos then
				local delta = input.Position - lastMousePos
				camYaw = camYaw - (delta.X * MOUSE_SENS)
				camPitch = clamp(camPitch + (delta.Y * MOUSE_SENS), MIN_PITCH, MAX_PITCH)
			end
			lastMousePos = input.Position
		end
	end)

	inputConnEnded = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			activeTouches[input] = nil
			local count = 0
			for _ in pairs(activeTouches) do
				count = count + 1
			end
			if count < 2 then
				lastPinchDist = nil
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightMouseDragging = false
			lastMousePos = nil
		end
	end)
end

local function buildRaycastIgnore(char)
	local ignore = { char }
	if skyFloor then table.insert(ignore, skyFloor) end
	if dummyModel then table.insert(ignore, dummyModel) end
	if noclipEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				table.insert(ignore, plr.Character)
			end
		end
	end
	return ignore
end

local function raycastGround(char, root, forceResync)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = buildRaycastIgnore(char)

	if lastGroundPos and not forceResync then
		local origin = Vector3.new(root.Position.X, lastGroundPos.Y + 4.8, root.Position.Z)
		local result = workspace:Raycast(origin, Vector3.new(0, -14, 0), params)
		if result then
			lastGroundPos = result.Position
			return result.Position
		end
		local deepOrigin = Vector3.new(root.Position.X, lastGroundPos.Y + 12, root.Position.Z)
		local deepResult = workspace:Raycast(deepOrigin, Vector3.new(0, -64, 0), params)
		if deepResult then
			lastGroundPos = deepResult.Position
			return deepResult.Position
		end
		return Vector3.new(root.Position.X, lastGroundPos.Y, root.Position.Z)
	end

	local originY = (startGroundY or (root.Position.Y - SKY_HEIGHT)) + 16
	local origin = Vector3.new(root.Position.X, originY, root.Position.Z)
	local result = workspace:Raycast(origin, Vector3.new(0, -800, 0), params)
	if result then
		lastGroundPos = result.Position
		return result.Position
	end
	local fallback = Vector3.new(root.Position.X, startGroundY or (root.Position.Y - SKY_HEIGHT), root.Position.Z)
	lastGroundPos = fallback
	return fallback
end

local function resolveGroundWallCollision(char, root, targetPos)
	if noclipEnabled or not lastGroundPos then
		return targetPos
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = buildRaycastIgnore(char)

	local currentXZ = Vector3.new(lastGroundPos.X, targetPos.Y + 1.8, lastGroundPos.Z)
	local desiredXZ = Vector3.new(targetPos.X, targetPos.Y + 1.8, targetPos.Z)
	local moveVec = desiredXZ - currentXZ
	local dist = moveVec.Magnitude
	if dist < 0.02 then
		return targetPos
	end

	local dir = moveVec.Unit
	local hit = workspace:Raycast(currentXZ, dir * (dist + 1.1), params)
	if hit and hit.Normal.Y < 0.55 then
		local safePos = hit.Position - (dir * 1.35)
		local deltaBack = safePos - desiredXZ
		local clampedDelta = Vector3.new(
			clamp(deltaBack.X, -3.5, 3.5),
			0,
			clamp(deltaBack.Z, -3.5, 3.5)
		)
		pcall(function()
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(0, math.max(0, v.Y), 0)
			root.CFrame = root.CFrame + clampedDelta
		end)
		local finalXZ = currentXZ + (desiredXZ - currentXZ) + clampedDelta
		return Vector3.new(finalXZ.X, targetPos.Y, finalXZ.Z)
	end

	return targetPos
end

local function stopCameraSync(hum)
	disconnectCameraInputs()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end

	local cam = workspace.CurrentCamera
	if cam then
		pcall(function()
			cam.CameraType = savedCamType or Enum.CameraType.Custom
			if hum and hum.Parent then
				cam.CameraSubject = hum
			elseif savedCamSubject and savedCamSubject.Parent then
				cam.CameraSubject = savedCamSubject
			end
			if savedMinZoom then LocalPlayer.CameraMinZoomDistance = savedMinZoom end
			if savedMaxZoom then LocalPlayer.CameraMaxZoomDistance = savedMaxZoom end
		end)
	end
	savedCamType = nil
	savedCamSubject = nil
	savedMinZoom = nil
	savedMaxZoom = nil
end

local function startCameraSync(root)
	local cam = workspace.CurrentCamera
	if not cam then return end

	if not savedCamType then
		savedCamType = cam.CameraType
		savedCamSubject = cam.CameraSubject
		savedMinZoom = LocalPlayer.CameraMinZoomDistance
		savedMaxZoom = LocalPlayer.CameraMaxZoomDistance
	end

	if root then
		local lv = root.CFrame.LookVector
		camYaw = math.atan2(-lv.X, -lv.Z)
		camPitch = math.rad(14)
		camDist = DEFAULT_DIST
	end

	connectCameraInputs()

	if camConn then
		camConn:Disconnect()
		camConn = nil
	end

	camConn = RunService.RenderStepped:Connect(function(dt)
		if not isRunning or not skyEnabled then return end
		local char, hum, currentRoot = getCharParts()
		local currentCam = workspace.CurrentCamera
		if not char or not currentRoot or not currentCam then return end

		if hum and hum.Health > 0 and hum.WalkSpeed ~= WALK_SPEED then
			pcall(function()
				hum.WalkSpeed = WALK_SPEED
			end)
		end

		local baseRootY = (skyFloorY and (skyFloorY + 3.8)) or (currentRoot.Position.Y)
		local jumpOffset = math.max(0, currentRoot.Position.Y - baseRootY)

		local rawGroundPos = raycastGround(char, currentRoot, false)
		local groundPos = resolveGroundWallCollision(char, currentRoot, rawGroundPos)

		local vel = currentRoot.AssemblyLinearVelocity
		local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local state = hum and hum:GetState()
		local isAirborne = jumpOffset > 0.6
			or state == Enum.HumanoidStateType.Jumping
			or state == Enum.HumanoidStateType.Freefall

		pcall(function()
			updateDummyAnimation(dt, currentRoot.CFrame, horizSpeed, isAirborne, jumpOffset, groundPos)
		end)

		local focusPos
		if peekSky then
			focusPos = currentRoot.Position + Vector3.new(0, 1.5, 0)
		else
			focusPos = groundPos + Vector3.new(0, 2.2 + jumpOffset, 0)
		end

		local cosPitch = math.cos(camPitch)
		local offset = Vector3.new(
			math.sin(camYaw) * cosPitch * camDist,
			math.sin(camPitch) * camDist,
			math.cos(camYaw) * cosPitch * camDist
		)
		local desiredCamPos = focusPos + offset
		local finalCamPos = desiredCamPos

		if not peekSky and not noclipEnabled then
			local wallParams = RaycastParams.new()
			wallParams.FilterType = Enum.RaycastFilterType.Exclude
			wallParams.FilterDescendantsInstances = buildRaycastIgnore(char)

			local dir = desiredCamPos - focusPos
			local hit = workspace:Raycast(focusPos, dir, wallParams)
			if hit then
				finalCamPos = hit.Position - (dir.Unit * 0.4)
			end
		end

		pcall(function()
			currentCam.CameraType = Enum.CameraType.Scriptable
			currentCam.CFrame = CFrame.lookAt(finalCamPos, focusPos)
		end)
	end)
end

local function unanchorChar(char)
	if not char then return end
	for _, obj in ipairs(char:GetDescendants()) do
		if obj:IsA("BasePart") then
			pcall(function()
				obj.Anchored = false
			end)
		end
	end
end

local function applySkySync(enable, dropToLastGround)
	local char, hum, root = getCharParts()
	if not char or not root then return end

	if enable then
		startGroundY = root.Position.Y
		lastGroundPos = root.Position
		if hum and savedWalkSpeed == nil then
			savedWalkSpeed = clamp(hum.WalkSpeed, 8, MAX_SPEED)
		end
		createDefaultDummy(hum)
		unanchorChar(char)
		if hum then
			pcall(function()
				hum.PlatformStand = false
				hum.WalkSpeed = WALK_SPEED
			end)
		end

		local targetPos = root.Position + Vector3.new(0, SKY_HEIGHT, 0)
		ensureFloor(targetPos.Y - 4.2, targetPos)
		applyNoclip(char, noclipEnabled)

		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(targetPos, targetPos + root.CFrame.LookVector)
		end)

		startCameraSync(root)
		playEmote(hum)
	else
		local targetReturnGround = (dropToLastGround and lastGroundPos) or raycastGround(char, root, false)
		peekSky = false
		stopEmote()
		stopCameraSync(hum)
		destroyFloor()
		destroyDummy()
		restoreNoclip()
		restoreWalkSpeed()

		local returnPos = targetReturnGround + Vector3.new(0, 3.2, 0)
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(returnPos, returnPos + root.CFrame.LookVector)
		end)
		startGroundY = nil
		lastGroundPos = nil
	end
end

--------------------------- EVENTS ---------------------------
themeBtn.MouseButton1Click:Connect(function()
	if not isRunning then return end
	currentTheme = (currentTheme == "hud") and "light" or "hud"
	updateButtons()
end)

toggleBtn.MouseButton1Click:Connect(function()
	if not isRunning then return end
	skyEnabled = not skyEnabled
	updateButtons()
	applySkySync(skyEnabled, false)
end)

minBtn.MouseButton1Click:Connect(function()
	if not isRunning then return end
	isMinimized = true
	heightSlider.activeInput = nil
	speedSlider.activeInput = nil
	syncDraggableState()
	updateButtons()
end)

miniClickBtn.MouseButton1Click:Connect(function()
	if not isRunning then return end
	isMinimized = false
	updateButtons()
end)

resyncBtn.MouseButton1Click:Connect(function()
	if not isRunning or not skyEnabled then return end
	local char, _, root = getCharParts()
	if char and root then
		lastGroundPos = nil
		raycastGround(char, root, true)
		resyncBtn.Text = "OK"
		task.delay(0.6, function()
			if resyncBtn and resyncBtn.Parent then
				resyncBtn.Text = "Re-Sync"
			end
		end)
	end
end)

dropBtn.MouseButton1Click:Connect(function()
	if not isRunning or not skyEnabled then return end
	skyEnabled = false
	updateButtons()
	applySkySync(false, true)
end)

noclipBtn.MouseButton1Click:Connect(function()
	noclipEnabled = not noclipEnabled
	local char = LocalPlayer.Character
	if skyEnabled then
		applyNoclip(char, noclipEnabled)
	else
		restoreNoclip()
	end
	updateButtons()
end)

peekBtn.MouseButton1Click:Connect(function()
	if not skyEnabled then return end
	peekSky = not peekSky
	updateButtons()
end)

charConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
	skyEnabled = false
	peekSky = false
	savedWalkSpeed = nil
	startGroundY = nil
	lastGroundPos = nil
	heightSlider.activeInput = nil
	speedSlider.activeInput = nil
	syncDraggableState()
	stopEmote()
	destroyFloor()
	destroyDummy()
	restoreNoclip()
	local hum = newChar:WaitForChild("Humanoid", 5)
	stopCameraSync(hum)
	task.wait(0.2)
	if isRunning then
		updateButtons()
	end
end)

local function cleanup()
	if not isRunning then return end
	isRunning = false
	setIconSpin(false)
	heightSlider.activeInput = nil
	speedSlider.activeInput = nil
	local _, hum = getCharParts()
	if skyEnabled then
		skyEnabled = false
		applySkySync(false, true)
	else
		peekSky = false
		stopEmote()
		stopCameraSync(hum)
		destroyFloor()
		destroyDummy()
		restoreNoclip()
		restoreWalkSpeed()
	end
	if sliderInputChanged then
		sliderInputChanged:Disconnect()
		sliderInputChanged = nil
	end
	if sliderInputEnded then
		sliderInputEnded:Disconnect()
		sliderInputEnded = nil
	end
	if charConn then
		charConn:Disconnect()
		charConn = nil
	end
end

closeBtn.MouseButton1Click:Connect(function()
	cleanup()
	gui:Destroy()
end)

gui.Destroying:Connect(cleanup)
updateButtons()
