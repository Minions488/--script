--[[
  钓鱼大师（全功能重构优化版）
  优化内容：
  1. 生命周期与防泄漏：统一 __FISH_MASTER 管理器，重载/卸载时自动清理旧 UI、Tween、连接与协程
  2. UI 架构重塑：修正 AddLabel 用法，双栏自适应布局，原生 Toggle / Slider / Dropdown + 实时状态面板
  3. 钓鱼引擎升级：修复 REEL 双重等待导致速度减半的 Bug，缓存技能槽免遍历，增加角色死亡/复活容错
  4. 任务系统提速：NotificationGui 改事件监听+低频兜底，修复与钓鱼主循环的暂停/恢复竞态
  5. 车辆导航修复：修复 Heartbeat 累加假时间、阻塞重入风暴与高帧率速度翻倍 Bug
]]

-- ===================== 0. 全局清理与代次控制 =====================
local env = (getgenv and getgenv()) or _G
if env.__FISH_MASTER and type(env.__FISH_MASTER.cleanup) == "function" then
	pcall(env.__FISH_MASTER.cleanup)
end
env.__FISH_GEN = (env.__FISH_GEN or 0) + 1
local MY_GEN = env.__FISH_GEN

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Stats = game:GetService("Stats")
local VIM = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local me = Players.LocalPlayer

-- ===================== 1. 顶部胶囊状态栏 + 主题 (WU_BAR / WU_BG) =====================
local WU_BG_URL = "https://raw.githubusercontent.com/Minions488/--script/refs/heads/main/file_000000001bbc8209835b854c51316376.png"

local WU_BAR = {}
do
	local W, H = 340, 42
	local POS_FILE = "WuBar_pos.txt"
	local C_BG, C_LINE = Color3.fromRGB(16, 16, 19), Color3.fromRGB(58, 58, 66)
	local C_TXT, C_DIM = Color3.fromRGB(220, 220, 226), Color3.fromRGB(134, 134, 144)
	local C_OK, C_WARN, C_BAD = Color3.fromRGB(112, 205, 136), Color3.fromRGB(235, 192, 92), Color3.fromRGB(230, 106, 106)
	local C_ON = Color3.fromRGB(240, 240, 245)
	local C_BTN, C_BTN_ON = Color3.fromRGB(32, 32, 37), Color3.fromRGB(68, 68, 76)

	local tweens = {}
	local conns = {}

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function tw(o, t, props, style)
		local tween = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
		tween:Play()
		return tween
	end
	local function loopTween(o, t, props)
		local tween = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), props)
		tween:Play()
		table.insert(tweens, tween)
		return tween
	end
	local function hex(c)
		return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end

	local function hideNative(Lib)
		pcall(function()
			for _, b in ipairs(Lib.DraggableElements or {}) do
				if typeof(b) == "Instance" and b:IsA("TextButton")
					and (b.Text == "Toggle" or b.Text == "Lock" or b.Text == "Unlock") then
					b.Visible = false
				end
			end
		end)
	end

	local function loadPos()
		local ok, s = pcall(function() return isfile and isfile(POS_FILE) and readfile(POS_FILE) end)
		if ok and type(s) == "string" then
			local x, y = s:match("^(-?[%d%.]+),(-?[%d%.]+)$")
			if x then return tonumber(x), tonumber(y) end
		end
	end
	local function savePos(x, y)
		pcall(function()
			if writefile then writefile(POS_FILE, math.floor(x) .. "," .. math.floor(y)) end
		end)
	end

	function WU_BAR.destroy()
		for _, t in ipairs(tweens) do pcall(function() t:Cancel() end) end
		tweens = {}
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		conns = {}
		if env.__WU_BAR_GUI then
			pcall(function() env.__WU_BAR_GUI:Destroy() end)
			env.__WU_BAR_GUI = nil
		end
		WU_BAR.gui = nil
	end

	function WU_BAR.make(Lib, Win)
		local libGui = Lib.ScreenGui
		if not libGui then return end
		WU_BAR.destroy()

		local host = libGui.Parent
		local function sweepOld(container)
			pcall(function()
				if not container then return end
				for _, o in ipairs(container:GetChildren()) do
					if o.Name == "WuBarGui" then o:Destroy() end
				end
			end)
		end
		sweepOld(host)
		pcall(function() sweepOld(game:GetService("CoreGui")) end)
		pcall(function() if gethui then sweepOld(gethui()) end end)
		pcall(function() sweepOld(me:FindFirstChild("PlayerGui")) end)

		local function give(c)
			table.insert(conns, c)
			pcall(function() Lib:GiveSignal(c) end)
			return c
		end

		local sg = Instance.new("ScreenGui")
		sg.Name = "WuBarGui"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 999
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		pcall(function() sg.Parent = host or game:GetService("CoreGui") end)
		WU_BAR.gui = sg
		env.__WU_BAR_GUI = sg
		pcall(function() Lib:OnUnload(WU_BAR.destroy) end)

		local inset = 0
		pcall(function() inset = GuiService:GetGuiInset().Y end)
		hideNative(Lib)

		local baseFont
		pcall(function()
			local f = Lib.Scheme.Font
			if typeof(f) == "Font" then baseFont = f end
		end)
		local function label(props, bold)
			props.BackgroundTransparency = 1
			props.TextColor3 = props.TextColor3 or C_TXT
			props.ZIndex = 2
			local l = new("TextLabel", props, props.Parent)
			local ok = baseFont and pcall(function()
				l.FontFace = bold and Font.new(baseFont.Family, Enum.FontWeight.Bold) or baseFont
			end)
			if not ok then l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham end
			return l
		end

		local bar = new("Frame", {
			Name = "WuBar",
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = C_BG,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 30,
		}, sg)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
		local scale = new("UIScale", { Scale = 1 }, bar)
		local stroke = new("UIStroke", {
			Thickness = 1.5,
			Color = Color3.new(1, 1, 1),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, bar)
		local grad = new("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C_LINE),
				ColorSequenceKeypoint.new(0.35, C_LINE),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(215, 215, 222)),
				ColorSequenceKeypoint.new(0.65, C_LINE),
				ColorSequenceKeypoint.new(1, C_LINE),
			}),
		}, stroke)
		local rotTween = TweenService:Create(grad, TweenInfo.new(4.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
		rotTween:Play()
		table.insert(tweens, rotTween)

		local av = new("ImageLabel", {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = Color3.fromRGB(34, 34, 38),
			BorderSizePixel = 0,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. me.UserId .. "&w=150&h=150",
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 2,
		}, bar)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		local ring = new("UIStroke", {
			Thickness = 1.5,
			Color = Color3.fromRGB(160, 160, 170),
			Transparency = 0.2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, av)
		loopTween(ring, 1.8, { Transparency = 0.7 })
		task.delay(2.5, function()
			if av.Parent and not av.IsLoaded then
				pcall(function()
					av.Image = Players:GetUserThumbnailAsync(me.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				end)
			end
		end)

		local dn, un = me.DisplayName, me.Name
		label({
			Parent = bar, Position = UDim2.fromOffset(42, 5), Size = UDim2.fromOffset(92, 17),
			Text = dn, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, true)
		label({
			Parent = bar, Position = UDim2.fromOffset(42, 21), Size = UDim2.fromOffset(92, 14),
			Text = (dn ~= un) and ("@" .. un) or ("ID " .. me.UserId), TextSize = 11, TextColor3 = C_DIM,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, false)

		local function divider(x)
			new("Frame", {
				Position = UDim2.fromOffset(x, 12), Size = UDim2.fromOffset(1, 18),
				BackgroundColor3 = C_LINE, BorderSizePixel = 0, ZIndex = 2,
			}, bar)
		end
		divider(140)
		divider(210)
		divider(296)

		local fpsL = label({
			Parent = bar, Position = UDim2.fromOffset(146, 0), Size = UDim2.fromOffset(58, H),
			Text = "-- FPS", TextSize = 14, RichText = true,
		}, true)
		local dot = new("Frame", {
			Position = UDim2.fromOffset(218, 17), Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = C_OK, BorderSizePixel = 0, ZIndex = 2,
		}, bar)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		loopTween(dot, 1.1, { BackgroundTransparency = 0.55 })
		local pingL = label({
			Parent = bar, Position = UDim2.fromOffset(232, 0), Size = UDim2.fromOffset(58, H),
			Text = "--ms", TextSize = 14, RichText = true, TextXAlignment = Enum.TextXAlignment.Left,
		}, true)

		local pingItem
		pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
		local function getPing()
			local v
			if pingItem then
				local ok, r = pcall(function() return pingItem:GetValue() end)
				if ok and type(r) == "number" then v = r end
			end
			if not v then
				local ok, r = pcall(function() return me:GetNetworkPing() * 1000 end)
				if ok and type(r) == "number" then v = r end
			end
			return v and math.floor(v + 0.5) or nil
		end

		local frames, acc, dotCol = 0, 0, C_OK
		give(RunService.RenderStepped:Connect(function(dt)
			frames = frames + 1
			acc = acc + dt
			if acc < 0.5 then return end
			local fps = math.floor(frames / acc + 0.5)
			frames, acc = 0, 0
			local fc = fps >= 45 and C_TXT or (fps >= 25 and C_WARN or C_BAD)
			fpsL.Text = string.format('<font color="%s">%d</font><font size="10" color="%s"> FPS</font>', hex(fc), fps, hex(C_DIM))
			local ms = getPing()
			if ms then
				local pc = ms <= 90 and C_OK or (ms <= 180 and C_WARN or C_BAD)
				pingL.Text = string.format('%d<font size="10" color="%s">ms</font>', ms, hex(C_DIM))
				if pc ~= dotCol then
					dotCol = pc
					tw(dot, 0.3, { BackgroundColor3 = pc })
				end
			else
				pingL.Text = "--"
			end
		end))

		-- 锁按钮
		local locked = false
		local lockBtn = new("TextButton", {
			Position = UDim2.fromOffset(302, 5), Size = UDim2.fromOffset(32, 32),
			BackgroundColor3 = C_BTN, BackgroundTransparency = 0.1, BorderSizePixel = 0,
			AutoButtonColor = false, Text = "", ZIndex = 6,
		}, bar)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, lockBtn)
		local icon = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(16, 18), BackgroundTransparency = 1, ZIndex = 7,
		}, lockBtn)
		local shackle = new("Frame", {
			Position = UDim2.fromOffset(5, -1), Size = UDim2.fromOffset(6, 8),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7,
		}, icon)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, shackle)
		local shackleStroke = new("UIStroke", {
			Thickness = 2, Color = C_DIM, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, shackle)
		local body = new("Frame", {
			Position = UDim2.fromOffset(1, 8), Size = UDim2.fromOffset(14, 10),
			BackgroundColor3 = C_DIM, BorderSizePixel = 0, ZIndex = 8,
		}, icon)
		new("UICorner", { CornerRadius = UDim.new(0, 3) }, body)
		new("Frame", {
			Position = UDim2.fromOffset(7, 11), Size = UDim2.fromOffset(2, 4),
			BackgroundColor3 = C_BTN, BorderSizePixel = 0, ZIndex = 9,
		}, icon)

		local function setLocked(v)
			locked = v and true or false
			Lib.CantDragForced = locked
			local col = locked and C_ON or C_DIM
			tw(shackle, 0.22, { Position = UDim2.fromOffset(5, locked and 2 or -1) }, Enum.EasingStyle.Back)
			tw(shackleStroke, 0.2, { Color = col })
			tw(body, 0.2, { BackgroundColor3 = col })
			tw(lockBtn, 0.2, { BackgroundColor3 = locked and C_BTN_ON or C_BTN })
		end

		local main = new("TextButton", {
			Size = UDim2.fromOffset(296, H), BackgroundTransparency = 1,
			AutoButtonColor = false, Text = "", ZIndex = 6,
		}, bar)

		local function clampPos(cx, cy)
			local vp = sg.AbsoluteSize
			local vx, vy = vp.X > 0 and vp.X or 800, vp.Y > 0 and vp.Y or 400
			cx = math.clamp(cx, W / 2 + 2, math.max(W / 2 + 2, vx - W / 2 - 2))
			cy = math.clamp(cy, 0, math.max(0, vy - H))
			return cx, cy
		end
		local function place(cx, cy)
			cx, cy = clampPos(cx, cy)
			bar.Position = UDim2.fromOffset(cx, cy)
			return cx, cy
		end

		local collapsed, savedX, savedY = false, 0, 8
		local pill = new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(96, 22),
			Position = UDim2.fromOffset(0, 2), BackgroundTransparency = 1,
			AutoButtonColor = false, Text = "", Visible = false, ZIndex = 30,
		}, sg)
		local pillBar = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(46, 5), BackgroundColor3 = Color3.fromRGB(240, 240, 244),
			BorderSizePixel = 0, ZIndex = 31,
		}, pill)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, pillBar)
		new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pillBar)
		loopTween(pillBar, 1.6, { BackgroundTransparency = 0.3 })

		local ready = false
		local function collapse()
			if collapsed or not ready then return end
			collapsed = true
			savedX, savedY = bar.Position.X.Offset, bar.Position.Y.Offset
			tw(bar, 0.3, { Position = UDim2.fromOffset(savedX, -H - 12) })
			tw(scale, 0.3, { Scale = 0.6 })
			pill.Position = UDim2.fromOffset(savedX, 2)
			pillBar.Size = UDim2.fromOffset(10, 5)
			pill.Visible = true
			tw(pillBar, 0.35, { Size = UDim2.fromOffset(46, 5) }, Enum.EasingStyle.Back)
			task.delay(0.32, function() if collapsed and bar.Parent then bar.Visible = false end end)
		end
		local function expand()
			if not collapsed then return end
			collapsed = false
			bar.Visible = true
			scale.Scale = 0.85
			tw(bar, 0.5, { Position = UDim2.fromOffset(savedX, savedY) }, Enum.EasingStyle.Back)
			tw(scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(pillBar, 0.18, { Size = UDim2.fromOffset(10, 5) })
			task.delay(0.2, function() if not collapsed and pill.Parent then pill.Visible = false end end)
		end
		give(pill.Activated:Connect(expand))

		local pressed, moved = false, false
		local beganInput, startIn, startX, startY, inputConn
		local fromLock, lastSwipe = false, 0
		local lastY, lastT = 0, 0
		local function release()
			if not pressed then return end
			pressed = false
			if inputConn then pcall(function() inputConn:Disconnect() end) inputConn = nil end
			tw(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			if moved then
				lastSwipe = os.clock()
				if not locked then savePos(bar.Position.X.Offset, bar.Position.Y.Offset) end
			elseif not fromLock then
				pcall(function() Lib:Toggle() end)
				tw(ring, 0.12, { Thickness = 3 })
				task.delay(0.14, function() if ring.Parent then tw(ring, 0.25, { Thickness = 1.5 }) end end)
			end
		end
		local function begin(input, lock)
			if not ready or pressed then return end
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
			pressed, moved, fromLock = true, false, lock
			beganInput, startIn = input, input.Position
			lastY, lastT = input.Position.Y, os.clock()
			startX, startY = bar.Position.X.Offset, bar.Position.Y.Offset
			tw(scale, 0.08, { Scale = 0.95 })
			if inputConn then pcall(function() inputConn:Disconnect() end) end
			inputConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then release() end
			end)
		end
		give(main.InputBegan:Connect(function(input) begin(input, false) end))
		give(lockBtn.InputBegan:Connect(function(input) begin(input, true) end))
		give(lockBtn.Activated:Connect(function()
			if os.clock() - lastSwipe > 0.35 then setLocked(not locked) end
		end))
		give(UIS.InputChanged:Connect(function(input)
			if not pressed then return end
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
			local d = input.Position - startIn
			if not moved and d.Magnitude > 14 then moved = true end
			local now = os.clock()
			local vy = (lastY - input.Position.Y) / math.max(now - lastT, 0.001)
			lastY, lastT = input.Position.Y, now
			local flick = vy > 700 and d.Y < -20 and math.abs(d.X) < -d.Y * 1.3
			local push = startY + d.Y < -30 and math.abs(d.X) < -d.Y * 1.3
			if moved and (flick or push) then
				pressed = false
				if inputConn then pcall(function() inputConn:Disconnect() end) inputConn = nil end
				lastSwipe = os.clock()
				tw(scale, 0.2, { Scale = 1 })
				collapse()
				return
			end
			if moved and not locked then place(startX + d.X, startY + d.Y) end
		end))
		give(UIS.InputEnded:Connect(function(input)
			if pressed and (input == beganInput or input.UserInputType == Enum.UserInputType.MouseButton1) then release() end
		end))

		local sx, sy = loadPos()
		local vp = sg.AbsoluteSize
		local cx, cy = clampPos(sx or ((vp.X > 0 and vp.X or 800) / 2), sy or (inset + 8))
		bar.Position = UDim2.fromOffset(cx, -H - 12)
		scale.Scale = 0.85
		tw(bar, 0.6, { Position = UDim2.fromOffset(cx, cy) }, Enum.EasingStyle.Back)
		tw(scale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.65, function() ready = true end)

		local hk = 0
		give(RunService.Heartbeat:Connect(function(dt)
			if locked and not Lib.CantDragForced then Lib.CantDragForced = true end
			hk = hk + dt
			if hk < 1 then return end
			hk = 0
			hideNative(Lib)
			if ready and not pressed and not collapsed then place(bar.Position.X.Offset, bar.Position.Y.Offset) end
		end))
	end
end

local WU_BG = {}
do
	local ALPHA, CTRL = 0.64, 0.78
	local function findOverlay(Lib)
		local sg = Lib.ScreenGui
		if not sg then return end
		for _, c in ipairs(sg:GetChildren()) do
			if c:IsA("ImageLabel") and not c.Active and c.BackgroundTransparency == 1
				and math.abs(c.ImageTransparency - 0.75) < 0.001 and c:FindFirstChildOfClass("UICorner") then
				return c
			end
		end
	end
	local function theme(Lib)
		pcall(function()
			Lib.Scheme.FontColor = Color3.fromRGB(215, 215, 222)
			Lib.Scheme.AccentColor = Color3.fromRGB(108, 128, 168)
			Lib.Scheme.OutlineColor = Color3.fromRGB(64, 64, 72)
			Lib:UpdateColorsUsingRegistry()
			Lib:SetFont(Enum.Font.Ubuntu)
		end)
	end
	local function applyAlpha(d)
		if (d:IsA("Frame") or d:IsA("ScrollingFrame")) and d.BackgroundTransparency == 0
			and d.AbsoluteSize.X > 60 and d.AbsoluteSize.Y > 24 then
			d.BackgroundTransparency = CTRL
		end
	end
	local function sweep(Win)
		local main = Win.MainFrame
		if not main then return end
		for _, d in ipairs(main:GetDescendants()) do applyAlpha(d) end
	end
	local function tabFx(Lib)
		local fx = Instance.new("Frame")
		fx.Name = "WuFx"
		fx.BackgroundColor3 = Color3.fromRGB(48, 52, 62)
		fx.BackgroundTransparency = 0.28
		fx.BorderSizePixel = 0
		fx.ClipsDescendants = true
		fx.Size = UDim2.fromScale(1, 1)
		fx.ZIndex = 0
		fx.Visible = false
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, math.max(6, (Lib.CornerRadius or 16) - 4))
		c.Parent = fx
		local dots = {}
		for i = 1, 14 do
			local d = Instance.new("Frame")
			local s = math.random(3, 6)
			d.Size = UDim2.fromOffset(s, s)
			d.BackgroundColor3 = Color3.new(0, 0, 0)
			d.BackgroundTransparency = math.random(12, 42) / 100
			d.BorderSizePixel = 0
			d.ZIndex = 0
			local dc = Instance.new("UICorner")
			dc.CornerRadius = UDim.new(1, 0)
			dc.Parent = d
			d.Parent = fx
			dots[i] = { f = d, x = math.random(), y = math.random(), v = 0.06 + math.random() * 0.14, w = math.random() * 6.28 }
		end
		local t = 0
		Lib:GiveSignal(RunService.Heartbeat:Connect(function(dt)
			local tab = Lib.ActiveTab
			local btn = tab and tab.Button
			if not btn or not btn.Parent then fx.Visible = false return end
			if fx.Parent ~= btn then fx.Parent = btn end
			fx.Visible = true
			t = t + dt
			for _, p in ipairs(dots) do
				p.x = p.x + p.v * dt
				if p.x > 1.05 then p.x = -0.05 p.y = math.random() end
				p.f.Position = UDim2.fromScale(p.x, math.clamp(p.y + math.sin(t * 2 + p.w) * 0.08, 0.05, 0.92))
			end
		end))
		Lib:OnUnload(function() pcall(function() fx:Destroy() end) end)
	end
	function WU_BG.apply(Lib, Win)
		theme(Lib)
		pcall(function() WU_BAR.make(Lib, Win) end)
		local ok, err = pcall(function() Win:SetBackgroundImage(WU_BG_URL) end)
		if not ok then warn("[钓鱼大师] 背景图设置失败:", err) return end
		local overlay = findOverlay(Lib)
		pcall(function()
			local own = Instance.new("ImageLabel")
			own.Name = "WuBG"
			own.Active = false
			own.BackgroundTransparency = 1
			own.Image = overlay and overlay.Image or ""
			own.ImageTransparency = 1 - ALPHA
			own.ScaleType = Enum.ScaleType.Crop
			own.Size = UDim2.fromScale(1, 1)
			own.ZIndex = 0
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, Lib.CornerRadius or 16)
			c.Parent = own
			own.Parent = Win.MainFrame
		end)
		if overlay then overlay.ImageTransparency = 1 end
	end
	function WU_BG.tab(Lib, Win)
		pcall(function() sweep(Win) end)
		pcall(function() tabFx(Lib) end)
		pcall(function()
			local main = Win.MainFrame
			if not main then return end
			-- 事件监听新控件，仅在切页时补扫，避免每秒全量 GetDescendants
			Lib:GiveSignal(main.DescendantAdded:Connect(function(d)
				task.defer(function()
					if d and d.Parent then applyAlpha(d) end
				end)
			end))
			local last = nil
			Lib:GiveSignal(RunService.Heartbeat:Connect(function()
				if not main.Visible then last = nil return end
				if Lib.ActiveTab ~= last then
					last = Lib.ActiveTab
					sweep(Win)
				end
			end))
			-- 首次布局完成前尺寸为 0，补几次延迟扫描；窗口重新显示时也补扫
			for _, t in ipairs({ 0.6, 1.5, 4 }) do
				task.delay(t, function() if main.Parent then pcall(sweep, Win) end end)
			end
			Lib:GiveSignal(main:GetPropertyChangedSignal("Visible"):Connect(function()
				if main.Visible then task.delay(0.15, function() pcall(sweep, Win) end) end
			end))
		end)
	end
