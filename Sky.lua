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

-- Main Panel (Bertekstur Metallic + Grid Ringan)
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 238, 0, 290)
main.Position = UDim2.new(0, 20, 0, 120)
main.BackgroundColor3 = Color3.fromRGB(16, 19, 29)
main.BackgroundTransparency = 0.08
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 35, 56)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(15, 18, 28)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 24, 34)),
})
mainGrad.Rotation = 135
mainGrad.Parent = main

local mainStroke = Instance.new("UIStroke")
mainStroke.Thickness = 1.4
mainStroke.Color = Color3.fromRGB(0, 225, 255)
mainStroke.Transparency = 0.35
mainStroke.Parent = main

-- Tekstur scanline / garis diagonal tipis (statis, 0 lag)
local textureLayer = Instance.new("Frame")
textureLayer.Size = UDim2.new(1, 0, 1, 0)
textureLayer.BackgroundTransparency = 1
textureLayer.ZIndex = 0
textureLayer.Parent = main

for i = 1, 8 do
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(1.5, 0, 0, 1)
	stripe.Position = UDim2.new(-0.25, 0, (i / 9), 0)
	stripe.BackgroundColor3 = Color3.fromRGB(0, 235, 255)
	stripe.BackgroundTransparency = 0.92
	stripe.BorderSizePixel = 0
	stripe.ZIndex = 0
	stripe.Parent = textureLayer
end

-- Accent glow bar atas
local topAccent = Instance.new("Frame")
topAccent.Size = UDim2.new(1, -24, 0, 2)
topAccent.Position = UDim2.new(0, 12, 0, 0)
topAccent.BackgroundColor3 = Color3.fromRGB(0, 240, 255)
topAccent.BorderSizePixel = 0
topAccent.ZIndex = 2
topAccent.Parent = main
local topAccentGrad = Instance.new("UIGradient")
topAccentGrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0.1),
	NumberSequenceKeypoint.new(1, 1),
})
topAccentGrad.Parent = topAccent

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -66, 0, 28)
title.Position = UDim2.new(0, 12, 0, 6)
title.BackgroundTransparency = 1
title.Text = "SKY SYNC POV"
title.TextColor3 = Color3.fromRGB(220, 248, 255)
title.Font = Enum.Font.GothamBlack
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = main

local function styleMiniHeaderBtn(btn, bgColor)
	btn.BackgroundColor3 = bgColor
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.BorderSizePixel = 0
	btn.ZIndex = 3
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(255, 255, 255)
	s.Transparency = 0.78
	s.Thickness = 1
	s.Parent = btn
end

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 24, 0, 24)
minBtn.Position = UDim2.new(1, -56, 0, 8)
minBtn.Text = "-"
minBtn.TextSize = 14
minBtn.Parent = main
styleMiniHeaderBtn(minBtn, Color3.fromRGB(48, 62, 88))

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -29, 0, 8)
closeBtn.Text = "X"
closeBtn.TextSize = 11
closeBtn.Parent = main
styleMiniHeaderBtn(closeBtn, Color3.fromRGB(165, 48, 62))

-- Garis pemisah header
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -20, 0, 1)
divider.Position = UDim2.new(0, 10, 0, 36)
divider.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
divider.BackgroundTransparency = 0.78
divider.BorderSizePixel = 0
divider.ZIndex = 2
divider.Parent = main

local function applyBtnStyle(btn, bg, strokeCol)
	btn.BackgroundColor3 = bg
	btn.BorderSizePixel = 0
	btn.ZIndex = 2
	local grad = btn:FindFirstChildOfClass("UIGradient")
	if not grad then
		grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 195, 215)),
		})
		grad.Parent = btn
	end
	local st = btn:FindFirstChildOfClass("UIStroke")
	if not st then
		st = Instance.new("UIStroke")
		st.Thickness = 1
		st.Parent = btn
	end
	st.Color = strokeCol or Color3.fromRGB(0, 230, 255)
	st.Transparency = 0.6
end

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 35)
toggleBtn.Position = UDim2.new(0, 10, 0, 44)
toggleBtn.Text = "OFF"
toggleBtn.TextColor3 = Color3.new(1, 1, 1)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.Parent = main
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 9)
applyBtnStyle(toggleBtn, Color3.fromRGB(145, 46, 58), Color3.fromRGB(255, 110, 125))

