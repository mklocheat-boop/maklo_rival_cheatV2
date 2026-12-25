--[[
    ┌──────────────────────────────────────────┐
    │  maklo  ·  Rivals  ·  v2.3               │
    │  menu key: LEFT ALT                      │
    └──────────────────────────────────────────┘
]]
print("[maklo] boot start")

if type(_G.__makloUnload) == "function" then pcall(_G.__makloUnload) end

local function showError(msg)
	warn("[maklo] " .. tostring(msg))
	local parent
	pcall(function() parent = gethui() end)
	if not parent then
		local okc = pcall(function() parent = game:GetService("CoreGui") end)
		if not okc or not parent then
			local lp = game:GetService("Players").LocalPlayer
			parent = lp and lp:FindFirstChild("PlayerGui") or game:GetService("CoreGui")
		end
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "maklo_error"; sg.ResetOnSpawn = false; sg.DisplayOrder = 999
	pcall(function() sg.Parent = parent end)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(520, 120)
	f.Position = UDim2.new(0.5, -260, 0, 60)
	f.BackgroundColor3 = Color3.fromRGB(24, 12, 14)
	f.BorderSizePixel = 0
	f.Parent = sg
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = f
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 1, -24); t.Position = UDim2.fromOffset(12, 12)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Code; t.TextSize = 13
	t.TextColor3 = Color3.fromRGB(255, 120, 120)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.TextWrapped = true
	t.Text = "maklo failed to load:\n\n" .. tostring(msg)
	t.Parent = f
end