end

-- ===================== 2. Obsidian UI 库加载 =====================
local LIB_URLS = {
	"https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua",
	"https://cdn.jsdelivr.net/gh/deividcomsono/Obsidian@main/Library.lua",
}
local Obsidian, libErr
for _ = 1, 2 do
	for _, url in ipairs(LIB_URLS) do
		local ok, res = pcall(function() return loadstring(game:HttpGet(url))() end)
		if ok and type(res) == "table" then Obsidian = res break end
		libErr = tostring(res)
	end
	if Obsidian then break end
	task.wait(1)
end
if not Obsidian then
	warn("[钓鱼大师] UI 库加载失败:", libErr)
	return "UI_FAIL"
end
env.__FISH_OBSIDIAN = Obsidian
Obsidian.ForceCheckbox = false

local function alive()
	return MY_GEN == env.__FISH_GEN and env.__FISH_OBSIDIAN == Obsidian and not Obsidian.Unloaded
end
local function notify(msg, dur)
	pcall(function() Obsidian:Notify(tostring(msg), dur or 2.5) end)
end

-- ===================== 3. 配置与运行状态 =====================
local CFG = {
	chargeTime = 1.5,
	perfectCast = true,
	perfectTarget = 0.90,
	waitBiteTimeout = 45,
	reelTimeout = 180,
	collectDelay = 0.35,
	tick = 0.1,
	loopGap = 0.25,    -- 一轮结束到下一轮开始的间隔
	pollGap = 0.2,     -- 等待空闲/等待收获页时的轮询间隔
	tapHold = 0.07,    -- 收鱼页点击按住时长
	tapGap = 0.14,     -- 两次点击间隔
	fast = true,       -- 极速模式（UI 可切换）
	useSkill = false,        -- 默认关闭：加载脚本后不自动开启任何功能
	skillInterval = 0.35,
	skillSlots = { true, true, true, true },
	reelMode = "fp",       -- fp=电脑端 FishingPrimary | btn=手机端按钮
	reelIdleInterval = 0.15,
	reelBurstEvery = 3.0,
	reelBurstDuration = 0.6,
	reelBurstInterval = 0.04,
	autoRepeatQuest = false,  -- 默认关闭：加载脚本后不自动开启任何功能
	autoQTE = false,         -- 收线小游戏方向键自动应答（默认关闭）
	questDifficulty = "Easy",
}

-- 极速 / 稳妥 两套节奏：极速模式把所有“固定等待”压到 1~2 帧，用状态轮询代替定时睡眠
local SPEED = {
	safe = { collectDelay = 0.35, tick = 0.1, loopGap = 0.25, pollGap = 0.2, tapHold = 0.07, tapGap = 0.14,
		reelIdleInterval = 0.15, reelBurstEvery = 3.0, reelBurstDuration = 0.6, reelBurstInterval = 0.04 },
	fast = { collectDelay = 0.04, tick = 0.03, loopGap = 0.03, pollGap = 0.03, tapHold = 0.03, tapGap = 0.05,
		reelIdleInterval = 0.06, reelBurstEvery = 1.0, reelBurstDuration = 0.5, reelBurstInterval = 0.03 },
}
local function applySpeed(fast)
	CFG.fast = fast and true or false
	for k, v in pairs(fast and SPEED.fast or SPEED.safe) do CFG[k] = v end
end
applySpeed(CFG.fast)

local state = {
	active = false,
	pausedByQuest = false,
	conn = nil,
	rod = nil,
	phase = "待机",
	fishName = "无",
	lastCast = 0,
	reelCount = 0,
	caught = 0,
	startTime = 0,
	wanted = false,  -- 用户是否希望保持钓鱼：默认 false（不自动开），startAuto 时置 true
	lastToggle = 0,  -- 最近一次用户点开关的时间（防状态同步误翻转）
	skillEnabled = CFG.useSkill == true, -- 独立于自动钓鱼启停的技能开关状态
	currentIsland = "检测中",
	currentIslandId = nil,
	selling = false,
	busyJob = nil,   -- 统一作业互斥锁："quest" / "sell" / nil；优先级 任务 > 卖鱼
	stopWhenRoundDone = false,  -- 请求钓完当前这一轮后停止（卖鱼/接任务让位用，不打断当前轮）
	runId = 0,       -- 主循环代号：旧循环据此自行退出，不再硬 cancel
	loops = 0,       -- 正在运行的主循环线程数（保证同一时刻最多 1 个）
	starting = false,
	startCancel = false,
}

-- 前置声明，消除全局表回溯依赖
local startAuto, stopAuto, startQuestRepeat, stopQuestRepeat, stopNav, nav
local detectCurrentIsland
local startQteWorker, stopQteWorker
local skillToggle, startSkillWorker, stopSkillWorker  -- 前置声明：技能开关独立于钓鱼启停
local waitFishingRoundDone  -- 前置声明：等钓完这一轮再停（questJob 会用到，定义在其后）

-- ===================== 4. 钓鱼核心逻辑 =====================
local cachedSlots = {}
local slotMiss = {}
local function getSkillSlot(n)
	if slotMiss[n] and os.clock() < slotMiss[n] then return nil end
	local cached = cachedSlots[n]
	if cached and cached.Parent then
		-- 若移动端槽位有 Locked，仍需检查是否解锁/锁定
		local h = cached:FindFirstChild("Holder")
		local lk = h and h:FindFirstChild("Locked")
		if not (lk and lk.Visible) then return cached end
		return nil
	end
	cachedSlots[n] = nil
	local ok, btn = pcall(function()
		local rod = me.PlayerGui and me.PlayerGui:FindFirstChild("Rod")
		if not rod then return nil end
		local mobile = rod:FindFirstChild("Mobile")
		local slot = mobile and mobile:FindFirstChild("Slots") and mobile.Slots:FindFirstChild("Slot" .. n)
		if slot then
			cachedSlots[n] = slot
			local h = slot:FindFirstChild("Holder")
			local locked = h and h:FindFirstChild("Locked")
			if not (locked and locked.Visible) then return slot end
			return nil
		end
		local desktop = rod:FindFirstChild("Desktop")
		if desktop then
			for _, d in ipairs(desktop:GetDescendants()) do
				if (d:IsA("ImageButton") or d:IsA("TextButton")) and d.Name ~= "SlotTemplate" then
					local ord = d:FindFirstChild("Order")
					if ord and tostring(ord.Text) == tostring(n) then
						cachedSlots[n] = d
						return d
					end
				end
			end
		end
		return nil
	end)
	if ok and btn then return btn end
	slotMiss[n] = os.clock() + 3  -- 找不到/未解锁：3 秒内不再重扫界面
	return nil
end

local function pressSkill()
	if type(firesignal) ~= "function" then return 0 end
	local fired = 0
	for n = 1, 4 do
		if CFG.skillSlots[n] then
			local slot = getSkillSlot(n)
			if slot and pcall(function() firesignal(slot.Activated) end) then
				fired = fired + 1
			end
		end
	end
	return fired
end

local _fcMod
local function getFC()
	if _fcMod then return _fcMod end
	local ok, fc = pcall(function() return require(RS.Controllers.FishingController) end)
	if ok and type(fc) == "table" then _fcMod = fc return fc end
	return nil
end

-- 退出当前钓鱼会话：直接 Fire FishGiveUp 包（实测 Reeling -> Escaped），
-- 避免卖鱼/接任务时角色仍卡在钓鱼态导致对话/靠近被拦截。
local _fishPackets
local _fpScanAt = -99
local function giveUpFishing()
	local ok, before = pcall(function()
		local fc = getFC()
		return fc and fc.GetState and fc.GetState(fc) or nil
	end)
	if not ok then return false end
	-- Idle/Idling/Escaped 视为已空闲，无需 give up
	if before == "Idling" or before == "Idle" or before == "Escaped" then return true end
	local fired = pcall(function()
		if not _fishPackets and os.clock() - _fpScanAt > 10 then
			_fpScanAt = os.clock()  -- 找不到时 10 秒内不再扫描整个 ReplicatedStorage
			for _, d in ipairs(RS:GetDescendants()) do
				if d.Name == "FishingPackets" and d:IsA("ModuleScript") then
					_fishPackets = require(d); break
				end
			end
		end
		if _fishPackets and _fishPackets.FishGiveUp then _fishPackets.FishGiveUp:Fire() end
	end)
	task.wait(0.3)
	return fired
end

local _fpInst
local function getFP()
	if _fpInst and _fpInst.Parent then return _fpInst end
	local ok, fp = pcall(function() return RS.Inputs.FishingContext.FishingPrimary end)
	_fpInst = ok and fp or nil
	return _fpInst
end

local function getReelButton()
	local ok, btn = pcall(function()
		local rod = me.PlayerGui and me.PlayerGui:FindFirstChild("Rod")
		if not rod then return nil end
		local p = rod:FindFirstChild("Mobile") or rod:FindFirstChild("Desktop") or rod
		return p:FindFirstChild("FishingActionButton")
	end)
	return ok and btn or nil
end

local function fcall(fc, name, ...)
	if not fc then return nil end
	local fn = fc[name]
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	return ok and v or nil
end

local function getState()
	return fcall(getFC(), "GetState") or "?"
end

-- 技能独立 worker：仅由「自动使用技能」开关控制，不依赖自动钓鱼主循环。
-- 只在收线阶段（FirstPull/Reeling）按技能；其余时间 0.5s 轻量待命，不再全程狂点。
local skillWorker = { token = 0, running = false }
startSkillWorker = function()
	if skillWorker.running then return end
	skillWorker.running = true
	local token = skillWorker.token
	task.spawn(function()
		while skillWorker.running and token == skillWorker.token and alive() do
			local wait_ = 0.5
			local ok = pcall(function()
				if not state.skillEnabled then return end
				if state.selling or state.busyJob ~= nil or (quest and quest.busy) then return end
				local pg = me.PlayerGui
				local d = pg and pg:FindFirstChild("Dialogue")
				local fr = d and d:FindFirstChild("Frame")
				if fr and fr.Visible then return end
				local st = getState()
				if st == "Reeling" or st == "FirstPull" then
					pressSkill()
					wait_ = math.max(0.1, CFG.skillInterval)
				end
			end)
			task.wait(ok and wait_ or 1)
		end
		if token == skillWorker.token then skillWorker.running = false end
	end)
end
stopSkillWorker = function()
	skillWorker.token = skillWorker.token + 1
	skillWorker.running = false
end

