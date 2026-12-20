--[[
  全能 Hub · [🦃] Defeat Ragdolls for Powers!  (placeId 136950293103590)
  ==================================================================================
  把之前所有独立脚本合并到同一个 Obsidian UI，分标签页分类：
    Tab1 打怪捡物  : 自动打 NPC + 击杀后捡掉落物（原 _AUTONPC2）
    Tab2 自动升级  : 省钱闸门自动买加成（原 _AUTOUPG）
    Tab3 领奖       : 每日奖励 + 在线时间奖励
    Tab4 游戏模式  : City / Zombies / Sandbox 切换
    Tab5 角色      : 移动速度倍率(真实上限) / 跳 / 冲刺 / 自转 / 视野 / 视距
    Tab6 僵尸刷    : 悬停正上方打 + power真技能 + 免费重开 + 关倒地弹窗
    Tab7 ⚡性能    : Gore降级 / 关特效 / 自动清尸体碎块（专属于该服务器）
    ---- 发布版新增 ----
    Tab8 自动开包  : 自动OpenPack+PickCard开免费包/存包（源码确认 action）
    Tab9 角色装备  : 三槽loadout管理(SetLoadout) + 当前角色/已拥有能力预览
                     ★ equipped为服务端权威字段，客户端设槽后由服务端确认才切换当前角色
    Tab10 试炼领奖  : 自动买试炼 / 领奖（转生已移除：该游戏无此功能）
    Tab11 通用工具 : 无限跳 / 穿墙Noclip / 一键回城
    Tab12 数据总览  : 实时Tokens/Gems/KO/胜场/在线时长 + 全状态聚合
    Tab13 数据美化  : 本地改写HUD的击杀/Tokens/钻石/鸡腿为任意值(纯视觉炫耀,不改服务端)
    Tab14 自动攻击  : 原地不动,半径内人偶/僵尸持续受伤害(城市/僵尸/沙盒通用)
    Tab15 打Boss    : 自动找Villain Boss+贴身+持续出拳,血量归零判定击杀,死后等重刷

  —— 机制（反编译源码 + 实测确认）——
  打怪  : require Client.Fists/Aim，传送目标前2m + Face + Press/Release，4拳KO
  捡物  : 传送到掉落物上方触发原生 claim；容器 TokenCoins/Gems/Drumsticks
  升级  : Request:FireServer("Upgrade", key)，价格 Config.Gems.Costs[等级+1]
  每日  : PS.DailyReady() -> Request:FireServer("ClaimDaily")；DailyLeft 剩余秒
  时间  : PS.PlaytimeReady() -> 遍历 Config.Playtime.Tiers，未领且秒数够 -> ClaimPlaytime(index)
  模式  : ZombieMode Start/Stop、SandboxEnter/Leave；状态读 workspace.ZombieMode / me.Sandbox

  僵尸安全刷（Tab6，2026-11-29 实测）：
    · 倒地弹窗 = ZombieHud 下的 "Down" Frame（showDown 建），常驻销毁防挂机叠加卡顿
    · 绝不调用 Revive（花5 Robux）；倒地 → GiveUp → Start 免费重开
    · 悬停目标正上方 6m + CFrame.Angles(-π/2) 拳头朝正下方：8拳KO，玩家仅掉~9HP
    · 自动技能=power真技能(读 state.powers[power] → 同名模块/别名表 Press())
      ★ 实测 Geass→8/11/20.8伤；Shrine/Tectonic/EMIYA 均适配；通用 TapPowers/KitMoves 0伤害已弃用

  实测（2026-11-29）：
    · 购买 GemFind Lv2->3 扣5💎；时间奖励领第5档 tokens 7265->9425；模式 Zombie 开关正常
    · 每日奖励 DailyLeft=70528s(~19.6h) 当前不可领 —— 脚本会等待就绪自动领

  打Boss（Tab15，2026-12-02 实测+反编译 VillainConfig）：
    · Boss=Ragdolls里Villain=true或MaxHealth>1000的Model,只有Torso,血量2000~4160
    · 出拳(Aim.Face+Fists.Press/Release)对Boss有效(实测每拳7~25伤),但Boss永不KO(Steadfast)
    · 死亡靠Health<=0判定,死后服务端自动重刷;玩家在Boss战中有BossFight=true属性
    · Boss战有Leash会把玩家拉回(传3m→1s后22m),故周期重传送贴身;Boss也会主动靠近
    · 现有Tab14光环明确排除Kind=Villain,所以Boss用独立模块,互不冲突

  API：_HUB.npc / .upg / .reward / .mode / .zomb / .aura / .boss 各含 .start()/.stop()/.status()
  兼容：_AUTONPC2、_AUTOUPG 仍指向对应子模块
]]
local WU_BG_URL = "https://raw.githubusercontent.com/Minions488/--script/refs/heads/main/file_000000001bbc8209835b854c51316376.png"

