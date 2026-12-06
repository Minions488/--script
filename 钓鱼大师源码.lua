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
	useSkill = true,
	skillInterval = 0.35,
	skillSlots = { true, true, true, true },
	reelMode = "fp",       -- fp=电脑端 FishingPrimary | btn=手机端按钮
	reelIdleInterval = 0.15,
	reelBurstEvery = 3.0,
	reelBurstDuration = 0.6,
	reelBurstInterval = 0.04,
	autoRepeatQuest = true,
	questDifficulty = "Easy",
}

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
	wanted = true,   -- 用户是否希望保持钓鱼：手动停止=false，任务/守护循环据此决定能否自动恢复
	lastToggle = 0,  -- 最近一次用户点开关的时间（防状态同步误翻转）
	skillEnabled = CFG.useSkill == true, -- 独立于自动钓鱼启停的技能开关状态
	currentIsland = "检测中",
	currentIslandId = nil,
	selling = false,
	busyJob = nil,   -- 统一作业互斥锁："quest" / "sell" / nil；优先级 任务 > 卖鱼
	stopWhenRoundDone = false,  -- 请求钓完当前这一轮后停止（卖鱼/接任务让位用，不打断当前轮）
}

-- 前置声明，消除全局表回溯依赖
local startAuto, stopAuto, startQuestRepeat, stopQuestRepeat, stopNav, nav
local detectCurrentIsland
local skillToggle, startSkillWorker, stopSkillWorker  -- 前置声明：技能开关独立于钓鱼启停
local waitFishingRoundDone  -- 前置声明：等钓完这一轮再停（questJob 会用到，定义在其后）

-- ===================== 4. 钓鱼核心逻辑 =====================
local cachedSlots = {}
local function getSkillSlot(n)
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
	return ok and btn or nil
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

-- 技能独立 worker：仅由「自动使用技能」开关控制，不再依赖自动钓鱼主循环。
-- 这样即使自动钓鱼关闭，重新打开技能开关也能立即生效。
local skillWorker = { token = 0, running = false }
startSkillWorker = function()
	if skillWorker.running then return end
	skillWorker.running = true
	local token = skillWorker.token
	task.spawn(function()
		while skillWorker.running and token == skillWorker.token and alive() do
			local busy = state.selling or state.busyJob ~= nil or (quest and quest.busy)
			local dlg = false
			pcall(function()
				local f = me.PlayerGui and me.PlayerGui:FindFirstChild("Dialogue")
				local fr = f and f:FindFirstChild("Frame")
				dlg = fr and fr.Visible or false
			end)
			-- 接任务/卖鱼/对话打开时不按技能，避免抢输入
			if state.skillEnabled and not busy and not dlg then
				pressSkill()
			end
			task.wait(math.max(0.05, CFG.skillInterval))
		end
		skillWorker.running = false
	end)
end
stopSkillWorker = function()
	skillWorker.token = skillWorker.token + 1
	skillWorker.running = false
end

local function getFC()
	local ok, fc = pcall(function() return require(RS.Controllers.FishingController) end)
	return (ok and type(fc) == "table") and fc or nil
end

