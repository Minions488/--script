-- ===================== PlaceId 校验 (仅限指定游戏运行) =====================
do
    local EXPECTED_PLACE_ID = 128683354289764
    if game.PlaceId ~= EXPECTED_PLACE_ID then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "游戏不匹配",
                Text = "此脚本仅支持 Power RNG (PlaceId: 128683354289764)",
                Duration = 5,
            })
        end)
        return
    end
end

--[[
  力量随机生成 · 辅助面板 v2
  ─────────────────────────────
  ① 兑换码    需加官方群组（客户端硬性校验）
  ② 自动重抽  Roll（重抽力量）+ 自动领每日/在线奖励
  ③ 技能点    扫描 → 确认 → 购买（失败不扣钱）
  ④ 悬浮挂机  脚底生成本地透明平台，抬到高空，只有自己能看见
  ⑤ 图鉴/徽章  自动领取 INDEX 与 BADGES 奖励
  ⑥ 药水商店  POTIONS 全列表 + 勾选购买 + 自动补货 / 自动喝
  ⑦ 自动刷    刷金币（自动选最快手套）/ 刷钻石（+亿万富翁）+ 精简挂机 HUD
  ⑧ 战斗      贴近自动攻击 + 判定框放大 + 防布娃娃 + 无惯性加速
]]
local WU_BAR = { destroy = function() end, make = function() end }
local WU_BG = { apply = function() end, tab = function() end }

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local plr = Players.LocalPlayer

if getgenv().__PF_FPS_CONN_MAIN then pcall(function() getgenv().__PF_FPS_CONN_MAIN:Disconnect() end) end
getgenv().__PF_FRAMES = 0
getgenv().__PF_FPS_CONN_MAIN = RunService.RenderStepped:Connect(function()
	getgenv().__PF_FRAMES = (getgenv().__PF_FRAMES or 0) + 1
end)

if getgenv().__PF_LIB then pcall(function() getgenv().__PF_LIB:Unload() end) end
if getgenv().__PF_LOOP then pcall(function() task.cancel(getgenv().__PF_LOOP) end) end
if getgenv().__PF_ROLL then pcall(function() task.cancel(getgenv().__PF_ROLL) end) end
if getgenv().__PF_KEEP_WATCH then pcall(function() task.cancel(getgenv().__PF_KEEP_WATCH) end); getgenv().__PF_KEEP_WATCH = nil end
if getgenv().__PF_RAGE_CONN then pcall(function() getgenv().__PF_RAGE_CONN:Disconnect() end); getgenv().__PF_RAGE_CONN = nil end
if getgenv().__PF_FARM_HUD then pcall(function() getgenv().__PF_FARM_HUD:Destroy() end) end
getgenv().__PF_FARM = nil

local SH = RS:WaitForChild("Shared")
local E  = RS:WaitForChild("Events")
local RE = E:WaitForChild("RemoteEvents")
local RF = E:WaitForChild("RemoteFunctions")

local okDS, DSmod = pcall(require, SH:WaitForChild("DataService"))
local DS = okDS and DSmod.client or nil
local okTree, TreeCfg = pcall(require, SH:WaitForChild("UpgradeTreeConfig"))
local okCodes, CodesCfg = pcall(require, SH:WaitForChild("CodesConfig"))

local M = {}
local CFG = getgenv().__PF_CFG or { autoAllow = false, autoAfk = false, autoClaim = true, autoRewards = true, antiAfk = true }
CFG.autoRewards = CFG.autoRewards ~= false
if CFG.antiAfk == nil then CFG.antiAfk = true end
CFG.potionSel = CFG.potionSel or {}
CFG.autoPotions = CFG.autoPotions == true
CFG.autoDrink = CFG.autoDrink == true
CFG.qty = CFG.qty or {}
CFG.nextAt = CFG.nextAt or {}
CFG.ivH = tonumber(CFG.ivH) or 0
CFG.ivM = tonumber(CFG.ivM) or 0
CFG.ivS = tonumber(CFG.ivS) or 30
CFG.timed = CFG.timed == true
CFG.confirmed = CFG.confirmed == true
CFG.espScale = tonumber(CFG.espScale) or 100
CFG.espAlpha = tonumber(CFG.espAlpha) or 0.15
getgenv().__PF_CFG = CFG

local function char()
	local c = plr.Character
	if not c then return nil end
	return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function data(key)
	if not DS then return nil end
	local ok, v = pcall(function() return DS:get(key) end)
	if ok then return v end
	return nil
end

local function fmt(n)
	n = tonumber(n) or 0
	if n >= 1e9 then return string.format("%.2fB", n / 1e9) end
	if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
	if n >= 1e4 then return string.format("%.1fK", n / 1e4) end
	return tostring(math.floor(n))
end

local lastMsg = ""
local function hookMsg(rem)
	if not rem then return end
	rem.OnClientEvent:Connect(function(a, b)
		local s = tostring(a)
		if type(b) == "string" then s = s .. " " .. b end
		lastMsg = s
	end)
end
pcall(function() hookMsg(RE:FindFirstChild("CustomErrorMessage")) end)
pcall(function() hookMsg(RE:FindFirstChild("CustomPlayerMessage")) end)
pcall(function() hookMsg(RE:FindFirstChild("CustomAboveMessage")) end)

-- ══════════ ① 兑换码 ══════════
local GROUP_ID = okCodes and tonumber(CodesCfg.GROUP_ID) or 1096936253

function M.inGroup()
	local ok, v = pcall(function() return plr:IsInGroup(GROUP_ID) end)
	return ok and v == true
end

function M.joinGroup()
	local rem = RE:FindFirstChild("PromptGroupJoin")
	if not rem then return false, "无接口" end
	pcall(function() rem:FireServer() end)
	return true, "已弹出"
end