local WU_BAR = {}
do
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UIS = game:GetService("UserInputService")
	local TweenService = game:GetService("TweenService")
	local Stats = game:GetService("Stats")

	local W, H = 332, 40
	local POS_FILE = "WuBar_pos.txt"
	local C_BG, C_LINE = Color3.fromRGB(16, 16, 18), Color3.fromRGB(52, 52, 58)
	local C_TXT, C_DIM = Color3.fromRGB(205, 205, 210), Color3.fromRGB(124, 124, 132)
	local C_OK, C_WARN, C_BAD = Color3.fromRGB(112, 200, 132), Color3.fromRGB(232, 190, 92), Color3.fromRGB(226, 104, 104)
	local C_ON = Color3.fromRGB(238, 238, 242)
	local C_BTN, C_BTN_ON = Color3.fromRGB(30, 30, 34), Color3.fromRGB(62, 62, 68)

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function tw(o, t, props, style)
		local t_ = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
		t_:Play()
		return t_
	end
	local function loop(o, t, props)
		TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), props):Play()
	end
	local function hex(c)
		return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end

	-- 隐藏 Obsidian 自带的 Toggle / Lock 悬浮按钮（功能已并入状态栏）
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

	function WU_BAR.make(Lib, Win)
		local libGui = Lib.ScreenGui
		if not libGui then return end
		-- 防重复：先清掉上一次运行留下的状态栏界面和连接
		local env = getgenv and getgenv() or {}
		pcall(function() if env.__WU_BAR_GUI then env.__WU_BAR_GUI:Destroy() end end)
		for _, c in ipairs(env.__WU_BAR_CONN or {}) do pcall(function() c:Disconnect() end) end
		env.__WU_BAR_CONN = {}
		local host = libGui.Parent
		local function sweepOld(c)
			pcall(function()
				if not c then return end
				for _, o in ipairs(c:GetChildren()) do
					if o.Name == "WuBarGui" then o:Destroy() end
				end
			end)
		end
		sweepOld(host)
		pcall(function() sweepOld(game:GetService("CoreGui")) end)
		pcall(function() if gethui then sweepOld(gethui()) end end)
		pcall(function() sweepOld(Players.LocalPlayer:FindFirstChild("PlayerGui")) end)
		local function give(c)
			table.insert(env.__WU_BAR_CONN, c)
			Lib:GiveSignal(c)
		end
		-- 独立 ScreenGui 并忽略系统顶栏留白，状态栏才能拖到屏幕最顶
		local sg = Instance.new("ScreenGui")
		sg.Name = "WuBarGui"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 999
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		pcall(function() sg.Parent = host or game:GetService("CoreGui") end)
		WU_BAR.gui = sg
		env.__WU_BAR_GUI = sg
		pcall(function() Lib:OnUnload(function() sg:Destroy() end) end)
		local inset = 0
		pcall(function() inset = game:GetService("GuiService"):GetGuiInset().Y end)
		hideNative(Lib)
		local lp = Players.LocalPlayer

		local base
		pcall(function()
			local f = Lib.Scheme.Font
			if typeof(f) == "Font" then base = f end
		end)
		local function label(props, bold)
			props.BackgroundTransparency = 1
			props.TextColor3 = props.TextColor3 or C_TXT
			props.ZIndex = 2
			local l = new("TextLabel", props, props.Parent)
			local ok = base and pcall(function()
				l.FontFace = bold and Font.new(base.Family, Enum.FontWeight.Bold) or base
			end)
			if not ok then l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham end
			return l
		end

		----------------------------------------------------------------
		-- 外框：胶囊 + 旋转渐变描边（小动画 1）
		----------------------------------------------------------------
		local bar = new("Frame", {
			Name = "WuBar",
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(W, H),
			BackgroundColor3 = C_BG,
			BackgroundTransparency = 0.1,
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
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(205, 205, 210)),
				ColorSequenceKeypoint.new(0.65, C_LINE),
				ColorSequenceKeypoint.new(1, C_LINE),
			}),
		}, stroke)
		TweenService:Create(grad, TweenInfo.new(4.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()

		----------------------------------------------------------------
		-- 头像 + 名称
		----------------------------------------------------------------
		local av = new("ImageLabel", {
			Position = UDim2.fromOffset(6, 5),
			Size = UDim2.fromOffset(30, 30),
			BackgroundColor3 = Color3.fromRGB(34, 34, 38),
			BorderSizePixel = 0,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. lp.UserId .. "&w=150&h=150",
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 2,
		}, bar)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		local ring = new("UIStroke", {
			Thickness = 1.5,
			Color = Color3.fromRGB(150, 150, 158),
			Transparency = 0.2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, av)
		loop(ring, 1.8, { Transparency = 0.7 }) -- 小动画 2：头像圈呼吸
		task.delay(2.5, function() -- 缩略图没出来时的备用方案
			if av.Parent and not av.IsLoaded then
				pcall(function()
					av.Image = (Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100))
				end)
			end
		end)

		local dn, un = lp.DisplayName, lp.Name
		label({
			Parent = bar, Position = UDim2.fromOffset(42, 4), Size = UDim2.fromOffset(88, 17),
			Text = dn, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, true)
		label({
			Parent = bar, Position = UDim2.fromOffset(42, 20), Size = UDim2.fromOffset(88, 14),
			Text = (dn ~= un) and ("@" .. un) or ("ID " .. lp.UserId), TextSize = 11, TextColor3 = C_DIM,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, false)

		local function divider(x)
			new("Frame", {
				Position = UDim2.fromOffset(x, 11), Size = UDim2.fromOffset(1, 18),
				BackgroundColor3 = C_LINE, BorderSizePixel = 0, ZIndex = 2,
			}, bar)
		end
		divider(136)
		divider(204)
		divider(289)

		----------------------------------------------------------------
		-- FPS / Ping
		----------------------------------------------------------------
		local fpsL = label({
			Parent = bar, Position = UDim2.fromOffset(142, 0), Size = UDim2.fromOffset(56, H),
			Text = "", TextSize = 14, RichText = true,
		}, true)
		local dot = new("Frame", {
			Position = UDim2.fromOffset(212, 16), Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = C_OK, BorderSizePixel = 0, ZIndex = 2,
		}, bar)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		loop(dot, 1.1, { BackgroundTransparency = 0.55 }) -- 小动画 3：状态点呼吸
		local pingL = label({
			Parent = bar, Position = UDim2.fromOffset(226, 0), Size = UDim2.fromOffset(58, H),
			Text = "", TextSize = 14, RichText = true, TextXAlignment = Enum.TextXAlignment.Left,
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
				local ok, r = pcall(function() return lp:GetNetworkPing() * 1000 end)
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

		----------------------------------------------------------------
		-- 锁定按钮（原 Lock）：手绘小锁，切换时锁环上下滑动
		----------------------------------------------------------------
		local locked = false
		local lockBtn = new("TextButton", {
			Position = UDim2.fromOffset(294, 4), Size = UDim2.fromOffset(32, 32),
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

		----------------------------------------------------------------
		-- 点击 = 开关主界面；拖动 = 移动状态栏（锁定后不可拖）
		----------------------------------------------------------------
		local main = new("TextButton", {
			Size = UDim2.fromOffset(289, H), BackgroundTransparency = 1,
			AutoButtonColor = false, Text = "", ZIndex = 6,
		}, bar)

		local function clampPos(cx, cy)
			local vp = sg.AbsoluteSize
			local vx, vy = vp.X, vp.Y
			if vx <= 0 then vx = 800 end
			if vy <= 0 then vy = 400 end
			cx = math.clamp(cx, W / 2 + 2, math.max(W / 2 + 2, vx - W / 2 - 2))
			cy = math.clamp(cy, 0, math.max(0, vy - H))
			return cx, cy
		end
		local function place(cx, cy)
			cx, cy = clampPos(cx, cy)
			bar.Position = UDim2.fromOffset(cx, cy)
			return cx, cy
		end

		-- 上滑收成小白条，点小白条展开（像手机底部横条）
		local collapsed, savedX, savedY = false, 0, 8
		-- 原版收起胶囊：只保留 46x5 白色短横条；96x28 仅作为触摸命中区。
		-- 不使用钓鱼大师的 ZeroGlassMiniPill，也不创建第二个悬浮胶囊。
		local pill = new("TextButton", {
			Name = "WuOriginalCollapsePillHitbox",
			AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(96, 28),
			Position = UDim2.fromOffset(0, 2), BackgroundTransparency = 1,
			AutoButtonColor = false, Text = "", Visible = false, Active = true, ZIndex = 998,
		}, sg)
		local pillBar = new("Frame", {
			Name = "WuOriginalWhitePill",
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(46, 5), BackgroundColor3 = Color3.fromRGB(240, 240, 244),
			BackgroundTransparency = 0, BorderSizePixel = 0, Active = false, ZIndex = 999,
		}, pill)
		new("UICorner", { CornerRadius = UDim.new(1, 0) }, pillBar)
		new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pillBar)
		loop(pillBar, 1.6, { BackgroundTransparency = 0.3 })

		local ready = false
		local function collapse()
			if collapsed or not ready then return end
			collapsed = true
			savedX, savedY = bar.Position.X.Offset, bar.Position.Y.Offset
			tw(bar, 0.3, { Position = UDim2.fromOffset(savedX, -H - 12) })
			tw(scale, 0.3, { Scale = 0.6 })
			local vp = sg.AbsoluteSize
			local px = math.clamp(savedX, 48, math.max(48, vp.X - 48))
			pill.Position = UDim2.fromOffset(px, 2)
			pillBar.Size = UDim2.fromOffset(10, 5)
			pill.Visible = true
			tw(pillBar, 0.35, { Size = UDim2.fromOffset(46, 5) }, Enum.EasingStyle.Back)
			task.delay(0.32, function() if collapsed then bar.Visible = false end end)
		end
		local function expand()
			if not collapsed then return end
			collapsed = false
			bar.Visible = true
			scale.Scale = 0.85
			tw(bar, 0.5, { Position = UDim2.fromOffset(savedX, savedY) }, Enum.EasingStyle.Back)
			tw(scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(pillBar, 0.18, { Size = UDim2.fromOffset(10, 5) })
			task.delay(0.2, function() if not collapsed then pill.Visible = false end end)
		end
		-- Activated 同时覆盖鼠标点击和手机触屏点击；短横条本身不可拖动。
		pill.Activated:Connect(expand)

		local pressed, moved = false, false
		local beganInput, startIn, startX, startY
		local fromLock, lastSwipe = false, 0
		local lastY, lastT = 0, 0
		local function release()
			if not pressed then return end
			pressed = false
			tw(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			if moved then
				lastSwipe = os.clock()
				if not locked then savePos(bar.Position.X.Offset, bar.Position.Y.Offset) end
			elseif not fromLock then
				pcall(function() Lib:Toggle() end)
				tw(ring, 0.12, { Thickness = 3 })
				task.delay(0.14, function() tw(ring, 0.25, { Thickness = 1.5 }) end)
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
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then release() end
			end)
		end
		main.InputBegan:Connect(function(input) begin(input, false) end)
		lockBtn.InputBegan:Connect(function(input) begin(input, true) end)
		-- 刚滑过的那一下不算点锁
		lockBtn.Activated:Connect(function()
			if os.clock() - lastSwipe > 0.35 then setLocked(not locked) end
		end)
		give(UIS.InputChanged:Connect(function(input)
			if not pressed then return end
			local t = input.UserInputType
			if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
			local d = input.Position - startIn
			if not moved and d.Magnitude > 14 then moved = true end
			-- 收成小白条：① 快速上划（甩一下）② 把条拖到顶后继续往上顶出屏幕
			local now = os.clock()
			local vy = (lastY - input.Position.Y) / math.max(now - lastT, 0.001)
			lastY, lastT = input.Position.Y, now
			local flick = vy > 700 and d.Y < -20 and math.abs(d.X) < -d.Y * 1.3
			local push = startY + d.Y < -30 and math.abs(d.X) < -d.Y * 1.3
			if moved and (flick or push) then
				pressed = false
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

		----------------------------------------------------------------
		-- 入场动画（小动画 4）+ 后台维护
		----------------------------------------------------------------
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
    local function theme(Lib)
        pcall(function()
            if Lib.Scheme then
                Lib.Scheme.FontColor = Color3.fromRGB(185, 185, 190)
                Lib.Scheme.AccentColor = Color3.fromRGB(78, 78, 84)
            end
            if Lib.SetFont then Lib:SetFont(Enum.Font.Ubuntu) end
        end)
    end

    local function tabFx(Lib)
        local RunService = game:GetService("RunService")
        local fx = Instance.new("Frame")
        fx.Name = "WuFx"
        fx.BackgroundColor3 = Color3.fromRGB(40, 40, 44)
        fx.BackgroundTransparency = 0.25
        fx.BorderSizePixel = 0
        fx.ClipsDescendants = true
        fx.Size = UDim2.fromScale(1, 1)
        fx.ZIndex = 15
        fx.Visible = false
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, math.max(6, (Lib.CornerRadius or 22) - 4))
        c.Parent = fx
        local dots = {}
        for i = 1, 14 do
            local d = Instance.new("Frame")
            local s = math.random(3, 6)
            d.Size = UDim2.fromOffset(s, s)
            d.BackgroundColor3 = Color3.new(0, 0, 0)
            d.BackgroundTransparency = math.random(10, 40) / 100
            d.BorderSizePixel = 0
            d.ZIndex = 15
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
        local okb, errb = pcall(WU_BAR.make, Lib, Win)
        if not okb then warn("[巫] 原有顶部胶囊创建失败:", errb) end
        pcall(function()
            local main = Win and Win.MainFrame
            if not main then return end
            local old = main:FindFirstChild("WuBG")
            if old then old:Destroy() end
            local image = Instance.new("ImageLabel")
            image.Name = "WuBG"
            image.Active = false
            image.BackgroundTransparency = 1
            image.Image = WU_BG_URL
            image.ImageTransparency = 0.36
            image.ScaleType = Enum.ScaleType.Crop
            image.Size = UDim2.fromScale(1, 1)
            image.Position = UDim2.fromScale(0, 0)
            image.ZIndex = 10
            image.Parent = main
        end)
    end

    function WU_BG.tab(Lib, Win)
        pcall(tabFx, Lib)
    end
end


local lp = game.Players.LocalPlayer
local RS = game:GetService("ReplicatedStorage")

-- ===== 原生模块 =====
local okMod, Fists, Aim, PS, Net, Config = pcall(function()
    return  require(lp.PlayerScripts.Client.Fists),
            require(lp.PlayerScripts.Client.Aim),
            require(lp.PlayerScripts.Client.PlayerState),
            require(RS.Shared.Net),
            require(RS.Shared.Config)
end)
if not okMod or not Fists or not Aim or not PS or not Net or not Config then
    warn("[HUB] require 原生模块失败，需在该游戏内运行")
    return "INIT_FAIL: require 原生模块失败"
end

-- ===== 单例（卸载旧 UI）=====
if getgenv()._HUB and getgenv()._HUB._loaded then
    if getgenv()._HUB.shutdown then pcall(getgenv()._HUB.shutdown)
    elseif getgenv().__HUB_OBSIDIAN then pcall(function() getgenv().__HUB_OBSIDIAN:Unload() end) end
    getgenv()._HUB=nil
end
for _,k in ipairs({"__AUTO_NPC2_OBSIDIAN","__AUTO_UPG_OBSIDIAN"}) do
    if getgenv()[k] then pcall(function() getgenv()[k]:Unload() end); getgenv()[k]=nil end
end

local now = os.clock
local R = RS.Remotes

----------------------------------------------------------------------
-- Tab1: 打怪捡物
----------------------------------------------------------------------
local NPC = {}
do
    local DEFAULT = {
        distance=2, swingWait=0.55, releaseWait=0.15, maxRange=500,
        stuckLimit=12, noKOLimit=40, autoTp=true,
        pickEnable=true, pickWait=0.8, pickTimeout=8, pickRetry=3,
        pickContainers={"TokenCoins","Gems","Drumsticks"},
    }
    local CFG={} for k,v in pairs(DEFAULT) do CFG[k]=v end
    local S={on=false,running=false,kicked=false,koStart=0,koNow=0,swings=0,kills=0,
        target="",targetHP=0,distanceNow=0,stuck=0,noKO=0,phase="待机",picked=0,pickFails=0,
        lastResult="待机",_gen=0}
    local ls=lp:FindFirstChild("leaderstats")
    local koObj=ls and ls:FindFirstChild("KOs")
    local function koVal()
        if not koObj then return 0 end
        local v=tostring(koObj.Value):gsub(",","")
        local num=tonumber(v:match("[%d.]+"))
        if not num then return 0 end
        local suf=v:match("[KMBkmb]")
        local mul=({k=1e3,m=1e6,b=1e9})[suf and suf:lower() or ""] or 1
        return num*mul
    end
    pcall(function()
        local ke=R:FindFirstChild("KickEvent")
        if ke then NPC._kick=ke.OnClientEvent:Connect(function() S.kicked=true;S.on=false;S.lastResult="被踢，已停机" end) end
    end)
    local function alive() return lp.Parent~=nil and lp.Character~=nil end
    local function fuse()
        if S.kicked then return true end
        if not alive() then S.on=false;S.lastResult="角色消失-疑似被踢" return true end
        if S.noKO>=CFG.noKOLimit then S.on=false;S.lastResult="熔断:连续"..S.noKO.."拳无KO" return true end
        return false
    end
    local function nearestRagdoll(maxDist)
        local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local rag=workspace:FindFirstChild("Ragdolls")
        if not root or not rag then return nil,9999 end
        local best,bestD=nil,maxDist or 15
        for _,m in ipairs(rag:GetChildren()) do
            if m:IsA("Model") and not m:GetAttribute("KO") and not m:GetAttribute("Loose") then
                local t=m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")
                if t then local d=(t.Position-root.Position).Magnitude; if d<bestD then best,bestD=m,d end end
            end
        end
        return best,bestD
    end
    local function torsoOf(m) return m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) end
    local function collectDropPositions()
        local list={}
        for _,cname in ipairs(CFG.pickContainers) do
            local folder=workspace:FindFirstChild(cname)
            if folder then
                for _,m in ipairs(folder:GetChildren()) do
                    if m:IsA("Model") then
                        local anchor=nil
                        for _,p in ipairs(m:GetDescendants()) do
                            if p:IsA("BasePart") and p.Name~="Shadow" then anchor=p;break end
                        end
                        anchor=anchor or m:FindFirstChildOfClass("BasePart")
                        if anchor then list[#list+1]={model=m,pos=anchor.Position,name=m.Name} end
                    end
                end
            end
        end
        return list
    end
    local function pickupAll()
        if not CFG.pickEnable then return end
        S.phase="捡物"
        task.wait(CFG.pickWait)
        local deadline=now()+CFG.pickTimeout
        local attempts={}
        while S.on and now()<deadline do
            if fuse() then return end
            local drops=collectDropPositions()
            if #drops==0 then break end
            table.sort(drops,function(a,b)
                local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                if not root then return false end
                return (a.pos-root.Position).Magnitude<(b.pos-root.Position).Magnitude
            end)
            local d=drops[1]
            local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            if not root then break end
            pcall(function() root.CFrame=CFrame.new(d.pos+Vector3.new(0,1,0)) end)
            task.wait(0.25)
            if d.model.Parent==nil then
                S.picked=S.picked+1
                S.lastResult="捡到 "..d.name.." (累计"..S.picked..")"
                attempts[d.name]=nil
            else
                attempts[d.name]=(attempts[d.name] or 0)+1
                if attempts[d.name]>=CFG.pickRetry then
                    S.pickFails=S.pickFails+1; attempts[d.name]=nil
                    local id=tonumber(d.name:match("%d+"))
                    if id then pcall(function() R.Request:FireServer("Claim",id) end); task.wait(0.2) end
                end
            end
        end
        S.phase="战斗"
    end
    local function attackTarget(m)
        local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local t=torsoOf(m)
        if not root or not t then return false end
        local tp=t.Position
        if CFG.autoTp then
            local dir=(tp-root.Position)
            if dir.Magnitude<0.1 then dir=Vector3.new(0,0,-1) else dir=dir.Unit end
            pcall(function() root.CFrame=CFrame.new(tp+dir*CFG.distance,tp) end)
            task.wait(0.2)
        end
        Aim.Face(tp); Fists.Press(); task.wait(CFG.swingWait); Fists.Release(); task.wait(CFG.releaseWait)
        S.swings=S.swings+1; S.target=m.Name
        S.targetHP=tonumber(m:GetAttribute("Health")) or 0
        S.distanceNow=(torsoOf(m) and (torsoOf(m).Position-root.Position).Magnitude) or 0
        return m:GetAttribute("KO")==true
    end
    local function loop(gen)
        S.koStart=koVal()
        while S.on and gen==S._gen do
            if fuse() then break end
            S.phase="找目标"
            local m,d=nearestRagdoll(CFG.maxRange)
            if not m then
                S.lastResult="附近无未KO目标-等待"; task.wait(1.0)
            else
                S.stuck=0
                while S.on and gen==S._gen and m and m.Parent and not m:GetAttribute("KO") do
                    if fuse() then break end
                    S.phase="战斗"
                    if attackTarget(m) then
                        S.kills=S.kills+1;S.noKO=0;S.koNow=koVal()
                        S.lastResult="KO! 累计击倒 "..S.kills.." - 开始捡物"
                        pickupAll(); break
                    end
                    S.stuck=S.stuck+1;S.noKO=S.noKO+1;S.koNow=koVal()
                    if S.stuck>=CFG.stuckLimit then S.lastResult="目标卡死-切换";pickupAll();break end
                end
            end
        end
        if gen==S._gen then S.running=false end
    end
    function NPC.start()
        if S.kicked then return "已被踢出，请重新加载" end
        if S.running and S.on then return "已在运行" end
        S.on=true;S.running=true;S._gen=S._gen+1
        S.swings=0;S.kills=0;S.stuck=0;S.noKO=0;S.picked=0;S.pickFails=0
        S.koStart=koVal();S.koNow=S.koStart;S.phase="启动";S.lastResult="启动"
        task.spawn(loop,S._gen); return "打怪捡物已启动"
    end
    function NPC.stop() S.on=false;S.running=false;S._gen=S._gen+1;pcall(function() Fists.Release() end);return "已停止" end
    function NPC.status()
        return table.concat({"on="..tostring(S.on),"phase="..S.phase,"kills="..S.kills,
            "picked="..S.picked,"pickFail="..S.pickFails,"swings="..S.swings,
            "kicked="..tostring(S.kicked),"last="..S.lastResult}," ")
    end
    function NPC.reset() S.kills=0;S.swings=0;S.stuck=0;S.noKO=0;S.picked=0;S.pickFails=0;S.kicked=false;S.lastResult="待机" return "已重置" end
    function NPC.setDistance(n) CFG.distance=math.max(0.5,math.min(12,tonumber(n) or 2)) return "distance="..CFG.distance end
    function NPC.setMaxRange(n) CFG.maxRange=math.max(10,tonumber(n) or 500) return "maxRange="..CFG.maxRange end
    function NPC.setPickDelay(n) CFG.pickWait=math.max(0.1,math.min(5,tonumber(n) or 0.8)) return "pickWait="..CFG.pickWait end
    function NPC.setPick(v) CFG.pickEnable=v and true or false return "捡物="..tostring(CFG.pickEnable) end
    NPC._S=S; NPC._CFG=CFG
end

----------------------------------------------------------------------
-- Tab2: 自动升级（省钱闸门）
----------------------------------------------------------------------
local UPG={}
do
    local DEFAULT={maxUnitCost=5,budget=5,reserve=3,interval=1.2,maxFail=3,
        allowed={"Health","GemFind","Luck","Coins"}}
    local CFG={} for k,v in pairs(DEFAULT) do CFG[k]=v end
    local S={running=false,on=false,spent=0,bought=0,fails=0,consecFail=0,
        last="待机",lastKey="",lastCost=0,gemsStart=0,gemsNow=0,kicked=false,stopReason="",_gen=0}
    local function gems() return tonumber(PS.state and PS.state.gems) or 0 end
    local function lv(key) return tonumber((PS.state and PS.state.upgrades and PS.state.upgrades[key])) or 0 end
    local function nextCost(key)
        local c=Config.Gems.Costs; local n=lv(key)+1
        if n>#c then return math.huge end
        return tonumber(c[n]) or math.huge
    end
    local function effect(key,level)
        local ok,v=pcall(function() return Config.UpgradeEffect(key,level) end)
        if not ok then return "?" end
        if key=="Health" then return "+"..tostring(v).." HP" end
        if key=="GemFind" then return string.format("%.1f%%",v*100) end
        return string.format("x%.2f",v)
    end
    local function buyOne()
        local g=gems()
        local best,bestCost=nil,math.huge
        for _,key in ipairs(CFG.allowed) do
            local cost=nextCost(key)
            if cost~=math.huge and cost<=CFG.maxUnitCost then
                if (S.spent+cost)<=CFG.budget and (g-cost)>=CFG.reserve then
                    if cost<bestCost then best,bestCost=key,cost end
                end
            end
        end
        if not best then
            if (S.spent+2)>CFG.budget then return "budget"
            elseif (g-2)<CFG.reserve then return "reserve"
            else return "no-cheap" end
        end
        local beforeG,beforeL=gems(),lv(best)
        local okSend=pcall(function() Net.Request:FireServer("Upgrade",best) end)
        if not okSend then S.fails=S.fails+1;S.consecFail=S.consecFail+1;S.last="发送失败";return "sendfail" end
        for _=1,25 do task.wait(0.2) if gems()<beforeG or lv(best)>beforeL then break end end
        local spent=beforeG-gems(); local up=lv(best)-beforeL
        if up>0 and spent>0 then
            S.spent=S.spent+spent;S.bought=S.bought+1;S.consecFail=0
            S.lastKey,S.lastCost=best,spent
            S.last=string.format("%s Lv%d->Lv%d -%d💎",best,beforeL,lv(best),spent)
            return "ok"
        else
            S.fails=S.fails+1;S.consecFail=S.consecFail+1;S.last="购买未生效("..best..")"
            if S.consecFail>=CFG.maxFail then S.stopReason="连续购买失败熔断" end
            return "fail"
        end
    end
    local function loop(gen)
        S.gemsStart=gems()
        while S.running and S._gen==gen do
            local r=buyOne()
            if r=="budget" or r=="reserve" then
                S.stopReason=S.stopReason~="" and S.stopReason or (r=="budget" and "达到本轮预算" or "保留余额保护");break
            end
            if S.consecFail>=CFG.maxFail then break end
            if r=="no-cheap" then S.last="无便宜项(单价上限"..CFG.maxUnitCost.."💎)" end
            task.wait(CFG.interval)
        end
        if S._gen~=gen then return end
        S.gemsNow=gems();S.running=false;S.on=false
        if S.stopReason~="" then S.last=S.stopReason end
    end
    function UPG.start()
        if S.running and S.on then return "已在运行" end
        S.running=true;S.on=true;S.spent=0;S.bought=0;S.fails=0;S.consecFail=0;S.stopReason="";S._gen=S._gen+1
        task.spawn(loop,S._gen);return "自动升级已启动"
    end
    function UPG.stop() S.running=false;S.on=false;S._gen=S._gen+1;return "已停止" end
    function UPG.status()
        return string.format("运行=%s 钻石=%d(起%d) 花费=%d 购买=%d 失败=%d [%s]",
            tostring(S.running),gems(),S.gemsStart,S.spent,S.bought,S.fails,S.last)
    end
    function UPG.reset() S.spent=0;S.bought=0;S.fails=0;S.consecFail=0;S.stopReason="";S.last="已重置" return "计数已重置" end
    function UPG.setMaxCost(n) n=tonumber(n);if n and n>0 then CFG.maxUnitCost=n;return "单价上限="..n end end
    function UPG.setBudget(n) n=tonumber(n);if n and n>0 then CFG.budget=n;return "本轮预算="..n end end
    function UPG.setReserve(n) n=tonumber(n);if n and n>=0 then CFG.reserve=n;return "保留余额="..n end end
    function UPG.setInterval(n) n=tonumber(n);if n and n>=0.3 then CFG.interval=n;return "间隔="..n end end
    UPG._S=S;UPG._CFG=CFG;UPG._gems=gems;UPG._lv=lv;UPG._nextCost=nextCost;UPG._effect=effect
end

----------------------------------------------------------------------
-- Tab3: 领奖（每日 + 时间）
----------------------------------------------------------------------
local REWARD={}
do
    local S={running=false,on=false,dailyGot=0,timeGot=0,last="待机",_gen=0,
        dailyLeft=0,dailyReady=false,timeReady=0}
    local function refresh()
        local okD,d=pcall(function() return PS.DailyReady() end)
        S.dailyReady=okD and d or false
        local okL,l=pcall(function() return PS.DailyLeft() end)
        S.dailyLeft=okL and l or 0
        local okT,t=pcall(function() return PS.PlaytimeReady() end)
        S.timeReady=okT and t or 0
    end
    local function claimDaily()
        refresh()
        if not S.dailyReady then return false end
        local ok=pcall(function() Net.Request:FireServer("ClaimDaily") end)
        if not ok then return false end
        for _=1,20 do task.wait(0.2) refresh(); if not S.dailyReady then break end end
        refresh()
        if not S.dailyReady then S.dailyGot=S.dailyGot+1;S.last="领到每日奖励";return true end
        return false
    end
    local function claimTimeOnce()
        refresh()
        if S.timeReady<=0 then return false end
        local sec=PS.PlaytimeSeconds()
        for i,t in ipairs(Config.Playtime.Tiers) do
            if not PS.playtime.claimed[i] and sec>=t.Minutes*60 then
                local ok=pcall(function() Net.Request:FireServer("ClaimPlaytime",i) end)
                if ok then
                    for _=1,15 do task.wait(0.2) if PS.playtime.claimed[i] then break end end
                    if PS.playtime.claimed[i] then
                        S.timeGot=S.timeGot+1
                        local rw=t.Gems and (t.Gems.."💎") or (t.Coins and (t.Coins.."金币") or (t.Pack or "奖励"))
                        S.last="领到时间奖励["..i.."] "..t.Minutes.."分钟 "..rw
                        return true
                    end
                end
            end
        end
        return false
    end
    local function loop(gen)
        while S.on and S._gen==gen do
            refresh()
            if S.dailyReady then claimDaily() end
            if S.timeReady>0 then claimTimeOnce() end
            task.wait(2.0)
        end
        if S._gen==gen then S.running=false end
    end
    function REWARD.start() if S.running and S.on then return "已在运行" end S.on=true;S.running=true;S._gen=S._gen+1;task.spawn(loop,S._gen);return "自动领奖已启动" end
    function REWARD.stop() S.on=false;S.running=false;S._gen=S._gen+1;return "已停止" end
    function REWARD.claimDailyNow() local ok=claimDaily();refresh();return ok and "已领每日奖励" or ("每日未就绪 剩"..math.floor(S.dailyLeft/3600).."小时") end
    function REWARD.claimTimeNow() local n=0;while claimTimeOnce() do n=n+1;if n>30 then break end end;refresh();return "本次领了"..n.."档时间奖励" end
    function REWARD.status() refresh();return string.format("运行=%s 每日就绪=%s(剩%.1fh) 时间可领=%d 累计每日=%d 时间=%d [%s]",
        tostring(S.running),tostring(S.dailyReady),S.dailyLeft/3600,S.timeReady,S.dailyGot,S.timeGot,S.last) end
    function REWARD.reset() S.dailyGot=0;S.timeGot=0;S.last="已重置" return "已重置" end
    REWARD._S=S;REWARD._refresh=refresh
end

----------------------------------------------------------------------
-- Tab4: 游戏模式切换
----------------------------------------------------------------------
local MODE={}
do
    local S={last="待机",lastMode="",cooldown=false}
    local function state()
        local z=workspace:GetAttribute("ZombieMode")==true
        local s=lp:GetAttribute("Sandbox")==true
        if z then return "Zombies" elseif s then return "Sandbox" else return "City" end
    end
    local function waitState(want,secs)
        local dl=now()+secs
        while now()<dl do task.wait(0.2) if state()==want then return true end end
        return state()==want
    end
    local function goCity()
        if state()=="Sandbox" then Net.Request:FireServer("SandboxLeave");waitState("City",5)
        elseif state()=="Zombies" then Net.Request:FireServer("ZombieMode","Stop");waitState("City",5) end
        S.last="已切到 City";S.lastMode="City";return "City"
    end
    local function goZombies()
        if state()=="Sandbox" then Net.Request:FireServer("SandboxLeave");waitState("City",5) end
        Net.Request:FireServer("ZombieMode","Start")
        local ok=waitState("Zombies",6)
        S.last=ok and "已切到 Zombies" or "切换Zombies超时"
        S.lastMode=state();return S.last
    end
    local function goSandbox()
        if state()=="Zombies" then Net.Request:FireServer("ZombieMode","Stop");waitState("City",5) end
        Net.Request:FireServer("SandboxEnter")
        local ok=waitState("Sandbox",6)
        S.last=ok and "已切到 Sandbox" or "切换Sandbox超时"
        S.lastMode=state();return S.last
    end
    function MODE.city() return goCity() end
    function MODE.zombies() return goZombies() end
    function MODE.sandbox() return goSandbox() end
    function MODE.current() return state() end
    function MODE.status() return "当前="..state().." 最近="..S.last end
    MODE._S=S
end

----------------------------------------------------------------------
-- 性能优化 PERF（专属于该服务器，反编译 Quality/BloodColor/GameSettings 后定制）
--   现状：手机端 PerfMode/Low/Lite 已全开，官方优化到顶；本模块做官方没做的：
--   1) Gore 降级 Full->Lite/Off + 藏血迹(血腥碎块是粒子/物理大头)
--   2) 关闪光后处理 / 镜头抖动 / 音效音量
--   3) 自动清理 KO 尸体 + Gibs 碎块（挂机刷僵尸时累积会导致越跑越卡）
--   ★ 绝不移动 City 的 mesh 父层级（会破坏地图，已踩坑）
----------------------------------------------------------------------
local PERF={}
do
    local GS=require(lp.PlayerScripts.Client.GameSettings)
    local BC=require(lp.PlayerScripts.Client.BloodColor)
    local Q=require(lp.PlayerScripts.Client.Quality)
    local ws=workspace
    local CFG={gore="Off",fx=false,autoClean=true,cleanGap=3,maxCorpse=0,maxGibs=3}
    local S={cleaned=0,last="待机",_gen=0,run=false}
    PERF._S=S;PERF._CFG=CFG
    local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
    -- 血腥等级：Full / Lite / Off
    function PERF.setGore(level)
        level=tostring(level):lower()
        if level~="full" and level~="lite" and level~="off" then level="lite" end
        CFG.gore=level
        pcall(function()
            if level=="full" then
                Config.Gore.Level="Full";Config.Gore.Xray=true;BC.SetHidden(false)
            elseif level=="lite" then
                Config.Gore.Level="Lite";Config.Gore.Xray=false;BC.SetHidden(false)
            else
                Config.Gore.Level="Lite";Config.Gore.Xray=false;BC.SetHidden(true)
            end
        end)
        S.last="血腥="..level
        return "血腥等级="..level
    end
    -- 特效精简：闪光/抖动/音量
    function PERF.setFx(on)
        CFG.fx=on and true or false
        pcall(function()
            GS.Set("Flashes",CFG.fx)
            GS.Set("Shake",CFG.fx)
            GS.Set("Sfx",CFG.fx and 100 or 0)
            GS.Set("Music",CFG.fx and 100 or 0)
        end)
        S.last="特效="..(CFG.fx and "开" or "关")
        return "画面特效="..(CFG.fx and "开" or "关")
    end
    -- 立刻清理累积的尸体/碎块
    function PERF.cleanCorpses()
        local n=0
        pcall(function()
            local rag=ws:FindFirstChild("Ragdolls")
            if rag then
                local ko,alive={},0
                for _,m in ipairs(rag:GetChildren()) do
                    if m==lp.Character then
                        alive=alive+1
                    elseif m:GetAttribute("KO")==true or (m:GetAttribute("Health") or 1)<=0 then ko[#ko+1]=m
                    else alive=alive+1 end
                end
                local keep=math.max(0,CFG.maxCorpse-alive)
                local remove=math.max(0,#ko-keep)
                for i=1,remove do if ko[i] and ko[i].Parent then ko[i]:Destroy();n=n+1 end end
            end
            local gibs=ws:FindFirstChild("Gibs")
            if gibs then
                local kids=gibs:GetChildren()
                for i=1,math.max(0,#kids-(CFG.maxGibs or 3)) do if kids[i] and kids[i].Parent then kids[i]:Destroy();n=n+1 end end
            end
        end)
        S.cleaned=S.cleaned+n
        if n>0 then S.last="清理"..n.."对象" end
        return n
    end
    function PERF.setAutoClean(on,gap)
        CFG.autoClean=on and true or false
        if gap then CFG.cleanGap=clamp(tonumber(gap) or 5,1,20) end
        return "自动清理="..tostring(CFG.autoClean).." 间隔="..CFG.cleanGap.."s"
    end
    local saved=nil
    local function snapshot()
        saved={gore=Config.Gore and Config.Gore.Level,xray=Config.Gore and Config.Gore.Xray}
        for _,k in ipairs({"Sfx","Music"}) do
            local ok,v=pcall(function() return GS.Get(k) end)
            saved[k]=ok and tonumber(v) or 100
        end
    end
    function PERF.start()
        if S.run then return "已在运行" end
        snapshot()
        S.run=true;S._gen=S._gen+1;local gen=S._gen
        PERF.setGore(CFG.gore);PERF.setFx(CFG.fx)
        pcall(function() if not Q.Perf then Q.SetPerformance(true) end end)
        task.spawn(function()
            while S.run and gen==S._gen do
                if CFG.autoClean then PERF.cleanCorpses() end
                task.wait(CFG.cleanGap)
            end
        end)
        S.last="优化中"
        return "性能优化已启动"
    end
    function PERF.stop()
        S.run=false;S._gen=S._gen+1;S.last="已停"
        if saved then
            pcall(function()
                if saved.gore then Config.Gore.Level=saved.gore end
                if saved.xray~=nil then Config.Gore.Xray=saved.xray end
                BC.SetHidden(saved.gore=="Off" or saved.gore=="Lite")
                GS.Set("Flashes",true);GS.Set("Shake",true)
                GS.Set("Sfx",saved.Sfx or 100);GS.Set("Music",saved.Music or 100)
            end)
        end
        return "已停止"
    end
    function PERF.status()
        return string.format("血腥=%s 特效=%s 清理=%s/%ds 已清=%d 性能模式=%s [%s]",
            CFG.gore,CFG.fx and "开" or "关",CFG.autoClean and "开" or "关",CFG.cleanGap,
            S.cleaned,tostring(Q.Perf),S.last)
    end
    PERF._Q=Q
end

----------------------------------------------------------------------
-- 发布版新增模块：PACK / EQUIP / PROG / UTIL / INFO / BEAUTY
--   全部基于反编译源码确认的 action，零瞎试：
--     OpenPack/PickCard(开包选卡) / Equip+SetLoadout(装备) / BuyTrial+ClaimPrize
--     客户端RenderStep(通用工具) / HUD标签改写(数据美化，纯本地视觉)
--   ★ 转生(Rebirth)已移除：该游戏无此功能
----------------------------------------------------------------------
-- ===== Tab8: 自动开包（消耗存包，攒到包后自动翻卡）=====
local PACK={}
do
    local S={run=false,opened=0,picked=0,last="待机",_gen=0,carry="无包"}
    local CFG={gap=1.2,pickDelay=0.6,maxPick=12}
    local function inv()
        local t={}
        for name,cnt in pairs(PS.state and PS.state.packInv or {}) do
            if (tonumber(cnt) or 0)>0 then t[name]=tonumber(cnt) end
        end
        return t
    end
    local function carryStr()
        local t=inv();local parts={};local total=0
        for name,cnt in pairs(t) do total=total+cnt;parts[#parts+1]=name.."x"..cnt end
        S.carry=total>0 and table.concat(parts," ") or "无包"
        S.total=total
        return S.carry
    end
    -- 开一包：源码确认 OpenPack(packName) -> PickCard(index)
    local function openOne(name)
        local ok=pcall(function() Net.Request:FireServer("OpenPack",name) end)
        if not ok then S.last="开包发送失败:"..name;return false end
        S.opened=S.opened+1;S.last="已开 "..name
        task.wait(CFG.pickDelay)
        -- 自动翻卡：从1开始逐张PickCard，直到UI包界面关闭(IsOpen=false)
        local okPO,PO=pcall(function() return require(lp.PlayerScripts.Client.PackOpening) end)
        local n=0
        while n<CFG.maxPick do
            if okPO and PO and type(PO.IsOpen)=="function" then
                local okO,opened=pcall(function() return PO.IsOpen() end)
                if okO and not opened then break end
            end
            pcall(function() Net.Request:FireServer("PickCard",n+1) end)
            n=n+1;S.picked=S.picked+1
            task.wait(0.25)
        end
        if n>0 then S.last="已开 "..name.." 翻"..n.."张" end
        return true
    end
    local function loop(gen)
        while S.run and S._gen==gen do
            carryStr();local total=S.total or 0
            if total<=0 then S.last="无存包-等待";task.wait(3)
            else
                local t=inv()
                for name,cnt in pairs(t) do
                    for _=1,cnt do
                        if not S.run or S._gen~=gen then break end
                        openOne(name);task.wait(CFG.gap)
                        carryStr()
                    end
                end
            end
        end
    end
    function PACK.start() if S.run then return "已在运行" end S.run=true;S._gen=S._gen+1;task.spawn(loop,S._gen);return "自动开包已启动" end
    function PACK.stop() S.run=false;S._gen=S._gen+1;return "已停止" end
    function PACK.openAllNow()
        carryStr();local total=S.total or 0
        if total<=0 then return "无存包(先去Packs攒包)" end
        local t=inv();local n=0
        for name,cnt in pairs(t) do for _=1,cnt do if openOne(name) then n=n+1 end task.wait(CFG.gap) end end
        return "本次开了"..n.."包"
    end
    function PACK.reset() S.opened=0;S.picked=0;S.last="已重置";return "已重置" end
    function PACK.carry() return carryStr() end
    function PACK.status() return string.format("运行=%s 已开=%d 翻卡=%d 存包=[%s] [%s]",tostring(S.run),S.opened,S.picked,carryStr(),S.last) end
    PACK._S=S;PACK._CFG=CFG
end

-- ===== Tab9: 角色装备（一键Equip已拥有能力 + 三槽loadout）=====
local EQUIP={}
do
    local S={last="待机",equipped="",just="",_gen=0}
    local function owned()
        local t={}
        for i,name in ipairs(PS.state and PS.state.powers or {}) do
            if name and name~="" then t[#t+1]={i=i,name=name} end
        end
        return t
    end
    local function cur() return tostring(PS.state and PS.state.equipped or "None") end
    -- 源码确认流程：Request("SetLoadout", slot, name) + CityHud.Equip(name)
    -- 注意：equipped 是服务端权威字段，客户端改槽后由服务端确认才切换当前角色
    local okset,CH=pcall(function() return require(lp.PlayerScripts.Client.CityHud) end)
    local function doEquip(name)
        local slot=PS.loadout and PS.loadout.open or 1
        local ok=pcall(function() Net.Request:FireServer("SetLoadout",slot,name) end)
        task.wait(0.4)
        if okset and CH and type(CH.Equip)=="function" then pcall(function() CH.Equip(name) end) end
        task.wait(0.6)
        local slots=PS.loadout and PS.loadout.slots
        S.equipped=cur();S.just=name
        S.last="槽"..slot.."设为"..name.."（当前生效="..S.equipped.."，服务端确认后切换）"
        return S.last
    end
    function EQUIP.equip(name) if not name or name=="" then return "名称为空" end return doEquip(name) end
    function EQUIP.equipIndex(i)
        local t=owned();local e=t[tonumber(i) or 0]
        if not e then return "无效序号" end
        return doEquip(e.name)
    end
    function EQUIP.setSlot(slot,name)
        local ok=pcall(function() Net.Request:FireServer("SetLoadout",tonumber(slot) or 1,name) end)
        S.last="设槽"..tostring(slot).."="..tostring(name)
        task.wait(0.6)
        return S.last
    end
    function EQUIP.ownedList()
        local t=owned();local s={}
        for _,e in ipairs(t) do s[#s+1]=e.i..":"..e.name end
        return table.concat(s,"  ")
    end
    function EQUIP.status() return "当前="..cur().." 最近="..S.last end
    EQUIP._S=S;EQUIP._owned=owned;EQUIP._cur=cur
end

-- ===== Tab10: 试炼/领奖（无转生——该游戏无此功能）=====
local PROG={}
do
    local S={last="待机"}
    local function st() return PS.state or {} end
    function PROG.buyTrial(power)
        if not power or power=="" then return "需指定能力名" end
        local ok=pcall(function() Net.Request:FireServer("BuyTrial",power) end)
        task.wait(0.8)
        S.last=ok and ("已买试炼:"..power) or "购买失败"
        return S.last
    end
    function PROG.claimPrize(power)
        local ok=pcall(function() Net.Request:FireServer("ClaimPrize",power) end)
        task.wait(0.6)
        S.last=ok and ("已领奖:"..tostring(power)) or "领奖失败"
        return S.last
    end
    function PROG.cond() local s=st();return "Lv"..tostring(s.level or 0).." 胜"..tostring(s.wins or 0) end
    function PROG.status() return "试炼/领奖 ["..S.last.."]" end
    PROG._S=S
end

-- ===== Tab13: 数据美化（本地改写HUD数值，纯视觉炫耀，不改服务端）=====
--   ★ 只改自己客户端显示，服务端真实数据不变、不影响其他玩家
--   击杀数/Tokens/鸡腿 被游戏每帧刷新 → 用RenderStep常驻压住；
--   钻石是静态标签 → 改一次即持久。
local BEAUTY={}
do
    local RSvc=game:GetService("RunService")
    local CFG={on=false,
        knockouts="999,999", tokens="999.9M", gems="999,999", drumsticks="999,999"}
    local S={bound=false,last="未开启",ticks=0,orig=nil}
    local LABELS={}
    local hbConn=nil
    local function refreshLabels()
        local ch=lp.PlayerGui:FindFirstChild("CityHud")
        if not ch then return end
        local function f(...)
            local o=ch
            for _,n in ipairs({...}) do if o then o=o:FindFirstChild(n) end end
            return o
        end
        LABELS.knockouts=f("Top","Knockouts","Content","Label")
        LABELS.tokens   =f("Top","TokensPill","Content","Label")
        LABELS.gems     =f("Top","GemsPill","Content","Label")
        LABELS.drumsticks=f("Top","DrumsticksPill","Content","Label")
    end
    local function apply()
        for key,lab in pairs(LABELS) do
            if lab then pcall(function() lab.Text=CFG[key] end) end
        end
    end
    -- 游戏HUD用Heartbeat刷新 → 我方Heartbeat后绑定即可覆盖（RenderStep压不住）
    local function step()
        S.ticks=S.ticks+1
        if S.ticks%30==0 then refreshLabels() end
        apply()
    end
    local function start()
        refreshLabels()
        if not S.bound then
            hbConn=RSvc.Heartbeat:Connect(step);S.bound=true
        end
    end
    local function stop()
        if S.bound then
            if hbConn then pcall(function() hbConn:Disconnect() end);hbConn=nil end
            S.bound=false
        end
        -- 恢复打开前记录的真实文本（游戏HUD只在数值变化时刷新，需主动写回）
        for key,lab in pairs(LABELS) do
            if lab and S.orig and S.orig[key]~=nil then pcall(function() lab.Text=S.orig[key] end) end
        end
    end
    function BEAUTY.setOn(v)
        CFG.on=v and true or false
        if CFG.on then
            -- 首次开启记录真实值
            if not S.orig then
                S.orig={}
                refreshLabels()
                for key,lab in pairs(LABELS) do if lab then S.orig[key]=lab.Text end end
            end
            start();S.last="美化开启(本地显示)"
        else
            stop();S.last="已关闭(恢复真实)"
        end
        return S.last
    end
    local function comma(n)
        local s=tostring(math.floor(n)):reverse():gsub("(%d%d%d)","%1,"):gsub(",$","")
        return s:reverse()
    end
    local function pretty(n)
        n=tonumber(n) or 0
        if n>=1e9 then return string.format("%.2fB",n/1e9) end
        if n>=1e7 then return string.format("%.1fM",n/1e6) end
        if n>=1e6 then return string.format("%.2fM",n/1e6) end
        return comma(n)
    end
    function BEAUTY.setVal(key,val)
        if not CFG[key] then return "无效字段" end
        -- 数字输入自动格式化为 K/M/B；字符串原样显示
        CFG[key]=type(val)=="number" and pretty(val) or tostring(val)
        if CFG.on then refreshLabels();apply() end
        return key.."="..CFG[key]
    end
    function BEAUTY.reset()
        CFG.knockouts="999,999";CFG.tokens="999.9M";CFG.gems="999,999";CFG.drumsticks="999,999"
        if CFG.on then apply() end
        return "已恢复默认"
    end
    function BEAUTY.status()
        return "状态="..(CFG.on and "开启" or "关闭").." KO="..CFG.knockouts.." Tokens="..CFG.tokens.." 钻石="..CFG.gems.." 鸡腿="..CFG.drumsticks.." ["..S.last.."]"
    end
    BEAUTY._S=S;BEAUTY._CFG=CFG
end

-- ===== Tab11: 通用工具（无限跳/穿墙/回城/一键满状态）=====
local UTIL={}
do
    local RSvc=game:GetService("RunService")
    local CFG={infJump=false,noclip=false,jumpPower=0}
    local S={jumps=0,last="待机",_gen=0}
    local jumpBound=false
    local noclipBound=false
    local function hum() return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") end
    local function root() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") end
    -- 无限跳：落地/空中时持续JumpRequest
    local function infJumpStep()
        local h=hum();if not h then return end
        if h:GetState()==Enum.HumanoidStateType.Landed or h:GetState()==Enum.HumanoidStateType.Running then
            local ok=pcall(function() h:Jump() end)
            if ok then S.jumps=S.jumps+1 end
        end
    end
    function UTIL.setInfJump(v)
        CFG.infJump=v and true or false
        if CFG.infJump and not jumpBound then
            RSvc:BindToRenderStep("HUB_InfJump",Enum.RenderPriority.Input.Value+1,infJumpStep);jumpBound=true
        elseif not CFG.infJump and jumpBound then
            pcall(function() RSvc:UnbindFromRenderStep("HUB_InfJump") end);jumpBound=false
        end
        return "无限跳="..tostring(CFG.infJump)
    end
    -- 穿墙：RenderStep关闭角色部件碰撞
    local function noclipStep()
        local ch=lp.Character;if not ch then return end
        for _,p in ipairs(ch:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide=false end
        end
    end
    function UTIL.setNoclip(v)
        CFG.noclip=v and true or false
        if CFG.noclip and not noclipBound then
            RSvc:BindToRenderStep("HUB_Noclip",Enum.RenderPriority.Last.Value+1,noclipStep);noclipBound=true
        elseif not CFG.noclip and noclipBound then
            pcall(function() RSvc:UnbindFromRenderStep("HUB_Noclip") end);noclipBound=false
        end
        return "穿墙="..tostring(CFG.noclip)
    end
    function UTIL.setJumpPower(n)
        n=math.max(50,math.min(500,tonumber(n) or 50));CFG.jumpPower=n
        local h=hum();if h then h.JumpPower=n end
        return "跳跃力="..n
    end
    function UTIL.goCity() return MODE.city() end
    function UTIL.reset() UTIL.setInfJump(false);UTIL.setNoclip(false);S.jumps=0;return "通用工具已复位" end
    function UTIL.status() return string.format("无限跳=%s 穿墙=%s 起跳=%d [%s]",tostring(CFG.infJump),tostring(CFG.noclip),S.jumps,S.last) end
    UTIL._S=S;UTIL._CFG=CFG
end

-- ===== Tab12: 数据总览（实时聚合）=====
local INFO={}
do
    local S={last="刷新"}
    local function fmt(n) n=tonumber(n) or 0
        if n>=1e6 then return string.format("%.2fM",n/1e6) end
        if n>=1e3 then return string.format("%.2fK",n/1e3) end
        return tostring(math.floor(n)) end
    local function snapshot()
        local s=PS.state or {}
        local ls=lp:FindFirstChild("leaderstats")
        local koObj=ls and ls:FindFirstChild("KOs")
        return {
            tokens=fmt(s.tokens),gems=fmt(s.gems),coins=fmt(s.Coins and s.Coins() or s.coins),
            drumsticks=fmt(s.drumsticks),kos=fmt(s.knockouts or (koObj and tonumber(tostring(koObj.Value):match("[%d.]+"))) or 0),
            wins=fmt(s.wins),level=tonumber(s.level) or 0,reb=tonumber(s.rebirths) or 0,
            gemsEarned=fmt(s.gemsEarned),timePlayed=tonumber(s.timePlayed) or 0,
            equipped=tostring(s.equipped or "None"),
            mode=MODE.current(),
        }
    end
    function INFO.snap() return snapshot() end
    function INFO.text()
        local d=snapshot()
        return string.format("Tokens:%s  钻石:%s  金币:%s\n火鸡腿:%s  KO:%s  胜场:%s\n等级:%d  累计钻石:%s\n在线:%.1f小时  当前:%s  装备:%s",
            d.tokens,d.gems,d.coins,d.drumsticks,d.kos,d.wins,d.level,d.gemsEarned,d.timePlayed/3600,d.mode,d.equipped)
    end
    function INFO.status() return INFO.text() end
    INFO._S=S
end

----------------------------------------------------------------------
-- Tab5: 角色功能（纯开关，开=增强 关=还原）
----------------------------------------------------------------------
local CHAR={}
do
    local RSvc=game:GetService("RunService")
    local cam=workspace.CurrentCamera
    local C=Config
    -- 默认值（记录游戏原始值，供"还原默认"用）
    local DEF={jump=50,fov=C.Movement.Fov or 70,dodge=75,accel=320,decel=160,stop=90,
        walk=C.Movement.WalkSpeed or 16,sprint=C.Movement.SprintSpeed or 28,
        spin=0,maxzoom=lp.CameraMaxZoomDistance,minzoom=lp.CameraMinZoomDistance}
    local V={} for k,v in pairs(DEF) do V[k]=v end   -- 当前值（滑块调整）
    -- 注意：BindToRenderStep 返回 nil，必须用布尔标志记录绑定状态
    local spinBound,spinAng=false,0   -- 陀螺自转：转速>0时绑定
    local fovBound=false              -- FOV 常驻压住（游戏每帧拉回，必须压）
    local function hum() return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") end
    local function root() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") end
    local function clamp(v,a,b) return math.max(a,math.min(b,v)) end

    -- 无惯性加速：倍率 1x(默认)~8x
    -- ★ 关键：真实速度上限是 Config.Movement.WalkSpeed/SprintSpeed，
    --   MoveFeel 每帧用它覆盖 Humanoid.WalkSpeed，所以必须改这里才明显；
    --   之前只改 Momentum 加速度 → 最高速不变 → 感觉没加速。
    function CHAR.setInertia(mult)
        mult=clamp(mult,1,12);V.inertia=mult
        local M=C.Movement
        M.WalkSpeed=DEF.walk*mult;M.SprintSpeed=DEF.sprint*mult
        local m=C.MoveFeel.Momentum
        m.Accel=DEF.accel*mult;m.Decel=DEF.decel*mult;m.Stop=DEF.stop*mult
        m.Bleed=mult>1 and 0 or 22
        local h=hum();if h then h.WalkSpeed=M.WalkSpeed end
        return "速度倍率="..mult.."x (走="..M.WalkSpeed.." 跑="..M.SprintSpeed..")"
    end
    -- 高跳：JumpPower 直接设（滑块 50~200）
    function CHAR.setJump(v) v=clamp(v,50,200);V.jump=v;local h=hum();if h then h.JumpPower=v end end
    -- 冲刺距离：Dodge.Speed（位移∝Speed，滑块 75~200）
    function CHAR.setDash(v) v=clamp(v,75,200);V.dodge=v;C.Dodge.Speed=v end
    -- 人物旋转：陀螺自转，转速滑块 0~0.3（0=停）
    function CHAR.setSpin(speed)
        speed=clamp(speed,0,0.3);V.spin=speed
        if speed>0 then
            spinAng=0
            if not spinBound then
                RSvc:BindToRenderStep("HUB_Spin",Enum.RenderPriority.Last.Value+100,function()
                    local r=root();if not r then return end
                    spinAng=(spinAng+V.spin)%(math.pi*2)
                    r.CFrame=CFrame.new(r.Position)*CFrame.Angles(0,spinAng,0)
                end)
                spinBound=true
            end
        elseif spinBound then
            pcall(function() RSvc:UnbindFromRenderStep("HUB_Spin") end);spinBound=false
        end
    end
    -- 视野：FOV 滑块 60~120，RenderStep 常驻压住（实测移动中不被拉回）
    function CHAR.setFov(v)
        v=clamp(v,60,120);V.fov=v
        if not fovBound then
            RSvc:BindToRenderStep("HUB_Fov",Enum.RenderPriority.Last.Value+100,function() cam.FieldOfView=V.fov end)
            fovBound=true
        end
    end
    -- 缩放距离：只调缩放最大值，玩家自己双指滑动缩放（不硬推镜头）
    function CHAR.setMaxZoom(v)
        v=clamp(v,20,300);V.maxzoom=v;lp.CameraMaxZoomDistance=v
    end
    function CHAR.setMinZoom(v)
        v=clamp(v,0.5,50);V.minzoom=v;lp.CameraMinZoomDistance=v
    end
    function CHAR.resetFov()
        if fovBound then pcall(function() RSvc:UnbindFromRenderStep("HUB_Fov") end);fovBound=false end
        cam.FieldOfView=DEF.fov
        V.fov=DEF.fov
    end
    function CHAR.allOff()
        CHAR.setInertia(1);CHAR.setJump(DEF.jump);CHAR.setDash(DEF.dodge)
        CHAR.setSpin(0);CHAR.setMaxZoom(DEF.maxzoom);CHAR.setMinZoom(DEF.minzoom)
        CHAR.resetFov()
        return "已还原"
    end
    function CHAR.status()
        return string.format("加速=%.1fx 跳=%.0f 冲刺=%.0f 自转=%.2f 视野=%.0f 缩放上限=%.0f",
            V.inertia or 1,V.jump,V.dodge,V.spin,V.fov,V.maxzoom)
    end
    CHAR._V=V;CHAR._DEF=DEF
end

----------------------------------------------------------------------
-- Tab6: 僵尸模式安全刷（悬停正上方朝下打 + 自动技能 + 免费重开）
--   · 倒地弹窗 ZombieHud/Down 常驻销毁，防挂机叠加卡顿
--   · 绝不调用 Revive（花5 Robux）；倒地→GiveUp→Start 免费重开
--   · 悬停目标正上方 height 米，CFrame.Angles(-π/2) 让拳头命中框朝正下方
--     （僵尸 Reach=4.5/Climb=8，6米高度实测只掉~9HP；贴身打掉血多得多）
--   · 自动技能：读 state.powers[state.power]（能力名）→ 同名 Client 模块 / 9能力别名表
--     ★ 2026-11-29 修复：旧版读 Kit 属性（外观套装名）导致大面积不适配；
--       现按 power 名匹配，实测 Geass/Shrine/Tectonic/EMIYA 全部命中。
--       通用 TapPowers/KitMoves 技能名服务端不认、0伤害，已弃用。
----------------------------------------------------------------------
local ZOMB={}
do
    local Fists=require(lp.PlayerScripts.Client.Fists)
    local cam=workspace.CurrentCamera
    local ws=workspace
    -- ★ 动物类技能走键盘按键：VirtualInputManager + Keybinds 当前键位（支持玩家改键）
    local VIM=game:GetService("VirtualInputManager")
    local KB=nil; pcall(function() KB=require(game.ReplicatedStorage.Shared.Keybinds) end)
    local CFG={height=6,useSkill=true,cleanPopup=true,swing=0.4,release=0.15,skillGap=0.15,
        skillCheck=0.1,roleCheck=0.8}
    local S={run=false,kills=0,hits=0,skills=0,downs=0,restarts=0,popups=0,target=nil,last="待机",_gen=0,skillSet="无",isAnimal=false}
    -- 动物类按键触发：从 Keybinds 动态读当前键码，press=按下 delay 后松开（模仿人手）
    local keyLast={}
    local function keyPress(action,dur)
        local now=os.clock()
        if (keyLast[action] or 0)+0.35>now then return false end  -- 节流：同技能最短0.35s，避免狂按
        local kc=nil
        pcall(function() if KB then kc=KB.Key(action) end end)
        if not kc then return false end
        keyLast[action]=now
        pcall(function()
            VIM:SendKeyEvent(true,kc,false,game)
            task.delay(dur or 0.12,function() pcall(function() VIM:SendKeyEvent(false,kc,false,game) end) end)
        end)
        return true
    end
    ZOMB._S=S;ZOMB._CFG=CFG
    -- 通用技能探测（2026-11-29 二次修复）：
    --   ★ 字段真相（反编译 + 客户端实测确认）：
    --     equipped     = 当前真正装备的能力，与屏幕技能栏完全一致（如 Tectonic→Cataclysm/Throw/Wave）
    --     Kit          = 角色外观套装名（如 Anti-Magic），非技能模块
    --     powers[power]= 静态48能力列表的第 N 项（power=10 恒为 Geass），与当前角色无关！
    --   ★ 上次误读 powers[power]→Geass，放的技能与屏幕技能栏(Tectonic)不符 → 用户看到"没用技能"。
    --   正确：优先读 equipped → 同名模块/别名表 Press()；Kit、power 仅兜底。
    --   48 能力中 39 个有同名 Client 模块，另 9 个走 ALIAS 别名表（源码确认）。
    --   实测：Tectonic→Cataclysm(21伤)/Throw/Wave；Geass→Hysteria/Kneel/Mesmerize 均适配。
    local SKILLS={}
    -- 9 个无同名模块的能力 → 真实模块（反编译源码确认）
    local ALIAS={
        EMIYA="BladeWorks",                 -- Kits.EMIYA in BladeWorks
        Arthur="Excalibur",                 -- Dashes.Arthur -> Excalibur
        ["Anti-Magic"]="Asta",              -- Dashes["Anti-Magic"] -> Asta
        Magic="Wizard",
        ["Conqueror's Haki"]="ConquerorHaki",
        Chainsaw="Chains",
        ["Deep Fryer"]="DeepFryer",
        ["Zero Gravity"]="ZeroGravity",
        ["Void Eyes"]="Void",
    }
    -- 名字归一化：剥离空格/标点并小写（"Mecha Spider"→"mechaspider"），解决带空格能力名匹配不到 Client 模块
    local function normName(x) return (tostring(x or ""):gsub("[^%w]",""):lower()) end
    local MODIDX=nil
    local function normFind(PC,name)
        -- 三级匹配：① 原精确名 ② ALIAS 别名 ③ 归一化名（含 Moves 兜底）
        local function tryLoad(n)
            local m=PC:FindFirstChild(n)
            if not m then return nil end
            local ok,mod=pcall(function() return require(m) end)
            if ok and type(mod)=="table" then
                local keys={}
                for k,v in pairs(mod) do
                    if type(v)=="table" and type(v.Press)=="function" and type(v.Cooldown)=="function" then
                        keys[#keys+1]={k=tostring(k),obj=v}
                    end
                end
                if #keys>0 then table.sort(keys,function(a,b) return a.k<b.k end) return keys,n end
            end
            return nil
        end
        local keys,used=tryLoad(ALIAS[name] or name)
        if keys then return keys,used end
        keys,used=tryLoad(name)
        if keys then return keys,used end
        if not MODIDX then
            MODIDX={}
            for _,m in ipairs(PC:GetChildren()) do
                if m:IsA("ModuleScript") then local k=normName(m.Name);if not MODIDX[k] then MODIDX[k]=m.Name end end
            end
        end
        local nk=normName(name)
        local real=MODIDX[nk]
        if real then keys,used=tryLoad(real);if keys then return keys,used end end
        local mv=MODIDX[nk.."moves"]
        if mv then keys,used=tryLoad(mv);if keys then return keys,used end end
        return nil,nil
    end
    local function detectSkills()
        local PC=lp.PlayerScripts.Client
        local st=PS.state or {}
        -- ★ 当前角色 = equipped（与屏幕技能栏一致）；Kit、静态power 仅兜底
        local equipped=tostring(st.equipped or "")
        local kit=tostring(lp.Character and lp.Character:GetAttribute("Kit") or "")
        local animalKit=tostring(lp.Character and lp.Character:GetAttribute("AnimalKit") or "")
        -- ★ 动物类（Tyrannosaurus 等）：无独立 Client 技能模块，但屏幕有 MOVE1/2/3 按钮，
        --   技能走键盘 E/F/R（Keybinds.Key），由 VirtualInputManager 触发，服务端认。
        --   实测 AnimalRexRoarBreath/Blast、Gore 反馈 → 动物类技能可用，走按键路径。
        S.isAnimal=(animalKit~="" and animalKit~="nil" and animalKit~="None")
        local list={};local used=""
        if S.isAnimal then
            -- 动物类：读取当前角色实际拥有的 MOVE 按钮（最多3个），构造按键技能条目
            local tb=lp.PlayerGui:FindFirstChild("TouchButtons")
            local tb2=tb and tb:FindFirstChild("TouchButtons")
            local n=0
            for i=1,3 do
                local btn=tb2 and tb2:FindFirstChild("MOVE"..i)
                local label=btn and btn:FindFirstChild("MoveName")
                local nm=label and label.Text or ""
                if nm~="" then
                    n=n+1
                    list[#list+1]={obj=nil,label=nm,keyAction="Move"..i,key=true}
                end
            end
            used=animalKit.."/键盘"
        else
            -- ★ equipped/Kit 才是"当前真正装备的角色"；powers[power] 是静态列表(与当前角色无关)，
            --   绝不可兜底——否则 equipped=None 时误报技能组，Press 被服务端拒绝 = "检测到技能组不用技能"。
            local cand={};local function addc(n) if n and n~="" and n~="None" then cand[#cand+1]=n end end
            addc(equipped);addc(kit)
            for _,nm in ipairs(cand) do
                local keys,u=normFind(PC,nm)
                if keys then
                    for _,e in ipairs(keys) do list[#list+1]={obj=e.obj,label=e.k} end
                    used=u;break
                end
            end
        end
        SKILLS=list
        -- 复合角色签名：equipped/power/能力名/Kit/AnimalKit/角色模型 任一变化即视为换角色
        local st2=PS.state or {}
        S.lastEquipped=equipped
        S.lastSig=equipped.."|"..tostring(st2.power or "").."|"..kit.."|"..animalKit.."|"..tostring(lp.Character or "")
        -- 动物类用真实 AnimalKit 名显示（equipped 在换动物后可能滞后），技能名取屏幕实时 MOVE 按钮
        local shown=S.isAnimal and animalKit or equipped
        S.skillSet=(#list>0) and (shown.."/"..used.."("..#list.."技能)")
            or ((shown=="" or shown=="None") and "未装备角色(无技能)" or (shown.."无适配技能"))
        return list
    end
    detectSkills()
    -- ★ 常驻重检：不依赖僵尸刷是否运行，换角色立即重匹配技能集。
    --   切换角色瞬间 equipped 会短暂为 None（误判"无技能"），故 sig 变化后延迟复检一次纠正。
    task.spawn(function()
        while lp.Parent~=nil do
            if not getgenv()._HUB or getgenv()._HUB.zomb~=ZOMB then break end  -- 脚本重载后旧线程退出
            local st=PS.state or {}
            local eq=tostring(st.equipped or "")
            local kit=tostring(lp.Character and lp.Character:GetAttribute("Kit") or "")
            local animalKit=tostring(lp.Character and lp.Character:GetAttribute("AnimalKit") or "")
            local sig=eq.."|"..tostring(st.power or "").."|"..kit.."|"..animalKit.."|"..tostring(lp.Character or "")
            if sig~=S.lastSig then
                detectSkills()
                if eq=="" or eq=="None" then
                    task.wait(0.5)  -- 角色加载延迟，复检纠正瞬时误判
                    detectSkills()
                end
            end
            task.wait(CFG.roleCheck)
        end
    end)
    local function state() return tostring(lp:GetAttribute("ZombieState")) end
    local function torso(m) return m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) end
    local function root() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") end
    -- 关掉倒地弹窗（showDown 在 ZombieHud 下建的 "Down" Frame）
    local function closePopup()
        local zh=lp.PlayerGui:FindFirstChild("ZombieHud")
        if zh then local d=zh:FindFirstChild("Down");if d then d:Destroy();S.popups=S.popups+1;return true end end
        return false
    end
    local function nearest()
        local r=root();local rag=ws:FindFirstChild("Ragdolls");if not r or not rag then return end
        local best,bd=nil,9999
        for _,m in ipairs(rag:GetChildren()) do
            if m:GetAttribute("Kind")=="Zombie" and (m:GetAttribute("Health") or 0)>0 then
                local t=torso(m);if t then local d=(t.Position-r.Position).Magnitude if d<bd then best,bd=m,d end end
            end
        end
        return best
    end
    -- 技能 Fire 在 Ability.Press 内经 task.delay(Release/Speed) 延迟执行，且 Fire 内部用
    -- Aim.Pick 从"屏幕中心/鼠标位置"投影选目标；延迟窗口内相机若偏离，Pick 返回 nil →
    -- 服务端拒绝 → 表现为"检测到技能组但不用技能"。故 Press 后持续保持瞄准覆盖该窗口。
    local function aimHold(tp,dur)
        local untilT=os.clock()+(dur or 0.5)
        task.spawn(function()
            while os.clock()<untilT do
                pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,tp) end)
                task.wait(0.03)
            end
        end)
    end
    local function castSkills(tp)
        if not CFG.useSkill or #SKILLS==0 then return end
        pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,tp) end)
        if S.isAnimal then
            -- 动物类：技能走键盘按键（E/F/R），无需 Pick 目标，直接依次按
            for _,sk in ipairs(SKILLS) do
                aimHold(tp,0.3)
                if keyPress(sk.keyAction,CFG.release) then
                    S.skills=S.skills+1;S.last="技能:"..sk.label
                end
                task.wait(CFG.skillGap)
            end
            return
        end
        for _,sk in ipairs(SKILLS) do
            local o=sk.obj
            local ok,cd=pcall(function() return o.Cooldown() end)
            if ok and (not cd or cd<=0) then
                aimHold(tp,0.5)  -- 覆盖 Fire 延迟窗口，保证 Pick 命中目标
                pcall(function() o.Press() end)
                S.skills=S.skills+1;S.last="技能:"..sk.label
                task.wait(CFG.skillGap)
                pcall(function() o.Release() end)
            end
        end
    end
    -- 倒地处理：不花 Robux，关弹窗 + GiveUp + 免费重开
    local function onDown()
        S.downs=S.downs+1;S.last="倒地→免费重开"
        closePopup()
        pcall(function() Net.Request:FireServer("ZombieMode","GiveUp") end)
        task.wait(2);closePopup()
        pcall(function() Net.Request:FireServer("ZombieMode","Start") end)
        S.restarts=S.restarts+1;task.wait(2)
    end
    function ZOMB.start()
        if S.run then return "已在运行" end
        detectSkills()  -- 每次启动按当前 equipped 角色重新匹配技能组
        S.run=true;S._gen=S._gen+1
        local gen=S._gen
        if ws:GetAttribute("ZombieMode")~=true then
            pcall(function() Net.Request:FireServer("ZombieMode","Start") end)
            S.restarts=S.restarts+1;task.wait(2)
        end
        -- 常驻线程1：销毁倒地弹窗（防叠加卡顿）
        task.spawn(function()
            while S.run and gen==S._gen do
                if CFG.cleanPopup then closePopup() end
                task.wait(0.2)
            end
        end)
        -- 常驻线程2：悬停正上方 + 朝下（LookVector.Y=-1）
        task.spawn(function()
            while S.run and gen==S._gen do
                local m=S.target
                if m and m.Parent then
                    local tt=torso(m);local r=root()
                    if tt and r then
                        pcall(function()
                            r.CFrame=CFrame.new(tt.Position+Vector3.new(0,CFG.height,0))*CFrame.Angles(-math.pi/2,0,0)
                        end)
                    end
                end
                task.wait(0.03)
            end
        end)
        -- 常驻线程3：自动重检当前角色技能（复合签名变化即重匹配）
        task.spawn(function()
            while S.run and gen==S._gen do
                local st=PS.state or {}
                local eq=tostring(st.equipped or "")
                local kit=tostring(lp.Character and lp.Character:GetAttribute("Kit") or "")
                local sig=eq.."|"..tostring(st.power or "").."|"..kit.."|"..tostring(lp.Character or "")
                if sig~=S.lastSig then detectSkills() end
                task.wait(CFG.roleCheck)
            end
        end)
        -- 常驻线程4：高频技能CD检测，就绪立即释放（不跟出拳慢循环，降低触发延迟）
        task.spawn(function()
            while S.run and gen==S._gen do
                if CFG.useSkill and #SKILLS>0 then
                    local m=S.target
                    local tp=m and m.Parent and torso(m)
                    if tp then
                        pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,tp.Position) end)
                        if S.isAnimal then
                            -- 动物类：走键盘按键（E/F/R），由 CD 节流避免狂按
                            for _,sk in ipairs(SKILLS) do
                                if keyPress(sk.keyAction,CFG.release) then
                                    S.skills=S.skills+1;S.last="技能:"..sk.label
                                end
                                task.wait(CFG.skillGap)
                            end
                        else
                            for _,sk in ipairs(SKILLS) do
                                local o=sk.obj
                                local ok,cd=pcall(function() return o.Cooldown() end)
                                if ok and (not cd or cd<=0) then
                                    aimHold(tp.Position,0.5)
                                    pcall(function() o.Press() end)
                                    S.skills=S.skills+1;S.last="技能:"..sk.label
                                    task.wait(CFG.skillGap)
                                    pcall(function() o.Release() end)
                                end
                            end
                        end
                    end
                end
                task.wait(CFG.skillCheck)
            end
        end)
        -- 主循环：锁定一个目标连续打（KO才换），避免每拳换目标导致效率暴跌
        task.spawn(function()
            while S.run and gen==S._gen do
                task.wait(0.05)
                -- 模式掉了自动重进
                if ws:GetAttribute("ZombieMode")~=true then
                    S.last="重进模式";S.target=nil
                    pcall(function() Net.Request:FireServer("ZombieMode","Start") end)
                    S.restarts=S.restarts+1;task.wait(2)
                end
                if state()=="Down" then
                    S.target=nil;onDown()
                elseif state()=="Up" then
                    -- 锁定目标：只在目标失效/KO时才重选
                    local m=S.target
                    if not (m and m.Parent and (m:GetAttribute("Health") or 0)>0 and not m:GetAttribute("KO")) then
                        m=nearest();S.target=m
                    end
                    if m then
                        local tt=torso(m);local r=root()
                        if tt and r then
                            -- 悬停线程负责跟随定位；这里补一次确保即时
                            r.CFrame=CFrame.new(tt.Position+Vector3.new(0,CFG.height,0))*CFrame.Angles(-math.pi/2,0,0)
                            castSkills(tt.Position)
                            Fists.Press();task.wait(CFG.swing);Fists.Release();task.wait(CFG.release)
                            S.hits=S.hits+1;S.last="锁定打"
                        end
                    else
                        task.wait(0.3);S.last="等刷怪"
                    end
                else
                    task.wait(0.2)
                end
                S.kills=tonumber(ws:GetAttribute("ZombieKills")) or S.kills
            end
        end)
        return "僵尸安全刷已启动"
    end
    function ZOMB.stop() S.run=false;S._gen=S._gen+1;S.target=nil;pcall(function() Fists.Release() end);S.last="已停止";return "已停止" end
    function ZOMB.detect() detectSkills();return S.skillSet end
    function ZOMB.reset() S.kills=0;S.hits=0;S.skills=0;S.downs=0;S.restarts=0;S.popups=0;return "已重置" end
    function ZOMB.setHeight(n) CFG.height=math.max(4,math.min(10,tonumber(n) or 6));return "悬停高度="..CFG.height end
    function ZOMB.setSkill(v)
        if v and #SKILLS==0 then detectSkills() end
        CFG.useSkill=v and true or false;return "自动技能="..tostring(CFG.useSkill).." 技能数="..#SKILLS
    end
    function ZOMB.setSkillCheck(n) CFG.skillCheck=math.max(0.05,math.min(1,tonumber(n) or 0.1));return "技能检测间隔="..CFG.skillCheck.."s" end
    function ZOMB.setRoleCheck(n) CFG.roleCheck=math.max(0.2,math.min(5,tonumber(n) or 0.8));return "角色重检间隔="..CFG.roleCheck.."s" end
    function ZOMB.setPopupClean(v) CFG.cleanPopup=v and true or false;return "关弹窗="..tostring(CFG.cleanPopup) end
    function ZOMB.status()
        return string.format("运行=%s 击倒=%d 出拳=%d 技能=%d 倒地=%d 重开=%d 关窗=%d 高度=%dm 技能集=%s 检测=%.2f/%.1fs 波次=%s 剩余=%s 状态=%s [%s]",
            tostring(S.run),S.kills,S.hits,S.skills,S.downs,S.restarts,S.popups,CFG.height,S.skillSet,CFG.skillCheck,CFG.roleCheck,
            tostring(ws:GetAttribute("ZombieWave")),tostring(ws:GetAttribute("ZombieLeft")),state(),S.last)
    end
end

----------------------------------------------------------------------
-- Tab14: 自动攻击（原地光环，范围内的人偶和僵尸持续受伤害；不切模式、不追踪）
--   机制：反编译确认客户端上报 M1Hits 有服务端校验（伪造/超距 = 0 伤）。
--   原地攻击：不传送、不追踪、不压位；玩家站原地，对范围内每只目标上报一次合法命中。
--   服务端按"玩家到目标躯干距离"校验：约 3m 内稳定掉伤（实测 9 伤/次），超过 ~8m 记 0 伤。
--   故 UI 半径上限收到 10m、有效射程标 3m，与服务端校验一致；人偶/僵尸通用。
----------------------------------------------------------------------
local AURA={}
do
    -- 自动攻击：人站原地，不传送、不追踪、不压位；半径内的人偶和僵尸一律自动打。
    -- 机制：对范围内敌人上报 M1Hits 命中，服务端按"玩家到目标距离"校验并扣血。
    -- 实测铁证：原地不动上报 2m/3.3m 目标 → 各掉 9 伤；8.4m/14.4m → 0 伤（距离校验）。
    -- 合法时序：M1(随机counter) 建立出拳事件 → 短延迟 → M1Hits(同counter, 命中部位列表)。
    -- 敌人判定：人偶 / 僵尸都在 workspace.Ragdolls，以 KO/Loose 为存活准绳，不苛求 Health 属性。
    local ws=workspace
    local cam=workspace.CurrentCamera
    local CFG={radius=3,interval=0.2,useSkill=false,useFist=true,skillCheck=0.1,roleCheck=0.8}
    local S={on=false,hits=0,skills=0,kills=0,_gen=0,last="待机",inRange=0,err=""}
    local SKILLS={}
    local ALIAS={EMIYA="BladeWorks",Arthur="Excalibur",["Anti-Magic"]="Asta",Magic="Wizard",
        ["Conqueror's Haki"]="ConquerorHaki",Chainsaw="Chains",["Deep Fryer"]="DeepFryer",
        ["Zero Gravity"]="ZeroGravity",["Void Eyes"]="Void"}
    AURA._S=S;AURA._CFG=CFG
    local function root() return lp.Character and lp.Character:FindFirstChild("HumanoidRootPart") end
    local function torso(m) return m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) end
    local function normName(x) return (tostring(x or ""):gsub("[^%w]",""):lower()) end
    local MODIDX=nil
    local function normFind(name)
        local PC=lp.PlayerScripts.Client
        local function tryLoad(n)
            local m=PC:FindFirstChild(n);if not m then return nil end
            local ok,mod=pcall(function() return require(m) end)
            if ok and type(mod)=="table" then
                local keys={}
                for k,v in pairs(mod) do
                    if type(v)=="table" and type(v.Press)=="function" and type(v.Cooldown)=="function" then
                        keys[#keys+1]={k=tostring(k),o=v}
                    end
                end
                if #keys>0 then table.sort(keys,function(a,b)return a.k<b.k end) return keys end
            end
            return nil
        end
        local keys=tryLoad(ALIAS[name] or name);if keys then return keys end
        keys=tryLoad(name);if keys then return keys end
        if not MODIDX then
            MODIDX={}
            for _,m in ipairs(PC:GetChildren()) do
                if m:IsA("ModuleScript") then local k=normName(m.Name);if not MODIDX[k] then MODIDX[k]=m.Name end end
            end
        end
        local nk=normName(name)
        keys=MODIDX[nk] and tryLoad(MODIDX[nk]);if keys then return keys end
        local mv=MODIDX[nk.."moves"];keys=mv and tryLoad(mv);if keys then return keys end
        return nil
    end
    local function detect()
        local st=PS.state or {}
        local eq=tostring(st.equipped or "")
        local kit=tostring(lp.Character and lp.Character:GetAttribute("Kit") or "")
        -- ★ 只认 equipped/Kit（当前装备角色）；powers[power] 静态列表不可兜底，否则未装备时误报技能组
        local cand={};local function addc(n) if n and n~="" and n~="None" then cand[#cand+1]=n end end
        addc(eq);addc(kit)
        local list={}
        for _,nm in ipairs(cand) do
            local keys=normFind(nm)
            if keys then
                for _,e in ipairs(keys) do list[#list+1]={obj=e.o,label=e.k} end
                break
            end
        end
        SKILLS=list
        S.lastEquipped=eq
        -- 复合角色签名：equipped/power/能力名/Kit/角色模型 任一变化即视为换角色
        S.lastSig=eq.."|"..tostring(st.power or "").."|"..kit.."|"..tostring(lp.Character or "")
        S.last=((eq=="" or eq=="None") and "未装备角色(无技能)" or ("技能集:"..eq.."("..#list..")"))
        return list
    end
    -- 一次自动攻击脉冲：原地不动，对范围内全部目标（人偶/僵尸）上报命中（服务端按距离扣血）
    local function pulse()
        local r=root()
        if not r then S.inRange=0;return 0 end
        local rag=ws:FindFirstChild("Ragdolls")
        if not rag then S.inRange=0;return 0 end
        local hits={};local cnt=0
        for _,m in ipairs(rag:GetChildren()) do
            if m:IsA("Model") and not m:GetAttribute("KO") and not m:GetAttribute("Loose")
               and m:GetAttribute("Kind")~="Villain" then
                local hp=m:GetAttribute("Health")
                -- 城市 ragdoll 部分无 Health 属性：有则要求>0，无则按 KO/Loose 判活
                local alive=(type(hp)~="number") or (hp>0)
                if alive then
                    local t=torso(m)
                    if t then
                        local d=(t.Position-r.Position).Magnitude
                        if d<=CFG.radius then
                            cnt=cnt+1
                            hits[#hits+1]={p=t,r=math.random()}
                        end
                    end
                end
            end
        end
        S.inRange=cnt
        if #hits==0 then return 0 end
        if CFG.useFist then
            -- 合法上报时序：M1 建 counter → 延迟 → M1Hits 带同 counter 报命中部位
            local counter=math.random(100000,999999)
            local okM1=pcall(function() Net.M1:FireServer(1,counter) end)
            task.wait(0.06)
            local okHits=pcall(function() Net.M1Hits:FireServer(counter,hits) end)
            if okM1 and okHits then S.hits=S.hits+#hits end
        end
        return #hits
    end
    function AURA.start()
        if S.on then return "自动攻击已在运行" end
        if ZOMB and ZOMB._S and ZOMB._S.run then return "请先关闭僵尸刷(两者会抢目标)" end
        task.spawn(detect)   -- 技能探测放后台，不阻塞开环（伤害来自M1Hits，与技能无关）
        S.on=true;S._gen=S._gen+1;local gen=S._gen
        -- 自动重检当前角色技能（复合签名变化即重匹配）
        task.spawn(function()
            while S.on and gen==S._gen do
                local st=PS.state or {}
                local eq=tostring(st.equipped or "")
                local kit=tostring(lp.Character and lp.Character:GetAttribute("Kit") or "")
                local sig=eq.."|"..tostring(st.power or "").."|"..kit.."|"..tostring(lp.Character or "")
                if sig~=S.lastSig then detect() end
                task.wait(CFG.roleCheck)
            end
        end)
        -- 高频技能CD检测，就绪立即释放（技能 Fire 内部靠 Aim.Pick 从屏幕中心选目标，
        -- 必须先把相机对准敌人并在 Fire 延迟窗口内保持，否则 Pick 返回 nil → 服务端拒绝）
        task.spawn(function()
            while S.on and gen==S._gen do
                if CFG.useSkill and #SKILLS>0 then
                    -- 找范围内最近敌人作为瞄准点
                    local r=root();local aimPt=nil
                    if r then
                        local rag=ws:FindFirstChild("Ragdolls")
                        local best,bd=nil,math.huge
                        if rag then for _,m in ipairs(rag:GetChildren()) do
                            if m:IsA("Model") and m:GetAttribute("KO")~=true and m:GetAttribute("Loose")~=true then
                                local t=torso(m)
                                if t then local d=(t.Position-r.Position).Magnitude;if d<bd then bd=d;best=t end end
                            end
                        end end
                        if best then aimPt=best.Position end
                    end
                    if aimPt then
                        pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,aimPt) end)
                    end
                    for _,sk in ipairs(SKILLS) do
                        local ok,cd=pcall(function() return sk.obj.Cooldown() end)
                        if ok and (not cd or cd<=0) then
                            if aimPt then
                                local untilT=os.clock()+0.5
                                task.spawn(function()
                                    while os.clock()<untilT and gen==S._gen do
                                        pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,aimPt) end)
                                        task.wait(0.03)
                                    end
                                end)
                            end
                            pcall(function() sk.obj.Press() end)
                            task.wait(0.05)
                            pcall(function() sk.obj.Release() end)
                            S.skills=S.skills+1
                        end
                    end
                end
                task.wait(CFG.skillCheck)
            end
        end)
        task.spawn(function()
            while S.on and gen==S._gen do
                local ok,e=pcall(pulse)
                if not ok then S.err=tostring(e):sub(1,50) end
                task.wait(CFG.interval)
            end
        end)
        S.last="自动攻击已启动(原地R="..CFG.radius..")"
        return S.last
    end
    function AURA.stop()
        S.on=false;S._gen=S._gen+1;S.last="已停止";return "已停止"
    end
    function AURA.setRadius(n) CFG.radius=math.max(2,math.min(10,tonumber(n) or 3));return "半径="..CFG.radius end
    function AURA.setInterval(n) CFG.interval=math.max(0.12,math.min(2,tonumber(n) or 0.2));return "间隔="..CFG.interval end
    function AURA.setSkill(v)
        if v and #SKILLS==0 then detect() end
        CFG.useSkill=v and true or false;return "技能辅助="..tostring(CFG.useSkill).." 技能数="..#SKILLS
    end
    function AURA.setSkillCheck(n) CFG.skillCheck=math.max(0.05,math.min(1,tonumber(n) or 0.1));return "技能检测间隔="..CFG.skillCheck.."s" end
    function AURA.setRoleCheck(n) CFG.roleCheck=math.max(0.2,math.min(5,tonumber(n) or 0.8));return "角色重检间隔="..CFG.roleCheck.."s" end
    function AURA.setFist(v) CFG.useFist=v and true or false;return "自动攻击="..tostring(CFG.useFist) end
    function AURA.setHeight(n) return "原地自动攻击，无需悬停" end
    function AURA.detect() return detect() end
    function AURA.status()
        return string.format("运行=%s 半径=%dm(有效约3m) 范围内=%d 命中=%d 技能=%d 检测=%.2f/%.1fs [%s]%s",
            tostring(S.on),CFG.radius,S.inRange,S.hits,S.skills,CFG.skillCheck,CFG.roleCheck,S.last,
            S.err~="" and (" ERR:"..S.err) or "")
    end
end

----------------------------------------------------------------------
-- BOSS：自动打 Boss（Villain / MaxHealth>1000，独立 ragdoll）
--   反编译 VillainConfig + 实测确认：
--   · Boss = workspace.Ragdolls 里 Villain=true 或 MaxHealth>1000 的 Model，只有 Torso
--   · 普通出拳(Fists.Press/Release + Aim.Face)对 Boss 有效（实测每拳掉 ~7~25 伤）
--   · Boss 永不 KO（Steadfast），靠 Health<=0 判定死亡；死后服务端自动重刷
--   · Boss 战有 Leash 会把玩家拉回（传3m→1s后22m），但 Boss 会主动靠近；
--     故周期性重新传送贴身 + 持续出拳，22m 外实测也能命中（判定宽松）
--   · Boss 种类：Tyrant/Umbrax 2400、Thor/Volkar 2400、Paragon 2240、Gojo 2160、Batman 2000
----------------------------------------------------------------------
local BOSS={}
do
    local Fists=require(lp.PlayerScripts.Client.Fists)
    local Aim=require(lp.PlayerScripts.Client.Aim)
    local cam=workspace.CurrentCamera
    local VIM=game:GetService("VirtualInputManager")
    local KB=nil;pcall(function() KB=require(game.ReplicatedStorage.Shared.Keybinds) end)
    local CFG={
        distance=2.5,       -- 传送到 Boss 旁的距离(m)
        autoTp=true,        -- 周期传送贴身(对抗 Leash 拉回)
        tpEvery=1.5,        -- 重新贴身间隔(s)
        swingWait=0.38,     -- 出拳间隔(s)
        releaseWait=0.12,   -- 松拳后等待(s)
        maxRange=3000,      -- Boss 搜索范围(几乎全图)
        useSkill=true,      -- 自动使用当前角色技能
        skillGap=0.12,      -- 技能释放间隔(s)
        lowHP=20,           -- 血量<=此值自动逃跑
        fleeHP=120,         -- 回血到此值才回去继续打
        autoFlee=true,      -- 低血自动逃跑开关
        safePos=Vector3.new(1,5,-4),  -- 安全点(出生点附近,离Boss约900m)
    }
    local S={on=false,running=false,hits=0,kills=0,damage=0,hpNow=0,hpMax=0,
        target="",last="待机",phase="待机",_gen=0,tpAt=0,noDmg=0,
        myHP=0,fleeCount=0,fleeing=false,skills=0,skillSet="无",isAnimal=false}
    local SKILLS={}   -- 复用 AURA 探测出的技能表({obj,label})
    local keyLast={}
    local function keyPress(action,dur)
        local kc=nil;pcall(function() if KB then kc=KB.Key(action) end end)
        if not kc then return false end
        local t=os.clock()
        if (keyLast[action] or 0)+0.35>t then return false end
        keyLast[action]=t
        pcall(function()
            VIM:SendKeyEvent(true,kc,false,game)
            task.delay(dur or 0.12,function() pcall(function() VIM:SendKeyEvent(false,kc,false,game) end) end)
        end)
        return true
    end
    local function myHum() return lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") end
    local function getBoss()
        local rag=workspace:FindFirstChild("Ragdolls")
        if not rag then return nil end
        local best,bd=nil,math.huge
        local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        for _,m in ipairs(rag:GetChildren()) do
            if m:IsA("Model") then
                local vil=m:GetAttribute("Villain")==true
                local mh=tonumber(m:GetAttribute("MaxHealth")) or 0
                if vil or mh>1000 then
                    local hp=tonumber(m:GetAttribute("Health"))
                    if hp and hp>0 then
                        local t=m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")
                        if t then
                            local d=(root and (t.Position-root.Position).Magnitude) or 0
                            if d<bd then bd=d;best=m end
                        end
                    end
                end
            end
        end
        return best
    end
    local function torsoOf(m) return m and (m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) end
    local function detectSkills()
        -- 优先复用 AURA 已探测的技能表（普通能力模块 Press/Cooldown）
        local ok,list=pcall(function() return AURA.detect() end)
        S.isAnimal=false
        if ok and type(list)=="table" and #list>0 then
            SKILLS=list;S.skillSet=tostring(AURA._S.last or "已探测")
            return
        end
        -- 动物类：MOVE1/2/3 = 键盘 E/F/R（Keybinds 当前键位）
        local ch=lp.Character
        local animalKit=ch and ch:GetAttribute("AnimalKit")
        if animalKit and animalKit~="" then
            S.isAnimal=true
            SKILLS={{label="MOVE1",key="Move1"},{label="MOVE2",key="Move2"},{label="MOVE3",key="Move3"}}
            S.skillSet=animalKit.."/键盘(3)"
        else
            SKILLS={};S.skillSet="无技能"
        end
    end
    local function castSkills(aimPt)
        if not CFG.useSkill or #SKILLS==0 then return end
        if aimPt then pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,aimPt) end) end
        if S.isAnimal then
            for _,sk in ipairs(SKILLS) do keyPress(sk.key,0.12) end
        else
            for _,sk in ipairs(SKILLS) do
                local ok,cd=pcall(function() return sk.obj.Cooldown() end)
                if ok and (not cd or cd<=0) then
                    if aimPt then
                        local untilT=os.clock()+0.4
                        task.spawn(function()
                            while os.clock()<untilT do
                                pcall(function() cam.CFrame=CFrame.lookAt(cam.CFrame.Position,aimPt) end)
                                task.wait(0.03)
                            end
                        end)
                    end
                    pcall(function() sk.obj.Press() end)
                    task.wait(0.05)
                    pcall(function() sk.obj.Release() end)
                    S.skills=S.skills+1
                end
            end
        end
    end
    local function loop(gen)
        while S.on and gen==S._gen do
            -- 低血检测：优先于一切战斗动作
            local hum=myHum()
            local myHP=hum and hum.Health or 0
            S.myHP=myHP
            if CFG.autoFlee and S.on and myHP>0 and myHP<=CFG.lowHP and not S.fleeing then
                S.fleeing=true;S.fleeCount=S.fleeCount+1
                S.phase="逃跑";S.last="血量低("..math.floor(myHP)..")→传送安全点"
                pcall(function() Fists.Release() end)
                local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                if root then pcall(function() root.CFrame=CFrame.new(CFG.safePos) end) end
            end
            if S.fleeing then
                -- 等回血到阈值
                if myHP>=CFG.fleeHP or myHP<=0 then
                    S.fleeing=false
                    S.last=myHP<=0 and "角色倒地-等待复活" or "回血至"..math.floor(myHP).."→回去打Boss"
                    task.wait(1)
                else
                    S.phase="回血中"
                    task.wait(0.5)
                end
            end
            if not S.fleeing and S.on and gen==S._gen then
                local m=getBoss()
                if not m then
                    S.phase="等待刷新";S.target="";S.hpNow=0;S.hpMax=0
                    S.last="附近无 Boss，等待自动刷新"
                    task.wait(2)
                else
                    S.phase="战斗";S.target=m.Name
                    S.hpMax=tonumber(m:GetAttribute("MaxHealth")) or 0
                    local t=torsoOf(m)
                    if not t then task.wait(0.5) else
                        -- 周期贴身：Leash 会把玩家拉回，定期重新传送到 Boss 旁
                        local tm=os.clock()
                        if CFG.autoTp and tm-S.tpAt>=CFG.tpEvery then
                            local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                            if root then
                                local dir=(t.Position-root.Position)
                                if dir.Magnitude<0.1 then dir=Vector3.new(0,0,-1) else dir=dir.Unit end
                                pcall(function() root.CFrame=CFrame.new(t.Position+dir*CFG.distance,t.Position) end)
                            end
                            S.tpAt=tm
                            task.wait(0.15)
                        end
                        -- 自动技能（瞄向 Boss 释放）
                        if CFG.useSkill then castSkills(t.Position) end
                        -- 出拳
                        local before=tonumber(m:GetAttribute("Health")) or 0
                        pcall(function() Aim.Face(t.Position) end)
                        pcall(function() Fists.Press() end)
                        task.wait(CFG.swingWait)
                        pcall(function() Fists.Release() end)
                        task.wait(CFG.releaseWait)
                        local after=tonumber(m:GetAttribute("Health")) or 0
                        S.hpNow=after
                        if after<before then
                            S.hits=S.hits+1;S.damage=S.damage+(before-after);S.noDmg=0
                            S.last=string.format("命中 -%.1f (HP %.0f/%.0f)",before-after,after,S.hpMax)
                        else
                            S.noDmg=S.noDmg+1
                        end
                        if after<=0 then
                            S.kills=S.kills+1
                            S.last="BOSS 击杀! 累计 "..S.kills.." - 等重刷"
                            task.wait(1.5)
                        end
                    end
                end
            end
        end
    end
    function BOSS.start()
        if S.running and S.on then return "已在运行" end
        S.on=true;S.running=true;S._gen=S._gen+1
        S.hits=0;S.kills=0;S.damage=0;S.noDmg=0;S.tpAt=0;S.skills=0;S.fleeCount=0;S.fleeing=false
        detectSkills()
        S.last="启动";S.phase="找Boss"
        task.spawn(loop,S._gen);return "自动打Boss 已启动 (技能:"..S.skillSet..")"
    end
    function BOSS.stop()
        S.on=false;S.running=false;S._gen=S._gen+1
        pcall(function() Fists.Release() end)
        S.fleeing=false;S.last="已停止";return "已停止"
    end
    function BOSS.status()
        return string.format("运行=%s 目标=%s 我HP=%.0f Boss=%.0f/%.0f 命中=%d 伤害=%.0f 击杀=%d 技能=%d(%s) 逃跑=%d [%s]%s",
            tostring(S.on),S.target~="" and S.target or "-",S.myHP,S.hpNow,S.hpMax,
            S.hits,S.damage,S.kills,S.skills,S.skillSet,S.fleeCount,S.last,
            S.fleeing and " [逃跑/回血中]" or (S.noDmg>=8 and " (连续无伤-可能需靠近)" or ""))
    end
    function BOSS.setDistance(n) CFG.distance=math.max(1,math.min(10,tonumber(n) or 2.5));return "贴身距离="..CFG.distance end
    function BOSS.setTp(v) CFG.autoTp=v and true or false;return "自动贴身="..tostring(CFG.autoTp) end
    function BOSS.setSwing(n) CFG.swingWait=math.max(0.2,math.min(1.5,tonumber(n) or 0.38));return "出拳间隔="..CFG.swingWait end
    function BOSS.setSkill(v)
        CFG.useSkill=v and true or false
        if v then detectSkills() end
        return "自动技能="..tostring(CFG.useSkill).." ("..S.skillSet..")"
    end
    function BOSS.setFlee(v) CFG.autoFlee=v and true or false;return "低血逃跑="..tostring(CFG.autoFlee) end
    function BOSS.setLowHP(n) CFG.lowHP=math.max(1,math.min(500,tonumber(n) or 20));return "逃跑血量<="..CFG.lowHP end
    function BOSS.setFleeHP(n) CFG.fleeHP=math.max(CFG.lowHP+1,math.min(500,tonumber(n) or 120));return "回血目标="..CFG.fleeHP end
    function BOSS.detect() detectSkills() return S.skillSet end
    BOSS._S=S;BOSS._CFG=CFG
end
----------------------------------------------------------------------
-- API
----------------------------------------------------------------------
getgenv()._HUB={_loaded=true,npc=NPC,upg=UPG,reward=REWARD,mode=MODE,char=CHAR,zomb=ZOMB,perf=PERF,
    pack=PACK,equip=EQUIP,prog=PROG,util=UTIL,info=INFO,beauty=BEAUTY,aura=AURA,boss=BOSS,
    status=function()
        return table.concat({"【打怪】"..NPC.status(),"【升级】"..UPG.status(),
            "【领奖】"..REWARD.status(),"【模式】"..MODE.status(),"【角色】"..CHAR.status(),
            "【僵尸】"..ZOMB.status(),"【性能】"..PERF.status(),
            "【开包】"..PACK.status(),"【装备】"..EQUIP.status(),"【试炼】"..PROG.status(),
            "【通用】"..UTIL.status(),"【数据】"..INFO.text(),"【美化】"..BEAUTY.status(),
            "【自动攻击】"..AURA.status(),"【打Boss】"..BOSS.status()},"\n")
    end,
    shutdown=function(fromUI)
        for _,m in ipairs({NPC,UPG,REWARD,ZOMB,PACK,PERF,AURA,BOSS}) do pcall(m.stop) end
        pcall(function() BEAUTY.setOn(false) end)
        pcall(UTIL.reset)
        pcall(CHAR.allOff)
        if NPC._kick then pcall(function() NPC._kick:Disconnect() end) end
        local ui=getgenv().__HUB_OBSIDIAN
        getgenv().__HUB_OBSIDIAN=nil
        getgenv()._HUB=nil
        if ui and not fromUI then pcall(function() ui:Unload() end) end
    end}
getgenv()._AUTONPC2=NPC
getgenv()._AUTOUPG=UPG

----------------------------------------------------------------------
-- Obsidian UI
----------------------------------------------------------------------
-- ZeroGlass UI library: local adapter migrated from Fishing Master.
-- Existing target modules, controls, WU_BAR capsule and close confirmation are retained.
-- ===================== ZeroHub Dark Glass UI Adapter (v12: Distinct Minimize & Close Dialog) =====================
local function __ZH_CREATE_LIB()
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Stats = game:GetService("Stats")
    local Lighting = game:GetService("Lighting")
    local MarketplaceService = game:GetService("MarketplaceService")
    local lp = Players.LocalPlayer

    local T = {
        MainBG       = Color3.fromRGB(10, 10, 10),
        MainTrans    = 0.14,
        SideBG       = Color3.fromRGB(20, 20, 20),
        SideTrans    = 0.30,
        CardBG       = Color3.fromRGB(24, 24, 26),
        CardTrans    = 0.30,
        ElemBG       = Color3.fromRGB(34, 34, 36),
        ElemTrans    = 0.28,
        ElemHover    = Color3.fromRGB(50, 50, 56),
        PillBG       = Color3.fromRGB(255, 255, 255),
        PillTrans    = 0.87,
        AccentOn     = Color3.fromRGB(238, 238, 244),
        AccentOff    = Color3.fromRGB(56, 56, 62),
        KnobOn       = Color3.fromRGB(14, 14, 16),
        KnobOff      = Color3.fromRGB(185, 185, 192),
        TextMain     = Color3.fromRGB(238, 238, 242),
        TextSub      = Color3.fromRGB(160, 160, 168),
        TextDim      = Color3.fromRGB(115, 115, 124),
        StrokeA      = Color3.fromRGB(78, 78, 84),
        StrokeB      = Color3.fromRGB(26, 26, 28),
        StrokeGlow   = Color3.fromRGB(142, 142, 152),
        Divider      = Color3.fromRGB(48, 48, 54),
        MainRadius   = 28,
        CardRadius   = 24,
        FontMain     = Enum.Font.GothamMedium,
        FontBold     = Enum.Font.GothamBold,
    }

    local function new(cls, props, parent)
        local o = Instance.new(cls)
        if props then
            for k, v in pairs(props) do o[k] = v end
        end
        if parent then o.Parent = parent end
        return o
    end

    local function corner(parent, r)
        local c = Instance.new("UICorner")
        c.CornerRadius = (typeof(r) == "UDim") and r or UDim.new(0, r or 12)
        c.Parent = parent
        return c
    end

    local function gradStroke(parent, thickness, a, b, rot, trans)
        local s = new("UIStroke", {
            Thickness = thickness or 1,
            Color = Color3.new(1, 1, 1),
            Transparency = trans or 0.14,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, parent)
        local g = new("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, a or T.StrokeA),
                ColorSequenceKeypoint.new(0.5, b or T.StrokeB),
                ColorSequenceKeypoint.new(1, a or T.StrokeA),
            }),
            Rotation = rot or 75,
        }, s)
        return s, g
    end

    local function tw(o, dur, props, style, dir)
        if not o or not o.Parent then return nil end
        local t = TweenService:Create(
            o,
            TweenInfo.new(dur or 0.38, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out),
            props
        )
        t:Play()
        return t
    end


    local function getParentGui()
        local p
        pcall(function() if gethui then p = gethui() end end)
        if not p then pcall(function() p = game:GetService("CoreGui") end) end
        if not p then p = lp:WaitForChild("PlayerGui") end
        return p
    end

    local function getExecutorName()
        local name = "Roblox"
        pcall(function()
            if type(identifyexecutor) == "function" then
                local r = identifyexecutor()
                if type(r) == "string" and r ~= "" then name = r end
            elseif type(getexecutorname) == "function" then
                local r = getexecutorname()
                if type(r) == "string" and r ~= "" then name = r end
            end
        end)
        return name
    end

    local function fmtClock(sec)
        sec = math.max(0, math.floor(sec))
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        return string.format("%02d:%02d:%02d", h, m, s)
    end

    local Lib = {
        Options = {},
        Toggles = {},
        Unloaded = false,
        ForceCheckbox = false,
        CantDragForced = false,
        ActiveTab = nil,
        CornerRadius = T.MainRadius,
        Scheme = {
            FontColor = T.TextMain,
            AccentColor = T.AccentOn,
            OutlineColor = T.StrokeA,
            Font = T.FontMain,
        },
        DraggableElements = {},
        _conns = {},
        _unloadCbs = {},
    }

    function Lib:GiveSignal(conn)
        if conn then table.insert(self._conns, conn) end
        return conn
    end
    function Lib:OnUnload(fn)
        if type(fn) == "function" then table.insert(self._unloadCbs, fn) end
    end
    function Lib:SetFont(f)
        if f then T.FontMain = f end
    end
    function Lib:UpdateColorsUsingRegistry() end

    local sg = new("ScreenGui", {
        Name = "ZeroGlassHubUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 100,
    }, getParentGui())
    Lib.ScreenGui = sg

    -- Gentle background blur
    local blur = nil
    pcall(function()
        blur = Instance.new("BlurEffect")
        blur.Name = "ZeroGlassBlur"
        blur.Size = 0
        blur.Parent = Lighting
    end)

    local function setBlur(visible)
        if not blur or not blur.Parent then return end
        tw(blur, 0.72, { Size = visible and 6 or 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    end

    -- Notification container
    local notifHolder = new("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.fromOffset(276, 340),
        BackgroundTransparency = 1,
        ZIndex = 200,
    }, sg)
    new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 10),
    }, notifHolder)

    function Lib:Notify(msg, dur)
        if self.Unloaded or not notifHolder.Parent then return end
        local text = tostring(msg or "")
        dur = tonumber(dur) or 3
        local holder = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 201,
        }, notifHolder)
        local toast = new("Frame", {
            Position = UDim2.fromOffset(36, 0),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = T.MainBG,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 201,
        }, holder)
        corner(toast, 18)
        local st = gradStroke(toast, 1, T.StrokeGlow, T.StrokeB, 70, 1)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
            PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
        }, toast)
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = text,
            TextSize = 12,
            TextColor3 = T.TextMain,
            TextTransparency = 1,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 202,
        }, toast)
        tw(toast, 0.42, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0.14 }, Enum.EasingStyle.Quart)
        tw(st, 0.42, { Transparency = 0.12 })
        tw(lbl, 0.42, { TextTransparency = 0 })
        task.delay(dur, function()
            if not holder.Parent then return end
            tw(toast, 0.45, { Position = UDim2.fromOffset(28, 0), BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
            tw(st, 0.45, { Transparency = 1 })
            tw(lbl, 0.45, { TextTransparency = 1 })
            task.delay(0.48, function()
                if holder.Parent then holder:Destroy() end
            end)
        end)
    end

    -- Zero-bleed liquid glass effect: exact rounded capsule using UIGradient.Offset (never leaks past UICorner!)
    local function attachLiquidGlass(btn, strokeObj, opts)
        opts = opts or {}
        if not btn or not btn:IsA("GuiObject") then return end

        local glowZ = (opts.ZIndex or btn.ZIndex or 15) + 1
        local baseStrokeTrans = strokeObj and strokeObj.Transparency or nil
        local peakAlpha = opts.PeakTrans or 0.72
        local holdAlpha = opts.HoldTrans or 0.80

        -- Exact pill-shaped overlay matching button corners 1:1 (zero ClipsDescendants rectangle leak)
        local overlay = new("Frame", {
            Name = "LiquidGlassOverlay",
            Position = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = glowZ,
        }, btn)
        corner(overlay, UDim.new(1, 0))

        local grad = new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.92),
                NumberSequenceKeypoint.new(0.28, 0.55),
                NumberSequenceKeypoint.new(0.5, 0.04),
                NumberSequenceKeypoint.new(0.72, 0.55),
                NumberSequenceKeypoint.new(1, 0.92),
            }),
            Rotation = 12,
            Offset = Vector2.new(0, 0),
        }, overlay)

        local holding = false
        local activeInp = nil

        local function getNormX(screenX)
            local ap = btn.AbsolutePosition.X
            local aw = math.max(1, btn.AbsoluteSize.X)
            return math.clamp((screenX - ap) / aw - 0.5, -0.5, 0.5)
        end

        local function release()
            if not holding then return end
            holding = false
            activeInp = nil
            tw(overlay, 0.46, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            if strokeObj and strokeObj.Parent and baseStrokeTrans then
                tw(strokeObj, 0.36, { Transparency = baseStrokeTrans }, Enum.EasingStyle.Sine)
            end
        end

        btn.InputBegan:Connect(function(inp)
            local ut = inp.UserInputType
            if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
            holding = true
            activeInp = inp
            local offX = getNormX(inp.Position.X)
            grad.Offset = Vector2.new(offX, 0)
            overlay.BackgroundTransparency = math.min(0.95, peakAlpha + 0.14)
            tw(overlay, 0.24, { BackgroundTransparency = peakAlpha }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            task.delay(0.18, function()
                if holding and overlay.Parent then
                    tw(overlay, 0.32, { BackgroundTransparency = holdAlpha }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
                end
            end)
            if strokeObj and strokeObj.Parent and baseStrokeTrans then
                tw(strokeObj, 0.20, { Transparency = math.max(0.02, baseStrokeTrans - 0.20) }, Enum.EasingStyle.Quart)
            end
        end)

        Lib:GiveSignal(UIS.InputChanged:Connect(function(inp)
            if not holding or not btn.Parent then return end
            local ut = inp.UserInputType
            if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
            if activeInp and activeInp.UserInputType == Enum.UserInputType.Touch and inp ~= activeInp then return end
            local offX = getNormX(inp.Position.X)
            tw(grad, 0.14, { Offset = Vector2.new(offX, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        end))

        Lib:GiveSignal(UIS.InputEnded:Connect(function(inp)
            if not holding then return end
            if inp == activeInp or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                release()
            end
        end))
    end

    -- Smooth inertia lerp dragging (zerohub style: dt * 8)
    local function makeInertiaDrag(handle, target, onTap, clampFn)
        local dragging, moved = false, false
        local startInputPos, startFramePos, activeInput
        local goalPos = target.Position

        handle.InputBegan:Connect(function(inp)
            if target:GetAttribute("ZH_Morphing") then return end
            local ut = inp.UserInputType
            if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
            dragging, moved = true, false
            activeInput = inp
            startInputPos = inp.Position
            startFramePos = target.Position
            goalPos = target.Position
        end)

        Lib:GiveSignal(UIS.InputChanged:Connect(function(inp)
            if not dragging then return end
            local ut = inp.UserInputType
            if ut ~= Enum.UserInputType.MouseMovement and ut ~= Enum.UserInputType.Touch then return end
            if activeInput and activeInput.UserInputType == Enum.UserInputType.Touch and inp ~= activeInput then return end
            local d = inp.Position - startInputPos
            if not moved and d.Magnitude > 6 then moved = true end
            if moved and not Lib.CantDragForced then
                local nx = startFramePos.X.Offset + d.X
                local ny = startFramePos.Y.Offset + d.Y
                if clampFn then nx, ny = clampFn(nx, ny) end
                goalPos = UDim2.new(startFramePos.X.Scale, nx, startFramePos.Y.Scale, ny)
            end
        end))

        Lib:GiveSignal(UIS.InputEnded:Connect(function(inp)
            if not dragging then return end
            if inp == activeInput or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                local wasMoved = moved
                dragging, activeInput = false, nil
                if not wasMoved and onTap then onTap() end
            end
        end))

        Lib:GiveSignal(RunService.Heartbeat:Connect(function(dt)
            if not target.Parent then return end
            if target:GetAttribute("ZH_Morphing") then
                goalPos = target.Position
                return
            end
            local cur = target.Position
            if cur == goalPos then return end
            local alpha = math.clamp(dt * 8, 0, 1)
            local rx = cur.X.Offset + (goalPos.X.Offset - cur.X.Offset) * alpha
            local ry = cur.Y.Offset + (goalPos.Y.Offset - cur.Y.Offset) * alpha
            if math.abs(rx - goalPos.X.Offset) < 0.3 and math.abs(ry - goalPos.Y.Offset) < 0.3 then
                target.Position = goalPos
            else
                target.Position = UDim2.new(goalPos.X.Scale, rx, goalPos.Y.Scale, ry)
            end
        end))
    end

    function Lib:AddDraggableLabel(text)
        local f = new("Frame", {
            Size = UDim2.fromOffset(204, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.new(0, 18, 0, 90),
            BackgroundColor3 = T.MainBG,
            BackgroundTransparency = 0.16,
            BorderSizePixel = 0,
            ZIndex = 150,
        }, sg)
        corner(f, 20)
        gradStroke(f, 1, T.StrokeA, T.StrokeB, 75, 0.1)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14),
            PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
        }, f)
        local l = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = tostring(text or ""),
            TextSize = 12,
            TextColor3 = T.TextMain,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 151,
        }, f)
        makeInertiaDrag(f, f)
        return {
            SetText = function(_, t) if l and l.Parent then l.Text = tostring(t or "") end end,
            Destroy = function() if f and f.Parent then f:Destroy() end end,
        }
    end

    function Lib:AddDraggableButton(cfg)
        cfg = type(cfg) == "table" and cfg or { Text = tostring(cfg or "Button") }
        local b = new("TextButton", {
            Size = UDim2.fromOffset(122, 34),
            Position = UDim2.new(0, 18, 0, 184),
            BackgroundColor3 = T.ElemBG,
            BackgroundTransparency = 0.16,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = T.FontBold,
            Text = tostring(cfg.Text or "停止"),
            TextSize = 12,
            TextColor3 = T.TextMain,
            ZIndex = 150,
        }, sg)
        corner(b, UDim.new(1, 0))
        local dbStroke = gradStroke(b, 1, T.StrokeGlow, T.StrokeB, 75, 0.1)
        attachLiquidGlass(b, dbStroke, { PeakTrans = 0.68, HoldTrans = 0.78 })
        makeInertiaDrag(b, b, function()
            if type(cfg.Func) == "function" then task.spawn(cfg.Func) end
        end)
        return {
            SetText = function(_, t) if b and b.Parent then b.Text = tostring(t or "") end end,
            Destroy = function() if b and b.Parent then b:Destroy() end end,
        }
    end

    function Lib:Unload()
        if self.Unloaded then return end
        self.Unloaded = true
        for _, cb in ipairs(self._unloadCbs) do pcall(cb) end
        for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
        self._conns = {}
        if blur and blur.Parent then pcall(function() blur:Destroy() end) end
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
    end

    local MainFrame, setWindowVisible
    function Lib:Toggle(forceState)
        if not MainFrame then return end
        local target
        if forceState ~= nil then
            target = (forceState == true)
        else
            target = not (MainFrame.Visible == true)
        end
        if setWindowVisible then setWindowVisible(target) end
    end

    function Lib:CreateWindow(opts)
        opts = type(opts) == "table" and opts or {}
        local titleText = tostring(opts.Title or "ZeroGlass")
        local footerText = tostring(opts.Footer or "")
        local mainRadius = tonumber(opts.CornerRadius) or T.MainRadius
        if mainRadius < 18 then mainRadius = 22 end
        Lib.CornerRadius = mainRadius
        if opts.Font then T.FontMain = opts.Font end

        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        local isNarrow = vp.X < 760
        local winW = isNarrow and math.clamp(math.floor(vp.X - 24), 350, 660) or math.clamp(math.floor(math.min(720, vp.X - 56)), 600, 720)
        local winH = isNarrow and math.clamp(math.floor(vp.Y - 48), 300, 440) or math.clamp(math.floor(math.min(440, vp.Y - 76)), 340, 440)
        local sideW = isNarrow and 118 or 150
        local useSingleCol = isNarrow

        local main = new("Frame", {
            Name = "ZeroGlassMain",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.fromOffset(winW, winH),
            BackgroundColor3 = T.MainBG,
            BackgroundTransparency = (opts.AutoShow ~= false) and 1 or T.MainTrans,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = (opts.AutoShow ~= false),
            ZIndex = 10,
        }, sg)
        MainFrame = main
        corner(main, mainRadius)
        local mainScale = new("UIScale", { Scale = (opts.AutoShow ~= false) and 0.90 or 1 }, main)
        local _, mainGrad = gradStroke(main, 1.3, T.StrokeGlow, T.StrokeB, 0, 0.1)

        -- Slow ambient rotating border sheen
        TweenService:Create(
            mainGrad,
            TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
            { Rotation = 360 }
        ):Play()

        -- Top rim sheen
        local sheen = new("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.85,
            BorderSizePixel = 0,
            ZIndex = 12,
        }, main)
        new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.1),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, sheen)

        -- Window visibility is controlled by the target script's original WU_BAR.
        -- Do not create a second floating capsule here.
        local innerParts = {}
        local function setInnerVisible(vis)
            for _, p in ipairs(innerParts) do
                if p and p.Parent then p.Visible = vis end
            end
        end

        local windowVisible = main.Visible
        setWindowVisible = function(vis)
            vis = (vis == true)
            if windowVisible == vis then return end
            windowVisible = vis
            main:SetAttribute("ZH_Morphing", true)
            if vis then
                main.Visible = true
                mainScale.Scale = 0.96
                main.BackgroundTransparency = 0.30
                setInnerVisible(true)
                setBlur(true)
                tw(mainScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                tw(main, 0.30, { BackgroundTransparency = T.MainTrans }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            else
                main.Visible = false
                setInnerVisible(false)
                setBlur(false)
            end
            task.delay(0.32, function()
                if main and main.Parent then main:SetAttribute("ZH_Morphing", false) end
            end)
        end

        if main.Visible then
            task.defer(function()
                mainScale.Scale = 0.90
                main.BackgroundTransparency = 0.78
                tw(mainScale, 0.62, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                tw(main, 0.58, { BackgroundTransparency = T.MainTrans }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
                setBlur(true)
            end)
        end

        -- Top bar
        local topBar = new("Frame", {
            Name = "TopBar",
            Size = UDim2.new(1, 0, 0, 52),
            BackgroundTransparency = 1,
            ZIndex = 14,
        }, main)

        new("TextLabel", {
            Position = UDim2.fromOffset(20, 10),
            Size = UDim2.fromOffset(sideW + 30, 20),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = titleText,
            TextSize = 15,
            TextColor3 = T.TextMain,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 15,
        }, topBar)

        if footerText ~= "" then
            new("TextLabel", {
                Position = UDim2.fromOffset(20, 29),
                Size = UDim2.fromOffset(sideW + 60, 14),
                BackgroundTransparency = 1,
                Font = T.FontMain,
                Text = footerText,
                TextSize = 10,
                TextColor3 = T.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 15,
            }, topBar)
        end

        local function makeIconBtn(xOff, txt)
            local b = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, xOff, 0.5, 2),
                Size = UDim2.fromOffset(28, 28),
                BackgroundColor3 = T.ElemBG,
                BackgroundTransparency = 0.28,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Font = T.FontBold,
                Text = txt,
                TextSize = 14,
                TextColor3 = T.TextSub,
                ZIndex = 16,
            }, topBar)
            corner(b, UDim.new(1, 0))
            local ibStroke = gradStroke(b, 1, T.StrokeA, T.StrokeB, 75, 0.35)
            attachLiquidGlass(b, ibStroke, { PeakTrans = 0.65, HoldTrans = 0.76 })
            local sc = new("UIScale", { Scale = 1 }, b)
            b.MouseEnter:Connect(function()
                tw(b, 0.22, { BackgroundColor3 = T.ElemHover, TextColor3 = T.TextMain })
            end)
            b.MouseLeave:Connect(function()
                tw(b, 0.26, { BackgroundColor3 = T.ElemBG, TextColor3 = T.TextSub })
            end)
            b.Activated:Connect(function()
                sc.Scale = 0.88
                tw(sc, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
            end)
            return b
        end

        local onCloseClick = function() Lib:Unload() end
        local btnClose = makeIconBtn(-18, "×")
        local btnMin   = makeIconBtn(-54, "—")
        btnMin.Activated:Connect(function() setWindowVisible(false) end)
        btnClose.Activated:Connect(function() onCloseClick() end)

        -- Mini FPS / Ping pill in top bar
        local statPill = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -92, 0.5, 2),
            Size = UDim2.fromOffset(isNarrow and 0 or 102, 26),
            Visible = not isNarrow,
            BackgroundColor3 = T.SideBG,
            BackgroundTransparency = 0.34,
            BorderSizePixel = 0,
            Font = T.FontMain,
            Text = "-- FPS · --ms",
            TextSize = 10,
            TextColor3 = T.TextSub,
            ZIndex = 16,
        }, topBar)
        corner(statPill, UDim.new(1, 0))
        gradStroke(statPill, 1, T.StrokeA, T.StrokeB, 75, 0.4)

        local searchW = isNarrow and 112 or 160
        local searchBox = new("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, isNarrow and -92 or -204, 0.5, 2),
            Size = UDim2.fromOffset(searchW, 26),
            BackgroundColor3 = T.SideBG,
            BackgroundTransparency = 0.28,
            BorderSizePixel = 0,
            Font = T.FontMain,
            PlaceholderText = "搜索功能…",
            PlaceholderColor3 = T.TextDim,
            Text = "",
            TextSize = 11,
            TextColor3 = T.TextMain,
            ClearTextOnFocus = false,
            ZIndex = 16,
        }, topBar)
        corner(searchBox, UDim.new(1, 0))
        gradStroke(searchBox, 1, T.StrokeA, T.StrokeB, 75, 0.35)
        new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, searchBox)

        makeInertiaDrag(topBar, main)
        table.insert(innerParts, topBar)

        -- Left Sidebar
        local sidebar = new("Frame", {
            Name = "Sidebar",
            Position = UDim2.fromOffset(18, 62),
            Size = UDim2.new(0, sideW, 1, -80),
            BackgroundColor3 = T.SideBG,
            BackgroundTransparency = T.SideTrans,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            ZIndex = 12,
        }, main)
        corner(sidebar, T.CardRadius)
        gradStroke(sidebar, 1, T.StrokeA, T.StrokeB, 85, 0.24)
        table.insert(innerParts, sidebar)

        local tabScroll = new("ScrollingFrame", {
            Size = UDim2.new(1, -6, 1, -16),
            Position = UDim2.fromOffset(3, 8),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 0,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ZIndex = 13,
        }, sidebar)
        -- Only top/bottom padding; left/right inset directly on children so right edge & UIStroke never clip
        new("UIPadding", {
            PaddingTop = UDim.new(0, 6),
            PaddingBottom = UDim.new(0, 10),
        }, tabScroll)

        local activePill = new("Frame", {
            Name = "ActiveTabPill",
            Position = UDim2.fromOffset(7, 0),
            Size = UDim2.new(1, -14, 0, 34),
            BackgroundColor3 = T.PillBG,
            BackgroundTransparency = T.PillTrans,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 13,
        }, tabScroll)
        corner(activePill, UDim.new(1, 0))
        gradStroke(activePill, 1, T.StrokeGlow, T.StrokeB, 70, 0.24)

        local tabBtnList = new("Frame", {
            Position = UDim2.fromOffset(7, 0),
            Size = UDim2.new(1, -14, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 14,
        }, tabScroll)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 7) }, tabBtnList)

        -- Content host with scroll-aware soft edge fade (zero dark sticker at rest!)
        local contentHost = new("Frame", {
            Name = "ContentHost",
            Position = UDim2.fromOffset(sideW + 36, 58),
            Size = UDim2.new(1, -(sideW + 54), 1, -74),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = 12,
        }, main)
        table.insert(innerParts, contentHost)

        local topEdgeFade = new("Frame", {
            Name = "TopEdgeFade",
            Position = UDim2.fromOffset(4, 0),
            Size = UDim2.new(1, -14, 0, 18),
            BackgroundColor3 = Color3.fromRGB(16, 16, 18),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            ZIndex = 24,
        }, contentHost)
        new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.38),
                NumberSequenceKeypoint.new(0.35, 0.68),
                NumberSequenceKeypoint.new(0.72, 0.90),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Rotation = 90,
        }, topEdgeFade)

        local botEdgeFade = new("Frame", {
            Name = "BotEdgeFade",
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 4, 1, 0),
            Size = UDim2.new(1, -14, 0, 18),
            BackgroundColor3 = Color3.fromRGB(16, 16, 18),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            ZIndex = 24,
        }, contentHost)
        new("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.28, 0.90),
                NumberSequenceKeypoint.new(0.65, 0.68),
                NumberSequenceKeypoint.new(1, 0.38),
            }),
            Rotation = 90,
        }, botEdgeFade)

        -- Dynamic edge fade: softens both scroll-edge mist AND actual text transparency near top/bottom edges
        local function updateEdgeFades(pg)
            if not pg or not pg.Parent then
                topEdgeFade.BackgroundTransparency = 1
                botEdgeFade.BackgroundTransparency = 1
                return
            end
            local cy = pg.CanvasPosition.Y
            local viewH = pg.AbsoluteWindowSize.Y
            local totalH = pg.AbsoluteCanvasSize.Y
            local topRatio = math.clamp((cy - 3) / 30, 0, 1)
            local botGap = totalH - (cy + viewH)
            local botRatio = (totalH > viewH + 6) and math.clamp((botGap - 3) / 30, 0, 1) or 0
            -- Gentle frosted mist capped softly so grey card borders stay clean
            topEdgeFade.BackgroundTransparency = 1 - topRatio * 0.42
            botEdgeFade.BackgroundTransparency = 1 - botRatio * 0.42

            -- Per-item text dissolve right at the scrolling viewport edges
            local topY = pg.AbsolutePosition.Y
            local botY = topY + viewH
            local fadeZone = 32
            local atTop = (cy <= 1)
            local atBot = (botGap <= 2)
            for _, d in ipairs(pg:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    if d.Text ~= "" and d.Name ~= "LiquidGlassOverlay" and not d:GetAttribute("ZH_SkipEdgeFade") then
                        local baseT = d:GetAttribute("ZH_BaseTextT")
                        if baseT == nil then
                            baseT = d.TextTransparency
                            d:SetAttribute("ZH_BaseTextT", baseT)
                        end
                        local midY = d.AbsolutePosition.Y + d.AbsoluteSize.Y * 0.5
                        local dTop = atTop and fadeZone or (midY - topY)
                        local dBot = atBot and fadeZone or (botY - midY)
                        local dist = math.min(dTop, dBot)
                        local t = math.clamp(dist / fadeZone, 0, 1)
                        -- Smoothstep easing for silky organic fade
                        local s = t * t * (3 - 2 * t)
                        d.TextTransparency = 1 - s * (1 - baseT)
                    end
                end
            end
        end

        -- Dialog overlay
        local dlgOverlay = new("Frame", {
            Name = "DialogOverlay",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 120,
        }, main)
        corner(dlgOverlay, mainRadius)

        local Window = { MainFrame = main, _tabs = {}, _tabOrder = 0 }
        onCloseClick = function()
            Window:AddDialog("ConfirmUnload", {
                Title = "关闭脚本",
                Description = "确定要关闭并卸载当前界面吗？",
                FooterButtons = {
                    { Title = "取消" },
                    {
                        Title = "确定",
                        Variant = "Primary",
                        Callback = function() Lib:Unload() end,
                    },
                },
            })
        end

        function Window:SetCornerRadius(r)
            r = math.max(16, tonumber(r) or T.MainRadius)
            Lib.CornerRadius = r
            local c = main:FindFirstChildOfClass("UICorner")
            if c then c.CornerRadius = UDim.new(0, r) end
        end
        function Window:SetBackgroundImage(_) end

        function Window:AddDialog(id, cfg)
            cfg = type(cfg) == "table" and cfg or {}
            for _, ch in ipairs(dlgOverlay:GetChildren()) do
                if ch:IsA("Frame") then ch:Destroy() end
            end
            local card = new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.fromOffset(math.min(350, winW - 48), 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = T.MainBG,
                BackgroundTransparency = 0.06,
                BorderSizePixel = 0,
                ZIndex = 121,
            }, dlgOverlay)
            corner(card, 24)
            local cs = new("UIScale", { Scale = 0.90 }, card)
            gradStroke(card, 1.2, T.StrokeGlow, T.StrokeB, 75, 0.08)
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18),
                PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16),
            }, card)
            new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, card)
            new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, Font = T.FontBold, Text = tostring(cfg.Title or "确认"),
                TextSize = 14, TextColor3 = T.TextMain, TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, ZIndex = 122,
            }, card)
            new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, Font = T.FontMain, Text = tostring(cfg.Description or ""),
                TextSize = 12, TextColor3 = T.TextSub, TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, ZIndex = 122,
            }, card)
            local btnRow = new("Frame", {
                Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 3, ZIndex = 122,
            }, card)
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 10),
            }, btnRow)
            for _, bcfg in ipairs(cfg.FooterButtons or { { Title = "关闭" } }) do
                local isPrimary = (bcfg.Variant == "Primary")
                local b = new("TextButton", {
                    Size = UDim2.fromOffset(92, 32),
                    BackgroundColor3 = isPrimary and T.AccentOn or T.ElemBG,
                    BackgroundTransparency = isPrimary and 0.05 or 0.2,
                    BorderSizePixel = 0, AutoButtonColor = false,
                    Font = T.FontBold, Text = tostring(bcfg.Title or "确认"),
                    TextSize = 12, TextColor3 = isPrimary and Color3.fromRGB(14, 14, 16) or T.TextMain,
                    ZIndex = 123,
                }, btnRow)
                corner(b, UDim.new(1, 0))
                local dlgSt = (not isPrimary) and gradStroke(b, 1, T.StrokeA, T.StrokeB, 75, 0.25) or nil
                attachLiquidGlass(b, dlgSt, { PeakTrans = isPrimary and 0.62 or 0.70, HoldTrans = 0.80 })
                b.Activated:Connect(function()
                    tw(cs, 0.2, { Scale = 0.92 })
                    tw(dlgOverlay, 0.2, { BackgroundTransparency = 1 })
                    task.delay(0.21, function() dlgOverlay.Visible = false end)
                    if type(bcfg.Callback) == "function" then task.spawn(bcfg.Callback) end
                end)
            end
            dlgOverlay.Visible = true
            dlgOverlay.BackgroundTransparency = 1
            tw(dlgOverlay, 0.30, { BackgroundTransparency = 0.45 })
            tw(cs, 0.36, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        end

        local function selectTab(tab)
            if not tab or Lib.ActiveTab == tab then return end
            local prev = Lib.ActiveTab
            local dir = prev and ((tab._order >= prev._order) and 1 or -1) or 1
            Lib.ActiveTab = tab

            for _, t in ipairs(Window._tabs) do
                local isSel = (t == tab)
                tw(t._label, 0.28, { TextColor3 = isSel and T.TextMain or T.TextSub })
                if t ~= tab then t.Frame.Visible = false end
            end

            activePill.Visible = true
            local targetY = (tab._order - 1) * 41
            tw(activePill, 0.40, { Position = UDim2.fromOffset(7, targetY) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

            local f = tab.Frame
            f.Visible = true
            f.Position = UDim2.fromOffset(0, dir * 24)
            tw(f, 0.38, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            task.defer(function() updateEdgeFades(f) end)

            for idx, entry in ipairs(tab._cards) do
                local sc = entry.scale
                local card = entry.card
                if sc and card and card.Parent then
                    sc.Scale = 0.96
                    card.BackgroundTransparency = math.min(0.85, T.CardTrans + 0.35)
                    task.delay((idx - 1) * 0.055, function()
                        if Lib.ActiveTab ~= tab or not card.Parent then return end
                        tw(sc, 0.42, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                        tw(card, 0.44, { BackgroundTransparency = T.CardTrans }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
                    end)
                end
            end
        end

        searchBox:GetPropertyChangedSignal("Text"):Connect(function()
            local q = string.lower(tostring(searchBox.Text or ""))
            for _, tab in ipairs(Window._tabs) do
                for _, item in ipairs(tab._searchItems) do
                    item.obj.Visible = (q == "" or string.find(string.lower(item.text), q, 1, true) ~= nil)
                end
            end
        end)

        function Window:AddTab(tabName, _icon)
            Window._tabOrder = Window._tabOrder + 1
            local order = Window._tabOrder

            local btn = new("TextButton", {
                Name = "TabBtn_" .. tostring(tabName),
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Text = "",
                LayoutOrder = order,
                ZIndex = 15,
            }, tabBtnList)
            corner(btn, UDim.new(1, 0))
            attachLiquidGlass(btn, nil, { PeakTrans = 0.68, HoldTrans = 0.78, ZIndex = 15 })

            local tLbl = new("TextLabel", {
                Position = UDim2.fromOffset(14, 0),
                Size = UDim2.new(1, -20, 1, 0),
                BackgroundTransparency = 1,
                Font = T.FontMain,
                Text = tostring(tabName),
                TextSize = 12,
                TextColor3 = T.TextSub,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 16,
            }, btn)

            btn.MouseEnter:Connect(function()
                if Lib.ActiveTab and Lib.ActiveTab.Button ~= btn then
                    tw(btn, 0.22, { BackgroundTransparency = 0.94 })
                end
            end)
            btn.MouseLeave:Connect(function()
                tw(btn, 0.26, { BackgroundTransparency = 1 })
            end)

            local page = new("ScrollingFrame", {
                Name = "TabPage_" .. tostring(tabName),
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = 2,
                ScrollBarImageColor3 = Color3.fromRGB(100, 100, 110),
                ScrollBarImageTransparency = 0.45,
                CanvasSize = UDim2.new(0, 0, 0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                Visible = false,
                ZIndex = 13,
            }, contentHost)
            new("UIPadding", {
                PaddingTop = UDim.new(0, 6),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 18),
            }, page)
            page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                if Lib.ActiveTab and Lib.ActiveTab.Frame == page then updateEdgeFades(page) end
            end)
            page:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
                if Lib.ActiveTab and Lib.ActiveTab.Frame == page then updateEdgeFades(page) end
            end)

            local colWrap = new("Frame", {
                Position = UDim2.fromOffset(2, 0),
                Size = UDim2.new(1, -16, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 13,
            }, page)
            local leftCol, rightCol
            if useSingleCol then
                leftCol = new("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 13,
                }, colWrap)
                new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, leftCol)
                rightCol = leftCol
            else
                leftCol = new("Frame", {
                    Position = UDim2.new(0, 0, 0, 0),
                    Size = UDim2.new(0.5, -8, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 13,
                }, colWrap)
                new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, leftCol)

                rightCol = new("Frame", {
                    Position = UDim2.new(0.5, 8, 0, 0),
                    Size = UDim2.new(0.5, -8, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 13,
                }, colWrap)
                new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, rightCol)
            end

            local Tab = {
                Name = tostring(tabName),
                Button = btn,
                Frame = page,
                Container = page,
                _label = tLbl,
                _order = order,
                _searchItems = {},
                _cards = {},
                _gbOrder = 0,
            }
            table.insert(Window._tabs, Tab)

            btn.Activated:Connect(function() selectTab(Tab) end)
            if #Window._tabs == 1 then
                task.defer(function() selectTab(Tab) end)
            end

            local function makeGroupbox(side, gname)
                Tab._gbOrder = Tab._gbOrder + 1
                local parentCol = (side == "Right") and rightCol or leftCol
                local card = new("Frame", {
                    Name = "Group_" .. tostring(gname),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = T.CardBG,
                    BackgroundTransparency = T.CardTrans,
                    BorderSizePixel = 0,
                    LayoutOrder = Tab._gbOrder,
                    ZIndex = 14,
                }, parentCol)
                corner(card, T.CardRadius)
                local cardScale = new("UIScale", { Scale = 1 }, card)
                gradStroke(card, 1, T.StrokeA, T.StrokeB, 78, 0.25)
                table.insert(Tab._cards, { card = card, scale = cardScale })

                new("UIPadding", {
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16),
                    PaddingTop = UDim.new(0, 14),
                    PaddingBottom = UDim.new(0, 16),
                }, card)
                new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 11) }, card)

                new("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 20),
                    BackgroundTransparency = 1,
                    Font = T.FontBold,
                    Text = tostring(gname or ""),
                    TextSize = 12,
                    TextColor3 = T.TextMain,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    LayoutOrder = 0,
                    ZIndex = 15,
                }, card)

                local GB = { _order = 0 }
                local function nextOrder()
                    GB._order = GB._order + 1
                    return GB._order
                end
                local function track(text, obj)
                    table.insert(Tab._searchItems, { text = tostring(text or ""), obj = obj })
                end

                function GB:AddDivider()
                    return new("Frame", {
                        Size = UDim2.new(1, 0, 0, 1),
                        BackgroundColor3 = T.Divider,
                        BackgroundTransparency = 0.25,
                        BorderSizePixel = 0,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                end

                function GB:AddLabel(a, b)
                    local text, wrap = "", true
                    if type(b) == "table" then
                        text = tostring(b.Text or "")
                        wrap = (b.DoesWrap ~= false)
                    else
                        text = tostring(a or "")
                        wrap = (b ~= false)
                    end
                    local l = new("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = text,
                        TextSize = 11,
                        TextColor3 = T.TextSub,
                        TextWrapped = wrap,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    track(text, l)
                    return {
                        Instance = l,
                        SetText = function(_, t) if l and l.Parent then l.Text = tostring(t or "") end end,
                    }
                end

                function GB:AddButton(a, b)
                    local cfg = (type(a) == "table") and a or { Text = tostring(a or "Button"), Func = b }
                    local btnObj = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 32),
                        BackgroundColor3 = T.ElemBG,
                        BackgroundTransparency = T.ElemTrans,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Font = T.FontMain,
                        Text = tostring(cfg.Text or "按钮"),
                        TextSize = 12,
                        TextColor3 = T.TextMain,
                        TextWrapped = true,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    corner(btnObj, UDim.new(1, 0))
                    local bScale = new("UIScale", { Scale = 1 }, btnObj)
                    local bStroke = gradStroke(btnObj, 1, T.StrokeA, T.StrokeB, 72, 0.34)
                    attachLiquidGlass(btnObj, bStroke, { PeakTrans = 0.64, HoldTrans = 0.76, ZIndex = 15 })
                    track(cfg.Text, btnObj)
                    btnObj.MouseEnter:Connect(function() tw(btnObj, 0.22, { BackgroundColor3 = T.ElemHover }) end)
                    btnObj.MouseLeave:Connect(function() tw(btnObj, 0.28, { BackgroundColor3 = T.ElemBG }) end)
                    btnObj.Activated:Connect(function()
                        bScale.Scale = 0.96
                        tw(bScale, 0.30, { Scale = 1 }, Enum.EasingStyle.Back)
                        tw(btnObj, 0.12, { BackgroundColor3 = Color3.fromRGB(68, 68, 76) })
                        task.delay(0.14, function() tw(btnObj, 0.28, { BackgroundColor3 = T.ElemBG }) end)
                        if type(cfg.Func) == "function" then task.spawn(cfg.Func) end
                    end)
                    return { Instance = btnObj, SetText = function(_, t) if btnObj.Parent then btnObj.Text = tostring(t or "") end end }
                end

                function GB:AddToggle(id, cfg)
                    cfg = type(cfg) == "table" and cfg or {}
                    local val = (cfg.Default == true)
                    local row = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 30),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Text = "",
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    corner(row, UDim.new(1, 0))
                    attachLiquidGlass(row, nil, { PeakTrans = 0.78, HoldTrans = 0.86, ZIndex = 15 })
                    track(cfg.Text or id, row)

                    new("TextLabel", {
                        Size = UDim2.new(1, -50, 1, 0),
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = tostring(cfg.Text or id),
                        TextSize = 12,
                        TextColor3 = T.TextMain,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 16,
                    }, row)

                    local trackBar = new("Frame", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, 0, 0.5, 0),
                        Size = UDim2.fromOffset(40, 22),
                        BackgroundColor3 = val and T.AccentOn or T.AccentOff,
                        BorderSizePixel = 0,
                        ZIndex = 16,
                    }, row)
                    corner(trackBar, UDim.new(1, 0))
                    gradStroke(trackBar, 1, T.StrokeA, T.StrokeB, 75, 0.45)

                    local knob = new("Frame", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        Position = val and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                        Size = UDim2.fromOffset(16, 16),
                        BackgroundColor3 = val and T.KnobOn or T.KnobOff,
                        BorderSizePixel = 0,
                        ZIndex = 17,
                    }, trackBar)
                    corner(knob, UDim.new(1, 0))

                    local obj = { Value = val }
                    local function render(v)
                        tw(trackBar, 0.34, { BackgroundColor3 = v and T.AccentOn or T.AccentOff }, Enum.EasingStyle.Quart)
                        tw(knob, 0.36, {
                            Position = v and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                            BackgroundColor3 = v and T.KnobOn or T.KnobOff,
                        }, Enum.EasingStyle.Quart)
                    end
                    function obj:SetValue(v, silent)
                        v = (v == true)
                        self.Value = v
                        render(v)
                        if not silent and type(cfg.Callback) == "function" then task.spawn(cfg.Callback, v) end
                    end
                    row.Activated:Connect(function() obj:SetValue(not obj.Value) end)
                    if type(id) == "string" then
                        Lib.Toggles[id] = obj
                        Lib.Options[id] = obj
                    end
                    return obj
                end

                function GB:AddSlider(id, cfg)
                    cfg = type(cfg) == "table" and cfg or {}
                    local minV = tonumber(cfg.Min) or 0
                    local maxV = tonumber(cfg.Max) or 100
                    local rounding = tonumber(cfg.Rounding) or 0
                    local suffix = tostring(cfg.Suffix or "")
                    local val = math.clamp(tonumber(cfg.Default) or minV, minV, maxV)

                    local wrap = new("Frame", {
                        Size = UDim2.new(1, 0, 0, 42),
                        BackgroundTransparency = 1,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    track(cfg.Text or id, wrap)

                    new("TextLabel", {
                        Size = UDim2.new(1, -78, 0, 18),
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = tostring(cfg.Text or id),
                        TextSize = 11,
                        TextColor3 = T.TextMain,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        ZIndex = 16,
                    }, wrap)

                    local valLbl = new("TextLabel", {
                        AnchorPoint = Vector2.new(1, 0),
                        Position = UDim2.new(1, 0, 0, 0),
                        Size = UDim2.fromOffset(76, 18),
                        BackgroundTransparency = 1,
                        Font = T.FontBold,
                        Text = "",
                        TextSize = 11,
                        TextColor3 = T.TextSub,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        ZIndex = 16,
                    }, wrap)

                    local barBg = new("TextButton", {
                        Position = UDim2.fromOffset(0, 26),
                        Size = UDim2.new(1, 0, 0, 7),
                        BackgroundColor3 = T.AccentOff,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Text = "",
                        ZIndex = 16,
                    }, wrap)
                    corner(barBg, UDim.new(1, 0))

                    local fill = new("Frame", {
                        Size = UDim2.new(0, 0, 1, 0),
                        BackgroundColor3 = T.AccentOn,
                        BorderSizePixel = 0,
                        ZIndex = 17,
                    }, barBg)
                    corner(fill, UDim.new(1, 0))

                    local dot = new("Frame", {
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.fromOffset(13, 13),
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BorderSizePixel = 0,
                        ZIndex = 18,
                    }, barBg)
                    corner(dot, UDim.new(1, 0))
                    local dotHalo = new("Frame", {
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.new(0.5, 0, 0.5, 0),
                        Size = UDim2.fromOffset(14, 14),
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ZIndex = 17,
                    }, dot)
                    corner(dotHalo, UDim.new(1, 0))

                    local function fmtVal(v)
                        if type(cfg.FormatDisplayValue) == "function" then
                            local ok, s = pcall(cfg.FormatDisplayValue, cfg, v)
                            if ok and s ~= nil then return tostring(s) end
                        end
                        if rounding <= 0 then
                            return tostring(math.floor(v + 0.5)) .. suffix
                        end
                        return string.format("%." .. tostring(rounding) .. "f", v) .. suffix
                    end

                    local obj = { Value = val }
                    local function render(v)
                        local pct = (maxV == minV) and 0 or math.clamp((v - minV) / (maxV - minV), 0, 1)
                        tw(fill, 0.14, { Size = UDim2.new(pct, 0, 1, 0) }, Enum.EasingStyle.Sine)
                        tw(dot, 0.14, { Position = UDim2.new(pct, 0, 0.5, 0) }, Enum.EasingStyle.Sine)
                        valLbl.Text = fmtVal(v)
                    end
                    function obj:SetValue(v, silent)
                        local n = tonumber(v) or minV
                        if rounding <= 0 then n = math.floor(n + 0.5)
                        else local m = 10 ^ rounding; n = math.floor(n * m + 0.5) / m end
                        n = math.clamp(n, minV, maxV)
                        self.Value = n
                        render(n)
                        if not silent and type(cfg.Callback) == "function" then task.spawn(cfg.Callback, n) end
                    end
                    render(val)

                    local sliding = false
                    local function updateFromX(x)
                        local absPos = barBg.AbsolutePosition.X
                        local absSize = math.max(1, barBg.AbsoluteSize.X)
                        obj:SetValue(minV + (maxV - minV) * math.clamp((x - absPos) / absSize, 0, 1))
                    end
                    barBg.InputBegan:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            sliding = true; updateFromX(inp.Position.X)
                            tw(dot, 0.20, { Size = UDim2.fromOffset(16, 16) }, Enum.EasingStyle.Back)
                            tw(dotHalo, 0.26, { Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 0.72 }, Enum.EasingStyle.Quart)
                        end
                    end)
                    Lib:GiveSignal(UIS.InputChanged:Connect(function(inp)
                        if sliding and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                            updateFromX(inp.Position.X)
                        end
                    end))
                    Lib:GiveSignal(UIS.InputEnded:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            if sliding then
                                sliding = false
                                tw(dot, 0.24, { Size = UDim2.fromOffset(13, 13) }, Enum.EasingStyle.Quart)
                                tw(dotHalo, 0.38, { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
                            end
                        end
                    end))
                    if type(id) == "string" then Lib.Options[id] = obj end
                    return obj
                end

                function GB:AddInput(id, cfg)
                    cfg = type(cfg) == "table" and cfg or {}
                    local wrap = new("Frame", {
                        Size = UDim2.new(1, 0, 0, 48),
                        BackgroundTransparency = 1,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    track(cfg.Text or id, wrap)

                    new("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 16),
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = tostring(cfg.Text or id),
                        TextSize = 11,
                        TextColor3 = T.TextSub,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 16,
                    }, wrap)

                    local box = new("TextBox", {
                        Position = UDim2.fromOffset(0, 20),
                        Size = UDim2.new(1, 0, 0, 28),
                        BackgroundColor3 = T.ElemBG,
                        BackgroundTransparency = 0.25,
                        BorderSizePixel = 0,
                        Font = T.FontMain,
                        Text = tostring(cfg.Default or ""),
                        PlaceholderText = tostring(cfg.Placeholder or cfg.PlaceholderText or ""),
                        PlaceholderColor3 = T.TextDim,
                        TextSize = 11,
                        TextColor3 = T.TextMain,
                        ClearTextOnFocus = (cfg.ClearTextOnFocus == true),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        ZIndex = 16,
                    }, wrap)
                    corner(box, UDim.new(1, 0))
                    gradStroke(box, 1, T.StrokeA, T.StrokeB, 75, 0.35)
                    new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)

                    local obj = { Value = tostring(cfg.Default or "") }
                    function obj:SetValue(v, silent)
                        self.Value = tostring(v or "")
                        box.Text = self.Value
                        if not silent and type(cfg.Callback) == "function" then task.spawn(cfg.Callback, self.Value) end
                    end
                    box.FocusLost:Connect(function()
                        local t = box.Text
                        if cfg.Numeric then local n = tonumber(t); if n then t = tostring(n) end end
                        obj.Value = t
                        if type(cfg.Callback) == "function" then task.spawn(cfg.Callback, t) end
                    end)
                    if not cfg.Finished then
                        box:GetPropertyChangedSignal("Text"):Connect(function()
                            obj.Value = box.Text
                            if type(cfg.Callback) == "function" then task.spawn(cfg.Callback, box.Text) end
                        end)
                    end
                    if type(id) == "string" then Lib.Options[id] = obj end
                    return obj
                end

                function GB:AddDropdown(id, cfg)
                    cfg = type(cfg) == "table" and cfg or {}
                    local multi = (cfg.Multi == true)
                    local rawVals = cfg.Values or {}
                    local items = {}
                    if #rawVals > 0 then
                        for _, v in ipairs(rawVals) do table.insert(items, { key = tostring(v), label = tostring(v), val = v }) end
                    else
                        for k, v in pairs(rawVals) do
                            if multi then table.insert(items, { key = k, label = tostring(v), val = k })
                            else table.insert(items, { key = k, label = tostring(k), val = v }) end
                        end
                        table.sort(items, function(a, b) return a.label < b.label end)
                    end

                    local wrap = new("Frame", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        LayoutOrder = nextOrder(),
                        ZIndex = 15,
                    }, card)
                    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, wrap)
                    track(cfg.Text or id, wrap)

                    new("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 16),
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = tostring(cfg.Text or id),
                        TextSize = 11,
                        TextColor3 = T.TextSub,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 1,
                        ZIndex = 16,
                    }, wrap)

                    local head = new("TextButton", {
                        Size = UDim2.new(1, 0, 0, 30),
                        BackgroundColor3 = T.ElemBG,
                        BackgroundTransparency = 0.22,
                        BorderSizePixel = 0,
                        AutoButtonColor = false,
                        Text = "",
                        LayoutOrder = 2,
                        ZIndex = 16,
                    }, wrap)
                    corner(head, UDim.new(1, 0))
                    gradStroke(head, 1, T.StrokeA, T.StrokeB, 75, 0.35)

                    local headLbl = new("TextLabel", {
                        Position = UDim2.fromOffset(12, 0),
                        Size = UDim2.new(1, -30, 1, 0),
                        BackgroundTransparency = 1,
                        Font = T.FontMain,
                        Text = "请选择…",
                        TextSize = 11,
                        TextColor3 = T.TextMain,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        ZIndex = 17,
                    }, head)
                    local arrow = new("TextLabel", {
                        AnchorPoint = Vector2.new(1, 0.5),
                        Position = UDim2.new(1, -12, 0.5, 0),
                        Size = UDim2.fromOffset(14, 14),
                        BackgroundTransparency = 1,
                        Font = T.FontBold,
                        Text = "▾",
                        TextSize = 12,
                        TextColor3 = T.TextSub,
                        ZIndex = 17,
                    }, head)

                    local listFrame = new("Frame", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = T.SideBG,
                        BackgroundTransparency = 0.16,
                        BorderSizePixel = 0,
                        Visible = false,
                        LayoutOrder = 3,
                        ZIndex = 16,
                    }, wrap)
                    corner(listFrame, 14)
                    gradStroke(listFrame, 1, T.StrokeA, T.StrokeB, 75, 0.32)
                    new("UIPadding", {
                        PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
                    }, listFrame)
                    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, listFrame)

                    local obj = { Value = multi and {} or cfg.Default }
                    local itemBtns = {}

                    local function updateHead()
                        if multi then
                            local sel = {}
                            for _, it in ipairs(items) do
                                if obj.Value[it.key] then table.insert(sel, it.label) end
                            end
                            headLbl.Text = (#sel > 0) and table.concat(sel, ", ") or "未选择"
                        else
                            local shown = tostring(obj.Value or "请选择")
                            for _, it in ipairs(items) do
                                if it.val == obj.Value or it.key == obj.Value then shown = it.label; break end
                            end
                            headLbl.Text = shown
                        end
                    end

                    local function refreshBtns()
                        for _, entry in ipairs(itemBtns) do
                            local active = multi and (obj.Value[entry.it.key] == true)
                                or (obj.Value == entry.it.val or obj.Value == entry.it.key)
                            tw(entry.btn, 0.22, {
                                BackgroundColor3 = active and T.AccentOn or T.ElemBG,
                                BackgroundTransparency = active and 0.12 or 0.45,
                                TextColor3 = active and Color3.fromRGB(16, 16, 18) or T.TextMain,
                            })
                        end
                        updateHead()
                    end

                    local function rebuildItemButtons()
                        for _, entry in ipairs(itemBtns) do
                            if entry.btn and entry.btn.Parent then entry.btn:Destroy() end
                        end
                        itemBtns = {}
                        for idx, it in ipairs(items) do
                            local ib = new("TextButton", {
                                Size = UDim2.new(1, 0, 0, 26),
                                BackgroundColor3 = T.ElemBG,
                                BackgroundTransparency = 0.45,
                                BorderSizePixel = 0,
                                AutoButtonColor = false,
                                Font = T.FontMain,
                                Text = it.label,
                                TextSize = 11,
                                TextColor3 = T.TextMain,
                                LayoutOrder = idx,
                                ZIndex = 17,
                            }, listFrame)
                            corner(ib, UDim.new(1, 0))
                            table.insert(itemBtns, { it = it, btn = ib })
                            ib.Activated:Connect(function()
                                if multi then
                                    obj.Value[it.key] = not (obj.Value[it.key] == true)
                                    refreshBtns()
                                    if type(cfg.Callback) == "function" then task.spawn(cfg.Callback, obj.Value) end
                                else
                                    obj.Value = it.val
                                    refreshBtns()
                                    tw(arrow, 0.25, { Rotation = 0 })
                                    listFrame.Visible = false
                                    if type(cfg.Callback) == "function" then task.spawn(cfg.Callback, it.val) end
                                end
                            end)
                        end
                        refreshBtns()
                    end
                    rebuildItemButtons()

                    head.Activated:Connect(function()
                        local open = not listFrame.Visible
                        listFrame.Visible = open
                        tw(arrow, 0.28, { Rotation = open and 180 or 0 }, Enum.EasingStyle.Quart)
                        if open then
                            for _, entry in ipairs(itemBtns) do
                                entry.btn.TextTransparency = 1
                                tw(entry.btn, 0.28, { TextTransparency = 0 })
                            end
                        end
                    end)
                    function obj:SetValue(v, silent)
                        self.Value = v
                        refreshBtns()
                        if not silent and type(cfg.Callback) == "function" then task.spawn(cfg.Callback, v) end
                    end
                    function obj:SetValues(values)
                        values = type(values) == "table" and values or {}
                        for i = #items, 1, -1 do items[i] = nil end
                        if #values > 0 then
                            for _, v in ipairs(values) do
                                table.insert(items, { key = tostring(v), label = tostring(v), val = v })
                            end
                        else
                            for k, v in pairs(values) do
                                if multi then
                                    table.insert(items, { key = k, label = tostring(v), val = k })
                                else
                                    table.insert(items, { key = k, label = tostring(k), val = v })
                                end
                            end
                            table.sort(items, function(a, b) return a.label < b.label end)
                        end
                        if multi then
                            self.Value = type(self.Value) == "table" and self.Value or {}
                        else
                            local found = false
                            for _, it in ipairs(items) do
                                if it.val == self.Value or it.key == self.Value then found = true break end
                            end
                            if not found then self.Value = nil end
                        end
                        listFrame.Visible = false
                        tw(arrow, 0.20, { Rotation = 0 })
                        rebuildItemButtons()
                    end
                    if type(id) == "string" then Lib.Options[id] = obj end
                    return obj
                end

                return GB
            end

            function Tab:AddGroupbox(cfg)
                cfg = type(cfg) == "table" and cfg or { Name = tostring(cfg or "") }
                return makeGroupbox(cfg.Side or "Left", cfg.Name or "")
            end
            function Tab:AddLeftGroupbox(name) return makeGroupbox("Left", name) end
            function Tab:AddRightGroupbox(name) return makeGroupbox("Right", name) end
            return Tab
        end

        -- ===================== Built-in Dashboard Console Tab (zerohub 2x2 style) =====================
        local dashTab = Window:AddTab("控制台", "home")
        local dashPage = dashTab.Frame
        local function makeDashCard(parent, height, order)
            local card = new("Frame", {
                Size = UDim2.new(1, 0, 0, height),
                BackgroundColor3 = T.CardBG,
                BackgroundTransparency = T.CardTrans,
                BorderSizePixel = 0,
                LayoutOrder = order,
                ZIndex = 14,
            }, parent)
            corner(card, T.CardRadius)
            local sc = new("UIScale", { Scale = 1 }, card)
            gradStroke(card, 1, T.StrokeA, T.StrokeB, 78, 0.22)
            table.insert(dashTab._cards, { card = card, scale = sc })
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
            }, card)
            return card
        end

        local dashStack = new("Frame", {
            Position = UDim2.fromOffset(2, 0),
            Size = UDim2.new(1, -16, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 13,
        }, dashPage)
        new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, dashStack)

        local gridHolder = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 13,
        }, dashStack)
        local gridColL, gridColR
        if useSingleCol then
            gridColL = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, ZIndex = 13,
            }, gridHolder)
            new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, gridColL)
            gridColR = gridColL
        else
            gridColL = new("Frame", {
                Size = UDim2.new(0.5, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, ZIndex = 13,
            }, gridHolder)
            new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, gridColL)
            gridColR = new("Frame", {
                Position = UDim2.new(0.5, 8, 0, 0),
                Size = UDim2.new(0.5, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1, ZIndex = 13,
            }, gridHolder)
            new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 16) }, gridColR)
        end

        -- 20-bar mini chart factory (matches 39861.png)
        local function makeBarCard(parent, title, order, maxVal)
            local card = makeDashCard(parent, 124, order)
            new("TextLabel", {
                Size = UDim2.fromOffset(80, 18),
                BackgroundTransparency = 1,
                Font = T.FontMain,
                Text = title,
                TextSize = 11,
                TextColor3 = T.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 15,
            }, card)
            local bigNum = new("TextLabel", {
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, 0, 0, -2),
                Size = UDim2.fromOffset(100, 26),
                BackgroundTransparency = 1,
                Font = T.FontBold,
                Text = "--",
                TextSize = 21,
                TextColor3 = T.TextMain,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 15,
            }, card)

            local chart = new("Frame", {
                Position = UDim2.new(0, 0, 0, 30),
                Size = UDim2.new(1, 0, 0, 50),
                BackgroundTransparency = 1,
                ZIndex = 15,
            }, card)
            local bars = {}
            local barCount = 20
            local history = {}
            for i = 1, barCount do
                history[i] = 0.08
                local slot = new("Frame", {
                    AnchorPoint = Vector2.new(0, 1),
                    Position = UDim2.new((i - 1) / barCount, 1, 1, 0),
                    Size = UDim2.new(1 / barCount, -3, 0.08, 0),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BorderSizePixel = 0,
                    ZIndex = 16,
                }, chart)
                corner(slot, UDim.new(1, 0))
                new("UIGradient", {
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 240, 248)),
                        ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 92, 102)),
                    }),
                    Rotation = 90,
                }, slot)
                bars[i] = slot
            end

            -- Bottom axis labels (0s / 30s / 60s)
            local axis = new("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, 0, 1, 2),
                Size = UDim2.new(1, 0, 0, 14),
                BackgroundTransparency = 1,
                ZIndex = 15,
            }, card)
            new("TextLabel", {
                Size = UDim2.fromOffset(30, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = "0s", TextSize = 9, TextColor3 = T.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16,
            }, axis)
            new("TextLabel", {
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
                Size = UDim2.fromOffset(34, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = "30s", TextSize = 9, TextColor3 = T.TextDim, ZIndex = 16,
            }, axis)
            new("TextLabel", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.fromOffset(30, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = "60s", TextSize = 9, TextColor3 = T.TextDim,
                TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 16,
            }, axis)

            return function(val)
                bigNum.Text = tostring(math.floor(val + 0.5))
                local norm = math.clamp(val / math.max(1, maxVal), 0.10, 1.0)
                table.remove(history, 1)
                table.insert(history, norm)
                for i = 1, barCount do
                    tw(bars[i], 0.32, { Size = UDim2.new(1 / barCount, -3, history[i], 0) }, Enum.EasingStyle.Quart)
                end
            end
        end

        local pushFPS = makeBarCard(gridColL, "FPS", 1, 144)
        local pushPing = makeBarCard(gridColR, "ms", 1, 250)

        -- Player info card (bottom-left)
        local profileCard = makeDashCard(gridColL, 114, 2)
        new("TextLabel", {
            Size = UDim2.new(1, -60, 0, 20),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = tostring(lp.DisplayName),
            TextSize = 14,
            TextColor3 = T.TextMain,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 15,
        }, profileCard)
        new("TextLabel", {
            Position = UDim2.fromOffset(0, 26),
            Size = UDim2.new(1, -60, 0, 16),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = "ID  " .. tostring(lp.UserId),
            TextSize = 11,
            TextColor3 = T.TextSub,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
        }, profileCard)
        new("TextLabel", {
            Position = UDim2.fromOffset(0, 46),
            Size = UDim2.new(1, -60, 0, 16),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = "内核  " .. getExecutorName(),
            TextSize = 11,
            TextColor3 = T.TextSub,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 15,
        }, profileCard)
        local uptimeLbl = new("TextLabel", {
            Position = UDim2.fromOffset(0, 66),
            Size = UDim2.new(1, -60, 0, 16),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = "时长  00:00:00",
            TextSize = 11,
            TextColor3 = T.TextSub,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
        }, profileCard)

        local avatar = new("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(50, 50),
            BackgroundColor3 = T.ElemBG,
            BorderSizePixel = 0,
            Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(lp.UserId) .. "&w=150&h=150",
            ScaleType = Enum.ScaleType.Crop,
            ZIndex = 15,
        }, profileCard)
        corner(avatar, UDim.new(1, 0))
        gradStroke(avatar, 1, T.StrokeGlow, T.StrokeB, 75, 0.25)

        -- Game info card (bottom-right) with real Roblox GameIcon + Copy JobId
        local gameCard = makeDashCard(gridColR, 114, 2)
        local gameIcon = new("ImageLabel", {
            Position = UDim2.fromOffset(0, 6),
            Size = UDim2.fromOffset(72, 72),
            BackgroundColor3 = T.ElemBG,
            BorderSizePixel = 0,
            Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=150&h=150",
            ScaleType = Enum.ScaleType.Crop,
            ZIndex = 15,
        }, gameCard)
        corner(gameIcon, 20)
        gradStroke(gameIcon, 1, T.StrokeA, T.StrokeB, 75, 0.28)
        task.delay(2.5, function()
            if gameIcon.Parent and not gameIcon.IsLoaded then
                gameIcon.Image = "rbxthumb://type=GameThumbnail&id=" .. tostring(game.PlaceId) .. "&w=480&h=270"
            end
        end)

        local gameNameLbl = new("TextLabel", {
            Position = UDim2.fromOffset(86, 8),
            Size = UDim2.new(1, -86, 0, 20),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = titleText,
            TextSize = 13,
            TextColor3 = T.TextMain,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 15,
        }, gameCard)
        task.spawn(function()
            local ok, info = pcall(function()
                return MarketplaceService:GetProductInfo(game.PlaceId)
            end)
            if ok and info and info.Name and gameNameLbl.Parent then
                gameNameLbl.Text = tostring(info.Name)
            end
        end)

        local playerCntLbl = new("TextLabel", {
            Position = UDim2.fromOffset(86, 30),
            Size = UDim2.new(1, -86, 0, 16),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = string.format("在线  %d / %d", #Players:GetPlayers(), Players.MaxPlayers),
            TextSize = 11,
            TextColor3 = T.TextSub,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
        }, gameCard)

        local copyBtn = new("TextButton", {
            Position = UDim2.fromOffset(86, 54),
            Size = UDim2.new(1, -86, 0, 26),
            BackgroundColor3 = T.ElemBG,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = T.FontMain,
            Text = "Copy JobId",
            TextSize = 11,
            TextColor3 = T.TextMain,
            ZIndex = 16,
        }, gameCard)
        corner(copyBtn, UDim.new(1, 0))
        local copyStroke = gradStroke(copyBtn, 1, T.StrokeA, T.StrokeB, 75, 0.3)
        attachLiquidGlass(copyBtn, copyStroke, { PeakTrans = 0.64, HoldTrans = 0.76, ZIndex = 16 })
        local cbScale = new("UIScale", { Scale = 1 }, copyBtn)
        copyBtn.MouseEnter:Connect(function() tw(copyBtn, 0.22, { BackgroundColor3 = T.ElemHover }) end)
        copyBtn.MouseLeave:Connect(function() tw(copyBtn, 0.28, { BackgroundColor3 = T.ElemBG }) end)
        copyBtn.Activated:Connect(function()
            cbScale.Scale = 0.94
            tw(cbScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
            local ok = pcall(function()
                if type(setclipboard) == "function" then
                    setclipboard(tostring(game.JobId))
                elseif type(toclipboard) == "function" then
                    toclipboard(tostring(game.JobId))
                end
            end)
            Lib:Notify(ok and "已复制当前服务器 JobId" or ("JobId: " .. tostring(game.JobId)), 2.5)
        end)

        -- Dedicated Server Player Count card (numeric only, smooth X-axis horizontal rolling wheel animation)
        local countCard = makeDashCard(dashStack, 76, 2)
        new("TextLabel", {
            Position = UDim2.fromOffset(0, 4),
            Size = UDim2.fromOffset(180, 20),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = "在线人数",
            TextSize = 13,
            TextColor3 = T.TextMain,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
        }, countCard)
        new("TextLabel", {
            Position = UDim2.fromOffset(0, 26),
            Size = UDim2.fromOffset(180, 16),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = string.format("上限  %d", Players.MaxPlayers),
            TextSize = 10,
            TextColor3 = T.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 15,
        }, countCard)

        -- Subtle delta badge (▲ +1 / ▼ -1)
        local deltaBadge = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -118, 0.5, 0),
            Size = UDim2.fromOffset(58, 22),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = "",
            TextSize = 11,
            TextColor3 = T.TextSub,
            TextTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 16,
        }, countCard)
        deltaBadge:SetAttribute("ZH_SkipEdgeFade", true)

        -- Clipped horizontal wheel viewport for smooth X-axis rolling digits
        local reelView = new("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -34, 0.5, 0),
            Size = UDim2.fromOffset(82, 42),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = 15,
        }, countCard)
        new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 5),
            Size = UDim2.fromOffset(30, 20),
            BackgroundTransparency = 1,
            Font = T.FontMain,
            Text = "人",
            TextSize = 12,
            TextColor3 = T.TextDim,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 15,
        }, countCard)

        local lastPlayerCount = #Players:GetPlayers()
        local activeNumLbl = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = tostring(lastPlayerCount),
            TextSize = 30,
            TextColor3 = T.TextMain,
            TextTransparency = 0,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 16,
        }, reelView)
        activeNumLbl:SetAttribute("ZH_SkipEdgeFade", true)

        local deltaTok = 0
        local function setRollingPlayerCount(newCount)
            newCount = math.max(0, math.floor(tonumber(newCount) or 0))
            if newCount == lastPlayerCount then return end
            local diff = newCount - lastPlayerCount
            local dir = (diff > 0) and 1 or -1
            lastPlayerCount = newCount

            -- Slide old number out along X axis while fading out
            local oldLbl = activeNumLbl
            tw(oldLbl, 0.42, {
                Position = UDim2.new(1, -dir * 34, 0.5, 0),
                TextTransparency = 1,
            }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            task.delay(0.45, function()
                if oldLbl and oldLbl.Parent then oldLbl:Destroy() end
            end)

            -- Slide new number in from the opposite X side like a horizontal wheel/reel
            local nextLbl = new("TextLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, dir * 34, 0.5, 0),
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                Font = T.FontBold,
                Text = tostring(newCount),
                TextSize = 30,
                TextColor3 = T.TextMain,
                TextTransparency = 1,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 16,
            }, reelView)
            nextLbl:SetAttribute("ZH_SkipEdgeFade", true)
            activeNumLbl = nextLbl
            tw(nextLbl, 0.50, {
                Position = UDim2.new(1, 0, 0.5, 0),
                TextTransparency = 0,
            }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

            -- Subtle directional delta indicator sliding in along X
            deltaTok = deltaTok + 1
            local myTok = deltaTok
            deltaBadge.Text = (diff > 0) and ("▲ +" .. tostring(diff)) or ("▼ " .. tostring(diff))
            deltaBadge.TextColor3 = (diff > 0) and Color3.fromRGB(235, 240, 245) or Color3.fromRGB(165, 165, 178)
            deltaBadge.Position = UDim2.new(1, -118 + dir * 12, 0.5, 0)
            deltaBadge.TextTransparency = 1
            tw(deltaBadge, 0.34, {
                Position = UDim2.new(1, -118, 0.5, 0),
                TextTransparency = 0.08,
            }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            task.delay(1.8, function()
                if deltaTok ~= myTok or not deltaBadge.Parent then return end
                tw(deltaBadge, 0.45, {
                    Position = UDim2.new(1, -118 - dir * 10, 0.5, 0),
                    TextTransparency = 1,
                }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
            end)
        end

        Lib:GiveSignal(Players.PlayerAdded:Connect(function()
            task.defer(function()
                local c = #Players:GetPlayers()
                setRollingPlayerCount(c)
                if playerCntLbl.Parent then
                    playerCntLbl.Text = string.format("在线  %d / %d", c, Players.MaxPlayers)
                end
            end)
        end))
        Lib:GiveSignal(Players.PlayerRemoving:Connect(function()
            task.defer(function()
                local c = #Players:GetPlayers()
                setRollingPlayerCount(c)
                if playerCntLbl.Parent then
                    playerCntLbl.Text = string.format("在线  %d / %d", c, Players.MaxPlayers)
                end
            end)
        end))

        -- Shared live telemetry updater (updates top bar pill + 20-bar charts + uptime + rolling players)
        local startClock = os.clock()
        local frames, acc = 0, 0
        local chartAcc = 0
        local pingItem
        pcall(function() pingItem = Stats.Network.ServerStatsItem["Data Ping"] end)
        Lib:GiveSignal(RunService.RenderStepped:Connect(function(dt)
            frames = frames + 1
            acc = acc + dt
            chartAcc = chartAcc + dt
            if acc < 0.8 then return end
            local fps = math.floor(frames / acc + 0.5)
            frames, acc = 0, 0
            local ms = 0
            if pingItem then
                local ok, v = pcall(function() return math.floor(pingItem:GetValue() + 0.5) end)
                if ok and v then ms = v end
            end
            if statPill.Visible then
                statPill.Text = string.format("%d FPS · %dms", fps, ms)
            end
            uptimeLbl.Text = "时长  " .. fmtClock(os.clock() - startClock)
            local pCount = #Players:GetPlayers()
            playerCntLbl.Text = string.format("在线  %d / %d", pCount, Players.MaxPlayers)
            setRollingPlayerCount(pCount)
            if chartAcc >= 1.5 then
                chartAcc = 0
                pushFPS(fps)
                pushPing(ms)
            end
        end))

        return Window
    end

    return Lib
end


local okUI, Obsidian = pcall(__ZH_CREATE_LIB)
if not okUI or type(Obsidian) ~= "table" then
    local err = tostring(Obsidian)
    warn("[HUB] ZeroGlass UI 初始化失败:", err)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "布娃娃 UI 初始化失败",
            Text = err:sub(1, 120),
            Duration = 8,
        })
    end)
    return "UI_INIT_FAIL: " .. err