-- 退出当前钓鱼会话：直接 Fire FishGiveUp 包（实测 Reeling -> Escaped），
-- 避免卖鱼/接任务时角色仍卡在钓鱼态导致对话/靠近被拦截。
local _fishPackets
local function giveUpFishing()
	local ok, before = pcall(function()
		local fc = getFC()
		return fc and fc.GetState and fc.GetState(fc) or nil
	end)
	if not ok then return false end
	-- Idle/Idling/Escaped 视为已空闲，无需 give up
	if before == "Idling" or before == "Idle" or before == "Escaped" then return true end
	local fired = pcall(function()
		if not _fishPackets then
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

local function getFP()
	local ok, fp = pcall(function() return RS.Inputs.FishingContext.FishingPrimary end)
	return ok and fp or nil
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
		task.wait(0.35)
		if state.active and alive() then doCharge() end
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

local function lootVisible()
	local loot = me.PlayerGui and me.PlayerGui:FindFirstChild("Loot")
	local fishing = loot and loot:FindFirstChild("Fishing")
	if not fishing then return false end
	local okf, fvis = pcall(function() return fishing.Visible end)
	if not okf or not fvis then return false end
	for _, d in ipairs(fishing:GetDescendants()) do
		if d:IsA("TextLabel") and tostring(d.Text):find("Fish Caught") then
			local ok, vis = pcall(function() return d.Visible end)
			if ok and vis then return true end
		end
	end
	return false
end

-- 收获点击使用独立触点 ID，绝不复用系统常见的触点 1。
-- 无论中途是否报错，都会强制抬起触点，避免 Android 把它当成持续按住的镜头手势。
local COLLECT_TOUCH_ID = 928374
local function collect()
	if not lootVisible() then return false end
	local camera = WS.CurrentCamera
	local vp = camera and camera.ViewportSize
	local cx = vp and math.floor(vp.X / 2) or 300
	local cy = vp and math.floor(vp.Y / 2) or 300

	for _ = 1, 3 do
		if not lootVisible() then break end
		local pressed = false
		local ok = pcall(function()
			VIM:SendTouchEvent(COLLECT_TOUCH_ID, true, cx, cy, UIS)
			pressed = true
			task.wait(0.055)
		end)
		if pressed then
			pcall(function() VIM:SendTouchEvent(COLLECT_TOUCH_ID, false, cx, cy, UIS) end)
		end
		if not ok then
			-- 释放失败时再用 game 作为输入来源补发一次抬起事件。
			pcall(function() VIM:SendTouchEvent(COLLECT_TOUCH_ID, false, cx, cy, game) end)
		end
		task.wait(0.12)
	end
	task.wait(CFG.collectDelay)
	return true
end

-- ===================== 自动钓鱼内置 QTE 补丁 =====================
-- 只在自动钓鱼运行期间工作；缓存 UI 节点，避免每 0.02 秒反复 GetDescendants
-- 导致长时间挂机后 CPU/帧率持续恶化。
local qtePatch = { running = false, token = 0, gui = nil, lastRefresh = 0, nodes = {}, actions = {}, prev = {}, cooldown = {} }
local QTE_DIRS = {
	{ key = "left",  gui = "Left",  action = "QTE_A" },
	{ key = "right", gui = "Right", action = "QTE_D" },
	{ key = "up",    gui = "Up",    action = "QTE_W" },
	{ key = "down",  gui = "Down",  action = "QTE_S" },
}

local function refreshQTECache()
	local pg = me:FindFirstChildOfClass("PlayerGui")
	local gui = pg and pg:FindFirstChild("ReelCounterGui")
	if gui == qtePatch.gui and gui and gui.Parent and os.clock() - qtePatch.lastRefresh < 0.75 then return end
	qtePatch.gui = gui
	qtePatch.lastRefresh = os.clock()
	table.clear(qtePatch.nodes)
	table.clear(qtePatch.actions)
	table.clear(qtePatch.prev)
	local inputs = RS:FindFirstChild("Inputs")
	local ctx = inputs and inputs:FindFirstChild("FishingQTEContext")
	for _, item in ipairs(QTE_DIRS) do
		local nodes = {}
		local element = gui and gui:FindFirstChild(item.gui)
		if element then
			for _, child in ipairs(element:GetDescendants()) do
				if child:IsA("ImageLabel") and (child.Name == "Glow" or child.Name == "Fade" or child.Name == "Success") then
					table.insert(nodes, child)
				end
			end
		end
		qtePatch.nodes[item.key] = nodes
		qtePatch.actions[item.key] = ctx and ctx:FindFirstChild(item.action) or nil
		qtePatch.prev[item.key] = false
		qtePatch.cooldown[item.key] = qtePatch.cooldown[item.key] or 0
	end
end

local function qteIsLit(nodes)
	for i = 1, #nodes do
		local node = nodes[i]
		if node and node.Parent and node.Visible and node.ImageTransparency < 0.5 then
			return true
		end
	end
	return false
end

local function qteFire(dir)
	local action = qtePatch.actions[dir]
	local now = os.clock()
	if not action or now - (qtePatch.cooldown[dir] or 0) < 0.8 then return end
	qtePatch.cooldown[dir] = now
	local ok = pcall(function() action:Fire(true) end)
	if ok then
		task.delay(0.05, function()
			if action and action.Parent then pcall(function() action:Fire(false) end) end
		end)
	end
end

local function startQTEPatch()
	if qtePatch.running then return end
	qtePatch.running = true
	qtePatch.token = qtePatch.token + 1
	local token = qtePatch.token
	task.spawn(function()
		while qtePatch.running and token == qtePatch.token and state.active and alive() do
			pcall(function()
				refreshQTECache()
				for _, item in ipairs(QTE_DIRS) do
					local lit = qteIsLit(qtePatch.nodes[item.key] or {})
					if lit and not qtePatch.prev[item.key] then qteFire(item.key) end
					qtePatch.prev[item.key] = lit
				end
			end)
			task.wait(0.06)
		end
		if token == qtePatch.token then qtePatch.running = false end
	end)
end

local function stopQTEPatch()
	qtePatch.token = qtePatch.token + 1
	qtePatch.running = false
	for _, action in pairs(qtePatch.actions) do
		if action then pcall(function() action:Fire(false) end) end
	end
end

local function fishCount()
	local bp = me:FindFirstChild("Backpack")
	if not bp then return 0 end
	local n = 0
	for _, t in ipairs(bp:GetChildren()) do
		local ok, v = pcall(function() return t:GetAttribute("uid") end)
		if ok and v then n = n + 1 end
	end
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
	local fired = false
	pcall(function()
		if type(firesignal) == "function" then
			pcall(function() firesignal(btn.Activated) end)
			pcall(function() firesignal(btn.MouseButton1Click) end)
			pcall(function() firesignal(btn.MouseButton1Down) end)
			pcall(function() firesignal(btn.MouseButton1Up) end)
			fired = true
		end
	end)
	pcall(function()
		if type(getconnections) == "function" then
			for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click, btn.MouseButton1Down }) do
				for _, c in ipairs(getconnections(sig) or {}) do
					pcall(function()
						if c.Function then c.Function() end
						if c.Fire then c:Fire() end
					end)
					fired = true
				end
			end
		end
	end)
	pcall(function()
		if typeof(btn.Activate) == "function" then
			btn:Activate()
			fired = true
		end
	end)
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
		if lootVisible() then pcall(collect) end
		if clickDialogueOption(name) then
			task.wait(0.18)
			local still = false
			for _, x in ipairs(currentOptions()) do
				if optionTextMatches(x, name) then still = true break end
			end
			if still then clickDialogueOption(name) end
			return true
		end
		task.wait(0.12)
	end
	return false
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
	-- 先平移靠近，再微调，避免一步穿模导致对话打不开
	pcall(function()
		local dir = (hrp.Position - nh.Position)
		if dir.Magnitude < 0.1 then dir = nh.CFrame.LookVector else dir = dir.Unit end
		hrp.CFrame = CFrame.new(nh.Position + dir * math.max(4, maxDist - 1.5), nh.Position)
		hrp.AssemblyLinearVelocity = Vector3.zero
	end)
	task.wait(0.15)
	for _ = 1, 40 do
		if not alive() then return false end
		local d = (hrp.Position - nh.Position).Magnitude
		if d <= maxDist then return true end
		local dir = (nh.Position - hrp.Position)
		if dir.Magnitude > 0.05 then
			pcall(function()
				hrp.CFrame = hrp.CFrame + dir.Unit * math.min(2.2, d - maxDist + 0.5)
				hrp.AssemblyLinearVelocity = Vector3.zero
			end)
		end
		task.wait(0.03)
	end
	return (hrp.Position - nh.Position).Magnitude <= maxDist + 2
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
	local reuse = okv and vis and (hasOpt("Easy") or hasOpt("Medium") or hasOpt("Let's Go") or hasOpt("Lets go"))
	if okv and vis and not reuse then
		for _, o in ipairs({ "Back", "Not yet.", "OK", "Abandon" }) do clickDialogueOption(o) end
		task.wait(0.5)
	end
	local function fireNpcPrompt(pp)
		if not pp then return end
		pcall(function()
			if type(fireproximityprompt) == "function" then
				fireproximityprompt(pp)
			elseif type(firesignal) == "function" then
				firesignal(pp.Triggered, pp)
				firesignal(pp.Triggered, me)
				pcall(function() firesignal(pp.PromptButtonHoldBegan, me) end)
				pcall(function() firesignal(pp.PromptButtonHoldEnded, me) end)
			end
		end)
	end

	if not reuse then
		local pp = npc:FindFirstChild("HumanoidRootPart") and npc.HumanoidRootPart:FindFirstChildOfClass("ProximityPrompt")
		if not pp then notify("接任务失败：NPC 无对话提示", 3) return false end
		pcall(giveUpFishing)
		task.wait(0.15)
		fireNpcPrompt(pp)
	end

	local t0 = os.clock()
	local retried = false
	while alive() and os.clock() - t0 < 15 do
		if lootVisible() then clearLootBlocking(1.5) end
		if #currentOptions() > 0 then break end
		-- 3 秒仍无选项：再退一次钓鱼态并重开对话
		if not retried and os.clock() - t0 > 3 then
			retried = true
			pcall(giveUpFishing)
			local pp = npc:FindFirstChild("HumanoidRootPart") and npc.HumanoidRootPart:FindFirstChildOfClass("ProximityPrompt")
			fireNpcPrompt(pp)
		end
		task.wait(0.2)
	end

	local function returnSpot()
		if not returnCF then return end
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		pcall(function()
			hrp.CFrame = returnCF
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end)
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
	if hasOpt("Easy") or hasOpt("Medium") or hasOpt("Hard") then
		if not waitClickOption(CFG.questDifficulty, 8) then
			-- 难度点失败时再兜底点一次 Let's Go
			if waitClickOption("Let's Go", 3) or waitClickOption("Let's go", 2) then
				notify("任务已重复接取 (Let's Go)", 3)
				task.wait(0.35)
				returnSpot()
				return true
			end
			notify("接任务失败：无难度选项", 3)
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
		notify("新任务已接取 (" .. CFG.questDifficulty .. ")", 3)
		task.wait(0.25)
		returnSpot()
		return true
	end

	-- 最后兜底：只点 Let's Go 类，避免误点 Goodbye / Keep Going
	for _, x in ipairs(currentOptions()) do
		local n = normOpt(x)
		if n:find("letsgo", 1, true) or n == "letsgo" then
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
		-- 强制退出游戏内钓鱼态，否则靠近/对话 NPC 常被拦截
		pcall(giveUpFishing)
		if startDelay and startDelay > 0 then task.wait(startDelay) end
		-- 暂停钓鱼后立刻清收获页，避免与接任务对话抢点击
		pcall(clearLootBlocking, 3)
		local ok, err = pcall(fn)
		if not ok then
			warn("[钓鱼大师] 任务流程异常:", err)
			notify("任务流程异常，已自动恢复", 3)
		end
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
		while quest.listening and quest.token == myToken and alive() do
			-- 单轮保护：通知 UI 暂时不存在/重建时，不让一个异常永久杀死监听状态。
			local ok, err = pcall(function()
				-- 通知界面可能在重生后被重建，重新挂钩
				hookNotif(me.PlayerGui and me.PlayerGui:FindFirstChild("NotificationGui"))
				checkQuestNotification()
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
local function autoLoop()
	local lastFish = fishCount()
	while state.active and alive() do
		if not isAliveChar() then
			state.phase = "等待复活"
			task.wait(0.8)
		else
			local _, eq = findRod()
			if not eq then
				state.phase = "装杆"
				if not equipRod() then
					notify("自动钓鱼停止：无可用鱼竿")
					state.active = false
					state.wanted = false
					break
				end
			end

			local guard = os.clock()
			while state.active and alive() and os.clock() - guard < 15 do
				local st = getState()
				if st == "Idle" or st == "Idling" or st == "?" then break end
				task.wait(0.2)
			end
			if not state.active or not alive() then break end

			if lootVisible() then
				state.phase = "收获"
				collect()
				local now = fishCount()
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
				while state.active and alive() and os.clock() - tb < CFG.waitBiteTimeout do
					local st = getState()
					if st == "FirstPull" or st == "Reeling" then break end
					task.wait(CFG.tick)
				end
				if not state.active or not alive() then break end
				if os.clock() - tb >= CFG.waitBiteTimeout then
					notify("等待咬钩超时，重抛")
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

				while state.active and alive() and os.clock() - tr < CFG.reelTimeout do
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
				if not state.active or not alive() then break end

				state.phase = "收获"
				local tc = os.clock()
				while state.active and alive() and os.clock() - tc < 6 do
					if lootVisible() then
						collect()
						local now = fishCount()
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
					task.wait(0.25)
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
			task.wait(0.25)
		end
	end
	state.phase = "待机"
	state.fishName = "无"
	if not state.active then stopQTEPatch() end
end

startAuto = function(silent)
	if state.active then return end
	state.stopWhenRoundDone = false  -- 清除上一轮可能残留的让位请求，避免刚启动就被停
	if not equipRod() then return end
	local fp, fc = getFP(), getFC()
	if not fp or not fc then
		if not silent then notify("钓鱼系统不可用（请先站在水边）") end
		return
	end
	state.active = true
	state.wanted = true
	startQTEPatch()
	if state.startTime == 0 then state.startTime = os.clock() end
	if not silent then
		state.caught = 0
		state.reelCount = 0
		state.startTime = os.clock()
		notify("自动钓鱼已启动")
	end
	state.conn = task.spawn(function()
		local ok, err = xpcall(autoLoop, function(e) return tostring(e) end)
		if not ok then
			warn("[钓鱼大师] 自动钓鱼主循环异常：", err)
			state.active = false
			state.phase = "异常已恢复"
			state.fishName = "无"
			stopQTEPatch()
			pcall(function()
				local fpSafe = getFP()
				if fpSafe then fpSafe:Fire(false) end
			end)
		end
		state.conn = nil
	end)
end

stopAuto = function(silent)
	if not silent then state.wanted = false end -- 手动停止：任务守护不得再自动开钓
	if not state.active and not state.conn then return end
	state.active = false
	stopQTEPatch()
	state.phase = "待机"
	state.fishName = "无"
	local fp = getFP()
	pcall(function() if fp then fp:Fire(false) end end)
	if state.conn then
		pcall(function() task.cancel(state.conn) end)
		state.conn = nil
	end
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

-- 通过 Workspace.World.Islands 中的真实岛屿模型边界识别当前位置；
-- 若游戏没有提供可读模型边界，则回退到脚本内的岛屿导航坐标。
local function islandBoundsDistance(inst, worldPos)
	local cf, size
	local ok = pcall(function()
		if inst:IsA("Model") then
			cf, size = inst:GetBoundingBox()
		end
	end)
	if ok and cf and size then
		local p = cf:PointToObjectSpace(worldPos)
		local dx = math.max(math.abs(p.X) - size.X * 0.5, 0)
		local dz = math.max(math.abs(p.Z) - size.Z * 0.5, 0)
		return math.sqrt(dx * dx + dz * dz)
	end

	-- Folder 等非 Model 容器：用其 BasePart 的水平范围估算边界。
	local minX, maxX, minZ, maxZ
	local descendants = {}
	if inst:IsA("BasePart") then
		descendants[1] = inst
	else
		local okDesc, list = pcall(function() return inst:GetDescendants() end)
		if okDesc then descendants = list end
	end
	for _, part in ipairs(descendants) do
		if part:IsA("BasePart") then
			local halfX, halfZ = part.Size.X * 0.5, part.Size.Z * 0.5
			minX = math.min(minX or math.huge, part.Position.X - halfX)
			maxX = math.max(maxX or -math.huge, part.Position.X + halfX)
			minZ = math.min(minZ or math.huge, part.Position.Z - halfZ)
			maxZ = math.max(maxZ or -math.huge, part.Position.Z + halfZ)
		end
	end
	if not minX then return nil end
	local dx = math.max(minX - worldPos.X, 0, worldPos.X - maxX)
	local dz = math.max(minZ - worldPos.Z, 0, worldPos.Z - maxZ)
	return math.sqrt(dx * dx + dz * dz)
end

detectCurrentIsland = function()
	local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local pos = hrp.Position
	local folder = WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	local best, bestDist

	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			local meta = islandById(model.Name)
			if not meta then
				for _, candidate in ipairs(ISLANDS) do
					if model.Name:lower():find(candidate.id:lower(), 1, true) then meta = candidate break end
				end
			end
			if meta then
				local distance = islandBoundsDistance(model, pos)
				if distance and (not bestDist or distance < bestDist) then
					best, bestDist = meta, distance
				end
			end
		end
	end
	if best and bestDist <= 180 then return best end

	-- 备用：地图模型命名/边界不可用时，按已知导航点判断最近岛屿。
	local fallback, fallbackDist
	for _, candidate in ipairs(ISLANDS) do
		local dx, dz = pos.X - candidate.pos.X, pos.Z - candidate.pos.Z
		local d = math.sqrt(dx * dx + dz * dz)
		if not fallbackDist or d < fallbackDist then
			fallback, fallbackDist = candidate, d
		end
	end
	if fallback and fallbackDist <= 550 then return fallback end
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
			if ad <= math.rad(CAR_CFG.turnGate) then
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
local skillToggle = fgLeft:AddToggle("AutoUseSkillEnabled_v2", {
	Text = "自动使用技能",
	Default = state.skillEnabled,
	Callback = function(v)
		local enabled = (v == true)
		state.skillEnabled = enabled
		CFG.useSkill = enabled -- 保留旧配置字段兼容性
		if enabled then startSkillWorker() else stopSkillWorker() end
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
		notify(CAR_CFG.step == 0 and "导航速度：原生驾驶" or ("导航速度：自定义 " .. CAR_CFG.step))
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
	if fishCount() <= 0 then notify("库存为 0，无需卖出") return false end  -- 库存为 0 不卖（自动/手动都拦）
	state.selling=true
	state.busyJob="sell"
	state.sellAbort=false
	local wasActive=state.active
	local wasSkill=state.skillEnabled
	local function restoreAfterSell()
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
	task.spawn(function()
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
		local nh=npc.HumanoidRootPart
		local pp=nh and nh:FindFirstChildOfClass("ProximityPrompt")
		if not (hrp and nh and pp) then notify("鱼贩交互异常"); restoreAfterSell(); return end
		-- 记录卖鱼前的位置，卖完微步平移回原位（不传送）
		local returnCF = hrp.CFrame
		local function returnToOrigin()
			if not hrp or not hrp.Parent then return end
			local target = returnCF.Position
			for i=1,600 do
				if not hrp.Parent then break end
				local d=(hrp.Position-target).Magnitude
				if d<=1.2 then break end
				local dir=(target-hrp.Position).Unit
				pcall(function() hrp.CFrame=hrp.CFrame+dir*math.min(1.5,d); hrp.AssemblyLinearVelocity=Vector3.zero end)
				task.wait(0.02)
			end
		end
		-- 微步靠近到9米（鱼贩12米内才认sell），途中被任务抢占则中止
		for i=1,300 do
			if state.sellAbort then notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			local d=(hrp.Position-nh.Position).Magnitude; if d<=9 then break end
			local dir=(nh.Position-hrp.Position).Unit; pcall(function() hrp.CFrame=hrp.CFrame+dir*math.min(1.5,d-9) end); task.wait(0.02)
		end
		task.wait(0.3)
		pcall(function() firesignal(pp.Triggered,pp) end)
		-- 分段等待对话加载，期间可被任务抢占（每 0.3s 检查一次）
		for _ = 1, 9 do
			if state.sellAbort then notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			task.wait(0.3)
		end
		local function clickOpt(name)
			local dlg = me.PlayerGui and me.PlayerGui:FindFirstChild("Dialogue")
			local f = dlg and dlg:FindFirstChild("Frame")
			local a = f and f:FindFirstChild("Actions")
			if not a then return false end
			local target = tostring(name or ""):lower()
			for _, c in ipairs(a:GetDescendants()) do
				if c:IsA("TextButton") or c:IsA("ImageButton") then
					local texts = {}
					local title = c:FindFirstChild("Title")
					if title then
						local ok, x = pcall(function() return title.Text end)
						if ok and x then texts[#texts + 1] = x end
					end
					if c:IsA("TextButton") then
						local ok, x = pcall(function() return c.Text end)
						if ok and x then texts[#texts + 1] = x end
					end
					for _, x in ipairs(texts) do
						if tostring(x):lower():find(target, 1, true) then
							pcall(function()
								if type(firesignal) == "function" then
									firesignal(c.Activated)
									pcall(function() firesignal(c.MouseButton1Click) end)
								end
							end)
							return true
						end
					end
				end
			end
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
		local dlg=me.PlayerGui.Dialogue and me.PlayerGui.Dialogue:FindFirstChild("Frame")
		local okv,dv=pcall(function() return dlg and dlg.Visible end)
		if okv and dv then
			-- 兜底：再找一次（有的版本按钮叫 Bye / Close）
			for _,nm in ipairs({"Goodbye.","Bye","Close"}) do if clickOpt(nm) then break end end
		end
		-- 卖完微步平移回卖鱼前的位置，再恢复钓鱼
		returnToOrigin()
		notify("卖鱼完成，已回到原位置")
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

-- ---------- 自动卖鱼（独立标签页） ----------
local sellCfg = {
	enabled = false,        -- 库存达标自动卖出
	threshold = 60,         -- 库存 ≥ 该值触发卖出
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
	Max = 500,
	Rounding = 0,
	Compact = false,
	Tooltip = "库存达到该数量时自动卖出；库存为 0 永不触发。",
	Callback = function(v)
		sellCfg.threshold = math.max(1, math.floor(tonumber(v) or 60))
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
sgLeft:AddButton({ Text = "立即卖鱼（等这轮钓完）", Func = function() sellAllFish(false) end })
sgLeft:AddButton({ Text = "立即卖出（马上卖/强退当前轮）", Func = function() sellAllFish(true) end })
local sellStatusLbl = addWrapLabel(sgRight, "库存：0 条")
addWrapLabel(sgRight, "库存为 0 时不触发卖出；自动卖出会等这一轮钓完再停，卖完平移回原位再恢复。")

-- 防掉线：20 分钟无操作时模拟一次点击（挂机钓鱼必备）
local AFK_CONN
local function setAntiAfk(on)
	if AFK_CONN then pcall(function() AFK_CONN:Disconnect() end); AFK_CONN = nil end
	if on then
		AFK_CONN = me.Idled:Connect(function()
			pcall(function()
				local VU = game:GetService("VirtualUser")
				VU:CaptureController()
				VU:ClickButton2(Vector2.new())
			end)
		end)
	end
end
setAntiAfk(true)

local function cleanupAll()
	stopAuto(true)
	stopQTEPatch()
	stopQuestRepeat(true)
	stopNav(true)
	setAntiAfk(false)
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
task.spawn(function()
	while alive() do
		qTick = qTick + 1
		local invCount = fishCount()
		if qTick % 5 == 1 then qActive = hasActiveQuest() end
		if qTick % 3 == 1 then
			local current = detectCurrentIsland and detectCurrentIsland() or nil
			state.currentIsland = current and current.name or "未识别"
			state.currentIslandId = current and current.id or nil
		end
		if islandStatusLbl then
			pcall(function() islandStatusLbl:SetText("当前岛屿：" .. tostring(state.currentIsland)) end)
		end
		if statusLbl then
			local elapsed = (state.active and state.startTime > 0) and math.floor(os.clock() - state.startTime) or 0
			local txt = string.format("%s · %s\n收获 %d 条 · 收线 %d 次 · %02d:%02d\n任务：%s",
				state.phase, state.fishName, state.caught, state.reelCount,
				math.floor(elapsed / 60), elapsed % 60, qActive and "进行中" or "无")
			if nav.active then
				txt = txt .. string.format("\n导航：%s 剩余 %.0f m", nav.targetName, nav.dist)
			end
			pcall(function() statusLbl:SetText(txt) end)
		end
		-- 自动卖鱼调度：库存为 0 / 任务占用 时跳过；库存达标 / 定时到点任一满足即卖
		-- 任务优先级最高：任务在跑(busyJob=quest 或 quest.busy)时绝不发起卖鱼，避免撞车
		if not state.selling and not state.busyJob and not quest.busy and invCount > 0 then
			local due = (sellCfg.enabled and invCount >= sellCfg.threshold)
				or (sellCfg.timerEnabled and os.time() >= sellCfg.nextAt)
			if due then
				sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
				sellAllFish()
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
			pcall(function() sellStatusLbl:SetText(txt) end)
		end
		-- 被任务/错误自动停止时同步开关显示
		if fishToggle.Value ~= state.active and not state.pausedByQuest and os.clock() - state.lastToggle > 1.5 then
			pcall(function() fishToggle:SetValue(state.active) end)
		end
		task.wait(0.5)
	end
end)

-- ===================== 10. 启动收尾 =====================
notify("钓鱼大师（优化版）已加载 · 站在水边即可开始")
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