function M.redeemCodes()
	if not M.inGroup() then return 0, "未加群" end
	local list = {}
	if okCodes and type(CodesCfg.CODES) == "table" then
		local used = data("Codes") or {}
		for k in pairs(CodesCfg.CODES) do
			if not used[tostring(k)] then list[#list + 1] = tostring(k) end
		end
	end
	if #list == 0 then return 0, "没有可兑换的码" end
	for _, c in ipairs(list) do
		pcall(function() RE.CodeRewardEvent:FireServer(c) end)
		task.wait(1.2)
	end
	task.wait(1.2)
	local used2 = data("Codes") or {}
	local got = 0
	for _, c in ipairs(list) do if used2[c] then got = got + 1 end end
	return got, string.format("兑换 %d/%d", got, #list)
end

-- ══════════ ② 自动抽卡 ══════════
local rollStats = { n = 0, last = "Nothing" }

local function guardFlag(name)
	local c = char()
	if not c then return nil end
	local v = c:FindFirstChild(name)
	if v and v:IsA("BoolValue") then return v.Value end
	return nil
end

function M.clearGuards()
	local c = char()
	if not c then return end
	local im = c:FindFirstChild("InMenu")
	if im and im.Value then im.Value = false end
	local fr = c:FindFirstChild("FirstRoll")
	if fr and fr.Value then fr.Value = false end
end

-- 抽到好东西会播过场动画（BlackScreen / 电影界面），把 roll 卡住
-- 注：电影界面体积大，GetDescendants 很贵，roll 20 次/秒时不能每轮都扫，节流到 0.5s 一次
local CIN_NAMES = { "ExetiorCinematic", "DarklordCinematic", "HourglassCinematic", "EmeraldCinematic" }
local cinNext = 0
function M.clearAnim()
	local hit = false
	local mp = plr.PlayerGui:FindFirstChild("MainPlayerGuis")
	local rng = mp and mp:FindFirstChild("RNGScreens")
	if rng then
		for _, d in ipairs(rng:GetChildren()) do
			if d:IsA("Frame") and string.find(d.Name, "BlackScreen") and d.Visible then
				d.Visible = false
				hit = true
			end
		end
	end
	local now = os.clock()
	if now < cinNext then return hit end
	cinNext = now + 0.5
	for _, name in ipairs(CIN_NAMES) do
		local g = plr.PlayerGui:FindFirstChild(name)
		if g then
			for _, d in ipairs(g:GetDescendants()) do
				if d:IsA("Frame") and d.Visible and (d.Name == "BlackFrame" or string.find(d.Name, "Cinematic")) then
					d.Visible = false
					hit = true
				end
			end
		end
	end
	return hit
end

-- FPS 优化：关掉粒子/光束/拖尾/烟火/后期特效，可一键恢复
local FX_CLASSES = { ParticleEmitter = true, Beam = true, Trail = true, Smoke = true, Fire = true, Sparkles = true }
local fxStore = {}

local function disableIn(inst)
	local n = 0
	for _, d in ipairs(inst:GetDescendants()) do
		if FX_CLASSES[d.ClassName] and d.Enabled then
			d.Enabled = false
			fxStore[#fxStore + 1] = d
			n = n + 1
		end
	end
	return n
end

function M.fxToggle()
	local on = not getgenv().__PF_FPS
	getgenv().__PF_FPS = on
	if on then
		if getgenv().__PF_SHADOWS == nil then getgenv().__PF_SHADOWS = Lighting.GlobalShadows end
		local n = disableIn(workspace)
		for _, g in ipairs(plr.PlayerGui:GetChildren()) do
			n = n + disableIn(g)
		end
		for _, d in ipairs(Lighting:GetChildren()) do
			if d:IsA("PostEffect") and d.Enabled then
				d.Enabled = false
				fxStore[#fxStore + 1] = d
			end
		end
		Lighting.GlobalShadows = false
		if not getgenv().__PF_FX_CONN then
			getgenv().__PF_FX_CONN = workspace.DescendantAdded:Connect(function(d)
				if getgenv().__PF_FPS and FX_CLASSES[d.ClassName] then
					task.defer(function()
						if d.Parent and d.Enabled then
							d.Enabled = false
							fxStore[#fxStore + 1] = d
						end
					end)
				end
			end)
		end
		getgenv().__PF_FX_N = n
		return true, "已关 " .. n .. " 个特效"
	end
	if getgenv().__PF_FX_CONN then
		pcall(function() getgenv().__PF_FX_CONN:Disconnect() end)
		getgenv().__PF_FX_CONN = nil
	end
	for _, d in ipairs(fxStore) do
		pcall(function()
			if d.Parent then d.Enabled = true end
		end)
	end
	fxStore = {}
	if getgenv().__PF_SHADOWS ~= nil then
		Lighting.GlobalShadows = getgenv().__PF_SHADOWS
		getgenv().__PF_SHADOWS = nil
	end
	getgenv().__PF_FX_N = 0
	return false, "特效已恢复"
end

-- ══════════ 极速Roll ══════════
-- CD 查询往返约 0.25s，返回值已滞后；CD <= 阈值就抢发，用 RTT 吃掉剩余冷却。阈值越大越激进。
local FAST = {
	threshold = 0.35, pollStep = 0.25, queryTimeout = 12, observe = 0.65, jitter = 0.05, gapFloor = 1.5,
	fire = 0, ok = 0, reject = 0, noGain = 0, lastCd = 0, lastResult = "-", kicked = false, gen = 0, lastFire = 0,
}
M.fast = FAST

local function rollsValue()
	local ls = plr:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Rolls")
	return v and tonumber(v.Value) or nil
end

if getgenv().__PF_FAST_CONNS then
	for _, c in ipairs(getgenv().__PF_FAST_CONNS) do pcall(function() c:Disconnect() end) end
end
getgenv().__PF_FAST_CONNS = {}
local function fastHook(name, fn)
	local rem = RE:FindFirstChild(name)
	if rem then table.insert(getgenv().__PF_FAST_CONNS, rem.OnClientEvent:Connect(fn)) end
end
fastHook("RollRejected", function() FAST.reject = FAST.reject + 1 end)
fastHook("KickEvent", function()
	FAST.kicked = true
	FAST.gen = FAST.gen + 1
	FAST.lastResult = "被踢，已停机"
	getgenv().__PF_ROLL_ON = nil
	if getgenv().__PF_KICK_STOP then pcall(getgenv().__PF_KICK_STOP) end
end)

local function fastQuery()
	local rf = RF:FindFirstChild("RollCooldownQuery")
	if not rf then return 0 end
	local ok, c = pcall(function() return rf:InvokeServer() end)
	return (ok and tonumber(c)) or 0
end

local function fastLive(gen)
	return getgenv().__PF_ROLL_ON and gen == FAST.gen
end

local function fastWait(gen)
	local deadline = os.clock() + FAST.queryTimeout
	while fastLive(gen) and os.clock() < deadline do
		local cd = fastQuery()
		FAST.lastCd = cd
		if cd <= FAST.threshold then return true, cd end
		task.wait(math.min(cd, FAST.pollStep))
	end
	return false
end

local function fastFire()
	local rem = RE:FindFirstChild("RollRequest")
	if not rem then return false end
	M.clearGuards()
	local R = getgenv().__PF_RAGE_REF
	if R then R.mine = true end
	pcall(function() rem:FireServer() end)
	if R then R.mine = false end
	FAST.fire = FAST.fire + 1
	FAST.lastFire = os.clock()
	return true
end

local function curPowerName()
	local c = char()
	local cp = c and c:FindFirstChild("CurrentPower")
	return cp and tostring(cp.Value) or nil
end

-- 抽到指定力量就自动停下，保留结果（默认关闭，由面板勾选）
CFG.keepSel = CFG.keepSel or {}
for _, k in ipairs({ "Iron", "Gold", "Diamond" }) do
	if CFG.keepSel[k] == nil then CFG.keepSel[k] = false end
end
M.keepPowers = CFG.keepSel
M.keepHit = nil

function M.keptPower(before)
	local c = char()
	local cp = c and c:FindFirstChild("CurrentPower")
	if not cp then return nil end
	local p = tostring(cp.Value)
	if p == before then return nil end
	if M.keepPowers[p] then return p end
	return nil
end

-- 当前力量是否命中保留（不看是否变化，重复抽到同一个也要停）
function M.currentKeep()
	local c = char()
	local cp = c and c:FindFirstChild("CurrentPower")
	if not cp then return nil end
	local p = tostring(cp.Value)
	if M.keepPowers[p] then return p end
	return nil
end

function M.startRoll()
	if getgenv().__PF_ROLL_ON then return false, "已在运行" end
	if FAST.kicked then return false, "已被踢出" end
	M.keepHit = nil
	local n = rollsValue()
	if n and rollStats.n == 0 then rollStats.n = n end
	FAST.gen = FAST.gen + 1
	local gen = FAST.gen
	getgenv().__PF_ROLL_ON = true
	getgenv().__PF_ROLL = task.spawn(function()
		while fastLive(gen) do
			if not char() then
				task.wait(0.5)
			elseif guardFlag("AbilityIFrames") then
				task.wait(0.05)
			else
				local ready, cd = fastWait(gen)
				if not ready then
					if not fastLive(gen) then break end
					FAST.lastResult = "门控超时"
					task.wait(0.5)
				else
					local since = os.clock() - FAST.lastFire
					if since < FAST.gapFloor then task.wait(FAST.gapFloor - since) end
					if FAST.jitter > 0 then task.wait(math.random() * FAST.jitter) end
					if not fastLive(gen) then break end
					local before, p0, rej0 = rollsValue(), curPowerName(), FAST.reject
					if fastFire() then
						local gained = false
						local deadline = os.clock() + FAST.observe
						while os.clock() < deadline do
							task.wait(0.06)
							M.clearAnim()
							local r = rollsValue()
							if (r and before and r > before) or (curPowerName() ~= p0) then
								gained = true
								break
							end
						end
						local n2 = rollsValue()
						if n2 then rollStats.n = n2 end
						local pw = curPowerName()
						if pw then rollStats.last = pw end
						if FAST.reject > rej0 then
							FAST.lastResult = string.format("拒绝 cd=%.2f", cd or 0)
						elseif gained then
							FAST.ok = FAST.ok + 1
							FAST.lastResult = string.format("ok cd=%.2f", cd or 0)
							task.wait(0.1)
							local keep = M.currentKeep()
							if keep then
								M.onKeepHit(keep)
								break
							end
						else
							FAST.noGain = FAST.noGain + 1
							FAST.lastResult = string.format("未到账 cd=%.2f", cd or 0)
						end
					else
						task.wait(0.5)
					end
				end
			end
		end
		if gen == FAST.gen then getgenv().__PF_ROLL = nil end
	end)
	return true, "开始抽卡"
end

function M.stopRoll()
	FAST.gen = FAST.gen + 1
	getgenv().__PF_ROLL_ON = nil
	getgenv().__PF_ROLL = nil
	return true, "已停止"
end

-- ══════════ 暴力：飞速旋钮 ══════════
-- 纯手动：脚本自己不抽。你自己点游戏里的 ROLL，点一次后在 2.5 秒内以 20 次/秒补发请求，
-- 抓住冷却刚结束的那一刻（配恶魔药水的长冷却也能占便宜）。
local RAGE_RATE = 20
local RAGE_BURST = 2.5
local rage = { on = false, rate = RAGE_RATE, sent = 0, burstUntil = 0, mine = false }
M.rage = rage
getgenv().__PF_RAGE_REF = rage

-- 保留命中：自动抽卡和飞速旋钮的补发都要立刻停
function M.onKeepHit(name)
	if not name then return end
	M.keepHit = name
	getgenv().__PF_ROLL_ON = nil
	rage.burstUntil = 0
	if getgenv().__PF_KEEP_STOP then pcall(getgenv().__PF_KEEP_STOP, name) end
end

-- CurrentPower 一变就检查，比 0.05s 轮询快得多，飞速旋钮补发也不会漏
local keepLast, keepInst, keepConn
local function keepCheck(p)
	if p == nil or p == keepLast then return end
	keepLast = p
	if not M.keepPowers[p] then return end
	if getgenv().__PF_ROLL_ON or (rage.on and os.clock() < rage.burstUntil) then
		M.onKeepHit(p)
	end
end
getgenv().__PF_KEEP_WATCH = task.spawn(function()
	while true do
		local c = char()
		local cp = c and c:FindFirstChild("CurrentPower")
		if cp ~= keepInst then
			if keepConn then pcall(function() keepConn:Disconnect() end) end
			keepInst = cp
			keepLast = cp and tostring(cp.Value) or nil
			if cp then
				keepConn = cp:GetPropertyChangedSignal("Value"):Connect(function()
					keepCheck(tostring(cp.Value))
				end)
			else
				keepConn = nil
			end
		end
		task.wait(0.2)
	end
end)

-- 只装一次：拦「游戏自己发的 RollRequest」（= 你点 ROLL）来开启加速窗口
getgenv().__PF_ROLL_REM = RE:FindFirstChild("RollRequest")
pcall(function()
	if getgenv().__PF_RAGE_MT_HOOK then return end
	local mt = getrawmetatable and getrawmetatable(game)
	if not mt or not mt.__namecall or not newcclosure then return end
	local old = mt.__namecall
	pcall(setreadonly, mt, false)
	mt.__namecall = newcclosure(function(self, ...)
		local R = getgenv().__PF_RAGE_REF
		if R and R.on and not R.mine and self == getgenv().__PF_ROLL_REM then
			local m = getnamecallmethod and getnamecallmethod()
			if m == "FireServer" then
				R.burstUntil = os.clock() + RAGE_BURST
			end
		end
		return old(self, ...)
	end)
	pcall(setreadonly, mt, true)
	getgenv().__PF_RAGE_MT_HOOK = true
end)

-- 备用触发：直接监听界面上的 ROLL 按钮（拦不到 namecall 时也能用）
pcall(function()
	if getgenv().__PF_RAGE_BTN_CONN then pcall(function() getgenv().__PF_RAGE_BTN_CONN:Disconnect() end) end
	local pg = plr.PlayerGui
	local function bind(d)
		if d:IsA("GuiButton") and (d.Name == "RollButton" or d.Name == "RollsButton") then
			d.Activated:Connect(function()
				if rage.on then rage.burstUntil = os.clock() + RAGE_BURST end
			end)
		end
	end
	for _, d in ipairs(pg:GetDescendants()) do bind(d) end
	getgenv().__PF_RAGE_BTN_CONN = pg.DescendantAdded:Connect(bind)
end)

function M.setRagePower(on)
	on = on == true
	rage.on = on
	rage.burstUntil = 0
	if getgenv().__PF_RAGE_CONN then
		pcall(function() getgenv().__PF_RAGE_CONN:Disconnect() end)
		getgenv().__PF_RAGE_CONN = nil
	end
	if not on then return false end
	local rem = getgenv().__PF_ROLL_REM or RE:FindFirstChild("RollRequest")
	if not rem then return false end
	local acc = 0
	local lastAnim = 0
	getgenv().__PF_RAGE_CONN = RunService.Heartbeat:Connect(function(dt)
		if not rage.on or os.clock() >= rage.burstUntil then
			acc = 0
			return
		end
		acc = acc + dt
		if acc < 1 / rage.rate then return end
		acc = 0
		local c, h = char()
		if c and h and h.Health <= 0 then return end
		if guardFlag("Invincible") or guardFlag("AbilityIFrames") then return end
		M.clearGuards()
		local now = os.clock()
		if now - lastAnim > 0.35 then
			lastAnim = now
			M.clearAnim()
		end
		rage.mine = true
		pcall(function() rem:FireServer() end)
		rage.mine = false
		rage.sent = rage.sent + 1
		local n = rollsValue()
		if n then rollStats.n = n end
	end)
	return true
end

getgenv().__PF_API = M

function M.claimAll()
	local daily = RE:FindFirstChild("ClaimDailyReward") or RE:WaitForChild("ClaimDailyReward", 5)
	if not daily then return false, "找不到 ClaimDailyReward" end
	pcall(function() daily:FireServer() end)
	M.claimLast = os.clock()
	local gift = RE:FindFirstChild("RewardGiftPlayedEvent") or RE:WaitForChild("RewardGiftPlayedEvent", 3)
	if gift then
		task.wait(0.3)
		for i = 1, 7 do
			pcall(function() gift:FireServer(i) end)
			task.wait(0.22)
		end
	end
	return true, "已领取"
end

-- ══════════ ③ 技能点 ══════════
local function purchasedCount()
	local st = data("SkillTree")
	local arr = st and st.PurchasedNodes
	if type(arr) ~= "table" then return 0 end
	return #arr
end

local function coinBalance()
	local cur = data("Currency")
	if type(cur) ~= "table" then return 0 end
	return tonumber(cur.Coins) or 0
end

local parentMap = {}
if okTree and type(TreeCfg.SPECIAL_UNLOCKS) == "table" then
	for parent, kids in pairs(TreeCfg.SPECIAL_UNLOCKS) do
		if type(kids) == "table" then
			for _, kid in pairs(kids) do parentMap[tostring(kid)] = tostring(parent) end
		end
	end
end
if okTree and type(TreeCfg.CHAINS) == "table" then
	for _, nodes in pairs(TreeCfg.CHAINS) do
		if type(nodes) == "table" and nodes[1] then
			for i = 2, #nodes do parentMap[tostring(nodes[i])] = tostring(nodes[i - 1]) end
		end
	end
end

local function candidates()
	if not okTree then return {}, 0 end
	local prices = TreeCfg.NODE_PRICES or {}
	local coins = coinBalance()
	local list = {}
	for name, price in pairs(prices) do
		name = tostring(name)
		local p = tonumber(price) or math.huge
		local isCenter = TreeCfg.CENTER_NODE and tostring(TreeCfg.CENTER_NODE) == name
		if p > 0 and not isCenter and p <= coins then
			list[#list + 1] = { name = name, price = p, parent = parentMap[name] }
		end
	end
	table.sort(list, function(a, b) return a.price < b.price end)
	return list, coins
end

function M.scanSkills()
	local list, coins = candidates()
	local out = {}
	for i = 1, math.min(#list, 8) do
		out[i] = string.format("%s(%s)", list[i].name, fmt(list[i].price))
	end
	return out, #list, coins
end

function M.tryBuy(nodeName)
	local before = purchasedCount()
	pcall(function() RE:FindFirstChild("PurchaseSkillNode"):FireServer(nodeName) end)
	task.wait(0.85)
	if purchasedCount() > before then return true end
	pcall(function() RE:FindFirstChild("SkillNodeConfirm"):FireServer(nodeName) end)
	task.wait(0.85)
	if purchasedCount() > before then return true end
	return false
end

function M.buyBatch(limit)
	limit = limit or 6
	local list = candidates()
	local bought, fail = 0, 0
	for _, item in ipairs(list) do
		if bought >= limit or fail >= 3 then break end
		if M.tryBuy(item.name) then
			bought = bought + 1
			fail = 0
		else
			fail = fail + 1
		end
		task.wait(0.15)
	end
	return bought, fail
end

-- ══════════ ④ 悬浮挂机 ══════════
local PAD_NAME = "__PF_FloatPad"

local function ensurePad()
	local pad = workspace:FindFirstChild(PAD_NAME)
	if pad then return pad end
	local p = Instance.new("Part")
	p.Name = PAD_NAME
	p.Size = Vector3.new(10, 1, 10)
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Massless = true
	p.Parent = workspace
	return p
end

function M.floatUp(height)
	local _, hum, hrp = char()
	if not hrp then return false, "无角色" end
	height = tonumber(height) or 800
	local pad = ensurePad()
	local base = hrp.Position + Vector3.new(0, height, 0)
	pad.CFrame = CFrame.new(base - Vector3.new(0, 3.6, 0))
	task.wait(0.1)
	hrp.CFrame = CFrame.new(base + Vector3.new(0, 4, 0))
	task.wait(0.4)
	local _, _, hrp2 = char()
	if not hrp2 then return false, "角色丢失" end
	hrp2.CFrame = CFrame.new(base + Vector3.new(0, 4, 0))
	return true, string.format("已悬浮 %d 格", height)
end

function M.floatDown()
	local pad = workspace:FindFirstChild(PAD_NAME)
	if pad then pad:Destroy() end
	local _, hum, hrp = char()
	if not hrp then return true, "已落地" end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { plr.Character }
	local from = hrp.Position + Vector3.new(0, 4, 0)
	local hit = workspace:Raycast(from, Vector3.new(0, -3000, 0), params)
	while hit do
		local n = string.lower(hit.Instance.Name)
		if not (string.find(n, "kill") or string.find(n, "void") or string.find(n, "death")
			or string.find(n, "lava") or string.find(n, "damage")) then
			break
		end
		from = hit.Position - Vector3.new(0, 2, 0)
		hit = workspace:Raycast(from, Vector3.new(0, -3000, 0), params)
	end
	if not hit then return false, "下方无地面" end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(hit.Position + Vector3.new(0, 4, 0))
	pcall(function()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Landed)
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end
	end)
	task.wait(0.15)
	return true, "已落地"
end

function M.padAlive()
	return workspace:FindFirstChild(PAD_NAME) ~= nil
end

-- ══════════ ⑤ 图鉴 / 徽章奖励 ══════════
local LOBBY_GUI = "LobbyFramesPlayerGui"

local function lobbyGui()
	local pg = plr:FindFirstChild("PlayerGui")
	return pg and pg:FindFirstChild(LOBBY_GUI)
end

-- INDEX：Index[name.."_INDEX"]==true 且 Powers[name]~=true 时可领
function M.claimIndex()
	local lobby = lobbyGui()
	local frame = lobby and lobby:FindFirstChild("IndexFrame")
	if not frame then return 0, "大厅 UI 未加载" end
	local idx = data("Index") or {}
	local powers = data("Powers") or {}
	local n = 0
	for _, d in ipairs(frame:GetDescendants()) do
		if d:IsA("TextButton") then
			local name = d.Name:match("%) (.+)$")
			local claim = name and d:FindFirstChild("ClaimButton")
			if name and claim and idx[name .. "_INDEX"] == true and powers[name] ~= true then
				local parentName = d.Parent and d.Parent.Name or ""
				pcall(function() RE:FindFirstChild("IndexClaimReward"):FireServer(name, parentName) end)
				n = n + 1
				task.wait(0.22)
			end
		end
	end
	return n, n > 0 and string.format("已领图鉴 %d 个", n) or "图鉴暂无可领"
end

-- BADGES：已拥有徽章 且 BadgesClaimed[id]~=true 时可领
function M.claimBadges()
	local lobby = lobbyGui()
	local frame = lobby and lobby:FindFirstChild("BadgesFrame")
	if not frame then return 0, "大厅 UI 未加载" end
	local scroll = frame:FindFirstChild("ScrollingFrame") or frame
	local claimed = data("BadgesClaimed") or {}
	local n = 0
	for _, d in ipairs(scroll:GetChildren()) do
		if d:IsA("Frame") then
			local id = d.Name:match("%)%s*(%d+)$")
			local b = d:FindFirstChild("ClaimButton")
			local hidden = d:FindFirstChild("Hidden")
			local owned = b and b.Visible and not (hidden and hidden.Visible)
			local used = id and (claimed[id] == true or claimed[tonumber(id)] == true)
			if id and owned and not used then
				pcall(function() RE:FindFirstChild("RewardBadgeEvent"):FireServer(tonumber(id)) end)
				n = n + 1
				task.wait(0.3)
			end
		end
	end
	return n, n > 0 and string.format("已领徽章 %d 个", n) or "徽章暂无可领"
end

-- ══════════ ⑥ 药水商店 ══════════
local POTION_CURRENCY = {
	["Lucky Potion"] = "Coins",
	["Speedy Potion"] = "Coins",
	["Fortune Potion"] = "Coins",
	["Haste Potion"] = "Coins",
	["Demonic Potion"] = "Diamonds",
	["Heavenly Potion"] = "Diamonds",
	["Pumpkin Potion"] = "CandyCorns",
}
local CUR_LABEL = { Coins = "金币", Diamonds = "钻石", CandyCorns = "玉米糖" }
local CUR_COLOR = {
	Coins = Color3.fromRGB(232, 196, 96),
	Diamonds = Color3.fromRGB(96, 190, 235),
	CandyCorns = Color3.fromRGB(235, 140, 190),
}
-- 中文名以游戏内官方译名为准：Speedy=迅捷、Haste=急速
local DISP = {
	["Lucky Potion"] = "幸运药水",
	["Speedy Potion"] = "迅捷药水",
	["Fortune Potion"] = "财富药水",
	["Haste Potion"] = "急速药水",
	["Demonic Potion"] = "恶魔药水",
	["Heavenly Potion"] = "神圣药水",
	["Pumpkin Potion"] = "南瓜药水",
}
local function disp(name) return DISP[name] or name end

local function potionScrollFrame()
	local lobby = lobbyGui()
	local frame = lobby and lobby:FindFirstChild("PotionsFrame")
	return frame and frame:FindFirstChild("ScrollingFrame")
end

-- 价格文本容错：去富文本标签、$、逗号，支持 K/M/B 后缀
local function parsePrice(text)
	if type(text) ~= "string" then return 0 end
	local s = string.gsub(text, "<[^>]->", "")
	s = string.gsub(s, "[%s,%(%)%$]", "")
	local num, suffix = string.match(s, "([%d%.]+)([KkMmBb]?)")
	if not num then return 0 end
	local v = tonumber(num) or 0
	suffix = string.upper(suffix or "")
	if suffix == "K" then v = v * 1000
	elseif suffix == "M" then v = v * 1000000
	elseif suffix == "B" then v = v * 1000000000 end
	return math.floor(v)
end

-- 价格/效果直接读游戏 UI，折扣变化会自动同步
function M.potionList()
	local s = potionScrollFrame()
	if not s then return {} end
	local inv = data("Inventory") or {}
	local owned = inv.Potions or {}
	local list = {}
	for _, d in ipairs(s:GetChildren()) do
		if d:IsA("Frame") and d.Name ~= "Space" then
			local bb = d:FindFirstChild("BuyButton")
			local price = 0
			if bb then
				for _, t in ipairs(bb:GetDescendants()) do
					if t:IsA("TextLabel") then
						local v = parsePrice(t.Text)
						if v > price then price = v end
					end
				end
			end
				if price > 0 then
				local effect = ""
				local inner = d:FindFirstChild("Frame")
				if inner then
					local e1, e2, tm
					for _, e in ipairs(inner:GetChildren()) do
						if e:IsA("TextLabel") then
							local n = e.Name
							if string.find(n, "Effect1") then e1 = e.Text
							elseif string.find(n, "Effect2") then e2 = e.Text
							elseif string.find(n, "TimeEffect") then tm = e.Text end
						end
					end
					local parts = {}
					if e1 and #e1 > 0 then parts[#parts + 1] = e1 end
					if e2 and #e2 > 0 then parts[#parts + 1] = e2 end
					if tm and #tm > 0 then parts[#parts + 1] = tm end
					effect = table.concat(parts, " · ")
				end
				list[#list + 1] = {
					name = d.Name,
					price = price,
					currency = POTION_CURRENCY[d.Name] or "Coins",
					owned = tonumber(owned[d.Name]) or 0,
					effect = effect,
					}
				end
		end
	end
	return list
end

function M.buyPotion(name, qty)
	qty = math.clamp(math.floor(tonumber(qty) or 1), 1, 99)
	local info
	for _, p in ipairs(M.potionList()) do
		if p.name == name then info = p break end
	end
	if not info then return false, "未找到 " .. tostring(name) end
	local cur = data("Currency") or {}
	local bal = tonumber(cur[info.currency]) or 0
	local total = info.price * qty
	if bal < total then
		return false, string.format("%s不足（需 %s）", CUR_LABEL[info.currency] or info.currency, fmt(total))
	end
	local rem = RE:FindFirstChild("BuyItem")
	if not rem then return false, "无购买接口" end
	local before = info.owned
	for _ = 1, qty do
		pcall(function() rem:FireServer(name, info.price, info.currency) end)
		task.wait(0.06)
	end
	task.wait(0.6)
	local inv = data("Inventory") or {}
	local after = tonumber((inv.Potions or {})[name]) or 0
	local got = after - before
	if got > 0 then
		return true, string.format("已买 %s ×%d · -%s %s", disp(name), got, fmt(got * info.price), CUR_LABEL[info.currency] or info.currency)
	end
	return false, "购买未生效"
end

-- 定时购买：间隔秒数与倒计时（首次购买后才启动）
function M.intervalSeconds()
	local h = tonumber(CFG.ivH) or 0
	local m = tonumber(CFG.ivM) or 0
	local s = tonumber(CFG.ivS) or 0
	local total = h * 3600 + m * 60 + s
	if total < 5 then total = 5 end
	return total
end

function M.startCountdown(name)
	CFG.nextAt[name] = os.clock() + M.intervalSeconds()
end

function M.intervalDesc()
	local t = M.intervalSeconds()
	local h = math.floor(t / 3600)
	local m = math.floor((t % 3600) / 60)
	local s = t % 60
	local parts = {}
	if h > 0 then parts[#parts + 1] = h .. " 小时" end
	if m > 0 then parts[#parts + 1] = m .. " 分" end
	if s > 0 or #parts == 0 then parts[#parts + 1] = s .. " 秒" end
	return table.concat(parts, " ")
end

function M.buySelected()
	if M._buyBusy then return 0, "上一轮还在进行" end
	M._buyBusy = true
	local sel = CFG.potionSel or {}
	local bought, last = 0, "未勾选药水"
	pcall(function()
		for _, p in ipairs(M.potionList()) do
			if sel[p.name] then
				local qty = math.clamp(tonumber(CFG.qty[p.name]) or 1, 1, 99)
				local ok, msg = M.buyPotion(p.name, qty)
				last = msg
				if ok then
					bought = bought + 1
					M.startCountdown(p.name)
				end
				task.wait(0.2)
			end
		end
	end)
	M._buyBusy = false
	return bought, last
end

-- 药水效果状态：Effects.Potions[name.."_EFFECT"] > 0 表示正在生效
function M.effectActive(name)
	local eff = data("Effects") or {}
	local potions = eff.Potions or {}
	return (tonumber(potions[name .. "_EFFECT"]) or 0) > 0
end

function M.effectCount()
	local c = char()
	if c then
		local ps = c:FindFirstChild("PlayerStats")
		local n = ps and ps:FindFirstChild("EffectsRnCount")
		if n then return tonumber(n.Value) or 0 end
	end
	local eff = data("Effects") or {}
	local n = 0
	for _, v in pairs(eff.Potions or {}) do
		if (tonumber(v) or 0) > 0 then n = n + 1 end
	end
	return n
end

local perkMod, perkTried = nil, false
local function effectSlotLimit()
	if perkTried then
		if not perkMod then return nil end
		local ok2, v = pcall(function() return perkMod.EffectSlots:getValue() end)
		return ok2 and type(v) == "number" and v or nil
	end
	perkTried = true
	local ok, mod = pcall(function() return require(SH:FindFirstChild("PerkLimits")) end)
	perkMod = ok and mod or nil
	if ok and mod and mod.EffectSlots then
		local ok2, v = pcall(function() return mod.EffectSlots:getValue() end)
		if ok2 and type(v) == "number" then return v end
	end
	return nil
end

local lastUse = {}
function M.usePotion(name)
	local inv = data("Inventory") or {}
	local count = tonumber((inv.Potions or {})[name]) or 0
	if count < 1 then return false, "没有库存" end
	if M.effectActive(name) then return false, "效果已生效" end
	if os.clock() - (lastUse[name] or -999) < 8 then return false, "冷却中" end
	local limit = effectSlotLimit()
	if limit and M.effectCount() + 1 > limit then return false, "效果栏已满" end
	local rem = RE:FindFirstChild("UseItem")
	if not rem then return false, "无使用接口" end
	lastUse[name] = os.clock()
	pcall(function() rem:FireServer(name) end)
	task.wait(0.5)
	local inv2 = data("Inventory") or {}
	local after = tonumber((inv2.Potions or {})[name]) or 0
	if after < count or M.effectActive(name) then
		return true, string.format("已喝 %s", disp(name))
	end
	return false, "使用未生效"
end

function M.useSelected()
	local sel = CFG.potionSel or {}
	local used, last = 0, "未勾选药水"
	for _, p in ipairs(M.potionList()) do
		if sel[p.name] then
			local ok, msg = M.usePotion(p.name)
			last = msg
			if ok then used = used + 1 end
			task.wait(0.2)
		end
	end
	return used, last
end

getgenv().__PF = M

-- ══════════ 防挂机 ══════════
local VirtualUser = game:GetService("VirtualUser")
local afk = { kicks = 0, t0 = os.clock() }
if getgenv().__PF_AFK_CONN then pcall(function() getgenv().__PF_AFK_CONN:Disconnect() end) end
getgenv().__PF_AFK_CONN = plr.Idled:Connect(function()
	if not CFG.antiAfk then return end
	pcall(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new(0, 0))
	end)
	local _, hum = char()
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
	afk.kicks = afk.kicks + 1
end)

local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60)
end


local combat, swing, rag, move, leadMs, walk, chest, loot, voidc
do -- PF_SCOPE
-- ══════════ ⑧ 战斗 / 防护 / 移动 ══════════
combat = { on = false, hitbox = 0, target = nil, swings = 0, hits = 0, range = 12, lead = 200, autoLead = true, ping = 0, lock = "", attackMove = "teleport", tpAt = 0 }
-- 自动挥击：只做「范围内有敌人 → 触发攻击」，不移动、不转向、不选目标
swing = { on = false, range = 8, last = 0, n = 0 }
rag = { on = false, fixed = 0 }
move = { speed = 0, orig = nil }
M.combat, M.rag, M.move = combat, rag, move

-- 注意：角色里同时有 HitboxPlayer(Script) 和 HitboxPlayer(Part)，必须按类型取
local function hitboxPart()
	local c = char()
	if not c then return nil end
	for _, d in ipairs(c:GetChildren()) do
		if d.Name == "HitboxPlayer" and d:IsA("BasePart") then return d end
	end
	return nil
end

local HITBOX_DEF = Vector3.new(4.5, 6, 2.75)

local function applyHitbox()
	local hp = hitboxPart()
	if not hp then return end
	local want = combat.hitbox > 4 and Vector3.new(combat.hitbox, combat.hitbox, combat.hitbox) or HITBOX_DEF
	if hp.Size ~= want then pcall(function() hp.Size = want end) end
end

function M.restoreHitbox()
	combat.hitbox = 0
	applyHitbox()
end

local function fixRagdoll()
	local c, h = char()
	if not (c and h and h.Health > 0) then return end
	local ab = c:FindFirstChild("AttackBooleans")
	if ab then
		for _, nm in ipairs({ "Ragdolled", "Stunned" }) do
			local v = ab:FindFirstChild(nm)
			if v and v.Value then v.Value = false end
		end
	end
	local dirty = false
	if h.PlatformStand then
		h.PlatformStand = false
		dirty = true
	end
	local st = h:GetState()
	if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.FallingDown then
		pcall(function() h:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Running) end)
		dirty = true
	end
	for _, m in ipairs(c:GetDescendants()) do
		if m:IsA("Motor6D") then
			if not m.Enabled then m.Enabled = true dirty = true end
		elseif m:IsA("BallSocketConstraint") then
			m:Destroy()
			dirty = true
		end
	end
	if dirty then
		rag.fixed = rag.fixed + 1
		local hrp = c:FindFirstChild("HumanoidRootPart")
		if hrp then
			local lv = hrp.CFrame.LookVector
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(lv.X, 0, lv.Z))
		end
	end
end

local function startSpeedLoop()
	if getgenv().__PF_SPD_CONN then return end
	getgenv().__PF_SPD_CONN = RunService.Heartbeat:Connect(function()
		if move.speed <= 0 then return end
		local _, h, hrp = char()
		if not (h and hrp) then return end
		if h.WalkSpeed ~= move.speed then h.WalkSpeed = move.speed end
		local d = h.MoveDirection
		local v = hrp.AssemblyLinearVelocity
		hrp.AssemblyLinearVelocity = Vector3.new(d.X * move.speed, v.Y, d.Z * move.speed)
	end)
end

function M.setSpeed(v)
	v = math.clamp(tonumber(v) or 0, 0, 300)
	local _, h = char()
	if v > 0 then
		if not move.orig and h then move.orig = h.WalkSpeed end
		move.speed = v
		if h then h.WalkSpeed = v end
		startSpeedLoop()
	else
		move.speed = 0
		if getgenv().__PF_SPD_CONN then
			pcall(function() getgenv().__PF_SPD_CONN:Disconnect() end)
			getgenv().__PF_SPD_CONN = nil
		end
		if h then h.WalkSpeed = move.orig or 16 end
		move.orig = nil
	end
	return move.speed
end

function M.setRagdollFix(on)
	rag.on = on == true
	if rag.on then
		if not getgenv().__PF_RAG_CONN then
			getgenv().__PF_RAG_CONN = RunService.Heartbeat:Connect(function()
				if rag.on then fixRagdoll() end
			end)
		end
	elseif getgenv().__PF_RAG_CONN then
		pcall(function() getgenv().__PF_RAG_CONN:Disconnect() end)
		getgenv().__PF_RAG_CONN = nil
	end
	return rag.on
end

local function nearestEnemy(maxd)
	local _, _, hrp = char()
	if not hrp then return nil end
	local best, bd
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= plr and p.Character then
			local ph = p.Character:FindFirstChildOfClass("Humanoid")
			local pr = p.Character:FindFirstChild("HumanoidRootPart")
			if ph and pr and ph.Health > 0 then
				local d = (pr.Position - hrp.Position).Magnitude
				if d <= maxd and (not bd or d < bd) then
					best, bd = { plr = p, root = pr, hum = ph }, d
				end
			end
		end
	end
	return best, bd
end

local lastSwing, lastTargetHp = 0, nil

local function curPing()
	local ok, v = pcall(function()
		return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	return ok and (tonumber(v) or 0) or 0
end

function leadMs()
	if combat.autoLead then return math.clamp(combat.ping or 0, 0, 600) end
	return math.clamp(tonumber(combat.lead) or 0, 0, 600)
end

-- 预判：用目标水平速度 × 预判时长，算出「网络延迟后它会在哪」
local function predictPos(root)
	local pos = root.Position
	local v = root.AssemblyLinearVelocity
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude > 300 then flat = flat.Unit * 300 end
	return pos + flat * (leadMs() / 1000)
end

-- ══ 寻路 / 探路：绝不往虚空里走 ══
local pfs = game:GetService("PathfindingService")
walk = { wps = nil, i = 1, at = 0, goal = nil, state = "" }

local function groundBelowAt(pos, depth)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ch = plr.Character
	params.FilterDescendantsInstances = ch and { ch } or {}
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -(depth or 14), 0), params)
	if not hit then return nil end
	local nm = string.lower(hit.Instance.Name)
	if string.find(nm, "kill") or string.find(nm, "void") then return nil end
	return hit.Position
end

-- 探路：朝目标方向 ±80° 扫一圈，挑「落脚是实地、高度差不大、又离目标最近」的点
local function probeGround(hrp, targetPos)
	local flat = Vector3.new(targetPos.X - hrp.Position.X, 0, targetPos.Z - hrp.Position.Z)
	if flat.Magnitude < 0.5 then return nil end
	flat = flat.Unit
	local best, bestScore
	for _, ang in ipairs({ 0, 20, -20, 40, -40, 60, -60, 80, -80 }) do
		local dir = CFrame.Angles(0, math.rad(ang), 0) * flat
		local p = hrp.Position + dir * 8
		local g = groundBelowAt(p, 18)
		if g and math.abs(g.Y - hrp.Position.Y) <= 9 then
			local score = (g - targetPos).Magnitude + math.abs(ang) * 0.2
			if not bestScore or score < bestScore then best, bestScore = g, score end
		end
	end
	return best
end

-- 沿直线采样，确认一路都有实地（防止 MoveTo 直线穿过缺口）
local function pathClear(hrp, dest)
	local delta = dest - hrp.Position
	local n = math.clamp(math.ceil(delta.Magnitude / 4), 1, 8)
	for i = 1, n do
		if not groundBelowAt(hrp.Position + delta * (i / n), 10) then return false end
	end
	return true
end

local function walkTo(h, hrp, goal)
	if not walk.at or os.clock() - walk.at > 0.7 or not walk.goal or (goal - walk.goal).Magnitude > 6 then
		walk.at, walk.goal = os.clock(), goal
		local p = pfs:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = true,
			WaypointSpacing = 5,
		})
		local ok = pcall(function() p:ComputeAsync(hrp.Position, goal) end)
		if ok and p.Status == Enum.PathStatus.Success then
			walk.wps, walk.i, walk.state = p:GetWaypoints(), 2, "寻路"
		else
			walk.wps, walk.state = nil, "探路"
		end
	end
	local wp = walk.wps and walk.wps[walk.i]
	if wp then
		local flat = Vector3.new(wp.Position.X, hrp.Position.Y, wp.Position.Z)
		if (flat - hrp.Position).Magnitude < 3.5 then
			walk.i = walk.i + 1
			return true
		end
		-- 下一个航点脚下必须是实地，且直线过去不跨缺口，否则视为断头路
		if groundBelowAt(wp.Position, 12) and pathClear(hrp, wp.Position) then
			h:MoveTo(wp.Position)
			if wp.Action == Enum.PathWaypointAction.Jump then h.Jump = true end
			return true
		end
		walk.wps, walk.state = nil, "探路"
	end
	local p2 = probeGround(hrp, goal)
	if p2 and pathClear(hrp, p2) then
		h:MoveTo(p2)
		return true
	end
	walk.state = "无路"
	return false
end

-- 自动挥击：范围内有敌人就触发攻击，不移动 / 不转向 / 不选目标
if getgenv().__PF_SWING_CONN then pcall(function() getgenv().__PF_SWING_CONN:Disconnect() end) end
getgenv().__PF_SWING_CONN = RunService.Heartbeat:Connect(function()
	if not swing.on then return end
	local c, h, hrp = char()
	if not (c and h and hrp) or h.Health <= 0 then return end
	if os.clock() - swing.last < 1.02 then return end
	local near = false
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= plr then
			local pc = p.Character
			local ph = pc and pc:FindFirstChildOfClass("Humanoid")
			local pr = pc and pc:FindFirstChild("HumanoidRootPart")
			if ph and pr and ph.Health > 0 and (pr.Position - hrp.Position).Magnitude <= swing.range then
				near = true
				break
			end
		end
	end
	if not near then return end
	swing.last = os.clock()
	local ev = RE:FindFirstChild("CombatEvent")
	if ev then
		task.spawn(function() pcall(function() ev:FireServer() end) end)
		swing.n = swing.n + 1
	end
end)

-- 锁定目标：按用户名（支持部分匹配 / 显示名）找人
local function findPlayer(name)
	name = string.lower(tostring(name or ""))
	if name == "" then return nil end
	local exact, partial
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= plr then
			local ln = string.lower(p.Name)
			local dn = string.lower(p.DisplayName or "")
			if ln == name or dn == name then
				exact = p
				break
			end
			if not partial and (string.find(ln, name, 1, true) or string.find(dn, name, 1, true)) then
				partial = p
			end
		end
	end
	return exact or partial
end

local function enemyOf(p)
	local pc = p and p.Character
	local ph = pc and pc:FindFirstChildOfClass("Humanoid")
	if not ph or ph.Health <= 0 then return nil end
	-- 刚出生/正在加载的角色可能还没有 HumanoidRootPart，退到 RootPart / 任意部件
	local pr = pc:FindFirstChild("HumanoidRootPart") or ph.RootPart or pc.PrimaryPart or pc:FindFirstChildWhichIsA("BasePart")
	if not pr then return nil end
	return { plr = p, root = pr, hum = ph }
end

-- 传送式接近：直接挪到目标身边（脚下先探地面，避免掉进虚空）
local function teleportNear(hrp, aim, range)
	local flat = Vector3.new(aim.X - hrp.Position.X, 0, aim.Z - hrp.Position.Z)
	if flat.Magnitude < 0.5 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
	local spot = aim - flat * math.max(2.5, range * 0.6)
	local g = groundBelowAt(spot + Vector3.new(0, 14, 0), 46)
	local dest = g and (g + Vector3.new(0, 3, 0)) or spot
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.CFrame = CFrame.lookAt(dest, Vector3.new(aim.X, dest.Y, aim.Z))
end


local function combatTick()
	local c, h, hrp = char()
	if not (h and hrp) then return end
	if not combat.pingAt or os.clock() - combat.pingAt > 0.5 then
		combat.ping = math.floor(curPing() + 0.5)
		combat.pingAt = os.clock()
	end
	applyHitbox()
	-- 锁定用户名后只打他（不限距离），人没加载/不在线就原地等；没锁才打最近的
	local tgt
	local lockName = tostring(combat.lock or "")
	if lockName ~= "" then
		tgt = enemyOf(findPlayer(lockName))
		if not tgt then
			combat.target, lastTargetHp = nil, nil
			walk.wps, walk.goal = nil, nil
			h:MoveTo(hrp.Position)
			return
		end
	else
		tgt = nearestEnemy(300)
	end
	if not tgt then
		combat.target, lastTargetHp = nil, nil
		walk.wps, walk.goal = nil, nil
		if h.WalkSpeed < 1 then h.WalkSpeed = 24 end
		h:MoveTo(hrp.Position)
		return
	end
	if not combat.target or combat.target.plr ~= tgt.plr then lastTargetHp = nil end
	combat.target = tgt
	local aim = predictPos(tgt.root)
	local dist = (aim - hrp.Position).Magnitude
	local range = tonumber(combat.range) or 12
	if dist > range then
		if combat.attackMove == "teleport" then
			-- 传送过去：每 0.2 秒贴一次，进范围后自动停
			if os.clock() - (combat.tpAt or 0) > 0.2 then
				combat.tpAt = os.clock()
				teleportNear(hrp, aim, range)
			end
		-- 还没进范围：寻路/探路过去（绝不直线冲进虚空）
		elseif dist > range + 1.5 then
			if h.WalkSpeed < 1 then h.WalkSpeed = 24 end
			-- 10Hz 决策就够，避免每帧大量射线
			if os.clock() - (walk.last or 0) > 0.1 then
				walk.last = os.clock()
				walkTo(h, hrp, aim)
			end
		else
			h:MoveTo(hrp.Position)
		end
	else
		-- 已进入指定范围：停下、面向预判点、直接触发攻击（不走模拟点击，不会误触其它按钮）
		h:MoveTo(hrp.Position)
		local flat = Vector3.new(aim.X, hrp.Position.Y, aim.Z)
		hrp.CFrame = CFrame.lookAt(hrp.Position, flat)
		if os.clock() - lastSwing > 1.02 then
			lastSwing = os.clock()
			local ev = RE:FindFirstChild("CombatEvent")
			if ev then
				combat.err = nil
				task.spawn(function()
					local ok, e = pcall(function() ev:FireServer() end)
					if not ok then combat.err = tostring(e) end
				end)
				combat.swings = combat.swings + 1
			else
				combat.err = "无 CombatEvent"
			end
		end
	end
	local hpNow = tgt.hum.Health
	if lastTargetHp and hpNow < lastTargetHp then combat.hits = combat.hits + 1 end
	lastTargetHp = hpNow
end

local compatLoop
function M.setCombat(on)
	combat.on = on == true
	combat.target, lastTargetHp = nil, nil
	walk.wps, walk.goal, walk.state = nil, nil, ""
	if combat.on then
		if not compatLoop then
			compatLoop = task.spawn(function()
				while getgenv().__PF_HOLD do
					task.wait(0.05)
					if combat.on then
						local ok, e = pcall(combatTick)
						if not ok then combat.err = tostring(e) end
					end
				end
				compatLoop = nil
			end)
		end
	else
		local _, h, hrp = char()
		if h and hrp then h:MoveTo(hrp.Position) end
	end
	return combat.on
end

function M.setSwing(on)
	swing.on = on == true
	swing.last = 0
	return swing.on
end

function M.setSwingRange(v)
	swing.range = math.clamp(tonumber(v) or 8, 2, 60)
	return swing.range
end

function M.setHitboxRange(v)
	combat.hitbox = tonumber(v) or 0
	applyHitbox()
	return combat.hitbox
end

function M.setCombatRange(v)
	combat.range = math.clamp(tonumber(v) or 12, 3, 60)
	return combat.range
end

function M.setCombatLead(v)
	combat.lead = math.clamp(tonumber(v) or 0, 0, 600)
	return combat.lead
end

function M.setAutoLead(v)
	combat.autoLead = v == true
	return combat.autoLead
end

function M.setCombatLock(name)
	combat.lock = tostring(name or "")
	combat.target, lastTargetHp = nil, nil
	return combat.lock
end

function M.setCombatMove(mode)
	mode = tostring(mode or "")
	local tele = (mode == "teleport" or mode == "传送")
	combat.attackMove = tele and "teleport" or "walk"
	walk.wps, walk.goal = nil, nil
	return combat.attackMove
end

-- ══════════ ⑨ 自动开宝箱 ══════════
-- 宝箱 = Workspace.ChestsStuffFolder.ActiveMapChests 下的 MapLootChest_*
-- 交互 = 箱内 ProximityPrompt（距离上限 5 格、需视线），用 fireproximityprompt 直接触发
chest = { on = false, mode = "teleport", opened = 0, state = "未开启", last = nil }
M.chest = chest

local function chestFolder()
	local cf = workspace:FindFirstChild("ChestsStuffFolder")
	return cf and cf:FindFirstChild("ActiveMapChests")
end

local function chestPrompt(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("ProximityPrompt") then return d end
	end
	return nil
end

local function chestPart(model)
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
end

local function nearestChest()
	local f = chestFolder()
	if not f then return nil end
	local _, _, hrp = char()
	if not hrp then return nil end
	local best, bd
	for _, m in ipairs(f:GetChildren()) do
		local p = chestPart(m)
		if p then
			local d = (p.Position - hrp.Position).Magnitude
			if not bd or d < bd then best, bd = m, d end
		end
	end
	return best, bd
end

local function openChest(model)
	local prompt = chestPrompt(model)
	if not prompt then return false, "箱子无交互点" end
	local ok = pcall(fireproximityprompt, prompt)
	task.wait(0.35)
	if model.Parent then
		pcall(function() prompt:InputHoldBegin() end)
		task.wait(0.1)
		pcall(function() prompt:InputHoldEnd() end)
		task.wait(0.5)
	end
	return not model.Parent and true or (ok and true or false), nil
end

local chestBusy = false
local function chestTick()
	if chestBusy then return end
	chestBusy = true
	local ok, err = pcall(function()
		local model, dist = nearestChest()
		if not model then
			chest.state = "等刷新"
			return
		end
		chest.state = string.format("宝箱 %d 格", math.floor(dist or 0))
		if dist <= 4.5 then
			local done, why = openChest(model)
			if done then
				if chest.last ~= model then
					chest.opened = chest.opened + 1
					chest.last = model
				end
				chest.state = "已开 " .. chest.opened
			else
				chest.state = "开箱失败" .. (why and ("：" .. why) or "")
			end
			return
		end
		local c, h, hrp = char()
		if not (h and hrp) then return end
		local part = chestPart(model)
		if chest.mode == "teleport" then
			local dst = part.Position + Vector3.new(0, 2.5, 2.5)
			hrp.CFrame = CFrame.new(dst)
			task.wait(0.25)
			local done = openChest(model)
			if done then
				if chest.last ~= model then
					chest.opened = chest.opened + 1
					chest.last = model
				end
				chest.state = "传送开箱 " .. chest.opened
			end
		else
			h:MoveTo(part.Position)
		end
	end)
	chestBusy = false
	if not ok then chest.state = "异常：" .. tostring(err) end
end

function M.setChest(on)
	chest.on = on == true
	if chest.on then
		if not getgenv().__PF_CHEST_LOOP then
			getgenv().__PF_CHEST_LOOP = task.spawn(function()
				while getgenv().__PF_HOLD do
					task.wait(0.6)
					if chest.on then chestTick() end
				end
				getgenv().__PF_CHEST_LOOP = nil
			end)
		end
	else
		chest.state = "已关闭"
	end
	return chest.on
end

function M.setChestMode(m)
	chest.mode = ((m == "teleport" or m == "直接传送")) and "teleport" or "walk"
	return chest.mode
end

-- ══════════ 跳过开箱动画 ══════════
-- 开箱动画在 PlayerGui.OpeningLootGui.LootOpeningFrame（滚轮逐格展示），纯客户端演出。
-- 奖励由服务端在触发宝箱时已发放，所以直接隐藏动画不会丢奖励。
loot = { on = false, skipped = 0, last = "" }

local function lootItems(frame)
	local roll = frame:FindFirstChild("CanvasGroupRoll")
	roll = roll and roll:FindFirstChild("RollFrame")
	local names = {}
	if roll then
		for _, c in ipairs(roll:GetChildren()) do
			if c:IsA("Frame") then
				local label
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("TextLabel") and d.Text ~= "" then label = d.Text; break end
				end
				if not label then label = c.Name end
				names[#names + 1] = label
			end
		end
	end
	return names
end

local function skipLoot()
	local pg = plr.PlayerGui
	local g = pg:FindFirstChild("OpeningLootGui")
	if not g then return false end
	-- 真实路径：OpeningLootGui.PrincipalFrame.LootOpeningFrame（递归找，防止层级变动）
	local f = g:FindFirstChild("LootOpeningFrame", true)
	if not f then return false end
	if not (f.Visible or g.Enabled) then return false end
	loot.last = table.concat(lootItems(f), " / ")
	-- 停掉动画脚本，避免它继续改属性把我们刚设的 Visible 又拉回来
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("LocalScript") or d:IsA("Script") then
			pcall(function() d.Disabled = true end)
		end
	end
	f.Visible = false
	g.Enabled = false
	loot.skipped = loot.skipped + 1
	local nf = getgenv().__PF_NOTIFY
	if nf then pcall(nf, "已跳过开箱动画：" .. (loot.last ~= "" and loot.last or "奖励已到账")) end
	return true
end

-- 光藏界面还不够：动画由 Shared.LootOpening 的 play() 驱动，
-- 内部固定 3 / 4.25 / 5.5 秒后才收发 LootOpeningDoneEvent，期间 isBusy 挡住下一次开箱。
-- 把 play() 换成瞬时版（隐藏界面 + 立刻发 Done），才是真正跳过；关闭时还原原函数。
local function patchLoot()
	local ok, mod = pcall(function() return require(RS.Shared:WaitForChild("LootOpening", 10)) end)
	if not ok or type(mod) ~= "table" or type(mod.play) ~= "function" then return false end
	if getgenv().__PF_LOOT_ORIG then return true end
	getgenv().__PF_LOOT_ORIG = mod.play
	getgenv().__PF_LOOT_MOD = mod
	local doneEv = RS.Events.RemoteEvents:FindFirstChild("LootOpeningDoneEvent")
	mod.play = function(name, payload)
		local pg = plr.PlayerGui
		local g = pg:FindFirstChild("OpeningLootGui")
		if g then
			local f = g:FindFirstChild("LootOpeningFrame", true)
			if f then f.Visible = false end
			g.Enabled = false
		end
		if doneEv then pcall(function() doneEv:FireServer(name, payload) end) end
		loot.skipped = loot.skipped + 1
		loot.last = tostring(name)
		return true
	end
	return true
end

local function unpatchLoot()
	local mod = getgenv().__PF_LOOT_MOD
	local orig = getgenv().__PF_LOOT_ORIG
	if mod and orig then pcall(function() mod.play = orig end) end
	getgenv().__PF_LOOT_MOD = nil
	getgenv().__PF_LOOT_ORIG = nil
end

function M.setSkipLoot(on)
	loot.on = on == true
	if loot.on then
		pcall(patchLoot)
		if not getgenv().__PF_LOOT_CONN then
			getgenv().__PF_LOOT_CONN = RunService.Heartbeat:Connect(function()
				if loot.on then pcall(skipLoot) end
			end)
		end
	else
		pcall(unpatchLoot)
		if getgenv().__PF_LOOT_CONN then
			pcall(function() getgenv().__PF_LOOT_CONN:Disconnect() end)
			getgenv().__PF_LOOT_CONN = nil
		end
	end
	return loot.on
end


-- ══════════ ⑩ 反虚空 ══════════
-- 落地时记录安全点；踩空（悬空且脚下 350 格内没有真地面）当帧拉回安全点，不等坠落。
-- 兜底：低于最近地面 200 格也立即拉回。虚空伤害是秒杀，必须抢在坠落之前。
voidc = { on = false, back = 0, safe = nil, floorY = nil, msg = "" }
M.voidc = voidc

local VOID_FALL = 350  -- 脚下这么多格内没有地面 = 虚空（够长：正常跳台/下坡不会误判）
local VOID_DROP = 200  -- 低于最近地面这么多格 = 已坠入虚空（兜底）

function M.setAntiVoid(on)
	voidc.on = on == true
	if not voidc.on then
		if getgenv().__PF_VOID_CONN then
			pcall(function() getgenv().__PF_VOID_CONN:Disconnect() end)
			getgenv().__PF_VOID_CONN = nil
		end
		voidc.msg = "已关闭"
		return false
	end
	local _, _, hrp = char()
	voidc.msg = "守护中"
	if getgenv().__PF_VOID_CONN then return true end
	local function isKillPart(inst)
		if not inst then return false end
		local n = string.lower(inst.Name)
		return string.find(n, "kill") ~= nil or string.find(n, "void") ~= nil
			or string.find(n, "death") ~= nil or string.find(n, "lava") ~= nil
			or string.find(n, "damage") ~= nil
	end

	-- 向下找「真地面」：排除角色自己 + 穿透秒杀板
	local function groundBelow(startPos, dist)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { plr.Character }
		local traveled = 0
		while traveled < dist do
			local from = startPos - Vector3.new(0, traveled, 0)
			local r = workspace:Raycast(from, Vector3.new(0, -(dist - traveled), 0), params)
			if not r then return nil end
			if not isKillPart(r.Instance) then return r end
			traveled = (startPos.Y - r.Position.Y) + 2
		end
		return nil
	end

	-- 只有站在真地面上才建立安全点（悬浮/空中开启时不会记成半空，避免救人->再掉->再救死循环）
	local _, h0, hrp0 = char()
	if hrp0 and h0 and h0.FloorMaterial ~= Enum.Material.Air and groundBelow(hrp0.Position, 12) then
		voidc.safe = hrp0.Position
		voidc.floorY = hrp0.Position.Y
	end

	local function rescue(hrp)
		local target = voidc.safe
		if not target then return false end
		local ray = groundBelow(Vector3.new(target.X, target.Y + 30, target.Z), 300)
		if not ray then
			voidc.safe = nil
			return false
		end
		local pos = ray.Position + Vector3.new(0, 4, 0)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(pos)
		pcall(function()
			local h = hrp.Parent:FindFirstChildOfClass("Humanoid")
			if h then
				h:ChangeState(Enum.HumanoidStateType.Landed)
				h:ChangeState(Enum.HumanoidStateType.Running)
			end
		end)
		voidc.t = os.clock()
		voidc.back = voidc.back + 1
		voidc.msg = "检测到掉入虚空，已自动回到地面(≧∇≦)ﾉ"
		local nf = getgenv().__PF_NOTIFY
		if nf then pcall(nf, voidc.msg) end
		return true
	end

	getgenv().__PF_VOID_CONN = RunService.Stepped:Connect(function()
		if not voidc.on then return end
		local c, h, hrp = char()
		if not (c and h and hrp) then return end
		if h.Health <= 0 then return end
		if voidc.t and os.clock() - voidc.t < 0.6 then return end
		local y = hrp.Position.Y
		local vy = hrp.AssemblyLinearVelocity.Y
		-- 只有「确实站在实地」才记录安全点（FloorMaterial 会滞后一帧，不能只信它）
		if h.FloorMaterial ~= Enum.Material.Air then
			if math.abs(vy) < 30 and groundBelow(hrp.Position, 12) then
				voidc.safe = hrp.Position
				if not voidc.floorY or hrp.Position.Y < voidc.floorY then voidc.floorY = hrp.Position.Y end
			end
			return
		end
		-- ① 踩空：正在下落，且脚下 40 格内没有真地面 → 当帧拉回
		if vy < -10 then
			if not groundBelow(hrp.Position, VOID_FALL) then
				if rescue(hrp) then return end
			end
		end
		-- ② 兜底：已经低于最近地面 200 格
		if voidc.floorY and y < voidc.floorY - VOID_DROP then
			rescue(hrp)
		end
	end)
	return true
end


-- ══════════ ⑪ 透视 ══════════
-- 头顶显示：名字 / 血量 / 当前能力 / 稀有度 / 获取概率（概率直接读游戏图鉴里的 Chance 文本）
local espc = { on = false, guis = {}, powers = nil, powersAt = 0 }
M.espc = espc

local RARITY_CN = {
	Basic = "基础", Rare = "稀有", Epic = "史诗",
	Legendary = "传说", Mythic = "神话", Godly = "神级",
}
local RARITY_COLOR = {
	Basic = Color3.fromRGB(205, 205, 205),
	Rare = Color3.fromRGB(95, 175, 255),
	Epic = Color3.fromRGB(190, 125, 255),
	Legendary = Color3.fromRGB(255, 195, 70),
	Mythic = Color3.fromRGB(255, 95, 95),
	Godly = Color3.fromRGB(120, 255, 205),
}

-- 从图鉴 UI 扫出 力量 -> {稀有度, 概率}
local function buildPowerTable()
	local gui = plr:FindFirstChild("PlayerGui")
	if not gui then return nil end
	local frame
	for _, d in ipairs(gui:GetDescendants()) do
		if d.Name == "IndexFrame" then frame = d break end
	end
	if not frame then return nil end
	local map, n = {}, 0
	for _, sc in ipairs(frame:GetDescendants()) do
		if sc:IsA("ScrollingFrame") then
			local rar = string.match(sc.Name, "^(%a+)PowersScroll$")
			if rar then
				for _, btn in ipairs(sc:GetChildren()) do
					if btn:IsA("TextButton") then
						local pn = btn:FindFirstChild("PowerName")
						local name = pn and pn.Text or string.match(btn.Name, "%)%s*(.+)$")
						if name and name ~= "" then
							local ch = btn:FindFirstChild("Chance") or btn:FindFirstChild("ChanceLocked")
							map[name] = { rarity = rar, chance = ch and ch.Text or "" }
							n = n + 1
						end
					end
				end
			end
		end
	end
	return n > 0 and map or nil
end

local function espMake(p)
	local c = p.Character
	if not c then return nil end
	local head = c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
	if not head then return nil end
	local old = espc.guis[p]
	if old then pcall(function() old:Destroy() end) end

	local bb = Instance.new("BillboardGui")
	bb.Name = "__PF_ESP"
	bb.Adornee = head
	bb.Size = UDim2.new(0, 230, 0, 74)
	bb.StudsOffset = Vector3.new(0, 2.4, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 2500
	bb.Parent = head

	local function label(y, h, size, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.35
		l.TextWrapped = true
		l:SetAttribute("BaseY", y)
		l:SetAttribute("BaseH", h)
		l:SetAttribute("BaseSize", size)
		l.Parent = bb
		return l
	end
	label(0, 16, 13, Color3.fromRGB(255, 255, 255)).Name = "NameLbl"
	label(16, 15, 12, Color3.fromRGB(120, 255, 140)).Name = "HpLbl"
	label(31, 30, 12, Color3.fromRGB(200, 200, 200)).Name = "PowerLbl"

	local bg = Instance.new("Frame")
	bg.Name = "BarBg"
	bg.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	bg.BackgroundTransparency = 0.35
	bg.BorderSizePixel = 0
	bg:SetAttribute("BaseY", 65)
	bg:SetAttribute("BaseH", 5)
	bg.Parent = bb

	local fill = Instance.new("Frame")
	fill.Name = "BarFill"
	fill.BackgroundColor3 = Color3.fromRGB(80, 220, 100)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.Parent = bg

	espc.guis[p] = bb
	espc.styleKey = nil
	return bb
end

-- 按 CFG.espScale / CFG.espAlpha 统一刷新字号与透明度
local function styleSig()
	return string.format("%d|%.2f", tonumber(CFG.espScale) or 100, tonumber(CFG.espAlpha) or 0)
end

local function espStyle()
	local sc = (tonumber(CFG.espScale) or 100) / 100
	local al = math.clamp(tonumber(CFG.espAlpha) or 0, 0, 0.9)
	for _, bb in pairs(espc.guis) do
		if bb and bb.Parent then
			bb.Size = UDim2.new(0, math.max(120, math.floor(230 * sc)), 0, math.max(40, math.floor(74 * sc)))
			for _, d in ipairs(bb:GetChildren()) do
				local by = d:GetAttribute("BaseY")
				local bh = d:GetAttribute("BaseH")
				if by and bh then
					local isBar = d.Name == "BarBg"
					d.Position = UDim2.new(isBar and 0.05 or 0, 0, 0, math.floor(by * sc))
					d.Size = UDim2.new(isBar and 0.9 or 1, 0, 0, math.max(isBar and 3 or 8, math.floor(bh * sc)))
				end
				if d:IsA("TextLabel") then
					local bs = d:GetAttribute("BaseSize")
					if bs then d.TextSize = math.max(8, math.floor(bs * sc)) end
					d.TextTransparency = al
					d.TextStrokeTransparency = math.clamp(al + 0.2, 0, 1)
				end
			end
		end
	end
	espc.styleKey = styleSig()
end

local function espTick()
	if not espc.on then return end
	if not espc.powers or os.clock() - espc.powersAt > 10 then
		local m = buildPowerTable()
		if m then espc.powers = m end
		espc.powersAt = os.clock()
	end
	local map = espc.powers or {}
	for _, p in ipairs(Players:GetPlayers()) do
		local bb = espc.guis[p]
		if not (bb and bb.Parent) then
			bb = espMake(p)
		end
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if bb and h then
			local hp = math.max(0, math.floor(h.Health + 0.5))
			local mhp = math.max(1, math.floor(h.MaxHealth + 0.5))
			local ratio = math.clamp(hp / mhp, 0, 1)
			local hpCol = ratio > 0.6 and Color3.fromRGB(110, 255, 130)
				or (ratio > 0.3 and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 90, 90))
			local cp = c:FindFirstChild("CurrentPower")
			local pname = cp and tostring(cp.Value) or "?"
			local info = map[pname]
			local rar = info and info.rarity or nil
			local rc = rar and RARITY_COLOR[rar] or Color3.fromRGB(190, 190, 190)
			local nl = bb:FindFirstChild("NameLbl")
			local hl = bb:FindFirstChild("HpLbl")
			local pl2 = bb:FindFirstChild("PowerLbl")
			local bar = bb:FindFirstChild("BarBg")
			local fill = bar and bar:FindFirstChild("BarFill")
			if nl then
				nl.Text = p.DisplayName .. (p == plr and "（你）" or "")
				nl.TextColor3 = p == plr and Color3.fromRGB(150, 220, 255) or Color3.fromRGB(255, 255, 255)
			end
			if hl then
				hl.Text = string.format("HP %d/%d", hp, mhp)
				hl.TextColor3 = hpCol
			end
			if pl2 then
				if info then
					pl2.Text = string.format("%s · %s · %s", pname,
						RARITY_CN[rar] or rar, info.chance)
				else
					pl2.Text = pname
				end
				pl2.TextColor3 = rc
			end
			if bar then bar.Visible = true end
			if fill then
				fill.Size = UDim2.new(ratio, 0, 1, 0)
				fill.BackgroundColor3 = hpCol
			end
		end
	end
	for p, bb in pairs(espc.guis) do
		if not bb.Parent or not p.Parent then
			pcall(function() bb:Destroy() end)
			espc.guis[p] = nil
		end
	end
	if espc.styleKey ~= styleSig() then espStyle() end
end

function M.setESP(on)
	espc.on = on == true
	if not espc.on then
		if getgenv().__PF_ESP_CONN then
			pcall(function() getgenv().__PF_ESP_CONN:Disconnect() end)
			getgenv().__PF_ESP_CONN = nil
		end
		for _, bb in pairs(espc.guis) do pcall(function() bb:Destroy() end) end
		espc.guis = {}
		return false
	end
	if getgenv().__PF_ESP_CONN then return true end
	getgenv().__PF_ESP_CONN = RunService.Heartbeat:Connect(espTick)
	return true
end

end -- PF_SCOPE
-- ══════════ Obsidian UI ══════════
-- ===================== ZeroHub Dark Glass UI Adapter (v13: Click Sound Effect) =====================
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

    -- Tap / click sound effect (rbxassetid://1111494243)
    local clickSound = new("Sound", {
        Name = "ZeroGlassClickSfx",
        SoundId = "rbxassetid://1111494243",
        Volume = 0.45,
        PlaybackSpeed = 1,
    }, sg)
    local function playClick()
        pcall(function()
            if not clickSound or not clickSound.Parent then return end
            local s = clickSound:Clone()
            s.Parent = sg
            s:Play()
            task.delay(1.5, function()
                if s and s.Parent then s:Destroy() end
            end)
        end)
    end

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
            playClick()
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
        local target = (forceState ~= nil) and (forceState == true) or (not MainFrame.Visible)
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

        -- Minimized floating capsule (156x32)
        local mini = new("TextButton", {
            Name = "ZeroGlassMiniPill",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 14),
            Size = UDim2.fromOffset(156, 32),
            BackgroundColor3 = T.MainBG,
            BackgroundTransparency = 0.12,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "",
            Visible = not main.Visible,
            ZIndex = 180,
        }, sg)
        corner(mini, UDim.new(1, 0))
        local miniScale = new("UIScale", { Scale = 1 }, mini)
        local miniStroke = gradStroke(mini, 1.2, T.StrokeGlow, T.StrokeB, 72, 0.1)
        attachLiquidGlass(mini, miniStroke, { PeakTrans = 0.68, HoldTrans = 0.78 })

        local miniDot = new("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 13, 0.5, 0),
            Size = UDim2.fromOffset(7, 7),
            BackgroundColor3 = Color3.fromRGB(228, 228, 236),
            BorderSizePixel = 0,
            ZIndex = 181,
        }, mini)
        corner(miniDot, UDim.new(1, 0))
        local dotPulseRunning = false
        local function startDotPulse()
            if dotPulseRunning then return end
            dotPulseRunning = true
            task.spawn(function()
                while dotPulseRunning and miniDot.Parent and mini.Visible do
                    tw(miniDot, 1.4, { BackgroundTransparency = 0.55 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                    task.wait(1.45)
                    if not (dotPulseRunning and miniDot.Parent and mini.Visible) then break end
                    tw(miniDot, 1.4, { BackgroundTransparency = 0.05 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                    task.wait(1.45)
                end
                dotPulseRunning = false
            end)
        end

        local miniLbl = new("TextLabel", {
            Position = UDim2.new(0, 27, 0, 0),
            Size = UDim2.new(1, -37, 1, 0),
            BackgroundTransparency = 1,
            Font = T.FontBold,
            Text = titleText,
            TextSize = 12,
            TextColor3 = T.TextMain,
            TextTransparency = 0,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 181,
        }, mini)

        makeInertiaDrag(mini, mini, function()
            if setWindowVisible then setWindowVisible(true) end
        end)

        -- True morphing animation controller: Window <-> Small Capsule Pill
        local mainCorner = main:FindFirstChildOfClass("UICorner")
        local savedPos = main.Position
        local innerParts = {}
        local function setInnerVisible(vis)
            for _, p in ipairs(innerParts) do
                if p and p.Parent then p.Visible = vis end
            end
        end

        local animToken = 0
        setWindowVisible = function(vis)
            animToken = animToken + 1
            local tok = animToken
            local pillW, pillH = 156, 32
            local pillTargetPos = UDim2.new(
                mini.Position.X.Scale,
                mini.Position.X.Offset,
                mini.Position.Y.Scale,
                mini.Position.Y.Offset + pillH * 0.5
            )

            if vis then
                -- Restore: pause inertia drag so TweenService never fights Heartbeat
                dotPulseRunning = false
                main:SetAttribute("ZH_Morphing", true)
                tw(miniLbl, 0.10, { TextTransparency = 1, Position = UDim2.new(0, 32, 0, 0) }, Enum.EasingStyle.Sine)
                tw(miniDot, 0.10, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
                mini.Visible = false

                mainScale.Scale = 1
                main.Size = UDim2.fromOffset(pillW, pillH)
                main.Position = pillTargetPos
                main.BackgroundTransparency = 0.12
                if mainCorner then mainCorner.CornerRadius = UDim.new(0, math.floor(pillH / 2)) end
                setInnerVisible(false)
                main.Visible = true
                setBlur(true)

                tw(main, 0.50, {
                    Size = UDim2.fromOffset(winW, winH),
                    Position = savedPos,
                    BackgroundTransparency = T.MainTrans,
                }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                if mainCorner then
                    tw(mainCorner, 0.46, { CornerRadius = UDim.new(0, mainRadius) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                end
                task.delay(0.18, function()
                    if animToken ~= tok then return end
                    setInnerVisible(true)
                end)
                task.delay(0.52, function()
                    if animToken ~= tok then return end
                    main:SetAttribute("ZH_Morphing", false)
                end)
            else
                -- Minimize: lock inertia drag so window glides smoothly up to the pill slot without snapping back!
                savedPos = main.Position
                main:SetAttribute("ZH_Morphing", true)
                dotPulseRunning = false
                setBlur(false)
                setInnerVisible(false)
                mainScale.Scale = 1

                miniLbl.TextTransparency = 1
                miniLbl.Position = UDim2.new(0, 35, 0, 0)
                miniDot.BackgroundTransparency = 1
                mini.BackgroundTransparency = 0.12
                miniStroke.Transparency = 0.10

                tw(main, 0.44, {
                    Size = UDim2.fromOffset(pillW, pillH),
                    Position = pillTargetPos,
                    BackgroundTransparency = 0.12,
                }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                if mainCorner then
                    tw(mainCorner, 0.40, { CornerRadius = UDim.new(0, math.floor(pillH / 2)) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                end

                task.delay(0.42, function()
                    if animToken ~= tok then return end
                    miniScale.Scale = 1
                    mini.Visible = true
                    main.Visible = false
                    main:SetAttribute("ZH_Morphing", false)
                    -- Gradually reveal dot & title text after landing seamlessly as the pill
                    tw(miniDot, 0.34, { BackgroundTransparency = 0.05 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                    tw(miniLbl, 0.42, { TextTransparency = 0, Position = UDim2.new(0, 27, 0, 0) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
                    task.delay(0.44, function()
                        if animToken ~= tok then return end
                        startDotPulse()
                    end)
                end)
            end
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
                            playClick()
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

local Library = __ZH_CREATE_LIB()
getgenv().__PF_LIB = Library
local Options = Library.Options
local Toggles = Library.Toggles

local Window = Library:CreateWindow({
	Title = "力量随机生成",
	Footer = "v3",
	CornerRadius = 16,
	Font = Enum.Font.GothamMedium,
	Center = true,
	AutoShow = true,
	Resizable = true,
	NotifySide = "Right",
	ShowCustomCursor = false,
})
WU_BG.apply(Library, Window)

local TabHome = Window:AddTab("主页", "house")
local TabFight = Window:AddTab("战斗", "crosshair")
local TabEye = Window:AddTab("透视", "eye")
local TabSafe = Window:AddTab("防护", "shield")
local TabMove = Window:AddTab("移动", "wind")
local TabFarm = Window:AddTab("农场", "coins")
local TabPot = Window:AddTab("药水", "flask-conical")
local TabFun = Window:AddTab("趣味", "gamepad")
local TabKing = Window:AddTab("国王", "crown")
local TabRage = Window:AddTab("暴力功能", "zap")

local function notify(msg)
	pcall(function() Library:Notify(tostring(msg), 2) end)
end
getgenv().__PF_NOTIFY = notify

local function confirm(title, desc, onYes)
	local ok = pcall(function()
		Window:AddDialog("pf_dlg_" .. tostring(os.clock()), {
			Title = title,
			Description = desc,
			FooterButtons = {
				{ Title = "确认", Variant = "Primary", Callback = function() task.spawn(onYes) end },
				{ Title = "取消", Variant = "Secondary" },
			},
		})
	end)
	if not ok then notify("确认框失败") end
end

-- 自定义文案的双按钮弹窗（按钮文字与回调都可指定）
local dlgN = 0
local function ask(title, desc, yesText, noText, onYes, onNo)
	dlgN = dlgN + 1
	local ok = pcall(function()
		Window:AddDialog("pf_ask_" .. tostring(dlgN), {
			Title = title,
			Description = desc,
			FooterButtons = {
				{
					Title = yesText or "确认",
					Variant = "Primary",
					Callback = function()
						task.spawn(function() if onYes then onYes() end end)
					end,
				},
				{
					Title = noText or "取消",
					Variant = "Secondary",
					Callback = function()
						task.spawn(function() if onNo then onNo() end end)
					end,
				},
			},
		})
	end)
	if not ok then notify("弹窗失败") end
end

-- ───── 主页 ─────
local GCode = TabHome:AddLeftGroupbox("兑换 / 抽卡")
local GSkill = TabHome:AddRightGroupbox("技能点")
local GFloat = TabMove:AddLeftGroupbox("悬浮 / 挂机")
local GAcc = TabMove:AddRightGroupbox("加速")
local GRew = TabFun:AddLeftGroupbox("奖励")
local GFps = TabFun:AddRightGroupbox("FPS")
local GAfk = TabSafe:AddRightGroupbox("防挂机")

local lblCode = GCode:AddLabel("-", true)
local lblRoll = GCode:AddLabel("-", true)
local lblSkill = GSkill:AddLabel("-", true)
local lblFloat = GFloat:AddLabel("-", true)
local lblRew = GRew:AddLabel("-", true)
local lblAfk = GAfk:AddLabel("-", true)
local lblFps = GFps:AddLabel("-", true)

local function setLbl(l, t) pcall(function() l:SetText(tostring(t)) end) end

-- ───── 暴力功能 ─────
local GRage = TabRage:AddLeftGroupbox("飞速旋钮")
local lblRage = GRage:AddLabel("未开启", true)

local rageToggle
local rageSync = false

local function rageTicker()
	task.spawn(function()
		while M.rage.on do
			if os.clock() < M.rage.burstUntil then
				setLbl(lblRage, "加速中…")
			else
				setLbl(lblRage, "点 ROLL 触发")
			end
			task.wait(0.3)
		end
		setLbl(lblRage, "未开启")
	end)
end

local function rageTurnOn()
	M.setRagePower(true)
	rageTicker()
end

local function rageTurnOff()
	M.setRagePower(false)
	setLbl(lblRage, "未开启")
end

rageToggle = GRage:AddToggle("RageSpin", {
	Text = "飞速旋钮",
	Default = false,
	Callback = function(v)
		if rageSync then return end
		if not v then
			rageTurnOff()
			return
		end
		-- 风险提示只弹一次
		if getgenv().__PF_RAGE_AGREED then
			rageTurnOn()
			return
		end
		ask("风险提示", "有封号风险", "确定开启", "我再想想",
			function()
				getgenv().__PF_RAGE_AGREED = true
				rageTurnOn()
			end,
			function()
				rageSync = true
				pcall(function() rageToggle:SetValue(false) end)
				rageSync = false
			end)
	end,
})


-- ───── 国王 ─────
local GKing = TabKing:AddLeftGroupbox("自动抢王")
local lbKing = GKing:AddLabel("检测中…", true)

local kingc = { on = false, conn = nil, last = "", tries = 0, cd = 0, holdPos = nil, noclip = false, depth = 12, insideDepth = 0, thick = 0, homePos = nil, avoid = 26 }

local function crownPart()
	local kc = workspace:FindFirstChild("KingCrown")
	local dome = kc and kc:FindFirstChild("Forcefield Dome")
	if dome and dome:IsA("BasePart") then return dome end
	local map = workspace:FindFirstChild("Map")
	local ak = map and map:FindFirstChild("AttachmentKing")
	if ak and ak:IsA("BasePart") then return ak end
	return nil
end

local function kingValue()
	local ck = RS:FindFirstChild("CurrentKing")
	return ck and tostring(ck.Value) or ""
end

-- 无碰撞体积（自己）：所有部件 CanCollide=false，并丢进独立碰撞组（与所有组都不碰撞）
-- 原来的 CanCollide / 碰撞组记在属性上，退出时原样还原
local PhysicsService = game:GetService("PhysicsService")
local CG = "PF_NoClip"
local function ensureCG()
	pcall(function() PhysicsService:RegisterCollisionGroup(CG) end)
	pcall(function()
		for _, g in ipairs(PhysicsService:GetCollisionGroups()) do
			local name = type(g) == "string" and g or (g.Name or "")
			if name ~= "" and name ~= CG then
				PhysicsService:CollisionGroupSetCollidable(CG, name, false)
			end
		end
	end)
end

local function partNoClip(d)
	if d:GetAttribute("PF_CG") == nil then d:SetAttribute("PF_CG", d.CollisionGroup) end
	if not d:GetAttribute("PF_CC") and d.CanCollide then d:SetAttribute("PF_CC", true) end
	d.CanCollide = false
	pcall(function() d.CollisionGroup = CG end)
end

local function setNoClip(on)
	local c = plr.Character
	if getgenv().__PF_KING_NC_CONN then
		pcall(function() getgenv().__PF_KING_NC_CONN:Disconnect() end)
		getgenv().__PF_KING_NC_CONN = nil
	end
	kingc.noclip = on
	if not c then return end
	if on then
		ensureCG()
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then partNoClip(d) end
		end
		-- 占位期间新加的部件（变身/换装/配件）也一起无碰撞
		getgenv().__PF_KING_NC_CONN = c.DescendantAdded:Connect(function(d)
			if kingc.noclip and d:IsA("BasePart") then partNoClip(d) end
		end)
	else
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then
				local cg = d:GetAttribute("PF_CG")
				if cg ~= nil then
					pcall(function() d.CollisionGroup = cg end)
					d:SetAttribute("PF_CG", nil)
				end
				if d:GetAttribute("PF_CC") then
					d.CanCollide = true
					d:SetAttribute("PF_CC", nil)
				end
			end
		end
	end
end

local function stopHold()
	local wasHolding = kingc.holdPos ~= nil
	kingc.holdPos = nil
	local c = plr.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	-- 只要是我们把它设成 PlatformStand 的，就必须还原，否则站着不动/悬空
	if h and kingc.psChanged then h.PlatformStand = false end
	kingc.psChanged = nil
	if getgenv().__PF_KINGHOLD then
		pcall(function() getgenv().__PF_KINGHOLD:Disconnect() end)
		getgenv().__PF_KINGHOLD = nil
	end
	local function restoreCollide()
		if not kingc.holdPos and kingc.noclip then setNoClip(false) end
	end
	-- 先把人送出来，再恢复碰撞：先恢复碰撞会被方块挤开、弹进虚空
	local backPos = kingc.homePos or kingc.groundPos
	if wasHolding and backPos then
		local gp = backPos
		local function back()
			if kingc.holdPos then return end  -- 已经开始新的占位，别把人拽回去
			local _, _, hrp2 = char()
			if not hrp2 then return end
			hrp2.AssemblyLinearVelocity = Vector3.zero
			hrp2.AssemblyAngularVelocity = Vector3.zero
			hrp2.CFrame = CFrame.new(gp)
		end
		back()
		task.delay(0.06, back)
		task.delay(0.2, back)
		task.delay(0.35, restoreCollide)
	else
		restoreCollide()
	end
end

local function startHold(pos)
	stopHold()
	kingc.holdPos = pos
	setNoClip(true)
	local c = plr.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then
		kingc.psChanged = true
		h.PlatformStand = true
	end
	-- 先瞬移过去，否则下一帧的「离目标太远」判定会把刚设好的位置当成被弹开
	local _, _, hrp0 = char()
	if hrp0 then
		hrp0.AssemblyLinearVelocity = Vector3.zero
		hrp0.CFrame = CFrame.new(pos)
	end
	-- 用 Stepped（物理步进前）钉位：RenderStepped 钉会被这一步的物理再推一次，表现为抽搐/被弹飞
	getgenv().__PF_KINGHOLD = RunService.Stepped:Connect(function()
		if not kingc.holdPos then return end
		local c2, h2, hrp = char()
		if not hrp then return end
		-- 死了/复活了就别再把人往地底拽
		if h2 and h2.Health <= 0 then
			stopHold()
			return
		end
		-- 被服务器弹开或已经穿进虚空（离目标太远）→ 放弃占位并回地面
		if (hrp.Position - kingc.holdPos).Magnitude > 30 then
			stopHold()
			return
		end
		-- 游戏会自己把部件的 CanCollide 改回来，一改回来人就被地面顶出去，所以每帧强制无碰撞
		for _, d in ipairs(c2:GetDescendants()) do
			if d:IsA("BasePart") and (d.CanCollide or d.CollisionGroup ~= CG) then partNoClip(d) end
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(kingc.holdPos)
	end)
end

-- 直接钻进王冠正下方的实心方块里（穿墙隐身），不再浮在地面上
local function seizeKing(reason)
	local _, _, hrp = char()
	local part = crownPart()
	if not (hrp and part) then return false, "无王冠或角色" end
	local p = part.Position
	local target
	local rp = RaycastParams.new()
	local exclude = {}
	local kc = workspace:FindFirstChild("KingCrown")
	if kc then exclude[#exclude + 1] = kc end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Character then exclude[#exclude + 1] = pl.Character end
	end
	rp.FilterDescendantsInstances = exclude
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local op = OverlapParams.new()
	op.FilterDescendantsInstances = exclude
	op.FilterType = Enum.RaycastFilterType.Exclude
	-- 判断某个点是不是在实心方块里（用命中盒近似，够用）
	local function solidAt(pos)
		local parts = workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(1.5, 1.5, 1.5), op)
		for _, q in ipairs(parts) do
			if q.CanCollide then return true end
		end
		return false
	end
	local ray = workspace:Raycast(p - Vector3.new(0, 2, 0), Vector3.new(0, -300, 0), rp)
	-- 跳过非碰撞体（特效/判定框/装饰），只认真正能站人的地面
	local guard = 0
	while ray and not ray.Instance.CanCollide and guard < 8 do
		guard = guard + 1
		ray = workspace:Raycast(ray.Position - Vector3.new(0, 0.2, 0), Vector3.new(0, -300, 0), rp)
	end
	if ray then
		local top = ray.Position
		-- 逐格往下量这层实心方块有多厚，人不能钻穿它掉进虚空
		local thick = 0
		for d = 1, math.min(kingc.depth + 10, 80) do
			if solidAt(top - Vector3.new(0, d, 0)) then thick = d else break end
		end
		kingc.thick = thick
		if thick < 4 then return false, "地板太薄" end
		-- 实测 45 格以下会瞬间死亡（地图有秒杀区），30 格稳定，所以卡 30
		kingc.insideDepth = math.min(kingc.depth, thick - 2, 30)
		target = top - Vector3.new(0, kingc.insideDepth, 0)
		kingc.groundPos = top + Vector3.new(0, 4, 0)
	else
		return false, "王冠下方无地面"
	end
	if not kingc.holdPos then kingc.homePos = hrp.Position end
	startHold(target)
	kingc.tries = kingc.tries + 1
	return true, reason or "已钻进王冠下方"
end
getgenv().__PF_KING_SEIZE = seizeKing
getgenv().__PF_KING_STOP = function() stopHold() end
getgenv().__PF_KINGC = kingc

function M.setKingAuto(on)
	kingc.on = on == true
	if not on then
		if kingc.conn then pcall(task.cancel, kingc.conn) end
		kingc.conn = nil
		stopHold()
		return false
	end
	if kingc.conn then return true end
	kingc.last = kingValue()
	kingc.conn = task.spawn(function()
		local function someoneNear(pos, radius)
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= plr and pl.Character then
					local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
					if hrp and (hrp.Position - pos).Magnitude <= radius then return true end
				end
			end
			return false
		end
		while kingc.on do
			local now = kingValue()
			local cp = crownPart()
			local cpPos = cp and cp.Position
			local intruder = cpPos and someoneNear(cpPos, kingc.avoid) or false
			if kingc.holdPos and intruder then
				-- 有人也来抢：先回原位，等人走了再继续
				stopHold()
				kingc.cd = os.clock() + 3
			elseif now == tostring(plr.Name) then
				if kingc.holdPos or kingc.noclip then
					stopHold()
				end
			else
				local free = (now == "" or Players:FindFirstChild(now) == nil)
				if free and not intruder and os.clock() >= kingc.cd then
					local ok, msg = seizeKing("国王空位")
					if ok then
						kingc.cd = os.clock() + 4
					else
						kingc.cd = os.clock() + 3
					end
				end
			end
			kingc.last = now
			task.wait(0.5)
		end
	end)
	return true
end

GKing:AddToggle("KingAuto", {
	Text = "自动抢王",
	Default = false,
	Callback = function(v) M.setKingAuto(v) end,
})

GKing:AddSlider("KingDepth", {
	Text = "潜入深度",
	Min = 3,
	Max = 30,
	Default = 12,
	Rounding = 0,
	Suffix = " 格",
	Callback = function(v) kingc.depth = math.floor(tonumber(v) or 12) end,
})

GKing:AddButton({
	Text = "占位",
	Func = function()
		local ok, msg = seizeKing("手动")
		notify(msg or "完成")
	end,
})

GKing:AddButton({
	Text = "取消占位",
	Func = function()
		stopHold()
		notify("已退出占位")
	end,
})

GKing:AddLabel("深度上限 30 格", true)

local busy = false

local function refreshCode()
	setLbl(lblCode, M.inGroup() and "已加群" or "未加群")
end

GCode:AddButton({
	Text = "加群 / 兑换",
	Func = function()
		if busy then return end
		if not M.inGroup() then
			local _, msg = M.joinGroup()
			setLbl(lblCode, msg)
			task.delay(3, refreshCode)
			return
		end
		busy = true
		setLbl(lblCode, "兑换中…")
		task.spawn(function()
			local ok, a, msg = pcall(M.redeemCodes)
			setLbl(lblCode, ok and (msg or "完成") or ("失败：" .. tostring(a)))
			busy = false
			task.delay(2, refreshCode)
		end)
	end,
})

local tgAutoRoll = GCode:AddToggle("AutoRoll", {
	Text = "自动抽卡",
	Default = false,
	Callback = function(v)
		if v then
			M.startRoll()
			setLbl(lblRoll, "抽卡中…")
		else
			M.stopRoll()
			setLbl(lblRoll, string.format("已停 · %d 次 · %s · 拒 %d", rollStats.n, rollStats.last, M.fast.reject))
		end
	end,
})

GCode:AddSlider("RollThr", {
	Text = "抢发阈值",
	Min = 0,
	Max = 1,
	Default = M.fast.threshold,
	Rounding = 2,
	Suffix = " s",
	Callback = function(v) M.fast.threshold = tonumber(v) or M.fast.threshold end,
})

local lblKeep = GCode:AddLabel("保留：未选择", true)
for _, k in ipairs({
	{ key = "Iron", text = "Iron（银）" },
	{ key = "Gold", text = "Gold（黄金）" },
	{ key = "Diamond", text = "Diamond（钻石）" },
}) do
	GCode:AddToggle("Keep" .. k.key, {
		Text = "抽到 " .. k.text .. " 就停",
		Default = CFG.keepSel[k.key] == true,
		Callback = function(v)
			CFG.keepSel[k.key] = v
			local sel = {}
			for _, kk in ipairs({ "Iron", "Gold", "Diamond" }) do
				if CFG.keepSel[kk] then sel[#sel + 1] = kk end
			end
			setLbl(lblKeep, #sel > 0 and ("保留：" .. table.concat(sel, " / ")) or "保留：未选择")
		end,
	})
end
getgenv().__PF_KEEP_STOP = function(name)
	setLbl(lblKeep, "已保留 " .. tostring(name))
	pcall(function() tgAutoRoll:SetValue(false) end)
end

GCode:AddToggle("AutoClaim", {
	Text = "自动领奖",
	Default = CFG.autoClaim == true,
	Callback = function(v)
		CFG.autoClaim = v
		if v then
			task.spawn(function()
				local _, msg = M.claimAll()
				setLbl(lblRoll, msg)
			end)
		end
	end,
})

local function refreshSkill()
	if not okTree then setLbl(lblSkill, "无技能配置") return end
	local list, total, coins = M.scanSkills()
	if total == 0 then
		setLbl(lblSkill, string.format("金币 %s · 暂无可买", fmt(coins)))
	else
		setLbl(lblSkill, string.format("金币 %s · 可买 %d\n%s", fmt(coins), total, list[1] or "-"))
	end
end

local function runBuy()
	busy = true
	setLbl(lblSkill, "购买中…")
	task.spawn(function()
		local bought, fail = M.buyBatch(6)
		setLbl(lblSkill, bought == 0 and "买了 0 个" or string.format("已买 %d · 失败 %d", bought, fail))
		busy = false
		task.delay(1.2, refreshSkill)
	end)
end

GSkill:AddButton({
	Text = "扫描",
	Func = function()
		setLbl(lblSkill, "扫描中…")
		task.spawn(function() task.wait(0.05) refreshSkill() end)
	end,
})

GSkill:AddButton({
	Text = "购买",
	Func = function()
		if busy then return end
		local list, total = M.scanSkills()
		if total == 0 then setLbl(lblSkill, "暂无可买") return end
		if CFG.autoAllow then
			runBuy()
		else
			local sample = {}
			for i = 1, math.min(#list, 4) do sample[i] = list[i] end
			confirm("购买技能点？", table.concat(sample, "  "), runBuy)
		end
	end,
})

GSkill:AddToggle("SkillNoConfirm", {
	Text = "免确认",
	Default = CFG.autoAllow == true,
	Callback = function(v) CFG.autoAllow = v end,
})

GFloat:AddButton({
	Text = "悬浮",
	Func = function()
		local _, msg = M.floatUp(800)
		setLbl(lblFloat, msg)
	end,
})
GFloat:AddButton({
	Text = "落地",
	Func = function()
		local _, msg = M.floatDown()
		setLbl(lblFloat, msg)
	end,
})
GFloat:AddToggle("AutoFloat", {
	Text = "自动悬浮",
	Default = CFG.autoAfk == true,
	Callback = function(v)
		CFG.autoAfk = v
		-- 关掉自动悬浮 = 立刻收回平台并送回地面（否则会挂在半空，被反虚空反复判定）
		if not v then
			local ok, msg = M.floatDown()
			setLbl(lblFloat, tostring(msg))
		end
	end,
})

GRew:AddButton({
	Text = "领图鉴",
	Func = function()
		setLbl(lblRew, "领取中…")
		task.spawn(function()
			local _, msg = M.claimIndex()
			setLbl(lblRew, msg)
		end)
	end,
})
GRew:AddButton({
	Text = "领徽章",
	Func = function()
		setLbl(lblRew, "领取中…")
		task.spawn(function()
			local _, msg = M.claimBadges()
			setLbl(lblRew, msg)
		end)
	end,
})
GRew:AddToggle("AutoRewards", {
	Text = "自动领取",
	Default = CFG.autoRewards == true,
	Callback = function(v) CFG.autoRewards = v end,
})

GAfk:AddToggle("AntiAfk", {
	Text = "防挂机",
	Default = CFG.antiAfk == true,
	Callback = function(v) CFG.antiAfk = v end,
})

GFps:AddToggle("FxOff", {
	Text = "关特效",
	Default = getgenv().__PF_FPS == true,
	Callback = function(v)
		local on = getgenv().__PF_FPS == true
		if v ~= on then
			local _, msg = M.fxToggle()
			notify(msg)
		end
	end,
})


local GFight = TabFight:AddLeftGroupbox("攻击")
local GProt = TabSafe:AddLeftGroupbox("防护")
local GEsp = TabEye:AddLeftGroupbox("透视显示")
local lbFight = GFight:AddLabel("未开启", true)
local lbMove = GProt:AddLabel("-", true)
local lbEsp = GEsp:AddLabel("血量 / 能力 / 获取概率", true)

GFight:AddToggle("AutoAttack", {
	Text = "自动攻击",
	Default = false,
	Callback = function(v) M.setCombat(v) end,
})

GFight:AddSlider("AtkRange", {
	Text = "攻击范围",
	Min = 3,
	Max = 60,
	Default = tonumber(combat.range) or 12,
	Rounding = 0,
	Suffix = " 格",
	Callback = function(v) M.setCombatRange(v) end,
})

GFight:AddToggle("AutoLead", {
	Text = "自动预判",
	Default = true,
	Callback = function(v) M.setAutoLead(v) end,
})

GFight:AddSlider("AtkLead", {
	Text = "手动预判提前量",
	Min = 0,
	Max = 600,
	Default = tonumber(combat.lead) or 200,
	Rounding = 0,
	Suffix = " ms",
	Callback = function(v) M.setCombatLead(v) end,
})

GFight:AddInput("LockTarget", {
	Text = "锁定目标",
	Placeholder = "留空=最近",
	Default = "",
	Finished = true,
	ClearTextOnFocus = false,
	Callback = function(v) M.setCombatLock(v) end,
})

GFight:AddDropdown("AtkMove", {
	Text = "攻击方式",
	Default = "传送",
	Values = { ["传送"] = "teleport", ["行走"] = "walk" },
	Callback = function(v) M.setCombatMove(v) end,
})

GFight:AddToggle("AutoSwing", {
	Text = "自动挥击",
	Default = false,
	Callback = function(v) M.setSwing(v) end,
})

GFight:AddSlider("SwingRange", {
	Text = "挥击触发范围",
	Min = 2,
	Max = 40,
	Default = 8,
	Rounding = 0,
	Suffix = " 格",
	Callback = function(v) M.setSwingRange(v) end,
})

GFight:AddDropdown("HitboxRange", {
	Text = "判定框大小",
	Default = "默认",
	Values = { ["默认"] = 0, ["8 格"] = 8, ["12 格"] = 12, ["18 格"] = 18 },
	Callback = function(v) M.setHitboxRange(v) end,
})

GEsp:AddToggle("ESP", {
	Text = "开启透视",
	Default = false,
	Callback = function(v)
		M.setESP(v)
		setLbl(lbEsp, v and "血量 / 能力 / 获取概率" or "已关闭")
	end,
})

GEsp:AddSlider("EspSize", {
	Text = "字体大小",
	Min = 50,
	Max = 250,
	Default = tonumber(CFG.espScale) or 100,
	Rounding = 0,
	Suffix = "%",
	Callback = function(v) CFG.espScale = v end,
})

GEsp:AddSlider("EspAlpha", {
	Text = "字体透明度",
	Min = 0,
	Max = 90,
	Default = math.floor((tonumber(CFG.espAlpha) or 0.15) * 100),
	Rounding = 0,
	Suffix = "%",
	Callback = function(v) CFG.espAlpha = v / 100 end,
})

GProt:AddToggle("RagdollFix", {
	Text = "防布娃娃",
	Default = false,
	Callback = function(v) M.setRagdollFix(v) end,
})

GProt:AddToggle("AntiVoid", {
	Text = "反虚空",
	Default = false,
	Callback = function(v) M.setAntiVoid(v) end,
})

GAcc:AddSlider("SpeedVal", {
	Text = "加速",
	Min = 0,
	Max = 200,
	Default = 0,
	Rounding = 0,
	Suffix = " 格/秒",
	Callback = function(v) M.setSpeed(v) end,
})


local GChest = TabFarm:AddLeftGroupbox("自动开宝箱")
local lbChest = GChest:AddLabel("未开启", true)

GChest:AddToggle("AutoChest", {
	Text = "自动开宝箱",
	Default = false,
	Callback = function(v) M.setChest(v) end,
})

GChest:AddDropdown("ChestMode", {
	Text = "靠近方式",
	Default = "直接传送",
	Values = { ["直接传送"] = "teleport", ["走过去"] = "walk" },
	Callback = function(v) M.setChestMode(v) end,
})

GChest:AddToggle("SkipLoot", {
	Text = "跳过开箱动画",
	Default = false,
	Callback = function(v) M.setSkipLoot(v) end,
})

-- ───── 药水 ─────
local GPotSel = TabPot:AddLeftGroupbox("药水")
local GPotAuto = TabPot:AddRightGroupbox("自动")
local lblPot = GPotSel:AddLabel("先打开药水店", true)
local lblPotInfo = GPotAuto:AddLabel("-", true)

local potValues = {}
for name in pairs(POTION_CURRENCY) do potValues[name] = disp(name) end

local function syncSel()
	local ok, opt = pcall(function() return Options.PotionSel end)
	if not (ok and opt and type(opt.Value) == "table") then return end
	local set = {}
	for k, v in pairs(opt.Value) do
		if v then set[k] = true end
	end
	CFG.potionSel = set
end

local function allQty(n)
	n = math.clamp(math.floor(tonumber(n) or 1), 1, 99)
	for name in pairs(POTION_CURRENCY) do CFG.qty[name] = n end
	return n
end
if not next(CFG.qty) then allQty(1) end

GPotSel:AddDropdown("PotionSel", {
	Text = "选择药水",
	Values = potValues,
	Multi = true,
	Callback = function() syncSel() end,
})

GPotSel:AddInput("PotionQty", {
	Text = "数量",
	Default = tostring(CFG.qty["Lucky Potion"] or 1),
	Numeric = true,
	Finished = true,
	ClearTextOnFocus = false,
	Callback = function(v) allQty(v) end,
})

local function selectedCostText()
	local sum = { Coins = 0, Diamonds = 0, CandyCorns = 0 }
	for _, p in ipairs(M.potionList()) do
		if CFG.potionSel[p.name] then
			sum[p.currency] = (sum[p.currency] or 0) + p.price * (tonumber(CFG.qty[p.name]) or 1)
		end
	end
	local parts = {}
	for _, cur in ipairs({ "Coins", "Diamonds", "CandyCorns" }) do
		if sum[cur] > 0 then parts[#parts + 1] = fmt(sum[cur]) .. " " .. (CUR_LABEL[cur] or cur) end
	end
	return #parts > 0 and table.concat(parts, " + ") or "0"
end

local function doBuySelected()
	setLbl(lblPot, "购买中…")
	local n, msg = M.buySelected()
	setLbl(lblPot, n > 0 and string.format("已买 %d 种", n) or msg)
end

GPotSel:AddButton({
	Text = "购买选中",
	Func = function()
		syncSel()
		if CFG.confirmed then
			task.spawn(doBuySelected)
		else
			confirm("确认购买", "花费 " .. selectedCostText(), function()
				CFG.confirmed = true
				doBuySelected()
			end)
		end
	end,
})

GPotSel:AddButton({
	Text = "喝选中",
	Func = function()
		syncSel()
		task.spawn(function()
			setLbl(lblPot, "喝药水中…")
			local n, msg = M.useSelected()
			setLbl(lblPot, n > 0 and string.format("已喝 %d 瓶", n) or msg)
		end)
	end,
})

GPotAuto:AddToggle("TimedBuy", {
	Text = "定时买",
	Default = CFG.timed == true,
	Callback = function(v)
		CFG.timed = v
		if v then syncSel() end
		setLbl(lblPotInfo, v and ("每 " .. M.intervalDesc() .. " 买一次") or "已关")
	end,
})

local function ivInput(idx, text, key, maxv)
	GPotAuto:AddInput(idx, {
		Text = text,
		Default = tostring(CFG[key]),
		Numeric = true,
		Finished = true,
		ClearTextOnFocus = false,
		Callback = function(v)
			CFG[key] = math.clamp(math.floor(tonumber(v) or 0), 0, maxv)
		end,
	})
end
ivInput("IvH", "间隔·时", "ivH", 99)
ivInput("IvM", "间隔·分", "ivM", 99)
ivInput("IvS", "间隔·秒", "ivS", 99)

GPotAuto:AddToggle("AutoDrink", {
	Text = "自动喝",
	Default = CFG.autoDrink == true,
	Callback = function(v)
		CFG.autoDrink = v
		if v then syncSel() end
	end,
})

local function potionInfoText()
	local cur = data("Currency") or {}
	local lim = effectSlotLimit()
	local lines = {
		string.format("金币 %s · 钻石 %s · 效果 %d%s", fmt(cur.Coins), fmt(cur.Diamonds), M.effectCount(), lim and ("/" .. lim) or ""),
	}
	local list = M.potionList()
	for _, p in ipairs(list) do
		local line = string.format("%s %d%s 有%d", disp(p.name), p.price, CUR_LABEL[p.currency] or "", p.owned)
		local nxt = CFG.nextAt[p.name]
		if CFG.timed and CFG.potionSel[p.name] and nxt then
			line = line .. " · 下次 " .. hms(nxt - os.clock())
		end
		lines[#lines + 1] = line
	end
	if #list == 0 then lines[#lines + 1] = "先在游戏里打开药水店" end
	return table.concat(lines, "\n")
end

-- ───── 自动刷 ─────
local GFarm = TabFarm:AddLeftGroupbox("自动刷")
local GFarmInfo = TabFarm:AddRightGroupbox("状态")
local lblFarm = GFarmInfo:AddLabel("未运行", true)

local FARM_DEF = {
	coins = { name = "金币", cur = "Coins" },
	diamonds = { name = "钻石", gadget = "Billionaire", cur = "Diamonds" },
}

-- 手套不固定：按 RollCDAddition（越小越快）从已拥有的里挑最快，同速比金币加成
local function bestGlove()
	local inv = (data("Inventory") or {}).Gloves or {}
	local root = RS:FindFirstChild("Gloves")
	if not root then return "Surge" end
	local best, bestCd, bestCoin
	for _, folder in ipairs(root:GetChildren()) do
		if folder:IsA("Folder") then
			for _, g in ipairs(folder:GetChildren()) do
				if (tonumber(inv[g.Name]) or 0) > 0 then
					local st = g:FindFirstChild("Stats")
					local cdv = st and st:FindFirstChild("RollCDAddition")
					local cnv = st and st:FindFirstChild("CoinMultiAddition")
					local cd = cdv and tonumber(cdv.Value) or 0
					local cn = cnv and tonumber(cnv.Value) or 0
					if not bestCd or cd < bestCd or (cd == bestCd and cn > (bestCoin or 0)) then
						best, bestCd, bestCoin = g.Name, cd, cn
					end
				end
			end
		end
	end
	return best or "Surge"
end

local function farmEquipped(model)
	local ch = plr.Character
	return ch ~= nil and ch:FindFirstChild(model) ~= nil
end

local function farmEquip(eventName, model)
	local ev = RE:FindFirstChild(eventName)
	if not ev then return false end
	pcall(function() ev:FireServer(model) end)
	return true
end

local hudLabel, hudButton
local stopFarm

local function destroyHud()
	if hudLabel then pcall(function() hudLabel:Destroy() end) hudLabel = nil end
	if hudButton then pcall(function() hudButton:Destroy() end) hudButton = nil end
	getgenv().__PF_FARM_HUD = nil
end

stopFarm = function()
	local st = getgenv().__PF_FARM
	destroyHud()
	if not st then return end
	getgenv().__PF_FARM = nil
	M.stopRoll()
	CFG.timed = false
	CFG.autoDrink = false
	pcall(function() Toggles.TimedBuy:SetValue(false) end)
	pcall(function() Toggles.AutoDrink:SetValue(false) end)
	pcall(function() Library:Toggle(true) end)
	setLbl(lblFarm, "已停止")
end

local function farmTick(st)
	if M.keepHit then
		st.status = "已保留 " .. tostring(M.keepHit)
		stopFarm()
		return
	end
	local def = FARM_DEF[st.mode]
	if M.clearAnim() then st.anim = (st.anim or 0) + 1 end
	st.glove = st.glove or bestGlove()
	if not farmEquipped(st.glove) then
		if farmEquip("GloveEquipEvent", st.glove) then st.status = "装备 " .. st.glove end
	else
		st.status = "手套 " .. st.glove
	end

	-- 小工具不固定：钻石模式挂亿万富翁，金币模式只确保不带亿万富翁
	local gad = st.gadget
	if gad and gad ~= "" then
		if not farmEquipped(gad) then
			farmEquip("GadgetEquipEvent", gad)
			st.status = "装备 " .. gad
		else
			st.status = st.status .. " · " .. gad
		end
	elseif farmEquipped("Billionaire") then
		farmEquip("GadgetEquipEvent", "")
		st.status = "卸下亿万富翁"
	end

	if not M.padAlive() then
		local ok = M.floatUp(800)
		if ok then st.status = "悬浮中" end
	end

	local slots = effectSlotLimit() or 0
	local th = getgenv().__PF_ROLL
	if not getgenv().__PF_ROLL_ON or not th or coroutine.status(th) == "dead" then
		getgenv().__PF_ROLL_ON = nil
		M.startRoll()
	end
	st.status = "抽卡中"

	local potList
	if st.mode == "coins" then
		potList = { "Lucky Potion", "Speedy Potion", "Haste Potion" }
	else
		potList = { "Speedy Potion", "Haste Potion" }
		if slots >= 3 then potList[#potList + 1] = "Fortune Potion" end
	end
	st.potList = potList

	for _, nm in ipairs(potList) do
		if getgenv().__PF_FARM ~= st then return end
		if not M.effectActive(nm) then
			st.potWait = st.potWait or {}
			local now = os.clock()
			if now >= (st.potWait[nm] or 0) then
				st.potWait[nm] = now + 6
				local inv = (data("Inventory") or {}).Potions or {}
				if (tonumber(inv[nm]) or 0) < 1 then
					if M.buyPotion(nm, 1) then st.bought = st.bought + 1 end
					task.wait(0.25)
				end
				if M.usePotion(nm) then st.drunk = st.drunk + 1 end
			end
		end
	end

	local elapsed = os.clock() - st.t0
	local cur = tonumber((data("Currency") or {})[def.cur]) or 0
	local SHORT = { ["Lucky Potion"] = "幸运", ["Speedy Potion"] = "加速", ["Haste Potion"] = "急速", ["Fortune Potion"] = "财富" }
	local bt = {}
	for _, nm in ipairs(potList) do
		bt[#bt + 1] = SHORT[nm] .. (M.effectActive(nm) and "✓" or "×")
	end
	local buffs = table.concat(bt, " ")
	local text = string.format(
		"刷%s %s\n抽 %d · +%s\n药水 买%d 喝%d\n%s",
		def.name, hms(elapsed), rollStats.n - st.baseRolls, fmt(math.max(0, cur - st.base)),
		st.bought, st.drunk, buffs
	)
	if hudLabel then pcall(function() hudLabel:SetText(text) end) end
	setLbl(lblFarm, text .. "\n" .. (st.status or ""))
end

local function startFarm(mode)
	local def = FARM_DEF[mode]
	if not def then return end
	if getgenv().__PF_FARM then stopFarm() end
	M.keepHit = nil
	CFG.timed = false
	CFG.autoDrink = false
	pcall(function() Toggles.TimedBuy:SetValue(false) end)
	pcall(function() Toggles.AutoDrink:SetValue(false) end)

	local st = {
		mode = mode,
		glove = bestGlove(),
		gadget = (mode == "diamonds") and def.gadget or nil,
		t0 = os.clock(),
		base = tonumber((data("Currency") or {})[def.cur]) or 0,
		baseRolls = rollStats.n,
		bought = 0,
		drunk = 0,
		status = "启动中…",
	}
	getgenv().__PF_FARM = st

	pcall(function() hudLabel = Library:AddDraggableLabel("刷" .. def.name .. "…") end)
	pcall(function() hudButton = Library:AddDraggableButton({ Text = "停止刷", Func = function() stopFarm() end }) end)
	getgenv().__PF_FARM_HUD = { Destroy = destroyHud }
	pcall(function() Library:Toggle(false) end)

	task.spawn(function()
		while getgenv().__PF_FARM == st and not Library.Unloaded do
			pcall(farmTick, st)
			task.wait(1)
		end
	end)
end

GFarm:AddButton({ Text = "刷金币", Func = function() startFarm("coins") end })
GFarm:AddButton({ Text = "刷钻石", Func = function() startFarm("diamonds") end })
GFarm:AddButton({ Text = "停止", Func = function() stopFarm() end })

refreshCode()
pcall(refreshSkill)

Library:OnUnload(function()
	pcall(stopFarm)
	M.stopRoll()
	pcall(M.setRagePower, false)
	pcall(M.floatDown)
	pcall(M.setCombat, false)
	pcall(M.setRagdollFix, false)
	pcall(M.setSpeed, 0)
	pcall(M.restoreHitbox)
	pcall(M.setChest, false)
	pcall(M.setAntiVoid, false)
	pcall(M.setKingAuto, false)
	if getgenv().__PF_AFK_CONN then pcall(function() getgenv().__PF_AFK_CONN:Disconnect() end) getgenv().__PF_AFK_CONN = nil end
	if getgenv().__PF_FPS_CONN_MAIN then pcall(function() getgenv().__PF_FPS_CONN_MAIN:Disconnect() end) getgenv().__PF_FPS_CONN_MAIN = nil end
	getgenv().__PF_HOLD = nil
	getgenv().__PF_KICK_STOP = nil
	getgenv().__PF_LIB = nil
	getgenv().__PF_PANEL = nil
end)
getgenv().__PF_PANEL = Library.ScreenGui
getgenv().__PF_KICK_STOP = function()
	pcall(function() tgAutoRoll:SetValue(false) end)
	pcall(stopFarm)
	setLbl(lblRoll, "被踢，已停机")
end
getgenv().__PF_HOLD = true

-- 面板一加载就按配置领一次，不用再手动关掉/打开
if CFG.autoClaim then
	task.spawn(function()
		task.wait(5)
		if CFG.autoClaim then
			local ok, msg = M.claimAll()
			setLbl(lblRoll, msg)
		end
	end)
end

-- ══════════ 主循环 ══════════
getgenv().__PF_LOOP = task.spawn(function()
	local lastHp = nil
	local lastRoll, lastRewards = 0, -60
	local lastDrink = 0
	while not Library.Unloaded do
		task.wait(1)
		local _, hum, hrp = char()
		local hp = hum and math.floor(hum.Health) or 0

		-- 悬浮平台跟随；被传送则放弃平台
		if M.padAlive() and hrp then
			local pad = workspace:FindFirstChild(PAD_NAME)
			if pad then
				local d = (hrp.Position - pad.Position).Magnitude
				if d > 60 then
					pad:Destroy()
					setLbl(lblFloat, "被传送，已收起平台")
				elseif d > 8 then
					hrp.CFrame = CFrame.new(pad.Position + Vector3.new(0, 4, 0))
				end
			end
		end

		if getgenv().__PF_ROLL_ON and os.clock() - lastRoll > 0.8 then
			lastRoll = os.clock()
			local c = char()
			local cp = c and c:FindFirstChild("CurrentPower")
			if cp then rollStats.last = tostring(cp.Value) end
			setLbl(lblRoll, string.format("抽卡中 · %d 次 · %s · 拒 %d · %s", rollStats.n, rollStats.last, M.fast.reject, M.fast.lastResult))
		end

		local frames = getgenv().__PF_FRAMES or 0
		getgenv().__PF_FRAMES = 0
		setLbl(lblFps, string.format("FPS %d · %s", frames, getgenv().__PF_FPS and ("特效已关 " .. tostring(getgenv().__PF_FX_N)) or "特效正常"))
		setLbl(lblAfk, string.format("%s · 拦截 %d · %s", hms(os.clock() - afk.t0), afk.kicks, CFG.antiAfk and "开" or "关"))
		setLbl(lbFight, (combat.on and string.format("范围 %d · 预判 %dms%s · 延迟 %dms · %s · 挥 %d · 中 %d · %s%s",
			combat.range, math.floor(leadMs()), combat.autoLead and "(自动)" or "", combat.ping or 0,
			walk.state ~= "" and walk.state or "待机", combat.swings, combat.hits,
			combat.target and ("目标 " .. tostring(combat.target.plr.Name)) or "搜索中",
			combat.err and (" · " .. combat.err) or "") or "自动攻击未开启")
			.. (swing.on and string.format(" · 自动挥击 %d 格 · 已触发 %d", swing.range, swing.n) or ""))
		setLbl(lbChest, string.format("%s · 已开 %d · 跳过动画 %d", chest.state, chest.opened, loot.skipped))
		setLbl(lbMove, string.format("解除 %d · 速度 %d\n反虚空 %s · 救回 %d", rag.fixed, move.speed, voidc.on and voidc.msg or "关", voidc.back))

		local kv = kingValue()
		local cp = crownPart()
		local dist = (cp and hrp) and math.floor((cp.Position - hrp.Position).Magnitude) or -1
		setLbl(lbKing, string.format("国王：%s%s\n监控 %s · 尝试 %d · 距离 %d · 地下 %d 格",
			kv == "" and "空位" or kv,
			(kv ~= "" and Players:FindFirstChild(kv) == nil) and "（已离线）" or "",
			kingc.on and "开" or "关", kingc.tries, dist, kingc.insideDepth))

		if CFG.autoClaim and os.clock() - (M.claimLast or 0) > 90 then
			local rem = RE:FindFirstChild("ClaimDailyReward")
			if rem then
				M.claimLast = os.clock()
				pcall(function() rem:FireServer() end)
			end
		end

		if CFG.autoRewards and os.clock() - lastRewards > 60 then
			lastRewards = os.clock()
			task.spawn(function()
				local ni, mi = M.claimIndex()
				local nb, mb = M.claimBadges()
				if ni or nb then setLbl(lblRew, tostring(mi) .. " · " .. tostring(mb)) end
			end)
		end

		-- 定时购买
		if CFG.timed and not M._buyBusy then
			local iv = M.intervalSeconds()
			for _, p in ipairs(M.potionList()) do
				if CFG.potionSel[p.name] then
					local nxt = CFG.nextAt[p.name]
					if nxt and os.clock() >= nxt then
						local qty = math.clamp(math.floor(tonumber(CFG.qty[p.name]) or 1), 1, 99)
						CFG.nextAt[p.name] = os.clock() + iv
						M._buyBusy = true
						local ok, msg = M.buyPotion(p.name, qty)
						M._buyBusy = false
						setLbl(lblPot, (ok and "定时 " or "定时失败 ") .. msg)
					end
				end
			end
		end

		-- 自动喝
		if CFG.autoDrink and os.clock() - lastDrink > 3 then
			lastDrink = os.clock()
			task.spawn(function()
				for _, p in ipairs(M.potionList()) do
					if CFG.potionSel[p.name] and p.owned > 0 and not M.effectActive(p.name) then
						local ok, msg = M.usePotion(p.name)
						if ok then setLbl(lblPot, msg) end
						task.wait(0.3)
					end
				end
			end)
		end

		-- 药水页信息（仅该页可见时刷新）
		pcall(function() setLbl(lblPotInfo, potionInfoText()) end)

		-- 自动悬浮
		if CFG.autoAfk and hrp then
			local attacked = lastHp and hp < lastHp - 2
			local near = false
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= plr and p.Character then
					local h = p.Character:FindFirstChild("HumanoidRootPart")
					if h and (h.Position - hrp.Position).Magnitude < 300 then near = true break end
				end
			end
			if (attacked or near) and not M.padAlive() then
				local _, msg = M.floatUp(800)
				setLbl(lblFloat, "自动升空：" .. tostring(msg))
			end
		end
		lastHp = hp
	end
	getgenv().__PF_LOOP = nil
end)

WU_BG.tab(Library, Window)
print("[辅助] v3 已加载")