end
getgenv().__HUB_OBSIDIAN = Obsidian
Obsidian.ForceCheckbox = false
local Toggles, Options = Obsidian.Toggles, Obsidian.Options

local function alive() return getgenv().__HUB_OBSIDIAN==Obsidian and not Obsidian.Unloaded end
local function loopUI(gap,fn)
    task.spawn(function()
        while alive() do pcall(fn);task.wait(gap) end
    end)
end
local function notify(msg) pcall(function() Obsidian:Notify(tostring(msg),2) end) end
local function spawnDo(fn) return function(...) task.spawn(fn,...) end end

-- 开关与运行状态双向同步（模块自行停止时开关跟着关）
local function syncToggle(idx,running)
    local t=Toggles[idx]
    if t and t.Value~=running then pcall(function() t:SetValue(running) end) end
end

local Window=Obsidian:CreateWindow({
    Title="破坏一个布娃娃以获得力量",Footer="Defeat Ragdolls for Powers",
    CornerRadius=16,Font=Enum.Font.GothamMedium,
    NotifySide="Right",ShowCustomCursor=false,AlwaysOnTop=true,
})
WU_BG.apply(Obsidian, Window)

local function runToggle(g,idx,text,mod,flag)
    g:AddToggle(idx,{Text=text,Default=false,Callback=spawnDo(function(v)
        if v then mod.start() else mod.stop() end
    end)})
    return function() syncToggle(idx,mod._S[flag or "running"]==true) end