local function createSlider(parent, yPos, labelText, minVal, maxVal, initialVal, suffix)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, -20, 0, 46)
	container.Position = UDim2.new(0, 10, 0, yPos)
	container.BackgroundTransparency = 1
	container.ZIndex = 2
	container.Parent = parent

	local topRow = Instance.new("Frame")
	topRow.Size = UDim2.new(1, 0, 0, 18)
	topRow.BackgroundTransparency = 1
	topRow.ZIndex = 2
	topRow.Parent = container

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.55, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(205, 220, 238)
	lbl.Font = Enum.Font.GothamSemibold
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 2
	lbl.Parent = topRow

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0.45, 0, 1, 0)
	valLbl.Position = UDim2.new(0.55, 0, 0, 0)
	valLbl.BackgroundTransparency = 1
	valLbl.Text = tostring(initialVal) .. (suffix or "")
	valLbl.TextColor3 = Color3.fromRGB(95, 240, 255)
	valLbl.Font = Enum.Font.GothamBold
	valLbl.TextSize = 11
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.ZIndex = 2
	valLbl.Parent = topRow

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 11)
	track.Position = UDim2.new(0, 0, 0, 25)
	track.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	track.BorderSizePixel = 0
	track.Active = true
	track.ZIndex = 2
	track.Parent = container
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local tStroke = Instance.new("UIStroke")
	tStroke.Color = Color3.fromRGB(0, 195, 225)
	tStroke.Transparency = 0.72
	tStroke.Thickness = 1
	tStroke.Parent = track

	local ratio = clamp((initialVal - minVal) / (maxVal - minVal), 0, 1)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(ratio, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(0, 210, 245)
	fill.BorderSizePixel = 0
	fill.ZIndex = 2
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local fillGrad = Instance.new("UIGradient")
	fillGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 130, 215)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 250, 255)),
	})
	fillGrad.Parent = fill

	local knob = Instance.new("TextButton")
	knob.Size = UDim2.new(0, 19, 0, 19)
	knob.Position = UDim2.new(ratio, -9, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(238, 250, 255)
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.ZIndex = 3
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local kStroke = Instance.new("UIStroke")
	kStroke.Color = Color3.fromRGB(0, 225, 255)
	kStroke.Thickness = 1.6
	kStroke.Parent = knob

	return {
		track = track,
		fill = fill,
		knob = knob,
		valLbl = valLbl,
		minVal = minVal,
		maxVal = maxVal,
		suffix = suffix or "",
		activeInput = nil,
	}
end

local heightSlider = createSlider(main, 86, "Tinggi", MIN_HEIGHT, MAX_HEIGHT, SKY_HEIGHT, "m")
local speedSlider = createSlider(main, 136, "Speed", MIN_SPEED, MAX_SPEED, WALK_SPEED, "")

local subRow = Instance.new("Frame")
subRow.Size = UDim2.new(1, -20, 0, 32)
subRow.Position = UDim2.new(0, 10, 0, 194)
subRow.BackgroundTransparency = 1
subRow.ZIndex = 2
subRow.Parent = main

local noclipBtn = Instance.new("TextButton")
noclipBtn.Size = UDim2.new(0.49, -2, 1, 0)
noclipBtn.Text = "NoClip: ON"
noclipBtn.TextColor3 = Color3.new(1, 1, 1)
noclipBtn.Font = Enum.Font.GothamBold
noclipBtn.TextSize = 11
noclipBtn.Parent = subRow
Instance.new("UICorner", noclipBtn).CornerRadius = UDim.new(0, 8)
applyBtnStyle(noclipBtn, Color3.fromRGB(36, 112, 175), Color3.fromRGB(90, 200, 255))

local peekBtn = Instance.new("TextButton")
peekBtn.Size = UDim2.new(0.49, -2, 1, 0)
peekBtn.Position = UDim2.new(0.51, 2, 0, 0)
peekBtn.Text = "Peek: OFF"
peekBtn.TextColor3 = Color3.new(1, 1, 1)
peekBtn.Font = Enum.Font.GothamBold
peekBtn.TextSize = 11
peekBtn.Parent = subRow
Instance.new("UICorner", peekBtn).CornerRadius = UDim.new(0, 8)
applyBtnStyle(peekBtn, Color3.fromRGB(48, 52, 72), Color3.fromRGB(120, 135, 175))

local actionRow = Instance.new("Frame")
actionRow.Size = UDim2.new(1, -20, 0, 34)
actionRow.Position = UDim2.new(0, 10, 0, 236)
actionRow.BackgroundTransparency = 1
actionRow.ZIndex = 2
actionRow.Parent = main

local resyncBtn = Instance.new("TextButton")
resyncBtn.Size = UDim2.new(0.49, -2, 1, 0)
resyncBtn.Text = "Re-Sync"
resyncBtn.TextColor3 = Color3.new(1, 1, 1)
resyncBtn.Font = Enum.Font.GothamBold
resyncBtn.TextSize = 11
resyncBtn.Parent = actionRow
Instance.new("UICorner", resyncBtn).CornerRadius = UDim.new(0, 8)
applyBtnStyle(resyncBtn, Color3.fromRGB(48, 84, 128), Color3.fromRGB(100, 175, 255))

local dropBtn = Instance.new("TextButton")
dropBtn.Size = UDim2.new(0.49, -2, 1, 0)
dropBtn.Position = UDim2.new(0.51, 2, 0, 0)
dropBtn.Text = "Drop Here"
dropBtn.TextColor3 = Color3.new(1, 1, 1)
dropBtn.Font = Enum.Font.GothamBold
dropBtn.TextSize = 11
dropBtn.Parent = actionRow
Instance.new("UICorner", dropBtn).CornerRadius = UDim.new(0, 8)
applyBtnStyle(dropBtn, Color3.fromRGB(142, 84, 34), Color3.fromRGB(255, 180, 90))

--------------------------- FLOATING 3D LOGO (MINIMIZE) ---------------------------
local miniIcon = Instance.new("Frame")
miniIcon.Name = "SkySyncMini3D"
miniIcon.Size = UDim2.new(0, 56, 0, 56)
miniIcon.Position = UDim2.new(0, 24, 0, 130)
miniIcon.BackgroundColor3 = Color3.fromRGB(14, 20, 32)
miniIcon.BackgroundTransparency = 0.12
miniIcon.BorderSizePixel = 0
miniIcon.Active = true
miniIcon.Draggable = true
miniIcon.Visible = false
miniIcon.Parent = gui
Instance.new("UICorner", miniIcon).CornerRadius = UDim.new(1, 0)

local miniStroke = Instance.new("UIStroke")
miniStroke.Thickness = 1.8
miniStroke.Color = Color3.fromRGB(0, 235, 255)
miniStroke.Transparency = 0.2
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

-- Logo 3D ringan: Inti kristal + cincin orbit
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
ringPart.Color = Color3.fromRGB(120, 90, 255)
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

local function updateButtons()
	if skyEnabled then
		toggleBtn.Text = "ON (Sync Sky)"
		applyBtnStyle(toggleBtn, Color3.fromRGB(28, 152, 86), Color3.fromRGB(90, 255, 165))
	else
		toggleBtn.Text = "OFF"
		applyBtnStyle(toggleBtn, Color3.fromRGB(145, 46, 58), Color3.fromRGB(255, 110, 125))
	end

	if noclipEnabled then
		noclipBtn.Text = "NoClip: ON"
		applyBtnStyle(noclipBtn, Color3.fromRGB(36, 112, 175), Color3.fromRGB(90, 200, 255))
	else
		noclipBtn.Text = "NoClip: OFF"
		applyBtnStyle(noclipBtn, Color3.fromRGB(48, 52, 72), Color3.fromRGB(120, 135, 175))
	end

	if peekSky then
		peekBtn.Text = "Peek: SKY"
		applyBtnStyle(peekBtn, Color3.fromRGB(168, 112, 34), Color3.fromRGB(255, 205, 110))
	else
		peekBtn.Text = "Peek: OFF"
		applyBtnStyle(peekBtn, Color3.fromRGB(48, 52, 72), Color3.fromRGB(120, 135, 175))
	end

	main.Visible = not isMinimized
	miniIcon.Visible = isMinimized
	setIconSpin(isMinimized)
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