-- QTE 自动应答：收线时 ReelCounterGui 的 Left/Right/Up(/Down) 提示亮起（透明度高->低的上升沿）→ 触发对应方向键。
-- 仅在 FirstPull/Reeling 阶段轮询（0.04s），其余时间 0.5s 待命；提示元素缓存，不再每帧遍历。
local QTE_MAP = { left = { "Left", "QTE_A" }, right = { "Right", "QTE_D" }, up = { "Up", "QTE_W" }, down = { "Down", "QTE_S" } }
local qte = { token = 0, running = false, count = 0, cd = {}, prev = {}, acts = {}, glows = {}, glowAt = {} }
local function qteAct(dir)
	local a = qte.acts[dir]
	if a and a.Parent then return a end
	local ok, v = pcall(function() return RS.Inputs.FishingQTEContext:FindFirstChild(QTE_MAP[dir][2]) end)
	a = ok and v or nil
	qte.acts[dir] = a
	return a
end
local function qteLit(dir, g)
	local e = g:FindFirstChild(QTE_MAP[dir][1])
	if not e then return false end
	local list = qte.glows[dir]
	local now = os.clock()
	if not list or list.e ~= e or now - (qte.glowAt[dir] or 0) > 1.5 then
		list = { e = e }
		for _, c in ipairs(e:GetDescendants()) do
			if c:IsA("ImageLabel") and (c.Name == "Glow" or c.Name == "Fade" or c.Name == "Success") then list[#list + 1] = c end
		end
		qte.glows[dir], qte.glowAt[dir] = list, now
	end
	for i = 1, #list do
		local c = list[i]
		if c.Parent and c.Visible and c.ImageTransparency < 0.5 then return true end
	end
	return false
end
local function qteFire(dir, token)
	local a = qteAct(dir)
	if not a then return end
	local t = os.clock()
	if t - (qte.cd[dir] or 0) < 0.8 then return end
	qte.cd[dir] = t
	pcall(function() a:Fire(true) end)
	task.wait(0.05)
	pcall(function() a:Fire(false) end)  -- 无论是否被停掉，都补发松开
	qte.count = qte.count + 1
end
startQteWorker = function()
	if qte.running then return end
	qte.running = true
	local token = qte.token
	task.spawn(function()
		while qte.running and token == qte.token and alive() do
			local wait_ = 0.5
			pcall(function()
				if not CFG.autoQTE then return end
				local st = getState()
				if st ~= "Reeling" and st ~= "FirstPull" then
					qte.prev = {}
					return
				end
				wait_ = 0.04
				local pg = me.PlayerGui
				local g = pg and pg:FindFirstChild("ReelCounterGui")
				if not g then return end
				for dir in pairs(QTE_MAP) do
					local lit = qteLit(dir, g)
					if lit and not qte.prev[dir] then qteFire(dir, token) end
					qte.prev[dir] = lit
				end
			end)
			task.wait(wait_)
		end
		if token == qte.token then qte.running = false end
	end)
end
stopQteWorker = function()
	qte.token = qte.token + 1
	qte.running = false
end

local function isAliveChar()
	local ch = me.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

local function isRod(inst)
	if not inst or not inst:IsA("Tool") then return false end
	local ok1, uid = pcall(function() return inst:GetAttribute("uid") end)
	local ok2, weight = pcall(function() return inst:GetAttribute("weight") end)
	local ok3, id = pcall(function() return inst:GetAttribute("id") end)
	if (ok1 and uid ~= nil) or (ok2 and weight ~= nil) or (ok3 and id ~= nil) then return false end
	return true
end

local function findRod()
	for _, t in ipairs(me.Character and me.Character:GetChildren() or {}) do
		if isRod(t) then return t, true end
	end
	local bp = me:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if isRod(t) then return t, false end
		end
	end
	return nil, false
end

local function equipRod()
	local rod, equipped = findRod()
	if not rod then notify("未找到鱼竿（请确认物品栏里有钓竿）") return false end
	if equipped then state.rod = rod return true end
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then notify("角色未就绪") return false end
	pcall(function() hum:EquipTool(rod) end)
	task.wait(0.35)
	local _, nowEq = findRod()
	if not nowEq then notify("装备鱼竿失败，请手动装备") return false end
	state.rod = rod
	return true
end

local function cast()
	local fp = getFP()
	if not fp then notify("钓鱼输入不可用") return false end
	local _, eq = findRod()
	if not eq then
		if not equipRod() then return false end
		task.wait(0.25)
	end
	local fc = getFC()
	local function doCharge()
		pcall(function() fp:Fire(true) end)
		local t0 = os.clock()
		if CFG.perfectCast then
			while state.active and alive() and os.clock() - t0 < CFG.chargeTime do
				local lv = fcall(fc, "GetLuckBarValue") or 0
				if lv >= CFG.perfectTarget then break end
				task.wait(0.02)
			end
		else
			while state.active and alive() and os.clock() - t0 < CFG.chargeTime do
				task.wait(0.08)
			end
		end
		pcall(function() fp:Fire(false) end)
	end
	doCharge()
	state.lastCast = os.clock()
	local st = fc and fcall(fc, "GetState") or nil
	if st ~= "Throwing" and st ~= "Waiting" and st ~= "Holding" then
		-- 不再固定睡 0.35s：状态一进入抛竿/等待就立刻继续，没进入才补一次蓄力
		local t1 = os.clock()
		repeat
			task.wait(0.02)
			st = fc and fcall(fc, "GetState") or nil
		until os.clock() - t1 > (CFG.fast and 0.2 or 0.35) or st == "Throwing" or st == "Waiting" or st == "Holding" or not state.active
		if state.active and alive() and st ~= "Throwing" and st ~= "Waiting" and st ~= "Holding" then doCharge() end
	end
	return true
end

local function fishNameReal()
	local si = me.PlayerGui and me.PlayerGui:FindFirstChild("SessionInfo")
	local fn = si and si:FindFirstChild("FishName", true)
	if fn and fn.Text and fn.Text ~= "" and fn.Text ~= "Fish Name" then
		return fn.Text
	end
	return nil
end

local lootLbl, lootScanAt, lootWasVis = nil, -99, false
local function lootVisible()
	local pg = me.PlayerGui
	local loot = pg and pg:FindFirstChild("Loot")
	local fishing = loot and loot:FindFirstChild("Fishing")
	if not fishing then return false end
	local okf, fvis = pcall(function() return fishing.Visible end)
	if not okf or not fvis then lootWasVis = false return false end
	if not lootWasVis then lootWasVis = true; lootScanAt = -99 end  -- 刚弹出：不等节流，立即识别
	-- 命中缓存：不再每次遍历整个 Loot 界面
	if lootLbl and lootLbl.Parent and lootLbl:IsDescendantOf(fishing) then
		local ok, vis = pcall(function() return lootLbl.Visible and tostring(lootLbl.Text):find("Fish Caught") ~= nil end)
		if ok and vis then return true end
	end
	if os.clock() - lootScanAt < 0.15 then return false end
	lootScanAt = os.clock()
	for _, d in ipairs(fishing:GetDescendants()) do
		if d:IsA("TextLabel") and tostring(d.Text):find("Fish Caught") then
			local ok, vis = pcall(function() return d.Visible end)
			if ok and vis then lootLbl = d return true end
		end
	end
	return false
end

local tapDown  -- 当前按下未抬起的合成输入：{kind,x,y}；被中断时由 releaseInputs 补抬起
-- 记录玩家真实手指：玩家正在拖视角时，脚本不往屏幕中心打合成触摸（会打断/抢占视角拖动）
local realTouch, inputConns = {}, {}
inputConns[#inputConns + 1] = UIS.InputBegan:Connect(function(io)
	if io.UserInputType == Enum.UserInputType.Touch and not tapDown then realTouch[io] = os.clock() end
end)
inputConns[#inputConns + 1] = UIS.InputChanged:Connect(function(io)
	if io.UserInputType == Enum.UserInputType.Touch and realTouch[io] and not tapDown then realTouch[io] = os.clock() end
end)
inputConns[#inputConns + 1] = UIS.InputEnded:Connect(function(io)
	realTouch[io] = nil
end)
local function userTouching()
	local now = os.clock()
	for io, t in pairs(realTouch) do
		if now - t > 3 then realTouch[io] = nil else return true end
	end
	return false
end
local function waitUserIdle(maxWait)
	local t0 = os.clock()
	while userTouching() and os.clock() - t0 < maxWait do task.wait(0.1) end
end
-- 触摸事件：先用原来已验证能点掉“Fish Caught”的布尔写法（按下 true / 抬起 false），
-- 再补发数值 End(2)+Cancel(3) 清理：若执行器把 false 当成 Begin 而留下“幽灵手指”（表现为屏幕只能缩放不能滑动），
-- 这一步会把它结束掉；若本来就正常，多发的 End 无副作用。
local function endTouch(x, y)
	pcall(function() VIM:SendTouchEvent(1, 2, x, y) end)
	pcall(function() VIM:SendTouchEvent(1, 3, x, y) end)
end
local function screenCenter()
	local vp = WS.CurrentCamera and WS.CurrentCamera.ViewportSize
	return vp and math.floor(vp.X / 2) or 300, vp and math.floor(vp.Y / 2) or 300
end
local function tap(kind, x, y, hold)
	tapDown = { kind = kind, x = x, y = y }
	local layer = (kind == "touchG") and game or UIS
	if kind == "mouse" then
		pcall(function() VIM:SendMouseButtonEvent(x, y, 0, true, UIS, 1) end)
		task.wait(hold)
		pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, UIS, 1) end)
	else
		pcall(function() VIM:SendTouchEvent(1, true, x, y, layer) end)
		task.wait(hold)
		pcall(function() VIM:SendTouchEvent(1, false, x, y, layer) end)
		endTouch(x, y)
	end
	tapDown = nil
end

-- 释放所有可能残留的合成输入（触摸/鼠标/抛竿键），防止手机端视角被幽灵手指锁住
local function releaseInputs()
	local t = tapDown
	tapDown = nil
	local x, y
	if t then x, y = t.x, t.y else x, y = screenCenter() end
	if t and t.kind == "mouse" then
		pcall(function() VIM:SendMouseButtonEvent(x, y, 0, false, UIS, 1) end)
	end
	endTouch(x, y)
	local fp = getFP()
	pcall(function() if fp then fp:Fire(false) end end)
end

-- 收鱼页是否还开着：直接看 Loot.Fishing 容器是否可见（比找文字标签稳，不受节流影响）
local function lootPageOpen()
	local pg = me.PlayerGui
	local loot = pg and pg:FindFirstChild("Loot")
	local fishing = loot and loot:FindFirstChild("Fishing")
	if not fishing then return false end
	local ok, v = pcall(function() return fishing.Visible end)
	return ok and v == true
end

-- 持续点击直到页面真正关闭（最长 3s）：第一下可能被入场动画吞掉，所以每隔 tapGap 再点，
-- 触摸交替 UIS/game 两种写法，连点 4 次仍没关再补鼠标；已关闭则连续 2 次确认后立即返回。
local function collect()
	if not lootVisible() then return false end
	local cx, cy = screenCenter()
	local t0, n, gone = os.clock(), 0, 0
	while os.clock() - t0 < 3 and alive() do
		n = n + 1
		tap((n % 2 == 1) and "touchU" or "touchG", cx, cy, CFG.tapHold)
		if n >= 4 and n % 2 == 0 and lootPageOpen() then tap("mouse", cx, cy, 0.05); endTouch(cx, cy) end
		task.wait(CFG.tapGap)
		if lootPageOpen() then gone = 0 else
			gone = gone + 1
			if gone >= 2 then break end
		end
	end
	task.wait(CFG.collectDelay)
	return true
end

-- 背包鱼数量：无闭包遍历 + 1s 缓存；关键点用 fishCount(true) 强制重算
local fcCache = { n = 0, t = -99 }
local function fishCount(force)
	local now = os.clock()
	if not force and now - fcCache.t < 1 then return fcCache.n end
	local bp = me:FindFirstChild("Backpack")
	local n = 0
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:GetAttribute("uid") then n = n + 1 end
		end
	end
	fcCache.n, fcCache.t = n, now
	return n
end

-- ===================== 5. 自动重复任务系统 =====================
local quest = { listening = false, workerAlive = false, conns = {}, token = 0, busy = false, lastComplete = 0, seen = setmetatable({}, { __mode = "k" }) }

local function hasActiveQuest()
	local q = me.PlayerGui and me.PlayerGui:FindFirstChild("Quests")
	local req = q and q:FindFirstChild("Frame") and q.Frame:FindFirstChild("Tile")
		and q.Frame.Tile:FindFirstChild("Items") and q.Frame.Tile.Items:FindFirstChild("Requirement001")
	if not req then return false end
	for _, d in ipairs(req:GetDescendants()) do
		if d:IsA("TextLabel") then
			local ok, t = pcall(function() return d.Text end)
			if ok and t and t:find("%d+/%d+") then return true end
		end
	end
	return false
end

local function nearestQuestNPC()
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local islands = WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	if not islands then return nil end
	local best, bestD = nil, math.huge
	for _, isl in ipairs(islands:GetChildren()) do
		local inter = isl:FindFirstChild("Interactives")
		if inter then
			for _, c in ipairs(inter:GetChildren()) do
				if c:IsA("Model") and c.Name:find("npc_main_island") then
					local nh = c:FindFirstChild("HumanoidRootPart")
					if nh then
						local d = (nh.Position - hrp.Position).Magnitude
						if d < bestD then bestD = d; best = c end
					end
				end
			end
		end
	end
	return best, bestD
end

local function normOpt(s)
	return tostring(s or ""):gsub("[%p%s%c]", ""):lower()
end

local function fireGuiButton(btn)
	if not btn then return false end
	if type(firesignal) == "function" then
		pcall(function() firesignal(btn.Activated) end)
		pcall(function() firesignal(btn.MouseButton1Click) end)
		pcall(function() firesignal(btn.MouseButton1Down) end)
		pcall(function() firesignal(btn.MouseButton1Up) end)
		return true  -- 已触发，不再叠加 getconnections / Activate，避免回调被重复执行
	end
	local fired = false
	pcall(function()
		if type(getconnections) == "function" then
			for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
				for _, c in ipairs(getconnections(sig) or {}) do
					pcall(function() if c.Function then c.Function() end end)
					fired = true
				end
				if fired then break end
			end
		end
	end)
	if not fired then
		pcall(function() btn:Activate() fired = true end)
	end
	return fired
end

local function optionTextMatches(text, name)
	local a, b = normOpt(text), normOpt(name)
	if a == "" or b == "" then return false end
	if a == b then return true end
	-- 模糊：Let's go / Let's Go! / LETS GO 都能命中
	if #b >= 4 and (a:find(b, 1, true) or b:find(a, 1, true)) then return true end
	return false
end