end

local function ownedNames()
    local t={}
    for _,e in ipairs(EQUIP._owned()) do t[#t+1]=e.name end
    return t
end
local function sameList(a,b)
    if #a~=#b then return false end
    for i=1,#a do if a[i]~=b[i] then return false end end
    return true
end

-- ===== 打怪捡物 =====
do
    local tab=Window:AddTab("打怪捡物","swords")
    local g1=tab:AddGroupbox({Side="Left",Name="控制"})
    local sync=runToggle(g1,"H_On","自动打怪捡物",NPC)
    g1:AddButton({Text="重置计数",Func=function() NPC.reset() end})
    local g2=tab:AddGroupbox({Side="Right",Name="参数"})
    g2:AddToggle("H_PickEn",{Text="击杀后捡物",Default=NPC._CFG.pickEnable,Callback=function(v) NPC.setPick(v) end})
    g2:AddSlider("H_Dist",{Text="贴身距离",Default=NPC._CFG.distance,Min=0.5,Max=12,Rounding=1,Compact=true,Callback=function(v) NPC.setDistance(v) end})
    g2:AddSlider("H_Range",{Text="搜索范围",Default=NPC._CFG.maxRange,Min=10,Max=1000,Rounding=0,Compact=true,Callback=function(v) NPC.setMaxRange(v) end})
    g2:AddSlider("H_PickWait",{Text="掉落等待",Default=NPC._CFG.pickWait,Min=0.1,Max=5,Rounding=1,Compact=true,Suffix=" s",Callback=function(v) NPC.setPickDelay(v) end})
    loopUI(0.3,sync)
end

-- ===== 自动升级 =====
do
    local tab=Window:AddTab("自动升级","trending-up")
    local g1=tab:AddGroupbox({Side="Left",Name="控制"})
    local sync=runToggle(g1,"U_On","自动升级",UPG)
    g1:AddButton({Text="重置计数",Func=function() UPG.reset() end})
    local g2=tab:AddGroupbox({Side="Right",Name="省钱闸门"})
    g2:AddSlider("U_MaxCost",{Text="单价上限",Default=UPG._CFG.maxUnitCost,Min=2,Max=40,Rounding=0,Compact=true,Callback=function(v) UPG.setMaxCost(v) end})
    g2:AddSlider("U_Budget",{Text="本轮预算",Default=UPG._CFG.budget,Min=1,Max=100,Rounding=0,Compact=true,Callback=function(v) UPG.setBudget(v) end})
    g2:AddSlider("U_Reserve",{Text="保留余额",Default=UPG._CFG.reserve,Min=0,Max=50,Rounding=0,Compact=true,Callback=function(v) UPG.setReserve(v) end})
    g2:AddSlider("U_Interval",{Text="间隔",Default=UPG._CFG.interval,Min=0.5,Max=5,Rounding=1,Compact=true,Suffix=" s",Callback=function(v) UPG.setInterval(v) end})
    loopUI(0.3,sync)
end

-- ===== 领奖 =====
do
    local tab=Window:AddTab("领奖","gift")
    local g1=tab:AddGroupbox({Side="Left",Name="控制"})
    local sync=runToggle(g1,"R_On","自动领奖",REWARD)
    local g2=tab:AddGroupbox({Side="Right",Name="手动"})
    g2:AddButton({Text="领每日",Func=spawnDo(function() notify(REWARD.claimDailyNow()) end)})
    g2:AddButton({Text="领时间奖励",Func=spawnDo(function() notify(REWARD.claimTimeNow()) end)})
    loopUI(0.5,function()
        REWARD._refresh()
        sync()
    end)
end

-- ===== 模式 =====
do
    local tab=Window:AddTab("模式","globe")
    local g=tab:AddGroupbox({Side="Left",Name="游戏模式"})
    local busy=false
    local function switch(fn)
        if busy then return end
        busy=true
        task.spawn(function() pcall(fn);busy=false end)
    end
    g:AddToggle("M_Zombie",{Text="僵尸模式",Default=false,Callback=function(v)
        if busy then return end
        switch(function()
            if v then if MODE.current()~="Zombies" then MODE.zombies() end
            elseif MODE.current()=="Zombies" then MODE.city() end
        end)
    end})
    g:AddToggle("M_Sandbox",{Text="沙盒模式",Default=false,Callback=function(v)
        if busy then return end
        switch(function()
            if v then if MODE.current()~="Sandbox" then MODE.sandbox() end
            elseif MODE.current()=="Sandbox" then MODE.city() end
        end)
    end})
    loopUI(0.5,function()
        local cur=MODE.current()
        if not busy then
            syncToggle("M_Zombie",cur=="Zombies")
            syncToggle("M_Sandbox",cur=="Sandbox")
        end
    end)
end

-- ===== 角色 =====
do
    local tab=Window:AddTab("角色","user")
    local D=CHAR._DEF
    local function clampTo(v,a,b) return math.max(a,math.min(b,tonumber(v) or a)) end
    local g=tab:AddGroupbox({Side="Left",Name="移动"})
    local g2=tab:AddGroupbox({Side="Right",Name="视角 / 工具"})

    -- 开关 + 滑块：开=应用滑块值，关=还原
    local function feature(box,id,text,min,max,def,rounding,apply,restore,suffix)
        box:AddToggle(id.."_T",{Text=text,Default=false,Callback=function(v)
            if v then apply(Options[id].Value) else restore() end
        end})
        box:AddSlider(id,{Text="  数值",Default=def,Min=min,Max=max,Rounding=rounding,Compact=true,Suffix=suffix,
            Callback=function(v) if Toggles[id.."_T"].Value then apply(v) end end})
    end
    feature(g,"C_Inertia","速度倍率",1,12,5,1,function(v) CHAR.setInertia(v) end,function() CHAR.setInertia(1) end,"x")
    feature(g,"C_Jump","高跳",50,200,clampTo(math.max(tonumber(D.jump) or 50,100),50,200),0,function(v) CHAR.setJump(v) end,function() CHAR.setJump(D.jump) end)
    feature(g,"C_Dash","冲刺距离",75,200,clampTo(math.max(tonumber(D.dodge) or 75,120),75,200),0,function(v) CHAR.setDash(v) end,function() CHAR.setDash(D.dodge) end)
    feature(g,"C_Spin","自转",0.02,0.3,0.1,2,function(v) CHAR.setSpin(v) end,function() CHAR.setSpin(0) end)
    feature(g2,"C_Fov","视野",60,120,clampTo(math.max(tonumber(D.fov) or 70,90),60,120),0,function(v) CHAR.setFov(v) end,function() CHAR.resetFov() end)
    feature(g2,"C_MaxZoom","缩放上限",20,300,clampTo(D.maxzoom,20,300),0,function(v) CHAR.setMaxZoom(v) end,function() CHAR.setMaxZoom(D.maxzoom) end)

    g2:AddDivider()
    g2:AddToggle("T_InfJump",{Text="无限跳",Default=UTIL._CFG.infJump,Callback=function(v) UTIL.setInfJump(v) end})
    g2:AddToggle("T_Noclip",{Text="穿墙",Default=UTIL._CFG.noclip,Callback=function(v) UTIL.setNoclip(v) end})
    g2:AddDivider()
    g2:AddButton({Text="全部还原",Func=function()
        CHAR.allOff();UTIL.reset()
        for _,id in ipairs({"C_Inertia_T","C_Jump_T","C_Dash_T","C_Spin_T","C_Fov_T","C_MaxZoom_T","T_InfJump","T_Noclip"}) do
            if Toggles[id] then pcall(function() Toggles[id]:SetValue(false) end) end
        end
    end})
end

-- ===== 僵尸刷 =====
do
    local tab=Window:AddTab("僵尸刷","skull")
    local g=tab:AddGroupbox({Side="Left",Name="控制"})
    local sync=runToggle(g,"Z_On","僵尸刷",ZOMB,"run")
    g:AddButton({Text="重置计数",Func=function() ZOMB.reset() end})
    local g2=tab:AddGroupbox({Side="Right",Name="参数"})
    g2:AddToggle("Z_Skill",{Text="自动技能",Default=ZOMB._CFG.useSkill,Callback=function(v)
        local msg=ZOMB.setSkill(v)
        if v and msg:find("无适配") then
            notify(msg);pcall(function() Toggles.Z_Skill:SetValue(false) end)
        end
    end})
    g2:AddToggle("Z_Popup",{Text="自动关倒地弹窗",Default=ZOMB._CFG.cleanPopup,Callback=function(v) ZOMB.setPopupClean(v) end})
    g2:AddSlider("Z_Height",{Text="悬停高度",Default=ZOMB._CFG.height,Min=4,Max=10,Rounding=0,Compact=true,Suffix=" m",Callback=function(v) ZOMB.setHeight(v) end})
    g2:AddSlider("Z_SkillCheck",{Text="技能检测间隔",Default=ZOMB._CFG.skillCheck,Min=0.05,Max=1,Rounding=2,Compact=true,Suffix=" s",Callback=function(v) ZOMB.setSkillCheck(v) end})
    g2:AddSlider("Z_RoleCheck",{Text="角色重检间隔",Default=ZOMB._CFG.roleCheck,Min=0.2,Max=5,Rounding=1,Compact=true,Suffix=" s",Callback=function(v) ZOMB.setRoleCheck(v) end})
    loopUI(0.5,sync)
end

-- ===== 性能 =====
do
    local tab=Window:AddTab("性能","zap")
    local g=tab:AddGroupbox({Side="Left",Name="优化"})
    local sync=runToggle(g,"P_On","性能优化",PERF,"run")
    loopUI(1,sync)
end

-- ===== 开包 =====
do
    local tab=Window:AddTab("开包","package")
    local g=tab:AddGroupbox({Side="Left",Name="开包"})
    local sync=runToggle(g,"K_On","自动开包",PACK,"run")
    g:AddButton({Text="开全部存包",Func=spawnDo(function() notify(PACK.openAllNow()) end)})
    g:AddButton({Text="重置计数",Func=function() PACK.reset() end})
    loopUI(0.5,sync)
end

-- ===== 装备 / 试炼 =====
do
    local tab=Window:AddTab("装备","shirt")
    local g=tab:AddGroupbox({Side="Left",Name="装备"})
    local names=ownedNames()
    g:AddDropdown("E_Pick",{Text="能力",Values=names})
    g:AddSlider("E_Slot",{Text="槽位",Default=PS.loadout and PS.loadout.open or 1,Min=1,Max=3,Rounding=0,Compact=true})
    g:AddButton({Text="设入槽位",Func=spawnDo(function()
        local n=Options.E_Pick.Value
        if n and n~="" then EQUIP.setSlot(Options.E_Slot.Value,n) else EQUIP._S.last="未选能力" end
    end)})
    local g2=tab:AddGroupbox({Side="Right",Name="试炼"})
    g2:AddButton({Text="买试炼",Func=spawnDo(function()
        local n=Options.E_Pick.Value
        notify(PROG.buyTrial(n and n~="" and n or nil))
    end)})
    g2:AddButton({Text="领奖",Func=spawnDo(function()
        local n=Options.E_Pick.Value
        notify(PROG.claimPrize(n and n~="" and n or nil))
    end)})
    loopUI(0.8,function()
        local now=ownedNames()
        if not sameList(now,names) then
            names=now
            Options.E_Pick:SetValues(names)
        end
    end)
end

-- ===== 美化 =====
do
    local tab=Window:AddTab("美化","gem")
    local g=tab:AddGroupbox({Side="Left",Name="本地显示"})
    g:AddToggle("B_On",{Text="开启",Default=BEAUTY._CFG.on,Callback=function(v) BEAUTY.setOn(v) end})
    g:AddButton({Text="预设：999,999",Func=function()
        BEAUTY.setVal("knockouts","999,999");BEAUTY.setVal("tokens","999,999")
        BEAUTY.setVal("gems","999,999");BEAUTY.setVal("drumsticks","999,999")
    end})
    g:AddButton({Text="预设：1.5M / 999K",Func=function()
        BEAUTY.setVal("knockouts","1.5M");BEAUTY.setVal("gems","999K")
        BEAUTY.setVal("tokens","99.9M");BEAUTY.setVal("drumsticks","500K")
    end})
    g:AddButton({Text="恢复默认",Func=function() BEAUTY.reset() end})
    local g2=tab:AddGroupbox({Side="Right",Name="自定义"})
    g2:AddSlider("B_KO",{Text="击杀数",Default=999999,Min=0,Max=1000000000,Rounding=0,Compact=true,Callback=function(v) BEAUTY.setVal("knockouts",v) end})
    g2:AddSlider("B_Tok",{Text="Tokens",Default=999999,Min=0,Max=1000000000,Rounding=0,Compact=true,Callback=function(v) BEAUTY.setVal("tokens",v) end})
    g2:AddSlider("B_Gem",{Text="钻石",Default=999999,Min=0,Max=1000000000,Rounding=0,Compact=true,Callback=function(v) BEAUTY.setVal("gems",v) end})
    g2:AddSlider("B_Drum",{Text="鸡腿",Default=999999,Min=0,Max=1000000000,Rounding=0,Compact=true,Callback=function(v) BEAUTY.setVal("drumsticks",v) end})
end

-- ===== 自动攻击（原地杀戮光环，人偶/僵尸通用）=====
do
    local tab=Window:AddTab("自动攻击","flame")
    local g=tab:AddGroupbox({Side="Left",Name="自动攻击"})
    g:AddToggle("A_On",{Text="开启自动攻击",Default=false,Callback=function(v)
        if v then notify(AURA.start()) else notify(AURA.stop()) end
        syncToggle("A_On",AURA._S.on)
    end})
    g:AddToggle("A_Fist",{Text="范围命中(伤害来源)",Default=true,Callback=function(v) AURA.setFist(v) end})
    g:AddToggle("A_Skill",{Text="角色技能辅助",Default=false,Callback=function(v) AURA.setSkill(v) end})
    g:AddDivider()
    g:AddButton({Text="重新探测当前角色技能",Func=function() AURA.detect();notify(AURA._S.last) end})
    local g2=tab:AddGroupbox({Side="Right",Name="参数"})
    g2:AddSlider("A_R",{Text="范围半径(m)",Default=3,Min=2,Max=10,Rounding=0,Compact=true,Callback=function(v) AURA.setRadius(v) end})
    g2:AddSlider("A_I",{Text="脉冲间隔(s)",Default=0.2,Min=0.12,Max=2,Rounding=2,Compact=true,Callback=function(v) AURA.setInterval(v) end})
    g2:AddSlider("A_SkillCheck",{Text="技能检测间隔",Default=AURA._CFG.skillCheck,Min=0.05,Max=1,Rounding=2,Compact=true,Suffix=" s",Callback=function(v) AURA.setSkillCheck(v) end})
    g2:AddSlider("A_RoleCheck",{Text="角色重检间隔",Default=AURA._CFG.roleCheck,Min=0.2,Max=5,Rounding=1,Compact=true,Suffix=" s",Callback=function(v) AURA.setRoleCheck(v) end})
    loopUI(0.2,function() syncToggle("A_On",AURA._S.on) end)
end

-- ===== 打Boss =====
do
    local tab=Window:AddTab("打Boss","skull")
    local g=tab:AddGroupbox({Side="Left",Name="Boss"})
    g:AddToggle("B_On",{Text="开启自动打Boss",Default=false,Callback=function(v)
        if v then notify(BOSS.start()) else notify(BOSS.stop()) end
        syncToggle("B_On",BOSS._S.on)
    end})
    g:AddToggle("B_Tp",{Text="自动贴身(对抗拉回)",Default=true,Callback=function(v) BOSS.setTp(v) end})
    g:AddToggle("B_Skill",{Text="自动使用技能",Default=true,Callback=function(v) BOSS.setSkill(v) end})
    g:AddToggle("B_Flee",{Text="血量低自动逃跑",Default=true,Callback=function(v) BOSS.setFlee(v) end})
    g:AddButton({Text="重新探测技能",Func=function() notify("技能:"..BOSS.detect()) end})
    local g2=tab:AddGroupbox({Side="Right",Name="参数"})
    g2:AddSlider("B_Dist",{Text="贴身距离(m)",Default=BOSS._CFG.distance,Min=1,Max=10,Rounding=1,Compact=true,Callback=function(v) BOSS.setDistance(v) end})
    g2:AddSlider("B_Swing",{Text="出拳间隔(s)",Default=BOSS._CFG.swingWait,Min=0.2,Max=1.5,Rounding=2,Compact=true,Callback=function(v) BOSS.setSwing(v) end})
    g2:AddSlider("B_LowHP",{Text="逃跑血量(<=)",Default=BOSS._CFG.lowHP,Min=1,Max=100,Rounding=0,Compact=true,Callback=function(v) BOSS.setLowHP(v) end})
    g2:AddSlider("B_FleeHP",{Text="回血目标",Default=BOSS._CFG.fleeHP,Min=20,Max=200,Rounding=0,Compact=true,Callback=function(v) BOSS.setFleeHP(v) end})
    loopUI(0.2,function() syncToggle("B_On",BOSS._S.on) end)
end

WU_BG.tab(Obsidian, Window)

Obsidian:OnUnload(function()
    pcall(function() getgenv()._HUB.shutdown(true) end)
end)

return "破坏一个布娃娃以获得力量源码 已加载"

