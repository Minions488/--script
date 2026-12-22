--[[ 巫 script · OasisUI 版（优化版 2.6.3）
  界面：OasisUI（https://github.com/Mold53/OasisUI）
  分区：1 环境/Config  2 工具  3 白名单  4 适配层(通知/确认/HUD/Perf)  5 功能注册表
        6 功能模块（全部默认关闭）  7 游戏脚本  8 OasisUI 界面与启动
  新增功能：在「6 功能模块」里写 reg({ id=, name=, desc=, category=, enable=, disable= })，界面会自动生成对应控件。
  2.6.3：欢迎页置顶并默认打开（上文字 → 中 Logo → 下更新说明与联系方式）；主题完全跟随 OasisUI；
        9 个主题名汉化；字体下拉修复；独立开窗音/开关音/点击音；「我的」页签（3D 形象 / 我的资料 / 好友）。
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local me = Players.LocalPlayer
local WS = workspace
local env = (getgenv and getgenv()) or _G

if type(env.__WU_UI) == "table" and env.__WU_UI.Destroy then pcall(env.__WU_UI.Destroy) end
env.__WU_UI = nil

-- ===================== 1. Config =====================
local RGB = Color3.fromRGB
local Config = {
	Name = "巫 script", Version = "2.6.3", UIVersion = "OasisUI", Author = "wu",
	QQ = "3600136747", Contact = "3600136747", Roblox = "GOTUXT",
	Key = "by wu",
	Whitelist = { Enabled = true, UserIds = {}, Names = { "AK91_JB", "9191ccd", "GOTUXT", "magegg207", "jojoak98kj" } },
	Files = { Key = "WuScript_SavedKey.txt", ForceKey = "WuScript_ForceKeyEntry.txt", Watch = "WuScript_WatchPlayers.txt", Logo = "welcome_banner.png" },
	Sfx = { on = "sfx_on.wav", off = "sfx_off.wav", click = "sfx_click.wav", open = "sfx_open.wav" },
	LibUrl = "https://raw.githubusercontent.com/Mold53/OasisUI/main/dist/OasisUI.lua",
	IntroAnim = {
		Enabled = true,
		Title = "巫 script",
		Subtitle = "by wu · v2.6.3",
		SoundId = "rbxassetid://1845405968",
		SoundStart = 0,
		SoundDuration = 6.0,
		SoundVolume = 4.0,
		BlurSize = 24,
		MinDuration = 1.15,
	},
	ProjectStatus = {
		g_bug      = "discontinued", -- 虫子进化（黑色：停止维护中）
		g_phone    = "discontinued", -- 造一部手机（黑色：停止维护中）
		g_kaiju    = "untested",     -- Kaiju Alpha（黄色：未经测试）
		g_dontstop = "untested",     -- 不要停下（黄色：未经测试）
		-- 其余独立项目默认 "ok"（绿色：正常使用）
	},
	Folder = "WuScript",
	Font = Enum.Font.GothamMedium, FontBold = Enum.Font.GothamBold,
	UI = { text = 13 },
	Perf = { interval = 0.5, light = 2 },
	Categories = { "基础功能", "移动功能", "视觉", "战斗", "自动化", "实用工具", "服务器", "独立项目", "游戏脚本", "其他功能" },
	-- 分类 → Aether 图标（Lucide 名称；库里找不到会自动显示首字母）
	Icons = { ["基础功能"] = "user", ["移动功能"] = "move", ["视觉"] = "eye", ["战斗"] = "crosshair", ["自动化"] = "bot", ["实用工具"] = "wrench", ["服务器"] = "server", ["独立项目"] = "box", ["游戏脚本"] = "gamepad-2", ["其他功能"] = "layers" },
	Notify = { dur = { info = 3, success = 2.5, warn = 4, error = 6 } },
	Status = { ok = RGB(92, 184, 128), warn = RGB(242, 184, 72), err = RGB(244, 96, 96), dim = RGB(150, 156, 170) },
}

-- ===================== 3. 工具 =====================
local function new(class, props, parent)
	local o = Instance.new(class)
	if props then for k, v in pairs(props) do o[k] = v end end
	if parent then o.Parent = parent end
	return o
end

local Maid = {}
Maid.__index = Maid
function Maid.new() return setmetatable({ items = {} }, Maid) end
function Maid:Give(x)
	if x ~= nil then self.items[#self.items + 1] = x end
	return x
end
function Maid:Clean()
	local items = self.items
	self.items = {}
	for i = #items, 1, -1 do
		local x = items[i]
		if type(x) == "function" then
			pcall(x)
		elseif type(x) == "table" and x.Clean then
			pcall(x.Clean, x)
		elseif type(x) == "thread" then
			pcall(task.cancel, x)
		elseif x ~= nil then
			if not pcall(function() x:Disconnect() end) then pcall(function() x:Destroy() end) end
		end
	end
end

local function deepcopy(t)
	if type(t) ~= "table" then return t end
	local r = {}
	for k, v in pairs(t) do r[k] = deepcopy(v) end
	return r
end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function readf(name)
	local ok, r = pcall(function() if isfile and isfile(name) then return readfile(name) end return nil end)
	return ok and type(r) == "string" and r or nil
end
local function writef(name, data)
	return pcall(function() if not writefile then error("执行器不支持 writefile") end writefile(name, data) end)
end
local function copyText(s)
	local ok = pcall(function()
		if setclipboard then setclipboard(s) elseif toclipboard then toclipboard(s) else error("no clipboard") end
	end)
	return ok
end
local function charOf() return me and me.Character end
local function humOf() local c = charOf() return c and c:FindFirstChildOfClass("Humanoid") end
local function rootOf() local c = charOf() return c and c:FindFirstChild("HumanoidRootPart") end
-- ===================== 1. 白名单 =====================
do
	local W = Config.Whitelist
	local function allowed()
		if not W.Enabled then return true end
		if not me then return false end
		for _, id in ipairs(W.UserIds) do if tonumber(id) == me.UserId then return true end end
		local n, d = string.lower(tostring(me.Name)), string.lower(tostring(me.DisplayName or ""))
		for _, x in ipairs(W.Names) do
			local l = string.lower(tostring(x))
			if l == n or l == d then return true end
		end
		return false
	end
	if W.Enabled and (#W.UserIds + #W.Names) > 0 and not allowed() then
		copyText(Config.Contact)
		pcall(function()
			me:Kick("错误代码：277\n你不在白名单内，无法使用此脚本。\n作者联系方式已复制：" .. Config.Contact)
		end)
		return
	end
end

local Main = { alive = true }
local Lib, Settings, UI, Notify, Features, Perf

local function corner(inst, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 4) }, inst) end

-- ===================== 4. 适配层：把"通知 / 确认框 / HUD"接到 Aether =====================
Settings = { data = { features = {}, lightRender = false } }

Notify = { last = nil, dead = false }
function Notify.push(title, text, level, opts)
	if Notify.dead then return end
	level = (level == "success" or level == "warn" or level == "error") and level or "info"
	if opts and opts.silent then return end
	title, text = tostring(title or ""), tostring(text or "")
	local key, now = title .. "|" .. text .. "|" .. level, os.clock()
	if Notify.last and Notify.last.key == key and now - Notify.last.t < 2 then return end
	Notify.last = { key = key, t = now }
	if not Lib then warn("[巫 script] " .. title .. "：" .. text) return end
	local ok, err = pcall(function() Lib:Notify({ Title = title, Text = text, Type = level, Duration = Config.Notify.dur[level] }) end)
	if not ok then warn("[巫 script] 通知失败：" .. tostring(err)) end
end

UI = {}
-- iOS 风格缓动：Quint 减速 + 轻微回弹；关闭"iOS 流畅动画"后直接跳到目标值（无动画、零开销）
Main.ios = true
function UI.ease(inst, props, d, style)
	if not Main.ios then
		for k, v in pairs(props) do inst[k] = v end
		return nil
	end
	local t = TweenService:Create(inst, TweenInfo.new(d or 0.3, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
function UI.Confirm(title, msg, onYes, opts)
	opts = opts or {}
	if not Lib then return end
	local ok, err = pcall(function()
		Lib:Dialog({ Title = title, Text = msg, Buttons = { { Text = "取消" }, { Text = opts.yes or "确定", Primary = true, Callback = function() onYes() end } } })
	end)
	if not ok then warn("[巫 script] 确认框失败：" .. tostring(err)) end
end
-- 屏幕小标签（帧率 / 时间）挂在自己的 ScreenGui 上，和 Aether 互不影响
function UI.guiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	return game:GetService("CoreGui")
end
function UI.ensureRoot()
	if UI.root and UI.root.Parent then return UI.root end
	local sg = new("ScreenGui", { Name = "WuScriptHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	UI.gui = sg
	UI.root = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, sg)
	return UI.root
end
-- ===================== 12. Perf =====================
Perf = { fps = 0, ping = nil, frames = 0, acc = 0, subs = {}, conn = nil }
function Perf.subscribe(fn)
	Perf.subs[fn] = true
	Perf.start()
	return function()
		Perf.subs[fn] = nil
		if next(Perf.subs) == nil then Perf.stop() end
	end
end
function Perf.start()
	if Perf.conn then return end
	Perf.frames, Perf.acc = 0, 0
	Perf.conn = RunService.Heartbeat:Connect(function(dt)
		Perf.frames += 1
		Perf.acc += dt
		local iv = Settings.data.lightRender and Config.Perf.light or Config.Perf.interval
		if Perf.acc >= iv then
			Perf.fps = Perf.frames / Perf.acc
			Perf.frames, Perf.acc = 0, 0
			local ok, v = pcall(function() return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
			Perf.ping = ok and tonumber(v) or nil
			for fn in pairs(Perf.subs) do pcall(fn) end
		end
	end)
end
function Perf.stop()
	if Perf.conn then Perf.conn:Disconnect() Perf.conn = nil end
end
function Perf.destroy()
	Perf.subs = {}
	Perf.stop()
end

-- ===================== 11. Features（功能注册表） =====================
Features = { list = {}, byId = {}, subs = {}, regSubs = {}, booting = true }
local FMT = {}
FMT.__index = FMT

-- 兼容"模块表"写法：Name/Description/Category/Enabled + :Enable() :Disable() :Destroy()
local function adapt(m)
	return {
		id = m.Id or m.Name, name = m.Name, desc = m.Description, category = m.Category, kind = m.Kind, quick = m.Quick, keep = m.Keep,
		config = m.Config, settings = m.Settings,
		init = m.Init and function(f) m:Init(f) end or nil,
		enable = function(f) if m.Enable then m:Enable(f) end m.Enabled = true end,
		disable = function(f) if m.Disable then m:Disable(f) end m.Enabled = false end,
		destroy = function(f) if m.Destroy then m:Destroy(f) end end,
		onConfig = m.OnConfig and function(f, k, v) m:OnConfig(k, v, f) end or nil,
	}
end

function Features.register(def)
	if type(def) == "table" and def.Name and not def.name then def = adapt(def) end
	assert(type(def) == "table" and def.id and def.name, "功能需要 id 和 name")
	local ex = Features.byId[def.id]
	if ex then return ex end
	local f = setmetatable({
		id = def.id, Name = def.name, Description = def.desc or "", Category = def.category or "其他功能",
		Enabled = false, def = def, kind = def.kind or "toggle", Config = deepcopy(def.config or {}),
		maid = Maid.new(), listeners = {},
	}, FMT)
	local saved = Settings.data and Settings.data.features and Settings.data.features[def.id]
	if type(saved) == "table" and type(saved.config) == "table" then
		for k, v in pairs(saved.config) do
			if f.Config[k] ~= nil and type(f.Config[k]) == type(v) then f.Config[k] = v end
		end
	end
	Features.list[#Features.list + 1] = f
	Features.byId[def.id] = f
	for fn in pairs(Features.regSubs) do pcall(fn, f) end
	if not Features.booting then Notify.push("已添加功能", f.Name, "info") end
	return f
end

function FMT:Watch(fn)
	self.listeners[fn] = true
	return function() self.listeners[fn] = nil end
end
function FMT:emit()
	for fn in pairs(self.listeners) do pcall(fn, self) end
	for fn in pairs(Features.subs) do pcall(fn, self) end
end
function FMT:SetConfig(key, value)
	if self.def.onSet then
		local ok, handled = pcall(self.def.onSet, self, key, value)
		if not ok then Notify.push(self.Name, "设置失败：" .. tostring(handled), "error") return end
		if handled then return end
	end
	self.Config[key] = value
	if self.def.onConfig and self.Enabled then
		local ok, err = pcall(self.def.onConfig, self, key, value)
		if not ok then Notify.push(self.Name, "设置应用失败：" .. tostring(err), "error") end
	end
end
function FMT:Enable(silent)
	if self.Enabled then return true end
	if self.busy then return false end
	self.busy = true
	local ok, err = true, nil
	if self.def.init and not self.inited then
		ok, err = pcall(self.def.init, self)
		if ok then self.inited = true end
	end
	if ok and self.def.enable then ok, err = pcall(self.def.enable, self) end
	self.busy = false
	if not ok then
		pcall(function() self.maid:Clean() end)
		if self.def.disable then pcall(self.def.disable, self) end
		self.Enabled = false
		Notify.push(self.Name, "启用失败：" .. tostring(err), "error")
		self:emit()
		return false, err
	end
	self.Enabled = true
	if not silent and not self.def.quiet then Notify.push(self.Name, self.kind == "action" and "已执行" or "已开启", "success") end
	self:emit()
	return true
end
function FMT:Disable(silent)
	if not self.Enabled then return true end
	local ok, err = true, nil
	-- 先断开连接/循环，再还原属性，避免"强制保持"类连接把还原值又改回去
	pcall(function() self.maid:Clean() end)
	if self.def.disable then ok, err = pcall(self.def.disable, self) end
	self.Enabled = false
	if not ok then
		Notify.push(self.Name, "关闭时出错：" .. tostring(err), "error")
	elseif not silent then
		Notify.push(self.Name, "已关闭", "info")
	end
	self:emit()
	return ok
end
function FMT:Toggle(v)
	if v == nil then v = not self.Enabled end
	if v then return self:Enable() else return self:Disable() end
end
function FMT:Destroy()
	if self.Enabled then self:Disable(true) end
	if self.def.destroy then pcall(self.def.destroy, self) end
	pcall(function() self.maid:Clean() end)
	for i, x in ipairs(Features.list) do if x == self then table.remove(Features.list, i) break end end
	Features.byId[self.id] = nil
	self.destroyed = true
	self:emit()
end
-- 一键启动：初始化所有已注册模块（只执行一次；失败的模块会在启用时再次尝试并报错）
Features.initDone, Features.initBusy, Features.initFail = false, false, {}
function Features.initAll()
	if Features.initDone then return false, "已初始化，不会重复初始化" end
	Features.initBusy = true
	local okN, noInit, fail = 0, 0, {}
	for _, f in ipairs(Features.list) do
		if f.def.init and not f.inited then
			local ok, err = pcall(f.def.init, f)
			if ok then f.inited = true okN += 1 else fail[#fail + 1] = f.Name .. "（" .. tostring(err) .. "）" end
		else
			noInit += 1
		end
	end
	Features.initBusy, Features.initDone, Features.initFail = false, true, fail
	return true, { ok = okN, plain = noInit, fail = fail, total = #Features.list }
end
function Features.status()
	if Features.initBusy then return "初始化中", "warn" end
	if #Features.initFail > 0 then return "部分模块不可用", "err" end
	if Features.initDone then return "已初始化", "ok" end
	return "未初始化", "dim"
end
function Features.disableAll(silent)
	local n = 0
	for _, f in ipairs(Features.list) do
		if f.Enabled and f.kind == "toggle" and not f.def.keep then
			f:Disable(silent)
			n += 1
		end
	end
	return n
end
function Features.serialize()
	local t = {}
	for _, f in ipairs(Features.list) do
		local has = next(f.Config) ~= nil
		if has or f.Enabled then
			t[f.id] = { enabled = f.Enabled and f.kind == "toggle" and not f.def.noRestore or false, config = deepcopy(f.Config) }
		end
	end
	return t
end
function Features.restoreEnabled()
	local saved = Settings.data.features or {}
	for _, f in ipairs(Features.list) do
		local s = saved[f.id]
		if s and s.enabled == true and f.kind == "toggle" and not f.def.noRestore then f:Enable(true) end
	end
end
function Features.destroyAll()
	for i = #Features.list, 1, -1 do
		local f = Features.list[i]
		if f.Enabled and not f.def.keep then f:Disable(true) end
		if f.def.destroy then pcall(f.def.destroy, f) end
		pcall(function() f.maid:Clean() end)
	end
	Features.list, Features.byId, Features.subs, Features.regSubs = {}, {}, {}, {}
end
function Features.byCategory()
	local groups, order = {}, {}
	for _, c in ipairs(Config.Categories) do groups[c] = {} order[#order + 1] = c end
	for _, f in ipairs(Features.list) do
		if not groups[f.Category] then groups[f.Category] = {} order[#order + 1] = f.Category end
		table.insert(groups[f.Category], f)
	end
	return groups, order
end
local FPS = {}
do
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
				if i % 500 == 0 then task.wait() end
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
end

-- ===================== 14. 功能模块（全部原生重写，默认关闭） =====================
local function onChar(f, fn)
	-- 角色重生后重新应用；返回时立即对当前角色应用一次
	f.maid:Give(me.CharacterAdded:Connect(function(c) task.wait(0.15) pcall(fn, c) end))
	if charOf() then pcall(fn, charOf()) end
end
local function reg(def) return Features.register(def) end

-- ---------- 基础功能 ----------
do
	reg({
		id = "walkspeed", name = "行走速度", category = "基础功能", quick = true,
		config = { speed = 50 },
		settings = { { type = "slider", key = "speed", text = "速度", min = 16, max = 250, step = 1 } },
		enable = function(f)
			f.orig = nil
			local function apply()
				local h = humOf()
				if not h then return end
				if f.orig == nil then f.orig = h.WalkSpeed end
				if h.WalkSpeed ~= f.Config.speed then h.WalkSpeed = f.Config.speed end
			end
			onChar(f, function(c)
				f.orig = nil
				apply()
				local h = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 3)
				if h then f.maid:Give(h:GetPropertyChangedSignal("WalkSpeed"):Connect(apply)) end
			end)
		end,
		disable = function(f) local h = humOf() if h and f.orig then h.WalkSpeed = f.orig end end,
		onConfig = function(f) local h = humOf() if h then h.WalkSpeed = f.Config.speed end end,
	})
	reg({
		id = "jumppower", name = "跳跃高度", category = "基础功能",
		config = { power = 100 },
		settings = { { type = "slider", key = "power", text = "跳跃力", min = 50, max = 300, step = 1 } },
		enable = function(f)
			local function apply()
				local h = humOf()
				if not h then return end
				if f.orig == nil then f.orig = { h.UseJumpPower, h.JumpPower } end
				h.UseJumpPower = true
				if h.JumpPower ~= f.Config.power then h.JumpPower = f.Config.power end
			end
			f.orig = nil
			onChar(f, function(c)
				f.orig = nil
				apply()
				local h = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 3)
				if h then f.maid:Give(h:GetPropertyChangedSignal("JumpPower"):Connect(apply)) end
			end)
		end,
		disable = function(f)
			local h = humOf()
			if h and f.orig then h.UseJumpPower = f.orig[1] h.JumpPower = f.orig[2] end
		end,
		onConfig = function(f) local h = humOf() if h then h.UseJumpPower = true h.JumpPower = f.Config.power end end,
	})
	reg({
		id = "gravity", name = "重力", category = "基础功能",
		config = { gravity = 100 },
		settings = { { type = "slider", key = "gravity", text = "重力", min = 0, max = 500, step = 1 } },
		enable = function(f)
			f.orig = WS.Gravity
			WS.Gravity = f.Config.gravity
			f.maid:Give(WS:GetPropertyChangedSignal("Gravity"):Connect(function()
				if WS.Gravity ~= f.Config.gravity then WS.Gravity = f.Config.gravity end
			end))
		end,
		disable = function(f) if f.orig then WS.Gravity = f.orig end end,
		onConfig = function(f) WS.Gravity = f.Config.gravity end,
	})
	reg({
		id = "fov", name = "视野 FOV", category = "基础功能",
		config = { fov = 90 },
		settings = { { type = "slider", key = "fov", text = "FOV", min = 30, max = 120, step = 1 } },
		enable = function(f)
			local cam = WS.CurrentCamera
			f.orig = cam and cam.FieldOfView
			RunService:BindToRenderStep("WuScript_FOVLock", Enum.RenderPriority.Last.Value, function()
				local c = WS.CurrentCamera
				if c and c.FieldOfView ~= f.Config.fov then c.FieldOfView = f.Config.fov end
			end)
		end,
		disable = function(f)
			pcall(function() RunService:UnbindFromRenderStep("WuScript_FOVLock") end)
			local c = WS.CurrentCamera
			if c and f.orig then c.FieldOfView = f.orig end
		end,
	})
	reg({
		id = "zoom", name = "最大缩放", category = "基础功能",
		config = { zoom = 500 },
		settings = { { type = "slider", key = "zoom", text = "距离", min = 20, max = 5000, step = 10 } },
		enable = function(f) f.orig = me.CameraMaxZoomDistance me.CameraMaxZoomDistance = f.Config.zoom end,
		disable = function(f) if f.orig then me.CameraMaxZoomDistance = f.orig end end,
		onConfig = function(f) me.CameraMaxZoomDistance = f.Config.zoom end,
	})
	reg({
		id = "stretch", name = "俄罗斯比例", category = "基础功能",
		config = { y = 0.67 },
		settings = { { type = "slider", key = "y", text = "纵向比例", min = 0.4, max = 1, step = 0.01 } },
		enable = function(f)
			RunService:BindToRenderStep("WuScript_Stretch", Enum.RenderPriority.Camera.Value + 1, function()
				local c = WS.CurrentCamera
				if c then c.CFrame = c.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, f.Config.y, 0, 0, 0, 1) end
			end)
		end,
		disable = function() pcall(function() RunService:UnbindFromRenderStep("WuScript_Stretch") end) end,
	})
	reg({
		id = "resetprops", quiet = true, name = "恢复默认属性", category = "基础功能", kind = "action", actionText = "恢复",
		enable = function()
			local n = 0
			for _, id in ipairs({ "walkspeed", "jumppower", "gravity", "fov", "zoom", "stretch", "physspeed", "highjump" }) do
				local x = Features.byId[id]
				if x and x.Enabled then x:Disable(true) n += 1 end
			end
			Notify.push("恢复默认属性", n > 0 and ("已还原 " .. n .. " 项") or "没有需要还原的项目", "info", { silent = true })
		end,
	})
end

-- ---------- 移动功能 ----------
do
	reg({
		id = "physspeed", name = "物理加速", category = "移动功能",
		config = { speed = 100 },
		settings = { { type = "slider", key = "speed", text = "加速速度", min = 16, max = 520, step = 1 } },
		enable = function(f)
			f.maid:Give(RunService.Heartbeat:Connect(function()
				local r, h = rootOf(), humOf()
				if not r or not h or h.Health <= 0 then return end
				local md = h.MoveDirection
				local v = r.AssemblyLinearVelocity
				if md.Magnitude > 0 then
					r.AssemblyLinearVelocity = Vector3.new(md.X * f.Config.speed, v.Y, md.Z * f.Config.speed)
				else
					r.AssemblyLinearVelocity = Vector3.new(v.X * 0.1, v.Y, v.Z * 0.1)
				end
			end))
		end,
	})
	reg({
		id = "highjump", name = "高跳", category = "移动功能",
		config = { power = 100 },
		settings = { { type = "slider", key = "power", text = "力度", min = 50, max = 500, step = 1 } },
		enable = function(f)
			local conn
			onChar(f, function(c)
				if conn then conn:Disconnect() end
				local h = c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 3)
				if not h then return end
				conn = h.Jumping:Connect(function(active)
					if not active then return end
					local r = c:FindFirstChild("HumanoidRootPart")
					if r then r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, f.Config.power, r.AssemblyLinearVelocity.Z) end
				end)
				f.maid:Give(conn)
			end)
		end,
	})
	reg({
		id = "infjump", name = "无限跳", category = "移动功能", quick = true,
		enable = function(f)
			f.maid:Give(UIS.JumpRequest:Connect(function()
				local h = humOf()
				if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
			end))
		end,
	})
	reg({
		id = "noclip", name = "穿墙", category = "移动功能", quick = true,
		enable = function(f)
			local parts, changed = {}, {}
			local function collect(c)
				parts = {}
				for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then parts[#parts + 1] = d end end
			end
			onChar(f, function(c)
				collect(c)
				f.maid:Give(c.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then parts[#parts + 1] = d end end))
			end)
			f.maid:Give(RunService.Stepped:Connect(function()
				for i = #parts, 1, -1 do
					local p = parts[i]
					if p.Parent then
						if p.CanCollide then changed[p] = true p.CanCollide = false end
					else
						table.remove(parts, i)
					end
				end
			end))
			f._changed = changed
		end,
		disable = function(f)
			for p in pairs(f._changed or {}) do pcall(function() p.CanCollide = true end) end
			f._changed = nil
		end,
	})
	reg({
		id = "fly", name = "飞行", category = "移动功能", quick = true,
		config = { speed = 60 },
		settings = { { type = "slider", key = "speed", text = "飞行速度", min = 10, max = 200, step = 5 } },
		enable = function(f)
			f.maid:Give(RunService.Heartbeat:Connect(function()
				local r, h, cam = rootOf(), humOf(), WS.CurrentCamera
				if not r or not h or not cam or h.Health <= 0 then return end
				h.PlatformStand = true
				local dir = h.MoveDirection
				if dir.Magnitude > 0 then
					-- 摇杆前后按相机俯仰方向移动
					local look = cam.CFrame.LookVector
					local flat = Vector3.new(look.X, 0, look.Z)
					if flat.Magnitude > 0.01 then
						dir = dir + Vector3.new(0, look.Y * math.max(dir:Dot(flat.Unit), 0), 0)
					end
				end
				if h.Jump or UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
				r.AssemblyLinearVelocity = dir.Magnitude > 0 and dir.Unit * f.Config.speed or Vector3.zero
			end))
		end,
		disable = function()
			local h, r = humOf(), rootOf()
			if h then h.PlatformStand = false end
			if r then r.AssemblyLinearVelocity = Vector3.zero end
		end,
	})
	-- 巫墙跳：贴墙时按跳跃弹开
	reg({
		id = "wallhop", name = "巫墙跳", category = "移动功能",
		config = { flick = 0.45, angle = 50, auto = false, downforce = false, dfmult = 0.45 },
		settings = {
			{ type = "slider", key = "flick", text = "弹跳速度", min = 0.1, max = 0.8, step = 0.05 },
			{ type = "slider", key = "angle", text = "弹跳角度", min = 0, max = 180, step = 5, suffix = "°" },
			{ type = "toggle", key = "auto", text = "贴墙自动跳" },
			{ type = "toggle", key = "downforce", text = "下压力" },
			{ type = "slider", key = "dfmult", text = "下压力倍数", min = 0, max = 1, step = 0.05 },
		},
		enable = function(f)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			local can = true
			local function wall()
				local c, r = charOf(), rootOf()
				if not c or not r then return nil end
				rp.FilterDescendantsInstances = { c }
				local best, bd = nil, 3.5
				for i = 0, 7 do
					local dir = (r.CFrame * CFrame.Angles(0, math.rad(i * 45), 0)).LookVector
					local hit = WS:Raycast(r.Position, dir * 2.5, rp)
					if hit and hit.Instance and hit.Distance < bd then
						local m = hit.Instance:FindFirstAncestorOfClass("Model")
						if not (m and m:FindFirstChildOfClass("Humanoid")) then bd, best = hit.Distance, hit end
					end
				end
				return best
			end
			local function hop(hit)
				if not can or not hit then return end
				local h, r, cam = humOf(), rootOf(), WS.CurrentCamera
				if not h or not r or not cam or h:GetState() == Enum.HumanoidStateType.Dead then return end
				can = false
				local n = hit.Normal
				local away = Vector3.new(n.X, 0, n.Z)
				away = away.Magnitude > 0.1 and away.Unit or (-r.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
				local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or away
				local maxA = math.rad(f.Config.angle)
				local ang = math.acos(clamp(away:Dot(look), -1, 1))
				local sign = -math.sign(away:Cross(look).Y)
				local infl = sign ~= 0 and math.min(ang, maxA) or 0
				local target = CFrame.Angles(0, infl * sign, 0) * away
				r.CFrame = CFrame.lookAt(r.Position, r.Position + target)
				task.delay(f.Config.flick * 0.05, function()
					if not f.Enabled then can = true return end
					local hh, rr = humOf(), rootOf()
					if hh and hh:GetState() ~= Enum.HumanoidStateType.Dead then
						hh:ChangeState(Enum.HumanoidStateType.Jumping)
						if f.Config.downforce and rr then
							task.defer(function()
								local v = rr.AssemblyLinearVelocity
								if v.Y > 0 then rr.AssemblyLinearVelocity = Vector3.new(v.X, v.Y * f.Config.dfmult, v.Z) end
							end)
						end
					end
				end)
				task.delay(0.15, function() can = true end)
			end
			f.maid:Give(UIS.JumpRequest:Connect(function() hop(wall()) end))
			local acc = 0
			f.maid:Give(RunService.Heartbeat:Connect(function(dt)
				if not f.Config.auto then return end
				acc += dt
				if acc < 0.05 then return end
				acc = 0
				hop(wall())
			end))
		end,
	})
end

-- ---------- 视觉 ----------
do
	local function lightBackup(f, keys)
		f._bak = {}
		for _, k in ipairs(keys) do f._bak[k] = Lighting[k] end
	end
	local function lightRestore(f)
		for k, v in pairs(f._bak or {}) do pcall(function() Lighting[k] = v end) end
		f._bak = nil
	end
	reg({
		id = "fullbright", name = "全亮", category = "视觉", quick = true,
		enable = function(f)
			local keys = { "Brightness", "ClockTime", "FogEnd", "GlobalShadows", "OutdoorAmbient" }
			lightBackup(f, keys)
			local function apply()
				Lighting.Brightness = 2 Lighting.ClockTime = 14 Lighting.FogEnd = 100000
				Lighting.GlobalShadows = false Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
			end
			apply()
			f.maid:Give(Lighting.Changed:Connect(function(p)
				if p == "Brightness" or p == "ClockTime" or p == "GlobalShadows" then apply() end
			end))
		end,
		disable = lightRestore,
	})
	reg({
		id = "nofog", name = "无雾", category = "视觉",
		enable = function(f) lightBackup(f, { "FogEnd" }) Lighting.FogEnd = 1000000 end,
		disable = lightRestore,
	})
	reg({
		id = "nightvision", name = "夜视", category = "视觉",
		enable = function(f) lightBackup(f, { "Ambient" }) Lighting.Ambient = Color3.new(1, 1, 1) end,
		disable = lightRestore,
	})
	reg({
		id = "cleareffects", quiet = true, name = "清除画面特效", category = "视觉", kind = "action", actionText = "清除",
		enable = function()
			local n = 0
			for _, e in ipairs(Lighting:GetChildren()) do
				if e.Name ~= "WuUIBlur" and (e:IsA("BlurEffect") or e:IsA("BloomEffect") or e:IsA("ColorCorrectionEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect")) then
					e:Destroy()
					n += 1
				end
			end
			Notify.push("清除画面特效", "已清除 " .. n .. " 个", "info", { silent = true })
		end,
	})
	reg({
		id = "fpscap", name = "FPS 上限", category = "视觉",
		config = { cap = 60 },
		settings = { { type = "slider", key = "cap", text = "上限", min = 30, max = 240, step = 5 } },
		init = function() if type(setfpscap) ~= "function" then error("执行器不支持 setfpscap") end end,
		enable = function(f) setfpscap(f.Config.cap) end,
		disable = function() if type(setfpscap) == "function" then setfpscap(60) end end,
		onConfig = function(f) setfpscap(f.Config.cap) end,
	})
	reg({
		id = "fpsboost", name = "帧率优化", category = "视觉", quick = true,
		enable = function(f)
			FPS.on({ onDone = function(c) Notify.push("帧率优化", string.format("已处理：贴图 %d 特效 %d 材质 %d", c.tex, c.fx, c.part), "info", { silent = false }) end })
		end,
		disable = function() Notify.push("帧率优化", FPS.off(), "info", { silent = true }) end,
	})
	-- 屏幕小标签（帧率/时间）
	local function hud(f, w, x)
		local lbl = new("TextLabel", {
			Name = "WuHUD_" .. f.id, BorderSizePixel = 0, Size = UDim2.fromOffset(w, 22), Position = UDim2.new(1, x, 0, 8), AnchorPoint = Vector2.new(1, 0),
			Font = Config.FontBold, TextSize = Config.UI.text, ZIndex = 500, Text = "", BackgroundColor3 = Color3.fromRGB(20, 22, 28),
			BackgroundTransparency = 0.3, TextColor3 = Color3.fromRGB(238, 240, 246),
		}, UI.ensureRoot())
		corner(lbl, 3)
		if Main.ios then
			lbl.BackgroundTransparency, lbl.TextTransparency = 1, 1
			UI.ease(lbl, { BackgroundTransparency = 0.3, TextTransparency = 0 }, 0.3)
		end
		f.maid:Give(lbl)
		return lbl
	end
	reg({
		id = "fpshud", name = "帧率与 Ping 显示", category = "视觉",
		enable = function(f)
			local lbl = hud(f, 150, -8)
			f.maid:Give(Perf.subscribe(function()
				lbl.Text = string.format("FPS %.0f%s", Perf.fps, Perf.ping and string.format("  Ping %.0fms", Perf.ping) or "")
			end))
		end,
	})
	reg({
		id = "clock", name = "显示时间", category = "视觉",
		enable = function(f)
			local lbl = hud(f, 90, -168)
			f.maid:Give(task.spawn(function()
				while lbl.Parent do
					lbl.Text = os.date("%H:%M:%S")
					task.wait(1)
				end
			end))
		end,
	})
end

-- ---------- 自动化 / 实用工具 ----------
do
	reg({
		id = "antiafk", name = "反挂机", category = "自动化", quick = true,
		enable = function(f)
			local VU = game:GetService("VirtualUser")
			f.maid:Give(me.Idled:Connect(function()
				pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end)
			end))
		end,
	})
	reg({
		id = "autointeract", name = "自动互动", category = "自动化",
		config = { range = 40 },
		settings = { { type = "slider", key = "range", text = "范围", min = 5, max = 300, step = 5, suffix = " 格" } },
		init = function() if type(fireproximityprompt) ~= "function" then error("执行器不支持 fireproximityprompt") end end,
		enable = function(f)
			local set = {}
			for _, d in ipairs(WS:GetDescendants()) do if d:IsA("ProximityPrompt") then set[d] = true end end
			f.maid:Give(WS.DescendantAdded:Connect(function(d) if d:IsA("ProximityPrompt") then set[d] = true end end))
			f.maid:Give(task.spawn(function()
				while f.Enabled or f.busy do
					local r = rootOf()
					if r then
						for p in pairs(set) do
							if not p.Parent then
								set[p] = nil
							elseif p.Enabled then
								local par = p.Parent
								local pos = par:IsA("BasePart") and par.Position or (par:IsA("Attachment") and par.WorldPosition)
								if pos and (pos - r.Position).Magnitude <= f.Config.range then pcall(fireproximityprompt, p) end
							end
						end
					end
					task.wait(0.25)
				end
			end))
		end,
	})
	reg({
		id = "fastinteract", name = "快速互动", category = "自动化",
		enable = function(f)
			local PPS = game:GetService("ProximityPromptService")
			f.maid:Give(PPS.PromptButtonHoldBegan:Connect(function(p) p.HoldDuration = 0 end))
		end,
	})
	reg({
		id = "clicktp", name = "点击传送工具", category = "实用工具",
		enable = function(f)
			local mouse = me:GetMouse()
			local function give()
				local bp = me:FindFirstChildOfClass("Backpack")
				if not bp or bp:FindFirstChild("[巫] 传送工具") then return end
				local tool = new("Tool", { Name = "[巫] 传送工具", RequiresHandle = false, CanBeDropped = false })
				tool.Activated:Connect(function()
					local r = rootOf()
					if r then r.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)) end
				end)
				tool.Parent = bp
				f.maid:Give(tool)
			end
			give()
			f.maid:Give(me.CharacterAdded:Connect(function() task.wait(0.5) give() end))
		end,
	})
	reg({
		id = "joinleave", name = "玩家进出提示", category = "实用工具",
		enable = function(f)
			f.maid:Give(Players.PlayerAdded:Connect(function(p) Notify.push("玩家进入", p.DisplayName .. "（@" .. p.Name .. "）", "info") end))
			f.maid:Give(Players.PlayerRemoving:Connect(function(p) Notify.push("玩家离开", p.DisplayName .. "（@" .. p.Name .. "）", "info") end))
		end,
	})
	reg({
		id = "chat", name = "发送聊天", category = "实用工具", kind = "action", actionText = "发送",
		config = { text = "你好", count = 1 },
		settings = {
			{ type = "input", key = "text", text = "内容", placeholder = "输入内容" },
			{ type = "input", key = "count", text = "次数 1~20", placeholder = "1" },
		},
		enable = function(f)
			local msg = tostring(f.Config.text or "")
			if msg == "" then error("内容为空") end
			local n = clamp(math.floor(tonumber(f.Config.count) or 1), 1, 20)
			local function say()
				local ev = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
				local se = ev and ev:FindFirstChild("SayMessageRequest")
				if se then se:FireServer(msg, "All") return true end
				local tc = game:GetService("TextChatService")
				local ch = tc:FindFirstChild("TextChannels") and tc.TextChannels:FindFirstChild("RBXGeneral")
				if not ch then error("聊天频道不可用") end
				ch:SendAsync(msg)
				return true
			end
			say()
			if n > 1 then
				task.spawn(function()
					for _ = 2, n do
						task.wait(1)
						if not pcall(say) then break end
					end
				end)
			end
		end,
	})
	-- 自动离开
	local watch = { names = {} }
	local function loadWatch()
		watch.names = {}
		local raw = readf(Config.Files.Watch)
		if not raw then return end
		for line in string.gmatch(raw, "[^\r\n]+") do
			local l = string.lower(trim(line))
			if l ~= "" and not table.find(watch.names, l) then watch.names[#watch.names + 1] = l end
		end
	end
	local function saveWatch() return writef(Config.Files.Watch, table.concat(watch.names, "\n")) end
	local function leave(why)
		Notify.push("自动离开", why, "warn")
		task.delay(0.3, function() pcall(function() game:Shutdown() end) end)
	end
	loadWatch()
	reg({
		id = "watchplayers", name = "指定玩家进入时离开", category = "自动化",
		config = { name = "" },
		settings = {
			{ type = "input", key = "name", text = "添加玩家名", placeholder = "输入后回车保存" },
			{ type = "button", text = "查看名单", onClick = function()
				Notify.push("监控名单", #watch.names > 0 and table.concat(watch.names, "、") or "名单为空", "info")
			end },
			{ type = "button", text = "清空名单", onClick = function() watch.names = {} saveWatch() Notify.push("监控名单", "已清空", "info") end },
		},
		onSet = function(f, k, v)
			if k ~= "name" then return false end
			local l = string.lower(trim(v))
			if l == "" then return true end
			if table.find(watch.names, l) then Notify.push("监控名单", "已在名单中", "warn") return true end
			watch.names[#watch.names + 1] = l
			local ok = saveWatch()
			Notify.push("监控名单", "已添加 " .. l .. "（共 " .. #watch.names .. " 人）" .. (ok and "" or "，但保存失败"), ok and "success" or "warn")
			return true
		end,
		enable = function(f)
			if #watch.names == 0 then error("名单为空，请先在设置里添加玩家名") end
			local function chk(p)
				if p ~= me and table.find(watch.names, string.lower(p.Name)) then leave(p.Name .. " 在服务器中，正在离开") end
			end
			for _, p in ipairs(Players:GetPlayers()) do chk(p) end
			f.maid:Give(Players.PlayerAdded:Connect(chk))
		end,
	})
	reg({
		id = "countleave", name = "人数达标时离开", category = "自动化",
		config = { limit = 10 },
		settings = { { type = "slider", key = "limit", text = "人数上限", min = 1, max = 50, step = 1 } },
		enable = function(f)
			local function chk()
				local n = #Players:GetPlayers()
				if n >= f.Config.limit then leave("当前人数 " .. n .. " ≥ " .. f.Config.limit .. "，正在离开") end
			end
			chk()
			f.maid:Give(Players.PlayerAdded:Connect(function() task.wait(0.15) chk() end))
		end,
	})
end

-- ---------- 服务器 ----------
do
	local function copy(label, text)
		local ok = copyText(text)
		Notify.push(label, ok and ("已复制：" .. text) or ("执行器不支持剪贴板：" .. text), ok and "success" or "warn", { silent = false })
	end
	reg({
		id = "srvinfo", quiet = true, name = "服务器信息", category = "服务器", kind = "action", actionText = "查看",
		enable = function()
			local ex = "未知"
			pcall(function() ex = identifyexecutor() or "未知" end)
			Notify.push("服务器信息", string.format("用户名 %s ｜ 注入器 %s ｜ GameId %s ｜ PlaceId %s ｜ 人数 %d", me.Name, tostring(ex), tostring(game.GameId), tostring(game.PlaceId), #Players:GetPlayers()), "info")
		end,
	})
	reg({ id = "copyjob", quiet = true, name = "复制 JobId", category = "服务器", kind = "action", actionText = "复制", enable = function() copy("JobId", tostring(game.JobId)) end })
	reg({ id = "copyplace", quiet = true, name = "复制 PlaceId", category = "服务器", kind = "action", actionText = "复制", enable = function() copy("PlaceId", tostring(game.PlaceId)) end })
	reg({
		id = "rejoin", quiet = true, name = "重新加入服务器", category = "服务器", kind = "action", actionText = "加入",
		enable = function()
			UI.Confirm("重新加入", "将重新加入当前服务器。", function()
				local ok, err = pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, me) end)
				if not ok then Notify.push("重新加入", tostring(err), "error") end
			end)
		end,
	})
	reg({
		id = "leave", quiet = true, name = "离开服务器", category = "服务器", kind = "action", actionText = "离开",
		enable = function()
			UI.Confirm("离开服务器", "将直接关闭游戏。", function() pcall(function() game:Shutdown() end) end, { danger = true, yes = "离开" })
		end,
	})
	reg({
		id = "tpplace", name = "传送到 PlaceId", category = "服务器", kind = "action", actionText = "传送",
		config = { placeId = "" },
		settings = { { type = "input", key = "placeId", text = "PlaceId", placeholder = "数字" } },
		enable = function(f)
			local id = tonumber((tostring(f.Config.placeId):gsub("%s+", "")))
			if not id or id <= 0 then error("请先填写有效的 PlaceId") end
			game:GetService("TeleportService"):Teleport(id, me)
		end,
	})
end

-- ---------- 移植：战斗 / ESP 引擎 / 玩家工具 / 外部脚本 ----------
do
	-- 静默自瞄 + ESP 引擎
	pcall(function()
		getgenv().WuSilentAimEngineLoaded = false
		do
		    local ok, err = pcall(function()
		--[[
		    🎯 UNIVERSAL PRO SCRIPT v4.3 (DISTANCE LIMIT + FRIEND CHECK + ADONIS BYPASS)
		    Versão: 4.3
		    Base: v3.5 (Silent Aim + ESP Pro + Bullet Teleport)
		    Features: Silent Aim, ESP Pro, Bullet Teleport, Friend Check, Adonis Bypass, Distance Limit
		    Compatibilidade: PC & Mobile
		]]
		
		--// ==================================================
		--// 1. CONFIGURAÇÕES GLOBAIS (SILENT AIM & ESP)
		--// ==================================================
		
		-- [SILENT AIM CONFIGS]
		_G.SilentAim = false
		_G.FOV = 150
		_G.VisibleCheck = true
		_G.TeamCheck = true
		_G.TeamCheckForNPCs = false
		_G.DeadCheck = true            -- ✅ NOVO: Verificação de mortos
		_G.Prediction = 0.165
		_G.UpdateRate = 0.01
		_G.TargetMode = "NPCs"
		_G.AimPart = "Head"
		_G.ShowTarget = true
		_G.HitChance = 100
		_G.BulletTP = false
		_G.ShowTargetName = true
		_G.ShowTargetType = true
		_G.ShowTargetHP = true
		_G.ShowTargetDistance = true
		_G.ShowHitChance = true
		_G.HighlightTarget = false
		_G.HighlightNPCColor = Color3.fromRGB(255, 50, 50)
		_G.HighlightPlayerColor = Color3.fromRGB(50, 150, 255)
		_G.DebugNPCs = false
		_G.AggressiveNPCDetection = false
		_G.TargetPriority = "Distance"
		_G.StickyAim = true
		_G.FOVColor = Color3.fromRGB(0, 255, 0)
		
		-- ═══════════════════════════════════════════════════════════════
		-- 🔥 NOVAS CONFIGURAÇÕES v4.3: FRIEND CHECK, ADONIS E DISTÂNCIA
		-- ═══════════════════════════════════════════════════════════════
		_G.FriendCheck = true           -- ✅ Ignorar amigos no Silent Aim
		_G.AdonisBypass = true          -- ✅ Bypass para Adonis Anti-Cheat
		_G.EnableDistanceLimit = true   -- ✅ Ativar limite de distância
		_G.MaxAimDistance = 500         -- ✅ Distância máxima para mirar (em studs)
		
		-- [ESP CONFIGS]
		getgenv().ESP_Config = {
		    Enabled = false,
		    ShowPlayers = true,
		    ShowNPCs = true,
		    TeamCheck = true,
		    DeadCheck = true,           -- ✅ NOVO: Dead Check no ESP
		    MaxDistance = 2500,
		    NameTextSize = 16,
		    DistanceTextSize = 14,
		    InventoryTextSize = 13,
		    HPBarWidth = 60,
		    HPBarHeight = 6,
		    ShowBox = true,
		    ShowLine = true,
		    ShowStick = true,
		    ShowName = true,
		    ShowDistance = true,
		    ShowHPBar = true,
		    ShowEquippedItem = true,
		    ShowInventory = false,
		    UseTeamColor = true,
		    EnemyColor = Color3.fromRGB(255, 80, 80),
		    AllyColor  = Color3.fromRGB(80, 255, 80),
		    LineColor  = Color3.fromRGB(255, 255, 0),
		    StickColor = Color3.fromRGB(255, 255, 255)
		}
		
		--// ==================================================
		--// 1.5 ANTI-KICK OTIMIZADO (SEM TRAVAMENTO) - MELHORADO
		--// ==================================================
		
		local AntiKickEnabled = true
		
		task.spawn(function()
		    if not AntiKickEnabled then return end
		    
		    local function softAntiKick()
		        pcall(function()
		            local players = game:GetService("Players")
		            local lp = players.LocalPlayer
		            
		            if lp then
		                pcall(function()
		                    local oldKick = lp.Kick
		                    if oldKick then
		                        lp.Kick = function() return nil end
		                    end
		                end)
		            end
		        end)
		    end
		    
		    softAntiKick()
		    
		    while AntiKickEnabled and task.wait(30) do
		        softAntiKick()
		    end
		end)
		
		--// ==================================================
		--// 1.6 BYPASS PARA ADONIS ANTI-CHEAT (NOVO)
		--// ==================================================
		
		local function BypassAdonis()
		    if not _G.AdonisBypass then return end
		    
		    -- Detectar Adonis
		    local AdonisDetected = false
		    for _, obj in pairs(game:GetDescendants()) do
		        if obj.Name == "Adonis" or obj.Name == "AntiCheat" then
		            AdonisDetected = true
		            break
		        end
		    end
		    
		    if not AdonisDetected then
		        -- Verificar por RemoteEvents comuns do Adonis
		        local remotes = {
		            "Adonis_Remote",
		            "Adonis_AntiCheat",
		            "Adonis_Check",
		            "Adonis_Validate",
		            "Adonis_Log",
		            "Adonis_Event"
		        }
		        
		        for _, remoteName in pairs(remotes) do
		            local remote = game:GetService("ReplicatedStorage"):FindFirstChild(remoteName)
		            if remote then
		                AdonisDetected = true
		                break
		            end
		        end
		    end
		    
		    if AdonisDetected then
		        print("[Universal Pro] Adonis Anti-Cheat detectado! Aplicando bypass...")
		        
		        -- 1. Remover/ignorar detecção de ferramentas
		        local function HijackToolCheck(original)
		            return function(self, ...)
		                if string.find(tostring(self), "Tool") or string.find(tostring(self), "Weapon") then
		                    return true
		                end
		                return original(self, ...)
		            end
		        end
		        
		        -- 2. Bypass para check de velocidade
		        local function HijackVelocityCheck(original)
		            return function(self, ...)
		                local args = {...}
		                if args[1] and typeof(args[1]) == "Vector3" then
		                    if args[1].Magnitude > 50 then
		                        args[1] = args[1].Unit * 50
		                    end
		                end
		                return original(self, unpack(args))
		            end
		        end
		        
		        -- 3. Hook nos RemoteEvents do Adonis
		        for _, remoteName in pairs(remotes) do
		            local remote = game:GetService("ReplicatedStorage"):FindFirstChild(remoteName)
		            if remote and remote:IsA("RemoteEvent") then
		                remote.OnServerEvent:Connect(function(player, ...)
		                    return
		                end)
		            end
		        end
		        
		        -- 4. Bypass para verificações de movimento
		        local mt = getrawmetatable(game)
		        local oldNamecall = mt.__namecall
		        setreadonly(mt, false)
		        mt.__namecall = newcclosure(function(self, ...)
		            local method = getnamecallmethod()
		            if method == "FireServer" or method == "InvokeServer" then
		                local selfName = string.lower(tostring(self))
		                if string.find(selfName, "adonis") or string.find(selfName, "anticheat") then
		                    return nil
		                end
		            end
		            return oldNamecall(self, ...)
		        end)
		        setreadonly(mt, true)
		        
		        -- 5. Limpar detecções automáticas
		        task.spawn(function()
		            while task.wait(0.5) do
		                pcall(function()
		                    if getgenv and getgenv().Adonis then
		                        getgenv().Adonis.Detected = false
		                    end
		                    
		                    local logService = game:GetService("LogService")
		                    local logs = logService:GetLogHistory()
		                    for _, log in pairs(logs) do
		                        if string.find(log.message, "Universal Pro") or string.find(log.message, "Silent Aim") then
		                            log.message = ""
		                        end
		                    end
		                end)
		            end
		        end)
		        
		        print("[Universal Pro] ✅ Bypass do Adonis aplicado com sucesso!")
		    end
		end
		
		-- Executar bypass
		task.spawn(function()
		    task.wait(2)
		    BypassAdonis()
		end)
		
		--// ==================================================
		--// 2. SERVIÇOS E VARIÁVEIS UNIFICADOS
		--// ==================================================
		local Players = game:GetService("Players")
		local RunService = game:GetService("RunService")
		local UserInputService = game:GetService("UserInputService")
		local TweenService = game:GetService("TweenService")
		local HttpService = game:GetService("HttpService")
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local CollectionService = game:GetService("CollectionService")
		local Camera = workspace.CurrentCamera
		local LocalPlayer = Players.LocalPlayer
		local Mouse = LocalPlayer:GetMouse()
		
		--// VARIÁVEIS DO SILENT AIM
		local Circle = Drawing.new("Circle")
		Circle.Color = _G.FOVColor
		Circle.Thickness = 2
		Circle.Visible = false
		Circle.Radius = _G.FOV
		Circle.Transparency = 0.7
		Circle.Filled = false
		
		local TargetInfo = Drawing.new("Text")
		TargetInfo.Visible = false
		TargetInfo.Color = Color3.fromRGB(255, 255, 255)
		TargetInfo.Size = 18
		TargetInfo.Font = 2
		TargetInfo.Outline = true
		TargetInfo.OutlineColor = Color3.fromRGB(0, 0, 0)
		TargetInfo.Text = ""
		
		local TargetHighlight = nil
		local HighlightConnection = nil
		
		local CurrentTarget = nil
		local TargetPart = nil
		local TargetInRange = false
		local NPCCache = {}
		local PlayerCache = {}
		local LastCacheUpdate = 0
		local CacheUpdateInterval = 2
		
		local oldNamecall = nil
		local oldIndex = nil
		
		--// VARIÁVEIS DO ESP
		local ESP_Objects = {}
		
		--// ==================================================
		--// 3. FUNÇÕES DO SILENT AIM
		--// ==================================================
		
		-- ✅ NOVA FUNÇÃO: Verificação de mortos (Dead Check)
		local function IsDead(character)
		    if not character then return true end
		    local humanoid = character:FindFirstChildOfClass("Humanoid")
		    if not humanoid then return true end
		    
		    if humanoid.Health <= 0 then return true end
		    if humanoid:GetState() == Enum.HumanoidStateType.Dead then return true end
		    
		    local bodyEffects = character:FindFirstChild("BodyEffects")
		    if bodyEffects and bodyEffects:FindFirstChild("K.O") and bodyEffects["K.O"].Value == true then return true end
		    
		    local ko = character:FindFirstChild("K.O") or character:FindFirstChild("KO")
		    if ko and (ko:IsA("BoolValue") or ko:IsA("IntValue")) and (ko.Value == true or ko.Value > 0) then return true end
		    
		    return false
		end
		
		-- ✅ NOVA FUNÇÃO: Verificar amigos (Friend Check)
		local function IsFriend(player)
		    if not player then return false end
		    if not LocalPlayer or not LocalPlayer:IsA("Player") then return false end
		    
		    -- Verifica usando a API de amigos do Roblox
		    local success, isFriend = pcall(function()
		        return LocalPlayer:IsFriendsWith(player.UserId)
		    end)
		    
		    if success and isFriend then
		        return true
		    end
		    
		    -- Verifica usando o sistema de amigos alternativo
		    local success2, isFriend2 = pcall(function()
		        return LocalPlayer.FriendSystem:IsFriend(player)
		    end)
		    
		    if success2 and isFriend2 then
		        return true
		    end
		    
		    return false
		end
		
		local function CreateHighlight(target)
		    if not target or not target:IsA("Model") then return nil end
		    if TargetHighlight then TargetHighlight:Destroy(); TargetHighlight = nil end
		    if HighlightConnection then HighlightConnection:Disconnect(); HighlightConnection = nil end
		    
		    local highlight = Instance.new("Highlight")
		    highlight.Name = "SilentAimHighlight"
		    highlight.Adornee = target
		    highlight.FillColor = Color3.fromRGB(255, 50, 50)
		    highlight.FillTransparency = 0.7
		    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
		    highlight.OutlineTransparency = 0
		    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		    highlight.Parent = game:GetService("CoreGui")
		    
		    HighlightConnection = target.Destroying:Connect(function()
		        if highlight then highlight:Destroy(); TargetHighlight = nil end
		    end)
		    return highlight
		end
		
		local function UpdateHighlight()
		    if not _G.HighlightTarget then
		        if TargetHighlight then TargetHighlight:Destroy(); TargetHighlight = nil end
		        if HighlightConnection then HighlightConnection:Disconnect(); HighlightConnection = nil end
		        return
		    end
		    
		    if CurrentTarget then
		        if not TargetHighlight or TargetHighlight.Adornee ~= CurrentTarget then TargetHighlight = CreateHighlight(CurrentTarget) end
		        if TargetHighlight then
		            local isPlayer = false
		            for _, data in pairs(PlayerCache) do
		                if data.Model == CurrentTarget then isPlayer = true; break end
		            end
		            
		            if isPlayer then TargetHighlight.FillColor = _G.HighlightPlayerColor
		            else TargetHighlight.FillColor = _G.HighlightNPCColor end
		            
		            if _G.HitChance >= 80 then
		                local pulse = math.sin(tick() * 3) * 0.2 + 0.8
		                TargetHighlight.FillTransparency = 0.7 + (0.2 * (1 - pulse))
		            else
		                TargetHighlight.FillTransparency = 0.7
		            end
		        end
		    else
		        if TargetHighlight then TargetHighlight:Destroy(); TargetHighlight = nil end
		        if HighlightConnection then HighlightConnection:Disconnect(); HighlightConnection = nil end
		    end
		end
		
		local function CleanupUIOnly()
		    if Circle then Circle.Visible = false end
		    if TargetInfo then TargetInfo.Visible = false; TargetInfo.Text = "" end
		    if TargetHighlight then TargetHighlight:Destroy(); TargetHighlight = nil end
		    if HighlightConnection then HighlightConnection:Disconnect(); HighlightConnection = nil end
		    CurrentTarget = nil; TargetPart = nil; TargetInRange = false; NPCCache = {}; PlayerCache = {}
		end
		
		local NPCTags = {
		    "NPC", "Npc", "npc", "Enemy", "enemy", "Enemies", "enemies",
		    "Hostile", "hostile", "Bad", "bad", "BadGuy", "badguy", "Foe", "foe", "Opponent", "opponent",
		    "Bot", "bot", "Bots", "bots", "Mob", "mob", "Mobs", "mobs", "Monster", "monster", "Monsters", "monsters",
		    "Zombie", "zombie", "Zombies", "zombies", "Creature", "creature", "Animal", "animal", "Beast", "beast",
		    "Villain", "villain", "Villian", "villian", "Boss", "boss", "MiniBoss", "miniboss",
		    "Guard", "guard", "Guardian", "guardian", "Soldier", "soldier", "Warrior", "warrior", "Fighter", "fighter",
		    "Target", "target", "Dummy", "dummy", "Dummies", "dummies", "Practice", "practice", "Training", "training",
		    "Skeleton", "skeleton", "Orc", "orc", "Goblin", "goblin", "Troll", "troll", "Ogre", "ogre",
		    "Demon", "demon", "Devil", "devil", "Ghost", "ghost", "Spirit", "spirit", "Vampire", "vampire", "Werewolf", "werewolf",
		    "Dragon", "dragon", "Wyvern", "wyvern", "Gang", "gang", "Thug", "thug", "Bandit", "bandit", "Raider", "raider",
		    "Pirate", "pirate", "Corsair", "corsair", "Agent", "agent", "Assassin", "assassin",
		    "Mercenary", "mercenary", "Hunter", "hunter", "Robot", "robot", "Drone", "drone",
		    "Android", "android", "Cyborg", "cyborg", "Automaton", "automaton", "Servant", "servant", "Minion", "minion",
		    "Slave", "slave", "Pawn", "pawn", "AI", "ai", "A.I.", "Char", "char", "Character", "character",
		    "Model", "model", "Event", "event", "Special", "special", "Holiday", "holiday", "Seasonal", "seasonal"
		}
		
		local function DebugNPCDetection(character, reason)
		    if not _G.DebugNPCs then return end
		    print("[NPC DEBUG] Detectado:", character.Name, "| Razão:", reason)
		end
		
		local function IsPlayer(character)
		    if not character or not character:IsA("Model") then return false end
		    if character == LocalPlayer.Character then return true end
		    local player = Players:GetPlayerFromCharacter(character)
		    return player ~= nil
		end
		
		local function IsNPC(character)
		    if not character or not character:IsA("Model") then return false end
		    if IsPlayer(character) then return false end
		    
		    local humanoid = character:FindFirstChildOfClass("Humanoid")
		    local head = character:FindFirstChild("Head")
		    local hrp = character:FindFirstChild("HumanoidRootPart")
		    
		    if not humanoid or not head or not hrp then return false end
		    
		    if _G.AggressiveNPCDetection then
		        DebugNPCDetection(character, "Modo Agressivo - Estrutura de Humanoid")
		        return true
		    end
		    
		    local charName = character.Name:lower()
		    
		    for _, tag in pairs(NPCTags) do
		        if charName:find(tag:lower(), 1, true) then DebugNPCDetection(character, "Tag no nome: " .. tag); return true end
		    end
		    
		    local npcFolders = {"NPCs", "Enemies", "Bots", "Mobs", "Targets", "Enemy", "Hostile", "Monsters", "Zombies", "Creatures", "Characters", "Spawns", "EnemySpawns", "NPCSpawns", "Bosses", "Minions"}
		    for _, folderName in pairs(npcFolders) do
		        local folder = workspace:FindFirstChild(folderName)
		        if folder and character:IsDescendantOf(folder) then DebugNPCDetection(character, "Na pasta: " .. folderName); return true end
		    end
		    
		    local possibleNPCIndicators = {"NPC", "IsNPC", "IsEnemy", "Hostile", "Enemy", "IsBot", "IsMob", "IsMonster", "Team", "Faction"}
		    for _, indicator in pairs(possibleNPCIndicators) do
		        local value = character:FindFirstChild(indicator)
		        if value then
		            if value:IsA("BoolValue") and (indicator == "NPC" or indicator == "IsNPC" or indicator == "IsEnemy" or indicator == "Hostile") and value.Value == true then
		                DebugNPCDetection(character, "BoolValue: " .. indicator .. " = true"); return true
		            elseif value:IsA("StringValue") then
		                local valLower = value.Value:lower()
		                if valLower == "enemy" or valLower == "hostile" or valLower == "npc" or valLower == "bot" or valLower == "monster" or valLower == "mob" then
		                    DebugNPCDetection(character, "StringValue: " .. indicator .. " = " .. value.Value); return true
		                end
		            elseif value:IsA("IntValue") and indicator == "Team" then
		                DebugNPCDetection(character, "Team Value: " .. value.Value); return true
		            end
		        end
		    end
		    
		    local hasAIBehavior = false
		    for _, child in pairs(character:GetChildren()) do
		        local childName = child.Name:lower()
		        if child:IsA("Script") or child:IsA("LocalScript") then
		            if childName:find("ai") or childName:find("behavior") or childName:find("path") or childName:find("attack") or childName:find("patrol") or childName:find("combat") then
		                hasAIBehavior = true; break
		            end
		        end
		    end
		    
		    local tags = CollectionService:GetTags(character)
		    for _, tag in pairs(tags) do
		        local tagLower = tag:lower()
		        for _, npcTag in pairs(NPCTags) do
		            if tagLower:find(npcTag:lower(), 1, true) then DebugNPCDetection(character, "CollectionService Tag: " .. tag); return true end
		        end
		    end
		    
		    local npcAbilities = {"Attack", "Damage", "Aggro", "Patrol", "Spawn", "Respawn", "AI", "BehaviorTree"}
		    for _, ability in pairs(npcAbilities) do
		        if character:FindFirstChild(ability) or character:FindFirstChild(ability .. "Script") then hasAIBehavior = true; break end
		    end
		    
		    if hasAIBehavior then DebugNPCDetection(character, "Comportamento de IA detectado"); return true end
		    
		    local namePatterns = {"^npc_", "^enemy_", "^bot_", "^mob_", "_npc$", "_enemy$", "_bot$"}
		    for _, pattern in pairs(namePatterns) do
		        if string.match(charName, pattern) then DebugNPCDetection(character, "Padrão no nome: " .. pattern); return true end
		    end
		    
		    DebugNPCDetection(character, "Estrutura de humanoid não-player (Genérico)")
		    return true
		end
		
		local function FindNPCsInWorkspaceRecursive(parent)
		    local foundNPCs = {}
		    for _, child in pairs(parent:GetChildren()) do
		        if child:IsA("Model") and IsNPC(child) then table.insert(foundNPCs, child) end
		        if not child:IsA("BasePart") and not child:IsA("Decal") and not child:IsA("Texture") then
		            local subNPCs = FindNPCsInWorkspaceRecursive(child)
		            for _, npc in pairs(subNPCs) do table.insert(foundNPCs, npc) end
		        end
		    end
		    return foundNPCs
		end
		
		-- ✅ MODIFICADO: Verificação de inimigo com Friend Check
		local function IsEnemyPlayer(player)
		    if not _G.TeamCheck then return true end
		    if not player or not LocalPlayer.Team or not player.Team then return true end
		    
		    -- ✅ Friend Check: Amigos não são considerados inimigos
		    if _G.FriendCheck and IsFriend(player) then
		        return false
		    end
		    
		    return LocalPlayer.Team ~= player.Team
		end
		
		local function IsEnemyNPC(npcModel)
		    if not _G.TeamCheckForNPCs then return true end
		    local npcTeamValue = npcModel:FindFirstChild("Team")
		    if npcTeamValue and npcTeamValue:IsA("StringValue") then
		        local npcTeam = npcTeamValue.Value
		        local localTeam = LocalPlayer.Team and LocalPlayer.Team.Name or ""
		        if npcTeam and localTeam and npcTeam ~= localTeam then return true end
		    end
		    local isEnemy = npcModel:FindFirstChild("IsEnemy")
		    if isEnemy and isEnemy:IsA("BoolValue") and isEnemy.Value == true then return true end
		    return true
		end
		
		local function GetTargetPart(character)
		    if _G.AimPart == "Head" then return character:FindFirstChild("Head")
		    elseif _G.AimPart == "Torso" then return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
		    elseif _G.AimPart == "Random" then
		        local parts = {character:FindFirstChild("Head"), character:FindFirstChild("UpperTorso"), character:FindFirstChild("Torso"), character:FindFirstChild("HumanoidRootPart")}
		        for _, part in pairs(parts) do if part then return part end end
		    elseif _G.AimPart == "Both" then
		        local head = character:FindFirstChild("Head")
		        local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
		        if head and torso then return tick() % 1 > 0.5 and head or torso elseif head then return head elseif torso then return torso end
		    end
		    return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
		end
		
		local function UpdateCaches()
		    local currentTime = tick()
		    if currentTime - LastCacheUpdate < CacheUpdateInterval then return end
		    LastCacheUpdate = currentTime
		    
		    local tempNPCCache = {}
		    local tempPlayerCache = {}
		    local allModels = {}
		    
		    local wsChildren = workspace:GetChildren()
		    for _, model in pairs(wsChildren) do
		        if model:IsA("Model") and model ~= LocalPlayer.Character then table.insert(allModels, model) end
		    end
		    
		    local npcFolders = {"NPCs", "Enemies", "Bots", "Mobs", "Targets", "Characters", "Spawns", "Monsters", "Zombies", "Enemy", "Hostile", "Bosses", "Minions", "Creatures"}
		    for _, folderName in pairs(npcFolders) do
		        local folder = workspace:FindFirstChild(folderName)
		        if folder then
		            local npcsInFolder = FindNPCsInWorkspaceRecursive(folder)
		            for _, npc in pairs(npcsInFolder) do table.insert(allModels, npc) end
		        end
		    end
		    
		    if _G.AggressiveNPCDetection then
		        local counter = 0
		        local descendants = workspace:GetDescendants()
		        for _, descendant in pairs(descendants) do
		            if descendant:IsA("Model") and descendant ~= LocalPlayer.Character then
		                table.insert(allModels, descendant)
		                counter = counter + 1
		                if counter % 150 == 0 then task.wait() end
		            end
		        end
		    end
		    
		    local processCounter = 0
		    for _, model in pairs(allModels) do
		        processCounter = processCounter + 1
		        if processCounter % 200 == 0 then task.wait() end
		        
		        local hrp = model:FindFirstChild("HumanoidRootPart")
		        local humanoid = model:FindFirstChildOfClass("Humanoid")
		        
		        if hrp and humanoid then
		            -- ✅ Dead Check: Verifica se está morto
		            if not (_G.DeadCheck and IsDead(model)) then
		                if IsPlayer(model) then
		                    tempPlayerCache[model] = {Model = model, HRP = hrp, Humanoid = humanoid, Player = Players:GetPlayerFromCharacter(model), IsNPC = false}
		                elseif IsNPC(model) then
		                    tempNPCCache[model] = {Model = model, HRP = hrp, Humanoid = humanoid, IsNPC = true}
		                end
		            end
		        end
		    end
		    
		    for _, player in pairs(Players:GetPlayers()) do
		        if player ~= LocalPlayer and player.Character then
		            local char = player.Character
		            local hrp = char:FindFirstChild("HumanoidRootPart")
		            local humanoid = char:FindFirstChildOfClass("Humanoid")
		            
		            if hrp and humanoid then
		                if not (_G.DeadCheck and IsDead(char)) then
		                    tempPlayerCache[char] = {Model = char, HRP = hrp, Humanoid = humanoid, Player = player, IsNPC = false}
		                end
		            end
		        end
		    end
		    
		    NPCCache = tempNPCCache
		    PlayerCache = tempPlayerCache
		end
		
		-- ✅ MODIFICADO: Validação com Distance Limit
		local function ValidateCurrentTarget()
		    if not CurrentTarget or not TargetPart then return false end
		    local humanoid = CurrentTarget:FindFirstChildOfClass("Humanoid")
		    local hrp = CurrentTarget:FindFirstChild("HumanoidRootPart")
		    
		    if not humanoid or not hrp then return false end
		    if _G.DeadCheck and IsDead(CurrentTarget) then return false end
		    
		    -- ✅ Distance Limit: Verifica distância máxima
		    if _G.EnableDistanceLimit and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
		        local localPos = LocalPlayer.Character.HumanoidRootPart.Position
		        local targetPos = TargetPart.Position
		        local distance = (targetPos - localPos).Magnitude
		        if distance > _G.MaxAimDistance then
		            return false
		        end
		    end
		    
		    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
		    local targetPos = TargetPart.Position
		    local screenPos, onScreen = Camera:WorldToViewportPoint(targetPos)
		    if not onScreen then return false end
		    
		    local screenPoint = Vector2.new(screenPos.X, screenPos.Y)
		    local dist = (screenPoint - screenCenter).Magnitude
		    if dist > _G.FOV then return false end
		    
		    if _G.VisibleCheck then
		        local raycastParams = RaycastParams.new()
		        raycastParams.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
		        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
		        raycastParams.IgnoreWater = true
		        local origin = Camera.CFrame.Position
		        local direction = (targetPos - origin).Unit * (targetPos - origin).Magnitude
		        local ray = workspace:Raycast(origin, direction, raycastParams)
		        if ray then
		            local hitPart = ray.Instance
		            if not hitPart:IsDescendantOf(CurrentTarget) then return false end
		        end
		    end
		    return true
		end
		
		-- ✅ MODIFICADO: Get Target com Distance Limit
		local function GetTarget()
		    if not LocalPlayer.Character then 
		        TargetInRange = false; TargetPart = nil; return nil 
		    end
		    UpdateCaches()
		    if _G.StickyAim and CurrentTarget then
		        if ValidateCurrentTarget() then TargetInRange = true; return CurrentTarget else CurrentTarget = nil; TargetPart = nil end
		    end
		    
		    local bestScore = math.huge
		    local closestPart = nil
		    local closestTarget = nil
		    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
		    local localChar = LocalPlayer.Character
		    local localRoot = localChar:FindFirstChild("HumanoidRootPart")
		    
		    TargetInRange = false; TargetPart = nil
		    if not localRoot then return nil end
		    
		    local function ProcessTarget(data, isPlayer)
		        local hrp = data.HRP
		        local humanoid = data.Humanoid
		        
		        if hrp and humanoid then
		            if _G.DeadCheck and IsDead(data.Model) then return end
		            
		            if isPlayer then if not IsEnemyPlayer(data.Player) then return end else if not IsEnemyNPC(data.Model) then return end end
		            
		            -- ✅ Distance Limit: Verifica distância máxima
		            if _G.EnableDistanceLimit then
		                local distance = (hrp.Position - localRoot.Position).Magnitude
		                if distance > _G.MaxAimDistance then
		                    return -- Ignorar alvos muito distantes
		                end
		            end
		            
		            local targetPart = GetTargetPart(data.Model)
		            if not targetPart then targetPart = hrp end
		            
		            local targetPos = targetPart.Position
		            if hrp.Velocity.Magnitude > 1 and _G.Prediction > 0 then targetPos = targetPos + (hrp.Velocity * _G.Prediction) end
		            
		            local screenPos, onScreen = Camera:WorldToViewportPoint(targetPos)
		            if onScreen then
		                local screenPoint = Vector2.new(screenPos.X, screenPos.Y)
		                local distFromCenter = (screenPoint - screenCenter).Magnitude
		                
		                if distFromCenter <= _G.FOV then
		                    local isVisible = true
		                    if _G.VisibleCheck then
		                        local raycastParams = RaycastParams.new()
		                        raycastParams.FilterDescendantsInstances = {localChar, Camera}
		                        raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
		                        raycastParams.IgnoreWater = true
		                        local origin = Camera.CFrame.Position
		                        local direction = (targetPos - origin).Unit * (targetPos - origin).Magnitude
		                        local ray = workspace:Raycast(origin, direction, raycastParams)
		                        if ray then
		                            local hitPart = ray.Instance
		                            if not hitPart:IsDescendantOf(data.Model) then isVisible = false end
		                        end
		                    end
		                    
		                    TargetInRange = true
		                    if isVisible or not _G.VisibleCheck then
		                        local currentScore = 0
		                        if _G.TargetPriority == "Crosshair" then currentScore = distFromCenter
		                        elseif _G.TargetPriority == "Distance" then currentScore = (targetPos - localRoot.Position).Magnitude
		                        elseif _G.TargetPriority == "LowestHP" then currentScore = humanoid.Health
		                        else currentScore = distFromCenter end
		                        
		                        if currentScore < bestScore then
		                            bestScore = currentScore
		                            closestPart = targetPart
		                            closestTarget = data.Model
		                        end
		                    end
		                end
		            end
		        end
		    end
		    
		    if _G.TargetMode == "NPCs" or _G.TargetMode == "Both" then for _, data in pairs(NPCCache) do ProcessTarget(data, false) end end
		    if _G.TargetMode == "Players" or _G.TargetMode == "Both" then for _, data in pairs(PlayerCache) do ProcessTarget(data, true) end end
		    
		    TargetPart = closestPart
		    return closestTarget
		end
		
		local function ShouldHit()
		    if _G.HitChance >= 100 then return true end
		    if _G.HitChance <= 0 then return false end
		    local randomNumber = math.random(1, 100)
		    return randomNumber <= _G.HitChance
		end
		
		local function CalculateHitChanceDisplay()
		    if not CurrentTarget or not TargetPart then return 0 end
		    local baseChance = _G.HitChance
		    local distanceFactor = 1.0
		    local fovFactor = 1.0
		    
		    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
		        local localPos = LocalPlayer.Character.HumanoidRootPart.Position
		        local targetPos = TargetPart.Position
		        local distance = (targetPos - localPos).Magnitude
		        if distance < 50 then distanceFactor = 1.1 elseif distance > 200 then distanceFactor = 0.8 end
		    end
		    
		    if _G.FOV < 100 then fovFactor = 1.15 elseif _G.FOV > 250 then fovFactor = 0.9 end
		    local finalChance = baseChance * distanceFactor * fovFactor
		    local randomVariation = math.random(-5, 5)
		    return math.floor(math.clamp(finalChance + randomVariation, 1, 100))
		end
		
		local function UpdateTargetInfo()
		    if not _G.ShowTarget or not TargetInfo or not _G.SilentAim then
		        TargetInfo.Visible = false; TargetInfo.Text = ""; return
		    end
		    
		    local shouldShowHitChance = _G.ShowHitChance and _G.HitChance > 0
		    if CurrentTarget and TargetPart then
		        local screenPos, onScreen = Camera:WorldToViewportPoint(TargetPart.Position)
		        if onScreen then
		            TargetInfo.Visible = true
		            TargetInfo.Position = Vector2.new(screenPos.X, screenPos.Y + 20)
		            local infoLines = {}
		            
		            if _G.ShowTargetName then
		                local targetName = CurrentTarget.Name
		                local targetType = "NPC"
		                for _, data in pairs(PlayerCache) do
		                    if data.Model == CurrentTarget then targetType = "Player"; targetName = data.Player.Name; break end
		                end
		                if _G.ShowTargetType then table.insert(infoLines, string.format("[%s] %s", targetType, targetName))
		                else table.insert(infoLines, targetName) end
		            end
		            
		            if _G.ShowTargetHP then
		                local humanoid = CurrentTarget:FindFirstChildOfClass("Humanoid")
		                if humanoid then table.insert(infoLines, string.format("HP: %.0f/%.0f", humanoid.Health, humanoid.MaxHealth)) end
		            end
		            
		            if _G.ShowTargetDistance and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
		                local localPos = LocalPlayer.Character.HumanoidRootPart.Position
		                local distance = string.format("%.1f", (TargetPart.Position - localPos).Magnitude)
		                table.insert(infoLines, string.format("Dist: %s studs", distance))
		            end
		            
		            if shouldShowHitChance then table.insert(infoLines, string.format("Chance: %d%%", CalculateHitChanceDisplay())) end
		            
		            if #infoLines > 0 then TargetInfo.Text = table.concat(infoLines, "\n") else TargetInfo.Text = "Alvo travado" end
		        else
		            TargetInfo.Visible = false; TargetInfo.Text = ""
		        end
		    else
		        TargetInfo.Visible = false; TargetInfo.Text = "" 
		    end
		end
		
		--// ==================================================
		--// 4. FUNÇÕES DO ESP PRO (COM DEAD CHECK)
		--// ==================================================
		
		local function newDrawing(t)
		    local obj = Drawing.new(t)
		    obj.Visible = false
		    obj.ZIndex = 2
		    return obj
		end
		
		local function setDrawingVisibility(parts, isVisible)
		    for _, obj in pairs(parts) do
		        if obj.Visible ~= isVisible then
		            obj.Visible = isVisible
		        end
		    end
		end
		
		local function getCharacterHumanoid(model)
		    if not model or not model:IsA("Model") then return nil, nil end
		    local hum = model:FindFirstChildOfClass("Humanoid")
		    if not hum then return nil, nil end
		    local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
		    if not root then return nil, nil end
		    return hum, root
		end
		
		local function getPlayerFromCharacterESP(model)
		    return Players:GetPlayerFromCharacter(model)
		end
		
		local function getEquippedToolName(model)
		    for _, v in ipairs(model:GetChildren()) do
		        if v:IsA("Tool") or v:IsA("Accessory") then return v.Name end
		    end
		    return nil
		end
		
		local function getInventoryItems(model)
		    local items = {}
		    local plr = getPlayerFromCharacterESP(model)
		    
		    for _, v in ipairs(model:GetChildren()) do
		        if v:IsA("Tool") then
		            table.insert(items, v.Name .. " (Eq)")
		        end
		    end
		    
		    if plr and plr:FindFirstChild("Backpack") then
		        for _, v in ipairs(plr.Backpack:GetChildren()) do
		            if v:IsA("Tool") then
		                table.insert(items, v.Name)
		            end
		        end
		    end
		    
		    if #items > 0 then
		        return table.concat(items, "\n")
		    end
		    return nil
		end
		
		local function getTeamColor(model)
		    local plr = getPlayerFromCharacterESP(model)
		    if plr and plr.Team then return plr.TeamColor and plr.TeamColor.Color or plr.Team.Color end
		    return nil
		end
		
		local function isAlly(model)
		    local plr = getPlayerFromCharacterESP(model)
		    if plr and LocalPlayer then
		        if LocalPlayer.Team and plr.Team and LocalPlayer.Team == plr.Team then return true end
		        if LocalPlayer.TeamColor and plr.TeamColor and LocalPlayer.TeamColor == plr.TeamColor then return true end
		    end
		    local teamValue = model:FindFirstChild("Team") or model:FindFirstChild("TeamColor")
		    if teamValue and LocalPlayer.Team then
		        if tostring(teamValue.Value) == tostring(LocalPlayer.Team.Name) then return true end
		    end
		    return false
		end
		
		local function createESP(model)
		    if ESP_Objects[model] then return end
		    local parts = {}
		    parts.Box = newDrawing("Square"); parts.Box.Thickness = 1; parts.Box.Filled = false
		    parts.Line = newDrawing("Line"); parts.Line.Thickness = 1
		    parts.Stick = newDrawing("Line"); parts.Stick.Thickness = 1
		    parts.NameText = newDrawing("Text"); parts.NameText.Center = true; parts.NameText.Outline = true; parts.NameText.Font = 2
		    parts.DistanceText = newDrawing("Text"); parts.DistanceText.Center = true; parts.DistanceText.Outline = true; parts.DistanceText.Font = 2
		    parts.HPBarBack = newDrawing("Square"); parts.HPBarBack.Filled = true; parts.HPBarBack.Color = Color3.fromRGB(0, 0, 0)
		    parts.HPBar = newDrawing("Square"); parts.HPBar.Filled = true
		    parts.HPText = newDrawing("Text"); parts.HPText.Center = true; parts.HPText.Outline = true; parts.HPText.Font = 2; parts.HPText.Size = 13
		    parts.ItemText = newDrawing("Text"); parts.ItemText.Center = true; parts.ItemText.Outline = true; parts.ItemText.Font = 2; parts.ItemText.Size = 13
		    parts.InventoryText = newDrawing("Text"); parts.InventoryText.Center = true; parts.InventoryText.Outline = true; parts.InventoryText.Font = 2; parts.InventoryText.Size = ESP_Config.InventoryTextSize
		    
		    ESP_Objects[model] = parts
		
		    model.AncestryChanged:Connect(function(_, parent)
		        if not parent and ESP_Objects[model] then
		            for _, obj in pairs(ESP_Objects[model]) do if obj and obj.Remove then obj:Remove() end end
		            ESP_Objects[model] = nil
		        end
		    end)
		end
		
		local function worldToViewport(pos)
		    local v, onScreen = Camera:WorldToViewportPoint(pos)
		    return Vector2.new(v.X, v.Y), onScreen, v.Z
		end
		
		-- ✅ MODIFICADO: updateESP com Dead Check
		local function updateESP()
		    if not ESP_Config.Enabled then
		        for _, parts in pairs(ESP_Objects) do setDrawingVisibility(parts, false) end
		        return
		    end
		
		    local cameraPos = Camera.CFrame.Position
		
		    for model, parts in pairs(ESP_Objects) do
		        local hum, root = getCharacterHumanoid(model)
		        
		        if not hum or not root then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		        
		        -- ✅ Dead Check no ESP
		        if ESP_Config.DeadCheck and IsDead(model) then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		
		        local isPlayer = (getPlayerFromCharacterESP(model) ~= nil)
		        
		        if isPlayer and not ESP_Config.ShowPlayers then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		        
		        if not isPlayer and not ESP_Config.ShowNPCs then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		
		        local distance = (root.Position - cameraPos).Magnitude
		        if distance > ESP_Config.MaxDistance then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		
		        local isModelAlly = isAlly(model)
		        if ESP_Config.TeamCheck and isModelAlly then
		            setDrawingVisibility(parts, false)
		            continue
		        end
		
		        local rootPos, onScreen, depth = worldToViewport(root.Position)
		        if onScreen and depth > 0 then
		            
		            local color = ESP_Config.EnemyColor
		            if isModelAlly then color = ESP_Config.AllyColor 
		            elseif ESP_Config.UseTeamColor then
		                local tc = getTeamColor(model)
		                if tc then color = tc end
		            end
		
		            local size = model:GetExtentsSize()
		            
		            -- Box ESP
		            if ESP_Config.ShowBox then
		                local top = root.Position + Vector3.new(0, size.Y / 2, 0)
		                local bottom = root.Position - Vector3.new(0, size.Y / 2, 0)
		                local topV2, on1 = worldToViewport(top)
		                local bottomV2, on2 = worldToViewport(bottom)
		                if on1 and on2 then
		                    local height = math.abs(topV2.Y - bottomV2.Y)
		                    local width = height / 2
		                    parts.Box.Size = Vector2.new(width, height)
		                    parts.Box.Position = Vector2.new(rootPos.X - width / 2, topV2.Y)
		                    parts.Box.Color = color
		                    parts.Box.Visible = true
		                else parts.Box.Visible = false end
		            else parts.Box.Visible = false end
		
		            -- Line ESP
		            if ESP_Config.ShowLine then
		                parts.Line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
		                parts.Line.To = rootPos
		                parts.Line.Color = ESP_Config.LineColor
		                parts.Line.Visible = true
		            else parts.Line.Visible = false end
		
		            -- Stick ESP
		            if ESP_Config.ShowStick then
		                local head = model:FindFirstChild("Head") or root
		                local headV2, hOn = worldToViewport(head.Position)
		                local footV2, fOn = worldToViewport(root.Position - Vector3.new(0, size.Y / 2, 0))
		                
		                if hOn and fOn then
		                    parts.Stick.From = headV2; parts.Stick.To = footV2
		                    parts.Stick.Color = ESP_Config.StickColor; parts.Stick.Visible = true
		                else parts.Stick.Visible = false end
		            else parts.Stick.Visible = false end
		
		            -- Nome ESP
		            if ESP_Config.ShowName then
		                parts.NameText.Position = rootPos - Vector2.new(0, 30)
		                parts.NameText.Size = ESP_Config.NameTextSize
		                parts.NameText.Color = color
		                parts.NameText.Text = model.Name
		                parts.NameText.Visible = true
		            else parts.NameText.Visible = false end
		
		            -- Distância ESP
		            if ESP_Config.ShowDistance then
		                parts.DistanceText.Position = rootPos - Vector2.new(0, 15)
		                parts.DistanceText.Size = ESP_Config.DistanceTextSize
		                parts.DistanceText.Color = Color3.fromRGB(255, 255, 255)
		                parts.DistanceText.Text = string.format("[%.0f m]", distance)
		                parts.DistanceText.Visible = true
		            else parts.DistanceText.Visible = false end
		
		            -- HP Bar
		            local barYFinal = rootPos.Y + 25
		            local barHFinal = ESP_Config.HPBarHeight
		            
		            if ESP_Config.ShowHPBar then
		                local hpPercent = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
		                local barW, barH = ESP_Config.HPBarWidth, ESP_Config.HPBarHeight
		                local barX, barY = rootPos.X - barW / 2, rootPos.Y + 25
		                barYFinal = barY
		                parts.HPBarBack.Size = Vector2.new(barW, barH)
		                parts.HPBarBack.Position = Vector2.new(barX, barY); parts.HPBarBack.Visible = true
		                parts.HPBar.Size = Vector2.new(barW * hpPercent, barH)
		                parts.HPBar.Position = Vector2.new(barX, barY)
		                parts.HPBar.Color = Color3.fromRGB(255 * (1 - hpPercent), 255 * hpPercent, 0)
		                parts.HPBar.Visible = true
		                parts.HPText.Position = Vector2.new(rootPos.X, barY + barH + 8)
		                parts.HPText.Color = Color3.fromRGB(255, 255, 255)
		                parts.HPText.Text = string.format("%.0f / %.0f", hum.Health, hum.MaxHealth)
		                parts.HPText.Visible = true
		            else
		                parts.HPBarBack.Visible = false; parts.HPBar.Visible = false; parts.HPText.Visible = false
		            end
		
		            -- Item equipado
		            if ESP_Config.ShowEquippedItem then
		                local itemName = getEquippedToolName(model)
		                if itemName then
		                    parts.ItemText.Position = rootPos - Vector2.new(0, 45)
		                    parts.ItemText.Color = Color3.fromRGB(120, 255, 120)
		                    parts.ItemText.Text = "[" .. itemName .. "]"
		                    parts.ItemText.Visible = true
		                else parts.ItemText.Visible = false end
		            else parts.ItemText.Visible = false end
		
		            -- Inventário Completo ESP
		            if ESP_Config.ShowInventory then
		                local invText = getInventoryItems(model)
		                if invText then
		                    parts.InventoryText.Position = Vector2.new(rootPos.X, barYFinal + barHFinal + 25)
		                    parts.InventoryText.Size = ESP_Config.InventoryTextSize
		                    parts.InventoryText.Color = Color3.fromRGB(200, 200, 255)
		                    parts.InventoryText.Text = invText
		                    parts.InventoryText.Visible = true
		                else 
		                    parts.InventoryText.Visible = false 
		                end
		            else 
		                parts.InventoryText.Visible = false 
		            end
		            
		        else
		            setDrawingVisibility(parts, false)
		        end
		    end
		end
		
		local function scanWorkspace()
		    for _, plr in ipairs(Players:GetPlayers()) do
		        if plr ~= LocalPlayer and plr.Character then
		            local hum, root = getCharacterHumanoid(plr.Character)
		            if hum and root then createESP(plr.Character) end
		        end
		    end
		    for _, obj in ipairs(workspace:GetDescendants()) do
		        if obj:IsA("Model") then
		            local hum, root = getCharacterHumanoid(obj)
		            if hum and root then
		                local owner = getPlayerFromCharacterESP(obj)
		                if not owner or owner == nil then createESP(obj) end
		            end
		        end
		    end
		end
		
		--// ==================================================
		--// 5. HOOKS E LOOPS (COM BULLET TELEPORT)
		--// ==================================================
		
		local function applyBulletTeleport(origin, targetPart)
		    if not _G.BulletTP or not targetPart then
		        return origin
		    end
		    return (targetPart.CFrame * CFrame.new(0, 0, 1)).p
		end
		
		-- SILENT AIM HOOKS COM BULLET TELEPORT
		if not oldNamecall then
		    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		        if not _G.SilentAim or not TargetPart or not CurrentTarget then return oldNamecall(self, ...) end
		        
		        local method = getnamecallmethod()
		        local args = {...}
		        
		        if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
		            local selfName = self.Name:lower()
		            if string.find(selfName, "fire") or string.find(selfName, "hit") or string.find(selfName, "attack") or string.find(selfName, "damage") then
		                if not ShouldHit() then return oldNamecall(self, ...) end
		                
		                local newArgs = {}
		                local modified = false
		                
		                for i, arg in pairs(args) do
		                    if typeof(arg) == "Vector3" then
		                        if _G.BulletTP then
		                            newArgs[i] = applyBulletTeleport(arg, TargetPart)
		                        else
		                            newArgs[i] = TargetPart.Position
		                        end
		                        modified = true
		                    elseif typeof(arg) == "CFrame" then
		                        if _G.BulletTP then
		                            local origin = arg.Position
		                            newArgs[i] = CFrame.new(applyBulletTeleport(origin, TargetPart))
		                        else
		                            newArgs[i] = CFrame.new(TargetPart.Position)
		                        end
		                        modified = true
		                    elseif typeof(arg) == "Ray" then
		                        local origin = arg.Origin
		                        if _G.BulletTP then
		                            local newOrigin = applyBulletTeleport(origin, TargetPart)
		                            newArgs[i] = Ray.new(newOrigin, (TargetPart.Position - newOrigin).Unit * 1000)
		                        else
		                            newArgs[i] = Ray.new(origin, (TargetPart.Position - origin).Unit * 1000)
		                        end
		                        modified = true
		                    else
		                        newArgs[i] = arg
		                    end
		                end
		                
		                if modified then return oldNamecall(self, unpack(newArgs)) end
		            end
		        end
		        
		        if method == "Raycast" and self == workspace then
		            local origin = args[1]
		            local direction = args[2]
		            if origin and TargetPart then
		                if not ShouldHit() then return oldNamecall(self, ...) end
		                
		                local newOrigin = origin
		                if _G.BulletTP then
		                    newOrigin = applyBulletTeleport(origin, TargetPart)
		                end
		                
		                local newDir = (TargetPart.Position - newOrigin).Unit * direction.Magnitude
		                return oldNamecall(self, newOrigin, newDir, args[3], args[4])
		            end
		        end
		        
		        return oldNamecall(self, ...)
		    end)
		end
		
		if not oldIndex then
		    oldIndex = hookmetamethod(game, "__index", function(self, key)
		        if self == Mouse and _G.SilentAim and TargetPart then
		            local keyLower = string.lower(key)
		            if keyLower == "hit" then
		                if not ShouldHit() then return oldIndex(self, key) end
		                if _G.BulletTP then
		                    return CFrame.new(applyBulletTeleport(self.Origin, TargetPart))
		                end
		                return CFrame.new(TargetPart.Position)
		            elseif keyLower == "target" then return TargetPart end
		        end
		        return oldIndex(self, key)
		    end)
		end
		
		-- SILENT AIM UPDATE LOOP
		task.spawn(function()
		    while true do
		        task.wait(_G.UpdateRate)
		        if _G.SilentAim then CurrentTarget = GetTarget() else CurrentTarget = nil; TargetInRange = false; TargetPart = nil end
		    end
		end)
		
		-- SILENT AIM VISUALS LOOP
		RunService.RenderStepped:Connect(function()
		    Circle.Visible = _G.SilentAim
		    if _G.SilentAim then
		        local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
		        Circle.Position = screenCenter
		        Circle.Radius = _G.FOV
		        Circle.Color = _G.FOVColor
		        
		        if CurrentTarget then
		            local isPlayerTarget = false
		            for _, data in pairs(PlayerCache) do
		                if data.Model == CurrentTarget then isPlayerTarget = true; break end
		            end
		            if isPlayerTarget then Circle.Color = Color3.fromRGB(0, 150, 255) else Circle.Color = Color3.fromRGB(0, 255, 0) end
		        else
		            if TargetInRange then Circle.Color = Color3.fromRGB(255, 255, 0) else Circle.Color = Color3.fromRGB(255, 50, 0) end
		        end
		    else
		        Circle.Visible = false
		    end
		    
		    UpdateTargetInfo()
		    UpdateHighlight()
		end)
		
		-- ESP LOOPS & EVENTOS INICIAIS
		scanWorkspace()
		Players.PlayerAdded:Connect(function(plr)
		    plr.CharacterAdded:Connect(function(char)
		        task.wait(1)
		        local hum, root = getCharacterHumanoid(char)
		        if hum and root then createESP(char) end
		    end)
		end)
		
		for _, plr in pairs(Players:GetPlayers()) do
		    plr.CharacterAdded:Connect(function(char)
		        task.wait(1)
		        local hum, root = getCharacterHumanoid(char)
		        if hum and root then createESP(char) end
		    end)
		end
		
		workspace.DescendantAdded:Connect(function(obj)
		    if obj:IsA("Model") then
		        task.wait(0.2)
		        local hum, root = getCharacterHumanoid(obj)
		        if hum and root then
		            local owner = getPlayerFromCharacterESP(obj)
		            if not owner or owner == nil then createESP(obj) end
		        end
		    end
		end)
		RunService.RenderStepped:Connect(updateESP)
		
		game:GetService("Players").PlayerRemoving:Connect(function(player)
		    if player == LocalPlayer then CleanupUIOnly() end
		end)
		
		--// ==================================================
		    end)
		    getgenv().WuSilentAimEngineLoaded = ok
		    if ok then
		        		    else
		        warn("[巫 script] 静默自瞄引擎加载失败:", err)
		    end
		end
	end)

	-- 镜头自瞄
	pcall(function()
		local AA = {
		        Enabled = false,
		        FOV = 180,
		        AimSpeed = 25,
		        AimPart = "Head",
		        TeamCheck = true,
		        Sticky = true,
		        ShowFOV = true,
		        CurrentTarget = nil,
		    }
		    getgenv().WuNexusAim = AA
		
		    local Players = game:GetService("Players")
		    local UIS = game:GetService("UserInputService")
		    local RunService = game:GetService("RunService")
		    local LocalPlayer = Players.LocalPlayer
		
		    -- FOV 圈（ScreenGui，不依赖 Drawing）
		    local fovGui, fovCircle
		    pcall(function()
		        local parent = (gethui and gethui()) or game:GetService("CoreGui")
		        local old = parent:FindFirstChild("WuNexusFOV")
		        if old then old:Destroy() end
		        fovGui = Instance.new("ScreenGui")
		        fovGui.Name = "WuNexusFOV"
		        fovGui.ResetOnSpawn = false
		        fovGui.IgnoreGuiInset = true
		        fovGui.DisplayOrder = 50
		        fovGui.Parent = parent
		        fovCircle = Instance.new("Frame")
		        fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
		        fovCircle.BackgroundTransparency = 1
		        fovCircle.Visible = false
		        fovCircle.ZIndex = 10
		        fovCircle.Parent = fovGui
		        Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
		        local st = Instance.new("UIStroke")
		        st.Color = Color3.fromRGB(180, 65, 255)
		        st.Thickness = 2
		        st.Parent = fovCircle
		    end)
		
		    local Parts = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }
		
		    local function IsEnemy(player)
		        if player == LocalPlayer then return false end
		        if AA.TeamCheck and LocalPlayer.Team ~= nil and player.Team ~= nil and LocalPlayer.Team == player.Team then
		            return false
		        end
		        return true
		    end
		
		    local function GetAimPart(character)
		        if not character then return nil end
		        return character:FindFirstChild(AA.AimPart)
		            or character:FindFirstChild("Head")
		            or character:FindFirstChild("HumanoidRootPart")
		    end
		
		    local function FindTarget()
		        local cam = workspace.CurrentCamera
		        if not cam then return nil end
		        local mouse = UIS:GetMouseLocation()
		        local closest, closestDist = nil, AA.FOV
		        for _, player in ipairs(Players:GetPlayers()) do
		            if IsEnemy(player) then
		                local char = player.Character
		                local hum = char and char:FindFirstChildOfClass("Humanoid")
		                local part = GetAimPart(char)
		                if hum and hum.Health > 0 and part then
		                    local screen, onScreen = cam:WorldToViewportPoint(part.Position)
		                    if onScreen and screen.Z > 0 then
		                        local dist = (Vector2.new(screen.X, screen.Y) - Vector2.new(mouse.X, mouse.Y)).Magnitude
		                        if dist < closestDist then
		                            closestDist = dist
		                            closest = part
		                        end
		                    end
		                end
		            end
		        end
		        return closest
		    end
		
		    if getgenv().WuNexusAimConn then
		        pcall(function() getgenv().WuNexusAimConn:Disconnect() end)
		    end
		    getgenv().WuNexusAimConn = RunService.RenderStepped:Connect(function(dt)
		        local cam = workspace.CurrentCamera
		        if not cam then return end
		        local mouse = UIS:GetMouseLocation()
		        if fovCircle then
		            fovCircle.Position = UDim2.fromOffset(mouse.X, mouse.Y)
		            local d = AA.FOV * 2
		            fovCircle.Size = UDim2.fromOffset(d, d)
		            fovCircle.Visible = AA.Enabled and AA.ShowFOV
		        end
		        if not AA.Enabled then
		            AA.CurrentTarget = nil
		            return
		        end
		        if not AA.Sticky or not AA.CurrentTarget or not AA.CurrentTarget.Parent then
		            AA.CurrentTarget = FindTarget()
		        end
		        local target = AA.CurrentTarget
		        if not target then return end
		        local character = target.Parent
		        local player = Players:GetPlayerFromCharacter(character)
		        if not player or not IsEnemy(player) then
		            AA.CurrentTarget = nil
		            return
		        end
		        local hum = character:FindFirstChildOfClass("Humanoid")
		        if not hum or hum.Health <= 0 then
		            AA.CurrentTarget = nil
		            return
		        end
		        local screen, visible = cam:WorldToViewportPoint(target.Position)
		        if not visible then
		            AA.CurrentTarget = nil
		            return
		        end
		        local mousePos = UIS:GetMouseLocation()
		        local distance = (Vector2.new(screen.X, screen.Y) - Vector2.new(mousePos.X, mousePos.Y)).Magnitude
		        if distance > AA.FOV then
		            AA.CurrentTarget = FindTarget()
		            return
		        end
		        local desired = CFrame.lookAt(cam.CFrame.Position, target.Position)
		        local alpha = 1 - math.exp(-(AA.AimSpeed or 25) * dt)
		        cam.CFrame = cam.CFrame:Lerp(desired, alpha)
		    end)
		
		    
	end)

	-- 甩飞
	local AllBool, OldPos, FPDH = false, nil, workspace.FallenPartsDestroyHeight
	pcall(function()
		function GetPlayer(Name)
		    Name = Name:lower()
		    if Name == "all" or Name == "others" then
		        AllBool = true
		        return
		    elseif Name == "random" then
		        local GetPlayers = game:GetService("Players"):GetPlayers()
		        local player = game.Players.LocalPlayer
		        if table.find(GetPlayers, player) then table.remove(GetPlayers, table.find(GetPlayers, player)) end
		        return GetPlayers[math.random(#GetPlayers)]
		    elseif Name ~= "random" and Name ~= "all" and Name ~= "others" then
		        for _, x in next, game:GetService("Players"):GetPlayers() do
		            if x ~= game.Players.LocalPlayer then
		                if x.Name:lower():match("^" .. Name) then
		                    return x
		                elseif x.DisplayName:lower():match("^" .. Name) then
		                    return x
		                end
		            end
		        end
		    else
		        return
		    end
		end
		function SkidFling(TargetPlayer)
		    local Player = game.Players.LocalPlayer
		    local Character = Player.Character
		    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
		    local RootPart = Humanoid and Humanoid.RootPart
		
		    if not Character or not Humanoid or not RootPart then return end
		
		    local TCharacter = TargetPlayer.Character
		    if not TCharacter then return end
		    
		    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
		    local TRootPart = THumanoid and THumanoid.RootPart
		    local THead = TCharacter:FindFirstChild("Head")
		    local Accessory = TCharacter:FindFirstChildOfClass("Accessory")
		    local Handle = Accessory and Accessory:FindFirstChild("Handle")
		
		    if not TCharacter:FindFirstChildWhichIsA("BasePart") then return end
		
		    -- 始终记录原点，避免高速时 OldPos 为 nil
		    OldPos = RootPart.CFrame
		    if RootPart.Velocity.Magnitude < 50 then
		        OldPos = RootPart.CFrame
		    end
		    
		    if THumanoid and THumanoid.Sit and not AllBool then
		        return
		    end
		
		    if THead then
		        workspace.CurrentCamera.CameraSubject = THead
		    elseif not THead and Handle then
		        workspace.CurrentCamera.CameraSubject = Handle
		    elseif THumanoid and TRootPart then
		        workspace.CurrentCamera.CameraSubject = THumanoid
		    end
		
		    local FPos = function(BasePart, Pos, Ang)
		        RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
		        Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
		        RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
		        RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
		    end
		
		    local SFBasePart = function(BasePart)
		        local TimeToWait = 2
		        local Time = tick()
		        local Angle = 0
		
		        repeat
		            if RootPart and THumanoid then
		                if BasePart.Velocity.Magnitude < 50 then
		                    Angle = Angle + 100
		
		                    FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection, CFrame.Angles(math.rad(Angle), 0, 0))
		                    task.wait()
		                else
		                    FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, 1.5, TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(math.rad(90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, -TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(0, 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, 1.5, TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(math.rad(90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(-90), 0, 0))
		                    task.wait()
		
		                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
		                    task.wait()
		                end
		            else
		                break
		            end
		        until BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character or TargetPlayer.Parent ~= game:GetService("Players") or TargetPlayer.Character ~= TCharacter or THumanoid.Sit or Humanoid.Health <= 0 or tick() > Time + TimeToWait
		    end
		
		    workspace.FallenPartsDestroyHeight = 0 / 0
		
		    local BV = Instance.new("BodyVelocity")
		    BV.Name = "EpixVel"
		    BV.Parent = RootPart
		    BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
		    BV.MaxForce = Vector3.new(1 / 0, 1 / 0, 1 / 0)
		
		    Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
		
		    if TRootPart and THead then
		        if (TRootPart.CFrame.p - THead.CFrame.p).Magnitude > 5 then
		            SFBasePart(THead)
		        else
		            SFBasePart(TRootPart)
		        end
		    elseif TRootPart and not THead then
		        SFBasePart(TRootPart)
		    elseif not TRootPart and THead then
		        SFBasePart(THead)
		    elseif not TRootPart and not THead and Accessory and Handle then
		        SFBasePart(Handle)
		    else
		        return
		    end
		
		    BV:Destroy()
		    Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
		    workspace.CurrentCamera.CameraSubject = Humanoid
		
		    repeat
		        RootPart.CFrame = OldPos * CFrame.new(0, 0.5, 0)
		        Character:SetPrimaryPartCFrame(OldPos * CFrame.new(0, 0.5, 0))
		        Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		        for _, x in next, Character:GetChildren() do
		            if x:IsA("BasePart") then
		                x.Velocity, x.RotVelocity = Vector3.new(), Vector3.new()
		            end
		        end
		        task.wait()
		    until (RootPart.Position - OldPos.p).Magnitude < 25
		    workspace.FallenPartsDestroyHeight = FPDH
		end
		getgenv().WuSkidFling = SkidFling
		getgenv().WuGetPlayer = GetPlayer
	end)

	local function gset(k, v) _G[k] = v end
	local function esp(k, v) local c = getgenv().ESP_Config; if type(c) == "table" then c[k] = v end end
	local selectedName = ""
	local function playerNames()
		local t = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= me then t[#t+1] = p.Name end end
		table.sort(t); return t
	end
	local function playerOptions()
		local t = { "（无）" }
		for _, n in ipairs(playerNames()) do t[#t+1] = n end
		return t
	end
	local function findP(name)
		name = tostring(name or "")
		if name == "" then return nil end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name == name or p.DisplayName == name then return p end
		end
		return Players:FindFirstChild(name)
	end

	reg({
		id = "silentaim", name = "静默自瞄", category = "战斗",
		enable = function() gset("SilentAim", true) end,
		disable = function() gset("SilentAim", false) end,
		config = { FOV = 150, Prediction = 0.165, HitChance = 100, Priority = "Distance", TargetMode = "NPCs", AimPart = "Head", Sticky = true, WallCheck = true, MaxDist = 500, DistLimit = true },
		settings = {
			{ key = "FOV", type = "slider", text = "FOV", min = 50, max = 300, default = 150 },
			{ key = "Prediction", type = "slider", text = "预判", min = 0, max = 0.5, default = 0.165, rounding = 2 },
			{ key = "HitChance", type = "slider", text = "命中率", min = 0, max = 100, default = 100 },
			{ key = "Priority", type = "dropdown", text = "优先模式", values = { "Crosshair", "Distance", "LowestHP" }, default = "Distance" },
			{ key = "TargetMode", type = "dropdown", text = "目标类型", values = { "NPCs", "Players", "Both" }, default = "NPCs" },
			{ key = "AimPart", type = "dropdown", text = "瞄准部位", values = { "Head", "Torso", "Both", "Random" }, default = "Head" },
			{ key = "Sticky", type = "toggle", text = "粘性瞄准", default = true },
			{ key = "WallCheck", type = "toggle", text = "墙壁检测", default = true },
			{ key = "DistLimit", type = "toggle", text = "距离限制", default = true },
			{ key = "MaxDist", type = "slider", text = "最大瞄准距离", min = 50, max = 2000, default = 500 },
		},
		onConfig = function(f, k, v)
			if k == "FOV" then gset("FOV", v)
			elseif k == "Prediction" then gset("Prediction", v)
			elseif k == "HitChance" then gset("HitChance", v)
			elseif k == "Priority" then gset("TargetPriority", v)
			elseif k == "TargetMode" then gset("TargetMode", v)
			elseif k == "AimPart" then gset("AimPart", v)
			elseif k == "Sticky" then gset("StickyAim", v)
			elseif k == "WallCheck" then gset("VisibleCheck", v)
			elseif k == "DistLimit" then gset("EnableDistanceLimit", v)
			elseif k == "MaxDist" then gset("MaxAimDistance", v)
			end
		end,
	})
	reg({ id = "sa_highlight", name = "目标高亮", category = "战斗",
		enable = function() gset("HighlightTarget", true) end,
		disable = function() gset("HighlightTarget", false) end })
	reg({ id = "sa_showinfo", name = "显示目标信息", category = "战斗",
		enable = function() gset("ShowTarget", true) end,
		disable = function() gset("ShowTarget", false) end })
	reg({
		id = "camaim", name = "镜头自瞄", category = "战斗",
		enable = function() local AA = getgenv().WuNexusAim; if AA then AA.Enabled = true end end,
		disable = function() local AA = getgenv().WuNexusAim; if AA then AA.Enabled = false; AA.CurrentTarget = nil end end,
		config = { FOV = 180, Speed = 25, AimPart = "Head", Sticky = true, ShowFOV = true, TeamCheck = true },
		settings = {
			{ key = "FOV", type = "slider", text = "镜头 FOV", min = 30, max = 600, default = 180 },
			{ key = "Speed", type = "slider", text = "瞄准速度", min = 1, max = 100, default = 25 },
			{ key = "AimPart", type = "dropdown", text = "瞄准部位", values = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }, default = "Head" },
			{ key = "Sticky", type = "toggle", text = "粘性锁定", default = true },
			{ key = "ShowFOV", type = "toggle", text = "显示 FOV 圈", default = true },
			{ key = "TeamCheck", type = "toggle", text = "队友检测", default = true },
		},
		onConfig = function(f, k, v)
			local AA = getgenv().WuNexusAim; if not AA then return end
			if k == "FOV" then AA.FOV = v
			elseif k == "Speed" then AA.AimSpeed = v
			elseif k == "AimPart" then AA.AimPart = v
			elseif k == "Sticky" then AA.Sticky = v
			elseif k == "ShowFOV" then AA.ShowFOV = v
			elseif k == "TeamCheck" then AA.TeamCheck = v end
		end,
	})
	reg({ id = "ext_silent", name = "外部静默自瞄", category = "战斗", kind = "action", actionText = "加载", once = true,
		enable = function() loadstring(game:HttpGet("https://raw.githubusercontent.com/hm5650/HBSS/refs/heads/main/HBSS.lua"))() end })
	reg({ id = "ext_npcaim", name = "外部NPC瞄准", category = "战斗", kind = "action", actionText = "加载", once = true,
		enable = function() loadstring(game:HttpGet("https://raw.githubusercontent.com/freedom-gun/V3/main/Script.lua"))() end })

	reg({
		id = "esp_main", name = "启用透视", category = "视觉",
		enable = function() esp("Enabled", true) end,
		disable = function() esp("Enabled", false) end,
		config = { MaxDistance = 2500, ShowBox = true, ShowLine = true, ShowName = true, ShowDistance = true, ShowHPBar = true, ShowPlayers = true, ShowNPCs = true, TeamCheck = true },
		settings = {
			{ key = "MaxDistance", type = "slider", text = "最大显示距离", min = 100, max = 5000, default = 2500 },
			{ key = "ShowBox", type = "toggle", text = "方框", default = true },
			{ key = "ShowLine", type = "toggle", text = "轨迹线", default = true },
			{ key = "ShowName", type = "toggle", text = "名称", default = true },
			{ key = "ShowDistance", type = "toggle", text = "距离", default = true },
			{ key = "ShowHPBar", type = "toggle", text = "血条", default = true },
			{ key = "ShowPlayers", type = "toggle", text = "显示玩家", default = true },
			{ key = "ShowNPCs", type = "toggle", text = "显示 NPC", default = true },
			{ key = "TeamCheck", type = "toggle", text = "队友检测", default = true },
		},
		onConfig = function(f, k, v) esp(k, v) end,
	})
	reg({ id = "esp_equip", name = "显示装备", category = "视觉",
		enable = function() esp("ShowEquippedItem", true) end, disable = function() esp("ShowEquippedItem", false) end })
	reg({ id = "esp_stick", name = "骨骼透视", category = "视觉",
		enable = function() esp("ShowStick", true) end, disable = function() esp("ShowStick", false) end })

	reg({
		id = "antikick", name = "Anti-Kick", category = "自动化",
		enable = function()
			getgenv().WuAntiCheat = getgenv().WuAntiCheat or { Enabled = true, AntiKickEnabled = true }
			getgenv().WuAntiCheat.Enabled = true
			_G.AdonisBypass = true
			pcall(function() if me.Kick then me.Kick = function() end end end)
			if not getgenv().WuNamecallHooked then
				pcall(function()
					local mt = getrawmetatable(game)
					local old = mt.__namecall
					setreadonly(mt, false)
					mt.__namecall = newcclosure(function(self, ...)
						local method = getnamecallmethod()
						if getgenv().WuAntiCheat and getgenv().WuAntiCheat.Enabled then
							if method == "Kick" or method == "kick" then return nil end
							if method == "FireServer" or method == "InvokeServer" then
								local n = string.lower(tostring(self))
								if string.find(n, "adonis") or string.find(n, "anticheat") then return nil end
							end
						end
						return old(self, ...)
					end)
					setreadonly(mt, true)
					getgenv().WuNamecallHooked = true
				end)
			end
		end,
		disable = function() if getgenv().WuAntiCheat then getgenv().WuAntiCheat.Enabled = false end end,
	})

	reg({
		id = "plr_target", name = "目标玩家", category = "实用工具", kind = "action", actionText = "刷新名单", quiet = true,
		config = { Target = "（无）" },
		settings = { { key = "Target", type = "dropdown", text = "选择玩家", values = playerOptions, default = "（无）" } },
		onConfig = function(f, k, v) if k == "Target" then local s = tostring(v or ""); selectedName = (s == "（无）") and "" or s end end,
		enable = function() Notify.push("玩家", #playerNames() .. " 人：" .. table.concat(playerNames(), ", "):sub(1, 80), "info") end,
	})
	reg({ id = "fling_one", name = "甩飞选中", category = "实用工具", kind = "action", actionText = "甩飞",
		enable = function()
			local p = findP(selectedName); if not p then error("未选玩家") end
			local fn = getgenv().WuSkidFling; if type(fn) ~= "function" then error("甩飞未就绪") end
			fn(p)
		end })
	reg({ id = "fling_all", name = "甩飞全部", category = "实用工具", kind = "action", actionText = "甩飞全部",
		enable = function()
			local fn = getgenv().WuSkidFling; if type(fn) ~= "function" then error("甩飞未就绪") end
			for _, p in ipairs(Players:GetPlayers()) do if p ~= me then pcall(fn, p) end end
		end })
	reg({ id = "spectate", name = "观战玩家", category = "实用工具", kind = "action", actionText = "观战",
		enable = function()
			local p = findP(selectedName); local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if not hum then error("无效目标") end
			workspace.CurrentCamera.CameraSubject = hum
		end })
	reg({ id = "unspectate", name = "取消观战", category = "实用工具", kind = "action", actionText = "回自己",
		enable = function()
			local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if hum then workspace.CurrentCamera.CameraSubject = hum end
		end })
	reg({ id = "goto_plr", name = "传送到玩家", category = "实用工具", kind = "action", actionText = "传送",
		enable = function()
			local p = findP(selectedName); local hrp, thrp = rootOf(), p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not (hrp and thrp) then error("无效目标") end
			hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 3)
		end })
	reg({ id = "bring_plr", name = "拉玩家过来", category = "实用工具", kind = "action", actionText = "拉过来",
		enable = function()
			local p = findP(selectedName); local hrp, thrp = rootOf(), p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if not (hrp and thrp) then error("无效目标") end
			pcall(function() thrp.CFrame = hrp.CFrame * CFrame.new(0, 0, -3) end)
		end })
	reg({ id = "loop_tp", name = "循环传送", category = "实用工具",
		enable = function(f)
			f.maid:Give(RunService.Heartbeat:Connect(function()
				local p = findP(selectedName); local hrp, thrp = rootOf(), p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if hrp and thrp then hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 3) end
			end))
		end,
		disable = function(f) f.maid:Clean() end })

	local tools = {
		{ "F3X建造工具", "https://rawscripts.net/raw/Universal-Script-F3X-Building-Tools-14358" },
		{ "FE变身中心", "https://you.whimper.xyz/UFE.lua" },
		{ "动画中心", "https://raw.githubusercontent.com/Bac0nHck/Scripts/refs/heads/main/Animation%20Changer" },
		{ "死亡笔记", "https://raw.githubusercontent.com/dingding123hhh/tt/main/%E6%AD%BB%E4%BA%A1%E7%AC%94%E8%AE%B0" },
		{ "虚拟键盘1", "https://gist.githubusercontent.com/RedZenXYZ/4d80bfd70ee2700dd7288dd8343b1d5c/raw" },
		{ "虚拟键盘2", "https://raw.githubusercontent.com/Xxtan31/Ata/main/deltakeyboard.txt" },
		{ "Hitbox扩展器", "https://pastefy.app/ItfO0tdg/raw" },
		{ "假卡顿", "https://raw.githubusercontent.com/GhostPlayer352/Test4/main/FakeLag" },
		{ "爬墙", "https://pastebin.com/raw/zXk4Rq2r" },
		{ "物体起飞", "https://raw.githubusercontent.com/BOOSBS/ajduoxc/refs/heads/main/flypart" },
		{ "刷道具", "https://pastebin.com/raw/wT1aKD4B" },
		{ "翻译脚本", "https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Translate" },
		{ "聊天画图", "https://raw.githubusercontent.com/ocfi/Draw-To-Chat-Obfuscated/main/main.lua" },
		{ "隐身", "https://pastebin.com/raw/3Rnd9rHf" },
		{ "飞车", "https://pastebin.com/raw/gNqZiexm" },
	}
	for i, row in ipairs(tools) do
		reg({
			id = "exttool_" .. i, name = row[1], category = "实用工具", kind = "action", actionText = "加载", once = true,
			enable = function()
				local raw = game:HttpGet(row[2])
				assert(type(raw) == "string" and #raw > 40, "下载失败")
				local fn, err = loadstring(raw); assert(fn, err); fn()
			end,
		})
	end

	local hubs = {
		{ "1. tsb脚本", "https://raw.githubusercontent.com/ATrainz/Phantasm/refs/heads/main/Games/TSB.lua" },
		{ "2. 内脏与黑火药4.1", "https://raw.githubusercontent.com/wzhxll/Invincible-Willow-Leaf/refs/heads/main/Skin%20HUB%204.1.lua" },
		{ "3. doors最佳剧本", "https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Loader.luau" },
		{ "4. 被遗弃", "https://raw.githubusercontent.com/zxcursedsocute/Forsaken-Script/refs/heads/main/lua" },
		{ "5. 动物医院", "https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download" },
		{ "6. 储存猎人:开发世界", "https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download" },
		{ "7. 彩虹朋友", "https://wilonity.xyz/script-hub.lua" },
		{ "8. 暴力区", "https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download" },
		{ "9. 竞争对手", "https://raw.githubusercontent.com/imshrak/rivals/refs/heads/main/main" },
		{ "10. 狙击竞技场", "https://raw.githubusercontent.com/imshrak/sniperarena/main/menu" },
		{ "11. 出售柠檬", "https://raw.githubusercontent.com/tempvoxels-web/Sell-Lemons/refs/heads/main/unobfus-sell-lemons-v1.lua" },
		{ "12. 养鸡场", "https://pastefy.app/qBmAubwR/raw" },
		{ "13. the mimic", "https://wilonity.xyz/script-hub.lua" },
		{ "14. 已追捕", "https://raw.githubusercontent.com/ATGFAIL/ATGHub/main/Dark-Deception-Hunted.lua" },
		{ "15. 一键点击", "https://raw.githubusercontent.com/ishakkakosik/FluxX/refs/heads/main/FluxX.lua" },
		{ "16. 驾驶帝国", "https://raw.githubusercontent.com/Kenniel123/Axonic-Driving-Empire/refs/heads/main/Axonic%20Driving%20Empire" },
		{ "17. 刀战竞技场", "https://pastefy.app/iizD2kA3/raw" },
		{ "18. 军火库", "https://trace-host.vercel.app/trace.lua" },
		{ "19. 进击泰坦革命", "https://raw.githubusercontent.com/TITANIC-HUB/THUB/main/Loader.lua" },
		{ "20. 吃播游戏", "https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download" },
		{ "22. +1速度逃离键盘", "https://pastebin.com/raw/JML4K8L8" },
		{ "23. 学乱", "https://api.jnkie.com/api/v1/luascripts/public/41ab9a9e551bf53a0d4f1b9a9ee06c3f3a63270cf961c9d25e9ec6de1e941809/download" },
		{ "24. nico的下一个机器人", "https://gist.githubusercontent.com/olivernodex/e77feda9ee5cafac0a0a26d63ecbad5e/raw/NicosMenu.lua" },
		{ "25. 方块侏罗纪自动刷", "https://obfuscatorhub.onrender.com/api/8ea6z3xd" },
		{ "26. 破坏者谜团", "https://cdn.cdnpastebin.com/api/paste/XejZw89q/raw" },
		{ "27. 墨水游戏", "https://wilonity.xyz/script-hub.lua" },
		{ "28. blox fruit", "https://raw.githubusercontent.com/Kenniel123/BloxFruits/refs/heads/main/BloxFruits" },
		{ "29. 监狱人生强力剧本", "https://raw.githubusercontent.com/idkazul/b/main/script.lua" },
		{ "30. 柔术战场", "https://raw.githubusercontent.com/elopz-dev/Elopez/refs/heads/main/leakd_obfuscated.lua%20(2).txt" },
		{ "31. 成长斗兽鸡", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "32. 挖掘和清洗", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "33. 刀波球", "https://raw.githubusercontent.com/joshhhie/rise/refs/heads/main/loader.lua" },
		{ "34. 圣地亚哥角色扮演", "https://raw.githubusercontent.com/Floysy/Roblox-scripts/refs/heads/main/SanDiegoBorderRP.lua" },
		{ "35. 贪婪的种植者", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "36. 在山上采矿", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "37. 蓝锁：竞争对手", "https://wilonity.xyz/script-hub.lua" },
		{ "38. 实用篮球", "https://gist.githubusercontent.com/Lua-Hemisphere/fce3025e29f51cae9285dbffa436199c/raw/gistfile1.txt" },
		{ "39. the rake", "https://raw.githubusercontent.com/unrexl/Scripts/refs/heads/main/TheRakev2" },
		{ "40. 森林中的 99 夜", "https://raw.githubusercontent.com/caomod2077/Script/refs/heads/main/FoxnameHub.lua" },
		{ "41. Blox Strike", "https://api.jnkie.com/api/v1/luascripts/public/604034a335c161140a71b2aba35d61e3df97b9f3721c2a7e01e99d015222f069/download" },
		{ "43. 一次尘土飞扬的旅行", "https://raw.githubusercontent.com/xelorascripts/aDustyTrip/main/script.lua" },
		{ "44. 独自在家", "https://rawscripts.net/raw/Home-Alone-HORROR-WIP-gui-v1-27061" },
		{ "45. 刀战", "https://raw.githubusercontent.com/AAPVdev/scripts/refs/heads/main/UI_LimbExtender.lua" },
		{ "46. 偷走一颗蛋", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "48. 怪物跑者", "https://raw.githubusercontent.com/Bac0nHck/Scripts/refs/heads/main/MonsterRunners.lua" },
		{ "49. 兵工厂", "https://raw.githubusercontent.com/MyxRojav/MYXHUB/refs/heads/main/myxarsenal.lua" },
		{ "50. 合并核弹", "https://raw.githubusercontent.com/genduuu/Merge-A-Nuke/refs/heads/main/obfuscated_firebutton_mergenuke.lua" },
		{ "51. +1龙卷风逃脱", "https://raw.githubusercontent.com/joustingmatch/Ouroboros/main/loader.lua" },
		{ "52. 钓鱼", "https://api.jnkie.com/api/v1/luascripts/public/4fa5547b587b1f3110ad121fd9650a8256ed00c0c73ae49ecf07d2130a206125/download" },
		{ "54. 巫的离开同盟自动刷", "https://raw.githubusercontent.com/Minions488/--script/refs/heads/main/runaways%E8%87%AA%E5%8A%A8%E9%80%9A%E5%85%B3" },
		{ "57. 狂野西部", "https://gitlab.com/soluna-development/api/-/raw/main/src/scripts/The-Wild-West.lua" },
	}
	for i, row in ipairs(hubs) do
		reg({
			id = "hub_" .. i, name = row[1], category = "游戏脚本", kind = "action", actionText = "加载", once = true,
			enable = function()
				local raw = game:HttpGet(row[2])
				assert(type(raw) == "string" and #raw > 40, "下载失败")
				assert(not raw:find("<!DOCTYPE html>", 1, true), "下载失败")
				local fn, err = loadstring(raw); assert(fn, err); fn()
			end,
		})
	end
end

-- ---------- 独立项目（自家脚本：Kaiju / 手机 / 钓鱼等，点按加载） ----------
do
	local BASE = "https://raw.githubusercontent.com/Minions488/--script/refs/heads/main/"
	local function inPlace(...)
		for _, id in ipairs({ ... }) do if game.PlaceId == id then return true end end
		return false
	end
	local function game_(o)
		local flag = "__WU_LOADED_" .. o.id
		-- 独立项目：全部用「加载」按钮；需要卸载的脚本自行在其 UI 内处理
		local f = reg({
			id = o.id, name = o.name, desc = o.desc or "独立项目脚本", category = "独立项目",
			kind = "action", actionText = "加载", once = true, keep = true, noRestore = true, quiet = o.quiet, match = o.match,
			enable = function(f)
				if o.running and o.running() then
					env[flag] = true
					error("运行中")
				end
				if env[flag] then error("已加载") end
				local raw = game:HttpGet(o.url)
				assert(type(raw) == "string" and #raw > 100, "下载失败")
				assert(not raw:find("<!DOCTYPE html>", 1, true), "下载失败")
				local fn, cerr = loadstring(raw)
				assert(fn, cerr or "Lua 编译失败")
				env[flag] = true
				local ok, err = pcall(fn)
				if not ok then env[flag] = nil error(err, 0) end
			end,
		})
		if env[flag] or (o.running and o.running()) then f.Enabled = true end
		return f
	end
	game_({ id = "g_kaiju", name = "Kaiju Alpha", url = BASE .. "%E5%B7%AB%20ka%20%E6%BA%90%E7%A0%81.txt", match = function() return inPlace(127403135954624, 139769003880269) end })
	game_({ id = "g_phone", name = "造一部手机", url = BASE .. "%E9%80%A0%E4%B8%80%E9%83%A8%E6%89%8B%E6%9C%BA%E6%BA%90%E7%A0%81.lua",
		match = function() return inPlace(101914705206759) or (me:FindFirstChild("PlayerGui") and me.PlayerGui:FindFirstChild("PhoneTycoonGui") ~= nil) end })
	game_({ id = "g_ragdoll", name = "破坏布娃娃获得力量", url = BASE .. "%E7%A0%B4%E5%9D%8F%E4%B8%80%E4%B8%AA%E5%B8%83%E5%A8%83%E5%A8%83%E4%BB%A5%E8%8E%B7%E5%BE%97%E5%8A%9B%E9%87%8F%E6%BA%90%E7%A0%81.lua",
		match = function() return inPlace(136950293103590) end })
	game_({ id = "g_bug", name = "虫子进化", url = BASE .. "%E8%99%AB%E5%AD%90%E8%BF%9B%E5%8C%96%E6%BA%90%E7%A0%81.lua",
		match = function()
			if inPlace(70650894743738) then return true end
			local r = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
			return r ~= nil and r:FindFirstChild("Attack") ~= nil and WS:FindFirstChild("Bugs") ~= nil
		end })
	game_({ id = "g_power", name = "力量随机生成", url = BASE .. "%E5%8A%9B%E9%87%8F%E9%9A%8F%E6%9C%BA%E7%94%9F%E6%88%90%E9%83%A8%E5%88%86%E6%BA%90%E7%A0%81.lua",
		match = function()
			if inPlace(128683354289764) then return true end
			local pg, rs = me:FindFirstChild("PlayerGui"), game:GetService("ReplicatedStorage")
			if pg and pg:FindFirstChild("LobbyFramesPlayerGui") then return true end
			local sh = rs:FindFirstChild("Shared")
			if sh and sh:FindFirstChild("DataService") then return true end
			local ev = rs:FindFirstChild("Events")
			local re = ev and ev:FindFirstChild("RemoteEvents")
			return re ~= nil and re:FindFirstChild("RollRequest") ~= nil
		end })
	game_({ id = "g_fish", name = "钓鱼大师", url = BASE .. "%E9%92%93%E9%B1%BC%E5%A4%A7%E5%B8%88%E6%BA%90%E7%A0%81.lua",
		running = function()
			local lib = env.__FISH_OBSIDIAN
			return env.__FISH_MASTER ~= nil and type(lib) == "table" and not lib.Unloaded
		end,
		match = function()
			if inPlace(99925503388128) then return true end
			local rs = game:GetService("ReplicatedStorage")
			local ctl, inp = rs:FindFirstChild("Controllers"), rs:FindFirstChild("Inputs")
			return ctl ~= nil and ctl:FindFirstChild("FishingController") ~= nil and inp ~= nil and inp:FindFirstChild("FishingContext") ~= nil
		end })
	game_({ id = "g_dontstop", name = "不要停下", url = BASE .. "%E4%B8%8D%E8%A6%81%E5%81%9C%E4%B8%8B%E6%BA%90%E7%A0%81.lua",
		match = function() return Main.dontStopMatched == true end })
	game_({ id = "g_runaways", name = "离开同盟自动刷", url = BASE .. "runaways%E8%87%AA%E5%8A%A8%E9%80%9A%E5%85%B3" })

	-- 「不要停下」：通过 Roblox 分享链接解析 PlaceId/UniverseId（需执行器 request；失败则只能手动加载）
	local SHARE = "7808634635c97749ac190a41e1b9caf3"
	local function httpReq()
		if typeof(request) == "function" then return request end
		if typeof(http_request) == "function" then return http_request end
		if syn and typeof(syn.request) == "function" then return syn.request end
		return nil
	end
	local function extract(v, out, depth)
		if depth > 8 or type(v) ~= "table" then return end
		for k, x in pairs(v) do
			local key = tostring(k):lower()
			local n = tonumber(x)
			if n and n > 0 and (key:find("placeid") or key == "gameid" or key:find("universeid")) then out[key] = n
			elseif type(x) == "table" then extract(x, out, depth + 1) end
		end
	end
	function Main.resolveDontStop()
		local req = httpReq()
		if not req then return nil, "执行器没有 request 函数" end
		local opt = {
			Url = "https://apis.roblox.com/sharelinks/v1/resolve-link", Method = "POST",
			Headers = { ["Content-Type"] = "application/json", Accept = "application/json", Origin = "https://www.roblox.com", Referer = "https://www.roblox.com/" },
			Body = HttpService:JSONEncode({ linkId = SHARE, linkType = "ExperienceDetails" }),
		}
		local ok, res = pcall(req, opt)
		if not ok or type(res) ~= "table" then return nil, tostring(res) end
		local st = tonumber(res.StatusCode or res.Status) or 0
		if st == 403 then
			local csrf
			for k, v in pairs(res.Headers or res.headers or {}) do if tostring(k):lower() == "x-csrf-token" then csrf = tostring(v) end end
			if csrf then
				opt.Headers["X-CSRF-TOKEN"] = csrf
				ok, res = pcall(req, opt)
				if not ok or type(res) ~= "table" then return nil, tostring(res) end
				st = tonumber(res.StatusCode or res.Status) or 0
			end
		end
		if st < 200 or st >= 300 then return nil, "HTTP " .. st end
		local dok, data = pcall(function() return HttpService:JSONDecode(res.Body or res.body or "") end)
		if not dok then return nil, "返回内容不是有效 JSON" end
		local ids = {}
		extract(data, ids, 0)
		local place, uni = ids.placeid or ids.rootplaceid, ids.universeid or ids.gameid
		if not place and not uni then return nil, "响应里没有 PlaceId/UniverseId" end
		return (place and game.PlaceId == place) or (uni and game.GameId == uni) or false
	end
end

Features.booting = false

-- ===================== 8. OasisUI 界面与启动 =====================
-- UI 框架：https://github.com/Mold53/OasisUI
-- 直接映射到 OasisUI 原生的 Window / Tab / Module 卡片 / Slider / Toggle / Input / Dropdown / Button / Dialog / Notify

local Oasis = nil
Main.blurSrc = { gate = false, ui = false }
Main.ios = true
Main.glassBlurOn = true
Main.glassBlurSize = 5
Main.glassRimOn = true
Main.glassSweepOn = true
Main.glassTextCrisp = false
Main.animOn = true

-- 2.6.x：功能分类页自适应列数——窗口拉得宽 → 一列；拉得很窄 → 两列（随窗口右下角拖动实时切换）
Main._colCount = 1

function Main.adaptiveCount()
	local w = Main.window
	local root = (w and w.Root) or Main.oasisPanel
	if not root then return 1 end
	local logical = root.Size.X.Offset
	if not logical or logical <= 0 then logical = root.AbsoluteSize.X end
	return (logical >= 600) and 1 or 2
end

function Main.applyPageColumns(tab, count)
	local page = tab and tab.Page
	if not page or not page.Columns or not page.Columns[1] or not page.Columns[2] then return end
	if tab.WuCols == count then return end
	tab.WuCols = count
	local cols = page.Columns
	local views = page.Views or {}
	if count == 1 then
		for _, v in ipairs(views) do
			v._wuCol = v.Column
			v._wuOrder = v.Card.LayoutOrder
		end
		local orderMap = {}
		for i, m in ipairs(tab.Modules or {}) do orderMap[m] = i end
		local list = {}
		for _, v in ipairs(views) do list[#list + 1] = v end
		table.sort(list, function(a, b)
			local ia = orderMap[a.Module] or 9999
			local ib = orderMap[b.Module] or 9999
			if ia ~= ib then return ia < ib end
			return (a._wuOrder or 0) < (b._wuOrder or 0)
		end)
		for i, v in ipairs(list) do
			v.Column = 1
			v.Card.Parent = cols[1]
			v.Card.LayoutOrder = i
		end
		cols[1].Size = UDim2.fromScale(1, 1)
		cols[1].Position = UDim2.new()
		cols[2].Visible = false
	else
		cols[1].Size = UDim2.new(0.5, -5, 1, 0)
		cols[1].Position = UDim2.new()
		cols[2].Size = UDim2.new(0.5, -5, 1, 0)
		cols[2].Position = UDim2.new(0.5, 5, 0, 0)
		cols[2].Visible = true
		for _, v in ipairs(views) do
			local target = v._wuCol or 1
			v.Column = target
			v.Card.Parent = cols[target]
			v.Card.LayoutOrder = v._wuOrder or 10000
		end
	end
end

function Main.adaptiveColumns(force)
	local w = Main.window
	if not w then return end
	local count = Main.adaptiveCount()
	if not force and Main._colCount == count then return end
	Main._colCount = count
	for _, tab in ipairs(w.Tabs or {}) do
		if tab.WuAdaptive then pcall(Main.applyPageColumns, tab, count) end
	end
end

-- ---------- 2.6.x：多语言（中文 / 英语 / 泰语 / 越语 / 日语 / 韩语 / 文言文） ----------
Main.langs = {
	{ id = "zh", name = "中文" },
	{ id = "en", name = "English" },
	{ id = "th", name = "ไทย" },
	{ id = "vi", name = "Tiếng Việt" },
	{ id = "ja", name = "日本語" },
	{ id = "ko", name = "한국어" },
	{ id = "wy", name = "文言文" },
}
Main.lang = "zh"
Main.langItems = {}
Main.langDict = {}
-- 2.6.x：界面文案多语言字典（键为中文原文；@xxx 为长段落）
Main.langDict = {}
Main.langDict["en"] = {
  ["欢迎"] = "Welcome",
  ["基础功能"] = "Basic",
  ["移动功能"] = "Movement",
  ["视觉"] = "Visuals",
  ["战斗"] = "Combat",
  ["自动化"] = "Automation",
  ["实用工具"] = "Utilities",
  ["服务器"] = "Server",
  ["独立项目"] = "Standalone",
  ["游戏脚本"] = "Game Scripts",
  ["其他功能"] = "Others",
  ["关于"] = "About",
  ["我的"] = "Profile",
  ["欢迎来到 巫 script"] = "Welcome to 巫 script",
  ["关于 巫 script"] = "About 巫 script",
  ["功能一览"] = "Features",
  ["使用提示"] = "Tips",
  ["更新说明"] = "Changelog",
  ["2.6.3 更新"] = "2.6.3 Update",
  ["联系方式"] = "Contact",
  ["作者"] = "Author",
  ["Roblox 账号"] = "Roblox account",
  ["复制 QQ"] = "Copy QQ",
  ["复制 Roblox 账号"] = "Copy Roblox",
  ["复制全部"] = "Copy all",
  ["3D 形象"] = "3D Avatar",
  ["当前查看"] = "Viewing",
  ["状态"] = "Status",
  ["正在玩"] = "Playing",
  ["加入游戏"] = "Join game",
  ["看主页"] = "Profile",
  ["复制名字"] = "Copy name",
  ["查看我的形象"] = "View my avatar",
  ["我的资料"] = "My profile",
  ["显示名称"] = "Display name",
  ["用户名"] = "Username",
  ["账号年龄"] = "Account age",
  ["好友数量"] = "Friends",
  ["当前游戏"] = "Current game",
  ["复制资料"] = "Copy profile",
  ["刷新"] = "Refresh",
  ["好友"] = "Friends",
  ["好友列表"] = "Friend list",
  ["暂无好友数据"] = "No friends yet",
  ["刷新好友"] = "Refresh friends",
  ["控制"] = "Control",
  ["未初始化"] = "Not started",
  ["一键启动"] = "Start all",
  ["停止功能"] = "Stop all",
  ["液态玻璃增强"] = "Liquid Glass",
  ["信息"] = "Info",
  ["快捷键"] = "Hotkey",
  ["复制联系方式"] = "Copy contact",
  ["账号"] = "Account",
  ["重置卡密"] = "Reset key",
  ["卸载脚本"] = "Unload script",
  ["更多界面动画"] = "More animations",
  ["背景图"] = "Background",
  ["字号缩放"] = "Text scale",
  ["加粗字体"] = "Bold text",
  ["音效音量"] = "SFX volume",
  ["像素字体"] = "Pixel font",
  ["@about"] = "Welcome to 巫 script — an all-in-one Roblox toolkit built on OasisUI. 9 themes, adjustable font, transparency, radius and animation speed; every module is off by default and can be enabled when needed.",
  ["@features"] = "55+ features across 10 categories: Basic, Movement, Visuals, Combat, Automation, Utilities, Server, Standalone and Game Scripts. Every module is natively rewritten and tested; modules with settings expand extra options.",
  ["@tips"] = "Press RightShift to show / hide the window, or tap the floating ball. In Settings you can switch 9 themes and fonts (including the pixel font) and tune transparency, radius and animation speed; your layout is saved automatically in the WuScript folder.",
  ["@update"] = "2.6.3: welcome page pinned on top and opened by default; single-column layout — intro, W Logo, changelog and contact; only the optimized W Logo sticker is kept; new Profile tab (3D avatar / my profile / friends); adaptive columns when resizing; 7 languages and pixel font.",
}
Main.langDict["th"] = {
  ["欢迎"] = "ยินดีต้อนรับ",
  ["基础功能"] = "พื้นฐาน",
  ["移动功能"] = "การเคลื่อนที่",
  ["视觉"] = "ภาพ",
  ["战斗"] = "การต่อสู้",
  ["自动化"] = "อัตโนมัติ",
  ["实用工具"] = "เครื่องมือ",
  ["服务器"] = "เซิร์ฟเวอร์",
  ["独立项目"] = "โมดูลแยก",
  ["游戏脚本"] = "สคริปต์เกม",
  ["其他功能"] = "อื่นๆ",
  ["关于"] = "เกี่ยวกับ",
  ["我的"] = "ของฉัน",
  ["欢迎来到 巫 script"] = "ยินดีต้อนรับสู่ 巫 script",
  ["关于 巫 script"] = "เกี่ยวกับ 巫 script",
  ["功能一览"] = "ฟีเจอร์",
  ["使用提示"] = "คำแนะนำ",
  ["更新说明"] = "บันทึกการอัปเดต",
  ["2.6.3 更新"] = "อัปเดต 2.6.3",
  ["联系方式"] = "ติดต่อ",
  ["作者"] = "ผู้พัฒนา",
  ["Roblox 账号"] = "บัญชี Roblox",
  ["复制 QQ"] = "คัดลอก QQ",
  ["复制 Roblox 账号"] = "คัดลอก Roblox",
  ["复制全部"] = "คัดลอกทั้งหมด",
  ["3D 形象"] = "ร่าง 3D",
  ["当前查看"] = "กำลังดู",
  ["状态"] = "สถานะ",
  ["正在玩"] = "กำลังเล่น",
  ["加入游戏"] = "เข้าร่วมเกม",
  ["看主页"] = "โปรไฟล์",
  ["复制名字"] = "คัดลอกชื่อ",
  ["查看我的形象"] = "ดูร่างของฉัน",
  ["我的资料"] = "ข้อมูลของฉัน",
  ["显示名称"] = "ชื่อที่แสดง",
  ["用户名"] = "ชื่อผู้ใช้",
  ["账号年龄"] = "อายุบัญชี",
  ["好友数量"] = "จำนวนเพื่อน",
  ["当前游戏"] = "เกมปัจจุบัน",
  ["复制资料"] = "คัดลอกข้อมูล",
  ["刷新"] = "รีเฟรช",
  ["好友"] = "เพื่อน",
  ["好友列表"] = "รายชื่อเพื่อน",
  ["暂无好友数据"] = "ยังไม่มีเพื่อน",
  ["刷新好友"] = "รีเฟรชเพื่อน",
  ["控制"] = "ควบคุม",
  ["未初始化"] = "ยังไม่เริ่ม",
  ["一键启动"] = "เริ่มทั้งหมด",
  ["停止功能"] = "หยุดทั้งหมด",
  ["液态玻璃增强"] = "Liquid Glass",
  ["信息"] = "ข้อมูล",
  ["快捷键"] = "ปุ่มลัด",
  ["复制联系方式"] = "คัดลอกช่องทางติดต่อ",
  ["账号"] = "บัญชี",
  ["重置卡密"] = "รีเซ็ตคีย์",
  ["卸载脚本"] = "ถอนสคริปต์",
  ["更多界面动画"] = "แอนิเมชันเพิ่มเติม",
  ["背景图"] = "ภาพพื้นหลัง",
  ["字号缩放"] = "ขนาดตัวอักษร",
  ["加粗字体"] = "ตัวหนา",
  ["音效音量"] = "ระดับเสียง",
  ["像素字体"] = "ฟอนต์พิกเซล",
  ["@about"] = "ยินดีต้อนรับสู่ 巫 script — เครื่องมือ Roblox แบบครบวงจรที่สร้างบน OasisUI มี 9 ธีม ปรับฟอนต์ ความโปร่งใส มุมโค้ง และความเร็วแอนิเมชันได้ ทุกโมดูลปิดไว้โดยค่าเริ่มต้น เปิดเมื่อต้องการ",
  ["@features"] = "ฟีเจอร์ 55+ รายการใน 10 หมวด: พื้นฐาน การเคลื่อนที่ ภาพ การต่อสู้ อัตโนมัติ เครื่องมือ เซิร์ฟเวอร์ โมดูลแยก และสคริปต์เกม ทุกโมดูลเขียนใหม่และทดสอบแล้ว โมดูลที่มีการตั้งค่าจะแสดงตัวเลือกเพิ่มเติม",
  ["@tips"] = "กด RightShift เพื่อแสดง/ซ่อนหน้าต่าง หรือแตะลูกกลมลอย ในหน้าตั้งค่าสามารถสลับ 9 ธีมและฟอนต์ (รวมฟอนต์พิกเซล) ปรับความโปร่งใส มุมโค้ง และความเร็วแอนิเมชัน การตั้งค่าจะบันทึกอัตโนมัติในโฟลเดอร์ WuScript",
  ["@update"] = "2.6.3: หน้าแรกอยู่บนสุดและเปิดอัตโนมัติ เลย์เอาต์คอลัมน์เดียว: แนะนำ → โลโก้ W → อัปเดตและติดต่อ เก็บเฉพาะสติกเกอร์ W Logo; เพิ่มแท็บของฉัน (ร่าง 3D / ข้อมูล / เพื่อน); คอลัมน์ปรับตามขนาดหน้าต่าง; 7 ภาษาและฟอนต์พิกเซล",
}
Main.langDict["vi"] = {
  ["欢迎"] = "Chào mừng",
  ["基础功能"] = "Cơ bản",
  ["移动功能"] = "Di chuyển",
  ["视觉"] = "Hình ảnh",
  ["战斗"] = "Chiến đấu",
  ["自动化"] = "Tự động",
  ["实用工具"] = "Tiện ích",
  ["服务器"] = "Máy chủ",
  ["独立项目"] = "Dự án riêng",
  ["游戏脚本"] = "Script game",
  ["其他功能"] = "Khác",
  ["关于"] = "Giới thiệu",
  ["我的"] = "Của tôi",
  ["欢迎来到 巫 script"] = "Chào mừng đến 巫 script",
  ["关于 巫 script"] = "Giới thiệu 巫 script",
  ["功能一览"] = "Tính năng",
  ["使用提示"] = "Hướng dẫn",
  ["更新说明"] = "Cập nhật",
  ["2.6.3 更新"] = "Cập nhật 2.6.3",
  ["联系方式"] = "Liên hệ",
  ["作者"] = "Tác giả",
  ["Roblox 账号"] = "Tài khoản Roblox",
  ["复制 QQ"] = "Sao chép QQ",
  ["复制 Roblox 账号"] = "Sao chép Roblox",
  ["复制全部"] = "Sao chép tất cả",
  ["3D 形象"] = "Hình ảnh 3D",
  ["当前查看"] = "Đang xem",
  ["状态"] = "Trạng thái",
  ["正在玩"] = "Đang chơi",
  ["加入游戏"] = "Vào game",
  ["看主页"] = "Trang cá nhân",
  ["复制名字"] = "Sao chép tên",
  ["查看我的形象"] = "Xem hình ảnh của tôi",
  ["我的资料"] = "Thông tin của tôi",
  ["显示名称"] = "Tên hiển thị",
  ["用户名"] = "Tên đăng nhập",
  ["账号年龄"] = "Tuổi tài khoản",
  ["好友数量"] = "Số bạn bè",
  ["当前游戏"] = "Game hiện tại",
  ["复制资料"] = "Sao chép thông tin",
  ["刷新"] = "Làm mới",
  ["好友"] = "Bạn bè",
  ["好友列表"] = "Danh sách bạn bè",
  ["暂无好友数据"] = "Chưa có bạn bè",
  ["刷新好友"] = "Làm mới bạn bè",
  ["控制"] = "Điều khiển",
  ["未初始化"] = "Chưa khởi động",
  ["一键启动"] = "Bật tất cả",
  ["停止功能"] = "Tắt tất cả",
  ["液态玻璃增强"] = "Liquid Glass",
  ["信息"] = "Thông tin",
  ["快捷键"] = "Phím tắt",
  ["复制联系方式"] = "Sao chép liên hệ",
  ["账号"] = "Tài khoản",
  ["重置卡密"] = "Đặt lại mã",
  ["卸载脚本"] = "Gỡ script",
  ["更多界面动画"] = "Thêm hiệu ứng",
  ["背景图"] = "Ảnh nền",
  ["字号缩放"] = "Cỡ chữ",
  ["加粗字体"] = "Chữ đậm",
  ["音效音量"] = "Âm lượng",
  ["像素字体"] = "Phông pixel",
  ["@about"] = "Chào mừng đến 巫 script — bộ công cụ Roblox tất cả trong một dựa trên OasisUI. 9 chủ đề, tùy chỉnh phông chữ, độ trong suốt, bo góc và tốc độ hoạt ảnh; mọi mô-đun mặc định tắt, bật khi cần.",
  ["@features"] = "55+ tính năng trong 10 nhóm: Cơ bản, Di chuyển, Hình ảnh, Chiến đấu, Tự động, Tiện ích, Máy chủ, Dự án riêng và Script game. Mọi mô-đun đều được viết lại và kiểm thử; mô-đun có cài đặt sẽ mở thêm tùy chọn.",
  ["@tips"] = "Nhấn RightShift để ẩn/hiện cửa sổ, hoặc chạm quả bóng nổi. Trong Cài đặt có thể đổi 9 chủ đề và phông chữ (gồm phông pixel), chỉnh độ trong suốt, bo góc và tốc độ hoạt ảnh; cấu hình tự lưu vào thư mục WuScript.",
  ["@update"] = "2.6.3: trang chào mừng đặt trên cùng và mở mặc định; bố cục một cột — giới thiệu, W Logo, cập nhật và liên hệ; chỉ giữ sticker W Logo đã tối ưu; thêm tab Của tôi (3D / thông tin / bạn bè); cột tự thích ứng khi đổi kích thước; 7 ngôn ngữ và phông pixel.",
}
Main.langDict["ja"] = {
  ["欢迎"] = "ホーム",
  ["基础功能"] = "基本機能",
  ["移动功能"] = "移動",
  ["视觉"] = "視覚",
  ["战斗"] = "戦闘",
  ["自动化"] = "自動化",
  ["实用工具"] = "ツール",
  ["服务器"] = "サーバー",
  ["独立项目"] = "独立項目",
  ["游戏脚本"] = "ゲームスクリプト",
  ["其他功能"] = "その他",
  ["关于"] = "概要",
  ["我的"] = "マイページ",
  ["欢迎来到 巫 script"] = "巫 script へようこそ",
  ["关于 巫 script"] = "巫 script について",
  ["功能一览"] = "機能一覧",
  ["使用提示"] = "使い方",
  ["更新说明"] = "更新履歴",
  ["2.6.3 更新"] = "2.6.3 更新",
  ["联系方式"] = "お問い合わせ",
  ["作者"] = "作者",
  ["Roblox 账号"] = "Roblox アカウント",
  ["复制 QQ"] = "QQ をコピー",
  ["复制 Roblox 账号"] = "Roblox をコピー",
  ["复制全部"] = "すべてコピー",
  ["3D 形象"] = "3D アバター",
  ["当前查看"] = "表示中",
  ["状态"] = "状態",
  ["正在玩"] = "プレイ中",
  ["加入游戏"] = "ゲームに参加",
  ["看主页"] = "プロフィール",
  ["复制名字"] = "名前をコピー",
  ["查看我的形象"] = "自分のアバターを見る",
  ["我的资料"] = "マイプロフィール",
  ["显示名称"] = "表示名",
  ["用户名"] = "ユーザー名",
  ["账号年龄"] = "アカウント年齢",
  ["好友数量"] = "フレンド数",
  ["当前游戏"] = "現在のゲーム",
  ["复制资料"] = "プロフィールをコピー",
  ["刷新"] = "更新",
  ["好友"] = "フレンド",
  ["好友列表"] = "フレンドリスト",
  ["暂无好友数据"] = "フレンドがいません",
  ["刷新好友"] = "フレンドを更新",
  ["控制"] = "コントロール",
  ["未初始化"] = "未初期化",
  ["一键启动"] = "すべて開始",
  ["停止功能"] = "すべて停止",
  ["液态玻璃增强"] = "Liquid Glass",
  ["信息"] = "情報",
  ["快捷键"] = "ショートカット",
  ["复制联系方式"] = "連絡先をコピー",
  ["账号"] = "アカウント",
  ["重置卡密"] = "キーをリセット",
  ["卸载脚本"] = "スクリプトを終了",
  ["更多界面动画"] = "アニメーション追加",
  ["背景图"] = "背景画像",
  ["字号缩放"] = "文字サイズ",
  ["加粗字体"] = "太字",
  ["音效音量"] = "効果音の音量",
  ["像素字体"] = "ピクセルフォント",
  ["@about"] = "巫 script へようこそ — OasisUI をベースにした Roblox のオールインワンツールです。9 種類のテーマ、フォント・透明度・角丸・アニメーション速度を調整可能。すべてのモジュールは初期状態でオフ、必要な時にオンにできます。",
  ["@features"] = "10 カテゴリ・55 以上の機能を搭載：基本、移動、視覚、戦闘、自動化、ツール、サーバー、独立項目、ゲームスクリプト。すべてのモジュールはネイティブに書き直しテスト済み。設定のあるモジュールは追加オプションを展開します。",
  ["@tips"] = "RightShift でウィンドウを表示/非表示、または画面上のフローティングボールをタップ。設定で 9 テーマとフォント（ピクセルフォント含む）を切替、透明度・角丸・アニメーション速度を調整できます。設定は WuScript フォルダに自動保存されます。",
  ["@update"] = "2.6.3: ホームを最上部に固定し起動時に表示。単一カラム構成（紹介 → W ロゴ → 更新・連絡先）。最適化した W ロゴステッカーのみ残しました。「マイページ」タブ（3D アバター / プロフィール / フレンド）を追加。ウィンドウの大きさで列数が自動調整。7 言語とピクセルフォントに対応。",
}
Main.langDict["ko"] = {
  ["欢迎"] = "환영",
  ["基础功能"] = "기본 기능",
  ["移动功能"] = "이동",
  ["视觉"] = "시각",
  ["战斗"] = "전투",
  ["自动化"] = "자동화",
  ["实用工具"] = "유틸리티",
  ["服务器"] = "서버",
  ["独立项目"] = "독립 프로젝트",
  ["游戏脚本"] = "게임 스크립트",
  ["其他功能"] = "기타",
  ["关于"] = "정보",
  ["我的"] = "내 정보",
  ["欢迎来到 巫 script"] = "巫 script에 오신 것을 환영합니다",
  ["关于 巫 script"] = "巫 script 소개",
  ["功能一览"] = "기능 목록",
  ["使用提示"] = "사용 팁",
  ["更新说明"] = "업데이트 내역",
  ["2.6.3 更新"] = "2.6.3 업데이트",
  ["联系方式"] = "연락처",
  ["作者"] = "제작자",
  ["Roblox 账号"] = "Roblox 계정",
  ["复制 QQ"] = "QQ 복사",
  ["复制 Roblox 账号"] = "Roblox 복사",
  ["复制全部"] = "전체 복사",
  ["3D 形象"] = "3D 아바타",
  ["当前查看"] = "현재 보기",
  ["状态"] = "상태",
  ["正在玩"] = "플레이 중",
  ["加入游戏"] = "게임 참가",
  ["看主页"] = "프로필",
  ["复制名字"] = "이름 복사",
  ["查看我的形象"] = "내 아바타 보기",
  ["我的资料"] = "내 정보",
  ["显示名称"] = "표시 이름",
  ["用户名"] = "사용자 이름",
  ["账号年龄"] = "계정 나이",
  ["好友数量"] = "친구 수",
  ["当前游戏"] = "현재 게임",
  ["复制资料"] = "정보 복사",
  ["刷新"] = "새로고침",
  ["好友"] = "친구",
  ["好友列表"] = "친구 목록",
  ["暂无好友数据"] = "친구가 없습니다",
  ["刷新好友"] = "친구 새로고침",
  ["控制"] = "제어",
  ["未初始化"] = "초기화 안 됨",
  ["一键启动"] = "모두 시작",
  ["停止功能"] = "모두 중지",
  ["液态玻璃增强"] = "Liquid Glass",
  ["信息"] = "정보",
  ["快捷键"] = "단축키",
  ["复制联系方式"] = "연락처 복사",
  ["账号"] = "계정",
  ["重置卡密"] = "키 초기화",
  ["卸载脚本"] = "스크립트 제거",
  ["更多界面动画"] = "애니메이션 추가",
  ["背景图"] = "배경 이미지",
  ["字号缩放"] = "글자 크기",
  ["加粗字体"] = "굵게",
  ["音效音量"] = "효과음 볼륨",
  ["像素字体"] = "픽셀 폰트",
  ["@about"] = "巫 script에 오신 것을 환영합니다 — OasisUI 기반의 Roblox 올인원 도구입니다. 9가지 테마, 글꼴·투명도·모서리·애니메이션 속도 조절 가능; 모든 모듈은 기본적으로 꺼져 있으며 필요할 때 켜면 됩니다.",
  ["@features"] = "10개 카테고리 55개 이상 기능: 기본, 이동, 시각, 전투, 자동화, 유틸리티, 서버, 독립 프로젝트, 게임 스크립트. 모든 모듈은 네이티브로 재작성·검증되었고 설정이 있는 모듈은 추가 옵션을 펼칩니다.",
  ["@tips"] = "RightShift로 창을 표시/숨기거나 화면의 플로팅 볼을 탭하세요. 설정에서 9가지 테마와 글꼴(픽셀 글꼴 포함)을 바꾸고 투명도·모서리·애니메이션 속도를 조절할 수 있으며, 설정은 WuScript 폴더에 자동 저장됩니다.",
  ["@update"] = "2.6.3: 환영 페이지를 최상단에 고정하고 기본으로 열기; 단일 컬럼 레이아웃 — 소개 → W 로고 → 업데이트·연락처; 최적화된 W 로고 스티커만 유지; '내 정보' 탭 추가(3D 아바타 / 내 정보 / 친구); 창 크기에 따라 컬럼 자동 조절; 7개 언어와 픽셀 글꼴 지원.",
}
Main.langDict["wy"] = {
  ["欢迎"] = "迎",
  ["基础功能"] = "基本",
  ["移动功能"] = "行動",
  ["视觉"] = "觀視",
  ["战斗"] = "戰",
  ["自动化"] = "自動",
  ["实用工具"] = "器用",
  ["服务器"] = "伺服",
  ["独立项目"] = "獨立",
  ["游戏脚本"] = "遊本",
  ["其他功能"] = "雜項",
  ["关于"] = "關於",
  ["我的"] = "吾身",
  ["欢迎来到 巫 script"] = "歡迎至 巫 script",
  ["关于 巫 script"] = "論 巫 script",
  ["功能一览"] = "功能總覽",
  ["使用提示"] = "使用要訣",
  ["更新说明"] = "更新記",
  ["2.6.3 更新"] = "2.6.3 更新",
  ["联系方式"] = "聯絡",
  ["作者"] = "作者",
  ["Roblox 账号"] = "Roblox 帳號",
  ["复制 QQ"] = "複製 QQ",
  ["复制 Roblox 账号"] = "複製 Roblox",
  ["复制全部"] = "盡複製",
  ["3D 形象"] = "三維形像",
  ["当前查看"] = "今觀",
  ["状态"] = "狀態",
  ["正在玩"] = "今遊",
  ["加入游戏"] = "入其戲",
  ["看主页"] = "閱其主頁",
  ["复制名字"] = "複製其名",
  ["查看我的形象"] = "觀吾形像",
  ["我的资料"] = "吾之資料",
  ["显示名称"] = "顯示名",
  ["用户名"] = "用戶名",
  ["账号年龄"] = "帳齡",
  ["好友数量"] = "友數",
  ["当前游戏"] = "今遊之戲",
  ["复制资料"] = "複製資料",
  ["刷新"] = "更之",
  ["好友"] = "友朋",
  ["好友列表"] = "友朋錄",
  ["暂无好友数据"] = "未有友朋",
  ["刷新好友"] = "更新友朋",
  ["控制"] = "操縱",
  ["未初始化"] = "未始",
  ["一键启动"] = "一鍵皆啟",
  ["停止功能"] = "皆止",
  ["液态玻璃增强"] = "琉璃之效",
  ["信息"] = "訊息",
  ["快捷键"] = "快捷鍵",
  ["复制联系方式"] = "複製聯絡",
  ["账号"] = "帳號",
  ["重置卡密"] = "重置密鑰",
  ["卸载脚本"] = "卸載腳本",
  ["更多界面动画"] = "增動畫",
  ["背景图"] = "背景圖",
  ["字号缩放"] = "字之大小",
  ["加粗字体"] = "粗體",
  ["音效音量"] = "音之大小",
  ["像素字体"] = "像素字體",
  ["@about"] = "歡迎使用 巫 script，乃 Roblox 一體之器也。其面基於 OasisUI，備九套主題，字體、通透、圓角、動速皆可自調；諸功能模組皆默閉，需時而啟，安危可握。",
  ["@features"] = "腳本內置五十五餘功能，分十類：基本、行動、觀視、戰、自動、器用、伺服、獨立、遊戲腳本。每項皆重寫而實測，帶設置者展其可調之參。",
  ["@tips"] = "按 RightShift 以顯隱主窗，亦可點屏上懸球以開。設置中可易九套主題與字體（含像素字），調通透、圓角、動速；配置自存於 WuScript 之冊。",
  ["@update"] = "2.6.3 更新：迎頁居首，開機即見；單列之局：上為介紹，中為 W 徽，下為更新與聯絡；唯留優化之 W 徽貼紙；增「吾身」一頁（三維形像、吾之資料、友朋）；窗之寬窄而列數自應；通七國之語，備像素字體。",
}
Main.langDict["zh"] = {
  ["@about"] = "欢迎使用 巫 script —— 一款面向 Roblox 的一体化辅助工具。界面基于 OasisUI 打造，支持 9 套主题以及字体、透明度、圆角、动画速度自由调节；所有功能模块默认关闭、按需开启，安全可控。",
  ["@features"] = "脚本内置 55+ 个功能，覆盖 10 大分类：基础功能、移动功能、视觉、战斗、自动化、实用工具、服务器、独立项目与游戏脚本。每个功能都经过原生重写与实测，带设置项的功能会展开更多可调参数。",
  ["@tips"] = "按 RightShift 显示或隐藏主窗口，也可以点击屏幕上的悬浮球打开界面。设置页可切换 9 套主题和字体（含像素字体），调整透明度、圆角与动画速度；配置自动保存到 WuScript 目录。",
  ["@update"] = "2.6.3 更新：欢迎页置顶并默认打开；单列布局：上方介绍、中间 W Logo、下方更新说明与联系方式；只保留优化后的 W Logo 贴纸；新增「我的」页签（3D 形象 / 我的资料 / 好友）；支持窗口缩放自适应列数、7 种语言与像素字体。",
}

-- 设置页（OasisUI 自带文字）多语言：英文键 → 译文；en 直接用英文
-- 全屏查看
for lang, word in pairs({ en = "Fullscreen", th = "เต็มจอ", vi = "Toàn màn hình", ja = "全画面", ko = "전체 화면", wy = "全屏" }) do
	if Main.langDict[lang] then Main.langDict[lang]["全屏查看"] = word end
end
if Main.langDict["zh"] then Main.langDict["zh"]["全屏查看"] = "全屏查看" end

Main.settingsDict = {}
Main.settingsDict["en"] = {
}
Main.settingsDict["th"] = {
  ["Settings"] = "การตั้งค่า",
  ["Search features"] = "ค้นหาฟีเจอร์",
  ["Favorites"] = "รายการโปรด",
  ["Appearance"] = "รูปลักษณ์",
  ["Preset"] = "ธีมที่ตั้งไว้",
  ["Colours"] = "สี",
  ["Window transparency"] = "ความโปร่งใสหน้าต่าง",
  ["Card transparency"] = "ความโปร่งใสการ์ด",
  ["Field transparency"] = "ความโปร่งใสช่อง",
  ["Corner radius"] = "รัศมีมุมโค้ง",
  ["Font"] = "ฟอนต์",
  ["Screen fit"] = "พอดีหน้าจอ",
  ["Scale"] = "ขนาด",
  ["Animation speed"] = "ความเร็วแอนิเมชัน",
  ["Background gradient"] = "ไล่สีพื้นหลัง",
  ["Animated title"] = "หัวข้อเคลื่อนไหว",
  ["Background blur"] = "เบลอพื้นหลัง",
  ["Compact sidebar"] = "แถบข้างกะทัดรัด",
  ["Card descriptions"] = "คำอธิบายการ์ด",
  ["Behaviour"] = "พฤติกรรม",
  ["Tooltips"] = "คำใบ้",
  ["Configs"] = "การตั้งค่า",
  ["Config name"] = "ชื่อการตั้งค่า",
  ["Save"] = "บันทึก",
  ["Load"] = "โหลด",
  ["Saved configs"] = "การตั้งค่าที่บันทึก",
  ["Delete"] = "ลบ",
  ["Autoload"] = "โหลดอัตโนมัติ",
  ["Auto save"] = "บันทึกอัตโนมัติ",
  ["Clear"] = "ล้าง",
  ["Export"] = "ส่งออก",
  ["Import"] = "นำเข้า",
  ["Reset"] = "รีเซ็ต",
  ["Theme"] = "ธีม",
  ["Themes"] = "ธีม",
  ["Layout"] = "เลย์เอาต์",
  ["Menu"] = "เมนู",
  ["Notifications"] = "การแจ้งเตือน",
  ["Watermark"] = "ลายน้ำ",
  ["Keybind list"] = "รายการปุ่มลัด",
  ["Confirm"] = "ยืนยัน",
  ["Cancel"] = "ยกเลิก",
  ["Close"] = "ปิด",
  ["On"] = "เปิด",
  ["Off"] = "ปิด",
  ["Profile"] = "โปรไฟล์",
  ["Keep"] = "คงไว้",
}
Main.settingsDict["vi"] = {
  ["Settings"] = "Cài đặt",
  ["Search features"] = "Tìm tính năng",
  ["Favorites"] = "Yêu thích",
  ["Appearance"] = "Giao diện",
  ["Preset"] = "Bộ màu",
  ["Colours"] = "Màu sắc",
  ["Window transparency"] = "Độ trong suốt cửa sổ",
  ["Card transparency"] = "Độ trong suốt thẻ",
  ["Field transparency"] = "Độ trong suốt ô nhập",
  ["Corner radius"] = "Bo góc",
  ["Font"] = "Phông chữ",
  ["Screen fit"] = "Vừa màn hình",
  ["Scale"] = "Tỷ lệ",
  ["Animation speed"] = "Tốc độ hoạt ảnh",
  ["Background gradient"] = "Gradient nền",
  ["Animated title"] = "Tiêu đề động",
  ["Background blur"] = "Làm mờ nền",
  ["Compact sidebar"] = "Thanh bên gọn",
  ["Card descriptions"] = "Mô tả thẻ",
  ["Behaviour"] = "Hành vi",
  ["Tooltips"] = "Chú thích",
  ["Configs"] = "Cấu hình",
  ["Config name"] = "Tên cấu hình",
  ["Save"] = "Lưu",
  ["Load"] = "Tải",
  ["Saved configs"] = "Cấu hình đã lưu",
  ["Delete"] = "Xóa",
  ["Autoload"] = "Tự động tải",
  ["Auto save"] = "Tự động lưu",
  ["Clear"] = "Xóa hết",
  ["Export"] = "Xuất",
  ["Import"] = "Nhập",
  ["Reset"] = "Đặt lại",
  ["Theme"] = "Chủ đề",
  ["Themes"] = "Chủ đề",
  ["Layout"] = "Bố cục",
  ["Menu"] = "Menu",
  ["Notifications"] = "Thông báo",
  ["Watermark"] = "Dấu chìm",
  ["Keybind list"] = "Danh sách phím tắt",
  ["Confirm"] = "Xác nhận",
  ["Cancel"] = "Hủy",
  ["Close"] = "Đóng",
  ["On"] = "Bật",
  ["Off"] = "Tắt",
  ["Profile"] = "Trang cá nhân",
  ["Keep"] = "Giữ",
}
Main.settingsDict["ja"] = {
  ["Settings"] = "設定",
  ["Search features"] = "機能を検索",
  ["Favorites"] = "お気に入り",
  ["Appearance"] = "外観",
  ["Preset"] = "プリセット",
  ["Colours"] = "配色",
  ["Window transparency"] = "ウィンドウの透明度",
  ["Card transparency"] = "カードの透明度",
  ["Field transparency"] = "入力欄の透明度",
  ["Corner radius"] = "角の丸み",
  ["Font"] = "フォント",
  ["Screen fit"] = "画面に合わせる",
  ["Scale"] = "拡大率",
  ["Animation speed"] = "アニメーション速度",
  ["Background gradient"] = "背景グラデーション",
  ["Animated title"] = "タイトルの動き",
  ["Background blur"] = "背景ブラー",
  ["Compact sidebar"] = "サイドバーを小さく",
  ["Card descriptions"] = "カードの説明",
  ["Behaviour"] = "動作",
  ["Tooltips"] = "ツールチップ",
  ["Configs"] = "設定ファイル",
  ["Config name"] = "設定名",
  ["Save"] = "保存",
  ["Load"] = "読み込み",
  ["Saved configs"] = "保存済み設定",
  ["Delete"] = "削除",
  ["Autoload"] = "自動読み込み",
  ["Auto save"] = "自動保存",
  ["Clear"] = "クリア",
  ["Export"] = "エクスポート",
  ["Import"] = "インポート",
  ["Reset"] = "リセット",
  ["Theme"] = "テーマ",
  ["Themes"] = "テーマ",
  ["Layout"] = "レイアウト",
  ["Menu"] = "メニュー",
  ["Notifications"] = "通知",
  ["Watermark"] = "ウォーターマーク",
  ["Keybind list"] = "キー一覧",
  ["Confirm"] = "確認",
  ["Cancel"] = "キャンセル",
  ["Close"] = "閉じる",
  ["On"] = "オン",
  ["Off"] = "オフ",
  ["Profile"] = "プロフィール",
  ["Keep"] = "保持",
}
Main.settingsDict["ko"] = {
  ["Settings"] = "설정",
  ["Search features"] = "기능 검색",
  ["Favorites"] = "즐겨찾기",
  ["Appearance"] = "외관",
  ["Preset"] = "프리셋",
  ["Colours"] = "색상",
  ["Window transparency"] = "창 투명도",
  ["Card transparency"] = "카드 투명도",
  ["Field transparency"] = "입력란 투명도",
  ["Corner radius"] = "모서리 반경",
  ["Font"] = "글꼴",
  ["Screen fit"] = "화면 맞춤",
  ["Scale"] = "배율",
  ["Animation speed"] = "애니메이션 속도",
  ["Background gradient"] = "배경 그라디언트",
  ["Animated title"] = "제목 애니메이션",
  ["Background blur"] = "배경 흐림",
  ["Compact sidebar"] = "사이드바 축소",
  ["Card descriptions"] = "카드 설명",
  ["Behaviour"] = "동작",
  ["Tooltips"] = "툴팁",
  ["Configs"] = "설정 파일",
  ["Config name"] = "설정 이름",
  ["Save"] = "저장",
  ["Load"] = "불러오기",
  ["Saved configs"] = "저장된 설정",
  ["Delete"] = "삭제",
  ["Autoload"] = "자동 불러오기",
  ["Auto save"] = "자동 저장",
  ["Clear"] = "지우기",
  ["Export"] = "내보내기",
  ["Import"] = "가져오기",
  ["Reset"] = "초기화",
  ["Theme"] = "테마",
  ["Themes"] = "테마",
  ["Layout"] = "레이아웃",
  ["Menu"] = "메뉴",
  ["Notifications"] = "알림",
  ["Watermark"] = "워터마크",
  ["Keybind list"] = "단축키 목록",
  ["Confirm"] = "확인",
  ["Cancel"] = "취소",
  ["Close"] = "닫기",
  ["On"] = "켜기",
  ["Off"] = "끄기",
  ["Profile"] = "프로필",
  ["Keep"] = "유지",
}
Main.settingsDict["wy"] = {
  ["Settings"] = "設置",
  ["Search features"] = "搜功能",
  ["Favorites"] = "所好",
  ["Appearance"] = "外觀",
  ["Preset"] = "預設",
  ["Colours"] = "配色",
  ["Window transparency"] = "窗之通透",
  ["Card transparency"] = "卡之通透",
  ["Field transparency"] = "欄之通透",
  ["Corner radius"] = "圓角",
  ["Font"] = "字體",
  ["Screen fit"] = "適屏",
  ["Scale"] = "縮放",
  ["Animation speed"] = "動速",
  ["Background gradient"] = "背景漸變",
  ["Animated title"] = "動題",
  ["Background blur"] = "背景模糊",
  ["Compact sidebar"] = "窄欄",
  ["Card descriptions"] = "卡之述",
  ["Behaviour"] = "行為",
  ["Tooltips"] = "提示",
  ["Configs"] = "配置",
  ["Config name"] = "配置名",
  ["Save"] = "存",
  ["Load"] = "載",
  ["Saved configs"] = "已存配置",
  ["Delete"] = "刪",
  ["Autoload"] = "自載",
  ["Auto save"] = "自存",
  ["Clear"] = "清",
  ["Export"] = "匯出",
  ["Import"] = "匯入",
  ["Reset"] = "重置",
  ["Theme"] = "主題",
  ["Themes"] = "主題",
  ["Layout"] = "佈局",
  ["Menu"] = "選單",
  ["Notifications"] = "通知",
  ["Watermark"] = "水印",
  ["Keybind list"] = "快捷鍵錄",
  ["Confirm"] = "確認",
  ["Cancel"] = "取消",
  ["Close"] = "閉",
  ["On"] = "開",
  ["Off"] = "關",
  ["Profile"] = "個人資料",
  ["Keep"] = "持",
}
Main.oasisI18nByLang = {}

-- 2.6.x：功能名多语言字典
Main.featDict = {}
Main.featDict["en"] = {
  ["行走速度"] = "Walk Speed",
  ["跳跃高度"] = "Jump Height",
  ["重力"] = "Gravity",
  ["视野 FOV"] = "FOV",
  ["最大缩放"] = "Max Zoom",
  ["俄罗斯比例"] = "Russia Stretch",
  ["恢复默认属性"] = "Reset Defaults",
  ["物理加速"] = "Physics Speed",
  ["高跳"] = "High Jump",
  ["无限跳"] = "Infinite Jump",
  ["穿墙"] = "Noclip",
  ["飞行"] = "Fly",
  ["巫墙跳"] = "Wu Wall Hop",
  ["全亮"] = "Fullbright",
  ["无雾"] = "No Fog",
  ["夜视"] = "Night Vision",
  ["清除画面特效"] = "Clear Effects",
  ["FPS 上限"] = "FPS Cap",
  ["帧率优化"] = "FPS Boost",
  ["帧率与 Ping 显示"] = "FPS & Ping Display",
  ["显示时间"] = "Clock",
  ["反挂机"] = "Anti-AFK",
  ["自动互动"] = "Auto Interact",
  ["快速互动"] = "Fast Interact",
  ["指定玩家进入时离开"] = "Leave on Player Join",
  ["人数达标时离开"] = "Leave at Player Count",
  ["点击传送工具"] = "Click Teleport",
  ["玩家进出提示"] = "Join/Leave Alerts",
  ["发送聊天"] = "Send Chat",
  ["目标玩家"] = "Target Player",
  ["甩飞选中"] = "Fling Selected",
  ["甩飞全部"] = "Fling All",
  ["观战玩家"] = "Spectate Player",
  ["取消观战"] = "Stop Spectating",
  ["传送到玩家"] = "Teleport to Player",
  ["拉玩家过来"] = "Bring Player",
  ["循环传送"] = "Loop Teleport",
  ["F3X建造工具"] = "F3X Builder",
  ["FE变身中心"] = "FE Morph Center",
  ["动画中心"] = "Animation Center",
  ["死亡笔记"] = "Death Note",
  ["虚拟键盘1"] = "Virtual Keyboard 1",
  ["虚拟键盘2"] = "Virtual Keyboard 2",
  ["Hitbox扩展器"] = "Hitbox Expander",
  ["假卡顿"] = "Fake Lag",
  ["爬墙"] = "Wall Climb",
  ["物体起飞"] = "Launch Objects",
  ["刷道具"] = "Item Spawner",
  ["翻译脚本"] = "Script Translator",
  ["聊天画图"] = "Chat Draw",
  ["隐身"] = "Invisible",
  ["飞车"] = "Flying Car",
  ["服务器信息"] = "Server Info",
  ["复制 JobId"] = "Copy JobId",
  ["复制 PlaceId"] = "Copy PlaceId",
  ["重新加入服务器"] = "Rejoin Server",
  ["离开服务器"] = "Leave Server",
  ["传送到 PlaceId"] = "Teleport to PlaceId",
  ["静默自瞄"] = "Silent Aim",
  ["目标高亮"] = "Highlight Target",
  ["显示目标信息"] = "Target Info",
  ["镜头自瞄"] = "Camera Aim",
  ["外部静默自瞄"] = "External Silent Aim",
  ["外部NPC瞄准"] = "External NPC Aim",
  ["启用透视"] = "Enable ESP",
  ["显示装备"] = "Show Gear",
  ["骨骼透视"] = "Skeleton ESP",
  ["造一部手机"] = "Build a Phone",
  ["破坏布娃娃获得力量"] = "Ragdoll Power",
  ["虫子进化"] = "Bug Evolution",
  ["力量随机生成"] = "Random Power",
  ["钓鱼大师"] = "Fishing Master",
  ["不要停下"] = "Don't Stop",
  ["离开同盟自动刷"] = "Leave Alliance Auto",
}
Main.featDict["th"] = {
  ["行走速度"] = "ความเร็วเดิน",
  ["跳跃高度"] = "ความสูงกระโดด",
  ["重力"] = "แรงโน้มถ่วง",
  ["视野 FOV"] = "มุมมอง FOV",
  ["最大缩放"] = "ซูมสูงสุด",
  ["俄罗斯比例"] = "สัดส่วนรัสเซีย",
  ["恢复默认属性"] = "คืนค่าเริ่มต้น",
  ["物理加速"] = "เร่งฟิสิกส์",
  ["高跳"] = "กระโดดสูง",
  ["无限跳"] = "กระโดดไม่จำกัด",
  ["穿墙"] = "ทะลุกำแพง",
  ["飞行"] = "บิน",
  ["巫墙跳"] = "กระโดดติดผนัง",
  ["全亮"] = "สว่างเต็มที่",
  ["无雾"] = "ไม่มีหมอก",
  ["夜视"] = "มองเห็นในที่มืด",
  ["清除画面特效"] = "ล้างเอฟเฟกต์",
  ["FPS 上限"] = "จำกัด FPS",
  ["帧率优化"] = "เพิ่ม FPS",
  ["帧率与 Ping 显示"] = "แสดง FPS และ Ping",
  ["显示时间"] = "แสดงเวลา",
  ["反挂机"] = "กัน AFK",
  ["自动互动"] = "โต้ตอบอัตโนมัติ",
  ["快速互动"] = "โต้ตอบเร็ว",
  ["指定玩家进入时离开"] = "ออกเมื่อผู้เล่นที่กำหนดเข้า",
  ["人数达标时离开"] = "ออกเมื่อจำนวนถึง",
  ["点击传送工具"] = "คลิกเพื่อวาร์ป",
  ["玩家进出提示"] = "แจ้งเตือนเข้า-ออก",
  ["发送聊天"] = "ส่งแชท",
  ["目标玩家"] = "ผู้เล่นเป้าหมาย",
  ["甩飞选中"] = "ขว้างที่เลือก",
  ["甩飞全部"] = "ขว้างทั้งหมด",
  ["观战玩家"] = "ดูผู้เล่น",
  ["取消观战"] = "หยุดดู",
  ["传送到玩家"] = "วาร์ปไปหาผู้เล่น",
  ["拉玩家过来"] = "ดึงผู้เล่นมา",
  ["循环传送"] = "วาร์ปวนซ้ำ",
  ["F3X建造工具"] = "เครื่องมือสร้าง F3X",
  ["FE变身中心"] = "ศูนย์แปลงร่าง FE",
  ["动画中心"] = "ศูนย์แอนิเมชัน",
  ["死亡笔记"] = "สมุดมรณะ",
  ["虚拟键盘1"] = "คีย์บอร์ดเสมือน 1",
  ["虚拟键盘2"] = "คีย์บอร์ดเสมือน 2",
  ["Hitbox扩展器"] = "ขยายฮิตบ็อกซ์",
  ["假卡顿"] = "แลคหลอก",
  ["爬墙"] = "ปีนผนัง",
  ["物体起飞"] = "ปล่อยวัตถุพุ่ง",
  ["刷道具"] = "เสกไอเทม",
  ["翻译脚本"] = "แปลสคริปต์",
  ["聊天画图"] = "วาดผ่านแชท",
  ["隐身"] = "ล่องหน",
  ["飞车"] = "รถบิน",
  ["服务器信息"] = "ข้อมูลเซิร์ฟเวอร์",
  ["复制 JobId"] = "คัดลอก JobId",
  ["复制 PlaceId"] = "คัดลอก PlaceId",
  ["重新加入服务器"] = "กลับเข้าเซิร์ฟเวอร์",
  ["离开服务器"] = "ออกจากเซิร์ฟเวอร์",
  ["传送到 PlaceId"] = "วาร์ปไป PlaceId",
  ["静默自瞄"] = "เล็งอัตโนมัติเงียบ",
  ["目标高亮"] = "ไฮไลต์เป้าหมาย",
  ["显示目标信息"] = "ข้อมูลเป้าหมาย",
  ["镜头自瞄"] = "กล้องเล็งอัตโนมัติ",
  ["外部静默自瞄"] = "เล็งเงียบภายนอก",
  ["外部NPC瞄准"] = "เล็ง NPC ภายนอก",
  ["启用透视"] = "เปิด ESP",
  ["显示装备"] = "แสดงอุปกรณ์",
  ["骨骼透视"] = "ESP โครงกระดูก",
  ["造一部手机"] = "สร้างโทรศัพท์",
  ["破坏布娃娃获得力量"] = "พลังทำลายแร็กดอลล์",
  ["虫子进化"] = "วิวัฒนาการแมลง",
  ["力量随机生成"] = "พลังสุ่ม",
  ["钓鱼大师"] = "เซียนตกปลา",
  ["不要停下"] = "อย่าหยุด",
  ["离开同盟自动刷"] = "ออกจากพันธมิตรออโต้",
}
Main.featDict["vi"] = {
  ["行走速度"] = "Tốc độ đi",
  ["跳跃高度"] = "Độ cao nhảy",
  ["重力"] = "Trọng lực",
  ["视野 FOV"] = "FOV",
  ["最大缩放"] = "Thu phóng tối đa",
  ["俄罗斯比例"] = "Tỉ lệ Nga",
  ["恢复默认属性"] = "Khôi phục mặc định",
  ["物理加速"] = "Tăng tốc vật lý",
  ["高跳"] = "Nhảy cao",
  ["无限跳"] = "Nhảy vô hạn",
  ["穿墙"] = "Xuyên tường",
  ["飞行"] = "Bay",
  ["巫墙跳"] = "Nhảy tường",
  ["全亮"] = "Sáng toàn bộ",
  ["无雾"] = "Không sương",
  ["夜视"] = "Nhìn đêm",
  ["清除画面特效"] = "Xóa hiệu ứng",
  ["FPS 上限"] = "Giới hạn FPS",
  ["帧率优化"] = "Tăng FPS",
  ["帧率与 Ping 显示"] = "Hiển thị FPS & Ping",
  ["显示时间"] = "Hiển thị giờ",
  ["反挂机"] = "Chống AFK",
  ["自动互动"] = "Tương tác tự động",
  ["快速互动"] = "Tương tác nhanh",
  ["指定玩家进入时离开"] = "Rời khi người chơi vào",
  ["人数达标时离开"] = "Rời khi đủ người",
  ["点击传送工具"] = "Dịch chuyển bằng nhấp",
  ["玩家进出提示"] = "Báo vào/rời",
  ["发送聊天"] = "Gửi chat",
  ["目标玩家"] = "Người chơi mục tiêu",
  ["甩飞选中"] = "Ném người được chọn",
  ["甩飞全部"] = "Ném tất cả",
  ["观战玩家"] = "Xem người chơi",
  ["取消观战"] = "Ngừng xem",
  ["传送到玩家"] = "Dịch chuyển tới người chơi",
  ["拉玩家过来"] = "Kéo người chơi tới",
  ["循环传送"] = "Dịch chuyển lặp",
  ["F3X建造工具"] = "Công cụ xây F3X",
  ["FE变身中心"] = "Trung tâm biến hình FE",
  ["动画中心"] = "Trung tâm hoạt ảnh",
  ["死亡笔记"] = "Sổ tử thần",
  ["虚拟键盘1"] = "Bàn phím ảo 1",
  ["虚拟键盘2"] = "Bàn phím ảo 2",
  ["Hitbox扩展器"] = "Mở rộng Hitbox",
  ["假卡顿"] = "Giả lag",
  ["爬墙"] = "Leo tường",
  ["物体起飞"] = "Phóng vật thể",
  ["刷道具"] = "Tạo vật phẩm",
  ["翻译脚本"] = "Dịch script",
  ["聊天画图"] = "Vẽ qua chat",
  ["隐身"] = "Tàng hình",
  ["飞车"] = "Xe bay",
  ["服务器信息"] = "Thông tin máy chủ",
  ["复制 JobId"] = "Sao chép JobId",
  ["复制 PlaceId"] = "Sao chép PlaceId",
  ["重新加入服务器"] = "Vào lại máy chủ",
  ["离开服务器"] = "Rời máy chủ",
  ["传送到 PlaceId"] = "Dịch chuyển tới PlaceId",
  ["静默自瞄"] = "Ngắm ngầm",
  ["目标高亮"] = "Đánh dấu mục tiêu",
  ["显示目标信息"] = "Thông tin mục tiêu",
  ["镜头自瞄"] = "Ngắm camera",
  ["外部静默自瞄"] = "Ngắm ngầm ngoài",
  ["外部NPC瞄准"] = "Ngắm NPC ngoài",
  ["启用透视"] = "Bật ESP",
  ["显示装备"] = "Hiện trang bị",
  ["骨骼透视"] = "ESP xương",
  ["造一部手机"] = "Chế tạo điện thoại",
  ["破坏布娃娃获得力量"] = "Sức mạnh phá ragdoll",
  ["虫子进化"] = "Tiến hóa côn trùng",
  ["力量随机生成"] = "Sức mạnh ngẫu nhiên",
  ["钓鱼大师"] = "Bậc thầy câu cá",
  ["不要停下"] = "Đừng dừng lại",
  ["离开同盟自动刷"] = "Tự động rời liên minh",
}
Main.featDict["ja"] = {
  ["行走速度"] = "歩行速度",
  ["跳跃高度"] = "ジャンプ力",
  ["重力"] = "重力",
  ["视野 FOV"] = "視野 FOV",
  ["最大缩放"] = "最大ズーム",
  ["俄罗斯比例"] = "ロシア比率",
  ["恢复默认属性"] = "既定値に戻す",
  ["物理加速"] = "物理加速",
  ["高跳"] = "高ジャンプ",
  ["无限跳"] = "無限ジャンプ",
  ["穿墙"] = "壁抜け",
  ["飞行"] = "飛行",
  ["巫墙跳"] = "壁ジャンプ",
  ["全亮"] = "フルブライト",
  ["无雾"] = "霧なし",
  ["夜视"] = "暗視",
  ["清除画面特效"] = "エフェクト除去",
  ["FPS 上限"] = "FPS 上限",
  ["帧率优化"] = "FPS 最適化",
  ["帧率与 Ping 显示"] = "FPS・Ping 表示",
  ["显示时间"] = "時刻表示",
  ["反挂机"] = "AFK 対策",
  ["自动互动"] = "自動インタラクト",
  ["快速互动"] = "高速インタラクト",
  ["指定玩家进入时离开"] = "指定プレイヤー参加で退出",
  ["人数达标时离开"] = "人数到達で退出",
  ["点击传送工具"] = "クリックテレポート",
  ["玩家进出提示"] = "参加/退出通知",
  ["发送聊天"] = "チャット送信",
  ["目标玩家"] = "対象プレイヤー",
  ["甩飞选中"] = "選択を吹き飛ばす",
  ["甩飞全部"] = "全員吹き飛ばす",
  ["观战玩家"] = "観戦",
  ["取消观战"] = "観戦終了",
  ["传送到玩家"] = "プレイヤーへテレポート",
  ["拉玩家过来"] = "プレイヤーを呼ぶ",
  ["循环传送"] = "連続テレポート",
  ["F3X建造工具"] = "F3X 建築ツール",
  ["FE变身中心"] = "FE 変身センター",
  ["动画中心"] = "アニメーションセンター",
  ["死亡笔记"] = "デスノート",
  ["虚拟键盘1"] = "仮想キーボード 1",
  ["虚拟键盘2"] = "仮想キーボード 2",
  ["Hitbox扩展器"] = "ヒットボックス拡張",
  ["假卡顿"] = "擬似ラグ",
  ["爬墙"] = "壁登り",
  ["物体起飞"] = "物体打ち上げ",
  ["刷道具"] = "アイテム生成",
  ["翻译脚本"] = "スクリプト翻訳",
  ["聊天画图"] = "チャットお絵描き",
  ["隐身"] = "透明化",
  ["飞车"] = "空飛ぶ車",
  ["服务器信息"] = "サーバー情報",
  ["复制 JobId"] = "JobId をコピー",
  ["复制 PlaceId"] = "PlaceId をコピー",
  ["重新加入服务器"] = "サーバー再参加",
  ["离开服务器"] = "サーバー退出",
  ["传送到 PlaceId"] = "PlaceId へテレポート",
  ["静默自瞄"] = "サイレントエイム",
  ["目标高亮"] = "対象ハイライト",
  ["显示目标信息"] = "対象情報表示",
  ["镜头自瞄"] = "カメラエイム",
  ["外部静默自瞄"] = "外部サイレントエイム",
  ["外部NPC瞄准"] = "外部 NPC エイム",
  ["启用透视"] = "ESP 有効",
  ["显示装备"] = "装備表示",
  ["骨骼透视"] = "スケルトン ESP",
  ["造一部手机"] = "スマホを作る",
  ["破坏布娃娃获得力量"] = "ラグドール破壊で力",
  ["虫子进化"] = "虫の進化",
  ["力量随机生成"] = "ランダムな力",
  ["钓鱼大师"] = "釣りマスター",
  ["不要停下"] = "止まるな",
  ["离开同盟自动刷"] = "同盟離脱自動",
}
Main.featDict["ko"] = {
  ["行走速度"] = "이동 속도",
  ["跳跃高度"] = "점프 높이",
  ["重力"] = "중력",
  ["视野 FOV"] = "시야 FOV",
  ["最大缩放"] = "최대 줌",
  ["俄罗斯比例"] = "러시아 비율",
  ["恢复默认属性"] = "기본값 복원",
  ["物理加速"] = "물리 가속",
  ["高跳"] = "높이 점프",
  ["无限跳"] = "무한 점프",
  ["穿墙"] = "벽 통과",
  ["飞行"] = "비행",
  ["巫墙跳"] = "벽 점프",
  ["全亮"] = "전체 밝기",
  ["无雾"] = "안개 제거",
  ["夜视"] = "야간 투시",
  ["清除画面特效"] = "효과 제거",
  ["FPS 上限"] = "FPS 제한",
  ["帧率优化"] = "FPS 부스트",
  ["帧率与 Ping 显示"] = "FPS·핑 표시",
  ["显示时间"] = "시간 표시",
  ["反挂机"] = "AFK 방지",
  ["自动互动"] = "자동 상호작용",
  ["快速互动"] = "빠른 상호작용",
  ["指定玩家进入时离开"] = "지정 플레이어 입장 시 퇴장",
  ["人数达标时离开"] = "인원 도달 시 퇴장",
  ["点击传送工具"] = "클릭 순간이동",
  ["玩家进出提示"] = "입장/퇴장 알림",
  ["发送聊天"] = "채팅 보내기",
  ["目标玩家"] = "대상 플레이어",
  ["甩飞选中"] = "선택 대상 날리기",
  ["甩飞全部"] = "전체 날리기",
  ["观战玩家"] = "관전",
  ["取消观战"] = "관전 종료",
  ["传送到玩家"] = "플레이어에게 순간이동",
  ["拉玩家过来"] = "플레이어 끌어오기",
  ["循环传送"] = "반복 순간이동",
  ["F3X建造工具"] = "F3X 건설 도구",
  ["FE变身中心"] = "FE 변신 센터",
  ["动画中心"] = "애니메이션 센터",
  ["死亡笔记"] = "데스노트",
  ["虚拟键盘1"] = "가상 키보드 1",
  ["虚拟键盘2"] = "가상 키보드 2",
  ["Hitbox扩展器"] = "히트박스 확장",
  ["假卡顿"] = "가짜 렉",
  ["爬墙"] = "벽 타기",
  ["物体起飞"] = "물체 발사",
  ["刷道具"] = "아이템 생성",
  ["翻译脚本"] = "스크립트 번역",
  ["聊天画图"] = "채팅 그림",
  ["隐身"] = "투명화",
  ["飞车"] = "비행 자동차",
  ["服务器信息"] = "서버 정보",
  ["复制 JobId"] = "JobId 복사",
  ["复制 PlaceId"] = "PlaceId 복사",
  ["重新加入服务器"] = "서버 재접속",
  ["离开服务器"] = "서버 나가기",
  ["传送到 PlaceId"] = "PlaceId로 순간이동",
  ["静默自瞄"] = "사일런트 에임",
  ["目标高亮"] = "대상 하이라이트",
  ["显示目标信息"] = "대상 정보 표시",
  ["镜头自瞄"] = "카메라 에임",
  ["外部静默自瞄"] = "외부 사일런트 에임",
  ["外部NPC瞄准"] = "외부 NPC 에임",
  ["启用透视"] = "ESP 활성화",
  ["显示装备"] = "장비 표시",
  ["骨骼透视"] = "골격 ESP",
  ["造一部手机"] = "휴대폰 만들기",
  ["破坏布娃娃获得力量"] = "래그돌 파괴로 힘",
  ["虫子进化"] = "벌레 진화",
  ["力量随机生成"] = "랜덤 힘",
  ["钓鱼大师"] = "낚시 마스터",
  ["不要停下"] = "멈추지 마",
  ["离开同盟自动刷"] = "동맹 탈퇴 자동",
}
Main.featDict["wy"] = {
  ["行走速度"] = "行速",
  ["跳跃高度"] = "躍高",
  ["重力"] = "重力",
  ["视野 FOV"] = "視野",
  ["最大缩放"] = "至大縮",
  ["俄罗斯比例"] = "俄羅斯比例",
  ["恢复默认属性"] = "復預設",
  ["物理加速"] = "物理加速",
  ["高跳"] = "高躍",
  ["无限跳"] = "無限躍",
  ["穿墙"] = "穿牆",
  ["飞行"] = "飛",
  ["巫墙跳"] = "壁躍",
  ["全亮"] = "全亮",
  ["无雾"] = "無霧",
  ["夜视"] = "夜視",
  ["清除画面特效"] = "清特效",
  ["FPS 上限"] = "FPS 上限",
  ["帧率优化"] = "提幀",
  ["帧率与 Ping 显示"] = "顯幀與延遲",
  ["显示时间"] = "顯時",
  ["反挂机"] = "防掛機",
  ["自动互动"] = "自互",
  ["快速互动"] = "速互",
  ["指定玩家进入时离开"] = "彼入則離",
  ["人数达标时离开"] = "人足則離",
  ["点击传送工具"] = "點擊傳送",
  ["玩家进出提示"] = "出入之告",
  ["发送聊天"] = "傳訊",
  ["目标玩家"] = "所向玩家",
  ["甩飞选中"] = "擲所選",
  ["甩飞全部"] = "擲盡",
  ["观战玩家"] = "觀戰",
  ["取消观战"] = "止觀",
  ["传送到玩家"] = "傳至玩家",
  ["拉玩家过来"] = "引玩家來",
  ["循环传送"] = "循環傳送",
  ["F3X建造工具"] = "F3X 造物",
  ["FE变身中心"] = "FE 變身",
  ["动画中心"] = "動畫中心",
  ["死亡笔记"] = "死簿",
  ["虚拟键盘1"] = "虛鍵一",
  ["虚拟键盘2"] = "虛鍵二",
  ["Hitbox扩展器"] = "擴判定",
  ["假卡顿"] = "假頓",
  ["爬墙"] = "攀牆",
  ["物体起飞"] = "物起",
  ["刷道具"] = "刷物",
  ["翻译脚本"] = "譯本",
  ["聊天画图"] = "聊天作畫",
  ["隐身"] = "隱身",
  ["飞车"] = "飛車",
  ["服务器信息"] = "伺服之訊",
  ["复制 JobId"] = "複製 JobId",
  ["复制 PlaceId"] = "複製 PlaceId",
  ["重新加入服务器"] = "重入伺服",
  ["离开服务器"] = "離伺服",
  ["传送到 PlaceId"] = "傳至 PlaceId",
  ["静默自瞄"] = "默瞄",
  ["目标高亮"] = "明目標",
  ["显示目标信息"] = "顯目標訊",
  ["镜头自瞄"] = "鏡瞄",
  ["外部静默自瞄"] = "外默瞄",
  ["外部NPC瞄准"] = "外瞄 NPC",
  ["启用透视"] = "啟透視",
  ["显示装备"] = "顯裝備",
  ["骨骼透视"] = "骨骼透視",
  ["造一部手机"] = "造手機",
  ["破坏布娃娃获得力量"] = "破偶得能",
  ["虫子进化"] = "蟲進化",
  ["力量随机生成"] = "力隨機生",
  ["钓鱼大师"] = "釣魚大師",
  ["不要停下"] = "勿停",
  ["离开同盟自动刷"] = "離盟自動",
}

function Main.langName()
	for _, l in ipairs(Main.langs) do
		if l.id == Main.lang then return l.name end
	end
	return "中文"
end

function Main.tr(s)
	if not s then return s end
	local d = Main.langDict and Main.langDict[Main.lang]
	if d and d[s] ~= nil then return d[s] end
	local f = Main.featDict and Main.featDict[Main.lang]
	if f and f[s] ~= nil then return f[s] end
	return s
end

function Main.langReg(key, setFn)
	if not setFn then return end
	pcall(setFn, Main.tr(key))
	Main.langItems[#Main.langItems + 1] = { key = key, set = setFn }
end

function Main.applyLanguage(lang)
	local ok = false
	for _, l in ipairs(Main.langs) do
		if l.id == lang then ok = true break end
	end
	if not ok then lang = "zh" end
	Main.lang = lang
	pcall(function()
		if writefile then
			if makefolder and isfolder and not isfolder(Config.Folder) then makefolder(Config.Folder) end
			writefile(Config.Folder .. "/lang.txt", lang)
		end
	end)
	for _, it in ipairs(Main.langItems) do
		pcall(it.set, Main.tr(it.key))
	end
	Main.rebuildOasisI18n()
	task.delay(0.05, function()
		if Main.alive then pcall(Main.fixLabelWidths) end
	end)
	if Main.langButtonLabel then pcall(function() Main.langButtonLabel.Text = Main.langName() end) end
	pcall(Main.refreshLangButtonStyle)
end

-- ---------- 2.6.x：像素字体（Arcade）加入字体下拉 ----------
function Main.setupPixelFont()
	local T = Oasis and Oasis.Theme
	if not T or Main._pixelFontReady then return end
	Main._pixelFontReady = true
	if type(T.Fonts) == "table" then
		local exists = false
		for _, e in ipairs(T.Fonts) do if e[1] == "Pixel" then exists = true end end
		if not exists then table.insert(T.Fonts, { "Pixel", "像素字体" }) end
	end
	if type(T.Font) == "function" and not Main._pixelFontPatched then
		Main._pixelFontPatched = true
		local orig = T.Font
		T.Font = function(weight, style)
			local baseFn = orig(weight, style)
			return function(current)
				if tostring(current.Font) == "Pixel" then
					local ok, f = pcall(function() return Font.fromEnum(Enum.Font.Arcade) end)
					if ok and f then return f end
				end
				return baseFn(current)
			end
		end
	end
end

Main.sfxOn = true
Main.sfxVolume = 0.24
Main.sfxId = "rbxassetid://6895079853"
Main.sfxCache = {}

-- 2.6.0：音效改为 WuScript 目录下的独立 wav（sfx_on / sfx_off / sfx_click / sfx_open），缺失时回退到内置音
local function sfxAsset(kind)
	local cached = Main.sfxCache[kind]
	if cached ~= nil then return cached or nil end
	local fname = Config.Sfx and Config.Sfx[kind]
	if fname and isfile and (getcustomasset or getsynasset) then
		local path = Config.Folder .. "/" .. fname
		local ok, have = pcall(isfile, path)
		if ok and have then
			local fn = getcustomasset or getsynasset
			local aok, asset = pcall(fn, path)
			if aok and type(asset) == "string" and asset ~= "" then
				Main.sfxCache[kind] = asset
				return asset
			end
		end
	end
	Main.sfxCache[kind] = false
	return nil
end

Main._lastSfxTime = 0
Main._tabSfxStep = 0
Main._tabPitches = { 0.96, 1.04, 1.12, 1.20, 1.08 }
-- 空灵治愈 8 音色配置表（低高频刺激 + 柔长混响 + 轻盈泛音双音和弦）
-- 想换成你在 theidshub.com/audio 试听到的其他公开音效，直接修改对应行的 id 即可
Main.sfxPalette = {
	click     = { id = "rbxassetid://1111494243", vol = 0.85, speed = 0.98, decay = 1.2, high = -3, mid = 0, low = -4, wet = -5 },
	tab       = { id = "rbxassetid://6895079853", vol = 1.05, speed = 1.08, decay = 1.9, high = -2, mid = 0, low = -4, wet = -4 },
	on        = { id = "rbxassetid://6895079853", vol = 1.15, speed = 1.18, decay = 1.9, high = -2, mid = 0, low = -4, wet = -4, harmony = 1.48, hDelay = 0.06, hVol = 0.65 },
	off       = { id = "rbxassetid://6895079853", vol = 1.00, speed = 0.84, decay = 1.6, high = -3, mid = 0, low = -3, wet = -4 },
	open      = { id = "rbxassetid://6895079853", vol = 1.05, speed = 0.92, decay = 2.2, high = -3, mid = 0, low = -4, wet = -3 },
	ballOpen  = { id = "rbxassetid://9126084874", vol = 1.35, speed = 1.0,  decay = 1.8, high = -1, mid = 0, low = -2, wet = -6 },
	ballClose = { id = "rbxassetid://6895079853", vol = 1.10, speed = 1.02, decay = 2.1, high = -3, mid = 0, low = -4, wet = -4, harmony = 0.78, hDelay = 0.07, hVol = 0.65 },
	success   = { id = "rbxassetid://6895079853", vol = 1.20, speed = 1.00, decay = 2.5, high = -2, mid = 0, low = -4, wet = -3, harmony = 1.25, hDelay = 0.06, hVol = 0.70 },
}

local function spawnTone(assetId, volume, speed, chimeFx, fxCfg)
	pcall(function()
		local svc = game:GetService("SoundService")
		local s = Instance.new("Sound")
		s.Name = "WuSfx"
		s.SoundId = assetId
		s.Volume = clamp(volume or Main.sfxVolume or 0.24, 0, 1.0)
		s.PlaybackSpeed = speed or 1
		s.RollOffMaxDistance = 100
		s.Parent = svc
		if chimeFx then
			local cfg = fxCfg or {}
			local eq = Instance.new("EqualizerSoundEffect")
			eq.HighGain = cfg.high or -3
			eq.MidGain = cfg.mid or 0
			eq.LowGain = cfg.low or -4
			eq.Parent = s
			local rev = Instance.new("ReverbSoundEffect")
			rev.DecayTime = cfg.decay or 1.8
			rev.Density = 0.62
			rev.Diffusion = 0.88
			rev.DryLevel = 0
			rev.WetLevel = cfg.wet or -5
			rev.Parent = s
		end
		s:Play()
		s.Ended:Connect(function() pcall(function() s:Destroy() end) end)
		task.delay(3.0, function() if s and s.Parent then pcall(function() s:Destroy() end) end end)
	end)
end

local function playRaw(assetId, volume, speed, chimeFx, fxCfg)
	if not Main.sfxOn or (Main.sfxVolume or 0) <= 0 then return end
	if not assetId or assetId == "" then return end
	local now = os.clock()
	if now - (Main._lastSfxTime or 0) < 0.055 then return end
	Main._lastSfxTime = now
	spawnTone(assetId, volume, speed, chimeFx, fxCfg)
	if fxCfg and fxCfg.harmony then
		local hDelay = fxCfg.hDelay or 0.065
		local hVol = (volume or 0.1) * (fxCfg.hVol or 0.45)
		task.delay(hDelay, function()
			if Main.alive and Main.sfxOn then
				spawnTone(assetId, hVol, fxCfg.harmony, chimeFx, fxCfg)
			end
		end)
	end
end

function Main.playSfx(kind)
	kind = kind or "click"
	local vol = Main.sfxVolume or 0.14
	local asset = (kind == "click" or kind == "ballOpen") and nil or sfxAsset(kind)
	local pal = (Main.sfxPalette and Main.sfxPalette[kind]) or (Main.sfxPalette and Main.sfxPalette.click)
	local fallback = asset == nil
	local id = asset or (pal and pal.id) or Main.sfxId
	local spd = (pal and pal.speed) or 1.0
	if kind == "tab" then
		Main._tabSfxStep = (Main._tabSfxStep or 0) % #Main._tabPitches + 1
		spd = Main._tabPitches[Main._tabSfxStep]
	end
	local mul = (pal and pal.vol) or 0.42
	playRaw(id, vol * mul, spd, fallback, pal)
end

-- 为 OasisUI 左侧栏图标按钮及其他原生控件统一补绑空灵点击音效（带防抖，不重复响）
function Main.bindGlobalUiSfx(gui)
	if not gui or gui:GetAttribute("WuGlobalSfxBound") then return end
	gui:SetAttribute("WuGlobalSfxBound", true)
	local function isSidebarBtn(btn)
		local p = Main.oasisPanel
		if p and p.Parent then
			local relX = btn.AbsolutePosition.X - p.AbsolutePosition.X
			if relX >= -8 and relX <= 165 and btn.AbsoluteSize.Y >= 24 and btn.AbsoluteSize.Y <= 60 then
				return true
			end
		end
		local n = string.lower(btn.Name or "")
		if n:find("tab") or n:find("nav") or n:find("side") then return true end
		return false
	end
	local function hook(obj)
		if not (obj:IsA("TextButton") or obj:IsA("ImageButton")) then return end
		if obj:GetAttribute("WuSfxHooked") then return end
		obj:SetAttribute("WuSfxHooked", true)
		obj.Activated:Connect(function()
			if not Main.alive or not Main.sfxOn then return end
			if isSidebarBtn(obj) then
				Main.playSfx("tab")
				task.delay(0.15, function() if Main.alive then local _g = Main.oasisGui or Main.findOasisGui() pcall(Main.enhanceExpandChevrons, _g) pcall(Main.fixSectionBorders, _g) end end)
			else
				Main.playSfx("click")
			end
		end)
	end
	for _, d in ipairs(gui:GetDescendants()) do
		pcall(hook, d)
	end
	gui.DescendantAdded:Connect(function(d)
		task.defer(function() pcall(hook, d) end)
	end)
	task.spawn(function()
		local list = {}
		for _, id in ipairs({ "rbxassetid://1111494243", "rbxassetid://9126084874", "rbxassetid://6895079853" }) do
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(list, s)
		end
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
		for _, s in ipairs(list) do pcall(function() s:Destroy() end) end
	end)
end

local function playToggleSfx(isOn)
	Main.playSfx(isOn and "on" or "off")
end
local function playClickSfx()
	Main.playSfx("click")
end
local function playOpenSfx()
	Main.playSfx("open")
end

local function getBlur(create)
	local b = Lighting:FindFirstChild("WuScriptGateBlur")
	if not b and create then
		b = new("BlurEffect", { Name = "WuScriptGateBlur", Size = 0, Enabled = false }, Lighting)
	end
	return b
end

function Main.refreshBlur()
	local want = (Main.blurSrc.gate == true) or (Main.glassBlurOn and Main.blurSrc.ui == true)
	local target = (Main.blurSrc.gate == true) and 8 or (Main.glassBlurSize or 5)
	local b = getBlur(want)
	if not b then return end
	if want then
		b.Enabled = true
		TweenService:Create(b, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = target }):Play()
	else
		TweenService:Create(b, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = 0 }):Play()
		task.delay(1.15, function()
			if not ((Main.blurSrc.gate == true) or (Main.glassBlurOn and Main.blurSrc.ui == true)) and b and b.Parent then
				b.Enabled = false
			end
		end)
	end
end


-- ---------- 界面汉化映射（覆盖截图里的 Settings / Appearance / Configs 全部标签） ----------
Main.oasisI18n = {
	["Settings"] = "设置",
	["Search features"] = "搜索功能",
	["Search..."] = "搜索...",
	["Favorites"] = "收藏",
	["Appearance"] = "外观",
	["Preset"] = "预设主题",
	["Colours"] = "配色",
	["Colors"] = "配色",
	["Window transparency"] = "窗口透明度",
	["Card transparency"] = "卡片透明度",
	["Field transparency"] = "输入框透明度",
	["Corner radius"] = "圆角半径",
	["Font"] = "字体",
	["Screen fit"] = "屏幕适配",
	["Scale"] = "缩放比例",
	["Animation speed"] = "动画速度",
	["Background gradient"] = "背景渐变",
	["Animated title"] = "动态标题",
	["Background blur"] = "背景模糊",
	["Compact sidebar"] = "紧凑侧边栏",
	["Card descriptions"] = "卡片描述",
	["Behaviour"] = "行为",
	["Behavior"] = "行为",
	["Tooltips"] = "悬停提示",
	["Configs"] = "配置管理",
	["Config name"] = "配置名称",
	["Save"] = "保存",
	["Load"] = "加载",
	["Saved configs"] = "已保存配置",
	["No configs yet"] = "暂无配置",
	["Rename"] = "重命名",
	["Delete"] = "删除",
	["Autoload"] = "自动加载",
	["Auto load"] = "自动加载",
	["Auto save"] = "自动保存",
	["Set autoload"] = "设为自动加载",
	["Clear"] = "清除",
	["Export"] = "导出",
	["Import"] = "导入",
	["Reset"] = "重置",
	["none"] = "无",
	["default"] = "默认",
	-- 2.6.0：九个主题名汉化（下拉弹窗同步适配）
	["Sapphire"] = "蓝宝石",
	["Obsidian"] = "黑曜石",
	["Midnight"] = "午夜蓝",
	["Ocean"] = "深海",
	["Emerald"] = "翡翠",
	["Amber"] = "琥珀",
	["Crimson"] = "绯红",
	["Rose"] = "玫瑰",
	["Paper"] = "纸白",
	-- 其它界面文字
	["Theme"] = "主题",
	["Themes"] = "主题",
	["Layout"] = "布局",
	["Menu"] = "菜单",
	["Overlays"] = "悬浮层",
	["Watermark"] = "水印",
	["Keybind list"] = "快捷键列表",
	["Keybinds"] = "快捷键",
	["Reset to preset"] = "恢复预设",
	["Create theme"] = "新建主题",
	["New theme"] = "新主题",
	["Confirm"] = "确认",
	["Click again to confirm"] = "再次点击确认",
	["Cancel"] = "取消",
	["Close"] = "关闭",
	["On"] = "开",
	["Off"] = "关",
	["Accent"] = "强调色",
	["Accent 2"] = "强调色 2",
	["Background"] = "背景",
	["Background 2"] = "背景 2",
	["Cards"] = "卡片",
	["Fields"] = "输入框",
	["Outline"] = "描边",
	["Text"] = "文字",
	["Secondary text"] = "次要文字",
	["Fit to screen"] = "适配屏幕",
	["Interface scale"] = "界面缩放",
	["Effects"] = "特效",
	["Gradient angle"] = "渐变角度",
	["Window"] = "窗口",
	["Screen"] = "屏幕",
	["Blur strength"] = "模糊强度",
	["Expand modules when enabled"] = "开启后自动展开模块",
	["Theme name"] = "主题名称",
	["Saved themes"] = "已保存主题",
	["No saved themes"] = "暂无已保存主题",
	["Presets"] = "预设主题",
	["Added"] = "添加顺序", ["All"] = "全部", ["Allow controller buttons"] = "允许手柄按键", ["Allow mouse buttons"] = "允许鼠标按键",
	["Always"] = "始终", ["Binding keys"] = "按键绑定", ["BottomRight"] = "右下角", ["Brackets"] = "方括号", ["Center"] = "居中",
	["Clear favorites"] = "清空收藏", ["Click outside while binding"] = "绑定时点击外部", ["Combo keys"] = "组合键数", ["Config loaded"] = "配置已加载",
	["Custom text"] = "自定义文本", ["Display name"] = "显示名称", ["Duration"] = "持续时间", ["Escape while binding"] = "绑定时按 Esc",
	["Feature on / off"] = "功能 开 / 关", ["Frame rate"] = "帧率", ["Full"] = "完整", ["Group by mode"] = "按模式分组", ["Hidden"] = "已隐藏",
	["Hide avatar"] = "隐藏头像", ["Hide while the menu is open"] = "菜单打开时隐藏", ["Include menu key"] = "包含菜单键", ["Keep"] = "保持",
	["Key style"] = "按键样式", ["Keybind list options"] = "快捷键列表选项", ["Menu key"] = "菜单键", ["Mode text"] = "模式文字", ["None"] = "无",
	["Notifications"] = "通知", ["On screen"] = "屏幕悬浮", ["Pill"] = "胶囊", ["Ping"] = "延迟", ["Plain"] = "纯文本", ["Position"] = "位置",
	["Profile"] = "个人资料", ["Profile card"] = "资料卡", ["Reset layout"] = "重置布局", ["Reset position"] = "重置位置", ["Short"] = "简短",
	["Show"] = "显示", ["Shown after the title"] = "显示在标题后", ["Size"] = "尺寸", ["Sort by"] = "排序方式", ["Streamer mode"] = "主播模式",
	["Time"] = "时间", ["Title"] = "标题", ["Title bar"] = "标题栏", ["Transparency"] = "透明度", ["Unload"] = "卸载",
	["Watermark options"] = "水印选项", ["Width"] = "宽度", ["Nothing here yet."] = "这里还没有内容", ["Add to favorites"] = "加入收藏",
	["Remove from favorites"] = "取消收藏", ["Notify on / off"] = "开关通知", ["Mute on / off"] = "静音通知", ["Drag to rearrange"] = "拖动排序",
	["Ubuntu"] = "乌班图", ["Montserrat"] = "蒙特塞拉特", ["Builder Sans"] = "建造黑体", ["Nunito"] = "努尼托",
	["Roboto"] = "罗博托", ["Source Sans"] = "源黑体", ["Arimo"] = "阿里莫", ["Josefin Sans"] = "约瑟芬",
	["Titillium"] = "提图斯", ["Oswald"] = "奥斯瓦尔德", ["Jura"] = "朱拉", ["Zekton"] = "泽克顿",
	["Michroma"] = "米克罗玛", ["Merriweather"] = "梅里韦瑟", ["Fredoka"] = "弗雷多卡", ["Roboto Mono"] = "等宽罗博托",
}

local function i18nText(o)
	if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then return end
	local map = Main.oasisI18n
	if not map then return end
	local t = o.Text
	local orig = o:GetAttribute("WuOrigText")
	if orig == nil and type(t) == "string" and map[t] ~= nil then
		o:SetAttribute("WuOrigText", t)
		orig = t
	end
	if orig ~= nil then
		local target = map[orig] or orig
		if o.Text ~= target then o.Text = target end
	end
	if o:IsA("TextBox") and type(o.PlaceholderText) == "string" then
		local origPh = o:GetAttribute("WuOrigPh")
		if origPh == nil and map[o.PlaceholderText] ~= nil then
			o:SetAttribute("WuOrigPh", o.PlaceholderText)
			origPh = o.PlaceholderText
		end
		if origPh ~= nil then
			local target = map[origPh] or origPh
			if o.PlaceholderText ~= target then o.PlaceholderText = target end
		end
	end
end

-- 文字被元素重新赋值（下拉选中、弹窗选项等）后也能再次汉化
local function hookI18nText(o)
	if o:GetAttribute("WuI18nHooked") then return end
	o:SetAttribute("WuI18nHooked", true)
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		o:GetPropertyChangedSignal("Text"):Connect(function() pcall(i18nText, o) end)
		if o:IsA("TextBox") then
			o:GetPropertyChangedSignal("PlaceholderText"):Connect(function() pcall(i18nText, o) end)
		end
	end
end

function Main.i18nOasis(gui)
	if not gui then return end
	local function tr(o)
		pcall(i18nText, o)
		pcall(hookI18nText, o)
	end
	for _, d in ipairs(gui:GetDescendants()) do pcall(tr, d) end
	if not gui:GetAttribute("WuI18nGui") then
		gui:SetAttribute("WuI18nGui", true)
		gui.DescendantAdded:Connect(function(d)
			task.defer(function() pcall(tr, d) end)
		end)
	end
end

-- 主窗口 / HUD / 弹窗层三张 ScreenGui 一起汉化，下拉弹窗与通知也能同步翻译
function Main.oasisGuis()
	local out = {}
	local parents = {}
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then parents[#parents + 1] = h end
	pcall(function() parents[#parents + 1] = game:GetService("CoreGui") end)
	pcall(function() if me then parents[#parents + 1] = me:FindFirstChildOfClass("PlayerGui") end end)
	for _, par in ipairs(parents) do
		for _, sg in ipairs(par:GetChildren()) do
			if sg:IsA("ScreenGui") and string.find(string.lower(sg.Name), "wuscriptoasis", 1, true) then
				table.insert(out, sg)
			end
		end
	end
	return out
end

function Main.i18nAll()
	for _, sg in ipairs(Main.oasisGuis()) do
		pcall(Main.i18nOasis, sg)
	end
end

-- ---------- 字号缩放与加粗（恢复原版巫源码外观功能） ----------
Main.textScale = 1.0
Main.boldOn = true

-- 判断文字是否使用像素字体（PressStart2P / Arcade）
local function isPixelFontObj(o)
	local fam = ""
	pcall(function() fam = tostring(o.FontFace.Family) end)
	if fam ~= "" and (string.find(fam, "PressStart2P", 1, true) or string.find(fam, "Arcade", 1, true)) then return true end
	local ok, legacy = pcall(function() return o.Font end)
	return ok and legacy == Enum.Font.Arcade
end
Main.isPixelFontObj = isPixelFontObj

-- 2.6.0：不再记录/回写旧字体，避免覆盖主题里的字体下拉（切到 Nunito 等会被旧字体盖回去）
local function styleOasisText(o)
	if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then return end
	if o:GetAttribute("WuBaseSize") == nil then o:SetAttribute("WuBaseSize", o.TextSize) end
	local base = o:GetAttribute("WuBaseSize") or o.TextSize
	local isPixel = isPixelFontObj(o)
	local size = math.max(9, math.floor(base * (Main.textScale or 1.0) + 0.5))
	-- 像素字体笔画块状，小字号容易糊：10 号及以下统一放大到 11 号
	if isPixel and size <= 10 then size = 11 end
	o.TextSize = size
	if isPixel then
		-- 像素字体本身笔画就很粗；再叠同色描边会糊成一团，所以保持无描边、清晰显示
		if o:GetAttribute("WuFakeBold") then o:SetAttribute("WuFakeBold", nil) end
		if o.TextStrokeTransparency < 0.95 then
			pcall(function() o.TextStrokeTransparency = 1 end)
		end
		return
	end
	if Main.boldOn then
		-- 全设备加粗：普通字族换 Bold 字重
		local fam = ""
		pcall(function() fam = tostring(o.FontFace.Family) end)
		if fam ~= "" then
			local ok, f = pcall(function() return Font.new(fam, Enum.FontWeight.Bold, Enum.FontStyle.Normal) end)
			if ok and f then
				pcall(function() o.FontFace = f end)
			else
				o.Font = Enum.Font.GothamBold
			end
		end
	elseif o:GetAttribute("WuFakeBold") then
		o:SetAttribute("WuFakeBold", nil)
		pcall(function() o.TextStrokeTransparency = 1 end)
	end
end

function Main.restyleOasis()
	if not Main.oasisGui then return end
	local T = Oasis and Oasis.Theme
	for _, d in ipairs(Main.oasisGui:GetDescendants()) do
		pcall(styleOasisText, d)
		-- 关闭加粗时让库按当前主题把字体刷回来（字体下拉修复）
		if not Main.boldOn and T and T.Refresh then pcall(T.Refresh, d) end
	end
	pcall(Main.fixLabelWidths)
end

function Main.setTextScale(v)
	Main.textScale = clamp((tonumber(v) or 100) / 100, 0.85, 1.5)
	Main.restyleOasis()
end

function Main.setBold(v)
	Main.boldOn = v and true or false
	Main.restyleOasis()
end

-- ---------- 2.5.2：自定义元素跟随 OasisUI 当前主题 ----------
Main.lightBg = false
Main.bgChoice = "关闭"

function Main.themeToken(key)
	local T = Oasis and Oasis.Theme
	if T and T.Current and T.Current[key] ~= nil then return T.Current[key] end
	return nil
end

-- 只有主动选择「早晨 / 黄昏」亮背景图时才强制深色字，其它情况完全跟随主题
function Main.ink(t, key)
	if Main.lightBg then return Color3.fromRGB(16, 18, 26) end
	if type(t) == "table" and t[key] ~= nil then return t[key] end
	return Main.themeToken(key) or Color3.new(1, 1, 1)
end

function Main.dimInk(t, key)
	if Main.lightBg then return Color3.fromRGB(64, 68, 82) end
	if type(t) == "table" and t[key] ~= nil then return t[key] end
	return Main.themeToken(key) or Color3.fromRGB(150, 156, 170)
end

function Main.refreshThemeNow()
	local T = Oasis and Oasis.Theme
	if T and T.Apply then pcall(T.Apply) end
end

-- ---------- 分时段背景图（恢复原版巫源码功能） ----------
local BG_BASE = "https://raw.githubusercontent.com/Minions488/--script/main/"
Main.bgSets = {
	["早晨"] = { vis = 55, remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E6%97%A9%E6%99%A8.png", file = "bg_morning.png" },
	["黄昏"] = { vis = 65, remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E9%BB%84%E6%98%8F.jpg", file = "bg_dusk.jpg" },
	["午夜"] = { vis = 70, remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E5%8D%88%E5%A4%9C.png", file = "bg_night.png" },
}
Main.bgChoices = { "关闭", "自动（按时间）", "早晨", "黄昏", "午夜" }

function Main.bgAuto()
	local h = tonumber(os.date("%H")) or 12
	if h >= 5 and h < 17 then return "早晨" elseif h >= 17 and h < 20 then return "黄昏" end
	return "午夜"
end

function Main.applyBg(choice)
	local panel = Main.oasisPanel
	if not panel or not Main.alive then return end
	choice = choice or "关闭"
	Main.bgChoice = choice
	local resolved = (choice == "自动（按时间）") and Main.bgAuto() or choice
	Main.lightBg = (resolved == "早晨" or resolved == "黄昏")
	Main.refreshThemeNow()
	Main.bgToken = (Main.bgToken or 0) + 1
	local token = Main.bgToken
	local img = panel:FindFirstChild("WuBgImage")
	if choice == "关闭" then
		if img then img.Visible = false end
		return
	end
	if not (isfile and writefile and (getcustomasset or getsynasset)) then
		Notify.push("背景图", "当前环境不支持本地图片", "warn")
		return
	end
	local set = Main.bgSets[choice] or Main.bgSets[Main.bgAuto()]
	task.spawn(function()
		local path = Config.Folder .. "/" .. set.file
		local ok = pcall(function()
			if makefolder and isfolder and not isfolder(Config.Folder) then makefolder(Config.Folder) end
			local have = isfile(path) and #readfile(path) > 2000
			if not have then writefile(path, game:HttpGet(BG_BASE .. set.remote)) end
		end)
		if not ok or not isfile(path) or token ~= Main.bgToken or not Main.alive then return end
		local fn = getcustomasset or getsynasset
		local aok, asset = pcall(fn, path)
		if not aok or not asset then return end
		if not img then
			img = new("ImageLabel", {
				Name = "WuBgImage",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1.0, 1.0),
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Crop,
				ImageTransparency = 0.65,
				ZIndex = 0,
			}, panel)
			local cr = panel:FindFirstChildOfClass("UICorner")
			if cr then corner(img, cr.CornerRadius.Offset) end
		end
		img.Image = asset
		img.Visible = true
		-- 背景缓慢缩放（Ken Burns 动效）
		if Main.animOn ~= false then
			img.Size = UDim2.fromScale(1.0, 1.0)
			local zt = TweenService:Create(img, TweenInfo.new(16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromScale(1.08, 1.08) })
			zt:Play()
		end
	end)
end

-- ---------- 略微增大圆角 ----------
function Main.roundOasis(gui, panel)
	if not gui then return end
	local function bump(cr)
		if not cr or not cr:IsA("UICorner") then return end
		local par = cr.Parent
		if not par or not par:IsA("GuiObject") then return end
		local r = cr.CornerRadius.Offset
		if r >= 90 then return end
		if par == panel then
			cr.CornerRadius = UDim.new(0, math.max(r, 26))
		elseif par.AbsoluteSize.X >= 180 and par.AbsoluteSize.Y >= 56 and r >= 6 then
			cr.CornerRadius = UDim.new(0, math.max(r + 4, 18))
		elseif r >= 4 and r <= 12 then
			cr.CornerRadius = UDim.new(0, r + 4)
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do pcall(bump, d) end
end

-- ---------- 悬浮小球 Liquid Glass 化（兼容 OasisUI 延迟创建与自带蓝色描边） ----------
local function applyGlassToCircle(d)
	if not d or not d.Parent then return false end
	if not (d:IsA("GuiButton") or d:IsA("Frame")) then return false end
	local sx, sy = d.AbsoluteSize.X, d.AbsoluteSize.Y
	if sx < 28 or sx > 96 or math.abs(sx - sy) > 6 then return false end
	local cr = d:FindFirstChildOfClass("UICorner")
	local isCircle = cr and (cr.CornerRadius.Scale >= 0.45 or cr.CornerRadius.Offset >= math.floor(sx * 0.4))
	if not isCircle then return false end
	-- 排除主窗口内的小图标按钮（只美化最外层悬浮按钮：父级是 ScreenGui 或尺寸 >= 40 且无大父卡片）
	local isFloating = (d.Parent and d.Parent:IsA("ScreenGui"))
		or (d.Parent and d.Parent.Parent and d.Parent.Parent:IsA("ScreenGui") and sx >= 36)
	if not isFloating then return false end

	-- 颜色跟随主题（取主题 Surface/Background 并提亮，避免纯黑），保持半透明
	local base = Main.themeToken("Surface") or Main.themeToken("Background") or Color3.fromRGB(26, 30, 44)
	local col = base:Lerp(Color3.new(1, 1, 1), 0.20)
	local lum = 0.299 * col.R + 0.587 * col.G + 0.114 * col.B
	if lum < 0.14 then col = col:Lerp(Color3.new(1, 1, 1), (0.14 - lum) / 0.86 * 0.9) end
	d.BackgroundColor3 = col
	d.BackgroundTransparency = 0.45
	for _, ch in ipairs(d:GetChildren()) do
		if ch:IsA("ImageLabel") then
			pcall(function() ch.ImageColor3 = Main.themeToken("Text") or Color3.fromRGB(235, 240, 250) end)
		end
	end
	-- 隐藏 OasisUI 原生蓝色描边
	for _, ch in ipairs(d:GetChildren()) do
		if ch:IsA("UIStroke") and ch.Name ~= "WuBallGlassRim" then
			ch.Enabled = false
		end
	end
	if not d:FindFirstChild("WuBallGlassRim") then
		local rim = new("UIStroke", {
			Name = "WuBallGlassRim",
			Color = Color3.new(1, 1, 1),
			Transparency = 0.14,
			Thickness = 1.35,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, d)
		new("UIGradient", {
			Rotation = 135,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.02),
				NumberSequenceKeypoint.new(0.4, 0.65),
				NumberSequenceKeypoint.new(0.75, 0.70),
				NumberSequenceKeypoint.new(1, 0.12),
			}),
		}, rim)
	end
	-- 玻璃高光层铺满整个球面（从上到下渐隐）
	local sheen = d:FindFirstChild("WuBallGlassSheen")
	if not sheen then
		sheen = new("Frame", {
			Name = "WuBallGlassSheen",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = d.ZIndex + 1,
		}, d)
		corner(sheen, 999)
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(0.55, 0.85),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, sheen)
	end
	sheen.Size = UDim2.fromScale(1, 1)
	sheen.Position = UDim2.fromScale(0, 0)
	sheen.Visible = true
	-- 悬浮小球保持静止：移除呼吸脉动
	local oldPulse = d:FindFirstChild("WuBallPulse")
	if oldPulse then pcall(function() oldPulse:Destroy() end) end
	local sc = d:FindFirstChildOfClass("UIScale")
	if sc then sc.Scale = 1 end
	-- 绑定小悬浮球：吸收/放出主 UI 的流畅缩放动画 + 球体闪烁 + 专属音效
	local function pulseBall(ballObj, dur)
		if not ballObj or not ballObj.Parent then return end
		dur = dur or 0.36
		local bScale = ballObj:FindFirstChild("WuBallAbsorbScale")
		if not bScale then
			bScale = new("UIScale", { Name = "WuBallAbsorbScale", Scale = 1 }, ballObj)
		end
		local rim = ballObj:FindFirstChild("WuBallGlassRim")
		local sheen = ballObj:FindFirstChild("WuBallGlassSheen")
		task.spawn(function()
			for i = 1, 2 do
				if not (ballObj and ballObj.Parent) then break end
				local tUp = TweenInfo.new(dur * 0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				local tDn = TweenInfo.new(dur * 0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
				TweenService:Create(bScale, tUp, { Scale = (i == 1) and 1.18 or 1.10 }):Play()
				if rim and rim.Parent then
					TweenService:Create(rim, tUp, { Thickness = 2.6, Transparency = 0.0 }):Play()
				end
				if sheen and sheen.Parent then
					TweenService:Create(sheen, tUp, { BackgroundTransparency = 0.22 }):Play()
				end
				task.wait(dur * 0.24)
				if not (ballObj and ballObj.Parent) then break end
				TweenService:Create(bScale, tDn, { Scale = 1.0 }):Play()
				if rim and rim.Parent then
					TweenService:Create(rim, tDn, { Thickness = 1.35, Transparency = 0.14 }):Play()
				end
				if sheen and sheen.Parent then
					TweenService:Create(sheen, tDn, { BackgroundTransparency = 0.78 }):Play()
				end
				task.wait(dur * 0.24)
			end
		end)
	end

	local function ballTargetPos(panel, ballObj)
		local par = panel.Parent
		if not (par and par:IsA("GuiObject")) then return panel.Position end
		local pAbs = par.AbsolutePosition
		local bCenter = ballObj.AbsolutePosition + ballObj.AbsoluteSize * 0.5
		local relX = bCenter.X - pAbs.X
		local relY = bCenter.Y - pAbs.Y
		local ap = panel.AnchorPoint
		local sz = panel.AbsoluteSize
		return UDim2.fromOffset(
			relX - (0.5 - ap.X) * sz.X,
			relY - (0.5 - ap.Y) * sz.Y
		)
	end

	local function animatePanelWithBall(ballObj, wantOpen)
		local panel = Main.oasisPanel
		if not (panel and panel.Parent) then return end
		if Main._ballAnimating then return end
		Main._ballAnimating = true

		local pScale = panel:FindFirstChild("WuPanelAbsorbScale")
		if not pScale then
			pScale = new("UIScale", { Name = "WuPanelAbsorbScale", Scale = 1 }, panel)
		end

		if wantOpen then
			Main.playSfx("ballOpen")
			pulseBall(ballObj, 0.42)
			local restPos = Main._panelRestPos or panel.Position
			local fromPos = ballTargetPos(panel, ballObj)
			panel.Position = fromPos
			pScale.Scale = 0.06
			panel.Visible = true
			local twInfo = TweenInfo.new(0.40, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
			TweenService:Create(pScale, twInfo, { Scale = 1.0 }):Play()
			TweenService:Create(panel, twInfo, { Position = restPos }):Play()
			task.delay(0.42, function()
				Main._ballAnimating = false
			end)
		else
			Main.playSfx("ballClose")
			pulseBall(ballObj, 0.38)
			Main._panelRestPos = panel.Position
			local toPos = ballTargetPos(panel, ballObj)
			local twInfo = TweenInfo.new(0.36, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
			TweenService:Create(pScale, twInfo, { Scale = 0.06 }):Play()
			TweenService:Create(panel, twInfo, { Position = toPos }):Play()
			task.delay(0.37, function()
				if panel and panel.Parent then
					panel.Visible = false
					pScale.Scale = 1.0
					if Main._panelRestPos then panel.Position = Main._panelRestPos end
				end
				Main._ballAnimating = false
			end)
		end
	end

	local function hookBallBtn(btn)
		if not btn or not btn:IsA("GuiButton") then return end
		if btn:GetAttribute("WuBallSfxBound") then return end
		btn:SetAttribute("WuBallSfxBound", true)
		btn:SetAttribute("WuSfxHooked", true)
		Main.makeFreeDrag(btn, d, true)
		btn.Activated:Connect(function()
			if not Main.alive then return end
			if Main._ballLastDragAt and (os.clock() - Main._ballLastDragAt) < 0.18 then return end
			local panel = Main.oasisPanel
			if not (panel and panel.Parent) then
				Main.playSfx("ballOpen")
				return
			end
			-- 稍等 1 帧避免与 OasisUI 自带切换冲突，然后由吸收/放出动画接管显隐
			local wasOpen = panel.Visible
			task.defer(function()
				animatePanelWithBall(d, not wasOpen)
			end)
		end)
	end
	if d:IsA("GuiButton") then
		hookBallBtn(d)
	else
		for _, ch in ipairs(d:GetDescendants()) do
			if ch:IsA("GuiButton") then hookBallBtn(ch) end
		end
	end
	return true
end

function Main.styleOasisBall(gui, panel)
	if not gui then return end
	for _, d in ipairs(gui:GetDescendants()) do
		if d ~= panel then pcall(applyGlassToCircle, d) end
	end
	-- 也检查独立的 ScreenGui（部分版本 OasisUI 会把触控按钮单独挂一个 ScreenGui）
	local parents = {}
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then parents[#parents + 1] = h end
	pcall(function() parents[#parents + 1] = game:GetService("CoreGui") end)
	pcall(function() if me then parents[#parents + 1] = me:FindFirstChildOfClass("PlayerGui") end end)
	for _, par in ipairs(parents) do
		for _, sg in ipairs(par:GetChildren()) do
			if sg:IsA("ScreenGui") and sg.Name:lower():find("oasis") then
				for _, d in ipairs(sg:GetDescendants()) do
					if d ~= panel then pcall(applyGlassToCircle, d) end
				end
			end
		end
	end
	if not Main._ballHooked then
		Main._ballHooked = true
		gui.DescendantAdded:Connect(function(d)
			task.delay(0.15, function()
				if Main.alive and d ~= Main.oasisPanel then pcall(applyGlassToCircle, d) end
			end)
		end)
	end
end

-- ---------- 首次强制应用默认视觉参数（90% / 95% / 90% / 20px） ----------
function Main.applyDefaultPreset(gui, panel)
	if not panel then return end
	panel.BackgroundTransparency = 0.90
	local cr = panel:FindFirstChildOfClass("UICorner")
	if cr then cr.CornerRadius = UDim.new(0, 26) end
	if gui then
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("Frame") and d ~= panel and d.Name ~= "WuGlassSheen" and d.Name ~= "WuGlassSweepClip" and d.Name ~= "WuGlassSweep" and d.Name ~= "WuBallGlassSheen" then
				local c = d:FindFirstChildOfClass("UICorner")
				if c and d.BackgroundTransparency > 0 and d.BackgroundTransparency < 0.99 then
					local sx, sy = d.AbsoluteSize.X, d.AbsoluteSize.Y
					if sx >= 160 and sy >= 60 then
						d.BackgroundTransparency = math.max(d.BackgroundTransparency, 0.94)
					elseif sx >= 60 and sy >= 24 and sy <= 48 then
						d.BackgroundTransparency = math.max(d.BackgroundTransparency, 0.88)
					end
				end
			end
		end
	end
end

-- ---------- Liquid Glass 融合增强层（非侵入式叠加在 OasisUI 之上，保留全部原生功能） ----------
local function findOasisGui()
	local parents = {}
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then parents[#parents + 1] = h end
	pcall(function() parents[#parents + 1] = game:GetService("CoreGui") end)
	pcall(function() if me then parents[#parents + 1] = me:FindFirstChildOfClass("PlayerGui") end end)
	for _, par in ipairs(parents) do
		local g = par:FindFirstChild("WuScriptOasisUI")
		if g and g:IsA("ScreenGui") then return g end
	end
	return nil
end

Main.findOasisGui = findOasisGui

local function findMainPanel(gui)
	if not gui then return nil end
	-- 优先取 OasisUI 的窗口根节点（Name = "Window"）
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("Frame") and d.Name == "Window" and d.Visible then return d end
	end
	local best, bestArea = nil, 0
	for _, d in ipairs(gui:GetDescendants()) do
		if (d:IsA("Frame") or d:IsA("CanvasGroup")) and d.Visible and d.AbsoluteSize.X >= 320 and d.AbsoluteSize.Y >= 220
			and string.sub(d.Name, 1, 2) ~= "Wu" then
			-- 跳过滚动列里的卡片（自动高度会和扫光层形成反馈）
			local pn = d.Parent and d.Parent.Name or ""
			if pn ~= "Column1" and pn ~= "Column2" then
				local area = d.AbsoluteSize.X * d.AbsoluteSize.Y
				if area > bestArea then
					best, bestArea = d, area
				end
			end
		end
	end
	-- 找到的可能只是窗口里的内容区：向上爬到真正的窗口外框（有背景/圆角/描边的最外层容器），
	-- 否则液态玻璃的白色渐变边框会贴在内容区上，变成一圈直角白框
	if best then
		for _ = 1, 4 do
			local p = best.Parent
			if p and (p:IsA("Frame") or p:IsA("CanvasGroup")) and string.sub(p.Name, 1, 2) ~= "Wu"
				and (p:FindFirstChildOfClass("UICorner") or p:FindFirstChildOfClass("UIStroke") or p.BackgroundTransparency < 0.999) then
				best = p
			else
				break
			end
		end
		pcall(function()
			print(string.format("[巫 script] 主面板 = %s (%s) %dx%d", best.Name, best.ClassName, best.AbsoluteSize.X, best.AbsoluteSize.Y))
		end)
	end
	return best
end

function Main.sweepOasis(host, dur)
	if not Main.glassSweepOn or not host or not host.Parent then return end
	if host.AbsoluteSize and host.AbsoluteSize.Y > 0 and host.AbsoluteSize.Y < 96 then return end
	local old = host:FindFirstChild("WuGlassSweep")
	if old then old:Destroy() end
	local clip = host:FindFirstChild("WuGlassSweepClip")
	if not clip then
		clip = new("Frame", {
			Name = "WuGlassSweepClip",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
		}, host)
		local cr = host:FindFirstChildOfClass("UICorner")
		if cr then corner(clip, cr.CornerRadius.Offset) end
	end
	local shine = new("Frame", {
		Name = "WuGlassSweep",
		Size = UDim2.new(0.28, 0, 1, 0),
		Position = UDim2.new(-0.35, 0, 0, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.89,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, clip)
	new("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)
	local tw = TweenService:Create(shine, TweenInfo.new(dur or 3.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.new(1.15, 0, 0, 0) })
	tw.Completed:Connect(function() if shine and shine.Parent then shine:Destroy() end end)
	tw:Play()
end

function Main.applyTextCrisp(gui)
	if not gui or not Main.glassTextCrisp then return end
	local function crisp(o)
		if o:IsA("TextLabel") or o:IsA("TextButton") then
			if isPixelFontObj(o) then return end
			if o.TextStrokeTransparency > 0.9 then
				o.TextStrokeColor3 = RGB(10, 14, 22)
				o.TextStrokeTransparency = 0.62
			end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do pcall(crisp, d) end
	if not Main._crispHooked then
		Main._crispHooked = true
		gui.DescendantAdded:Connect(function(d)
			if Main.glassTextCrisp then pcall(crisp, d) end
		end)
	end
end

-- 2.6.x：小箭头放大（模块折叠箭头 / 下拉箭头）与触屏兜底点击
function Main.enhanceControls(gui)
	if not gui then return end
	local CHEVRONS = {}
	local U = Oasis and Oasis.Util
	if U and U.IconId then
		for _, name in ipairs({ "chevron-down", "chevron-up", "chevron-right", "chevron-left" }) do
			local ok, id = pcall(U.IconId, name)
			if ok and id then CHEVRONS[id] = true end
		end
	end
	local function bumpChevron(d)
		local img = d.Image
		if type(img) ~= "string" or not CHEVRONS[img] then return end
		local sx = d.Size.X.Offset
		if sx <= 0 then sx = d.AbsoluteSize.X end
		if sx <= 0 then return end
		if d:IsA("ImageButton") then
			if sx <= 20 then d.Size = UDim2.fromOffset(24, 24) end
		elseif d:IsA("ImageLabel") then
			if sx <= 18 then d.Size = UDim2.fromOffset(18, 18) end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do pcall(bumpChevron, d) end
	if not Main._chevronHooked then
		Main._chevronHooked = true
		gui.DescendantAdded:Connect(function(d)
			task.defer(function() if Main.alive then pcall(bumpChevron, d) end end)
		end)
	end
end

function Main.enhanceTapTargets(gui)
	local w = Main.window
	if not w then return end
	for _, tab in ipairs(w.Tabs or {}) do
		for _, m in ipairs(tab.Modules or {}) do
			local view = tab.Page and tab.Page:Find(m)
			local card = view and view.Card
			if card then
				-- 删掉「无」键位胶囊
				local pill = card:FindFirstChild("Key", true)
				if pill then pcall(function() pill:Destroy() end) end
				if m.Toggleable then
					local header = card:FindFirstChild("Header")
					-- 只有开关按钮能切换：禁用标题区点击
					local hit = header and header:FindFirstChild("Hit")
					if hit then hit.Visible = false end
					-- 开关热区太小手机上点不动：放大点击区域（外观保持不变）
					local sw = header and header:FindFirstChild("Switch", true)
					if sw and sw.Parent and sw.Parent:IsA("TextButton") then
						local btn = sw.Parent
						btn.Size = UDim2.fromOffset(52, 40)
						btn.ZIndex = 5
						sw.AnchorPoint = Vector2.new(0.5, 0.5)
						sw.Position = UDim2.fromScale(0.5, 0.5)
					end
				end
				-- 注意：卡片内设置项的 Toggle 行（Hit）是库唯一的点击层，绝不能隐藏，否则设置开关点不动
			end
		end
	end
end


-- 2.6.x：中文等宽字符的标题宽度修正（库用 GetTextBoundsAsync 测宽，CJK 会被低估导致显示「高...」）
local function cjkTextWidth(text, size)
	local w = 0
	for _, cp in utf8.codes(text) do
		if cp > 255 then
			w += size * 1.02
		else
			w += size * 0.62
		end
	end
	return math.ceil(w) + 3
end

function Main.fixLabelWidths(gui)
	gui = gui or Main.oasisGui
	if not gui then return end
	local function fix(o)
		if not o:IsA("TextLabel") then return end
		if o.TextTruncate ~= Enum.TextTruncate.AtEnd then return end
		local t = o.Text
		if type(t) ~= "string" or #t == 0 then return end
		local need = cjkTextWidth(t, o.TextSize or 13)
		local con = o:FindFirstChildOfClass("UISizeConstraint")
		if con then
			-- 标题标签自带 UISizeConstraint(MaxSize 190)：抬高 MinSize.X，避免被 FitWidth 的异步测宽改回去
			local cur = con.MinSize.X
			local cap = con.MaxSize.X
			local want = need
			if cap and cap > 0 then want = math.min(want, cap) end
			if want > cur then con.MinSize = Vector2.new(want, con.MinSize.Y) end
		elseif o.AutomaticSize == Enum.AutomaticSize.None and o.Size.X.Offset > 0 and o.Size.X.Scale == 0 then
			if need > o.Size.X.Offset then
				o.Size = UDim2.new(0, math.min(need, 190), o.Size.Y.Scale, o.Size.Y.Offset)
			end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do pcall(fix, d) end
end

-- 2.6.x：多语言——设置页 i18n 重建 + 语言按钮 / 选择对话框
function Main.rebuildOasisI18n()
	if not Main.oasisI18nZh then Main.oasisI18nZh = Main.oasisI18n end
	local zh = Main.oasisI18nZh
	local map = {}
	if Main.lang == "zh" then
		for k, v in pairs(zh) do map[k] = v end
	else
		local d = Main.settingsDict and Main.settingsDict[Main.lang]
		for k in pairs(zh) do
			map[k] = (d and d[k]) or k
		end
	end
	Main.oasisI18n = map
end

function Main.refreshLangButtonStyle()
	local btn = Main.langButton
	if not btn then return end
	local txt = Main.themeToken("Text") or RGB(230, 234, 245)
	local acc = Main.themeToken("Accent") or RGB(120, 150, 255)
	pcall(function()
		btn.BackgroundTransparency = 1
		if Main.langButtonLabel then
			Main.langButtonLabel.Text = Main.langName()
			Main.langButtonLabel.TextColor3 = txt
		end
		if Main.langButtonIcon then Main.langButtonIcon.ImageColor3 = acc end
	end)
end

function Main.openLangDialog()
	if Main.langGui then pcall(function() Main.langGui:Destroy() end) Main.langGui = nil end
	local sg = new("ScreenGui", { Name = "WuLangPicker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3100 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.langGui = sg
	local function close()
		pcall(function() sg:Destroy() end)
		if Main.langGui == sg then Main.langGui = nil end
	end
	local dim = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = sg,
	})
	dim.MouseButton1Click:Connect(function() playClickSfx() close() end)

	local vp = (WS.CurrentCamera and WS.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local cardW = math.min(300, math.floor(vp.X * 0.8))
	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(cardW, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = RGB(20, 22, 34),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Active = true,
		Parent = sg,
	})
	corner(card, 14)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.78, Thickness = 1 }, card)
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, card)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, card)
	local title = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = "选择语言 / Language",
		TextColor3 = RGB(240, 242, 250),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 1,
		ZIndex = 2,
		Parent = card,
	})

	for i, l in ipairs(Main.langs) do
		local active = (l.id == Main.lang)
		local row = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundColor3 = active and RGB(120, 150, 255) or RGB(255, 255, 255),
			BackgroundTransparency = active and 0.78 or 0.94,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = 10 + i,
			ZIndex = 2,
			Parent = card,
		})
		corner(row, 9)
		new("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -40, 1, 0),
			Text = l.name,
			TextColor3 = active and RGB(255, 255, 255) or RGB(228, 232, 242),
			Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = row,
		})
		if active then
			new("TextLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(18, 18),
				BackgroundTransparency = 1,
				Text = "✓",
				TextColor3 = RGB(160, 220, 255),
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				ZIndex = 3,
				Parent = row,
			})
		end
		row.MouseButton1Click:Connect(function()
			playClickSfx()
			Main.applyLanguage(l.id)
			close()
		end)
	end

	local closeBtn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = RGB(255, 255, 255),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Text = Main.tr("关闭") or "关闭",
		TextColor3 = RGB(230, 234, 245),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		AutoButtonColor = false,
		LayoutOrder = 100,
		ZIndex = 2,
		Parent = card,
	})
	corner(closeBtn, 8)
	closeBtn.MouseButton1Click:Connect(function() playClickSfx() close() end)
end

function Main.addLangButton(gui)
	if Main.langButton and Main.langButton.Parent then return end
	local w = Main.window
	if not w or not w.Root then return end
	local topbar = w.Root:FindFirstChild("Topbar", true)
	if not topbar then return end
	-- 找到版本标签，把语言按钮放在它正下方
	local tagX, tagY, tagH = 150, 8, 16
	for _, d in ipairs(topbar:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == ("v" .. Config.Version) then
			local tp = d.AbsolutePosition
			local bp = topbar.AbsolutePosition
			tagX = tp.X - bp.X
			tagY = tp.Y - bp.Y
			tagH = d.AbsoluteSize.Y
			break
		end
	end
	local btn = new("TextButton", {
		Name = "WuLangButton",
		Size = UDim2.fromOffset(84, 18),
		Position = UDim2.fromOffset(math.floor(tagX), math.floor(tagY + tagH + 3)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = topbar,
	})
	local iconId = nil
	pcall(function() iconId = Oasis.Util.IconId("languages") end)
	if not iconId then pcall(function() iconId = Oasis.Util.IconId("globe") end) end
	local icon = new("ImageLabel", {
		Name = "Icon",
		Size = UDim2.fromOffset(11, 11),
		Position = UDim2.fromOffset(1, 3),
		BackgroundTransparency = 1,
		Image = iconId or "",
		ImageColor3 = RGB(120, 150, 255),
		Parent = btn,
	})
	local label = new("TextLabel", {
		Name = "Label",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -16, 1, 0),
		Text = Main.langName(),
		TextColor3 = RGB(230, 234, 245),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = btn,
	})
	Main.langButton = btn
	Main.langButtonLabel = label
	Main.langButtonIcon = icon
	Main.refreshLangButtonStyle()
	btn.MouseButton1Click:Connect(function()
		playClickSfx()
		Main.openLangDialog()
	end)
end

function Main.playEntrance(pageFrame)
	if Main.animOn == false or not pageFrame then return end
	local i = 0
	for _, col in ipairs(pageFrame:GetChildren()) do
		if col:IsA("GuiObject") and string.sub(col.Name, 1, 6) == "Column" then
			for _, card in ipairs(col:GetChildren()) do
				if card:IsA("GuiObject") and card.Name == "Module" then
					i += 1
					local sc = card:FindFirstChild("WuEntranceScale")
					if not sc then
						sc = new("UIScale", { Name = "WuEntranceScale", Scale = 1 }, card)
					end
					sc.Scale = 0.92
					task.delay((i - 1) * 0.035, function()
						if sc and sc.Parent then
							local tw = TweenService:Create(sc, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
							tw:Play()
						end
					end)
				end
			end
		end
	end
end

function Main.setupEntranceAnims(gui)
	if not gui or Main._entranceHooked then return end
	Main._entranceHooked = true
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("Frame") and d.Name == "Page" then
			local page = d
			page:GetPropertyChangedSignal("Visible"):Connect(function()
				if page.Visible and Main.alive then Main.playEntrance(page) end
			end)
			if page.Visible then Main.playEntrance(page) end
		end
	end
end

function Main.enhanceOasis()
	task.spawn(function()
		local gui
		for _ = 1, 15 do
			gui = findOasisGui()
			if gui then break end
			task.wait(0.1)
		end
		if not gui or not Main.alive then return end
		Main.oasisGui = gui
		pcall(Main.bindGlobalUiSfx, gui)
		task.delay(0.2, function() if Main.alive then pcall(Main.decorateProjectDots) pcall(Main.fixSectionBorders, Main.oasisGui or findOasisGui()) end end)
		task.delay(0.22, function()
			if not Main.alive then return end
			local p = Main.oasisPanel
			if p and p.Parent then
				local topBar = p:FindFirstChild("Header") or p:FindFirstChild("TopBar") or p:FindFirstChild("Topbar") or p:FindFirstChild("TitleBar")
				Main.makeFreeDrag(topBar or p, p, false)
			end
			pcall(Main.enhanceExpandChevrons, Main.oasisGui or findOasisGui())
		end)
		local panel = findMainPanel(gui)
		if not panel then return end
		Main.oasisPanel = panel

		-- 细亮高光渐变边框（斜向高光，模拟真实玻璃折射边缘）
		if Main.glassRimOn then
			local oldRim = panel:FindFirstChild("WuGlassRim")
			if oldRim then oldRim:Destroy() end
			local rim = new("UIStroke", {
				Name = "WuGlassRim",
				Color = Color3.new(1, 1, 1),
				Transparency = 0.25,
				Thickness = 1.25,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, panel)
			new("UIGradient", {
				Rotation = 135,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.05),
					NumberSequenceKeypoint.new(0.32, 0.72),
					NumberSequenceKeypoint.new(0.68, 0.78),
					NumberSequenceKeypoint.new(1, 0.18),
				}),
			}, rim)
			-- 边框呼吸微光
			task.spawn(function()
				while panel.Parent and Main.alive and rim.Parent do
					if Main.animOn ~= false and panel.Visible then
						local a = TweenService:Create(rim, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Transparency = 0.46 })
						a:Play(); a.Completed:Wait()
						local b = TweenService:Create(rim, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Transparency = 0.25 })
						b:Play(); b.Completed:Wait()
					else
						task.wait(0.6)
					end
				end
			end)
		end

		-- 顶部极淡玻璃高光过渡（无白雾，增加通透层次感）
		local oldSheen = panel:FindFirstChild("WuGlassSheen")
		if oldSheen then oldSheen:Destroy() end
		local sheen = new("Frame", {
			Name = "WuGlassSheen",
			Size = UDim2.new(1, 0, 0, 64),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.94,
			BorderSizePixel = 0,
			ZIndex = 0,
		}, panel)
		local cr = panel:FindFirstChildOfClass("UICorner") or corner(panel, 26)
		cr.CornerRadius = UDim.new(0, math.max(cr.CornerRadius.Offset, 26))
		corner(sheen, cr.CornerRadius.Offset)
		new("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, sheen)

		-- 应用默认高透明参数（90% / 95% / 90% / 20px）、圆角加大、悬浮小球 Liquid Glass 化、汉化
		Main.applyDefaultPreset(gui, panel)
		Main.roundOasis(gui, panel)
		Main.styleOasisBall(gui, panel)
		Main.i18nAll()
		task.delay(0.8, function()
			if not Main.alive then return end
			Main.styleOasisBall(gui, panel)
			Main.i18nAll()
		end)

		-- 提升高透明下文字在亮背景（天空）上的锐利度
		Main.applyTextCrisp(gui)

		-- 2.6.x：页面切换时的卡片入场动画（错峰缩放淡入）
		Main.setupEntranceAnims(gui)

		-- 2.6.x：箭头放大、触屏兜底点击、语言按钮、窗口缩放自适应列数
		pcall(Main.enhanceControls, gui)
		pcall(Main.enhanceTapTargets, gui)
		pcall(Main.restyleOasis)
		task.delay(0.6, function()
			if Main.alive then
				pcall(Main.enhanceControls, gui)
				pcall(Main.restyleOasis)
				pcall(Main.fixLabelWidths)
			end
		end)
		pcall(Main.addLangButton, gui)
		pcall(Main.adaptiveColumns, true)
		task.spawn(function()
			while Main.alive do
				task.wait(1.5)
				for _, d in ipairs(Main._dynDD or {}) do
					pcall(function()
						local vals = d.get()
						local sig = table.concat(vals, "|")
						if sig ~= d.sig then
							d.sig = sig
							d.el:Refresh(vals, true)
						end
					end)
				end
			end
		end)
		-- 窗口很矮（最小化/压扁）时隐藏顶部高光层与扫光层，避免局部发白
		pcall(function()
			local function updateSmallState()
				local h = panel.AbsoluteSize.Y
				local small = h < 96
				local sh = panel:FindFirstChild("WuGlassSheen")
				if sh then sh.Visible = not small end
				local clip = panel:FindFirstChild("WuGlassSweepClip")
				if clip then clip.Visible = not small end
				local wnd = Main.window
				if wnd and wnd.SidebarBottom then wnd.SidebarBottom.Visible = h >= 150 end
			end
			updateSmallState()
			panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSmallState)
		end)
		pcall(function()
			panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if Main.alive then Main.adaptiveColumns() end
			end)
			panel:GetPropertyChangedSignal("Size"):Connect(function()
				if Main.alive then Main.adaptiveColumns() end
			end)
		end)

		-- 2.5.2：直接监听库的 Theme.Changed，换主题立即重刷（不等看门狗）
		if Oasis and Oasis.Theme and Oasis.Theme.Changed and not Main._themeHooked then
			Main._themeHooked = true
			Oasis.Theme.Changed:Connect(function()
				task.defer(function()
					if not Main.alive then return end
					pcall(Main.i18nAll)
					pcall(Main.refreshLangButtonStyle)
					pcall(Main.restyleOasis)
					pcall(Main.styleOasisBall, Main.oasisGui, Main.oasisPanel)
					pcall(Main.fixSectionBorders, Main.oasisGui)
				end)
			end)
		end

		-- 联动背景模糊与窗口显示状态（2.6.0：开窗用独立柔和音，不叠普通点击声）
		Main.blurSrc.ui = panel.Visible
		Main.refreshBlur()
		panel:GetPropertyChangedSignal("Visible"):Connect(function()
			if not Main.alive then return end
			Main.blurSrc.ui = panel.Visible
			Main.refreshBlur()
			if panel.Visible then
				playOpenSfx()
				Main.sweepOasis(panel, 3.6)
			end
			Main.styleOasisBall(gui, panel)
		end)

		Main.sweepOasis(panel, 4.0)
	end)
end

function Main.destroyBlur()
	local b = Lighting:FindFirstChild("WuScriptGateBlur")
	if b then pcall(function() b:Destroy() end) end
end

-- 覆盖通知与确认框适配层，直连 OasisUI
function Notify.push(title, text, level, opts)
	if Notify.dead then return end
	level = (level == "success" or level == "warn" or level == "error") and level or "info"
	if opts and opts.silent then return end
	title, text = tostring(title or ""), tostring(text or "")
	local key, now = title .. "|" .. text .. "|" .. level, os.clock()
	if Notify.last and Notify.last.key == key and now - Notify.last.t < 2 then return end
	Notify.last = { key = key, t = now }
	if Oasis and type(Oasis.Notify) == "function" then
		local ok, err = pcall(function()
			Oasis:Notify({
				Title = title,
				Content = text,
				Type = level,
				Duration = Config.Notify.dur[level] or 3,
			})
		end)
		if ok then return end
		warn("[巫 script] OasisUI 通知失败：" .. tostring(err))
	end
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = text:sub(1, 100), Duration = Config.Notify.dur[level] or 3 })
	end)
end

function UI.Confirm(title, msg, onYes, opts)
	opts = opts or {}
	if Main.window and type(Main.window.Dialog) == "function" then
		local ok, err = pcall(function()
			Main.window:Dialog({
				Title = tostring(title or "确认"),
				Content = tostring(msg or ""),
				Buttons = {
					{ Title = "取消", Style = "Secondary" },
					{ Title = opts.yes or "确定", Style = opts.danger and "Danger" or "Primary", Callback = function()
						if type(onYes) == "function" then onYes() end
					end },
				},
			})
		end)
		if ok then return end
		warn("[巫 script] OasisUI 对话框失败：" .. tostring(err))
	end
end

-- ---------- 卡密窗口 ----------
local function validKey(p)
	if not p or p == "" then return false end
	local a = tostring(p):gsub("%s+", ""):lower()
	local b = tostring(Config.Key):gsub("%s+", ""):lower()
	return a ~= "" and a == b
end

function Main.keyGate(onOk)
	local force = env.WuForceKeyEntry or readf(Config.Files.ForceKey) == "1"
	if not force and validKey(readf(Config.Files.Key)) then onOk() return end
	local sg = new("ScreenGui", { Name = "WuKeyGate", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.gate = sg
	local dim = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, sg)
	Main.blurSrc.gate = true Main.refreshBlur()

	local dlg = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = RGB(16, 20, 28),
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
		Active = true,
	}, dim)
	corner(dlg, 16)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.72, Thickness = 1.2 }, dlg)
	new("UIPadding", { PaddingTop = UDim.new(0, 20), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, dlg)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, dlg)

	local pop = new("UIScale", { Scale = 0.92 }, dlg)
	TweenService:Create(pop, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	new("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = Config.Name .. " · OasisUI", TextColor3 = RGB(246, 248, 255), Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, dlg)
	local box = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = RGB(255, 255, 255),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Text = "",
		PlaceholderText = "请输入卡密",
		PlaceholderColor3 = RGB(150, 160, 180),
		TextColor3 = RGB(246, 248, 255),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	}, dlg)
	corner(box, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.78, Thickness = 1 }, box)

	local msg = new("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", TextColor3 = Config.Status.err, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3 }, dlg)

	local function try()
		if validKey(box.Text) then
			writef(Config.Files.Key, trim(box.Text))
			writef(Config.Files.ForceKey, "")
			sg:Destroy()
			Main.gate = nil
			Main.blurSrc.gate = false
			Main.refreshBlur()
			onOk()
		else
			msg.Text = "卡密错误，请重试"
		end
	end

	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 4 }, dlg)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10) }, row)
	local function gbtn(text, primary, fn)
		local b = new("TextButton", {
			Size = UDim2.new(0.5, -5, 1, 0),
			BackgroundColor3 = primary and RGB(90, 160, 255) or RGB(255, 255, 255),
			BackgroundTransparency = primary and 0.1 or 0.88,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = primary and RGB(12, 16, 24) or RGB(246, 248, 255),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			AutoButtonColor = true,
		}, row)
		corner(b, 10)
		b.MouseButton1Click:Connect(fn)
	end
	gbtn("进入", true, try)
	gbtn("复制联系", false, function() msg.TextColor3 = Config.Status.ok msg.Text = copyText(Config.Contact) and ("已复制：" .. Config.Contact) or Config.Contact end)
	box.FocusLost:Connect(function(enter) if enter then try() end end)
end

-- ---------- 状态与功能联动 ----------
function Main.refreshStatus()
	if not Main.stat then return end
	local text, lv = Features.status()
	local color = Config.Status[lv] or Config.Status.dim
	pcall(function()
		if type(Main.stat.SetValue) == "function" then
			Main.stat:SetValue(text, color)
		elseif type(Main.stat.Set) == "function" then
			Main.stat:Set(text, color)
		end
	end)
end

function Main.initAll()
	local ok, r = Features.initAll()
	if not ok then Notify.push("一键启动", r, "info") Main.refreshStatus() return end
	if #r.fail == 0 then
		Notify.push("一键启动", string.format("初始化完成 %d", r.total), "success")
	else
		Notify.push("一键启动", string.format("部分失败 %d", #r.fail), "warn")
		Notify.push("不可用的模块", table.concat(r.fail, "\n"), "warn")
	end
	Main.refreshStatus()
end

function Main.stopAll()
	local n = Features.disableAll(true)
	if n > 0 then Notify.push("停止功能", "已停止 " .. n .. " 项功能", "success") else Notify.push("停止功能", "没有正在运行的功能", "info") end
end

-- ---------- Features → OasisUI Module / 控件 ----------
local function ctlId(f, key) return "wu_" .. f.id .. (key and ("_" .. tostring(key)) or "") end

local function setElem(el, val)
	if not el then return end
	pcall(function()
		if type(el.SetValue) == "function" then
			el:SetValue(val, true)
		elseif type(el.Set) == "function" then
			el:Set(val, true)
		end
	end)
end

local function addSettings(mod, f)
	for _, d in ipairs(f.def.settings or {}) do
		local flag = ctlId(f, d.key or d.text)
		if d.type == "slider" then
			local step = d.step or 1
			pcall(function()
				mod:Slider({
					Title = d.text,
					Min = d.min,
					Max = d.max,
					Default = tonumber(f.Config[d.key]) or d.min,
					Step = step,
					Suffix = d.suffix or "",
					Flag = flag,
					Callback = function(v) playToggleSfx(v) f:SetConfig(d.key, v) end,
				})
			end)
		elseif d.type == "toggle" then
			pcall(function()
				mod:Toggle({
					Title = d.text,
					Default = f.Config[d.key] == true,
					Flag = flag,
					Callback = function(v) playToggleSfx(v) f:SetConfig(d.key, v) end,
				})
			end)
		elseif d.type == "input" then
			local numeric = type(f.Config[d.key]) == "number"
			pcall(function()
				mod:Input({
					Title = d.text,
					Default = tostring(f.Config[d.key] or ""),
					Placeholder = d.placeholder or "",
					Numeric = numeric,
					Flag = flag,
					Callback = function(t)
						local v = t
						if numeric then
							v = tonumber(t)
							if not v then Notify.push(f.Name, "请输入数字", "warn") return end
						end
						f:SetConfig(d.key, v)
					end,
				})
			end)
		elseif d.type == "choice" then
			pcall(function()
				mod:Dropdown({
					Title = d.text,
					Values = d.options or {},
					Default = f.Config[d.key] or (d.options and d.options[1]),
					Flag = flag,
					Callback = function(v) playToggleSfx(v) f:SetConfig(d.key, v) end,
				})
			end)
		elseif d.type == "dropdown" then
			local dynamic = type(d.values) == "function"
			local function resolveVals()
				local vals
				if dynamic then pcall(function() vals = d.values() end) else vals = d.values or d.options end
				vals = type(vals) == "table" and vals or {}
				if #vals == 0 then vals = { "（无）" } end
				return vals
			end
			pcall(function()
				local vals = resolveVals()
				local cur = f.Config[d.key]
				if cur == nil or cur == "" then cur = d.default or vals[1] end
				local el = mod:Dropdown({
					Title = d.text,
					Values = vals,
					Default = cur,
					Flag = flag,
					Callback = function(v) playToggleSfx(v) f:SetConfig(d.key, v) end,
				})
				if dynamic and el then
					Main._dynDD = Main._dynDD or {}
					table.insert(Main._dynDD, { el = el, get = resolveVals, sig = table.concat(vals, "|") })
				end
			end)
		elseif d.type == "button" then
			pcall(function()
				mod:Button({
					Title = d.text,
					Callback = function() playClickSfx() d.onClick(f) end,
				})
			end)
		end
	end
end

local function hasSettings(f) return f.def.settings and #f.def.settings > 0 end

function Main.addFeatureCard(tab, f)
	local desc = (f.Description ~= "" and f.Description) or nil
	if f.kind == "toggle" then
		local mod
		mod = tab:Module({
			Title = Main.tr(f.Name),
			Description = desc,
			Flag = ctlId(f),
			Default = f.Enabled == true,
			Callback = function(v)
				if v == f.Enabled then return end
				playToggleSfx(v)
				local r = f:Toggle(v)
				if r == false then setElem(mod, f.Enabled) end
			end,
		})
		f:Watch(function() setElem(mod, f.Enabled) end)
		f.ctl = mod
		Main.langReg(f.Name, function(t) pcall(mod.SetTitle, mod, t) end)
		if hasSettings(f) then addSettings(mod, f) end
		return mod
	else
		-- 2.6.0：动作类卡片只保留展开，不带开关
		local isGame = f.Category == "游戏脚本"
		local mod = tab:Section({
			Title = Main.tr(f.Name),
			Description = desc,
		})
		if not isGame then Main.langReg(f.Name, function(t) pcall(mod.SetTitle, mod, t) end) end
		if hasSettings(f) then addSettings(mod, f) end
		local label = isGame and ("加载 " .. f.Name) or Main.tr(f.Name)
		pcall(function()
			mod:Button({
				Title = label,
				Callback = function()
					playClickSfx()
					if f.Enabled and f.def.once then Notify.push(f.Name, "已执行过", "info") return end
					f.Enabled = false
					f:Enable()
				end,
			})
		end)
		return mod
	end
end

-- ---------- 独立项目状态小球与贴合主题弹窗 ----------
Main.projectStatusMeta = {
	discontinued = {
		label = "停止维护中",
		color = RGB(20, 22, 28),
		stroke = RGB(188, 196, 210),
		strokeTrans = 0.42,
		msg = "该项目停止维护中",
	},
	untested = {
		label = "未经测试",
		color = RGB(245, 194, 66),
		stroke = RGB(255, 228, 140),
		strokeTrans = 0.45,
		msg = "未经测试可能导致封号等问题",
	},
	ok = {
		label = "正常使用",
		color = RGB(78, 204, 130),
		stroke = RGB(150, 238, 185),
		strokeTrans = 0.48,
		msg = "正常使用",
	},
}

function Main.getProjectStatus(f)
	if not f or f.Category ~= "独立项目" then return nil, nil end
	local map = Config.ProjectStatus or {}
	local key = map[f.id] or "ok"
	local meta = Main.projectStatusMeta[key] or Main.projectStatusMeta.ok
	return key, meta
end

function Main.showProjectDialog(projName, statusKey, meta, onContinue)
	if not Main.alive then return end
	local old = Main.projDlgGui
	if old then pcall(function() old:Destroy() end) end
	local sg = new("ScreenGui", {
		Name = "WuProjectStatusDlg",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 9500,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.projDlgGui = sg

	local surface = Main.themeToken("Surface") or Main.themeToken("Background") or RGB(20, 24, 34)
	local textCol = Main.ink(nil, "Text")
	local dimCol = Main.dimInk(nil, "TextMuted")
	local accent = Main.themeToken("Accent") or RGB(90, 160, 255)
	local borderCol = Main.themeToken("Border") or Color3.new(1, 1, 1)

	local dim = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, sg)
	TweenService:Create(dim, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 0.48 }):Play()

	local dlg = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(312, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = surface,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Active = true,
	}, dim)
	corner(dlg, 16)
	new("UIStroke", {
		Color = borderCol:Lerp(Color3.new(1, 1, 1), 0.35),
		Transparency = 0.52,
		Thickness = 1.2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, dlg)
	new("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 16), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, dlg)
	new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, dlg)

	local pop = new("UIScale", { Scale = 0.92 }, dlg)
	TweenService:Create(pop, TweenInfo.new(0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- 顶部状态小球 + 标题
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 1 }, dlg)
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = meta.color,
		BorderSizePixel = 0,
	}, head)
	corner(dot, 999)
	new("UIStroke", { Color = meta.stroke, Transparency = meta.strokeTrans, Thickness = 1.2 }, dot)

	new("TextLabel", {
		Position = UDim2.new(0, 18, 0, 0),
		Size = UDim2.new(1, -18, 1, 0),
		BackgroundTransparency = 1,
		Text = tostring(projName) .. " · " .. tostring(meta.label),
		TextColor3 = textCol,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, head)

	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = tostring(meta.msg),
		TextColor3 = dimCol,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = 2,
	}, dlg)

	local closing = false
	local function closeDlg(cb)
		if closing then return end
		closing = true
		pcall(function() TweenService:Create(pop, TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Scale = 0.94 }):Play() end)
		pcall(function() TweenService:Create(dim, TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play() end)
		task.delay(0.17, function()
			if sg and sg.Parent then pcall(function() sg:Destroy() end) end
			if Main.projDlgGui == sg then Main.projDlgGui = nil end
			if type(cb) == "function" then cb() end
		end)
	end

	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 3 }, dlg)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Right }, row)

	local function makeBtn(text, isPrimary, widthScale, cb)
		local b = new("TextButton", {
			Size = UDim2.new(widthScale, widthScale < 1 and -5 or 0, 1, 0),
			BackgroundColor3 = isPrimary and accent or surface:Lerp(Color3.new(1, 1, 1), 0.14),
			BackgroundTransparency = isPrimary and 0.1 or 0.28,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = isPrimary and RGB(12, 16, 24) or textCol,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			AutoButtonColor = true,
		}, row)
		corner(b, 10)
		if not isPrimary then
			new("UIStroke", { Color = borderCol:Lerp(Color3.new(1, 1, 1), 0.3), Transparency = 0.65, Thickness = 1 }, b)
		end
		b.Activated:Connect(function()
			playClickSfx()
			closeDlg(cb)
		end)
	end

	if statusKey == "untested" then
		makeBtn("取消", false, 0.5, nil)
		makeBtn("继续", true, 0.5, onContinue)
	else
		-- 停止维护中：仅保留「取消」，无法开启
		makeBtn("取消", false, 1, nil)
	end
	dim.Activated:Connect(function()
		playClickSfx()
		closeDlg(nil)
	end)
end

-- 给「独立项目」的按钮挂载对应颜色的状态小球（贴合 UI 背景）
function Main.decorateProjectDots()
	local gui = Main.oasisGui or findOasisGui()
	if not gui or not Main._projectBtnEntries then return end
	local function findBtnForTitle(target)
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text == target then
				local p = d.Parent
				for _ = 1, 4 do
					if not p then break end
					if p:IsA("GuiButton") then return p end
					if p:IsA("Frame") and p.AbsoluteSize.Y >= 28 and p.AbsoluteSize.Y <= 72 and p.AbsoluteSize.X >= 120 then
						return p
					end
					p = p.Parent
				end
			end
		end
		return nil
	end
	for _, entry in ipairs(Main._projectBtnEntries) do
		local holder = findBtnForTitle(entry.label)
		if holder and holder.Parent and not holder:FindFirstChild("WuProjectStatusDot") then
			local meta = entry.meta
			local dot = new("Frame", {
				Name = "WuProjectStatusDot",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -34, 0.5, 0),
				Size = UDim2.fromOffset(10, 10),
				BackgroundColor3 = meta.color,
				BorderSizePixel = 0,
				ZIndex = (holder.ZIndex or 1) + 4,
			}, holder)
			corner(dot, 999)
			new("UIStroke", {
				Color = meta.stroke,
				Transparency = meta.strokeTrans,
				Thickness = 1.25,
			}, dot)
		end
	end

	-- 把「状态说明」右侧替换为真正带颜色的 3 颗圆球图例（绿 / 黄 / 黑），并隐藏原文字防止重叠
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == "状态说明" then
			local host = d.Parent
			if host and not host:FindFirstChild("WuProjectLegendBar") then
				for _, sib in ipairs(host:GetChildren()) do
					if sib:IsA("TextLabel") and sib ~= d then
						sib.Text = ""
						sib.Visible = false
					end
				end
				local bar = new("Frame", {
					Name = "WuProjectLegendBar",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -6, 0.5, 0),
					Size = UDim2.new(0, 0, 1, 0),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					ZIndex = (d.ZIndex or 1) + 5,
				}, host)
				new("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 12),
				}, bar)
				local items = {
					Main.projectStatusMeta.ok,
					Main.projectStatusMeta.untested,
					Main.projectStatusMeta.discontinued,
				}
				local txtColor = Main.dimInk(nil, "TextMuted")
				for _, meta in ipairs(items) do
					local chip = new("Frame", {
						Size = UDim2.fromOffset(0, 18),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundTransparency = 1,
					}, bar)
					new("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					}, chip)
					local orb = new("Frame", {
						Size = UDim2.fromOffset(9, 9),
						BackgroundColor3 = meta.color,
						BorderSizePixel = 0,
						LayoutOrder = 1,
					}, chip)
					corner(orb, 999)
					new("UIStroke", {
						Color = meta.stroke,
						Transparency = meta.strokeTrans,
						Thickness = 1.2,
					}, orb)
					new("TextLabel", {
						Size = UDim2.fromOffset(0, 16),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundTransparency = 1,
						Text = meta.label,
						TextColor3 = txtColor,
						Font = Enum.Font.GothamMedium,
						TextSize = 11,
						LayoutOrder = 2,
					}, chip)
				end
			end
		end
	end
end

-- 修复「游戏脚本」等分组外框的刺眼直角白框：
-- 任何带描边的大容器（卡片 / 分组 / 页面外框）圆角不足就补圆角，并把描边压淡；
-- 液态玻璃的白色渐变边框（WuGlassRim）如果挂在非最外层窗口上也会被摘掉。
function Main.fixSectionBorders(gui)
	gui = gui or Main.oasisGui
	if not gui or not gui.Parent then return end
	local panel = Main.oasisPanel
	local function isWu(n) return string.sub(n, 1, 2) == "Wu" end

	local function soften(f)
		if f == panel or isWu(f.Name) then return end
		if f.BorderSizePixel and f.BorderSizePixel > 0 then pcall(function() f.BorderSizePixel = 0 end) end
		local stroke
		for _, c in ipairs(f:GetChildren()) do
			if c:IsA("UIStroke") and not isWu(c.Name) then stroke = c break end
		end
		if not stroke then return end
		local sz = f.AbsoluteSize
		-- 小控件（开关、按钮、输入框）保持原样，只处理卡片 / 分组 / 页面外框
		if not (f.Name == "Module" or (sz.X >= 220 and sz.Y >= 64)) then return end
		local cr = f:FindFirstChildOfClass("UICorner")
		if not cr then cr = new("UICorner", { CornerRadius = UDim.new(0, 16) }, f) end
		if cr.CornerRadius.Scale == 0 and cr.CornerRadius.Offset < 14 then
			cr.CornerRadius = UDim.new(0, 16)
		end
		if stroke.Transparency < 0.82 then stroke.Transparency = 0.82 end
	end

	for _, d in ipairs(gui:GetDescendants()) do
		local cls = d.ClassName
		if cls == "Frame" or cls == "ScrollingFrame" or cls == "CanvasGroup" then
			pcall(soften, d)
		elseif cls == "UIStroke" and d.Name == "WuGlassRim" and panel and d.Parent ~= panel then
			-- 白色渐变边框只允许贴在最外层窗口上
			pcall(function() d:Destroy() end)
		end
	end
end

-- ---------- 无边界自由拖动（悬浮球 & 主 UI 均可拖至任意位置，含屏幕外） ----------
function Main.makeFreeDrag(handle, target, isBall)
	if not (handle and target) then return end
	if handle:GetAttribute("WuFreeDragBound") then return end
	handle:SetAttribute("WuFreeDragBound", true)
	local dragging, dragMoved = false, false
	local startInpPos, startObjPos, activeInput = nil, nil, nil
	handle.InputBegan:Connect(function(inp)
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
		dragging = true
		dragMoved = false
		activeInput = inp
		startInpPos = inp.Position
		startObjPos = target.Position
	end)
	UIS.InputChanged:Connect(function(inp)
		if not dragging or not startInpPos or not startObjPos then return end
		if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then return end
		if inp.UserInputType == Enum.UserInputType.Touch and activeInput and inp ~= activeInput then return end
		local d = inp.Position - startInpPos
		if d.Magnitude > 5 then dragMoved = true end
		-- 不做任何屏幕边界限制，允许拖到任意位置（含屏幕外）
		target.Position = UDim2.new(
			startObjPos.X.Scale,
			startObjPos.X.Offset + d.X,
			startObjPos.Y.Scale,
			startObjPos.Y.Offset + d.Y
		)
		if not isBall and target == Main.oasisPanel then
			Main._panelRestPos = target.Position
		end
	end)
	UIS.InputEnded:Connect(function(inp)
		if not dragging then return end
		if inp == activeInput or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			if isBall and dragMoved then
				Main._ballLastDragAt = os.clock()
			elseif not isBall and target == Main.oasisPanel then
				Main._panelRestPos = target.Position
			end
			dragging = false
			activeInput = nil
		end
	end)
end

-- 提亮卡片右上角的星星/拖拽/展开箭头等偏暗小图标（保留原本带颜色的高亮图标）
function Main.enhanceExpandChevrons(gui)
	if not gui then return end
	local softWhite = RGB(232, 238, 248)
	local function brighten(col)
		if not col then return softWhite end
		local ok, h, sat, val = pcall(function() return col:ToHSV() end)
		if not ok then return col:Lerp(softWhite, 0.72) end
		-- 已经有明显彩色的图标（如已收藏黄星、橙色高亮图标）保留原色
		if sat and sat > 0.35 then return col end
		if val and val < 0.78 then
			return col:Lerp(softWhite, 0.72)
		end
		return col:Lerp(softWhite, 0.35)
	end
	local function tweak(obj)
		if not (obj and obj.Parent) then return end
		if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
			local sx, sy = obj.AbsoluteSize.X, obj.AbsoluteSize.Y
			if sx >= 8 and sx <= 28 and sy >= 8 and sy <= 28 and math.abs(sx - sy) <= 10 then
				-- 跳过纯色背景图或未加载图片
				if obj.Image == "" then return end
				if obj.ImageTransparency > 0.14 then
					obj.ImageTransparency = 0.14
				end
				obj.ImageColor3 = brighten(obj.ImageColor3)
			end
		elseif obj:IsA("TextLabel") then
			local t = obj.Text
			if t == "v" or t == "V" or t == "^" or t == ">" or t == "▾" or t == "▸" or t == "⌄" or t == "›" or t == "▼" or t == "▲" then
				if obj.TextTransparency > 0.14 then
					obj.TextTransparency = 0.14
				end
				obj.TextColor3 = brighten(obj.TextColor3)
			end
		end
	end
	for _, d in ipairs(gui:GetDescendants()) do
		pcall(tweak, d)
	end
	if not gui:GetAttribute("WuChevWatch") then
		gui:SetAttribute("WuChevWatch", true)
		gui.DescendantAdded:Connect(function(d)
			task.defer(function() pcall(tweak, d) end)
		end)
	end
end

function Main.buildCategory(name, arr)
	if #arr == 0 then return end
	local tab = Main.tabs[name]
	if not tab then
		-- 2.6.x：自适应列数——固定建 2 列结构，按窗口宽度实时切换 1 / 2 列
		tab = Main.window:Tab({ Title = Main.tr(name), Icon = Config.Icons[name] or "layers", Columns = 2 })
		tab.WuAdaptive = true
		Main.tabs[name] = tab
		Main.langReg(name, function(t) tab:SetTitle(t) end)
		pcall(Main.applyPageColumns, tab, Main._colCount or 1)
	end
	local simpleToggles, simpleButtons, rich = {}, {}, {}
	for _, f in ipairs(arr) do
		if hasSettings(f) then
			rich[#rich + 1] = f
		elseif f.kind == "toggle" then
			simpleToggles[#simpleToggles + 1] = f
		else
			simpleButtons[#simpleButtons + 1] = f
		end
	end

	-- 简洁开关合并到一个分组里（2.6.0：分组只保留展开，不带开关）
	if #simpleToggles > 0 then
		local group = tab:Section({
			Title = Main.tr(name),
			Description = "基础开关",
		})
		Main.langReg(name, function(t) group:SetTitle(t) end)
		for _, f in ipairs(simpleToggles) do
			local tg
			tg = group:Toggle({
				Title = Main.tr(f.Name),
				Default = f.Enabled == true,
				Flag = ctlId(f),
				Callback = function(v)
					if v == f.Enabled then return end
					playToggleSfx(v)
					local r = f:Toggle(v)
					if r == false then setElem(tg, f.Enabled) end
				end,
			})
			f:Watch(function() setElem(tg, f.Enabled) end)
			f.ctl = tg
			Main.langReg(f.Name, function(t) pcall(tg.SetTitle, tg, t) end)
		end
	end

	-- 简洁按钮合并到一个分组里（只保留展开）
	if #simpleButtons > 0 then
		local group = tab:Section({
			Title = (#simpleToggles > 0) and (Main.tr(name) .. " · 操作") or Main.tr(name),
			Description = "点按执行或加载",
		})
		if #simpleToggles == 0 then
			Main.langReg(name, function(t) group:SetTitle(t) end)
		end
		if name == "独立项目" then
			Main._projectBtnEntries = Main._projectBtnEntries or {}
			pcall(function()
				group:Label({ Text = "状态说明", Value = " " })
			end)
		end
		for _, f in ipairs(simpleButtons) do
			local isGame = f.Category == "游戏脚本"
			local label = isGame and ("加载 " .. f.Name) or Main.tr(f.Name)
			local stKey, stMeta = Main.getProjectStatus(f)
			if stKey and stMeta then
				table.insert(Main._projectBtnEntries, { id = f.id, label = label, key = stKey, meta = stMeta })
			end
			local function runProject()
				if f.Enabled and f.def.once then Notify.push(f.Name, "已执行过", "info") return end
				f.Enabled = false
				f:Enable()
			end
			local btn = group:Button({
				Title = label,
				Callback = function()
					playClickSfx()
					if stKey == "discontinued" then
						Main.showProjectDialog(label, stKey, stMeta, nil)
						return
					elseif stKey == "untested" then
						Main.showProjectDialog(label, stKey, stMeta, runProject)
						return
					end
					runProject()
				end,
			})
			if not isGame and btn then
				Main.langReg(f.Name, function(t) pcall(btn.SetTitle, btn, t) end)
			end
		end
		if name == "独立项目" then
			task.delay(0.25, function() if Main.alive then pcall(Main.decorateProjectDots) pcall(Main.fixSectionBorders, Main.oasisGui or findOasisGui()) end end)
		end
	end

	-- 带设置项的功能单独生成可折叠 Module 卡片
	for _, f in ipairs(rich) do
		Main.addFeatureCard(tab, f)
	end
end

-- ---------- 2.6.3：欢迎页素材（W Logo 主视觉，内嵌 PNG，缺失时写入 WuScript/welcome_banner.png） ----------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64MAP = {}
for i = 1, #B64 do B64MAP[string.byte(B64, i)] = i - 1 end

local function b64decode(s)
	local chunks = {}
	local i, n = 1, #s
	while i <= n do
		local c1, c2, c3, c4 = s:byte(i), s:byte(i + 1), s:byte(i + 2), s:byte(i + 3)
		local v1, v2 = B64MAP[c1] or 0, B64MAP[c2] or 0
		local v3 = c3 and c3 ~= 61 and B64MAP[c3] or nil
		local v4 = c4 and c4 ~= 61 and B64MAP[c4] or nil
		chunks[#chunks + 1] = string.char(v1 * 4 + math.floor(v2 / 16))
		if v3 then chunks[#chunks + 1] = string.char((v2 % 16) * 16 + math.floor(v3 / 4)) end
		if v3 and v4 then chunks[#chunks + 1] = string.char((v3 % 4) * 64 + v4) end
		i += 4
	end
	return table.concat(chunks)
end

Main.logoB64 = table.concat({
    "iVBORw0KGgoAAAANSUhEUgAAA8AAAAFACAMAAABEJ+VYAAACK1BMVEX///8sR1guQVgxOFgxN1cqN00qQ1MpR1UuS1kpTFkyOFkrR1cnNVciKksdJlEUJEUR",
    "Ij4WNkYOLkAUG0ERGjoOGzYMJzoLLz8jJlYLMUAcQFApOGMdMVM2RXcyOWYpRGU3VXhJVpVOTo9JY4k0PXRMWoNCS3g2R1xHV2pES2Zia4ZUWnNNY3F0fJWj",
    "rcGWo7fM1uc1RGo8U2O6w9XS2uxTZXWMlatQVm5YZ4WRmrBndIq3vtLGy9ZtgJKrtcd5hZqEi6OZn6+jqrmssb6BiZ18h6KzusjJzNS9wctGVHpQXIZLYG4r",
    "LGEtPHM5SYpGSoZYXKJYZatmarZob7hpdsV0dslVV5h1fdKEgtqJiOSSjet6gtmDfMoxL2ctRXRuftFoZqZVaqwPGkBth9RXeLU5WIRkhsliXJ9UdplYeaZL",
    "cYh1bLVXaJVlhaxriLFYiaaak+aUitdpeKd2p8eGuNlwmsa3qf52d7V0lLyn1/qa2/dFaZiIqNKWzO3Euf+nmeyKyOTq5v/X1f6DxN5nmLbi3f+ZtuRql9hx",
    "sstch8GEicSw4PrGyf+4t/6o5fhJdqOorO1moruWmdhWkqpIdpZweq53hLeH1us6ZYqmtOq2yf6Ae7+Hl8qV4vdUhrdsquHF0f6ry/mSp9i40/1mpdhYmbNO",
    "gpyiwe5qsuJ3xNhcmMdncJeK5PR2zd8qVXM4c5AyYXxSpbpTrcVSuck+jKFIlKpfe8A7hJpLqLmb1L8UAAAAAXRSTlMAQObYZgAAgABJREFUeNrtvYmDG9Wd",
    "70tIt52lVFXtOlUtIqnbxm7vxm4b22AYbJh7zbTjtllsg80as8QJtHuGLA5LZjIZBggTQiYsYbhAQoYwXF4eWZi8yZ/36uy/31lKVVJVtTz3ngR1qaRWS7I+",
    "+v7Ob73mGmt94dovTv2ftKanptlix9O+Y3FfecBuVXdBC56dct+l4Ib/u+pc61zH6/IFz9Nr6/gRuMeIaz1d8Fgsft2+wb6nb33py9d+5Zph66vXTgdBx1xh",
    "vuhlyePQXPmpDrii79IJ8eOHZVcEjyN9NcoXPObXosg+HnHF3tNxFNOl7hWrJQ7FOf5D3sF4VPnrcdTgYg8e42Ve/++yZsAhW+bxjGttoEsdiGN148yarel1",
    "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",
})

function Main.ensureLogo()
	if not (isfile and writefile and (getcustomasset or getsynasset)) then return nil end
	local path = Config.Folder .. "/" .. Config.Files.Logo
	pcall(function()
		if makefolder and isfolder and not isfolder(Config.Folder) then makefolder(Config.Folder) end
		local have = false
		pcall(function() have = isfile(path) and #readfile(path) > 2000 end)
		if not have and type(Main.logoB64) == "string" and #Main.logoB64 > 100 then
			writefile(path, b64decode(Main.logoB64))
		end
	end)
	local fn = getcustomasset or getsynasset
	local aok, asset = pcall(fn, path)
	if aok and type(asset) == "string" and asset ~= "" then return asset end
	return nil
end


-- ---------- 2.6.x：自定义元素（把自绘 Frame 插进 Section：3D 视口 / 动效 Logo） ----------
local function addCustomElement(section, renderFn)
	local element = {
		Def = {}, Visible = true, Title = "", Children = {}, _mounts = {},
		Matches = function() return false end,
		Shown = function(self) return self.Visible ~= false end,
		Destroy = function() end,
	}
	function element:Mount(parent, maid, order)
		local ok, frame = pcall(renderFn, parent, maid)
		if ok and frame then
			frame.LayoutOrder = order or 0
			if maid then pcall(function() maid:Give(frame) end) end
			return frame
		end
		if not ok then warn("[巫 script] 自定义元素渲染失败：" .. tostring(frame)) end
		return nil
	end
	table.insert(section.Children, element)
	for _, view in ipairs(section._views or {}) do
		element:Mount(view.Frame, view.Maid, #section.Children)
	end
	return element
end

-- ---------- 2.6.x：可拖动旋转的 3D 虚拟形象视口（上下左右查看 / 双指或滚轮缩放 / 空闲自转） ----------
local AvatarViewer = {}
AvatarViewer.__index = AvatarViewer

local function clampNum(v, a, b) return math.max(a, math.min(b, v)) end

function AvatarViewer.new(parent, height)
	local self = setmetatable({}, AvatarViewer)
	self.height = height or 196
	self.yaw = math.rad(24)
	self.pitch = math.rad(-5)
	self.zoom = 1
	self.velYaw = 0
	self.dragging = false
	self.lastDrag = 0
	self.lastPos = nil
	self.touches = {}
	self.pinchDist = nil
	self.parts = {}
	self.center = Vector3.new(0, 0, 0)
	self.bboxH = 5
	self.loadToken = 0
	self.model = nil

	local root = new("Frame", {
		Name = "WuAvatarViewer",
		Size = (self.height and self.height > 0) and UDim2.new(1, 0, 0, self.height) or UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	self.root = root

	local vf = new("ViewportFrame", {
		Name = "Viewport",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = RGB(205, 208, 230),
		LightColor = RGB(255, 255, 255),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
	}, root)
	self.viewport = vf

	local cam = new("Camera", { Name = "Cam", FieldOfView = 32 }, vf)
	vf.CurrentCamera = cam
	self.cam = cam

	local overlay = new("TextButton", {
		Name = "Input",
		Text = "",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		Active = true,
		ZIndex = 5,
	}, root)
	self.overlay = overlay

	new("TextLabel", {
		Name = "Hint",
		Text = "拖动旋转 · 双指/滚轮缩放",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = RGB(150, 156, 170),
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.fromOffset(220, 14),
	}, root)

	local function findScroll(obj)
		local n = obj
		while n do
			if n:IsA("ScrollingFrame") then return n end
			n = n.Parent
		end
		return nil
	end
	local function lockScroll(on)
		local sf = self.scrollFrame
		if sf and sf.Parent then pcall(function() sf.ScrollingEnabled = not on end) end
	end

	overlay.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			self.dragging = true
			self.velYaw = 0
			self.lastPos = input.Position
			self.lastDrag = os.clock()
			if not self.scrollFrame then self.scrollFrame = findScroll(root) end
			lockScroll(true)   -- 拖动期间禁用滚动，上下拖动也能旋转
			if t == Enum.UserInputType.Touch then self.touches[input] = input.Position end
		end
	end)
	overlay.InputChanged:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch then
			self.touches[input] = input.Position
			local pts = {}
			for _, p in pairs(self.touches) do pts[#pts + 1] = p end
			if #pts >= 2 then
				local d = (pts[1] - pts[2]).Magnitude
				if self.pinchDist and self.pinchDist > 0 and d > 0 then
					self.zoom = clampNum(self.zoom * (d / self.pinchDist), 0.6, 2.2)
				end
				self.pinchDist = d
				self.dragging = false
				return
			end
			self.pinchDist = nil
		end
		if self.dragging and self.lastPos and (t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch) then
			local pos = input.Position
			local dx, dy = pos.X - self.lastPos.X, pos.Y - self.lastPos.Y
			self.lastPos = pos
			self.yaw = self.yaw + dx * 0.012
			self.pitch = clampNum(self.pitch + dy * 0.008, math.rad(-55), math.rad(55))
			self.velYaw = dx * 0.012
			self.lastDrag = os.clock()
		end
		if t == Enum.UserInputType.MouseWheel then
			self.zoom = clampNum(self.zoom + input.Position.Z * 0.08, 0.6, 2.2)
		end
	end)
	overlay.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch then
			self.touches[input] = nil
			self.pinchDist = nil
		end
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			if next(self.touches) == nil then
				self.dragging = false
				lockScroll(false)
			end
		end
	end)

	self.conn = RunService.RenderStepped:Connect(function(dt)
		if not self.root then return end
		if not self.root.Parent then
			-- 控件已被销毁却没走 Destroy：几秒后自动断开，避免渲染循环泄漏
			self._orphan = (self._orphan or 0) + dt
			if self._orphan > 3 then self:Destroy() end
			return
		end
		self._orphan = 0
		if not self.viewport.Visible then return end
		local sg = self._sg
		if not sg or not sg.Parent then
			sg = self.root:FindFirstAncestorOfClass("ScreenGui")
			self._sg = sg
		end
		if sg and not sg.Enabled then return end
		local pn = Main.oasisPanel
		if pn and pn.Parent and not pn.Visible and sg == Main.oasisGui then return end
		local now = os.clock()
		if not self.dragging then
			if math.abs(self.velYaw) > 0.0006 then
				self.yaw = self.yaw + self.velYaw
				self.velYaw = self.velYaw * 0.92
			elseif now - self.lastDrag > 1.6 and Main.animOn ~= false then
				self.yaw = self.yaw + dt * 0.5
			end
		end
		self:apply()
	end)
	return self
end

function AvatarViewer:apply()
	if not self.model or #self.parts == 0 then return end
	local key = self.yaw * 1000003 + self.pitch * 7919 + self.zoom * 104729 + (self.bboxH or 0)
	if key == self._key then return end
	self._key = key
	local R = CFrame.Angles(0, self.yaw, 0) * CFrame.Angles(self.pitch, 0, 0)
	local center = self.center
	for _, p in ipairs(self.parts) do
		local part = p.part
		if part and part.Parent then
			part.CFrame = R * (p.cf - center)
		end
	end
	local h = self.bboxH or 5
	local dist = (h * 0.58) / math.tan(math.rad(self.cam.FieldOfView * 0.5)) / self.zoom
	dist = clampNum(dist, 3, 40)
	self.cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, -dist), Vector3.new(0, 0, 0))
end

function AvatarViewer:setUser(userId)
	userId = tonumber(userId)
	if not userId then return end
	self.userId = userId
	self.loadToken = self.loadToken + 1
	local token = self.loadToken
	task.spawn(function()
		local ok, model = pcall(function()
			return Players:CreateHumanoidModelFromUserId(userId)
		end)
		if not ok or not model then
			if ok and model then pcall(function() model:Destroy() end) end
			return
		end
		if token ~= self.loadToken then pcall(function() model:Destroy() end) return end
		if self.model then pcall(function() self.model:Destroy() end) end
		self.parts = {}
		self.model = model
		model.Parent = self.viewport
		-- ViewportFrame 不模拟焊接：把饰品（头发等）按 AccessoryWeld 贴回头部
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Accessory") then
				local handle = d:FindFirstChild("Handle")
				if handle then
					for _, w in ipairs(d:GetDescendants()) do
						if w:IsA("Weld") and w.Part0 == handle and w.Part1 then
							pcall(function() handle.CFrame = w.Part1.CFrame * w.C1 * w.C0:Inverse() end)
						end
					end
				end
			end
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				table.insert(self.parts, { part = d, cf = d.CFrame })
			end
		end
		-- 用「身体部件」算包围盒（只看模型直接子级的 BasePart，不含饰品）：
		-- 翅膀 / 光环 / 超大饰品 / 没焊好留在原点的饰品会把整体包围盒撑得很大，镜头就被拉得很远
		local mn, mx
		local function grow(p)
			local c, sz = p.CFrame, p.Size
			local r, u, l = c.RightVector, c.UpVector, c.LookVector
			local ex = (math.abs(r.X) * sz.X + math.abs(u.X) * sz.Y + math.abs(l.X) * sz.Z) * 0.5
			local ey = (math.abs(r.Y) * sz.X + math.abs(u.Y) * sz.Y + math.abs(l.Y) * sz.Z) * 0.5
			local ez = (math.abs(r.Z) * sz.X + math.abs(u.Z) * sz.Y + math.abs(l.Z) * sz.Z) * 0.5
			local lo = Vector3.new(c.X - ex, c.Y - ey, c.Z - ez)
			local hi = Vector3.new(c.X + ex, c.Y + ey, c.Z + ez)
			mn = mn and Vector3.new(math.min(mn.X, lo.X), math.min(mn.Y, lo.Y), math.min(mn.Z, lo.Z)) or lo
			mx = mx and Vector3.new(math.max(mx.X, hi.X), math.max(mx.Y, hi.Y), math.max(mx.Z, hi.Z)) or hi
		end
		for _, ch in ipairs(model:GetChildren()) do
			if ch:IsA("BasePart") and ch.Name ~= "HumanoidRootPart" then pcall(grow, ch) end
		end
		if mn and mx then
			self.center = (mn + mx) * 0.5
			self.bboxH = clampNum(mx.Y - mn.Y, 3, 9)
			-- 离身体太远的游离部件（没焊上的饰品等）直接隐藏，不参与显示
			local lim = math.max(8, self.bboxH * 1.6)
			for _, p in ipairs(self.parts) do
				local part = p.part
				if part and part.Parent and (part.Position - self.center).Magnitude > lim then
					pcall(function() part.Transparency = 1 end)
				end
			end
		else
			local ok2, cf, size = pcall(function() return model:GetBoundingBox() end)
			if ok2 and cf and size then
				self.center = cf.Position
				self.bboxH = clampNum(size.Y, 3, 9)
			end
		end
		self._key = nil
		self:apply()
	end)
end

function AvatarViewer:Destroy()
	if self.conn then pcall(function() self.conn:Disconnect() end) self.conn = nil end
	if self.model then pcall(function() self.model:Destroy() end) self.model = nil end
end

function Main.openAvatarFullscreen()
	local v = Main.viewing
	if not v then return end
	if Main.fsGui then pcall(function() Main.fsGui:Destroy() end) Main.fsGui = nil end
	if Main.langGui then pcall(function() Main.langGui:Destroy() end) Main.langGui = nil end
	local sg = new("ScreenGui", { Name = "WuAvatarFullscreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3000 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.fsGui = sg
	local dim = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = sg,
	})
	local function close()
		pcall(function() sg:Destroy() end)
		if Main.fsGui == sg then Main.fsGui = nil end
	end
	dim.MouseButton1Click:Connect(close)
	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.86, 0, 0.86, 0),
		BackgroundColor3 = RGB(16, 18, 28),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Active = true,
		Parent = sg,
	})
	corner(card, 18)
	new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.75, Thickness = 1 }, card)
	-- 吞掉点击，避免点卡片内部也关闭
	new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1, Parent = card })
	local viewer = AvatarViewer.new(card, 0)
	viewer.root.Size = UDim2.fromScale(1, 1)
	viewer.root.ZIndex = 2
	viewer:setUser(v.id)
	sg.Destroying:Connect(function() pcall(viewer.Destroy, viewer) end)
	new("TextLabel", {
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -64, 0, 20),
		BackgroundTransparency = 1,
		Text = tostring(v.display or v.name) .. " (@" .. tostring(v.name) .. ")",
		TextColor3 = RGB(240, 242, 250),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 10,
		Parent = card,
	})
	local closeBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(36, 30),
		BackgroundColor3 = RGB(255, 255, 255),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Text = "✕",
		TextColor3 = RGB(240, 242, 250),
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		AutoButtonColor = true,
		ZIndex = 10,
		Parent = card,
	})
	corner(closeBtn, 8)
	closeBtn.MouseButton1Click:Connect(function()
		playClickSfx()
		close()
	end)
end


-- ---------- 2.6.x：欢迎页 Logo 动效（上下漂浮 + 呼吸 + 循环扫光） ----------
local function buildWelcomeLogo(parent)
	local wrap = new("Frame", {
		Name = "WuWelcomeLogo",
		Size = UDim2.new(1, 0, 0, 172),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, parent)

	local img = new("ImageLabel", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, -4, 1, -12),
		BackgroundTransparency = 1,
		Image = Main.ensureLogo() or "",
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
	}, wrap)
	corner(img, 12)

	local shine = new("Frame", {
		Name = "Shine",
		Size = UDim2.new(0.22, 0, 1, 0),
		Position = UDim2.new(-0.3, 0, 0, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, wrap)
	new("UIGradient", {
		Rotation = 0,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)

	-- 漂浮 + 呼吸
	task.spawn(function()
		local t0 = tick()
		while wrap.Parent and Main.alive do
			if Main.animOn ~= false then
				local t = tick() - t0
				img.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 1.4) * 3.2)
				img.Rotation = math.sin(t * 1.0) * 0.35
			end
			task.wait(0.03)
		end
	end)
	-- 循环扫光
	task.spawn(function()
		while wrap.Parent and Main.alive do
			if Main.animOn ~= false and wrap.Visible then
				shine.Position = UDim2.new(-0.3, 0, 0, 0)
				local tw = TweenService:Create(shine, TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = UDim2.new(1.2, 0, 0, 0) })
				tw:Play()
				tw.Completed:Wait()
				task.wait(1.4)
			else
				task.wait(0.5)
			end
		end
	end)
	return wrap
end

-- ---------- 2.6.3：欢迎页（侧栏最上方、默认打开；单列：上方介绍 → 中间 Logo → 下方更新说明与联系方式） ----------
Main.welcomeText = {
	about = "欢迎使用 巫 script —— 一款面向 Roblox 的一体化辅助工具。界面基于 OasisUI 打造，支持 9 套主题以及字体、透明度、圆角、动画速度自由调节；所有功能模块默认关闭、按需开启，安全可控。\n本版由 wu 维护，持续修复问题并打磨细节。如果你在使用过程中遇到问题，或者有想要的新功能、新建议，欢迎随时通过下方的联系方式找到作者。",
	features = "脚本内置 55+ 个功能，覆盖 10 大分类：基础功能（行走速度、跳跃高度、重力、视野 FOV、最大缩放等）、移动功能（飞行、穿墙、高跳、无限跳、巫墙跳、物理加速等）、视觉（全亮、无雾、夜视、FPS 上限、帧率优化、时间显示等）、战斗、自动化（反挂机、自动互动、快速互动等）、实用工具（点击传送、玩家进出提示、发送聊天等）、服务器、独立项目与游戏脚本。\n每个功能都经过原生重写与实测，带有设置项的功能会展开更多可调参数；部分独立项目和游戏脚本会根据当前所在游戏自动提示加载。",
	tips = "按 RightShift 可以随时显示或隐藏主窗口，也可以点击屏幕上的悬浮球打开界面。设置页里可以一键切换 9 套主题——蓝宝石、黑曜石、午夜蓝、深海、翡翠、琥珀、绯红、玫瑰、纸白，还能选择 Nunito 等字体，调整窗口透明度、圆角与动画速度。\n界面配置会自动保存到 WuScript 目录，下次启动自动恢复；「关于」页可以一键启动或停止全部功能、重置卡密与卸载脚本。首次使用需要输入卡密，验证通过后会自动记住，无需重复输入。",
	update = "2.6.3 更新：欢迎页移动到侧边栏最上方并设为启动默认页；页面改为单列布局——上方介绍文字、中间 W Logo 主视觉、下方更新说明与联系方式；只保留优化后的 W Logo 贴纸，移除其它装饰卡片；补充四段完整介绍文案，保留作者、QQ、Roblox 账号与一键复制按钮。\n2.6.0 更新：九个主题名称已汉化，下拉弹窗同步适配；字体下拉修复，可正常切换到 Nunito；界面文案精简，长描述默认隐藏；悬浮球改用更柔和、独立的开窗音，不再叠加普通点击声。",
}

function Main.buildWelcome(window)
	local tab = window:Tab({ Title = Main.tr("欢迎"), Icon = "sparkles", Id = "Welcome", Columns = 1 })
	Main.tabs["Welcome"] = tab
	Main.langReg("欢迎", function(t) tab:SetTitle(t) end)

	-- 上方：介绍文字（四段完整文案中的前三段）
	local intro = tab:Section({ Title = Main.tr("欢迎来到 巫 script"), Icon = "sparkles" })
	Main.langReg("欢迎来到 巫 script", function(t) intro:SetTitle(t) end)
	local function para(mod, titleKey, contentKey)
		local p = mod:Paragraph({ Title = Main.tr(titleKey), Content = Main.tr(contentKey) })
		Main.langReg(titleKey, function(t) p:SetTitle(t) end)
		Main.langReg(contentKey, function(t) p:SetContent(t) end)
		return p
	end
	para(intro, "关于 巫 script", "@about")
	para(intro, "功能一览", "@features")
	para(intro, "使用提示", "@tips")

	-- 中间：只保留这一张优化后的 W Logo 贴纸（漂浮 + 扫光动效）
	local logo = tab:Section({ Title = "巫 script", Icon = "star" })
	addCustomElement(logo, buildWelcomeLogo)

	-- 下方：更新说明
	local upd = tab:Section({ Title = Main.tr("更新说明"), Icon = "scroll-text" })
	Main.langReg("更新说明", function(t) upd:SetTitle(t) end)
	para(upd, "2.6.3 更新", "@update")

	-- 下方：联系方式（作者 / QQ / Roblox 账号 + 复制按钮）
	local contact = tab:Section({ Title = Main.tr("联系方式"), Icon = "message-circle" })
	Main.langReg("联系方式", function(t) contact:SetTitle(t) end)
	local la = contact:Label({ Text = Main.tr("作者"), Value = Config.Author })
	Main.langReg("作者", function(t) pcall(la.SetTitle, la, t) end)
	contact:Label({ Text = "QQ", Value = Config.QQ })
	local lr = contact:Label({ Text = Main.tr("Roblox 账号"), Value = Config.Roblox })
	Main.langReg("Roblox 账号", function(t) pcall(lr.SetTitle, lr, t) end)
	local btns = contact:ButtonRow({
		{ Title = Main.tr("复制 QQ"), Style = "Primary", Callback = function()
			playClickSfx()
			local ok = copyText(Config.QQ)
			Notify.push("联系方式", ok and ("已复制 QQ：" .. Config.QQ) or ("QQ：" .. Config.QQ), "success")
		end },
		{ Title = Main.tr("复制 Roblox 账号"), Callback = function()
			playClickSfx()
			local ok = copyText(Config.Roblox)
			Notify.push("联系方式", ok and ("已复制 Roblox 账号：" .. Config.Roblox) or ("Roblox 账号：" .. Config.Roblox), "success")
		end },
		{ Title = Main.tr("复制全部"), Callback = function()
			playClickSfx()
			local all = "作者：" .. Config.Author .. "\nQQ：" .. Config.QQ .. "\nRoblox：" .. Config.Roblox
			local ok = copyText(all)
			Notify.push("联系方式", ok and "已复制全部联系方式" or all, "success")
		end },
	})
	if btns and btns.SetButtonTitle then
		Main.langReg("复制 QQ", function(t) pcall(btns.SetButtonTitle, btns, 1, t) end)
		Main.langReg("复制 Roblox 账号", function(t) pcall(btns.SetButtonTitle, btns, 2, t) end)
		Main.langReg("复制全部", function(t) pcall(btns.SetButtonTitle, btns, 3, t) end)
	end
	return tab
end

-- ---------- 2.6.x：好友在线状态 / 资料 / 加入游戏 / 主页 / 复制名字 ----------
Main.friendPresence = {}
Main.friendInfo = {}
Main.gameCache = {}
Main.viewing = nil

local function findGlobalFn(name)
	local fn = nil
	pcall(function() if getgenv then fn = getgenv()[name] end end)
	if type(fn) ~= "function" then pcall(function() fn = rawget(getfenv(), name) end) end
	if type(fn) ~= "function" then pcall(function() fn = _G[name] end) end
	return fn
end

local function httpJson(method, url, body)
	local encoded = body and HttpService:JSONEncode(body) or nil
	local ok, res = pcall(function()
		return HttpService:RequestAsync({
			Url = url,
			Method = method,
			Headers = { ["Content-Type"] = "application/json" },
			Body = encoded,
		})
	end)
	if ok and type(res) == "table" and res.Success and type(res.Body) == "string" then
		local ok2, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if ok2 then return data end
	end
	local fn = findGlobalFn("request") or findGlobalFn("http_request") or findGlobalFn("request_async")
	if type(fn) == "function" then
		local ok3, r = pcall(fn, { Url = url, Method = method, Headers = { ["Content-Type"] = "application/json" }, Body = encoded })
		if ok3 and type(r) == "table" and type(r.Body) == "string" then
			local ok4, data = pcall(function() return HttpService:JSONDecode(r.Body) end)
			if ok4 then return data end
		end
	end
	return nil
end

local function presenceText(p)
	if not p then return "" end
	if p.online == false then return "离线" end
	local lt = tonumber(p.locationType) or 0
	if lt == 1 or lt == 4 then return "游戏中" end
	if lt == 3 or lt == 6 then return "Studio" end
	if lt == 0 or lt == 2 or lt == 5 then return "在线" end
	return "在线"
end

-- 在线状态：优先用引擎自带的 GetFriendsOnlineAsync（无需 cookie），拿不到时再试 presence API
function Main.fetchPresence(userIds)
	local out = {}
	local engineOk = false
	local ok, list = pcall(function()
		return me:GetFriendsOnlineAsync(200)
	end)
	if ok and type(list) == "table" then
		engineOk = true
		for _, f in ipairs(list) do
			local id = tostring(f.VisitorId or f.UserId or "")
			if id ~= "" then
				out[id] = {
					online = f.IsOnline ~= false,
					locationType = tonumber(f.LocationType) or 0,
					lastLocation = tostring(f.LastLocation or ""),
					placeId = tonumber(f.PlaceId),
					gameId = f.GameId and tostring(f.GameId) or nil,
				}
			end
		end
	end
	if engineOk then
		-- GetFriendsOnlineAsync 只返回在线好友：没出现在里面的就是离线
		for _, id in ipairs(userIds or {}) do
			local k = tostring(id)
			if not out[k] then out[k] = { online = false, locationType = 0, lastLocation = "" } end
		end
		return out
	end
	local ids = {}
	for _, id in ipairs(userIds or {}) do
		local n = tonumber(id)
		if n then ids[#ids + 1] = n end
	end
	local i = 1
	while i <= #ids do
		local batch = {}
		for j = i, math.min(i + 99, #ids) do batch[#batch + 1] = ids[j] end
		local data = httpJson("POST", "https://presence.roblox.com/v1/presence/users", { userIds = batch })
		if type(data) == "table" and type(data.userPresences) == "table" then
			for _, p in ipairs(data.userPresences) do
				local t = tonumber(p.userPresenceType) or 0
				out[tostring(p.userId)] = {
					online = t > 0,
					locationType = (t == 2) and 4 or (t == 3 and 3 or 2),
					lastLocation = tostring(p.lastLocation or ""),
					placeId = tonumber(p.placeId),
					gameId = p.gameId and tostring(p.gameId) or nil,
				}
			end
		end
		i = i + 100
	end
	return out
end

function Main.gameName(placeId)
	placeId = tonumber(placeId)
	if not placeId then return nil end
	if Main.gameCache[placeId] then return Main.gameCache[placeId] end
	local ok, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(placeId) end)
	if ok and type(info) == "table" and info.Name then
		Main.gameCache[placeId] = tostring(info.Name)
		return Main.gameCache[placeId]
	end
	return nil
end

function Main.updateViewInfo()
	local v = Main.viewing
	if not v or not me then return end
	if Main.mineName then pcall(Main.mineName.SetValue, Main.mineName, tostring(v.display or v.name) .. " (@" .. tostring(v.name) .. ")") end
	if v.isSelf then
		if Main.viewStatus then pcall(Main.viewStatus.SetValue, Main.viewStatus, "在线") end
		if Main.viewGame then pcall(Main.viewGame.SetValue, Main.viewGame, "加载中…") end
		task.spawn(function()
			local name = Main.gameName(game.PlaceId)
			if Main.viewing == v and Main.viewGame then
				pcall(Main.viewGame.SetValue, Main.viewGame, name or ("PlaceId " .. tostring(game.PlaceId)))
			end
		end)
		return
	end
	local p = Main.friendPresence and Main.friendPresence[tostring(v.id)]
	if Main.viewStatus then pcall(Main.viewStatus.SetValue, Main.viewStatus, presenceText(p)) end
	if Main.viewGame then
		if p and p.online and p.placeId then
			pcall(Main.viewGame.SetValue, Main.viewGame, "加载中…")
			task.spawn(function()
				local name = Main.gameName(p.placeId)
				if Main.viewing == v and Main.viewGame then
					pcall(Main.viewGame.SetValue, Main.viewGame, name or ("PlaceId " .. tostring(p.placeId)))
				end
			end)
		elseif p and p.online and p.lastLocation ~= "" then
			pcall(Main.viewGame.SetValue, Main.viewGame, tostring(p.lastLocation))
		elseif p and p.online then
			pcall(Main.viewGame.SetValue, Main.viewGame, "游戏中（位置未知）")
		else
			pcall(Main.viewGame.SetValue, Main.viewGame, "-")
		end
	end
end

function Main.showSelf()
	if not me then return end
	Main.viewing = { id = me.UserId, name = me.Name, display = me.DisplayName, isSelf = true }
	if Main.avatarViewer then
		Main.avatarViewer:setUser(me.UserId)
	else
		task.delay(0.4, function()
			if Main.avatarViewer and Main.viewing and Main.viewing.isSelf then Main.avatarViewer:setUser(me.UserId) end
		end)
	end
	Main.updateViewInfo()
end

function Main.showFriend(userId)
	userId = tonumber(userId)
	if not userId then return end
	local info = Main.friendInfo and Main.friendInfo[tostring(userId)]
	if not info then return end
	Main.viewing = { id = userId, name = info.Username, display = info.DisplayName, isSelf = (me and userId == me.UserId) or false }
	if Main.avatarViewer then Main.avatarViewer:setUser(userId) end
	Main.updateViewInfo()
end

function Main.joinViewing()
	local v = Main.viewing
	if not v then return end
	if v.isSelf then Notify.push("加入游戏", "当前查看的是你自己的形象", "info") return end
	local p = Main.friendPresence and Main.friendPresence[tostring(v.id)]
	if not p or not p.online then
		Notify.push("加入游戏", "对方当前不在线", "warn")
		return
	end
	if p.placeId and p.gameId then
		local ok, err = pcall(function()
			game:GetService("TeleportService"):TeleportToPlaceInstance(p.placeId, p.gameId, me)
		end)
		if ok then Notify.push("加入游戏", "正在加入 " .. tostring(v.display or v.name) .. " 的游戏…", "success")
		else Notify.push("加入游戏", "传送失败：" .. tostring(err):sub(1, 60), "error") end
		return
	end
	-- 当前版本拿不到对方服务器信息：打开对方主页，可手动点「加入」
	Notify.push("加入游戏", "未获取到对方所在服务器，已打开对方主页", "info")
	Main.openViewingProfile()
end

function Main.openViewingProfile()
	local v = Main.viewing
	if not v then return end
	local url = "https://www.roblox.com/users/" .. tostring(v.id) .. "/profile"
	-- Roblox 自带内置浏览器（移动端可用）
	local okGui = pcall(function()
		game:GetService("GuiService"):OpenBrowserWindow(url)
	end)
	if okGui then
		Notify.push("主页", "已在浏览器打开主页", "success")
		return
	end
	for _, name in ipairs({ "openurl", "openbrowser", "open_url", "openUrl" }) do
		local fn = findGlobalFn(name)
		if type(fn) == "function" then
			local ok = pcall(fn, url)
			if ok then
				Notify.push("主页", "已在浏览器打开主页", "success")
				return
			end
		end
	end
	copyText(url)
	Notify.push("主页", "已复制主页链接：" .. url, "info")
end

function Main.copyViewingName()
	local v = Main.viewing
	if not v then return end
	local txt = tostring(v.name or "")
	local ok = copyText(txt)
	Notify.push("复制名字", ok and ("已复制：" .. txt) or txt, "success")
end

function Main.refreshProfile()
	if not me then return end
	local r = Main.mineRows or {}
	local function setv(key, v) if r[key] then pcall(r[key].SetValue, r[key], tostring(v)) end end
	setv("display", me.DisplayName)
	setv("name", "@" .. tostring(me.Name))
	setv("uid", me.UserId)
	setv("age", tostring(me.AccountAge) .. " 天")
	task.spawn(function()
		local name = Main.gameName(game.PlaceId)
		setv("game", name or ("PlaceId " .. tostring(game.PlaceId)))
	end)
end

function Main.refreshFriends()
	if not me or not Main.mineFriends then return end
	task.spawn(function()
		local items, total, capped = {}, 0, false
		local infos = {}
		pcall(function()
			local pages = Players:GetFriendsAsync(me.UserId)
			local guard = 0
			repeat
				guard += 1
				for _, f in ipairs(pages:GetCurrentPage()) do
					total += 1
					local id = tostring(f.Id)
					infos[id] = { Username = f.Username, DisplayName = f.DisplayName }
					if #items < 60 then
						table.insert(items, {
							Id = id,
							Title = tostring(f.DisplayName or f.Username or "?"),
							Subtitle = "@" .. tostring(f.Username or "?"),
							Image = "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=48&h=48",
							Value = "",
						})
					else
						capped = true
					end
				end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			until guard > 10
		end)
		Main.friendInfo = infos
		if Main.mineFriends then pcall(Main.mineFriends.SetItems, Main.mineFriends, items) end
		if Main.mineRows and Main.mineRows.friends then
			pcall(Main.mineRows.friends.SetValue, Main.mineRows.friends, tostring(total) .. (capped and "+" or ""))
		end
		-- 在线状态（Presence API）
		local ids = {}
		for _, it in ipairs(items) do ids[#ids + 1] = tonumber(it.Id) end
		local pres = Main.fetchPresence(ids)
		Main.friendPresence = pres or {}
		for _, it in ipairs(items) do
			it.Value = presenceText(Main.friendPresence[it.Id])
		end
		if Main.mineFriends then pcall(Main.mineFriends.SetItems, Main.mineFriends, items) end
		if Main.viewing and not Main.viewing.isSelf then Main.updateViewInfo() end
	end)
end

function Main.copyProfile()
	if not me then return end
	local r = Main.mineRows or {}
	local function v(key) return (r[key] and r[key].Value) or "-" end
	local txt = "【巫 script 资料】\n显示名称：" .. tostring(me.DisplayName)
		.. "\n用户名：@" .. tostring(me.Name)
		.. "\nUserId：" .. tostring(me.UserId)
		.. "\n账号年龄：" .. tostring(me.AccountAge) .. " 天"
		.. "\n好友数量：" .. tostring(v("friends"))
		.. "\n当前游戏：" .. tostring(v("game"))
	local ok = copyText(txt)
	Notify.push("我的资料", ok and "已复制个人资料" or "复制失败", ok and "success" or "warn")
end

function Main.buildMine(window)
	local tab = window:Tab({ Title = Main.tr("我的"), Icon = "user", Columns = 2 })
	Main.tabs["我的"] = tab
	Main.langReg("我的", function(t) tab:SetTitle(t) end)
	Main.friendPresence = {}
	Main.friendInfo = {}

	-- 3D 形象（左列）：可拖动旋转的 3D 虚拟形象 + 个人资料 / 好友资料
	local avatarSec = tab:Section({ Title = Main.tr("3D 形象"), Icon = "box", Side = "Left" })
	Main.langReg("3D 形象", function(t) avatarSec:SetTitle(t) end)
	addCustomElement(avatarSec, function(parent, maid)
		local viewer = AvatarViewer.new(parent, 196)
		if maid then pcall(function() maid:Give(viewer) end) end
		Main.avatarViewer = viewer
		if Main.viewing then
			local vid = Main.viewing.id
			task.defer(function() if Main.viewing and Main.viewing.id == vid then viewer:setUser(vid) end end)
		end
		return viewer.root
	end)
	Main.mineName = avatarSec:Label({ Text = Main.tr("当前查看"), Value = "-" })
	Main.langReg("当前查看", function(t) pcall(Main.mineName.SetTitle, Main.mineName, t) end)
	Main.viewStatus = avatarSec:Label({ Text = Main.tr("状态"), Value = "-" })
	Main.langReg("状态", function(t) pcall(Main.viewStatus.SetTitle, Main.viewStatus, t) end)
	Main.viewGame = avatarSec:Label({ Text = Main.tr("正在玩"), Value = "-" })
	Main.langReg("正在玩", function(t) pcall(Main.viewGame.SetTitle, Main.viewGame, t) end)
	local aBtns = avatarSec:ButtonRow({
		{ Title = Main.tr("加入游戏"), Style = "Primary", Callback = function() playClickSfx() Main.joinViewing() end },
		{ Title = Main.tr("看主页"), Callback = function() playClickSfx() Main.openViewingProfile() end },
		{ Title = Main.tr("复制名字"), Callback = function() playClickSfx() Main.copyViewingName() end },
	})
	if aBtns and aBtns.SetButtonTitle then
		Main.langReg("加入游戏", function(t) pcall(aBtns.SetButtonTitle, aBtns, 1, t) end)
		Main.langReg("看主页", function(t) pcall(aBtns.SetButtonTitle, aBtns, 2, t) end)
		Main.langReg("复制名字", function(t) pcall(aBtns.SetButtonTitle, aBtns, 3, t) end)
	end
	local selfBtn = avatarSec:Button({ Title = Main.tr("查看我的形象"), Icon = "user", Callback = function() playClickSfx() Main.showSelf() end })
	Main.langReg("查看我的形象", function(t) pcall(selfBtn.SetTitle, selfBtn, t) end)
	local fsBtn = avatarSec:Button({ Title = Main.tr("全屏查看"), Icon = "maximize-2", Callback = function() playClickSfx() Main.openAvatarFullscreen() end })
	Main.langReg("全屏查看", function(t) pcall(fsBtn.SetTitle, fsBtn, t) end)

	-- 我的资料（右列）
	local info = tab:Section({ Title = Main.tr("我的资料"), Icon = "id-card", Side = "Right" })
	Main.langReg("我的资料", function(t) info:SetTitle(t) end)
	Main.mineRows = {}
	local function row(key, title)
		local l = info:Label({ Text = Main.tr(title), Value = "-" })
		Main.mineRows[key] = l
		Main.langReg(title, function(t) pcall(l.SetTitle, l, t) end)
	end
	row("display", "显示名称")
	row("name", "用户名")
	row("uid", "UserId")
	row("age", "账号年龄")
	row("friends", "好友数量")
	row("game", "当前游戏")
	local pBtns = info:ButtonRow({
		{ Title = Main.tr("复制资料"), Style = "Primary", Callback = function() playClickSfx() Main.copyProfile() end },
		{ Title = Main.tr("刷新"), Callback = function() playClickSfx() Main.refreshProfile() end },
	})
	if pBtns and pBtns.SetButtonTitle then
		Main.langReg("复制资料", function(t) pcall(pBtns.SetButtonTitle, pBtns, 1, t) end)
		Main.langReg("刷新", function(t) pcall(pBtns.SetButtonTitle, pBtns, 2, t) end)
	end

	-- 好友（右列）：显示在线状态，点按查看好友形象 / 资料
	local friendsSec = tab:Section({ Title = Main.tr("好友"), Icon = "users", Side = "Right" })
	Main.langReg("好友", function(t) friendsSec:SetTitle(t) end)
	Main.mineFriends = friendsSec:List({
		Title = Main.tr("好友列表"),
		Items = {},
		Height = 220,
		Empty = Main.tr("暂无好友数据"),
		Callback = function(item)
			playClickSfx()
			if item and item.Id then Main.showFriend(item.Id) end
		end,
	})
	Main.langReg("好友列表", function(t) pcall(Main.mineFriends.SetTitle, Main.mineFriends, t) end)
	local rBtn = friendsSec:Button({ Title = Main.tr("刷新好友"), Icon = "refresh-cw", Callback = function() playClickSfx() Main.refreshFriends() end })
	Main.langReg("刷新好友", function(t) pcall(rBtn.SetTitle, rBtn, t) end)

	Main.showSelf()
	Main.refreshProfile()
	Main.refreshFriends()
	return tab
end

function Main.build(onProgress)
	local function _report(cur, tot, msg)
		if type(onProgress) == "function" then pcall(onProgress, cur, tot, msg) end
		task.wait()
	end
	-- 读取上次选择的语言
	local savedLang = readf(Config.Folder .. "/lang.txt")
	if savedLang then
		for _, l in ipairs(Main.langs) do
			if l.id == savedLang then Main.lang = savedLang break end
		end
	end
	pcall(Main.rebuildOasisI18n)
	local Window = Oasis:CreateWindow({
		Title = Config.Name,
		Subtitle = "by " .. Config.Author,
		Icon = "sparkles",
		Folder = Config.Folder,
		Size = UDim2.fromOffset(780, 520),
		MinSize = Vector2.new(520, 340),
		SidebarWidth = (UIS.TouchEnabled or ((WS.CurrentCamera and WS.CurrentCamera.ViewportSize.X) or 1280) < 960) and 130 or 160,
		Theme = "Sapphire",
		ThemeOverrides = {
			WindowTransparency = 0.90,
			CardTransparency = 0.95,
			FieldTransparency = 0.90,
			CornerRadius = 20,
			AnimationSpeed = 0.22,
			Font = "Pixel",
		},
		Tags = { { Text = "v" .. Config.Version, Color = RGB(92, 184, 128) } },
		ToggleKey = Enum.KeyCode.RightShift,
		Search = true,
		Resizable = true,
		Draggable = true,
		Minimizable = true,
		CloseAction = "Hide",
		Settings = true,
		AutoLoad = false,
		GuiName = "WuScriptOasisUI",
		Visible = (not Main._introActive),
		User = {
			Name = (me and me.DisplayName) or nil,
			Subtitle = "我的信息 · @" .. tostring(me and me.Name or ""),
			Callback = function()
				if Main.tabs and Main.tabs["我的"] then
					pcall(function() Main.window:SelectTab(Main.tabs["我的"]) end)
				end
			end,
		},
	})
	Main.window, Main.tabs = Window, {}
	Lib = Oasis
	-- 2.6.x：按当前窗口宽度决定分类页列数（宽 → 一列，窄 → 两列）
	Main._colCount = Main.adaptiveCount()

	-- 2.6.0：长描述默认隐藏（用户手动打开过就尊重保存值）
	if Window.Interface.Descriptions == nil then Window.Interface.Descriptions = false end

	local groups, order = Features.byCategory()
	local validOrders = {}
	for _, name in ipairs(order) do
		local arr = groups[name]
		if arr and #arr > 0 then table.insert(validOrders, name) end
	end
	-- 步骤：欢迎页(1) + 各分类页(#validOrders) + 关于页(1) + 我的页(1)
	local _step, _total = 0, (#validOrders + 3)

	-- 2.6.3：欢迎页放在侧边栏最上方并默认打开（单列布局）
	_step += 1
	_report(_step, _total, "正在构建 欢迎页...")
	local okW, errW = pcall(Main.buildWelcome, Window)
	if not okW then warn("[巫 script] 欢迎页构建失败：" .. tostring(errW)) end

	-- 分类页（逐个 pcall 保护 + 逐帧让出，避免单帧卡顿）
	local builtTabs = 0
	for i, name in ipairs(validOrders) do
		local arr = groups[name]
		_step += 1
		_report(_step, _total, "正在加载 " .. tostring(name) .. " (" .. i .. "/" .. #validOrders .. ")")
		local ok, err = pcall(Main.buildCategory, name, arr)
		if ok then
			builtTabs += 1
		else
			warn("[巫 script] 分类「" .. tostring(name) .. "」构建失败：" .. tostring(err))
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", { Title = Config.Name, Text = "分类失败：" .. tostring(name) .. " " .. tostring(err):sub(1, 50), Duration = 8 })
			end)
		end
	end
	if builtTabs == 0 then
		warn("[巫 script] 警告：Features.list 当前数量为 " .. tostring(#Features.list))
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", { Title = Config.Name, Text = "未检测到功能分类（总数：" .. tostring(#Features.list) .. "），请重开游戏再试", Duration = 8 })
		end)
	end

	_step += 1
	_report(_step, _total, "正在构建 关于与设置...")
	-- 关于页（2.6.0：分组只保留展开，不带开关）
	local about = Window:Tab({ Title = Main.tr("关于"), Icon = "info", Columns = 2 })
	about.WuAdaptive = true
	Main.tabs["关于"] = about
	Main.langReg("关于", function(t) about:SetTitle(t) end)
	pcall(Main.applyPageColumns, about, Main._colCount or 1)
	local ctrl = about:Section({ Title = Main.tr("控制"), Description = "一键初始化或停止所有功能" })
	Main.langReg("控制", function(t) ctrl:SetTitle(t) end)
	Main.stat = ctrl:Label({ Text = Main.tr("状态"), Value = Main.tr("未初始化") })
	Main.langReg("状态", function(t) pcall(Main.stat.SetTitle, Main.stat, t) end)
	ctrl:ButtonRow({
		{ Title = Main.tr("一键启动"), Style = "Primary", Callback = function() playClickSfx() Main.initAll() end },
		{ Title = Main.tr("停止功能"), Style = "Danger", Callback = function() playClickSfx() Main.stopAll() end },
	})
	Main.refreshStatus()

	local glassMod = about:Section({ Title = Main.tr("液态玻璃增强"), Description = "在 OasisUI 上叠加高光边缘、文字锐化与轻模糊" })
	Main.langReg("液态玻璃增强", function(t) glassMod:SetTitle(t) end)
	glassMod:Toggle({ Title = "轻度背景模糊", Default = Main.glassBlurOn, Flag = "wu_glass_blur", Callback = function(v)
		Main.glassBlurOn = v and true or false
		Main.refreshBlur()
	end })
	glassMod:Slider({ Title = "模糊强度", Min = 0, Max = 14, Default = Main.glassBlurSize, Step = 1, Flag = "wu_glass_blursize", Callback = function(v)
		Main.glassBlurSize = tonumber(v) or 5
		Main.refreshBlur()
	end })
	glassMod:Toggle({ Title = "高光玻璃边缘", Default = Main.glassRimOn, Flag = "wu_glass_rim", Callback = function(v)
		Main.glassRimOn = v and true or false
		if Main.oasisPanel then
			local r = Main.oasisPanel:FindFirstChild("WuGlassRim")
			if r then r.Enabled = Main.glassRimOn end
		end
	end })
	glassMod:Toggle({ Title = "平直扫光动效", Default = Main.glassSweepOn, Flag = "wu_glass_sweep", Callback = function(v)
		Main.glassSweepOn = v and true or false
	end })
	glassMod:Toggle({ Title = "亮背景文字描边锐化", Default = Main.glassTextCrisp, Flag = "wu_glass_crisp", Callback = function(v)
		Main.glassTextCrisp = v and true or false
		if Main.oasisGui then
			for _, d in ipairs(Main.oasisGui:GetDescendants()) do
				if d:IsA("TextLabel") or d:IsA("TextButton") then
					-- 像素字体不加描边（会糊），保持清晰
					d.TextStrokeTransparency = (Main.glassTextCrisp and not isPixelFontObj(d)) and 0.72 or 1
				end
			end
		end
	end })
	glassMod:Dropdown({ Title = Main.tr("背景图"), Values = Main.bgChoices, Default = "关闭", Flag = "wu_bg", Callback = function(v) Main.applyBg(v) end })
	glassMod:Slider({ Title = Main.tr("字号缩放"), Min = 90, Max = 140, Default = 100, Step = 5, Suffix = "%", Flag = "wu_textsize", Callback = function(v) Main.setTextScale(v) end })
	glassMod:Toggle({ Title = Main.tr("加粗字体"), Default = Main.boldOn, Flag = "wu_bold", Callback = function(v) Main.setBold(v) end })
	glassMod:Toggle({ Title = Main.tr("像素字体"), Description = "默认像素字体（PressStart2P）；关闭后改用 Montserrat", Default = true, Flag = "wu_pixelfont", Callback = function(v)
		if not Oasis or not Oasis.Theme then return end
		if v then Oasis.Theme.Set({ Font = "Pixel" }) else Oasis.Theme.Set({ Font = "Montserrat" }) end
	end })
	glassMod:Button({ Title = "重新应用圆角/小球玻璃", Callback = function()
		playClickSfx()
		Main.roundOasis(Main.oasisGui, Main.oasisPanel)
		Main.styleOasisBall(Main.oasisGui, Main.oasisPanel)
		Main.i18nAll()
	end })
	glassMod:Toggle({ Title = "开关空灵音效", Default = Main.sfxOn, Flag = "wu_sfx_on", Callback = function(v)
		Main.sfxOn = v and true or false
		if Main.sfxOn then playToggleSfx(true) end
	end })
	glassMod:Slider({ Title = Main.tr("音效音量"), Min = 0, Max = 80, Default = 24, Step = 2, Suffix = "%", Flag = "wu_sfx_vol", Callback = function(v)
		Main.sfxVolume = (tonumber(v) or 14) / 100
	end })
	glassMod:Button({ Title = "试听开关音效", Callback = function() playToggleSfx(true) end })
	glassMod:Button({ Title = "试听点击音效", Callback = function() playClickSfx() end })
	glassMod:Button({ Title = "试听开窗音效", Callback = function() playOpenSfx() end })
	glassMod:Button({ Title = "预览扫光", Callback = function() playClickSfx() Main.sweepOasis(Main.oasisPanel, 3.6) end })
	glassMod:Toggle({ Title = Main.tr("更多界面动画"), Description = "Logo 漂浮扫光、卡片入场、小球呼吸、背景缓慢缩放", Default = Main.animOn, Flag = "wu_anim", Callback = function(v)
		Main.animOn = v and true or false
	end })

	local info = about:Section({ Title = Main.tr("信息"), Description = Config.Name .. " " .. Config.Version })
	Main.langReg("信息", function(t) info:SetTitle(t) end)
	info:Label({ Text = "UI", Value = "OasisUI" })
	info:Label({ Text = "作者", Value = Config.Author })
	info:Label({ Text = "QQ", Value = Config.QQ })
	info:Label({ Text = "Roblox 账号", Value = Config.Roblox })
	info:Label({ Text = Main.tr("快捷键"), Value = "RightShift 显示/隐藏" })
	info:Button({ Title = Main.tr("复制联系方式"), Callback = function()
		playClickSfx()
		Notify.push("联系", copyText(Config.QQ) and ("已复制：" .. Config.QQ) or Config.QQ, "info")
	end })

	local acc = about:Section({ Title = Main.tr("账号"), Description = "卡密与卸载管理" })
	Main.langReg("账号", function(t) acc:SetTitle(t) end)
	acc:Button({ Title = Main.tr("重置卡密"), Confirm = "再次点击确认重置", Callback = function()
		playClickSfx()
		if delfile and isfile and isfile(Config.Files.Key) then pcall(delfile, Config.Files.Key) else writef(Config.Files.Key, "") end
		writef(Config.Files.ForceKey, "1")
		Notify.push("卡密", "已重置", "success")
	end })
	acc:Button({ Title = Main.tr("卸载脚本"), Style = "Danger", Confirm = "再次点击确认卸载", Callback = function()
		playClickSfx()
		Main.Destroy()
	end })

	_step += 1
	_report(_step, _total, "正在加载 个人资料与好友...")
	-- 2.6.x：「我的」页签（3D 形象 / 我的资料 / 好友）—— 放在脚本最后一个板块
	local okM, errM = pcall(Main.buildMine, Window)
	if not okM then warn("[巫 script] 我的页构建失败：" .. tostring(errM)) end

	-- 2.6.3：启动后默认打开欢迎页（置顶）
	if Main.tabs["Welcome"] then
		pcall(function() Window:SelectTab(Main.tabs["Welcome"]) end)
	end

	-- 后续注册的外部功能自动补进对应分类
	Features.regSubs[function(f)
		if not Main.alive or not Main.window then return end
		local tab = Main.tabs[f.Category]
		if not tab then
			tab = Main.window:Tab({ Title = Main.tr(f.Category), Icon = Config.Icons[f.Category] or "layers", Columns = 2 })
			tab.WuAdaptive = true
			Main.tabs[f.Category] = tab
			pcall(Main.applyPageColumns, tab, Main._colCount or 1)
		end
		Main.addFeatureCard(tab, f)
	end] = true
end

function Main.prompts()
	for _, f in ipairs(Features.list) do
		if (f.Category == "独立项目" or f.Category == "游戏脚本") and f.def.match and not f.Enabled and not env["__WU_PROMPT_" .. f.id] then
			local ok, hit = pcall(f.def.match)
			if ok and hit then
				env["__WU_PROMPT_" .. f.id] = true
				UI.Confirm("检测到「" .. f.Name .. "」", "当前游戏有专用脚本，是否启动？", function() f:Enable() end, { yes = "启动" })
			end
		end
	end
	if not env.__WU_SHARE_CHECKED then
		env.__WU_SHARE_CHECKED = true
		task.spawn(function()
			task.wait(2)
			local hit
			for i = 1, 3 do
				hit = Main.resolveDontStop()
				if hit ~= nil then break end
				task.wait(2)
			end
			if not Main.alive or hit == nil then return end
			Main.dontStopMatched = hit == true
			local f = Features.byId.g_dontstop
			if hit and f and not f.Enabled and not env.__WU_PROMPT_g_dontstop then
				env.__WU_PROMPT_g_dontstop = true
				UI.Confirm("检测到「不要停下」", "当前游戏有专用脚本，是否启动？", function() f:Enable() end, { yes = "启动" })
			end
		end)
	end
end

function Main.Destroy()
	if not Main.alive then return end
	Main.alive = false
	Notify.dead = true
	Features.destroyAll()
	Perf.destroy()
	Main.destroyBlur()
	if Main.gate then pcall(function() Main.gate:Destroy() end) Main.gate = nil end
	Main._introActive = false
	if Main.introGui then pcall(function() Main.introGui:Destroy() end) Main.introGui = nil end
	if Main.projDlgGui then pcall(function() Main.projDlgGui:Destroy() end) Main.projDlgGui = nil end
	local _ib = Lighting:FindFirstChild("WuScriptIntroBlur") if _ib then pcall(function() _ib:Destroy() end) end
	if Main.fsGui then pcall(function() Main.fsGui:Destroy() end) Main.fsGui = nil end
	if Main.langGui then pcall(function() Main.langGui:Destroy() end) Main.langGui = nil end
	if UI.gui then pcall(function() UI.gui:Destroy() end) end
	if Oasis then
		pcall(function()
			if type(Oasis.Unload) == "function" then Oasis:Unload()
			elseif Main.window and type(Main.window.Unload) == "function" then Main.window:Unload()
			elseif Main.window and type(Main.window.Destroy) == "function" then Main.window:Destroy() end
		end)
	end
	if env.__WU_UI and env.__WU_UI.Destroy == Main.Destroy then env.__WU_UI = nil end
end

local function isValidOasisSrc(src)
	return type(src) == "string" and #src > 100 and not src:match("^%s*<")
end

local function fetchLibWithTimeout(url, timeoutSec)
	local done, src, err = false, nil, nil
	task.spawn(function()
		local ok, res = pcall(function() return game:HttpGet(url) end)
		if ok then src = res else err = tostring(res) end
		done = true
	end)
	local t0 = os.clock()
	while not done and (os.clock() - t0 < (timeoutSec or 8)) and Main.alive do
		task.wait(0.05)
	end
	if not done then return nil, "请求超时" end
	if not isValidOasisSrc(src) then return nil, err or "下载内容无效" end
	return src, nil
end

function Main.loadLib()
	local cacheFile = (Config.Folder or "WuScript") .. "/oasis_cache.lua"
	local function tryRun(src)
		if not isValidOasisSrc(src) then return false, "源码无效" end
		local ok, res = pcall(function()
			local chunk, err = loadstring(src)
			assert(chunk, err)
			return chunk()
		end)
		if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
			Oasis = res
			Lib = res
			pcall(Main.setupPixelFont)
			return true, nil
		end
		return false, ok and "库返回了无效内容" or tostring(res)
	end

	-- 1) 优先复用内存缓存（重复执行秒开，不再卡在拉取 OasisUI）
	if isValidOasisSrc(env.__WU_OASIS_SRC) then
		local ok = tryRun(env.__WU_OASIS_SRC)
		if ok then return true end
		env.__WU_OASIS_SRC = nil
	end

	-- 2) 其次尝试本地文件缓存
	local diskSrc = nil
	pcall(function()
		if type(readf) == "function" then diskSrc = readf(cacheFile) end
	end)
	if isValidOasisSrc(diskSrc) then
		local ok = tryRun(diskSrc)
		if ok then
			env.__WU_OASIS_SRC = diskSrc
			return true
		end
	end

	-- 3) 网络拉取（带超时保护，自动重试 1 次）
	local lastErr = nil
	for attempt = 1, 2 do
		if not Main.alive then return false end
		local src, ferr = fetchLibWithTimeout(Config.LibUrl, 8)
		if src then
			local ok, rerr = tryRun(src)
			if ok then
				env.__WU_OASIS_SRC = src
				pcall(function()
					if type(writef) == "function" then writef(cacheFile, src) end
				end)
				return true
			end
			lastErr = rerr
		else
			lastErr = ferr
		end
		if attempt == 1 and Main.alive then task.wait(0.4) end
	end

	local why = tostring(lastErr or "未知错误")
	warn("[巫 script] OasisUI 加载失败：" .. why)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = Config.Name, Text = "OasisUI 加载失败：" .. why:sub(1, 80), Duration = 8 })
	end)
	return false
end

env.__WU_UI = { Destroy = Main.Destroy, Features = Features, Notify = Notify, Config = Config, Main = Main }
-- ---------- 纯代码文字 + 全屏模糊开场动画（真加载） ----------
function Main.playIntroAndLoad()
	local cfg = Config.IntroAnim or {}
	if cfg.Enabled == false then
		Main._introActive = false
		if not Main.loadLib() then Main.Destroy() return end
		local ok, err = pcall(Main.build)
		Main.blurSrc.gate = false
		pcall(Main.refreshBlur)
		if not ok then
			warn("[巫 script] OasisUI 界面构建失败：" .. tostring(err))
			return
		end
		if env.__WU_UI then env.__WU_UI.Lib = Oasis end
		Main.enhanceOasis()
		pcall(Main.playSfx, "success")
		Notify.push(Config.Name, "OasisUI + Liquid Glass 已加载", "success")
		task.delay(1.5, function() if Main.alive then Main.prompts() end end)
		return
	end

	Main._introActive = true
	local startClock = os.clock()
	local targetBlur = tonumber(cfg.BlurSize) or 24
	local soundDur = tonumber(cfg.SoundDuration) or 6.0
	local minDur = tonumber(cfg.MinDuration) or 1.15

	-- 开场期间持续压住 OasisUI 的 ScreenGui，保证动画没播完绝不提前弹窗
	local hiddenOasisGuis = {}
	local function suppressOasisGuis()
		local g = findOasisGui()
		if g and g.Enabled then
			g.Enabled = false
			hiddenOasisGuis[g] = true
		end
	end
	local function restoreOasisGuis()
		local g = findOasisGui()
		if g then
			pcall(function() g.Enabled = true end)
		end
		for og in pairs(hiddenOasisGuis) do
			if og and og.Parent then
				pcall(function() og.Enabled = true end)
			end
		end
		if Main.window then
			pcall(function()
				if type(Main.window.SetVisible) == "function" then
					Main.window:SetVisible(true)
				elseif type(Main.window.Toggle) == "function" then
					-- 仅在面板不可见时切换
					if Main.oasisPanel and not Main.oasisPanel.Visible then
						Main.window:Toggle()
					end
				end
			end)
		end
		if Main.oasisPanel and Main.oasisPanel.Parent then
			pcall(function() Main.oasisPanel.Visible = true end)
		end
	end

	task.spawn(function()
		while Main._introActive and Main.alive do
			pcall(suppressOasisGuis)
			task.wait(0.03)
		end
	end)

	-- 清理历次重复执行残留的开场遮罩与模糊，避免叠加卡死
	local function sweepStaleIntro()
		local parents = {}
		pcall(function() parents[#parents + 1] = UI.guiParent() end)
		pcall(function() if gethui then parents[#parents + 1] = gethui() end end)
		pcall(function() parents[#parents + 1] = game:GetService("CoreGui") end)
		pcall(function() if me then parents[#parents + 1] = me:FindFirstChildOfClass("PlayerGui") end end)
		for _, par in ipairs(parents) do
			if par then
				for _, ch in ipairs(par:GetChildren()) do
					if ch.Name == "WuScriptIntro" then pcall(function() ch:Destroy() end) end
				end
			end
		end
		for _, ch in ipairs(Lighting:GetChildren()) do
			if ch.Name == "WuScriptIntroBlur" then pcall(function() ch:Destroy() end) end
		end
	end
	sweepStaleIntro()
	-- 创建独立全屏模糊（与 WuScriptGateBlur 互不干扰）
	local oldBlur = Lighting:FindFirstChild("WuScriptIntroBlur")
	if oldBlur then pcall(function() oldBlur:Destroy() end) end
	local blur = new("BlurEffect", { Name = "WuScriptIntroBlur", Size = 0, Enabled = true }, Lighting)
	TweenService:Create(blur, TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = targetBlur }):Play()

	-- 创建最顶层纯文字开场界面
	local oldGui = Main.introGui
	if oldGui then pcall(function() oldGui:Destroy() end) end
	local sg = new("ScreenGui", {
		Name = "WuScriptIntro",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 10000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.introGui = sg

	-- 极淡暗色磨砂底幕，确保在亮场景下白字依然清晰
	local backdrop = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = RGB(8, 11, 18),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
	}, sg)
	TweenService:Create(backdrop, TweenInfo.new(0.38, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 0.42 }):Play()

	local vp = (WS.CurrentCamera and WS.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local isNarrow = vp.X < 700
	local titleSize = isNarrow and 40 or 54

	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(isNarrow and 300 or 440, 148),
		BackgroundTransparency = 1,
	}, backdrop)
	local scale = new("UIScale", { Scale = 0.9 }, holder)
	TweenService:Create(scale, TweenInfo.new(0.48, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local title = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, titleSize + 10),
		BackgroundTransparency = 1,
		Text = tostring(cfg.Title or Config.Name),
		TextColor3 = RGB(246, 250, 255),
		TextTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextSize = titleSize,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = RGB(120, 170, 255),
		TextStrokeTransparency = 1,
	}, holder)

	local shimmer = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, RGB(215, 228, 250)),
			ColorSequenceKeypoint.new(0.45, RGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.55, RGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, RGB(180, 206, 245)),
		}),
		Offset = Vector2.new(-0.8, 0),
	}, title)

	local divider = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, titleSize + 14),
		Size = UDim2.fromOffset(0, 1),
		BackgroundColor3 = RGB(210, 228, 255),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, holder)

	local subtitle = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, titleSize + 24),
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = tostring(cfg.Subtitle or ("by " .. Config.Author .. " · v" .. Config.Version)),
		TextColor3 = RGB(196, 210, 232),
		TextTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, holder)

	local trackW = isNarrow and 180 or 220
	local track = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, titleSize + 54),
		Size = UDim2.fromOffset(trackW, 2),
		BackgroundColor3 = RGB(255, 255, 255),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, holder)
	corner(track, 2)

	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = RGB(224, 238, 255),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, track)
	corner(fill, 2)

	local status = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, titleSize + 64),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		Text = "正在初始化...",
		TextColor3 = RGB(168, 184, 208),
		TextTransparency = 1,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, holder)

	-- 文字入场动画
	TweenService:Create(title, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { TextTransparency = 0, TextStrokeTransparency = 0.84 }):Play()
	TweenService:Create(divider, TweenInfo.new(0.48, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(isNarrow and 110 or 148, 1) }):Play()
	TweenService:Create(subtitle, TweenInfo.new(0.42, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { TextTransparency = 0.15 }):Play()
	TweenService:Create(track, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 0.82 }):Play()
	TweenService:Create(fill, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 0.08 }):Play()
	TweenService:Create(status, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { TextTransparency = 0.15 }):Play()
	TweenService:Create(shimmer, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(0.8, 0) }):Play()

	-- 播放指定开场音效（等音频加载完成再起播，再精确计时 0.6s 淡出停止）
	local introSound
	if type(cfg.SoundId) == "string" and cfg.SoundId ~= "" then
		task.spawn(function()
			local okS, snd = pcall(function()
				local svc = game:GetService("SoundService")
				return new("Sound", {
					Name = "WuScriptIntroSfx",
					SoundId = cfg.SoundId,
					Volume = math.clamp(tonumber(cfg.SoundVolume) or 3.0, 0, 10),
					Looped = false,
				}, svc)
			end)
			if not (okS and snd) then return end
			introSound = snd
			pcall(function()
				local cp = game:GetService("ContentProvider")
				cp:PreloadAsync({ snd })
			end)
			if not snd.IsLoaded then
				local wt = os.clock()
				while not snd.IsLoaded and (os.clock() - wt < 2.0) and Main.alive and snd.Parent do
					task.wait(0.05)
				end
			end
			if not (Main.alive and snd.Parent) then
				pcall(function() snd:Destroy() end)
				return
			end
			if not snd.IsLoaded then
				warn("[巫 script] 开场音效未能加载：" .. tostring(cfg.SoundId))
				pcall(function() snd:Destroy() end)
				return
			end
			local startPos = math.max(0, tonumber(cfg.SoundStart) or 0)
			if startPos > 0 then pcall(function() snd.TimePosition = startPos end) end
			pcall(function() snd:Play() end)
			local actualDur = math.min(soundDur, (snd.TimeLength > 0 and math.max(0.2, snd.TimeLength - startPos) or soundDur))
			local fadeLen = math.min(0.8, actualDur * 0.25)
			local fadeAt = math.max(0.05, actualDur - fadeLen)
			task.delay(fadeAt, function()
				if snd and snd.Parent then
					pcall(function()
						TweenService:Create(snd, TweenInfo.new(fadeLen, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Volume = 0 }):Play()
					end)
				end
			end)
			task.delay(actualDur + 0.05, function()
				if snd and snd.Parent then
					pcall(function() snd:Stop() snd:Destroy() end)
				end
			end)
		end)
	end

	local function setProgress(frac, labelText)
		local f = math.clamp(tonumber(frac) or 0, 0, 1)
		if status and status.Parent and labelText then status.Text = labelText end
		if fill and fill.Parent then
			TweenService:Create(fill, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = UDim2.fromScale(f, 1) }):Play()
		end
	end

	local function finishIntro(revealUi)
		-- 保证开场动画和音效完整播完
		local elapsed = os.clock() - startClock
		if elapsed < minDur then task.wait(minDur - elapsed) end
		-- 音效由自身的 0.6s 定时器淡出并销毁，避免提前截断
		-- 退场：文字淡出 + 模糊散开
		if sg and sg.Parent then
			local outInfo = TweenInfo.new(0.42, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
			TweenService:Create(scale, outInfo, { Scale = 1.04 }):Play()
			TweenService:Create(title, outInfo, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(divider, outInfo, { Size = UDim2.fromOffset(0, 1), BackgroundTransparency = 1 }):Play()
			TweenService:Create(subtitle, outInfo, { TextTransparency = 1 }):Play()
			TweenService:Create(track, outInfo, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(fill, outInfo, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(status, outInfo, { TextTransparency = 1 }):Play()
			TweenService:Create(backdrop, outInfo, { BackgroundTransparency = 1 }):Play()
		end
		if blur and blur.Parent then
			TweenService:Create(blur, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = 0 }):Play()
		end
		task.wait(0.32)
		Main._introActive = false
		if revealUi and Main.alive then
			restoreOasisGuis()
		end
		task.wait(0.2)
		if sg and sg.Parent then pcall(function() sg:Destroy() end) end
		if Main.introGui == sg then Main.introGui = nil end
		if blur and blur.Parent then pcall(function() blur:Destroy() end) end
	end

	-- 真加载流程（全部在隐藏状态下分帧完成，动画播完才显示主界面）
	task.spawn(function()
		setProgress(0.06, "正在拉取 OasisUI 框架...")
		task.wait()
		if not Main.alive then finishIntro(false) return end
		if not Main.loadLib() then
			setProgress(1, "OasisUI 加载失败")
			task.wait(0.6)
			finishIntro(false)
			Main.Destroy()
			return
		end

		setProgress(0.2, "正在准备主界面...")
		task.wait()
		if not Main.alive then finishIntro(false) return end

		local ok, err = pcall(Main.build, function(cur, tot, msg)
			local frac = 0.2 + 0.62 * (cur / math.max(tot, 1))
			setProgress(frac, msg)
			pcall(suppressOasisGuis)
		end)
		Main.blurSrc.gate = false
		pcall(Main.refreshBlur)
		if not ok then
			warn("[巫 script] OasisUI 界面构建失败：" .. tostring(err))
			setProgress(1, "界面构建失败")
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", { Title = Config.Name, Text = "界面构建失败：" .. tostring(err):sub(1, 90), Duration = 10 })
			end)
			task.wait(0.5)
			finishIntro(false)
			return
		end

		pcall(suppressOasisGuis)
		if env.__WU_UI then env.__WU_UI.Lib = Oasis end
		setProgress(0.86, "正在应用液态玻璃增强...")
		Main.enhanceOasis()

		-- 等待 OasisUI 主面板就绪并被增强（最多等待 1.5s，绝不卡死）
		local waitT = os.clock()
		while Main.alive and not Main.oasisPanel and (os.clock() - waitT < 1.5) do
			pcall(suppressOasisGuis)
			task.wait(0.05)
		end

		-- 预热 2 帧
		setProgress(0.95, "正在预热界面渲染...")
		local rs = game:GetService("RunService")
		for _ = 1, 2 do
			pcall(suppressOasisGuis)
			local okR = pcall(function() rs.RenderStepped:Wait() end)
			if not okR then task.wait(0.03) end
		end
		if not Main.alive then finishIntro(false) return end

		setProgress(1, "准备就绪")
		finishIntro(true)
		if not Main.alive then return end
		pcall(Main.playSfx, "success")
		Notify.push(Config.Name, "OasisUI + Liquid Glass 已加载", "success")
		task.delay(1.2, function() if Main.alive then Main.prompts() end end)
	end)
end

Main.keyGate(function()
	if not Main.alive then return end
	Main.playIntroAndLoad()
end)
return "WU_OASISUI_READY"