local ok, err = pcall(function()

	local Players      = game:GetService("Players")
	local RunService   = game:GetService("RunService")
	local UIS          = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")
	local Lighting     = game:GetService("Lighting")
	local CoreGui      = game:GetService("CoreGui")
	local WS           = game:GetService("Workspace")
	local HS           = game:GetService("HttpService")

	local VIM, VU
	pcall(function() VIM = game:GetService("VirtualInputManager") end)
	pcall(function() VU = game:GetService("VirtualUser") end)

	if not game:IsLoaded() then game.Loaded:Wait() end

	local LP = Players.LocalPlayer
	local t0 = os.clock()
	while not LP and os.clock() - t0 < 15 do task.wait(0.1); LP = Players.LocalPlayer end
	if not LP then error("LocalPlayer is nil - join a game, then execute") end

	local Camera = WS.CurrentCamera

	local ACCENT  = Color3.fromRGB(124, 92, 255)
	local ACCENT2 = Color3.fromRGB(86, 214, 255)
	local BG      = Color3.fromRGB(10, 11, 16)
	local BG2     = Color3.fromRGB(17, 19, 26)
	local BG3     = Color3.fromRGB(27, 30, 39)
	local LINE    = Color3.fromRGB(38, 42, 54)
	local IDLE    = Color3.fromRGB(110, 116, 132)
	local TXT     = Color3.fromRGB(240, 242, 248)
	local SUB     = Color3.fromRGB(136, 142, 158)
	local DIR     = "maklo"

	local hasDrawing = pcall(function()
		local d = Drawing.new("Line"); d:Remove()
	end)

	local PALETTE = {
		"#FFFFFF", "#FF5A5A", "#FF9F43", "#FFD93D", "#5AFF8A", "#3DFFD1",
		"#56D6FF", "#5A8AFF", "#B05AFF", "#FF5AD1", "#B0B7C9", "#000000",
	}

	local COLOR_KEYS = { "BoxColor", "NameColor", "HealthColor", "DistColor", "TracerColor", "SkelColor", "ChamsColor" }

	local Config = {
		MenuKey = "LeftAlt",
		Aim = {
			Enabled = false, Key = "LeftAlt", Mode = "Hold", Part = "Head",
			Smooth = 0.30, FOV = 140, VisibleOnly = true, TeamCheck = true,
			Prediction = 0.14, AutoFire = false, FireRate = 0.10, FOVCircle = true,
			Sticky = true,
		},
		Vis = {
			Enabled = false, Box = true, Name = true, Health = true, Distance = true,
			Tracer = true, Skeleton = false, Chams = false, Fullbright = false,
			NoFog = false, Crosshair = true, MaxDist = 600, UseTeamColor = false,
			BoxColor = "#FFFFFF", NameColor = "#FFFFFF", HealthColor = "#5AFF8A",
			DistColor = "#B0B7C9", TracerColor = "#56D6FF", SkelColor = "#FFFFFF",
			ChamsColor = "#B05AFF",
		},
		Misc = {
			InfJump = false, Speed = 16, JumpPower = 50, Fly = false, FlySpeed = 70,
			Noclip = false, AntiAFK = true, AutoAbility = false, Watermark = true,
			FloatBtn = true, AutoSave = true,
		},
	}

	local Colors = {}
	local function hexToColor(h)
		h = tostring(h or "#FFFFFF"):gsub("#", "")
		if #h < 6 then h = "FFFFFF" end
		return Color3.fromRGB(
			tonumber(h:sub(1, 2), 16) or 255,
			tonumber(h:sub(3, 4), 16) or 255,
			tonumber(h:sub(5, 6), 16) or 255
		)
	end
	local function refreshColors()
		for _, k in ipairs(COLOR_KEYS) do
			Colors[k] = hexToColor(Config.Vis[k])
		end
	end
	refreshColors()

	local aimActive = false
	local listeningKey = false
	local conns = {}
	local espObjects = {}
	local origLighting = {}
	local unload
	local pages = {}
	local activeDropdown

	-- נעילת מטרה
	local lockPlr, lockPart = nil, nil
	local function resetLock() lockPlr, lockPart = nil, nil end

	local function bind(sig, fn)
		local c = sig:Connect(fn); table.insert(conns, c); return c
	end

	local function inst(class, props)
		local o = Instance.new(class)
		local parent = props and props.Parent
		if props then
			for k, v in pairs(props) do
				if k ~= "Parent" then pcall(function() o[k] = v end) end
			end
		end
		o.Parent = parent
		return o
	end

	local function corner(o, r)
		inst("UICorner", { CornerRadius = UDim.new(0, r or 6), Parent = o })
	end
	local function stroke(o, c, t, trans)
		local s = inst("UIStroke", { Color = c or LINE, Thickness = t or 1, Parent = o })
		if trans then s.Transparency = trans end
		return s
	end
	local function grad(o, c1, c2, rot)
		return inst("UIGradient", { Parent = o, Rotation = rot or 0, Color = ColorSequence.new(c1, c2) })
	end

	local function getChar() return LP.Character end
	local function getHum()
		local c = getChar(); return c and c:FindFirstChildOfClass("Humanoid")
	end
	local function getRoot()
		local c = getChar(); return c and (c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart)
	end
	local function dist3(a, b) return (a - b).Magnitude end
	local function inFFA()
		local t = LP.Team
		return t ~= nil and t.Name:lower():find("ffa") ~= nil
	end

	local function screenCenter()
		local vp = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
		return Vector2.new(vp.X / 2, vp.Y / 2)
	end

	local function project(pos)
		local cam = Camera
		if not cam then return nil end
		if cam.CFrame.LookVector:Dot(pos - cam.CFrame.Position) <= 0 then return nil end
		local sp, onScreen = cam:WorldToViewportPoint(pos)
		if not onScreen or sp.Z <= 0 then return nil end
		return Vector2.new(sp.X, sp.Y)
	end

	local function resolveParent()
		local candidates = {}
		table.insert(candidates, function() local o, h = pcall(gethui); if o and h then return h end end)
		table.insert(candidates, function() return CoreGui end)
		table.insert(candidates, function() return LP:WaitForChild("PlayerGui", 5) end)
		for _, f in ipairs(candidates) do
			local o, res = pcall(f)
			if o and res then
				local probe = Instance.new("ScreenGui")
				local okp = pcall(function() probe.Parent = res end)
				if okp and probe.Parent then probe:Destroy(); return res end
				probe:Destroy()
			end
		end
		return nil
	end

	local guiParent = resolveParent()
	if not guiParent then error("no writable GUI parent") end
	pcall(function()
		for _, ch in ipairs(guiParent:GetChildren()) do
			if ch.Name == "maklo" then ch:Destroy() end
		end
	end)

	local gui = inst("ScreenGui", {
		Name = "maklo", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	gui.Parent = guiParent

	local vp0 = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
	local winW = math.clamp(620, 340, vp0.X - 60)
	local winH = math.clamp(500, 340, vp0.Y - 90)

	-----------------------------------------------------------------
	local root = inst("Frame", {
		Size = UDim2.fromOffset(winW, winH), Position = UDim2.new(0.5, -winW / 2, 0.5, -winH / 2),
		BackgroundTransparency = 1, Parent = gui,
	})

	local shadow = inst("Frame", {
		Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(0, 10),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55,
		BorderSizePixel = 0, Parent = root,
	})
	corner(shadow, 20)

	local main = inst("Frame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BG, BorderSizePixel = 0, Parent = root,
	})
	corner(main, 18)

	local glow = stroke(main, ACCENT, 1.6, 0.45)
	grad(glow, ACCENT, ACCENT2, 35)

	local blob = inst("Frame", {
		Size = UDim2.fromOffset(340, 340), Position = UDim2.new(0, -120, 0, -160),
		BackgroundColor3 = ACCENT, BackgroundTransparency = 0.9, BorderSizePixel = 0, Parent = main,
	})
	corner(blob, 170)
	inst("UIGradient", {
		Parent = blob, Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})

	local topbar = inst("Frame", {
		Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = BG2, BorderSizePixel = 0, Parent = main,
	})
	corner(topbar, 18)
	inst("Frame", { Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -20),
		BackgroundColor3 = BG2, BorderSizePixel = 0, Parent = topbar })
	local accentLine = inst("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = topbar })
	grad(accentLine, ACCENT, ACCENT2, 0)

	local mark = inst("Frame", {
		Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(16, 14),
		BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = topbar,
	})
	corner(mark, 9)
	grad(mark, ACCENT, ACCENT2, 45)
	inst("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
		TextSize = 17, Text = "m", TextColor3 = Color3.new(1, 1, 1), Parent = mark,
	})

	local title = inst("TextLabel", {
		Size = UDim2.fromOffset(140, 22), Position = UDim2.fromOffset(56, 12),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 17,
		Text = "maklo", TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = topbar,
	})
	grad(title, Color3.new(1, 1, 1), ACCENT2, 0)
	inst("TextLabel", {
		Size = UDim2.fromOffset(140, 14), Position = UDim2.fromOffset(57, 32),
		BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 9,
		Text = "RIVALS  ·  V2", TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, Parent = topbar,
	})

	local function titleBtn(txt, offsetX)
		local b = inst("TextButton", {
			Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, offsetX, 0, 16),
			BackgroundColor3 = BG3, BackgroundTransparency = 1, BorderSizePixel = 0,
			Font = Enum.Font.GothamBold, TextSize = 14, Text = txt, TextColor3 = SUB,
			AutoButtonColor = false, Parent = topbar,
		})
		corner(b, 8)
		bind(b.MouseEnter, function()
			TweenService:Create(b, TweenInfo.new(0.15), { BackgroundTransparency = 0, TextColor3 = TXT }):Play()
		end)
		bind(b.MouseLeave, function()
			TweenService:Create(b, TweenInfo.new(0.15), { BackgroundTransparency = 1, TextColor3 = SUB }):Play()
		end)
		return b
	end
	local closeBtn = titleBtn("×", -34)
	local minBtn = titleBtn("—", -64)
	bind(closeBtn.MouseButton1Click, function() root.Visible = false end)
	bind(minBtn.MouseButton1Click, function() root.Visible = false end)

	do
		local dragging, start, startPos
		bind(topbar.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, start, startPos = true, i.Position, root.Position
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - start
				root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		bind(UIS.InputEnded, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	local body = inst("Frame", { Size = UDim2.new(1, 0, 1, -84), Position = UDim2.fromOffset(0, 58),
		BackgroundTransparency = 1, Parent = main })
	local sidebar = inst("Frame", { Size = UDim2.new(0, 152, 1, 0), BackgroundColor3 = BG2,
		BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = body })
	inst("Frame", { Size = UDim2.new(0, 1, 1, -20), Position = UDim2.new(1, 0, 0, 10),
		BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = sidebar })
	inst("TextLabel", {
		Size = UDim2.new(1, -24, 0, 14), Position = UDim2.fromOffset(16, 12),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9,
		Text = "SECTIONS", TextColor3 = Color3.fromRGB(96, 102, 118),
		TextXAlignment = Enum.TextXAlignment.Left, Parent = sidebar,
	})
	local content = inst("Frame", { Size = UDim2.new(1, -152, 1, 0), Position = UDim2.fromOffset(152, 0),
		BackgroundTransparency = 1, Parent = body })

	local footer = inst("Frame", { Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 1, -26),
		BackgroundColor3 = BG2, BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = main })
	inst("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = footer })
	local fpsLbl = inst("TextLabel", { Size = UDim2.fromOffset(70, 26), Position = UDim2.fromOffset(14, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10,
		Text = "0 FPS", TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Left, Parent = footer })
	inst("TextLabel", { Size = UDim2.fromOffset(120, 26), Position = UDim2.new(1, -190, 0, 0),
		BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10,
		Text = "toggle menu", TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Right, Parent = footer })
	local keyPill = inst("Frame", { Size = UDim2.fromOffset(64, 16), Position = UDim2.new(1, -66, 0.5, -8),
		BackgroundColor3 = BG3, BorderSizePixel = 0, Parent = footer })
	corner(keyPill, 5)
	stroke(keyPill, LINE, 1)
	local keyTxt = inst("TextLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 9, Text = "LALT", TextColor3 = TXT, Parent = keyPill })

	-----------------------------------------------------------------
	local floatWrap = inst("Frame", {
		Size = UDim2.fromOffset(42, 42), Position = UDim2.new(0, 14, 0.5, -21),
		BackgroundTransparency = 1, Parent = gui,
	})
	local floatBtn = inst("TextButton", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BG, BorderSizePixel = 0,
		Font = Enum.Font.GothamBlack, TextSize = 17, Text = "m",
		TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Parent = floatWrap,
	})
	corner(floatBtn, 21)
	local fGlow = stroke(floatBtn, ACCENT, 1.6, 0.35)
	grad(fGlow, ACCENT, ACCENT2, 45)

	task.spawn(function()
		local up = true
		while gui.Parent do
			TweenService:Create(fGlow, TweenInfo.new(1.1, Enum.EasingStyle.Sine),
				{ Transparency = up and 0.75 or 0.2 }):Play()
			up = not up
			task.wait(1.1)
		end
	end)

	do
		local dragging, moved, start, startPos
		bind(floatBtn.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, moved, start, startPos = true, false, i.Position, floatWrap.Position
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - start
				if d.Magnitude > 4 then moved = true end
				if moved then
					floatWrap.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				end
			end
		end)
		bind(UIS.InputEnded, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				if dragging and not moved then root.Visible = not root.Visible end
				dragging = false
			end
		end)
	end

	-----------------------------------------------------------------
	local function makeIcon(parent, kind)
		local ico = inst("Frame", {
			Size = UDim2.fromOffset(11, 11), Position = UDim2.fromOffset(12, 11.5),
			BackgroundTransparency = 1, Parent = parent,
		})
		local s = stroke(ico, IDLE, 1.4)
		local fill

		if kind == "circle" then
			corner(ico, 6)
		elseif kind == "diamond" then
			corner(ico, 2); ico.Rotation = 45
		elseif kind == "square" then
			corner(ico, 3)
		elseif kind == "gear" then
			corner(ico, 6)
			fill = inst("Frame", { Size = UDim2.fromOffset(3, 3), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = IDLE,
				BorderSizePixel = 0, Parent = ico })
			corner(fill, 2)
		elseif kind == "dots" then
			for i = 1, 3 do
				local d = inst("Frame", { Size = UDim2.fromOffset(3, 3), Position = UDim2.fromOffset(4, 1 + (i - 1) * 3),
					BackgroundColor3 = IDLE, BorderSizePixel = 0, Parent = ico })
				corner(d, 2)
				if i == 1 then fill = d end
			end
		end
		return ico, s, fill
	end

	local function page(name, iconKind)
		local btn = inst("TextButton", {
			Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 32 + (#pages * 38)),
			BackgroundColor3 = BG3, BackgroundTransparency = 1, BorderSizePixel = 0,
			Font = Enum.Font.GothamMedium, TextSize = 12, Text = name,
			TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, Parent = sidebar,
		})
		corner(btn, 8)
		inst("UIPadding", { PaddingLeft = UDim.new(0, 34), Parent = btn })
		local ico, icoStroke, icoFill = makeIcon(btn, iconKind)
		local bar = inst("Frame", {
			Size = UDim2.fromOffset(2, 14), Position = UDim2.new(0, -10, 0.5, -7),
			BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = btn, Visible = false,
		})
		corner(bar, 1)
		grad(bar, ACCENT, ACCENT2, 90)

		local sf = inst("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = LINE,
			CanvasSize = UDim2.new(1, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false, Parent = content,
		})
		inst("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16), Parent = sf })
		inst("UIListLayout", {
			Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sf,
		})

		local entry = { btn = btn, frame = sf, icoStroke = icoStroke, icoFill = icoFill }
		function entry.select()
			if activeDropdown then activeDropdown(); activeDropdown = nil end
			for _, p in ipairs(pages) do
				p.frame.Visible = false
				p.btn.TextColor3 = SUB
				p.icoStroke.Color = IDLE
				if p.icoFill then p.icoFill.BackgroundColor3 = IDLE end
				p.btn:FindFirstChildOfClass("Frame").Visible = false
				TweenService:Create(p.btn, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
			end
			sf.Visible = true
			btn.TextColor3 = TXT
			icoStroke.Color = ACCENT2
			if icoFill then icoFill.BackgroundColor3 = ACCENT2 end
			bar.Visible = true
			TweenService:Create(btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.15 }):Play()
		end
		bind(btn.MouseButton1Click, entry.select)
		bind(btn.MouseEnter, function()
			if sf.Visible then return end
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.7 }):Play()
			TweenService:Create(icoStroke, TweenInfo.new(0.15), { Color = TXT }):Play()
		end)
		bind(btn.MouseLeave, function()
			if sf.Visible then return end
			TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(icoStroke, TweenInfo.new(0.15), { Color = IDLE }):Play()
		end)
		table.insert(pages, entry)
		return sf, entry.select
	end

	local function card(parent, titleText)
		local f = inst("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = BG2, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = parent,
		})
		corner(f, 10)
		stroke(f, LINE, 1, 0.5)
		inst("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = f })
		inst("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f })

		if titleText then
			local h = inst("Frame", { Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Parent = f })
			local dot = inst("Frame", { Size = UDim2.fromOffset(4, 4), Position = UDim2.new(0, 0, 0.5, -2),
				BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = h })
			corner(dot, 2)
			grad(dot, ACCENT, ACCENT2, 45)
			inst("TextLabel", { Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(10, 0),
				BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9,
				Text = string.upper(titleText), TextColor3 = SUB,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = h })
			local ln = inst("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, 3),
				BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = h })
			inst("UIGradient", {
				Parent = ln,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.3),
					NumberSequenceKeypoint.new(1, 1),
				}),
			})
		end
		return f
	end

	local function row(parent)
		local r = inst("Frame", {
			Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1, BorderSizePixel = 0, Parent = parent,
		})
		corner(r, 6)
		bind(r.MouseEnter, function()
			TweenService:Create(r, TweenInfo.new(0.15), { BackgroundTransparency = 0.96 }):Play()
		end)
		bind(r.MouseLeave, function()
			TweenService:Create(r, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
		end)
		return r
	end

	local function toggle(parent, text, default, cb)
		local r = row(parent)
		inst("TextLabel", { Size = UDim2.new(1, -54, 1, 0), Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = text,
			TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local track = inst("Frame", { Size = UDim2.fromOffset(38, 20), Position = UDim2.new(1, -44, 0.5, -10),
			BackgroundColor3 = BG3, BorderSizePixel = 0, Parent = r })
		corner(track, 10)
		local tGlow = stroke(track, ACCENT, 1, 1)
		local knob = inst("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3),
			BackgroundColor3 = SUB, BorderSizePixel = 0, Parent = track })
		corner(knob, 7)
		local hit = inst("TextButton", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = r })

		local state = default
		local function render(instant)
			local ti = instant and TweenInfo.new(0) or TweenInfo.new(0.18, Enum.EasingStyle.Quad)
			TweenService:Create(track, ti, { BackgroundColor3 = state and ACCENT or BG3 }):Play()
			TweenService:Create(tGlow, ti, { Transparency = state and 0.2 or 1 }):Play()
			TweenService:Create(knob, ti, {
				Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
				BackgroundColor3 = state and Color3.new(1, 1, 1) or SUB }):Play()
		end
		render(true)
		bind(hit.MouseButton1Click, function()
			state = not state
			render()
			cb(state)
		end)
		return r
	end

	local function slider(parent, text, min, max, default, decimals, cb)
		local r = row(parent)
		r.Size = UDim2.new(1, 0, 0, 40)
		inst("TextLabel", { Size = UDim2.new(1, -70, 0, 16), Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = text,
			TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local val = inst("TextLabel", { Size = UDim2.fromOffset(62, 16), Position = UDim2.new(1, -70, 0, 0),
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
			TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
		local track = inst("Frame", { Size = UDim2.new(1, -16, 0, 5), Position = UDim2.new(0, 8, 0, 24),
			BackgroundColor3 = BG3, BorderSizePixel = 0, Parent = r })
		corner(track, 3)
		local fill = inst("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT,
			BorderSizePixel = 0, Parent = track })
		corner(fill, 3)
		grad(fill, ACCENT, ACCENT2, 0)
		local knob = inst("Frame", { Size = UDim2.fromOffset(11, 11), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0, Parent = track })
		corner(knob, 6)
		local kGlow = stroke(knob, ACCENT, 1, 0.4)

		local value = math.clamp(default, min, max)
		local function render()
			local a = math.clamp((value - min) / (max - min), 0, 1)
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			val.Text = string.format("%." .. decimals .. "f", value)
		end
		local function set(v)
			value = math.clamp(v, min, max)
			render(); cb(value)
		end
		render()

		local dragging = false
		local function fromMouse()
			local rel = math.clamp((UIS:GetMouseLocation().X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			set(min + (max - min) * rel)
		end
		bind(track.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true
				TweenService:Create(kGlow, TweenInfo.new(0.15), { Transparency = 0 }):Play()
				fromMouse()
			end
		end)
		bind(UIS.InputChanged, function(i)
			if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then fromMouse() end
		end)
		bind(UIS.InputEnded, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
				dragging = false
				TweenService:Create(kGlow, TweenInfo.new(0.2), { Transparency = 0.4 }):Play()
			end
		end)
		return r
	end

	local function dropdown(parent, text, options, default, cb)
		local r = row(parent)
		local lbl = inst("TextLabel", { Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = text,
			TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local btn = inst("TextButton", { Size = UDim2.fromOffset(108, 22), Position = UDim2.new(1, -118, 0.5, -11),
			BackgroundColor3 = BG3, BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 11,
			Text = default, TextColor3 = TXT, AutoButtonColor = false, Parent = r })
		corner(btn, 6)
		local bStroke = stroke(btn, LINE, 1)
		local chev = inst("TextLabel", { Size = UDim2.fromOffset(14, 22), Position = UDim2.new(1, -22, 0, 0),
			BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10, Text = "v",
			TextColor3 = SUB, Parent = btn })

		local list = inst("Frame", { Size = UDim2.new(0, 108, 0, 0), Position = UDim2.new(1, -118, 0, 26),
			BackgroundColor3 = BG2, BorderSizePixel = 0, Visible = false, ZIndex = 5,
			AutomaticSize = Enum.AutomaticSize.Y, Parent = r })
		corner(list, 7); stroke(list, LINE, 1)
		inst("UIListLayout", { Padding = UDim.new(0, 1), Parent = list })
		inst("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), Parent = list })

		local function setOpen(v)
			list.Visible = v
			r.ZIndex = v and 40 or 1
			lbl.ZIndex = v and 41 or 1
			btn.ZIndex = v and 41 or 1
			list.ZIndex = v and 42 or 5
			TweenService:Create(chev, TweenInfo.new(0.2), { Rotation = v and 180 or 0 }):Play()
			TweenService:Create(bStroke, TweenInfo.new(0.18), { Color = v and ACCENT or LINE }):Play()
			TweenService:Create(chev, TweenInfo.new(0.18), { TextColor3 = v and ACCENT2 or SUB }):Play()
		end

		for _, opt in ipairs(options) do
			local b = inst("TextButton", { Size = UDim2.new(1, -6, 0, 21), Position = UDim2.fromOffset(3, 0),
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
				Font = Enum.Font.Gotham, TextSize = 11, Text = opt, TextColor3 = SUB,
				ZIndex = 43, AutoButtonColor = false, Parent = list })
			corner(b, 5)
			bind(b.MouseEnter, function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0.94, TextColor3 = TXT }):Play()
			end)
			bind(b.MouseLeave, function()
				TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 1, TextColor3 = SUB }):Play()
			end)
			bind(b.MouseButton1Click, function()
				btn.Text = opt
				setOpen(false)
				activeDropdown = nil
				cb(opt)
			end)
		end

		bind(btn.MouseButton1Click, function()
			if list.Visible then
				setOpen(false)
				activeDropdown = nil
				return
			end
			if activeDropdown then activeDropdown(); activeDropdown = nil end
			setOpen(true)
			activeDropdown = function() setOpen(false) end
		end)
		return r
	end

	local function colorRow(parent, text, key)
		local r = row(parent)
		inst("TextLabel", { Size = UDim2.new(1, -54, 1, 0), Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = text,
			TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local sw = inst("TextButton", { Size = UDim2.fromOffset(30, 18), Position = UDim2.new(1, -42, 0.5, -9),
			BackgroundColor3 = Colors[key] or Color3.new(1, 1, 1), BorderSizePixel = 0,
			Text = "", AutoButtonColor = false, Parent = r })
		corner(sw, 5)
		stroke(sw, LINE, 1)

		local list = inst("Frame", { Size = UDim2.new(0, 108, 0, 0), Position = UDim2.new(1, -118, 0, 26),
			BackgroundColor3 = BG2, BorderSizePixel = 0, Visible = false, ZIndex = 5,
			AutomaticSize = Enum.AutomaticSize.Y, Parent = r })
		corner(list, 7); stroke(list, LINE, 1)
		inst("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), Parent = list })
		inst("UIGridLayout", { CellSize = UDim2.fromOffset(16, 16), CellPadding = UDim2.fromOffset(4, 4),
			SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })

		local function setOpen(v)
			list.Visible = v
			r.ZIndex = v and 40 or 1
			sw.ZIndex = v and 41 or 1
			list.ZIndex = v and 42 or 5
		end

		for _, hex in ipairs(PALETTE) do
			local b = inst("TextButton", { BackgroundColor3 = hexToColor(hex), BorderSizePixel = 0,
				Text = "", AutoButtonColor = false, ZIndex = 43, Parent = list })
			corner(b, 4)
			local s = stroke(b, LINE, 1, 0.4)
			bind(b.MouseEnter, function()
				TweenService:Create(s, TweenInfo.new(0.12), { Color = Color3.new(1, 1, 1), Transparency = 0 }):Play()
			end)
			bind(b.MouseLeave, function()
				TweenService:Create(s, TweenInfo.new(0.12), { Color = LINE, Transparency = 0.4 }):Play()
			end)
			bind(b.MouseButton1Click, function()
				Config.Vis[key] = hex
				refreshColors()
				sw.BackgroundColor3 = hexToColor(hex)
				setOpen(false)
				activeDropdown = nil
				syncVisuals()
			end)
		end

		bind(sw.MouseButton1Click, function()
			if list.Visible then
				setOpen(false)
				activeDropdown = nil
				return
			end
			if activeDropdown then activeDropdown(); activeDropdown = nil end
			setOpen(true)
			activeDropdown = function() setOpen(false) end
		end)
		return r
	end

	local function keybind(parent, text, default, cb)
		local r = row(parent)
		inst("TextLabel", { Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(8, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, Text = text,
			TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		local btn = inst("TextButton", { Size = UDim2.fromOffset(82, 22), Position = UDim2.new(1, -90, 0.5, -11),
			BackgroundColor3 = BG3, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 10,
			Text = default, TextColor3 = ACCENT2, AutoButtonColor = false, Parent = r })
		corner(btn, 6); stroke(btn, LINE, 1)
		local listening = false
		bind(btn.MouseButton1Click, function()
			listening = true; listeningKey = true; btn.Text = "..."
			btn.TextColor3 = ACCENT
		end)
		bind(UIS.InputBegan, function(i)
			if not listening then return end
			listening = false; listeningKey = false
			btn.Text = i.KeyCode.Name
			btn.TextColor3 = ACCENT2
			cb(i.KeyCode.Name)
		end)
		return r
	end

	local function textbox(parent, placeholder, default, cb)
		local box = inst("TextBox", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = BG3,
			BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 12, Text = default or "",
			PlaceholderText = placeholder, PlaceholderColor3 = SUB, TextColor3 = TXT,
			TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Parent = parent })
		corner(box, 7)
		local s = stroke(box, LINE, 1)
		inst("UIPadding", { PaddingLeft = UDim.new(0, 9), Parent = box })
		bind(box.Focused, function()
			TweenService:Create(s, TweenInfo.new(0.15), { Color = ACCENT, Transparency = 0.3 }):Play()
		end)
		bind(box.FocusLost, function()
			TweenService:Create(s, TweenInfo.new(0.15), { Color = LINE, Transparency = 0 }):Play()
			cb(box.Text)
		end)
		return box
	end

	local function button(parent, text, cb)
		local b = inst("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = BG3,
			BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 12,
			Text = text, TextColor3 = TXT, AutoButtonColor = false, Parent = parent })
		corner(b, 7)
		local s = stroke(b, LINE, 1)
		bind(b.MouseEnter, function()
			TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = BG2 }):Play()
			TweenService:Create(s, TweenInfo.new(0.15), { Color = ACCENT }):Play()
		end)
		bind(b.MouseLeave, function()
			TweenService:Create(b, TweenInfo.new(0.15), { BackgroundColor3 = BG3 }):Play()
			TweenService:Create(s, TweenInfo.new(0.15), { Color = LINE }):Play()
		end)
		bind(b.MouseButton1Click, cb)
		return b
	end

	-----------------------------------------------------------------
	local toastHolder = inst("Frame", { Size = UDim2.fromOffset(210, 320), Position = UDim2.new(1, -226, 0, 64),
		BackgroundTransparency = 1, Parent = gui })
	inst("UIListLayout", { Padding = UDim.new(0, 7), Parent = toastHolder })

	local function toast(text)
		local f = inst("Frame", { Size = UDim2.fromOffset(210, 34), Position = UDim2.fromOffset(40, 0),
			BackgroundColor3 = BG2, BorderSizePixel = 0, BackgroundTransparency = 1, Parent = toastHolder })
		corner(f, 8)
		local s = stroke(f, ACCENT, 1, 0.3)
		grad(s, ACCENT, ACCENT2, 0)
		local dot = inst("Frame", { Size = UDim2.fromOffset(4, 4), Position = UDim2.new(0, 11, 0.5, -2),
			BackgroundColor3 = ACCENT2, BorderSizePixel = 0, Parent = f })
		corner(dot, 2)
		inst("TextLabel", { Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(22, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11,
			Text = text, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
		TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
			BackgroundTransparency = 0, Position = UDim2.fromOffset(0, 0) }):Play()
		task.delay(2.3, function()
			TweenService:Create(f, TweenInfo.new(0.25), {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 0) }):Play()
			task.wait(0.3); f:Destroy()
		end)
	end

	local wm = inst("Frame", { Size = UDim2.fromOffset(184, 28), Position = UDim2.fromOffset(14, 14),
		BackgroundColor3 = BG, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gui })
	corner(wm, 8)
	local wmS = stroke(wm, ACCENT, 1, 0.45)
	grad(wmS, ACCENT, ACCENT2, 0)
	local wmDot = inst("Frame", { Size = UDim2.fromOffset(5, 5), Position = UDim2.new(0, 11, 0.5, -2.5),
		BackgroundColor3 = ACCENT2, BorderSizePixel = 0, Parent = wm })
	corner(wmDot, 3)
	local wmTxt = inst("TextLabel", { Size = UDim2.new(1, -50, 1, 0), Position = UDim2.fromOffset(22, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11,
		Text = "maklo", TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left, Parent = wm })
	grad(wmTxt, Color3.new(1, 1, 1), ACCENT2, 0)
	local wmFps = inst("TextLabel", { Size = UDim2.fromOffset(48, 28), Position = UDim2.new(1, -52, 0, 0),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 10,
		Text = "0 fps", TextColor3 = ACCENT2, TextXAlignment = Enum.TextXAlignment.Right, Parent = wm })

	task.spawn(function()
		local up = true
		while gui.Parent do
			TweenService:Create(wmDot, TweenInfo.new(0.9, Enum.EasingStyle.Sine),
				{ BackgroundTransparency = up and 0.6 or 0 }):Play()
			up = not up
			task.wait(0.9)
		end
	end)

	-----------------------------------------------------------------
	local cfgName = "default"
	local cfgNameBox, cfgList

	local function ensureDir()
		if type(isfolder) == "function" and type(makefolder) == "function" then
			if not isfolder(DIR) then makefolder(DIR) end
		end
	end

	local function applyRuntime()
		local h = getHum()
		if h then
			h.WalkSpeed = Config.Misc.Speed
			h.JumpPower = Config.Misc.JumpPower
			h.UseJumpPower = true
		end
		Lighting.Brightness = Config.Vis.Fullbright and 3 or (origLighting.Brightness or 2)
		Lighting.ClockTime = Config.Vis.Fullbright and 14 or (origLighting.ClockTime or 14)
		Lighting.FogEnd = Config.Vis.NoFog and 1e6 or (origLighting.FogEnd or 100000)
		wm.Visible = Config.Misc.Watermark
		floatWrap.Visible = Config.Misc.FloatBtn
		keyTxt.Text = string.upper(Config.MenuKey)
	end

	local function deepMerge(data)
		for k, v in pairs(data) do
			if type(Config[k]) == "table" and type(v) == "table" then
				for k2, v2 in pairs(v) do
					if Config[k][k2] ~= nil and type(Config[k][k2]) == type(v2) then
						Config[k][k2] = v2
					end
				end
			elseif Config[k] ~= nil and type(Config[k]) == type(v) then
				Config[k] = v
			end
		end
	end

	local function saveConfig(name)
		if type(writefile) ~= "function" then toast("no file API"); return false end
		if not name or name == "" then toast("enter a name"); return false end
		ensureDir()
		local okw = pcall(function()
			writefile(DIR .. "/" .. name .. ".json", HS:JSONEncode(Config))
		end)
		toast(okw and ("saved " .. name) or "save failed")
		return okw
	end

	local function loadConfig(name)
		if type(readfile) ~= "function" then toast("no file API"); return false end
		local okr, raw = pcall(readfile, DIR .. "/" .. name .. ".json")
		if not okr or not raw then toast("not found"); return false end
		local okd, data = pcall(HS.JSONDecode, HS, raw)
		if not okd or type(data) ~= "table" then toast("corrupt file"); return false end
		deepMerge(data)
		refreshColors()
		buildMenu()
		applyRuntime()
		toast("loaded " .. name)
		return true
	end

	local function deleteConfig(name)
		if type(delfile) ~= "function" then toast("no file API"); return end
		pcall(delfile, DIR .. "/" .. name .. ".json")
		toast("deleted " .. name)
	end

	-----------------------------------------------------------------
	function buildMenu()
		activeDropdown = nil
		for _, c in ipairs(sidebar:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for _, c in ipairs(content:GetChildren()) do c:Destroy() end
		pages = {}

		local aimPage = page("Aimbot", "circle")
		local a1 = card(aimPage, "core")
		toggle(a1, "Enabled", Config.Aim.Enabled, function(v)
			Config.Aim.Enabled = v
			if not v then resetLock() end
		end)
		keybind(a1, "Aim key", Config.Aim.Key, function(k) Config.Aim.Key = k; resetLock() end)
		dropdown(a1, "Mode", { "Hold", "Toggle" }, Config.Aim.Mode, function(v)
			Config.Aim.Mode = v; resetLock()
		end)
		dropdown(a1, "Target bone", { "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Nearest" },
			Config.Aim.Part, function(v) Config.Aim.Part = v; resetLock() end)
		local a2 = card(aimPage, "tuning")
		slider(a2, "FOV", 10, 600, Config.Aim.FOV, 0, function(v) Config.Aim.FOV = v end)
		slider(a2, "Smoothness", 0.02, 1, Config.Aim.Smooth, 2, function(v) Config.Aim.Smooth = v end)
		slider(a2, "Prediction", 0, 0.5, Config.Aim.Prediction, 2, function(v) Config.Aim.Prediction = v end)
		local a3 = card(aimPage, "behaviour")
		toggle(a3, "Sticky target", Config.Aim.Sticky, function(v)
			Config.Aim.Sticky = v
			if not v then resetLock() end
		end)
		toggle(a3, "Visible only (wall check)", Config.Aim.VisibleOnly, function(v) Config.Aim.VisibleOnly = v end)
		toggle(a3, "Team check", Config.Aim.TeamCheck, function(v) Config.Aim.TeamCheck = v; resetLock() end)
		toggle(a3, "FOV circle", Config.Aim.FOVCircle, function(v) Config.Aim.FOVCircle = v end)
		toggle(a3, "Auto fire", Config.Aim.AutoFire, function(v) Config.Aim.AutoFire = v end)
		slider(a3, "Fire rate (s)", 0.03, 0.5, Config.Aim.FireRate, 2, function(v) Config.Aim.FireRate = v end)

		local visPage = page("Visuals", "diamond")
		local v1 = card(visPage, "esp")
		toggle(v1, "Enabled", Config.Vis.Enabled, function(v) Config.Vis.Enabled = v; syncVisuals() end)
		toggle(v1, "Box", Config.Vis.Box, function(v) Config.Vis.Box = v; syncVisuals() end)
		toggle(v1, "Name", Config.Vis.Name, function(v) Config.Vis.Name = v; syncVisuals() end)
		toggle(v1, "Health bar", Config.Vis.Health, function(v) Config.Vis.Health = v; syncVisuals() end)
		toggle(v1, "Distance", Config.Vis.Distance, function(v) Config.Vis.Distance = v; syncVisuals() end)
		toggle(v1, "Tracer", Config.Vis.Tracer, function(v) Config.Vis.Tracer = v; syncVisuals() end)
		toggle(v1, "Skeleton", Config.Vis.Skeleton, function(v) Config.Vis.Skeleton = v; syncVisuals() end)
		toggle(v1, "Chams", Config.Vis.Chams, function(v) Config.Vis.Chams = v; syncVisuals() end)
		slider(v1, "Max distance", 50, 2000, Config.Vis.MaxDist, 0, function(v) Config.Vis.MaxDist = v end)

		local vc = card(visPage, "colors")
		toggle(vc, "Team colors", Config.Vis.UseTeamColor, function(v) Config.Vis.UseTeamColor = v; syncVisuals() end)
		colorRow(vc, "Box", "BoxColor")
		colorRow(vc, "Name", "NameColor")
		colorRow(vc, "Health", "HealthColor")
		colorRow(vc, "Distance", "DistColor")
		colorRow(vc, "Tracer", "TracerColor")
		colorRow(vc, "Skeleton", "SkelColor")
		colorRow(vc, "Chams", "ChamsColor")
		button(vc, "Randomize all colors", function()
			for _, k in ipairs(COLOR_KEYS) do
				Config.Vis[k] = PALETTE[math.random(#PALETTE)]
			end
			Config.Vis.UseTeamColor = false
			refreshColors()
			buildMenu()
			syncVisuals()
			toast("colors randomized")
		end)

		local v2 = card(visPage, "world")
		toggle(v2, "Fullbright", Config.Vis.Fullbright, function(v) Config.Vis.Fullbright = v; applyRuntime() end)
		toggle(v2, "No fog", Config.Vis.NoFog, function(v) Config.Vis.NoFog = v; applyRuntime() end)
		toggle(v2, "Crosshair", Config.Vis.Crosshair, function(v) Config.Vis.Crosshair = v end)

		local miscPage = page("Misc", "dots")
		local m1 = card(miscPage, "movement")
		toggle(m1, "Infinite jump", Config.Misc.InfJump, function(v) Config.Misc.InfJump = v end)
		slider(m1, "Walk speed", 16, 250, Config.Misc.Speed, 0, function(v)
			Config.Misc.Speed = v
			local h = getHum(); if h then h.WalkSpeed = v end
		end)
		slider(m1, "Jump power", 50, 300, Config.Misc.JumpPower, 0, function(v)
			Config.Misc.JumpPower = v
			local h = getHum(); if h then h.JumpPower = v; h.UseJumpPower = true end
		end)
		toggle(m1, "Fly", Config.Misc.Fly, function(v)
			Config.Misc.Fly = v
			local r = getRoot()
			if not v and r then r.AssemblyLinearVelocity = Vector3.zero end
		end)
		slider(m1, "Fly speed", 10, 400, Config.Misc.FlySpeed, 0, function(v) Config.Misc.FlySpeed = v end)
		toggle(m1, "Noclip", Config.Misc.Noclip, function(v) Config.Misc.Noclip = v end)
		local m2 = card(miscPage, "utility")
		toggle(m2, "Anti AFK", Config.Misc.AntiAFK, function(v) Config.Misc.AntiAFK = v end)
		toggle(m2, "Auto ability (Q)", Config.Misc.AutoAbility, function(v) Config.Misc.AutoAbility = v end)
		button(m2, "Rejoin server", function()
			game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
		end)

		local cfgPage = page("Config", "square")
		local c1 = card(cfgPage, "profile")
		cfgNameBox = textbox(c1, "config name", cfgName, function(t) cfgName = t end)
		button(c1, "Save", function() saveConfig(cfgNameBox.Text) end)
		button(c1, "Load", function() loadConfig(cfgNameBox.Text) end)
		button(c1, "Delete", function() deleteConfig(cfgNameBox.Text) end)
		local c2 = card(cfgPage, "saved configs")
		toggle(c2, "Auto save on unload", Config.Misc.AutoSave, function(v) Config.Misc.AutoSave = v end)
		cfgList = inst("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y, Parent = c2 })
		inst("UIListLayout", { Padding = UDim.new(0, 3), Parent = cfgList })

		local function refreshList()
			for _, c in ipairs(cfgList:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			if type(listfiles) ~= "function" then return end
			ensureDir()
			local okl, files = pcall(listfiles, DIR)
			if not okl or not files then return end
			for _, path in ipairs(files) do
				local name = path:match("([^/\\]+)%.json$")
				if name then
					local b = inst("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = BG3,
						BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 11, Text = name,
						TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
						AutoButtonColor = false, Parent = cfgList })
					corner(b, 6)
					inst("UIPadding", { PaddingLeft = UDim.new(0, 9), Parent = b })
					bind(b.MouseEnter, function()
						TweenService:Create(b, TweenInfo.new(0.12), { TextColor3 = ACCENT2 }):Play()
					end)
					bind(b.MouseLeave, function()
						TweenService:Create(b, TweenInfo.new(0.12), { TextColor3 = SUB }):Play()
					end)
					bind(b.MouseButton1Click, function()
						cfgName = name
						if cfgNameBox then cfgNameBox.Text = name end
					end)
				end
			end
		end
		refreshList()
		button(c2, "Refresh list", refreshList)

		local setPage = page("Settings", "gear")
		local s1 = card(setPage, "interface")
		keybind(s1, "Menu key", Config.MenuKey, function(k) Config.MenuKey = k; keyTxt.Text = string.upper(k) end)
		toggle(s1, "Toggle button", Config.Misc.FloatBtn, function(v)
			Config.Misc.FloatBtn = v; floatWrap.Visible = v
		end)
		toggle(s1, "Watermark", Config.Misc.Watermark, function(v)
			Config.Misc.Watermark = v; wm.Visible = v
		end)
		local s2 = card(setPage, "about")
		inst("TextLabel", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "maklo v2 · Rivals\nClient-side only, no external libraries.\nUnload restores every changed property.",
			TextColor3 = SUB, Parent = s2 })
		button(s2, "Unload", function() unload() end)

		if pages[1] then pages[1].select() end
	end

	-----------------------------------------------------------------
	local aimDraw = {}
	if hasDrawing then
		aimDraw.fov = Drawing.new("Circle")
		aimDraw.fov.NumSides = 96; aimDraw.fov.Thickness = 1
		aimDraw.fov.Color = Color3.fromRGB(255, 255, 255); aimDraw.fov.Filled = false
		aimDraw.fov.Transparency = 0.7
		aimDraw.cross = {}
		for i = 1, 4 do
			local l = Drawing.new("Line")
			l.Thickness = 1; l.Color = Color3.fromRGB(255, 255, 255); l.Transparency = 0.85
			aimDraw.cross[i] = l
		end
	end

	local function validTarget(plr)
		if plr == LP then return false end
		local c = plr.Character
		if not c then return false end
		local h = c:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then return false end
		if Config.Aim.TeamCheck and plr.Team and LP.Team and plr.Team == LP.Team and not inFFA() then
			return false
		end
		return true
	end

	local BONES = {
		"Head", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Torso",
		"LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm",
		"LeftUpperLeg", "LeftLowerLeg", "RightUpperLeg", "RightLowerLeg",
		"Left Arm", "Right Arm", "Left Leg", "Right Leg",
	}

	local function screenDist(pos)
		local sp, onScreen = Camera:WorldToViewportPoint(pos)
		if not onScreen or sp.Z <= 0 then return math.huge end
		if Camera.CFrame.LookVector:Dot(pos - Camera.CFrame.Position) <= 0 then return math.huge end
		return (Vector2.new(sp.X, sp.Y) - screenCenter()).Magnitude
	end

	-- Nearest = העצם הקרוב ביותר לכוונת על המסך
	local function getPart(plr, partName)
		local c = plr.Character
		if not c then return nil end
		if partName ~= "Nearest" then
			return c:FindFirstChild(partName) or c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
		end
		local best, bd = nil, math.huge
		for _, name in ipairs(BONES) do
			local p = c:FindFirstChild(name)
			if p then
				local sd = screenDist(p.Position)
				if sd < bd then bd, best = sd, p end
			end
		end
		return best or c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
	end

	local function visible(part)
		local origin = Camera.CFrame.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { getChar() or LP, Camera }
		local hit = WS:Raycast(origin, part.Position - origin, params)
		return hit == nil or hit.Instance:IsDescendantOf(part.Parent)
	end

	-- האם נעילה קיימת עדיין תקפה (עם סבילות רחבה יותר כדי שלא תיפול בקצה)
	local function lockValid()
		if not lockPlr or not lockPart or not lockPart.Parent then return false end
		if not validTarget(lockPlr) then return false end
		local d3 = dist3(Camera.CFrame.Position, lockPart.Position)
		if d3 > Config.Vis.MaxDist then return false end
		if screenDist(lockPart.Position) > Config.Aim.FOV * 1.45 then return false end
		if Config.Aim.VisibleOnly and not visible(lockPart) then return false end
		return true
	end

	local function acquireTarget()
		local best, bd, bestPlr = nil, math.huge, nil
		for _, plr in ipairs(Players:GetPlayers()) do
			if validTarget(plr) then
				local part = getPart(plr, Config.Aim.Part)
				if part then
					local d3 = dist3(Camera.CFrame.Position, part.Position)
					if d3 <= Config.Vis.MaxDist then
						local sd = screenDist(part.Position)
						if sd <= Config.Aim.FOV and sd < bd then
							if not Config.Aim.VisibleOnly or visible(part) then
								bd, best, bestPlr = sd, part, plr
							end
						end
					end
				end
			end
		end
		return best, bestPlr, bd
	end

	local function findTarget()
		if not Config.Aim.Sticky then
			local part = acquireTarget()
			lockPlr, lockPart = nil, nil
			return part
		end

		-- נעילה קיימת: נשארים עליה
		if lockPlr then
			if lockValid() then
				-- אם העצם הנעול הוא "Nearest" והוא כבר לא הקרוב, מרעננים עצם לאותו שחקן בלבד
				if Config.Aim.Part == "Nearest" then
					local c = lockPlr.Character
					if c and lockPart.Name ~= "Head" then
						local better = getPart(lockPlr, "Nearest")
						if better and screenDist(better.Position) + 12 < screenDist(lockPart.Position) then
							lockPart = better
						end
					end
				end
				return lockPart
			end
			resetLock()
		end

		local part, plr, bd = acquireTarget()
		if part then
			lockPart, lockPlr = part, plr
		end
		return part
	end

	local function aimPos(part)
		local p = part.Position
		if Config.Aim.Prediction > 0 then
			local v = part.AssemblyLinearVelocity or Vector3.zero
			local d = dist3(Camera.CFrame.Position, p)
			p = p + v * (Config.Aim.Prediction * (d / 100))
		end
		return p
	end

	local function mousePress()
		if type(mouse1press) == "function" then pcall(mouse1press) else
			local m = UIS:GetMouseLocation()
			pcall(function() VIM:SendMouseButtonEvent(m.X, m.Y, 0, true, game, 1) end)
		end
	end
	local function mouseRelease()
		if type(mouse1release) == "function" then pcall(mouse1release) else
			local m = UIS:GetMouseLocation()
			pcall(function() VIM:SendMouseButtonEvent(m.X, m.Y, 0, false, game, 1) end)
		end
	end

	bind(UIS.InputBegan, function(i, gp)
		if gp or listeningKey then return end
		if i.KeyCode.Name == Config.MenuKey then
			root.Visible = not root.Visible
		end
		if i.KeyCode.Name == Config.Aim.Key and Config.Aim.Enabled then
			if Config.Aim.Mode == "Toggle" then
				aimActive = not aimActive
				if not aimActive then resetLock() end
			else
				aimActive = true
			end
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.KeyCode.Name == Config.Aim.Key and Config.Aim.Mode == "Hold" then
			aimActive = false
			resetLock()
		end
	end)

	bind(UIS.JumpRequest, function()
		if not Config.Misc.InfJump then return end
		local h = getHum()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping); h.Jump = true end
	end)

	bind(LP.Idled, function()
		if not Config.Misc.AntiAFK or not VU then return end
		pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end)
	end)

	task.spawn(function()
		while gui.Parent do
			task.wait(0.35)
			local me = getRoot()
			local h = getHum()
			if Config.Misc.AutoAbility and me and h and h.Health > 0 and VIM then
				local near = false
				for _, plr in ipairs(Players:GetPlayers()) do
					if validTarget(plr) then
						local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
						if r and dist3(r.Position, me.Position) < 80 then near = true; break end
					end
				end
				if near then
					pcall(function() VIM:SendKeyEvent(true, Enum.KeyCode.Q, false, game) end)
					task.wait(0.05)
					pcall(function() VIM:SendKeyEvent(false, Enum.KeyCode.Q, false, game) end)
				end
			end
		end
	end)

	task.spawn(function()
		while gui.Parent do
			task.wait(Config.Aim.FireRate)
			if Config.Aim.Enabled and aimActive and Config.Aim.AutoFire then
				if findTarget() then
					mousePress(); task.wait(0.02); mouseRelease()
				end
			end
		end
	end)

	-----------------------------------------------------------------
	local SKEL = {
		{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
		{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
		{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
		{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
		{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
		{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
		{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
	}

	local function teamCol(plr)
		if plr.Team and plr.TeamColor then return plr.TeamColor.Color end
		return Color3.fromRGB(255, 90, 90)
	end

	local function pick(plr, key)
		if Config.Vis.UseTeamColor then return teamCol(plr) end
		return Colors[key] or Color3.new(1, 1, 1)
	end

	local function createESP(plr)
		if espObjects[plr] then return espObjects[plr] end
		local o = { skel = {} }
		if hasDrawing then
			o.box = Drawing.new("Square"); o.box.Thickness = 1; o.box.Filled = false
			o.hpBg = Drawing.new("Square"); o.hpBg.Filled = true; o.hpBg.Color = Color3.new(0, 0, 0)
			o.hp = Drawing.new("Square"); o.hp.Filled = true
			o.name = Drawing.new("Text"); o.name.Size = 13; o.name.Center = true; o.name.Outline = true
			o.dist = Drawing.new("Text"); o.dist.Size = 12; o.dist.Center = true; o.dist.Outline = true
			o.tracer = Drawing.new("Line"); o.tracer.Thickness = 1
			for i = 1, #SKEL do
				local l = Drawing.new("Line"); l.Thickness = 1
				o.skel[i] = l
			end
		else
			local bb = Instance.new("BillboardGui")
			bb.Name = "makloBB"; bb.Size = UDim2.fromOffset(120, 34); bb.StudsOffset = Vector3.new(0, 2.6, 0)
			bb.AlwaysOnTop = true; bb.Adornee = plr.Character; bb.Parent = gui
			o.bb = bb
			o.bbName = inst("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
				Font = Enum.Font.GothamBold, TextSize = 12, Text = plr.Name,
				TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0, Parent = bb })
			o.bbHp = inst("TextLabel", { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 16),
				BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, Text = "100",
				TextColor3 = Color3.fromRGB(90, 255, 120), TextStrokeTransparency = 0, Parent = bb })
		end
		local hl = Instance.new("Highlight")
		hl.Name = "makloHL"; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.65; hl.OutlineTransparency = 0.2
		hl.Adornee = plr.Character; hl.Parent = gui
		o.hl = hl
		espObjects[plr] = o
		return o
	end

	local function hideESP(o)
		for _, key in ipairs({ "box", "hpBg", "hp", "name", "dist", "tracer" }) do
			if o[key] then o[key].Visible = false end
		end
		for _, l in ipairs(o.skel) do l.Visible = false end
		if o.hl then o.hl.Enabled = false end
		if o.bb then o.bb.Enabled = false end
	end

	function syncVisuals()
		for _, o in pairs(espObjects) do
			local on = Config.Vis.Enabled
			if o.box then o.box.Visible = on and Config.Vis.Box end
			if o.name then o.name.Visible = on and Config.Vis.Name end
			if o.hp then o.hp.Visible = on and Config.Vis.Health end
			if o.hpBg then o.hpBg.Visible = on and Config.Vis.Health end
			if o.dist then o.dist.Visible = on and Config.Vis.Distance end
			if o.tracer then o.tracer.Visible = on and Config.Vis.Tracer end
			for _, l in ipairs(o.skel) do l.Visible = on and Config.Vis.Skeleton end
			if o.hl then o.hl.Enabled = on and Config.Vis.Chams end
			if o.bb then
				o.bb.Enabled = on
				if o.bbName then o.bbName.Visible = Config.Vis.Name end
				if o.bbHp then o.bbHp.Visible = Config.Vis.Health end
			end
		end
	end

	local function removeESP(plr)
		local o = espObjects[plr]
		if not o then return end
		espObjects[plr] = nil
		for _, d in pairs(o) do
			if type(d) == "table" then
				for _, l in ipairs(d) do pcall(function() l:Remove() end) end
			elseif d and d.Remove then
				pcall(function() d:Remove() end)
			end
		end
		if o.hl then o.hl:Destroy() end
		if o.bb then o.bb:Destroy() end
	end

	bind(Players.PlayerAdded, function(p)
		bind(p.CharacterAdded, function()
			task.wait(0.4)
			local o = espObjects[p]
			if o then
				if o.hl then o.hl.Adornee = p.Character end
				if o.bb then o.bb.Adornee = p.Character end
			end
		end)
	end)
	bind(Players.PlayerRemoving, removeESP)

	local function updateESP()
		if not Config.Vis.Enabled then
			for _, o in pairs(espObjects) do hideESP(o) end
			return
		end

		local drawnNames = {}
		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			local ra = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
			local rb = b.Character and b.Character:FindFirstChild("HumanoidRootPart")
			if not ra then return false end
			if not rb then return true end
			return dist3(Camera.CFrame.Position, ra.Position) < dist3(Camera.CFrame.Position, rb.Position)
		end)

		for _, plr in ipairs(list) do
			if plr ~= LP then
				local o = espObjects[plr] or createESP(plr)
				local c = plr.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				local hrp = c and c:FindFirstChild("HumanoidRootPart")
				local head = c and c:FindFirstChild("Head")

				if o and h and h.Health > 0 and hrp and head then
					local d3 = dist3(Camera.CFrame.Position, hrp.Position)
					local top = d3 <= Config.Vis.MaxDist
						and project(head.Position + Vector3.new(0, 0.6, 0)) or nil
					local bot = d3 <= Config.Vis.MaxDist
						and project(hrp.Position - Vector3.new(0, 3, 0)) or nil

					if not top or not bot then
						hideESP(o)
					else
						local x = math.min(top.X, bot.X)
						local y = math.min(top.Y, bot.Y)
						local w = math.max(math.abs(top.X - bot.X) * 1.9, 26)
						local hgt = math.abs(bot.Y - top.Y)
						local cx = x + (math.abs(top.X - bot.X) / 2)

						o.box.Visible = Config.Vis.Box
						o.box.Position = Vector2.new(cx - w / 2, y)
						o.box.Size = Vector2.new(w, hgt)
						o.box.Color = pick(plr, "BoxColor")

						o.hpBg.Visible = Config.Vis.Health
						o.hpBg.Position = Vector2.new(cx - w / 2 - 5, y)
						o.hpBg.Size = Vector2.new(2, hgt)
						o.hp.Visible = Config.Vis.Health
						local ratio = math.clamp(h.Health / h.MaxHealth, 0, 1)
						o.hp.Position = Vector2.new(cx - w / 2 - 5, y + hgt * (1 - ratio))
						o.hp.Size = Vector2.new(2, hgt * ratio)
						o.hp.Color = pick(plr, "HealthColor"):Lerp(Color3.fromRGB(255, 70, 70), (1 - ratio) * 0.8)

						local showName = Config.Vis.Name
						if showName then
							for _, p in ipairs(drawnNames) do
								if (p - Vector2.new(cx, y - 16)).Magnitude < 30 then
									showName = false
									break
								end
							end
							if showName then
								table.insert(drawnNames, Vector2.new(cx, y - 16))
							end
						end
						o.name.Visible = showName
						o.name.Position = Vector2.new(cx, y - 16)
						o.name.Text = plr.Name
						o.name.Color = pick(plr, "NameColor")

						o.dist.Visible = Config.Vis.Distance
						o.dist.Position = Vector2.new(cx, y + hgt + 2)
						o.dist.Text = string.format("%d m", d3)
						o.dist.Color = pick(plr, "DistColor")

						o.tracer.Visible = Config.Vis.Tracer
						o.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
						o.tracer.To = Vector2.new(cx, y + hgt)
						o.tracer.Color = pick(plr, "TracerColor")

						for i, pair in ipairs(SKEL) do
							local l = o.skel[i]
							local a, b = c:FindFirstChild(pair[1]), c:FindFirstChild(pair[2])
							local pa = (Config.Vis.Skeleton and a) and project(a.Position) or nil
							local pb = (Config.Vis.Skeleton and b) and project(b.Position) or nil
							if pa and pb then
								l.From = pa
								l.To = pb
								l.Color = pick(plr, "SkelColor")
								l.Visible = true
							else
								l.Visible = false
							end
						end

						if o.hl then
							o.hl.Enabled = Config.Vis.Chams
							o.hl.Adornee = c
							o.hl.FillColor = pick(plr, "ChamsColor")
							o.hl.OutlineColor = pick(plr, "ChamsColor")
						end

						if o.bb then
							o.bb.Enabled = true
							o.bb.Adornee = c
							o.bbName.TextColor3 = pick(plr, "NameColor")
							o.bbHp.TextColor3 = pick(plr, "HealthColor")
						end
					end
				elseif o then
					hideESP(o)
				end
			end
		end
	end

	-----------------------------------------------------------------
	local fpsCount, fpsClock = 0, 0

	bind(RunService.RenderStepped, function(dt)
		fpsCount += 1
		fpsClock += dt
		if fpsClock >= 0.5 then
			local f = math.floor(fpsCount / fpsClock)
			fpsLbl.Text = f .. " FPS"
			wmFps.Text = f .. " fps"
			fpsCount, fpsClock = 0, 0
		end

		if not Camera then Camera = WS.CurrentCamera end
		if not Camera then return end
		local c = screenCenter()

		if aimDraw.fov then
			aimDraw.fov.Visible = Config.Aim.Enabled and Config.Aim.FOVCircle
			aimDraw.fov.Position = c
			aimDraw.fov.Radius = Config.Aim.FOV
			aimDraw.fov.Color = Colors.TracerColor or Color3.new(1, 1, 1)
		end
		if aimDraw.cross and aimDraw.cross[1] then
			local on = Config.Vis.Crosshair
			local gap, len = 5, 7
			local pts = {
				{ Vector2.new(c.X - gap - len, c.Y), Vector2.new(c.X - gap, c.Y) },
				{ Vector2.new(c.X + gap, c.Y), Vector2.new(c.X + gap + len, c.Y) },
				{ Vector2.new(c.X, c.Y - gap - len), Vector2.new(c.X, c.Y - gap) },
				{ Vector2.new(c.X, c.Y + gap), Vector2.new(c.X, c.Y + gap + len) },
			}
			for i = 1, 4 do
				aimDraw.cross[i].Visible = on
				aimDraw.cross[i].From = pts[i][1]
				aimDraw.cross[i].To = pts[i][2]
				aimDraw.cross[i].Color = Colors.NameColor or Color3.new(1, 1, 1)
			end
		end

		updateESP()
	end)

	RunService:BindToRenderStep("maklo_aim", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = WS.CurrentCamera
		if not cam then return end
		Camera = cam
		if not (Config.Aim.Enabled and aimActive) then return end
		local part = findTarget()
		if not part then return end
		cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, aimPos(part)), 1 - Config.Aim.Smooth)
	end)

	bind(RunService.Heartbeat, function()
		local c = getChar()
		if not c then return end
		local hrp = c:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		if Config.Misc.InfJump and UIS:IsKeyDown(Enum.KeyCode.Space) then
			local h = getHum()
			if h then h.Jump = true end
		end

		if Config.Misc.Noclip then
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end

		if Config.Misc.Fly then
			local cam = WS.CurrentCamera
			local dir = Vector3.zero
			if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
			if dir.Magnitude > 0 then dir = dir.Unit end
			hrp.AssemblyLinearVelocity = dir * Config.Misc.FlySpeed
		end
	end)

	bind(WS:GetPropertyChangedSignal("CurrentCamera"), function()
		Camera = WS.CurrentCamera
	end)

	bind(LP.CharacterAdded, function()
		task.wait(0.6)
		resetLock()
		local h = getHum()
		if h then
			h.WalkSpeed = Config.Misc.Speed
			h.JumpPower = Config.Misc.JumpPower
			h.UseJumpPower = true
		end
	end)

	-----------------------------------------------------------------
	function unload()
		if Config.Misc.AutoSave then pcall(saveConfig, "autosave") end
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		pcall(function() RunService:UnbindFromRenderStep("maklo_aim") end)
		for plr in pairs(espObjects) do removeESP(plr) end
		if aimDraw.fov then
			pcall(function() aimDraw.fov:Remove() end)
			if aimDraw.cross then
				for _, l in ipairs(aimDraw.cross) do pcall(function() l:Remove() end) end
			end
		end
		local h = getHum()
		if h then h.WalkSpeed = 16; h.JumpPower = 50 end
		Lighting.Brightness = origLighting.Brightness or 2
		Lighting.ClockTime = origLighting.ClockTime or 14
		Lighting.FogEnd = origLighting.FogEnd or 100000
		gui:Destroy()
		_G.__makloUnload = nil
	end
	_G.__makloUnload = unload

	-----------------------------------------------------------------
	origLighting.Brightness = Lighting.Brightness
	origLighting.ClockTime = Lighting.ClockTime
	origLighting.FogEnd = Lighting.FogEnd

	local built, buildErr = pcall(buildMenu)
	if not built then showError(buildErr) end
	pcall(applyRuntime)

	if type(readfile) == "function" and type(isfile) == "function" then
		local okf, exists = pcall(isfile, DIR .. "/autosave.json")
		if okf and exists then pcall(loadConfig, "autosave") end
	end

	toast(hasDrawing and "maklo loaded" or "maklo loaded (no drawing)")
end)

if not ok then
	showError(err)
end