local function clickDialogueOption(name)
	local f = me.PlayerGui:FindFirstChild("Dialogue") and me.PlayerGui.Dialogue:FindFirstChild("Frame")
	local actions = f and f:FindFirstChild("Actions")
	if not actions then return false end
	for _, c in ipairs(actions:GetDescendants()) do
		if c:IsA("TextButton") or c:IsA("ImageButton") or c:IsA("GuiButton") then
			local texts = {}
			local title = c:FindFirstChild("Title")
			if title and title:IsA("TextLabel") then
				local ok, x = pcall(function() return title.Text end)
				if ok and x then texts[#texts + 1] = x end
			end
			if c:IsA("TextButton") then
				local ok, x = pcall(function() return c.Text end)
				if ok and x and x ~= "" then texts[#texts + 1] = x end
			end
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("TextLabel") then
					local ok, x = pcall(function() return d.Text end)
					if ok and x and x ~= "" then texts[#texts + 1] = x end
				end
			end
			for _, x in ipairs(texts) do
				if optionTextMatches(x, name) then
					if fireGuiButton(c) then return true end
				end
			end
		end
	end
	return false
end

local function waitClickOption(name, timeout)
	local t0 = os.clock()
	while alive() and os.clock() - t0 < (timeout or 8) do
		-- 对话可能被收获页挡住，等待期间持续清一次
		if lootVisible() then pcall(collect) end
		if clickDialogueOption(name) then
			task.wait(0.12)
			-- 点后若选项还在，再点一次防吞输入
			if clickDialogueOption(name) then end
			return true
		end
		task.wait(0.12)
	end
	return false
end

local function currentOptions()
	local f = me.PlayerGui:FindFirstChild("Dialogue") and me.PlayerGui.Dialogue:FindFirstChild("Frame")
	local act = f and f:FindFirstChild("Actions")
	local r = {}
	if act then
		for _, c in ipairs(act:GetDescendants()) do
			if c:IsA("TextLabel") or c:IsA("TextButton") then
				local ok, x = pcall(function() return c.Text end)
				local ok2, v = pcall(function() return c.Visible end)
				if ok and ok2 and v and x and x ~= "" and x ~= "Option A" then
					r[#r + 1] = x
				end
			end
		end
	end
	return r
end

local function hasOpt(name)
	for _, x in ipairs(currentOptions()) do
		if optionTextMatches(x, name) then return true end
	end
	return false
end

local function dialogueOpen()
	local d = me.PlayerGui and me.PlayerGui:FindFirstChild("Dialogue")
	local f = d and d:FindFirstChild("Frame")
	local ok, v = pcall(function() return f and f.Visible end)
	return ok and v == true
end

-- 兜底关闭对话框（对话开着会锁住手机端视角/移动）。绝不点 Abandon。
local CLOSE_OPTS = { "Goodbye", "Bye", "Not yet", "Keep Going", "Close", "OK", "Back" }
local function closeDialogue()
	for _ = 1, 6 do
		if not dialogueOpen() then return true end
		local opts = currentOptions()
		for _, name in ipairs(CLOSE_OPTS) do
			local hit = false
			for _, x in ipairs(opts) do
				if optionTextMatches(x, name) then hit = true break end
			end
			if hit and clickDialogueOption(name) then break end
		end
		task.wait(0.4)
	end
	return not dialogueOpen()
end


local function clearLootBlocking(timeout)
	local t0 = os.clock()
	local limit = timeout or 4
	while alive() and lootVisible() and os.clock() - t0 < limit do
		collect()
		task.wait(0.15)
	end
	return not lootVisible()
end

-- ===================== 平滑平移（锚定 + 高空巡航 + 落点贴地） =====================
-- 旧方案的问题：① 每步只在赋值瞬间关碰撞，下一帧物理又把人从墙里“顶”出来 → 一顿一顿；
--               ② 按目标高度直接下钻 → 钻进地里；③ 单根水平射线 + CanCollide 判断，认不全建筑。
-- 新方案：把 HRP 锚定（整个角色不再参与碰撞/重力/被顶出），沿折线每帧按 dt 匀速移动：
--   起点 → 升到沿途最高障碍物上方（从天空向下打射线采样，跳过不可碰撞物）→ 平飞 → 在落点上空下降；
--   落点用向下射线校正，保证脚踩实地，绝不低于地面。结束立刻解除锚定并清速度。
-- __FISH_MASTER.AVOID.enabled=false：关闭巡航，直线平滑平移。
local AVOID = {
	enabled = true,
	speed = 70,        -- 水平/斜向巡航速度 studs/s（与旧版逐步平移速度相当，服务器可接受）
	sampleStep = 8,    -- 沿途采样间距
	clearance = 3,     -- 越过障碍物的额外净空
	timeout = 8,       -- 单次平移最短超时（实际按距离/速度自动放宽）
	sellSpeed = 40,    -- 卖鱼平移速度 studs/s（比任务靠近更慢更稳）
	ignoreGroundNormalY = 0.5,
}

local function avoidParams(extra)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	pcall(function() rp.IgnoreWater = true end)
	local ex = {}
	pcall(function() if me.Character then ex[#ex + 1] = me.Character end end)
	pcall(function() local c = WS.Cars and WS.Cars:FindFirstChild(tostring(me.UserId)); if c then ex[#ex + 1] = c end end)
	if extra then ex[#ex + 1] = extra end
	rp.FilterDescendantsInstances = ex
	return rp, ex
end

-- 命中是否为需要处理的垂直障碍（车辆避障用；排除地面/斜坡与目标本体）
local function wallHit(hit, target)
	if not (hit and hit.Instance and hit.Instance.CanCollide) then return false end
	if math.abs(hit.Normal.Y) >= AVOID.ignoreGroundNormalY then return false end
	if target and (hit.Position - target).Magnitude < 5 then return false end
	return true
end

-- 角色站立时 HRP 中心离脚底高度
local function standHeight(hum, hrp)
	local h = 3
	pcall(function()
		if hum and hum.RigType == Enum.HumanoidRigType.R15 then h = hum.HipHeight + hrp.Size.Y / 2
		else h = 2 + hrp.Size.Y / 2 end
	end)
	return math.clamp(h, 2, 6)
end

-- (x,z) 处从 fromY 向下找到的第一个“实心”表面高度（跳过不可碰撞的装饰物，最多重试 6 次）
local function solidTopY(x, z, fromY, rp, ex)
	local origin = Vector3.new(x, fromY, z)
	for _ = 1, 6 do
		local hit = WS:Raycast(origin, Vector3.new(0, -(fromY + 600), 0), rp)
		if not hit then return nil end
		if hit.Instance.CanCollide then return hit.Position.Y end
		ex[#ex + 1] = hit.Instance
		rp.FilterDescendantsInstances = ex
	end
	return nil
end

-- 把期望落点校正到“脚踩实地”：从落点上方 8 格向下逐层找地面，
-- 取第一个不高于 落点+5 的实心表面（低矮天花板/屋顶会被跳过；整个地形都高于落点说明埋进地形了，直接抬到地形面）。
local function groundDest(pos, ignore)
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	local sh = standHeight(hum, hrp)
	local ok, floorY = pcall(function()
		local rp, ex = avoidParams(ignore)
		local origin = Vector3.new(pos.X, pos.Y + 8, pos.Z)
		for _ = 1, 6 do
			local hit = WS:Raycast(origin, Vector3.new(0, -40, 0), rp)
			if not hit then return nil end
			local inst = hit.Instance
			if inst.CanCollide then
				if hit.Position.Y <= pos.Y + 5 then return hit.Position.Y end
				if inst:IsA("Terrain") then return hit.Position.Y end
			end
			ex[#ex + 1] = inst
			rp.FilterDescendantsInstances = ex
		end
		return nil
	end)
	if ok and floorY then return Vector3.new(pos.X, math.max(pos.Y, floorY + sh), pos.Z) end
	return pos
end

-- 平滑平移到 dest。opts.ignore=目标模型（射线忽略）；opts.abort=返回 true 则中断；opts.speed=速度。
-- 为什么不再锚定：客户端锚定后位置不会像物理那样连续同步给服务器，终点一次性“瞬移”容易被服务器拉回，
-- 表现就是“滑不动”。这里改为：全程保持角色无碰撞(每个物理步重置) + 每帧设置 CFrame 并清速度，
-- 服务器看到的是连续位移。坐着(车/船)时先下车，否则会把整辆车一起拖着走。
-- 若检测到被反复拉回（实际位置偏离我们设置的位置），自动改用锚定兜底并给出提示。
local _glideCleanup
local function glideTo(dest, opts)
	opts = opts or {}
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp then return false end
	if hum and hum.SeatPart then
		hum.Sit = false
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		local t0 = os.clock()
		while hum.SeatPart and os.clock() - t0 < 1 do task.wait(0.05) end
		task.wait(0.1)
		hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return false end
	end
	local start = hrp.Position
	local rot = hrp.CFrame.Rotation
	local H = Vector3.new(dest.X - start.X, 0, dest.Z - start.Z)
	local hd = H.Magnitude
	local pts = { start, dest }

	if AVOID.enabled and hd > 14 then
		local okP, res = pcall(function()
			local rp, ex = avoidParams(opts.ignore)
			local sh = standHeight(hum, hrp)
			local fromY = math.max(start.Y, dest.Y) + 250
			local n = math.clamp(math.ceil(hd / AVOID.sampleStep), 2, 48)
			local top = -math.huge
			for i = 0, n do
				local t = i / n
				local y = solidTopY(start.X + H.X * t, start.Z + H.Z * t, fromY, rp, ex)
				if y and y > top then top = y end
			end
			local cruise = math.max(start.Y, dest.Y, top + sh + AVOID.clearance)
			local dirH = H / hd
			local rise, fall = math.max(cruise - start.Y, 0), math.max(cruise - dest.Y, 0)
			local a = start + dirH * math.min(rise * 0.5, hd * 0.3)
			local b = dest - dirH * math.min(fall * 0.5, hd * 0.3)
			return { start, Vector3.new(a.X, cruise, a.Z), Vector3.new(b.X, cruise, b.Z), dest }
		end)
		if okP and res then pts = res end
	end

	local segLen, total = {}, 0
	for i = 1, #pts - 1 do
		segLen[i] = (pts[i + 1] - pts[i]).Magnitude
		total = total + segLen[i]
	end
	local function posAt(d)
		for i = 1, #segLen do
			if d <= segLen[i] or i == #segLen then
				local t = segLen[i] > 0 and math.min(d / segLen[i], 1) or 1
				return pts[i]:Lerp(pts[i + 1], t)
			end
			d = d - segLen[i]
		end
		return pts[#pts]
	end

	-- 持续无碰撞
	local parts, orig = {}, {}
	pcall(function()
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then parts[#parts + 1] = d; orig[d] = d.CanCollide end
		end
	end)
	local noclip = RunService.Stepped:Connect(function()
		for i = 1, #parts do parts[i].CanCollide = false end
	end)
	local anchoredFallback = false
	local function cleanup()
		pcall(function() noclip:Disconnect() end)
		for d, c in pairs(orig) do pcall(function() d.CanCollide = c end) end
		pcall(function()
			if hrp and hrp.Parent then
				hrp.Anchored = false
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end
		end)
		if _glideCleanup == cleanup then _glideCleanup = nil end
	end
	_glideCleanup = cleanup

	local speed = tonumber(opts.speed) or AVOID.speed
	local maxT = math.max(AVOID.timeout, total / math.max(speed, 5) * 1.6 + 2)
	local arrived, aborted = false, false
	pcall(function()
		local travelled, t0 = 0, os.clock()
		local expected, fights = nil, 0
		while true do
			local dt = math.min(RunService.Heartbeat:Wait(), 0.1)
			if not alive() or not hrp.Parent then break end
			if opts.abort and opts.abort() then aborted = true break end
			-- 被服务器/脚本反复拉回：改用锚定兜底
			if expected and not anchoredFallback then
				if (hrp.Position - expected).Magnitude > 12 then fights = fights + 1 else fights = 0 end
				if fights >= 5 then
					anchoredFallback = true
					hrp.Anchored = true
					warn("[钓鱼大师] 平移被拉回，改用锚定模式")
				end
			end
			local remain = total - travelled
			if remain <= 0.05 or os.clock() - t0 > maxT then arrived = true break end
			local k = math.clamp(math.min(travelled + 3, remain + 1) / 14, 0.25, 1)
			travelled = math.min(total, travelled + speed * k * dt)
			local p = posAt(travelled)
			expected = p
			hrp.CFrame = CFrame.new(p) * rot
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
		if arrived and hrp.Parent then
			hrp.CFrame = CFrame.new(dest) * rot
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	end)
	cleanup()
	return arrived and not aborted
end
AVOID.glideTo, AVOID.groundDest = glideTo, groundDest
AVOID.release = function()
	local c = _glideCleanup
	if c then pcall(c) end
end

-- 一键解锁：释放残留输入/锚定、关对话框、恢复相机类型与角色状态、退出游戏内钓鱼态。
-- 在停钓、任务/卖鱼结束、守护检测到相机被锁时调用；也有“解锁视角”按钮。
local lastJobEnd = 0
local function unlockView(why)
	lastJobEnd = os.clock()
	pcall(releaseInputs)
	pcall(function() AVOID.release() end)
	pcall(function() if dialogueOpen() then closeDialogue() end end)
	local char = me.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	pcall(function()
		local cam = WS.CurrentCamera
		if cam and cam.CameraType ~= Enum.CameraType.Custom and not (hum and hum.SeatPart) then cam.CameraType = Enum.CameraType.Custom end
		if cam and hum and cam.CameraSubject ~= hum and not hum.SeatPart then cam.CameraSubject = hum end
	end)
	pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
	pcall(function()
		if hum then hum.PlatformStand = false; hum.AutoRotate = true end
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp.Anchored then hrp.Anchored = false end
	end)
	if not state.active then
		local st = getState()
		if st == "Throwing" or st == "Waiting" or st == "FirstPull" or st == "Reeling" then pcall(giveUpFishing) end
	end
end

local function approachNPC(npc, maxDist)
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local nh = npc and npc:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and nh) then return false end
	-- 若坐在车上，先下车避免 CFrame 移动把车带飞
	if hum.SeatPart then
		hum.Sit = false
		task.wait(0.25)
	end
	maxDist = maxDist or 10
	-- 平滑平移到 NPC 旁（落点按 NPC 脚下地面校正）
	local away = Vector3.new(hrp.Position.X - nh.Position.X, 0, hrp.Position.Z - nh.Position.Z)
	if away.Magnitude < 0.1 then away = Vector3.new(nh.CFrame.LookVector.X, 0, nh.CFrame.LookVector.Z) end
	if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
	local dest = groundDest(nh.Position + away.Unit * math.max(4, maxDist - 1.5), npc)
	glideTo(dest, { ignore = npc })
	task.wait(0.1)
	return alive() and (hrp.Position - nh.Position).Magnitude <= maxDist + 2
end

-- 读取当前任务难度：Quests GUI 的 Label 形如 "Volcanic Island: Easy"。
-- 优先用显示的难度续接，尊重玩家在任务界面选的 Easy/Medium/Hard。
local function currentQuestDifficulty()
	local qg = me.PlayerGui and me.PlayerGui:FindFirstChild("Quests")
	if not qg then return nil end
	for _, d in ipairs(qg:GetDescendants()) do
		if d:IsA("TextLabel") then
			local ok, x = pcall(function() return d.Text end)
			if ok and type(x) == "string" then
				local low = x:lower()
				if low:find("medium") then return "Medium" end
				if low:find("hard") then return "Hard" end
				if low:find("easy") then return "Easy" end
			end
		end
	end
	return nil
end

local function acceptCurrentQuest()
	local hrp0 = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local returnCF = hrp0 and hrp0.CFrame or nil

	-- 先清掉“Fish Caught”收获页，避免挡住对话按钮
	clearLootBlocking(4)

	local npc, dist = nearestQuestNPC()
	if not npc then notify("接任务失败：找不到当前岛任务 NPC", 3) return false end
	if (dist or math.huge) > 10 then
		notify("靠近任务 NPC：" .. npc.Name, 2)
		if not approachNPC(npc, 9) then
			notify("接任务失败：无法靠近 NPC", 3)
			return false
		end
		task.wait(0.25)
	end

	clearLootBlocking(2)

	local f = me.PlayerGui:FindFirstChild("Dialogue") and me.PlayerGui.Dialogue:FindFirstChild("Frame")
	local okv, vis = pcall(function() return f and f.Visible end)
	local reuse = okv and vis and (hasOpt("Easy") or hasOpt("Medium") or hasOpt("Hard") or hasOpt("Let's Go") or hasOpt("Lets go"))
	if okv and vis and not reuse then
		for _, o in ipairs({ "Back", "Not yet.", "OK", "Abandon" }) do clickDialogueOption(o) end
		task.wait(0.5)
	end
	if not reuse then
		local pp = npc:FindFirstChild("HumanoidRootPart") and npc.HumanoidRootPart:FindFirstChildOfClass("ProximityPrompt")
		if not pp then notify("接任务失败：NPC 无对话提示", 3) return false end
		pcall(function()
			if type(fireproximityprompt) == "function" then
				fireproximityprompt(pp)
			else
				firesignal(pp.Triggered, pp)
			end
		end)
		pcall(function()
			if type(firesignal) == "function" then
				firesignal(pp.Triggered, me)
				firesignal(pp.PromptButtonHoldBegan, me)
				firesignal(pp.PromptButtonHoldEnded, me)
			end
		end)
	end

	local t0 = os.clock()
	while alive() and os.clock() - t0 < 15 do
		if lootVisible() then clearLootBlocking(1.5) end
		if #currentOptions() > 0 then break end
		task.wait(0.2)
	end

	local function returnSpot()
		if not returnCF then return end
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		glideTo(groundDest(returnCF.Position))  -- 平滑回到接任务前的位置
		pcall(function() hrp.CFrame = CFrame.new(hrp.Position) * returnCF.Rotation end)
	end

	-- 重复任务常见终点按钮：Let's Go / Let's go
	if hasOpt("Let's Go") or hasOpt("Lets go") or hasOpt("Let's go") then
		if waitClickOption("Let's Go", 8) or waitClickOption("Let's go", 3) or waitClickOption("Lets go", 3) then
			notify("任务已重复接取 (Let's Go)", 3)
			task.wait(0.35)
			returnSpot()
			return true
		end
	end
	if hasOpt("Keep Going") or hasOpt("Abandon") then
		notify("当前仍有进行中任务，跳过接取", 2.5)
		returnSpot()
		return false
	end
	-- 跟随当前任务难度：读取 Quests GUI 显示的难度（玩家选的），续接时选同一个。
	-- 读不到才回退到 CFG.questDifficulty。
	local wantDiff = currentQuestDifficulty() or CFG.questDifficulty
	if hasOpt("Easy") or hasOpt("Medium") or hasOpt("Hard") then
		if not hasOpt(wantDiff) then
			-- 当前显示难度不在选项里，尝试其他存在的难度（尊重玩家选择优先）
			wantDiff = hasOpt("Medium") and "Medium" or (hasOpt("Hard") and "Hard" or "Easy")
		end
		if not waitClickOption(wantDiff, 8) then
			notify("难度 " .. wantDiff .. " 点击失败，本次跳过", 3)
			returnSpot()
			return false
		end
		local t1 = os.clock()
		while alive() and os.clock() - t1 < 10 and not hasOpt("Accept") do
			if lootVisible() then clearLootBlocking(1) end
			task.wait(0.2)
		end
		if not waitClickOption("Accept", 8) then
			notify("接任务失败：无 Accept", 3)
			returnSpot()
			return false
		end
		local t2 = os.clock()
		while alive() and os.clock() - t2 < 10 do
			if hasOpt("OK") then break end
			if hasOpt("Let's Go") or hasOpt("Let's go") then break end
			task.wait(0.2)
		end
		waitClickOption("OK", 3)
		-- 有的流程 Accept/OK 后还要再点 Let's Go
		if hasOpt("Let's Go") or hasOpt("Let's go") or hasOpt("Lets go") then
			waitClickOption("Let's Go", 5)
			waitClickOption("Let's go", 2)
		end
		notify("新任务已接取 (" .. wantDiff .. ")", 3)
		task.wait(0.25)
		returnSpot()
		return true
	end

	-- 最后兜底：扫描当前选项里带 go 的按钮
	for _, x in ipairs(currentOptions()) do
		if normOpt(x):find("go", 1, true) then
			if waitClickOption(x, 4) then
				notify("任务已重复接取 (" .. tostring(x) .. ")", 3)
				task.wait(0.3)
				returnSpot()
				return true
			end
		end
	end

	notify("接任务失败：未识别对话状态", 3)
	returnSpot()
	return false
end

-- 统一的任务作业：互斥锁 + pcall 保护 + 暂停/恢复钓鱼（出错也一定会解锁并恢复）
local function questJob(startDelay, fn)
	if quest.busy then return false end
	quest.busy = true
	task.spawn(function()
		-- 优先级：任务 > 卖鱼。若卖鱼占用作业锁，通知其中止并等它让出锁（最多 ~12s）
		if state.busyJob == "sell" then
			state.sellAbort = true
			for _ = 1, 40 do
				if state.busyJob ~= "sell" or not alive() then break end
				task.wait(0.3)
			end
		end
		-- 无论卖鱼是否已让出，任务优先级最高：接管作业锁
		state.busyJob = "quest"
		state.sellAbort = false
		local wasActive = state.active
		-- 若此前卖鱼为了等待把 wanted 置 false，任务接管后恢复用户原本的钓鱼意愿，
		-- 保证任务做完后能把钓鱼开回来。
		if wasActive then state.wanted = true end
		if wasActive then
			state.pausedByQuest = true
			-- 等这一轮钓完再停，不打断当前钓鱼（收获后安全点退出）
			waitFishingRoundDone()
		end
		if startDelay and startDelay > 0 then task.wait(startDelay) end
		-- 暂停钓鱼后立刻清收获页，避免与接任务对话抢点击
		pcall(clearLootBlocking, 3)
		local ok, err = pcall(fn)
		if not ok then
			warn("[钓鱼大师] 任务流程异常:", err)
			notify("任务流程异常，已自动恢复", 3)
		end
		pcall(closeDialogue)  -- 流程无论成败，都不能把对话框留在屏幕上
		pcall(unlockView, "quest")
		state.pausedByQuest = false
		state.busyJob = nil
		quest.busy = false
		-- 只有用户仍想钓鱼（中途没点停止）、没在导航、且当前没在跑时才恢复
		if wasActive and state.wanted and alive() and not nav.active and not state.active then
			pcall(startAuto, true)
		end
	end)
	return true
end

local function handleQuestCompleted()
	if quest.busy or os.clock() - quest.lastComplete <= 8 then return false end
	quest.lastComplete = os.clock()
	return questJob(0.4, function()
		notify("任务完成，暂停钓鱼去续接…", 3)
		local ok = acceptCurrentQuest()
		notify(ok and "任务已续接，恢复钓鱼" or "续接未完成，恢复钓鱼", 3)
	end)
end

-- 同一个提示标签只触发一次；标签文字消失/变化后再出现才算新的完成
local function scanQuestLabel(d)
	local ok, t = pcall(function() return d.Text end)
	if ok and type(t) == "string" and t:lower():find("quest complete") then
		if not quest.seen[d] and handleQuestCompleted() then quest.seen[d] = true end
	else
		quest.seen[d] = nil
	end
end

local function checkQuestNotification()
	if not quest.listening then return end
	local ng = me.PlayerGui and me.PlayerGui:FindFirstChild("NotificationGui")
	if not ng then return end
	for _, d in ipairs(ng:GetDescendants()) do
		if d:IsA("TextLabel") then scanQuestLabel(d) end
	end
end

startQuestRepeat = function(silent)
	-- CFG 是用户开关状态；workerAlive 表示后台监听线程是否真的存在。
	-- 两者分开，避免监听线程异常退出后 listening 残留，导致再次开启被提前 return。
	CFG.autoRepeatQuest = true
	if quest.listening and quest.workerAlive then return end

	for _, c in ipairs(quest.conns) do pcall(function() c:Disconnect() end) end
	quest.conns = {}
	quest.seen = setmetatable({}, { __mode = "k" })
	quest.listening = true
	quest.workerAlive = true
	quest.token = quest.token + 1
	local myToken = quest.token
	local hooked

	-- 事件监听通知（新标签出现立刻检测）+ 1.5s 低频兜底
	local function hookNotif(ng)
		if not ng or ng == hooked then return end
		hooked = ng
		table.insert(quest.conns, ng.DescendantAdded:Connect(function(d)
			if not quest.listening or quest.token ~= myToken then return end
			if d:IsA("TextLabel") then
				task.defer(function()
					if quest.listening and quest.token == myToken and d.Parent then scanQuestLabel(d) end
				end)
			end
		end))
	end
	hookNotif(me.PlayerGui and me.PlayerGui:FindFirstChild("NotificationGui"))

	task.spawn(function()
		local pollN = 0
		while quest.listening and quest.token == myToken and alive() do
			-- 单轮保护：通知 UI 暂时不存在/重建时，不让一个异常永久杀死监听状态。
			local ok, err = pcall(function()
				-- 通知界面可能在重生后被重建，重新挂钩
				hookNotif(me.PlayerGui and me.PlayerGui:FindFirstChild("NotificationGui"))
				pollN = pollN + 1
				if pollN % 3 == 1 then checkQuestNotification() end  -- 事件已实时监听，轮询仅作兜底
				-- 守护：任务在进行且钓鱼没在跑 → 自动开钓；但用户手动停止 / 正在导航 / 作业中都不会被抢开
				if CFG.autoRepeatQuest and state.wanted and not quest.busy and not state.active and not state.pausedByQuest and not nav.active then
					local pg = me:FindFirstChild("PlayerGui")
					local f = pg and pg:FindFirstChild("Dialogue") and pg.Dialogue:FindFirstChild("Frame")
					local okv, dvis = pcall(function() return f and f.Visible end)
					if okv and not dvis and hasActiveQuest() then
						local _, eq = findRod()
						if not eq then equipRod(); task.wait(0.4) end
						if CFG.autoRepeatQuest and state.wanted and not state.active and not nav.active then startAuto(true) end
					end
				end
			end)
			if not ok then warn("[钓鱼大师] 自动重复任务监听异常:", err) end
			task.wait(1.5)
		end

		-- 只有当前代监听线程可以清理自己的状态，避免旧线程误关掉新线程。
		if quest.token == myToken then
			quest.listening = false
			quest.workerAlive = false
			for _, c in ipairs(quest.conns) do pcall(function() c:Disconnect() end) end
			quest.conns = {}
		end
	end)

	task.spawn(function()
		task.wait(0.8)
		if CFG.autoRepeatQuest and quest.listening and quest.token == myToken and alive() and not hasActiveQuest() then
			questJob(0, function() acceptCurrentQuest() end)
		end
	end)

	if not silent then notify("自动重复任务已开启") end
end

stopQuestRepeat = function(silent)
	CFG.autoRepeatQuest = false
	quest.listening = false
	quest.token = quest.token + 1
	quest.workerAlive = false
	for _, c in ipairs(quest.conns) do pcall(function() c:Disconnect() end) end
	quest.conns = {}
	quest.seen = setmetatable({}, { __mode = "k" })
	if not silent then notify("自动重复任务已关闭") end
end

local function setQuestRepeatEnabled(enabled, silent)
	if enabled == true then
		startQuestRepeat(silent)
	else
		stopQuestRepeat(silent)
	end
end

-- ===================== 6. 自动钓鱼主循环 =====================
local function autoLoop(myRun)
	local function running() return state.active and state.runId == myRun and alive() end
	local lastFish = fishCount(true)
	while running() do
		if not isAliveChar() then
			state.phase = "等待复活"
			task.wait(0.8)
		else
			local _, eq = findRod()
			if not eq then
				state.phase = "装杆"
				if not equipRod() then
					-- 开着自动钓鱼就一直尝试：找不到鱼竿不再自行关停，3s 后重试（提示限频）
					if os.clock() - (state.noRodNotify or 0) > 30 then
						state.noRodNotify = os.clock()
						notify("找不到可用鱼竿，持续重试中…", 3)
					end
					task.wait(3)
					continue
				end
			end

			local guard = os.clock()
			while running() and os.clock() - guard < 15 do
				local st = getState()
				if st == "Idle" or st == "Idling" or st == "?" then break end
				task.wait(CFG.pollGap)
			end
			if not running() then break end
			if os.clock() - guard >= 15 then
				local stg = getState()
				if stg ~= "Idle" and stg ~= "Idling" and stg ~= "?" then pcall(giveUpFishing) end  -- 卡在非空闲态：强退
			end

			if lootVisible() then
				state.phase = "收获"
				collect()
				local now = fishCount(true)
				if now > lastFish then
					state.caught = state.caught + (now - lastFish)
					lastFish = now
				end
			end

			local skip = false
			state.phase = "抛竿"
			if not cast() then
				skip = true
				task.wait(1)
			end

			if not skip then
				state.phase = "等咬钩"
				local tb = os.clock()
				while running() and os.clock() - tb < CFG.waitBiteTimeout do
					local st = getState()
					if st == "FirstPull" or st == "Reeling" then break end
					task.wait(CFG.tick)
				end
				if not running() then break end
				if os.clock() - tb >= CFG.waitBiteTimeout then
					notify("等待咬钩超时，重抛")
					pcall(giveUpFishing)  -- 复位游戏内钓鱼态，避免重抛卡死
					skip = true
				end
			end

			if not skip then
				state.phase = "收线中"
				state.fishName = fishNameReal() or "未知鱼"
				local tr = os.clock()
				local rbtn = getReelButton()
				local fpReel = getFP()
				local nextBurst = os.clock() + CFG.reelBurstEvery
				local burstUntil = 0

				while running() and os.clock() - tr < CFG.reelTimeout do
					local st = getState()
					if st ~= "Reeling" and st ~= "FirstPull" then break end

					local now = os.clock()
					if now >= nextBurst then
						burstUntil = now + CFG.reelBurstDuration
						nextBurst = now + CFG.reelBurstEvery
					end
					local rate = (now < burstUntil) and CFG.reelBurstInterval or CFG.reelIdleInterval

					if CFG.reelMode == "fp" then
						if fpReel then pcall(function() fpReel:Fire(true) end) end
						task.wait(rate * 0.5)
						if fpReel then pcall(function() fpReel:Fire(false) end) end
						task.wait(rate * 0.5)
					else
						if (not rbtn) or (not rbtn.Parent) then rbtn = getReelButton() end
						if rbtn and type(firesignal) == "function" then
							pcall(function() firesignal(rbtn.Activated) end)
						end
						task.wait(rate)
					end
					state.reelCount = state.reelCount + 1
					-- 技能改由独立 worker 统一释放（见 startSkillWorker），此处不再重复触发
				end
				if not running() then break end

				if os.clock() - tr >= CFG.reelTimeout then pcall(giveUpFishing) end
				state.phase = "收获"
				local tc = os.clock()
				while running() and os.clock() - tc < 6 do
					if lootVisible() then
						collect()
						local now = fishCount(true)
						if now > lastFish then
							state.caught = state.caught + (now - lastFish)
							lastFish = now
							notify("钓到 " .. state.fishName .. " · 累计 " .. state.caught .. " 条", 2)
						end
						break
					end
					local now = fishCount()
					if now > lastFish then
						state.caught = state.caught + (now - lastFish)
						lastFish = now
						notify("钓到 " .. state.fishName .. " · 累计 " .. state.caught .. " 条", 2)
						break
					end
					local st = getState()
					if st == "Idle" or st == "Idling" then break end
					task.wait(CFG.pollGap)
				end
			end

			if getState() == "Throwing" then
				local fp2 = getFP()
				pcall(function() if fp2 then fp2:Fire(false) end end)
			end
			state.phase = "待机"
			state.fishName = "无"
			-- 一轮已钓完（收获完成、下轮未抛竿）：若卖鱼/任务请求让位，在此安全点停止，
			-- 不打断当前轮。清理结束态，让等待方通过 state.active 感知。
			if state.stopWhenRoundDone then
				state.stopWhenRoundDone = false
				state.active = false
				state.fishName = "无"
				local fp3 = getFP()
				pcall(function() if fp3 then fp3:Fire(false) end end)
				break
			end
			task.wait(CFG.loopGap)
		end
	end
	state.phase = "待机"
	state.fishName = "无"
end

-- 主循环外壳：pcall 保护 + 线程计数；异常自动重试，连续多次失败才放弃（不留僵尸 active）
local function loopMain(myRun)
	state.loops = state.loops + 1
	local errs = 0
	while state.active and state.runId == myRun and alive() do
		local ok, err = pcall(autoLoop, myRun)
		if ok then break end
		errs = errs + 1
		warn("[钓鱼大师] 自动钓鱼异常:", err)
		pcall(releaseInputs)
		if errs >= 5 then
			-- 多次异常也不放弃意愿：本线程退出，由守护在开关仍开着时自动重新启动
			state.active = false
			notify("自动钓鱼多次异常，稍后自动重启", 4)
			break
		end
		task.wait(1)
	end
	state.loops = math.max(0, state.loops - 1)
end

startAuto = function(silent)
	if state.active or state.starting then return end
	state.starting = true
	state.startCancel = false
	local okAll, err = pcall(function()
		-- 旧循环还没退干净就等它（最多 2s），保证只会有一个主循环
		local t0 = os.clock()
		while state.loops > 0 and os.clock() - t0 < 2 do task.wait(0.05) end
		if state.loops > 0 then
			if not silent then notify("上一轮钓鱼尚未退出，请稍后再试") end
			return
		end
		state.stopWhenRoundDone = false  -- 清除上一轮可能残留的让位请求，避免刚启动就被停
		if not equipRod() then return end
		if state.startCancel or not alive() then return end
		local fp, fc = getFP(), getFC()
		if not fp or not fc then
			if not silent then notify("钓鱼系统不可用（请先站在水边）") end
			return
		end
		state.runId = state.runId + 1
		local myRun = state.runId
		state.active = true
		state.wanted = true
		if state.startTime == 0 then state.startTime = os.clock() end
		if not silent then
			state.caught = 0
			state.reelCount = 0
			state.startTime = os.clock()
			notify("自动钓鱼已启动")
		end
		state.conn = task.spawn(loopMain, myRun)
	end)
	state.starting = false
	if not okAll then warn("[钓鱼大师] 启动异常:", err) end
end

-- 软停止：先让主循环自己在安全点退出（不再硬 cancel，避免合成按键停在半空），
-- 超过 1.5s 才强制 cancel；之后统一释放输入并退出游戏内钓鱼态，防止锁视角。
stopAuto = function(silent)
	if not silent then state.wanted = false end -- 手动停止：任务守护不得再自动开钓
	if state.starting then state.startCancel = true end
	if not state.active and state.loops == 0 then return end
	state.active = false
	state.runId = state.runId + 1
	state.phase = "待机"
	state.fishName = "无"
	local fp = getFP()
	pcall(function() if fp then fp:Fire(false) end end)
	local conn = state.conn
	state.conn = nil
	local myStop = state.runId
	task.spawn(function()
		local t0 = os.clock()
		while state.loops > 0 and os.clock() - t0 < 1.5 do task.wait(0.05) end
		if state.loops > 0 and conn then
			pcall(function() task.cancel(conn) end)
			state.loops = 0
		end
		pcall(releaseInputs)
		if state.runId == myStop and not state.active then
			task.wait(0.15)
			local st = getState()
			if st == "Throwing" or st == "Waiting" or st == "FirstPull" or st == "Reeling" then
				pcall(giveUpFishing)
			end
		end
	end)
	if not silent then notify("自动钓鱼已停止 · 本次钓到 " .. state.caught .. " 条") end
end

-- 请求「钓完当前这一轮再停」，不打断正在进行的钓鱼：
-- 设置标志后轮询等待 autoLoop 在收获后的安全点自然退出；超时(卡死/咬钩超时兜底)才硬停。
-- 返回 true 表示钓鱼已停、可以安全执行卖鱼/接任务。
waitFishingRoundDone = function(timeout)
	if not state.active then return true end
	state.stopWhenRoundDone = true
	local deadline = os.clock() + (timeout or 40)
	while state.active and alive() and os.clock() < deadline do
		task.wait(0.2)
	end
	if state.active then
		-- 兜底：这一轮异常卡住（如无人收线），强制停止
		state.stopWhenRoundDone = false
		stopAuto(true)
	end
	local t0 = os.clock()
	while state.loops > 0 and os.clock() - t0 < 1.5 do task.wait(0.05) end
	return not state.active
end

-- ===================== 7. 车辆平移与岛屿导航 =====================
local ISLANDS = {
	{ id = "island_starter", name = "初始岛 Starter", level = 1,   pos = Vector3.new(-94, 13, 407) },
	{ id = "island_jungle",  name = "丛林岛 Jungle",  level = 100, pos = Vector3.new(-1321, 12, -84) },
	{ id = "island_desert",  name = "沙漠岛 Desert",  level = 250, pos = Vector3.new(40, 10, -1088) },
	{ id = "island_snow",    name = "雪山岛 Snow",    level = 400, pos = Vector3.new(1309, 12, -80) },
	{ id = "island_volcano", name = "火山岛 Volcano", level = 550, pos = Vector3.new(1956, 11, 1338) },
	{ id = "island_fossil",  name = "化石岛 Fossil",  level = 700, pos = Vector3.new(-768, 9, 2673) },
	{ id = "island_lotus",   name = "莲花岛 Lotus",   level = 850, pos = Vector3.new(1170, 11, 2931) },
}
local function islandById(id)
	for _, is in ipairs(ISLANDS) do if is.id == id then return is end end
	return nil
end

-- 当前岛屿识别（低开销）：
-- 1) 先用已知岛屿中心点判断（550 内直接命中，O(7) 纯数学）；
-- 2) 仅在海上/远离中心点时，才用岛屿 Model 的包围盒（每个模型 120s 缓存一次，绝不每次扫描）。
local boundsCache = {}
local function modelBounds(model)
	local c = boundsCache[model]
	local now = os.clock()
	if c and now - c.t < 120 then return c.cf, c.size end
	local cf, size
	if model:IsA("Model") then
		local ok, a, b = pcall(function() return model:GetBoundingBox() end)
		if ok then cf, size = a, b end
	end
	boundsCache[model] = { cf = cf, size = size, t = now }
	return cf, size
end

detectCurrentIsland = function()
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local pos = hrp.Position

	local near, nearD
	for _, candidate in ipairs(ISLANDS) do
		local dx, dz = pos.X - candidate.pos.X, pos.Z - candidate.pos.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if not nearD or d < nearD then near, nearD = candidate, d end
	end
	if near and nearD <= 550 then return near end

	local folder = WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	if not folder then return nil end
	local best, bestDist
	for _, model in ipairs(folder:GetChildren()) do
		local meta = islandById(model.Name)
		if not meta then
			local lname = model.Name:lower()
			for _, candidate in ipairs(ISLANDS) do
				if lname:find(candidate.id:lower(), 1, true) then meta = candidate break end
			end
		end
		if meta then
			local cf, size = modelBounds(model)
			if cf and size then
				local p = cf:PointToObjectSpace(pos)
				local dx = math.max(math.abs(p.X) - size.X * 0.5, 0)
				local dz = math.max(math.abs(p.Z) - size.Z * 0.5, 0)
				local d = math.sqrt(dx * dx + dz * dz)
				if not bestDist or d < bestDist then best, bestDist = meta, d end
			end
		end
	end
	if best and bestDist <= 180 then return best end
	return nil
end

local CAR_CFG = {
	arrive = 85,
	maxDist = 4500,
	timeout = 360,
	turnGate = 50,
	alignGate = 8,
	stall = 10,
	step = 0, -- 0=原生按键(W)；>0 为 30FPS 基准的每帧微步（中2≈60/s、快4≈120/s、最快6≈180/s），运行时按 dt*30 缩放，与档位标注一致
}
nav = { active = false, token = 0, conn = nil, targetName = "无", dist = 0 }
local held = { W = false, A = false, S = false, D = false }

local function setKey(k, down)
	if held[k] == down then return end
	pcall(function() VIM:SendKeyEvent(down, Enum.KeyCode[k], false, game) end)
	held[k] = down
end
local function releaseKeys()
	for _, k in ipairs({ "W", "A", "S", "D" }) do setKey(k, false) end
end

local function getCar()
	local ok, c = pcall(function() return WS.Cars:FindFirstChild(tostring(me.UserId)) end)
	return ok and c or nil
end
local function getSeat(car)
	return car and car:FindFirstChild("DSeat") or nil
end
local function getMain(car)
	return car and (car:FindFirstChild("Main") or car.PrimaryPart) or nil
end

local function spawnCar()
	local car = getCar()
	if car and getSeat(car) then return true, "车已存在" end
	local data = RS:FindFirstChild("Data")
	local cd = data and data.Dialogues and data.Dialogues:FindFirstChild("npc_car_merchant")
	if not cd then return false, "找不到商人对话配置" end
	local ok, mod = pcall(require, cd)
	if not ok or type(mod) ~= "function" then return false, "对话模块加载失败" end

	local npc
	local islands = WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	if islands then
		for _, is in ipairs(islands:GetChildren()) do
			local inter = is:FindFirstChild("Interactives")
			if inter then
				local suffix = is.Name:match("island_(%w+)")
				local found = suffix and inter:FindFirstChild("npc_car_merchant_" .. suffix)
				if not found then
					for _, o in ipairs(inter:GetChildren()) do
						if o.Name:lower():find("car_merchant") then found = o break end
					end
				end
				if found then npc = found break end
			end
		end
	end
	if not npc then return false, "找不到商人 NPC（需站在岛上）" end
	local ok2, tree = pcall(function() return mod({ npc_model = npc }) end)
	if not ok2 or type(tree) ~= "table" then return false, "对话树生成失败" end
	local p4 = tree.pages and tree.pages[4]
	local fn = p4 and p4.actions and p4.actions[1] and p4.actions[1].on_select
	if type(fn) ~= "function" then return false, "生成车辆动作缺失" end
	local ok3, err = pcall(fn)
	if not ok3 then return false, "生成失败:" .. tostring(err) end

	local t0 = os.clock()
	while alive() and os.clock() - t0 < 4 do
		task.wait(0.25)
		car = getCar()
		if car and getSeat(car) then return true, "已生成免费 Truck" end
	end
	return false, "生成超时"
end

local function enterCar()
	local car = getCar()
	if not car then return false, "无车" end
	local seat = getSeat(car)
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not (seat and hum and hrp) then return false, "角色/座位异常" end
	if hum.SeatPart == seat then return true, "已在驾驶座" end
	local prompt = seat:FindFirstChild("ProximityPrompt", true)
	if not prompt then return false, "Drive 提示缺失" end
	for _ = 1, 5 do
		pcall(function() hrp.CFrame = CFrame.new(seat.Position + Vector3.new(0, 0.8, 0)) * hrp.CFrame.Rotation end)
		task.wait(0.2)
		local pr = seat:FindFirstChild("ProximityPrompt", true) or prompt
		pcall(function()
			if fireproximityprompt then fireproximityprompt(pr)
			else pr:InputHoldBegin(); pr:InputHoldEnd() end
		end)
		local tw0 = os.clock()
		while os.clock() - tw0 < 0.45 do
			task.wait(0.1)
			if hum.SeatPart == seat then return true, "已上车" end
		end
	end
	return false, "上车失败（请靠近车手动点 Drive）"
end

local function exitCar()
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.SeatPart then
		hum.Sit = false
		return true
	end
	return false
end

local function yawOf(main)
	local f = main.CFrame.LookVector
	return math.atan2(f.X, -f.Z)
end
local function angDiff(a, b)
	local d = (a - b) % (2 * math.pi)
	if d > math.pi then d = d - 2 * math.pi end
	return d
end
local function horizDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function travelTo(id)
	local is = islandById(id)
	if not is then notify("未知岛屿: " .. tostring(id)) return false end
	if nav.active then notify("导航进行中，请先点击停止") return false end

	-- 导航期间暂停钓鱼并禁止守护循环抢开；准备失败则恢复
	local resumeOnFail = state.active and state.wanted
	if state.active then stopAuto(true) end
	state.wanted = false
	local function fail(m)
		notify(m)
		if resumeOnFail and alive() then state.wanted = true; pcall(startAuto, true) end
		return false
	end

	local ok, msg = spawnCar()
	if not ok then return fail(msg) end
	ok, msg = enterCar()
	if not ok then return fail(msg) end

	local car = getCar()
	local seat = getSeat(car)
	local main = getMain(car)
	if not main then return fail("车身部件缺失") end
	local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")

	nav.active = true
	nav.token = nav.token + 1
	nav.targetName = is.name
	local myToken = nav.token
	releaseKeys()

	local t0 = os.clock()
	local lastDist = horizDist(main.Position, is.pos)
	nav.dist = lastDist
	local stallT, offSeatT, stallSampleAcc = 0, 0, 0
	local detourT, detourYaw, detourUntil = 0, nil, 0
	local reentering = false

	local function finishNav(reason)
		nav.active = false
		nav.targetName = "无"
		nav.dist = 0
		releaseKeys()
		if nav.conn then pcall(function() nav.conn:Disconnect() end); nav.conn = nil end
		if reason then notify(reason) end
	end

	nav.conn = RunService.Heartbeat:Connect(function(dt)
		if not nav.active or nav.token ~= myToken or not alive() then
			finishNav(nil)
			return
		end
		if not car.Parent or not seat.Parent then
			finishNav("车辆失效，导航停止")
			return
		end
		local stepDt = math.clamp(dt, 0.001, 0.1)

		if hum and hum.SeatPart ~= seat then
			offSeatT = offSeatT + stepDt
			releaseKeys()
			if offSeatT >= 0.5 and not reentering then
				reentering = true
				task.spawn(function()
					pcall(enterCar)
					reentering = false
				end)
			end
			if offSeatT > 4.5 then
				finishNav("已离开车辆且重新驾驶失败，导航停止")
				return
			end
			return
		else
			offSeatT = 0
		end

		local p = main.Position
		local dx, dz = is.pos.X - p.X, is.pos.Z - p.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		nav.dist = dist

		if dist < CAR_CFG.arrive then
			finishNav("已抵达 " .. is.name)
			
			return
		end
		if os.clock() - t0 > CAR_CFG.timeout then
			finishNav("导航超时，已停车")
			return
		end
		if dist > CAR_CFG.maxDist then
			finishNav("目标过远，已停车")
			return
		end

		local wantYaw = math.atan2(dx, -dz)
		-- 车辆避障：斜坡(法线Y>=0.5)直接开过不绕；仅遇垂直墙才沿切线绕
		-- （车辆无法凭空抬升翻墙，切向绕是车唯一合理方式；高度分层用于角色平移）
		-- 每 0.15s 探测一次；命中后绕行朝向保持 1.2s，避免每帧重算在墙边来回抖
		local carDir = main.CFrame.LookVector
		local avoiding = false
		if dist > 200 and AVOID.enabled then
			if os.clock() < detourUntil and detourYaw then
				avoiding, wantYaw = true, detourYaw
			else
				detourT = detourT + stepDt
				if detourT >= 0.15 then
					detourT = 0
					local okCar, carHit = pcall(function()
						return WS:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(carDir.X, 0, carDir.Z).Unit * 18, (avoidParams(car)))
					end)
					if okCar and wallHit(carHit, nil) then
						local n = Vector3.new(carHit.Normal.X, 0, carHit.Normal.Z)
						if n.Magnitude < 0.01 then n = Vector3.new(-carDir.X, 0, -carDir.Z) end
						n = n.Unit
						local tangent = Vector3.new(-n.Z, 0, n.X)
						local toTgt = Vector3.new(dx, 0, dz).Unit
						if tangent:Dot(toTgt) < 0 then tangent = -tangent end
						local around = (tangent + n * 0.3 + toTgt * 0.2).Unit
						detourYaw = math.atan2(around.X, -around.Z)
						detourUntil = os.clock() + 1.2
						avoiding, wantYaw = true, detourYaw
					else
						detourYaw = nil
					end
				end
			end
		end
		local diff = angDiff(wantYaw, yawOf(main))
		local ad = math.abs(diff)
		if ad > math.rad(CAR_CFG.turnGate) then
			setKey("W", false)
			setKey("S", false)
			if diff > 0 then setKey("D", true); setKey("A", false)
			else setKey("A", true); setKey("D", false) end
		else
			setKey("S", false)
			if diff > math.rad(CAR_CFG.alignGate) then setKey("D", true); setKey("A", false)
			elseif diff < -math.rad(CAR_CFG.alignGate) then setKey("A", true); setKey("D", false)
			else setKey("A", false); setKey("D", false) end

			if CAR_CFG.step <= 0 then
				setKey("W", true)
			else
				setKey("W", false)
				pcall(function()
					local cf = main.CFrame
					local moveStep = CAR_CFG.step * (stepDt * 30)
					main.CFrame = CFrame.new(cf.Position + cf.LookVector * moveStep) * cf.Rotation
				end)
			end
		end

		-- 使用真实时间按 0.25s 采样判断是否停滞
		stallSampleAcc = stallSampleAcc + stepDt
		if stallSampleAcc >= 0.25 then
			if avoiding then
				stallT = 0  -- 绕障中暂不判停滞（绕行时可能暂时远离目标）
			elseif ad <= math.rad(CAR_CFG.turnGate) then
				if (lastDist - dist) < 0.6 then
					stallT = stallT + stallSampleAcc
				else
					stallT = 0
				end
			end
			lastDist = dist
			stallSampleAcc = 0
		end
		if stallT > CAR_CFG.stall then
			finishNav("移动停滞，已停车（可能撞到障碍物）")
			return
		end
	end)

	notify("出发前往 " .. is.name .. " · 约 " .. math.floor(lastDist) .. "m")
	return true
end

stopNav = function(silent)
	nav.active = false
	nav.token = nav.token + 1
	nav.targetName = "无"
	nav.dist = 0
	if nav.conn then pcall(function() nav.conn:Disconnect() end); nav.conn = nil end
	releaseKeys()
	if not silent then notify("已停车") end
end

-- ===================== 8b. FPS 优化 / 防掉线 =====================
-- FPS Boost：只改运行时实例，可完整恢复。开启时分帧扫描一遍 Workspace，之后不轮询，
-- 只靠 DescendantAdded 事件处理新出现的物体。
local FPS = {}
do
	-- 一次性处理：开启时扫描一遍 Workspace（分帧，不卡），之后不再轮询；
	-- 仅靠 DescendantAdded 事件顺手处理“新出现”的物体，所以既不会越跑越卡，新特效也不会漏。
	-- 所有改动都记录原值，关闭时完整恢复。角色/NPC（带 Humanoid 的模型）不动，避免鱼竿、脸、动作异常。
	local enabled, token = false, 0
	local hooks = {}
	local function weak() return setmetatable({}, { __mode = "k" }) end
	local sv, count, protCache
	local FX = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true }
	local POST = { BloomEffect = true, BlurEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true }
	local TEX = { Decal = true, Texture = true }
	local KEEP_MAT = { Neon = true, Glass = true, ForceField = true }
	local SA = { "ColorMap", "NormalMap", "MetalnessMap", "RoughnessMap" }

	local function reset()
		sv = { tex = weak(), mesh = weak(), part = weak(), sa = weak(), fx = weak(), post = weak(), env = {} }
		count = { tex = 0, mesh = 0, part = 0, fx = 0, sa = 0, post = 0, env = 0 }
		protCache = weak()
	end
	reset()
	FPS.stats = count

	-- 带 Humanoid 的模型（玩家/NPC）下的东西不动；按直接父级缓存结果
	local function protectedParent(p)
		if not p or p == WS then return false end
		local c = protCache[p]
		if c ~= nil then return c end
		local r = false
		local m = p
		for _ = 1, 8 do
			if not m or m == WS then break end
			if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then r = true break end
			m = m.Parent
		end
		protCache[p] = r
		return r
	end

	local function postOff(c)
		if POST[c.ClassName] and sv.post[c] == nil then
			local ok, en = pcall(function() return c.Enabled end)
			if ok and en then
				sv.post[c] = true
				pcall(function() c.Enabled = false end)
				count.post = count.post + 1
			end
		end
	end

	local function register(d)
		local cn = d.ClassName
		if TEX[cn] then
			if sv.tex[d] == nil and d.Name ~= "face" and not protectedParent(d.Parent) then
				local t = d.Texture
				if t ~= "" then sv.tex[d] = t d.Texture = "" count.tex = count.tex + 1 end
			end
		elseif FX[cn] then
			if sv.fx[d] == nil and not protectedParent(d.Parent) and d.Enabled then
				sv.fx[d] = true
				d.Enabled = false
				count.fx = count.fx + 1
			end
		elseif cn == "SurfaceAppearance" then
			if sv.sa[d] == nil and not protectedParent(d.Parent) then
				local saved = {}
				for _, k in ipairs(SA) do
					local ok, v = pcall(function() return d[k] end)
					if ok and v and v ~= "" then
						saved[k] = v
						pcall(function() d[k] = "" end)
					end
				end
				sv.sa[d] = saved
				count.sa = count.sa + 1
			end
		elseif cn == "Terrain" then
			return
		elseif d:IsA("BasePart") then
			if protectedParent(d.Parent) then return end
			if cn == "MeshPart" and sv.mesh[d] == nil then
				local id = d.TextureID
				if id ~= "" then sv.mesh[d] = id d.TextureID = "" count.mesh = count.mesh + 1 end
			end
			if sv.part[d] == nil then
				local mat = d.Material
				if not KEEP_MAT[mat.Name] and (mat ~= Enum.Material.SmoothPlastic or d.Reflectance > 0 or d.CastShadow) then
					sv.part[d] = { mat, d.Reflectance, d.CastShadow }
					d.Material = Enum.Material.SmoothPlastic
					d.Reflectance = 0
					d.CastShadow = false
					count.part = count.part + 1
				end
			end
		end
	end

	-- 光照 / 后处理 / 地形 / 画质：一次性
	local function envPass()
		local L = game:GetService("Lighting")
		local e = sv.env
		pcall(function() e.shadows = L.GlobalShadows; L.GlobalShadows = false; count.env = count.env + 1 end)
		pcall(function() for _, c in ipairs(L:GetDescendants()) do postOff(c) end end)
		pcall(function()
			local cam = WS.CurrentCamera
			if cam then for _, c in ipairs(cam:GetChildren()) do postOff(c) end end
		end)
		pcall(function()
			local T = WS.Terrain
			e.terrain = { T.Decoration, T.WaterWaveSize, T.WaterWaveSpeed, T.WaterReflectance }
			T.Decoration = false
			T.WaterWaveSize = 0
			T.WaterWaveSpeed = 0
			T.WaterReflectance = 0
			count.env = count.env + 1
		end)
		pcall(function()
			local r = settings().Rendering
			e.quality = r.QualityLevel
			r.QualityLevel = Enum.QualityLevel.Level01
			count.env = count.env + 1
		end)
	end

	function FPS.on(opts)
		opts = type(opts) == "table" and opts or {}
		if enabled then return end
		enabled = true
		token = token + 1
		local my = token
		reset()
		FPS.stats = count
		envPass()
		local L = game:GetService("Lighting")
		hooks[#hooks + 1] = WS.DescendantAdded:Connect(function(d)
			if enabled and token == my then task.defer(function() pcall(register, d) end) end
		end)
		hooks[#hooks + 1] = L.DescendantAdded:Connect(function(c)
			if enabled and token == my then pcall(postOff, c) end
		end)
		task.spawn(function()
			local list = WS:GetDescendants()
			for i = 1, #list do
				if not enabled or token ~= my then return end
				pcall(register, list[i])
				if i % 500 == 0 then task.wait() end  -- 分帧：每帧最多处理 500 个，不掉帧
			end
			if opts.onDone and enabled and token == my then pcall(opts.onDone, count) end
		end)
	end

	function FPS.off()
		if not enabled then return "FPS 优化已关闭" end
		enabled = false
		token = token + 1
		for _, h in ipairs(hooks) do pcall(function() h:Disconnect() end) end
		hooks = {}
		local n = 0
		for d, t in pairs(sv.tex) do pcall(function() d.Texture = t n = n + 1 end) end
		for d, id in pairs(sv.mesh) do pcall(function() d.TextureID = id end) end
		for d, v in pairs(sv.part) do
			pcall(function() d.Material = v[1]; d.Reflectance = v[2]; d.CastShadow = v[3]; n = n + 1 end)
		end
		for d, saved in pairs(sv.sa) do
			for k, v in pairs(saved) do pcall(function() d[k] = v end) end
		end
		for d in pairs(sv.fx) do pcall(function() d.Enabled = true; n = n + 1 end) end
		for d in pairs(sv.post) do pcall(function() d.Enabled = true end) end
		local e = sv.env
		pcall(function() if e.shadows ~= nil then game:GetService("Lighting").GlobalShadows = e.shadows end end)
		pcall(function()
			if e.terrain then
				local T = WS.Terrain
				T.Decoration, T.WaterWaveSize, T.WaterWaveSpeed, T.WaterReflectance = e.terrain[1], e.terrain[2], e.terrain[3], e.terrain[4]
			end
		end)
		pcall(function() if e.quality then settings().Rendering.QualityLevel = e.quality end end)
		reset()
		FPS.stats = count
		return "FPS 优化已关闭，已恢复 " .. n .. " 项"
	end
	function FPS.enabled() return enabled end
	env.__FPSBOOST = FPS
end

-- 防掉线：Idled 即时响应 + 低频兜底模拟输入（默认每 4 分钟；原 25s 太频繁，会干扰手机端触摸/视角）
local AFK = {}
do
	local enabled, conn, token, interval = false, nil, 0, 240
	local function poke()
		pcall(function()
			local VU = game:GetService("VirtualUser")
			VU:CaptureController()
			VU:ClickButton2(Vector2.new())
		end)
	end
	function AFK.on(sec)
		interval = math.max(30, tonumber(sec) or interval)
		if enabled then return end
		enabled = true
		token = token + 1
		local my = token
		conn = me.Idled:Connect(function() if enabled then poke() end end)
		task.spawn(function()
			while enabled and token == my and alive() do
				task.wait(interval)
				if enabled and token == my then poke() end
			end
		end)
	end
	function AFK.off()
		enabled = false
		token = token + 1
		if conn then pcall(function() conn:Disconnect() end); conn = nil end
	end
	function AFK.enabled() return enabled end
	AFK.poke = poke
	env.__ANTIAFK = AFK
end

-- ===================== 8. 构建优化后的 Obsidian UI =====================
local Window = Obsidian:CreateWindow({
	Title = "钓鱼大师",
	Footer = "自动钓鱼 · 自动任务 · 船只导航",
	CornerRadius = 18,
	Font = Enum.Font.GothamMedium,
	NotifySide = "Right",
	ShowCustomCursor = false,
	AlwaysOnTop = true,
})
WU_BG.apply(Obsidian, Window)

local function addWrapLabel(gb, text)
	local ok, lbl = pcall(function() return gb:AddLabel(text, true) end)
	return ok and lbl or nil
end

-- ---------- 钓鱼 ----------
local tabFish = Window:AddTab("钓鱼", "fish")
local fgLeft = tabFish:AddLeftGroupbox("控制")
local fgRight = tabFish:AddRightGroupbox("状态")

local fishToggle = fgLeft:AddToggle("AutoFishEnabled", {
	Text = "自动钓鱼",
	Default = false,
	Callback = function(v)
		state.lastToggle = os.clock()
		if v then
			startAuto(false)
		else
			stopAuto(false)
			-- 联动：手动关钓鱼时技能开关也跟着关（用户认可此行为）；
			-- 但技能已改为独立 worker，之后重新打开技能开关即可单独生效。
			-- 这里直接改状态+停 worker（Obsidian 的 SetValue 不保证触发 Callback），SetValue 仅用于同步 UI 显示。
			if state.skillEnabled then
				state.skillEnabled = false
				CFG.useSkill = false
				stopSkillWorker()
				pcall(function() skillToggle:SetValue(false) end)
			end
		end
	end,
})
-- 使用新的唯一控件 ID，避免旧版 Obsidian 配置/控件缓存残留影响开关。
skillToggle = fgLeft:AddToggle("AutoUseSkillEnabled_v2", {
	Text = "自动使用技能",
	Default = state.skillEnabled,
	Callback = function(v)
		local enabled = (v == true)
		state.skillEnabled = enabled
		CFG.useSkill = enabled -- 保留旧配置字段兼容性
		if enabled then startSkillWorker() else stopSkillWorker() end
	end,
})
fgLeft:AddToggle("FastFishing", {
	Text = "极速钓鱼",
	Default = CFG.fast,
	Tooltip = "把收鱼页点击、抛竿间隔、收线点击频率压到极限（蓄力和咬钩等待由游戏决定）。关闭则用稳妥节奏。",
	Callback = function(v) applySpeed(v == true) end,
})
fgLeft:AddToggle("AutoQTE", {
	Text = "自动小游戏(方向键)",
	Default = CFG.autoQTE,
	Tooltip = "收线时自动应答 左/右/上 方向提示（QTE）",
	Callback = function(v)
		CFG.autoQTE = (v == true)
		if CFG.autoQTE then startQteWorker() else stopQteWorker() end
	end,
})
fgLeft:AddToggle("AutoQuest", {
	Text = "自动重复任务",
	Default = CFG.autoRepeatQuest,
	Callback = function(v)
		setQuestRepeatEnabled(v == true, false)
	end,
})
local islandStatusLbl = addWrapLabel(fgRight, "当前岛屿：检测中")
local statusLbl = addWrapLabel(fgRight, "状态：待机")

-- ---------- 船只导航 ----------
local tabNav = Window:AddTab("船只导航", "ship")
local navSpeedTok = 0
local ngLeft = tabNav:AddLeftGroupbox("岛屿")
local ngRight = tabNav:AddRightGroupbox("车辆")
ngRight:AddSlider("NavigationSpeed", {
	Text = "导航速度",
	Default = CAR_CFG.step,
	Min = 0,
	Max = 6,
	Rounding = 0,
	Compact = false,
	FormatDisplayValue = function(_, value)
		if value <= 0 then return "原生驾驶" end
		return string.format("自定义 %d", value)
	end,
	Tooltip = "0=原生驾驶；1-6=自定义速度，数值越大越快。导航中修改会即时生效。",
	Callback = function(value)
		CAR_CFG.step = math.clamp(math.floor((tonumber(value) or 0) + 0.5), 0, 6)
		-- 拖动滑条会连续触发回调：停手 0.5s 后只提示一次
		navSpeedTok = navSpeedTok + 1
		local tok = navSpeedTok
		task.delay(0.5, function()
			if tok == navSpeedTok and alive() then
				notify(CAR_CFG.step == 0 and "导航速度：原生驾驶" or ("导航速度：自定义 " .. CAR_CFG.step))
			end
		end)
	end,
})
for _, is in ipairs(ISLANDS) do
	ngLeft:AddButton({
		Text = string.format("%s (Lv.%d)", is.name, is.level),
		Func = function() travelTo(is.id) end,
	})
end
ngRight:AddButton({
	Text = "生成卡车并上车",
	Func = function()
		local ok1, m1 = spawnCar()
		if not ok1 then notify(m1) return end
		local _, m2 = enterCar()
		notify(m2)
	end,
})
ngRight:AddButton({ Text = "下车", Func = function() notify(exitCar() and "已下车" or "当前未在驾驶座") end })
ngRight:AddButton({ Text = "停止导航 / 停车", Func = function() stopNav(false) end })

-- ---------- 功能入口（远程打开，无需靠近NPC） ----------
local tabUtil = Window:AddTab("功能入口", "cube")
local ugG = tabUtil:AddLeftGroupbox("抽卡")
local ugM = tabUtil:AddRightGroupbox("市场与宝箱")
local function remoteOpen(ctrlName, method)
	local ok, mod = pcall(function() return require(RS.Controllers:FindFirstChild(ctrlName)) end)
	if not ok or type(mod) ~= "table" then notify("控制器不可用：" .. ctrlName) return end
	local fn = mod[method or "Open"]
	if type(fn) ~= "function" then notify("入口不存在：" .. ctrlName) return end
	local ok2, e = pcall(function() return fn(mod) end)
	notify(ok2 and ("已打开 " .. ctrlName) or ("打开失败：" .. tostring(e):sub(1, 36)))
end
-- ===== 自动卖鱼：找最近鱼贩→微步靠近→Sell All→Confirm（实测流程） =====
local function findFishMerchant()
	local islands=WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	local char=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not islands or not char then return nil,math.huge end
	local best,bestD=nil,math.huge
	for _,is in ipairs(islands:GetChildren()) do
		local inter=is:FindFirstChild("Interactives")
		if inter then for _,c in ipairs(inter:GetChildren()) do
			local n=c.Name:lower()
			if (n:find("fish_seller") or n:find("fish_merchant")) and c:IsA("Model") then
				local h=c:FindFirstChild("HumanoidRootPart")
				if h then local d=(h.Position-char.Position).Magnitude; if d<bestD then bestD=d;best=c end end
			end
		end end
	end
	return best,bestD
end
local function sellAllFish(immediate)
	if state.selling then notify("卖鱼进行中") return false end
	-- 优先级：任务 > 卖鱼。任务在跑/正在接任务时，卖鱼直接放弃本次（下个周期再触发）
	if state.busyJob == "quest" or quest.busy then return false end
	if fishCount(true) <= 0 then notify("库存为 0，无需卖出") return false end  -- 库存为 0 不卖（自动/手动都拦）
	state.selling=true
	state.busyJob="sell"
	state.sellAbort=false
	local wasActive=state.active
	local wasSkill=state.skillEnabled
	local restored = false
	local function restoreAfterSell()
		if restored then return end  -- 幂等：多处/异常路径重复调用也只恢复一次
		restored = true
		state.selling=false
		local tookOver = state.busyJob ~= "sell"  -- 任务是否已接管锁
		if not tookOver then state.busyJob=nil end
		if wasSkill then
			state.skillEnabled=true; startSkillWorker()
			pcall(function() skillToggle:SetValue(true) end)
		end
		-- 被任务接管(quest 占用)时不自行恢复钓鱼，交给任务流程统一恢复，避免抢开
		if tookOver then return end
		if wasActive then state.wanted=true end  -- 卖鱼前用户在钓鱼，恢复其意愿
		if wasActive and state.wanted and alive() then pcall(startAuto,true) end
	end
	-- 技能 worker 先停（不影响当前钓鱼轮次）；wanted=false 防守护在这一轮结束前抢开
	if wasSkill then
		state.skillEnabled=false; stopSkillWorker()
		pcall(function() skillToggle:SetValue(false) end)  -- 同步 UI 显示
	end
	if wasActive then state.wanted=false end
	local function sellFlow()
		if wasActive and immediate then
			-- 立即卖出：不等待当前这一轮，硬停钓鱼线程并 FishGiveUp 强退游戏内钓鱼态
			stopAuto(true)
			pcall(giveUpFishing)
			task.wait(0.3)
		elseif wasActive then
			-- 等当前这一轮钓完再停钓鱼：不打断正在进行的收线/收获，避免半途打断。
			-- 期间若任务抢占（sellAbort），立即让位中止。
			state.stopWhenRoundDone = true
			local deadline = os.clock() + 40
			while state.active and alive() and os.clock() < deadline do
				if state.sellAbort then
					state.stopWhenRoundDone = false
					notify("卖鱼让位任务，已中止"); restoreAfterSell(); return
				end
				task.wait(0.2)
			end
			if state.active then  -- 这一轮异常卡住，兜底硬停
				state.stopWhenRoundDone = false
				stopAuto(true)
			end
		end
		if state.sellAbort then notify("卖鱼让位任务，已中止"); restoreAfterSell(); return end
		local npc,dist=findFishMerchant()
		if not npc then notify("找不到鱼贩NPC"); restoreAfterSell(); return end
		local hrp=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local nh=npc:FindFirstChild("HumanoidRootPart")
		local pp=nh and nh:FindFirstChildOfClass("ProximityPrompt")
		if not (hrp and nh and pp) then notify("鱼贩交互异常"); restoreAfterSell(); return end
		-- 记录卖鱼前的位置，卖完微步平移回原位（不传送）
		local returnCF = hrp.CFrame
		local function returnToOrigin()
			if not hrp or not hrp.Parent then return end
			glideTo(groundDest(returnCF.Position), { speed = AVOID.sellSpeed })
		end
		-- 平滑靠近到 8 米（鱼贩 12 米内才认 sell），途中被任务抢占则中止
		do
			local away = Vector3.new(hrp.Position.X - nh.Position.X, 0, hrp.Position.Z - nh.Position.Z)
			if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
			local destS = groundDest(nh.Position + away.Unit * 8, npc)
			glideTo(destS, { ignore = npc, speed = AVOID.sellSpeed, abort = function() return state.sellAbort end })
			if state.sellAbort then notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
		end
		task.wait(0.3)
		pcall(function() firesignal(pp.Triggered,pp) end)
		-- 分段等待对话加载，期间可被任务抢占（每 0.3s 检查一次）
		for _ = 1, 9 do
			if state.sellAbort then notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			task.wait(0.3)
		end
		local f=me.PlayerGui.Dialogue and me.PlayerGui.Dialogue:FindFirstChild("Frame")
		local function clickOpt(name)
			local a=f and f:FindFirstChild("Actions"); if not a then return false end
			for _,c in ipairs(a:GetDescendants()) do if c:IsA("TextButton") then local t=c:FindFirstChild("Title"); if t then local ok,x=pcall(function() return t.Text end); if ok and x and x:lower():find(name:lower()) then pcall(function() firesignal(c.Activated) end); return true end end end end
			return false
		end
		if not clickOpt("Sell All") then notify("未找到 Sell All 选项"); returnToOrigin(); restoreAfterSell(); return end
		for _ = 1, 8 do
			if state.sellAbort then notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			task.wait(0.3)
		end
		if clickOpt("Confirm") then notify("已确认出售") else notify("未找到确认选项") end
		task.wait(2)
		-- 卖完会停在 "Sold x fish for ..." 结果页，必须点 Goodbye 关掉对话，否则卡住
		for k=1,3 do
			if clickOpt("Goodbye") then break end
			task.wait(0.5)
		end
		task.wait(0.5)
		closeDialogue()  -- 兜底关闭（Goodbye / Bye / Close…），对话不关会锁视角
		-- 卖完微步平移回卖鱼前的位置，再恢复钓鱼
		returnToOrigin()
		notify("卖鱼完成，已回到原位置")
	end
	task.spawn(function()
		local ok, err = pcall(sellFlow)
		if not ok then
			warn("[钓鱼大师] 卖鱼流程异常:", err)
			notify("卖鱼流程异常，已自动恢复", 3)
		end
		if state.busyJob == "sell" then pcall(closeDialogue) end  -- 仍持有作业锁才清对话，避免误关任务对话
		pcall(unlockView, "sell")
		restoreAfterSell()
	end)
	return true
end
ugG:AddButton({ Text = "Aura 光环抽卡", Func = function() remoteOpen("AuraGachaController", "Open") end })
ugG:AddButton({ Text = "Skill 技能抽卡", Func = function() remoteOpen("SkillGachaController", "Open") end })
ugG:AddButton({ Text = "units 角色抽卡", Func = function() remoteOpen("UnitGachaController", "OpenFor") end })
ugG:AddButton({ Text = "Unit Skill 角色技能", Func = function() remoteOpen("UnitSkillGachaController", "Open") end })
ugM:AddButton({ Text = "Skill Market 技能市场", Func = function()
	local ps = me.PlayerGui:FindFirstChild("PremiumSkill")
	local f = ps and ps:FindFirstChild("Frame")
	if f then pcall(function() f.Visible = true end); notify("已打开 Skill Market") else notify("Skill Market 界面不存在") end
end })
ugM:AddButton({ Text = "Ocean Chest 海洋箱", Func = function()
	local ok, mod = pcall(function() return require(RS.Controllers.CrateGachaController) end)
	if ok then pcall(function() mod._crateId = "crate_ocean_chest" end) end
	remoteOpen("CrateGachaController", "Open")
end })
ugM:AddButton({ Text = "Dragon Chest 龙箱", Func = function()
	local ok, mod = pcall(function() return require(RS.Controllers.CrateGachaController) end)
	if ok then pcall(function() mod._crateId = "crate_dragon_chest" end) end
	remoteOpen("CrateGachaController", "Open")
end })
ugM:AddLabel("以上均为远程打开界面，无需靠近NPC。打开后在游戏界面里点 X1/X10 抽卡并确认支付。")
local ugP = tabUtil:AddLeftGroupbox("性能与挂机")
ugP:AddToggle("FpsBoost", {
	Text = "FPS 优化",
	Default = false,
	Tooltip = "清世界/网格贴图、材质改平滑、关阴影与特效后处理、降画质；只处理一次，关闭后恢复",
	Callback = function(v)
		if v == true then
			notify("FPS 优化处理中…")
			FPS.on({ onDone = function(c)
				notify(string.format("FPS 优化完成：贴图%d 网格贴图%d 材质%d 特效%d 后处理%d", c.tex, c.mesh, c.part, c.fx, c.post), 5)
			end })
		else
			notify(FPS.off())
		end
	end,
})
ugP:AddButton({
	Text = "解锁视角 / 清除卡死",
	Tooltip = "视角或移动被锁时点一下：释放残留触摸/锚定、关对话框、恢复相机、退出钓鱼态",
	Func = function() unlockView("manual"); notify("已尝试解锁视角") end,
})
ugP:AddToggle("AntiAfk", {
	Text = "防掉线",
	Default = false,
	Callback = function(v)
		if v == true then AFK.on() else AFK.off() end
	end,
})
ugP:AddToggle("AvoidObstacle", {
	Text = "平滑平移(穿墙)",
	Default = true,
	Tooltip = "卖鱼/接任务靠近NPC时：锚定→升到障碍物上方→平滑飞过→贴地落点；关闭则直线平移",
	Callback = function(v) AVOID.enabled = (v == true) end,
})

-- ---------- 自动卖鱼（独立标签页） ----------
local sellCfg = {
	enabled = false,        -- 库存达标自动卖出
	threshold = 50,         -- 库存 ≥ 该值触发卖出（上限50）
	timerEnabled = false,   -- 定时自动卖出
	intervalMin = 30,       -- 定时间隔（分钟）
	nextAt = 0,             -- 下次定时卖出时间戳（os.time）
}
local tabSell = Window:AddTab("自动卖鱼", "fish")
local sgLeft = tabSell:AddLeftGroupbox("卖出设置")
local sgRight = tabSell:AddRightGroupbox("实时状态")

sgLeft:AddToggle("AutoSellByStock", {
	Text = "库存达标自动卖出",
	Default = false,
	Callback = function(v)
		sellCfg.enabled = (v == true)
		notify(sellCfg.enabled and ("库存 ≥ " .. sellCfg.threshold .. " 自动卖出已开启") or "库存达标自动卖出已关闭")
	end,
})
sgLeft:AddSlider("AutoSellThreshold", {
	Text = "库存阈值（条）",
	Default = sellCfg.threshold,
	Min = 1,
	Max = 50,
	Rounding = 0,
	Compact = false,
	Tooltip = "库存达到该数量时自动卖出；库存为 0 永不触发。",
	Callback = function(v)
		sellCfg.threshold = math.clamp(math.floor(tonumber(v) or 50), 1, 50)
	end,
})
sgLeft:AddToggle("AutoSellByTimer", {
	Text = "定时自动卖出",
	Default = false,
	Callback = function(v)
		sellCfg.timerEnabled = (v == true)
		sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
		notify(sellCfg.timerEnabled and ("每 " .. sellCfg.intervalMin .. " 分钟自动卖出") or "定时自动卖出已关闭")
	end,
})
sgLeft:AddSlider("AutoSellInterval", {
	Text = "定时间隔（分钟）",
	Default = sellCfg.intervalMin,
	Min = 1,
	Max = 120,
	Rounding = 0,
	Compact = false,
	Tooltip = "开启定时卖出后，每隔该时长自动卖出一次。",
	Callback = function(v)
		sellCfg.intervalMin = math.max(1, math.floor(tonumber(v) or 30))
		sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
	end,
})
sgLeft:AddSlider("SellGlideSpeed", {
	Text = "卖鱼平移速度",
	Default = AVOID.sellSpeed,
	Min = 10,
	Max = 95,
	Rounding = 0,
	Compact = false,
	Suffix = " 格/秒",
	Tooltip = "卖鱼时走向鱼贩/回原位的速度，越小越慢越稳。",
	Callback = function(v) AVOID.sellSpeed = math.clamp(tonumber(v) or 40, 10, 95) end,
})
sgLeft:AddButton({ Text = "立即卖鱼（等这轮钓完）", Func = function() sellAllFish(false) end })
sgLeft:AddButton({ Text = "立即卖出（马上卖/强退当前轮）", Func = function() sellAllFish(true) end })
local sellStatusLbl = addWrapLabel(sgRight, "库存：0 条")
addWrapLabel(sgRight, "库存为 0 时不触发卖出；自动卖出会等这一轮钓完再停，卖完平移回原位再恢复。")

local function cleanupAll()
	stopAuto(true)
	stopSkillWorker()
	stopQteWorker()
	pcall(releaseInputs)
	stopQuestRepeat(true)
	stopNav(true)
	AFK.off()
	FPS.off()
	AVOID.release()
	for _, c in ipairs(inputConns) do pcall(function() c:Disconnect() end) end
	WU_BAR.destroy()
end
-- 重复执行 / 手动卸载：连旧窗口一起关掉，避免出现两个界面
local function fullCleanup()
	cleanupAll()
	pcall(function() if not Obsidian.Unloaded then Obsidian:Unload() end end)
end

ngRight:AddButton({ Text = "卸载脚本", Func = fullCleanup })

Obsidian:OnUnload(cleanupAll)
pcall(function() WU_BG.tab(Obsidian, Window) end)

-- ===================== 9. 实时状态面板刷新（0.4s 低频） =====================
local qTick, qActive = 0, false
local lblCache = setmetatable({}, { __mode = "k" })
local function setLbl(lbl, txt)
	if not lbl or lblCache[lbl] == txt then return end  -- 文本没变不重复刷新，省掉无谓的重排
	lblCache[lbl] = txt
	pcall(function() lbl:SetText(txt) end)
end
local sellRetryAt, dlgSince, camBadSince = 0, nil, nil
local superAt, superFails, zombieSince = 0, 0, nil
task.spawn(function()
	while alive() do
		local okTick, errTick = pcall(function()
		qTick = qTick + 1
		local invCount = fishCount()
		if qTick % 5 == 1 then qActive = hasActiveQuest() end
		if qTick % 8 == 1 then
			local current = detectCurrentIsland and detectCurrentIsland() or nil
			state.currentIsland = current and current.name or "未识别"
			state.currentIslandId = current and current.id or nil
		end
		setLbl(islandStatusLbl, "当前岛屿：" .. tostring(state.currentIsland))
		if statusLbl then
			local elapsed = (state.active and state.startTime > 0) and math.floor(os.clock() - state.startTime) or 0
			local txt = string.format("%s · %s\n收获 %d 条 · 收线 %d 次 · %02d:%02d\n任务：%s",
				state.phase, state.fishName, state.caught, state.reelCount,
				math.floor(elapsed / 60), elapsed % 60, qActive and "进行中" or "无")
			if nav.active then
				txt = txt .. string.format("\n导航：%s 剩余 %.0f m", nav.targetName, nav.dist)
			end
			setLbl(statusLbl, txt)
		end
		-- 自动卖鱼调度：库存为 0 / 任务占用 时跳过；库存达标 / 定时到点任一满足即卖
		-- 任务优先级最高：任务在跑(busyJob=quest 或 quest.busy)时绝不发起卖鱼，避免撞车
		if not state.selling and not state.busyJob and not quest.busy and invCount > 0 and os.clock() >= sellRetryAt then
			local due = (sellCfg.enabled and invCount >= sellCfg.threshold)
				or (sellCfg.timerEnabled and os.time() >= sellCfg.nextAt)
			if due then
				sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
				sellRetryAt = os.clock() + 90  -- 失败（找不到鱼贩等）也至少隔 90s 再试，避免每轮打断钓鱼刷屏
				sellAllFish()
			end
		end
		-- 钓鱼中对话框却一直开着（会锁视角）：超过 8s 自动关掉
		if state.active and not state.busyJob and not state.selling and dialogueOpen() then
			dlgSince = dlgSince or os.clock()
			if os.clock() - dlgSince > 8 then dlgSince = nil; task.spawn(closeDialogue) end
		else
			dlgSince = nil
		end
		-- 视角被锁守护：自动钓鱼中/任务卖鱼刚结束 20s 内，若相机被留在非 Custom 且游戏已回到空闲态超过 4s，自动解锁
		if (state.active or os.clock() - lastJobEnd < 20) and not state.busyJob and not state.selling and not quest.busy and not nav.active then
			local cam = WS.CurrentCamera
			local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			local st = getState()
			local idle = (st == "Idle" or st == "Idling" or st == "?")
			local bad = cam and cam.CameraType ~= Enum.CameraType.Custom and not (hum and hum.SeatPart)
			if bad and idle and not dialogueOpen() then
				camBadSince = camBadSince or os.clock()
				if os.clock() - camBadSince > 4 then
					camBadSince = nil
					pcall(unlockView, "watchdog")
				end
			else
				camBadSince = nil
			end
		end
		if sellStatusLbl then
			local txt = string.format("当前库存：%d 条\n库存达标：%s（≥ %d）\n定时卖出：%s",
				invCount, sellCfg.enabled and "开" or "关", sellCfg.threshold,
				sellCfg.timerEnabled and "开" or "关")
			if sellCfg.timerEnabled then
				local left = math.max(0, sellCfg.nextAt - os.time())
				txt = txt .. string.format(" · 剩余 %02d:%02d", math.floor(left / 60), left % 60)
			end
			if state.selling then txt = txt .. "\n正在卖出…" end
			if state.busyJob == "quest" then txt = txt .. "\n[任务作业中·卖鱼让位]" end
			setLbl(sellStatusLbl, txt)
		end
		-- 钓鱼守护：以“自动钓鱼”开关为准。开关开着就必须一直尝试钓鱼——
		-- 被手动打断、循环异常退出、找不到鱼竿等都会自动重启（退避 2s→15s）；
		-- 只有 卖鱼/任务/导航 等需要继续的操作期间才让位，结束后继续钓。
		if fishToggle.Value == true then
			if state.active then
				superFails = 0
				if state.loops == 0 and not state.starting then  -- 僵尸态：标记为开着但线程已死
					zombieSince = zombieSince or os.clock()
					if os.clock() - zombieSince > 3 then zombieSince = nil; state.active = false end
				else
					zombieSince = nil
				end
			else
				zombieSince = nil
				if not state.starting and state.loops == 0 and not state.pausedByQuest and not state.busyJob
					and not state.selling and not quest.busy and not nav.active and isAliveChar()
					and os.clock() - state.lastToggle > 1.5 and os.clock() >= superAt then
					superFails = superFails + 1
					superAt = os.clock() + math.min(2 * superFails, 15)
					task.spawn(startAuto, true)
				end
			end
		else
			superFails, zombieSince = 0, nil
		end
		end)
		if not okTick then warn("[钓鱼大师] 状态刷新异常:", errTick) end
		task.wait(0.5)
	end
end)

-- ===================== 10. 启动收尾 =====================
notify("钓鱼大师（优化版）已加载 · 站在水边即可开始")
if CFG.autoQTE then startQteWorker() end
if state.skillEnabled then startSkillWorker() end  -- 技能开关默认开启时启动独立 worker
if CFG.autoRepeatQuest then
	task.spawn(function()
		task.wait(1)
		if alive() then startQuestRepeat(true) end
	end)
end

env.__FISH_MASTER = {
	CFG = CFG,
	CAR_CFG = CAR_CFG,
	state = state,
	skillToggle = skillToggle,
	fishToggle = fishToggle,
	skillWorker = skillWorker,
	qte = qte,
	giveUpFishing = giveUpFishing,
	quest = quest,
	nav = nav,
	ISLANDS = ISLANDS,
	startAuto = startAuto,
	stopAuto = stopAuto,
	findRod = findRod,
	equipRod = equipRod,
	cast = cast,
	acceptCurrentQuest = acceptCurrentQuest,
	startQuestRepeat = startQuestRepeat,
	stopQuestRepeat = stopQuestRepeat,
	travelTo = travelTo,
	stopNav = stopNav,
	AVOID = AVOID,  -- 避障开关：__FISH_MASTER.AVOID.enabled = false 可关闭
	spawnCar = spawnCar,
	enterCar = enterCar,
	exitCar = exitCar,
	cleanup = fullCleanup,
	getState = getState,
	pressSkill = pressSkill,
	getSkillSlot = getSkillSlot,
	getReelButton = getReelButton,
	nearestQuestNPC = nearestQuestNPC,
	hasActiveQuest = hasActiveQuest,
	getCurrentIsland = detectCurrentIsland,
	sellAllFish = sellAllFish,
	findFishMerchant = findFishMerchant,
	sellCfg = sellCfg,
}
-- 兼容旧版外部脚本
env.__AUTO_FISH = env.__FISH_MASTER
env.__CAR_TRANS = { CFG = CAR_CFG, travelTo = travelTo, stopNav = stopNav, spawnCar = spawnCar, enterCar = enterCar, ISLANDS = ISLANDS }
return "AUTO_FISH_OPTIMIZED_READY"
