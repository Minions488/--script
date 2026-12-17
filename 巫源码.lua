--[[ 巫 script · Aether 版
  界面：Aether UI（https://github.com/jaylensotufffff/aether-ui-release-v1.00）
  分区：1 环境/Config  2 工具  3 白名单  4 适配层(通知/确认/HUD/Perf)  5 功能注册表
        6 功能模块（全部默认关闭）  7 游戏脚本  8 Aether 界面与启动
  新增功能：在「6 功能模块」里写 reg({ id=, name=, desc=, category=, enable=, disable= })，界面会自动生成对应控件。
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
	Name = "巫 script", Version = "2.0.0", UIVersion = "Aether", Author = "wu", Contact = "3600136747",
	Key = "by wu",
	Whitelist = { Enabled = true, UserIds = {}, Names = { "AK91_JB", "9191ccd", "GOTUXT", "magegg207", "jojoak98kj" } },
	Files = { Key = "WuScript_SavedKey.txt", ForceKey = "WuScript_ForceKeyEntry.txt", Watch = "WuScript_WatchPlayers.txt" },
	LibUrl = "https://raw.githubusercontent.com/jaylensotufffff/aether-ui-release-v1.00/main/library.lua",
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
		config = { Target = "" },
		settings = { { key = "Target", type = "dropdown", text = "选择玩家", values = playerNames, default = "" } },
		onConfig = function(f, k, v) if k == "Target" then selectedName = tostring(v or "") end end,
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
-- ============ Aether 自带界面汉化（个人资料 / 设置 / 配置 / ESP / 服务器等）============
-- 对界面文字做精确匹配替换：已存在的文字立即翻译，之后新建或改变的文字自动翻译。
-- 不认识的文字保持原样；脚本自己的中文文字不受影响。
do
	local D = {
		["Search settings..."] = "搜索设置...", ["Profile & server"] = "个人资料与服务器", ["Profile & settings"] = "个人资料与设置",
		["PANELS"] = "面板", ["No matches"] = "无匹配", ["General"] = "常规", ["Tap again to confirm"] = "再点一次确认",
		["Select..."] = "请选择...", ["Search..."] = "搜索...", ["Loading avatar..."] = "加载头像中...", ["drag to rotate"] = "拖动旋转",
		["Preview unavailable"] = "预览不可用", ["Rainbow"] = "彩虹", ["Keybinds"] = "快捷键", ["Confirm"] = "确认", ["Cancel"] = "取消",
		["Input"] = "输入", ["ESP Preview"] = "ESP 预览", ["Copied"] = "已复制", ["Your executor has no clipboard function."] = "当前执行器不支持剪贴板。",
		["Close"] = "关闭", ["Retry"] = "重试", ["Other server"] = "其他服务器", ["Teleport failed"] = "传送失败", ["Join"] = "加入",
		["There's no server to join."] = "没有可加入的服务器。", ["Blocked"] = "已屏蔽", ["Chat"] = "聊天",
		["Lock positions"] = "锁定位置", ["Button size"] = "按钮大小", ["Idle opacity"] = "空闲透明度", ["Unpin all"] = "取消全部固定",
		["Pinned buttons"] = "已固定按钮", ["Show pinned buttons"] = "显示已固定按钮",
		["Right-click (or long-press on mobile) a toggle or keybind to pin it. Drag pins while this menu is open."] = "右键（手机长按）开关或快捷键可固定到屏幕；打开此菜单时可拖动已固定的按钮。",
		["Config"] = "配置", ["That config is too big to share."] = "该配置太大，无法分享。", ["Copy"] = "复制", ["Saved"] = "已保存",
		["No file access, so it was copied as text. Paste it under Configs > Import."] = "无文件权限，已复制为文本。可在 配置 > 导入 中粘贴。",
		["Your executor can neither save files nor copy text."] = "当前执行器既不能保存文件，也不能复制文本。",
		["Settings"] = "设置", ["Interface"] = "界面", ["Menu"] = "菜单", ["Menu keybind"] = "菜单快捷键", ["Watermark"] = "水印",
		["Keybind list"] = "快捷键列表", ["ESP preview panel"] = "ESP 预览面板", ["Chat panel"] = "聊天面板", ["Notifications"] = "通知",
		["Share my game in chat"] = "在聊天中分享我的游戏", ["Hide my name"] = "隐藏我的名字", ["Minimize window"] = "最小化窗口",
		["Re-dock panels"] = "重新停靠面板", ["Reset position"] = "重置位置", ["Reset all options"] = "重置所有选项", ["Options"] = "选项",
		["Everything is back to its default."] = "已全部恢复默认。", ["Unload"] = "卸载",
		["This removes the UI and stops everything it started."] = "将移除界面并停止它启动的一切。",
		["Appearance"] = "外观", ["Theme"] = "主题", ["Accent preset"] = "强调色预设", ["Accent color"] = "强调色",
		["UI size (applies on release)"] = "界面大小（松手后生效）", ["Sized automatically for your screen. Drag, then let go to apply."] = "已按屏幕自动调整大小。拖动后松手即可应用。",
		["Auto fit to my screen"] = "自动适配屏幕", ["UI transparency"] = "界面透明度", ["Lock window position"] = "锁定窗口位置",
		["Cursor offset (Y)"] = "光标偏移（Y）", ["Only if clicks land away from your cursor. It auto-calibrates, this is a manual override."] = "仅在点击位置与光标不一致时使用。通常会自动校准，这里是手动覆盖。",
		["Link previews"] = "链接预览", ["Load images automatically"] = "自动加载图片", ["Chat bio"] = "聊天简介", ["Shown on your profile card"] = "显示在你的个人资料卡上",
		["Blocked users"] = "已屏蔽用户", ["Nobody blocked"] = "没有屏蔽任何人", ["Unblock selected"] = "取消屏蔽所选",
		["Pick someone from the list first."] = "请先从列表中选择一个人。", ["Unblock everyone"] = "取消屏蔽所有人",
		["ESP"] = "ESP", ["Box"] = "方框", ["Box fill"] = "方框填充", ["Name"] = "名称", ["Health bar"] = "血条", ["Distance"] = "距离",
		["Held tool"] = "手持工具", ["Skeleton"] = "骨骼", ["Flags"] = "标记", ["Chams"] = "透视填充", ["Tracer"] = "射线", ["Head dot"] = "头部圆点",
		["Preview"] = "预览", ["Target path"] = "目标路径", ["Set target"] = "设置目标", ["ESP preview"] = "ESP 预览",
		["What the 3D preview renders: you, a player, or any object path (dots or slashes)."] = "3D 预览显示的对象：你自己、某个玩家，或任意对象路径（用点或斜杠）。",
		["Previewing your character."] = "正在预览你的角色。", ["Back to me"] = "回到自己", ["Auto rotate"] = "自动旋转", ["Rotate speed"] = "旋转速度",
		["Refresh target"] = "刷新目标", ["Preview Look"] = "预览外观", ["Backdrop"] = "背景", ["Panel size"] = "面板大小", ["Text size"] = "文字大小",
		["Box thickness"] = "方框粗细", ["Skeleton thickness"] = "骨骼粗细", ["Health bar side"] = "血条位置", ["Presets"] = "预设",
		["Minimal"] = "极简", ["Standard"] = "标准", ["Detailed"] = "详细", ["Everything"] = "全部", ["All off"] = "全部关闭", ["Reset ESP"] = "重置 ESP",
		["All ESP options are back to default."] = "所有 ESP 选项已恢复默认。",
		["Configs"] = "配置", ["Share"] = "分享", ["Paste a config here"] = "在此粘贴配置", ["Import from text"] = "从文本导入", ["Imported."] = "已导入。",
		["That isn't a valid config."] = "这不是有效的配置。", ["Copy current config"] = "复制当前配置", ["Share in chat"] = "在聊天中分享",
		["Configuration"] = "配置管理", ["Config name"] = "配置名称", ["my config"] = "我的配置", ["Saved configs"] = "已保存的配置",
		["Pick a config"] = "选择配置", ["Pick a config from the list first."] = "请先从列表中选择配置。", ["Create config"] = "创建配置",
		["Actions"] = "操作", ["Load selected"] = "加载所选", ["Overwrite selected"] = "覆盖所选", ["Delete selected"] = "删除所选",
		["Refresh list"] = "刷新列表", ["Set selected as autoload"] = "设所选为自动加载", ["Clear autoload"] = "清除自动加载", ["Autoload cleared."] = "已清除自动加载。",
		["Server"] = "服务器", ["Looking for a server..."] = "正在寻找服务器...", ["Couldn't read the server list."] = "无法读取服务器列表。",
		["No other servers found."] = "没有找到其他服务器。", ["Profile"] = "个人资料", ["Display name"] = "显示名称", ["Username"] = "用户名",
		["Membership"] = "会员", ["Team"] = "队伍", ["Copy username"] = "复制用户名", ["Copy user ID"] = "复制用户 ID", ["Session"] = "会话",
		["Executor"] = "执行器", ["Platform"] = "平台", ["Ping"] = "延迟", ["Anti AFK"] = "防挂机踢出",
		["Stops Roblox from kicking you for idling."] = "防止因长时间不动被 Roblox 踢出。", ["FPS cap (0 = unlimited)"] = "帧率上限（0 = 不限制）",
		["Server uptime"] = "服务器运行时间", ["Server actions"] = "服务器操作", ["Rejoin this server"] = "重新加入此服务器", ["Rejoin"] = "重新加入",
		["Rejoin this server?"] = "重新加入此服务器？", ["Join a new server"] = "加入新服务器", ["Join smallest server"] = "加入人最少的服务器",
		["Join busiest server"] = "加入人最多的服务器", ["Account"] = "账号", ["User ID"] = "用户 ID", ["Created"] = "创建时间", ["Account age"] = "账号年龄",
		["Game"] = "游戏", ["Status"] = "状态", ["Players"] = "玩家数", ["Already joining, give it a moment."] = "正在加入，请稍候。",
		["Trying another way in..."] = "正在尝试其他方式加入...", ["Motion"] = "动效", ["Spring animations"] = "弹簧动画", ["Click ripple"] = "点击涟漪",
		["Tab transitions"] = "标签页过渡", ["Touch"] = "触控", ["Calibrate touch"] = "校准触控", ["Reset calibration"] = "重置校准",
		["Touch is calibrated automatically."] = "触控已自动校准。", ["Typography"] = "字体", ["UI font"] = "界面字体", ["Cursor"] = "光标",
		["Calibrate cursor"] = "校准光标", ["Reset cursor"] = "重置光标", ["Cursor offset reset."] = "光标偏移已重置。", ["Notification Settings"] = "通知设置",
		["Popup notifications"] = "弹出通知", ["Layout"] = "布局", ["Quick actions"] = "快捷操作", ["Toggle chat panel"] = "切换聊天面板",
		["Toggle ESP preview"] = "切换 ESP 预览", ["Fullscreen menu"] = "全屏菜单", ["About"] = "关于", ["Hub"] = "中心", ["Menu key"] = "菜单键",
		["Panels follow the menu"] = "面板跟随菜单", ["Fit chat & ESP on screen"] = "聊天与 ESP 适应屏幕", ["Status bar (main window)"] = "状态栏（主窗口）",
		["Keep chat & ESP open when menu closes"] = "菜单关闭后保持聊天和 ESP 打开", ["Keep chat open when the menu closes"] = "菜单关闭后保持聊天打开",
		["Background"] = "背景", ["Apply"] = "应用", ["Account security"] = "账号安全", ["Media"] = "媒体", ["Change"] = "更改", ["Reset to default"] = "恢复默认",
		["Background strength"] = "背景强度", ["Chat background"] = "聊天背景", ["Profile picture"] = "头像", ["Banner"] = "横幅", ["Bio"] = "简介",
		["About me"] = "关于我", ["Edit Profile"] = "编辑个人资料", ["User Settings"] = "用户设置", ["Member since"] = "加入时间", ["Roblox joined"] = "Roblox 注册时间",
		["Search images for the menu background"] = "搜索图片作为菜单背景", ["Settings aren't available."] = "设置不可用。",
		["Chat look"] = "聊天外观", ["Message style"] = "消息样式", ["Chat layout"] = "聊天布局", ["Chat name style"] = "聊天名称样式",
		["Hide"] = "隐藏", ["Loading..."] = "加载中...", ["Run"] = "运行", ["Sure?"] = "确定？", ["Done"] = "完成", ["Delete"] = "删除", ["Edit"] = "编辑",
		["Block"] = "屏蔽", ["Invite"] = "邀请", ["Verify"] = "验证", ["Copy code"] = "复制代码", ["Favorites"] = "收藏", ["Pins"] = "固定",
		["Respawning..."] = "正在重生...", ["Other"] = "其他", ["Use"] = "使用", ["Save"] = "保存", ["Search"] = "搜索", ["Images"] = "图片", ["Image"] = "图片",
		["More"] = "更多", ["Copy ID"] = "复制 ID", ["Join game"] = "加入游戏", ["Copy PlaceId"] = "复制 PlaceId", ["Copy JobId"] = "复制 JobId",
		["Verify your Roblox account"] = "验证你的 Roblox 账号", ["Name style"] = "名称样式", ["Use a custom name style"] = "使用自定义名称样式",
		["Gradient"] = "渐变", ["Second color"] = "第二颜色", ["Name color"] = "名称颜色", ["Font"] = "字体", ["Reactions"] = "表情回应",
		["Moderation..."] = "管理...", ["Reminder"] = "提醒", ["Do Not Disturb"] = "免打扰", ["Roomy chat messages"] = "宽松聊天消息",
		["Member List"] = "成员列表", ["Welcome header"] = "欢迎标题", ["Compact fullscreen width"] = "紧凑全屏宽度",
	}
	local L = {}
	for k, v in pairs(D) do L[k:lower()] = v end
	function Main.i18nText(t)
		if type(t) ~= "string" or t == "" or not t:find("%a") then return nil end
		local r = D[t] or L[t:lower()]
		if r then return r end
		if t:find(" › ", 1, true) then   -- 面包屑：Profile › Account
			local parts, changed = {}, false
			for seg in (t .. " › "):gmatch("(.-) › ") do
				local x = D[seg] or L[seg:lower()]
				if x then changed = true end
				table.insert(parts, x or seg)
			end
			if changed then return table.concat(parts, " › ") end
			return nil
		end
		local n = t:match("^(%d+) days?$")
		if n then return n .. " 天" end
		local h, m = t:match("^(%d+)h (%d+)m$")
		if h then return h .. "时 " .. m .. "分" end
		local m2, s2 = t:match("^(%d+)m (%d+)s$")
		if m2 then return m2 .. "分 " .. s2 .. "秒" end
		local a = t:match("^Autoload: (.+)$")
		if a then return "自动加载：" .. (a == "none" and "无" or a) end
		local b = t:match("^Autoload set to (.+)$")
		if b then return "自动加载已设为 " .. b end
		local c = t:match("^Saved as (.+)$")
		if c then return "已保存为 " .. c end
		return nil
	end
	local function isText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
	local function tr(o)
		if not o.Parent then return end
		if not o:IsA("TextBox") then
			local r = Main.i18nText(o.Text)
			if r and r ~= o.Text then o.Text = r end
		end
		if o:IsA("TextBox") then
			local r = Main.i18nText(o.PlaceholderText)
			if r and r ~= o.PlaceholderText then o.PlaceholderText = r end
		end
	end
	-- 字号 / 加粗：对界面所有文字统一放大并加粗（记住原始字号，随时可调回）
	local baseSize, boldSet = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
	Main.textScale, Main.boldOn = 1.2, true
	function Main.styleText(o)
		if not isText(o) or o.TextScaled then return end
		local b = baseSize[o]
		if not b then b = o.TextSize baseSize[o] = b end
		local ns = math.floor(b * Main.textScale + 0.5)
		if o.TextSize ~= ns then o.TextSize = ns end
		if Lib.FontBold and Main.reg then
			if Main.boldOn and o.Font == Main.reg then o.Font = Lib.FontBold boldSet[o] = true
			elseif not Main.boldOn and boldSet[o] then o.Font = Main.reg boldSet[o] = nil end
		end
	end
	function Main.restyleAll()
		for _, root in ipairs({ Lib.Gui, Lib.Overlay }) do
			if root and root.GetDescendants then
				for _, d in ipairs(root:GetDescendants()) do pcall(Main.styleText, d) end
			end
		end
	end
	function Main.setTextScale(v) Main.textScale = v / 100 Main.restyleAll() end
	function Main.setBold(v)
		Main.boldOn = v
		if Lib.FontBold and Main.reg then Lib.Font = v and Lib.FontBold or Main.reg end
		Main.restyleAll()
	end
	function Main.refont()   -- 换字体（SetUIFont）之后调用：重新记录常规字体并重新加粗
		Main.reg = Lib.Font
		if Main.boldOn and Lib.FontBold then Lib.Font = Lib.FontBold end
		Main.restyleAll()
	end
	local function watch(o)
		if not isText(o) then return end
		tr(o)
		pcall(Main.styleText, o)
		o:GetPropertyChangedSignal("Text"):Connect(function() if Main.alive then tr(o) end end)
		if o:IsA("TextBox") then o:GetPropertyChangedSignal("PlaceholderText"):Connect(function() if Main.alive then tr(o) end end) end
	end
	function Main.hookI18n()
		Main.reg = Lib.Font
		if Main.boldOn and Lib.FontBold then Lib.Font = Lib.FontBold end   -- 之后新建的文字直接用粗体
		for _, root in ipairs({ Lib.Gui, Lib.Overlay }) do
			if root and root.GetDescendants then
				for _, d in ipairs(root:GetDescendants()) do pcall(watch, d) end
				root.DescendantAdded:Connect(function(d) if Main.alive then pcall(watch, d) end end)
			end
		end
	end
end

-- ============ 液态玻璃 · 装饰边框 · 光效动画 · 游戏画面模糊 ============
-- 全部用普通 UI 元素搭建，颜色跟随强调色（随时段变化）。
-- 光效动画由「光效动画」开关统一控制；画面模糊由「打开界面时模糊画面」开关控制。
local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function off(u) return u and u.Offset or 0 end
local function kp(t, v) return NumberSequenceKeypoint.new(t, v) end
local function tw(inst, props, d, style, dir, delay)
	local t = TweenService:Create(inst, TweenInfo.new(d, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	t:Play()
	return t
end

Main.fx = true                       -- 光效动画总开关
Main.sweepGen, Main.orn, Main.diamonds, Main.shines, Main.breathTw = {}, {}, {}, {}, {}
Main.glassParts, Main.sheens = {}, {}

-- ---------- 扫光：一道斜向亮带掠过（窗口 / 胶囊 / 小球各自带一层 WuShine） ----------
local function addShine(parent, radius, pl, pr, pt, pb, z, strength)
	local f = mk("Frame", { Name = "WuShine", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = false, Visible = false, ZIndex = z,
		Position = UDim2.fromOffset(-pl, -pt), Size = UDim2.new(1, pl + pr, 1, pt + pb) }, parent)
	mk("UICorner", { CornerRadius = radius }, f)
	mk("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		kp(0, 1), kp(0.38, 1), kp(0.5, strength), kp(0.62, 1), kp(1, 1) }) }, f)
	table.insert(Main.shines, f)
	return f
end
function Main.sweep(host, dur)
	if not (Main.fx and Main.glassOn ~= false) or not host then return end
	local shine = host:FindFirstChild("WuShine")
	local g = shine and shine:FindFirstChildOfClass("UIGradient")
	if not g then return end
	local gen = (Main.sweepGen[shine] or 0) + 1
	Main.sweepGen[shine] = gen
	g.Offset = Vector2.new(-1, 0)
	shine.Visible = true
	local t = tw(g, { Offset = Vector2.new(1, 0) }, dur or 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	t.Completed:Connect(function() if Main.sweepGen[shine] == gen then shine.Visible = false end end)
end
function Main.mainFrame()
	local w = Lib and Lib.MainWindow
	return w and w.Main
end

-- ---------- 窗口：装饰边框 + 液态玻璃 ----------
function Main.styleWindow()
	local win = Lib.MainWindow
	local main = win and win.Main
	if not main then return end
	local function acc(inst, prop) pcall(Lib.Themed, Lib, inst, prop, "Accent") end
	Main.orn, Main.diamonds = {}, {}
	-- 1) 装饰边框（元素先收成 0 大小，打开界面时依次弹出）
	local O = mk("Frame", { Name = "WuOrnament", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Active = false, Visible = Main.frameOn ~= false }, main)
	Main.ornament = O
	local inner = mk("Frame", { Name = "InnerLine", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 60 }, O)
	mk("UICorner", { CornerRadius = UDim.new(0, 13) }, inner)
	Main.innerStroke = mk("UIStroke", { Thickness = 1, Transparency = Main.fx and 1 or 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, inner)
	acc(Main.innerStroke, "Color")
	local function place(x, y, size, extra)
		local props = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x[1], x[2], y[1], y[2]), Size = Main.fx and UDim2.new() or size, ZIndex = 62 }
		for k, v in pairs(extra or {}) do props[k] = v end
		local d = mk("Frame", props, O)
		table.insert(Main.orn, { inst = d, size = size })
		return d
	end
	local function diamond(x, y, s, filled)
		local d = place(x, y, UDim2.fromOffset(s, s), { Rotation = 45, BackgroundTransparency = filled and 0 or 1 })
		if filled then
			acc(d, "BackgroundColor3") table.insert(Main.diamonds, d)
		else
			acc(mk("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d), "Color")
		end
	end
	local function dot(x, y, s)
		local d = place(x, y, UDim2.fromOffset(s, s))
		mk("UICorner", { CornerRadius = UDim.new(1, 0) }, d) acc(d, "BackgroundColor3")
	end
	local function ring(x, y, s)
		local d = place(x, y, UDim2.fromOffset(s, s), { BackgroundTransparency = 1 })
		mk("UICorner", { CornerRadius = UDim.new(1, 0) }, d)
		acc(mk("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d), "Color")
	end
	local function leaf(x, y, w, h)
		local d = place(x, y, UDim2.fromOffset(w, h))
		mk("UICorner", { CornerRadius = UDim.new(1, 0) }, d) acc(d, "BackgroundColor3")
	end
	-- 四边中点：菱形 + 外框菱形
	for _, p in ipairs({ { { 0, 3 }, { 0.5, 0 } }, { { 1, -3 }, { 0.5, 0 } }, { { 0.5, 0 }, { 0, 3 } }, { { 0.5, 0 }, { 1, -3 } } }) do
		diamond(p[1], p[2], 8, true) diamond(p[1], p[2], 14, false)
	end
	-- 左右两侧：上下小圆点
	for _, sx in ipairs({ { 0, 3 }, { 1, -3 } }) do
		for _, dy in ipairs({ -20, 20 }) do dot(sx, { 0.5, dy }, 3) end
	end
	-- 上下两边：叶形 + 圆环 + 小圆点（左右对称）
	for _, sy in ipairs({ { 0, 3 }, { 1, -3 } }) do
		for _, sgn in ipairs({ -1, 1 }) do
			leaf({ 0.5, sgn * 32 }, sy, 22, 4)
			ring({ 0.5, sgn * 62 }, sy, 8)
			dot({ 0.5, sgn * 80 }, sy, 3)
		end
	end
	-- 2) 液态玻璃：斜向高光 + 顶部高光线 + 边缘发光渐变 + 扫光层
	local sheen = mk("Frame", { Name = "GlassSheen", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 55, Active = false, Visible = Main.glassOn ~= false }, main)
	mk("UICorner", { CornerRadius = UDim.new(0, 15) }, sheen)
	mk("UIGradient", { Rotation = 35, Transparency = NumberSequence.new({ kp(0, 0.86), kp(0.2, 0.93), kp(0.55, 0.985), kp(0.85, 0.96), kp(1, 0.9) }) }, sheen)
	local rim = mk("Frame", { Name = "Rim", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(16, 1), Size = UDim2.new(1, -32, 0, 1), ZIndex = 56 }, sheen)
	mk("UIGradient", { Transparency = NumberSequence.new({ kp(0, 1), kp(0.2, 0.5), kp(0.8, 0.5), kp(1, 1) }) }, rim)
	addShine(main, UDim.new(0, 15), 0, 0, 0, 0, 57, 0.86)
	for _, host in ipairs({ main, win.Side }) do
		local stroke = host and host:FindFirstChildOfClass("UIStroke")
		if stroke then
			table.insert(Main.glassParts, mk("UIGradient", { Rotation = 45, Enabled = Main.glassOn ~= false, Transparency = NumberSequence.new({
				kp(0, 0), kp(0.35, 0.6), kp(0.65, 0.6), kp(1, 0) }) }, stroke))
		end
	end
end

-- ---------- 悬浮胶囊（水印）与悬浮小球（菜单按钮） ----------
-- 注意：胶囊自带内边距，子元素的「铺满」只会铺满内边距以内，所以高光层要按内边距向外扩，才能完整覆盖胶囊
function Main.glassify(inst, bgT, strength)
	if not inst or inst:FindFirstChild("WuSheen") then return end
	inst.BackgroundTransparency = bgT
	local c = inst:FindFirstChildOfClass("UICorner")
	if c then c.CornerRadius = UDim.new(1, 0) end
	local pad = inst:FindFirstChildOfClass("UIPadding")
	local pl, pr, pt, pb = 0, 0, 0, 0
	if pad then pl, pr, pt, pb = off(pad.PaddingLeft), off(pad.PaddingRight), off(pad.PaddingTop), off(pad.PaddingBottom) end
	local st = inst:FindFirstChildOfClass("UIStroke")
	if st then
		st.Thickness = 1.5
		table.insert(Main.glassParts, mk("UIGradient", { Rotation = 45, Enabled = Main.glassOn ~= false, Transparency = NumberSequence.new({
			kp(0, 0), kp(0.4, 0.65), kp(0.6, 0.65), kp(1, 0) }) }, st))
	end
	local z = (inst.ZIndex or 1) - 1     -- 放在文字 / 图标下面，不会发白
	local sh = mk("Frame", { Name = "WuSheen", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = false, Visible = Main.glassOn ~= false, ZIndex = z,
		Position = UDim2.fromOffset(-pl, -pt), Size = UDim2.new(1, pl + pr, 1, pt + pb) }, inst)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, sh)
	mk("UIGradient", { Rotation = 60, Transparency = NumberSequence.new({ kp(0, strength or 0.8), kp(0.35, 0.92), kp(0.7, 0.98), kp(1, 0.9) }) }, sh)
	table.insert(Main.sheens, sh)
	addShine(inst, UDim.new(1, 0), pl, pr, pt, pb, z, 0.8)
end

function Main.dropIn(wm)   -- 胶囊从顶部落入（轻微回弹）
	if not Main.fx then return end
	local p = wm.Position
	wm.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset - 46)
	tw(wm, { Position = p }, 0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.25)
end

local function findIcon(btn)
	for _, ch in ipairs(btn:GetChildren()) do
		if ch:IsA("GuiObject") and ch.Name:sub(1, 2) ~= "Wu" then return ch end
	end
	return nil
end
function Main.styleFloaters()
	pcall(function()
		local wm = Lib.Gui:FindFirstChild("Watermark")
		if wm then
			for _, ch in ipairs(wm:GetChildren()) do   -- 去掉胶囊左侧的竖杠
				if ch:IsA("Frame") and ch.Size.X.Offset == 2 and ch.Size.X.Scale == 0 then ch.Visible = false end
			end
			Main.glassify(wm, 0.3, 0.8)
			Main.capsule = wm
			if not Main.dropped then Main.dropped = true Main.dropIn(wm) end
		end
	end)
	pcall(function()
		local ball = Lib.MobileButton
		if ball then
			Main.glassify(ball, 0.3, 0.78)
			Main.ball = ball
			Main.ballIcon = Main.ballIcon or findIcon(ball)
			Main.ballPulse(not Lib.Visible)
		end
	end)
	Main.startLoops()
end

-- 小球：点击时图标旋转回弹；菜单隐藏时描边轻轻呼吸
function Main.ballSpin()
	local icon = Main.ballIcon
	if not (Main.fx and icon and icon.Parent) then return end
	icon.Rotation = -140
	tw(icon, { Rotation = 0 }, 0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local sc = icon:FindFirstChild("WuPop") or mk("UIScale", { Name = "WuPop" }, icon)
	sc.Scale = 0.55
	tw(sc, { Scale = 1 }, 0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end
function Main.ballPulse(on)
	if Main.pulseTw then pcall(function() Main.pulseTw:Cancel() end) Main.pulseTw = nil end
	local st = Main.ball and Main.ball:FindFirstChildOfClass("UIStroke")
	if not st then return end
	Main.ballStroke0 = Main.ballStroke0 or st.Transparency
	st.Transparency = Main.ballStroke0
	if on and Main.fx then
		local t = TweenService:Create(st, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0 })
		t:Play()
		Main.pulseTw = t
	end
end

-- 边框菱形依次弹出 + 轻微呼吸
function Main.ornIn()
	if not Main.ornament or Main.frameOn == false then return end
	if not Main.fx then
		for _, e in ipairs(Main.orn) do e.inst.Size = e.size end
		if Main.innerStroke then Main.innerStroke.Transparency = 0.3 end
		return
	end
	for i, e in ipairs(Main.orn) do
		e.inst.Size = UDim2.new()
		tw(e.inst, { Size = e.size }, 0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out, math.min(i * 0.016, 0.5))
	end
	if Main.innerStroke then
		Main.innerStroke.Transparency = 1
		tw(Main.innerStroke, { Transparency = 0.3 }, 0.7)
	end
end
function Main.breathe(on)
	for _, t in ipairs(Main.breathTw) do pcall(function() t:Cancel() end) end
	Main.breathTw = {}
	for _, d in ipairs(Main.diamonds) do d.BackgroundTransparency = 0 end
	if not (on and Main.fx and Main.frameOn ~= false) then return end
	for i, d in ipairs(Main.diamonds) do
		local t = TweenService:Create(d, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, (i - 1) * 0.3), { BackgroundTransparency = 0.55 })
		t:Play()
		table.insert(Main.breathTw, t)
	end
end

-- 胶囊与小球每隔几秒闪一下
function Main.startLoops()
	if Main.loops then return end
	Main.loops = true
	task.spawn(function()
		while Main.alive do
			task.wait(8 + math.random() * 4)
			if not Main.alive then break end
			if Main.fx then
				Main.sweep(Main.capsule, 0.9)
				task.delay(0.5, function() if Main.alive then Main.sweep(Main.ball, 0.8) end end)
			end
		end
	end)
end

-- ---------- 开关 ----------
function Main.setFrame(v)
	Main.frameOn = v
	if Main.ornament then Main.ornament.Visible = v end
	if v and Lib and Lib.Visible then Main.ornIn() Main.breathe(true) else Main.breathe(false) end
end
function Main.setGlassLook(v)
	Main.glassOn = v
	pcall(function()
		local sh = Main.mainFrame():FindFirstChild("GlassSheen") if sh then sh.Visible = v end
		for _, g in ipairs(Main.glassParts) do g.Enabled = v end
		for _, s in ipairs(Main.sheens) do s.Visible = v end
		if not v then for _, s in ipairs(Main.shines) do s.Visible = false end end
	end)
end
function Main.setFx(v)
	Main.fx = v
	if not v then
		Main.breathe(false) Main.ballPulse(false)
		for _, e in ipairs(Main.orn) do e.inst.Size = e.size end
		if Main.innerStroke then Main.innerStroke.Transparency = 0.3 end
		for _, s in ipairs(Main.shines) do s.Visible = false end
	elseif Lib and Lib.Visible then
		Main.ornIn() Main.breathe(true)
	else
		Main.ballPulse(true)
	end
end

-- ---------- 游戏画面模糊：打开界面时模糊场景（只影响 3D 画面，界面本身不受影响），关闭界面自动恢复 ----------
Main.blurOn, Main.blurSize, Main.blurSrc = true, 14, { gate = false }
local function getBlur(create)
	local b = Lighting:FindFirstChild("WuGlassBlur")
	if not b and create then
		b = Instance.new("BlurEffect")
		b.Name, b.Size, b.Enabled = "WuGlassBlur", 0, false
		b.Parent = Lighting
	end
	return b
end
function Main.blurWanted()
	if not (Main.blurOn and Main.alive) then return false end
	if Main.blurSrc.gate then return true end
	local win = Lib and Lib.MainWindow
	return (Lib and Lib.Visible and not (win and win.Minimized)) and true or false
end
function Main.refreshBlur()
	local want = Main.blurWanted()
	local b = getBlur(false)
	if want == Main.blurState and (not want or b) then return end
	Main.blurState = want
	Main.blurGen = (Main.blurGen or 0) + 1
	local gen = Main.blurGen
	if want then b = getBlur(true) end
	if not b then return end
	if Main.blurTw then pcall(function() Main.blurTw:Cancel() end) end
	if want then
		b.Enabled = true
		Main.blurTw = tw(b, { Size = Main.blurSize }, 0.55)
	else
		local t = tw(b, { Size = 0 }, 0.35)
		Main.blurTw = t
		t.Completed:Connect(function() if Main.blurGen == gen and b.Parent then b.Enabled = false end end)
	end
end
function Main.setBlurOn(v) Main.blurOn = v Main.refreshBlur() end
function Main.setBlurSize(v)
	Main.blurSize = v
	local b = getBlur(false)
	if Main.blurState and b then
		if Main.blurTw then pcall(function() Main.blurTw:Cancel() end) end
		Main.blurTw = tw(b, { Size = v }, 0.2)
	end
end
function Main.destroyBlur()
	Main.blurState = false
	pcall(function() local b = Lighting:FindFirstChild("WuGlassBlur") if b then b:Destroy() end end)
end

-- ---------- 界面显示 / 隐藏 / 最小化的联动 ----------
function Main.onVisible(first)
	if not Main.alive or not Lib then return end
	Main.refreshBlur()
	local vis = Lib.Visible and true or false
	if not first and vis == Main.lastVis then return end
	Main.lastVis = vis
	if vis then
		task.delay(0.12, function() if Main.alive and Lib.Visible then Main.ornIn() Main.breathe(true) end end)
		task.delay(0.3, function() if Main.alive and Lib.Visible then Main.sweep(Main.mainFrame(), 1.0) end end)
	else
		Main.breathe(false)
	end
	Main.ballSpin()
	Main.ballPulse(not vis)
end
function Main.hookVisible(Window)
	if not Main.visHooked and type(Lib.SetVisible) == "function" then
		Main.visHooked = true
		local orig = Lib.SetVisible
		Lib.SetVisible = function(self, ...)
			local r = orig(self, ...)
			if Main.alive then pcall(Main.onVisible) end
			return r
		end
	end
	local origMin = Window and Window.SetMinimized
	if type(origMin) == "function" then
		Window.SetMinimized = function(self, ...)
			local r = origMin(self, ...)
			if Main.alive then pcall(Main.refreshBlur) end
			return r
		end
	end
end


-- ===================== 8. Aether 界面与启动 =====================
local function validKey(p)
	if not p or p == "" then return false end
	local a = tostring(p):gsub("%s+", ""):lower()
	local b = tostring(Config.Key):gsub("%s+", ""):lower()
	return a ~= "" and a == b
end

-- 卡密窗口（先于 Aether 加载，只用原生控件）
function Main.keyGate(onOk)
	local force = env.WuForceKeyEntry or readf(Config.Files.ForceKey) == "1"
	if not force and validKey(readf(Config.Files.Key)) then onOk() return end
	local sg = new("ScreenGui", { Name = "WuKeyGate", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000 })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
	sg.Parent = UI.guiParent()
	Main.gate = sg
	Main.blurSrc.gate = true Main.refreshBlur()   -- 卡密窗口出现时同样模糊画面
	local dim = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, sg)
	local dlg = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = RGB(20, 22, 28), BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = true }, dim)
	corner(dlg, 6)
	local pop = new("UIScale", { Scale = Main.ios and 0.9 or 1 }, dlg)
	if Main.ios then
		dim.BackgroundTransparency = 1
		UI.ease(dim, { BackgroundTransparency = 0.45 }, 0.3)
		UI.ease(pop, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
	end
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, dlg)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, dlg)
	local order = 0
	local function item(class, props)
		order += 1
		props.LayoutOrder = order
		props.BorderSizePixel = 0
		return new(class, props, dlg)
	end
	item("TextLabel", { Text = Config.Name .. " · 输入卡密", Font = Config.FontBold, TextSize = 15, TextColor3 = RGB(238, 240, 246), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left })
	local msg = item("TextLabel", { Text = "请输入卡密后进入", Font = Config.Font, TextSize = 12, TextColor3 = RGB(150, 156, 170), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
	local tb = item("TextBox", { Text = "", PlaceholderText = "卡密", PlaceholderColor3 = RGB(150, 156, 170), ClearTextOnFocus = false, Font = Config.Font, TextSize = 14,
		TextColor3 = RGB(238, 240, 246), BackgroundColor3 = RGB(40, 44, 54), Size = UDim2.new(1, 0, 0, 34), TextXAlignment = Enum.TextXAlignment.Left })
	corner(tb, 4)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tb)
	local function try()
		if validKey(tb.Text) then
			writef(Config.Files.Key, Config.Key)
			env.WuForceKeyEntry = nil
			if delfile and isfile and isfile(Config.Files.ForceKey) then pcall(delfile, Config.Files.ForceKey) else writef(Config.Files.ForceKey, "0") end
			Main.gate = nil
			if Main.ios then
				UI.ease(dim, { BackgroundTransparency = 1 }, 0.2)
				UI.ease(pop, { Scale = 0.94 }, 0.2)
				task.delay(0.22, function() sg:Destroy() end)
			else
				sg:Destroy()
			end
			onOk()
		else
			tb.Text = ""
			msg.Text = "卡密错误，请重试"
			msg.TextColor3 = Config.Status.err
		end
	end
	local function btn(text, accent, fn)
		local b = item("TextButton", { Text = text, Font = Config.FontBold, TextSize = 13, AutoButtonColor = false, TextColor3 = RGB(255, 255, 255),
			BackgroundColor3 = accent and RGB(64, 132, 255) or RGB(40, 44, 54), Size = UDim2.new(1, 0, 0, 34) })
		corner(b, 4)
		b.Activated:Connect(fn)
	end
	tb.FocusLost:Connect(function(enter) if enter then try() end end)
	btn("确认进入", true, try)
	btn("复制作者联系方式", false, function()
		msg.Text = copyText(Config.Contact) and "已复制作者联系方式" or ("联系方式：" .. Config.Contact)
		msg.TextColor3 = RGB(150, 156, 170)
	end)
	btn("退出", false, function() Main.Destroy() end)
end

-- ---------- 状态 ----------
function Main.refreshStatus()
	if not Main.stat then return end
	local text, lv = Features.status()
	pcall(function() Main.stat:SetValue(text, Config.Status[lv] or Config.Status.dim) end)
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

-- ---------- 功能 → Aether 控件 ----------
local function ctlId(f, key) return "wu_" .. f.id .. (key and ("_" .. tostring(key)) or "") end

-- 功能自带设置：settings 描述符 → Aether 控件（值同步到 f.Config）
local function addSettings(box, f)
	for _, d in ipairs(f.def.settings or {}) do
		local id = ctlId(f, d.key or d.text)
		if d.type == "slider" then
			box:AddSlider(id, { Text = d.text, Min = d.min, Max = d.max, Default = f.Config[d.key], Rounding = (d.step or 1) < 1 and 2 or 0, Suffix = d.suffix or "",
				Callback = function(v) f:SetConfig(d.key, v) end })
		elseif d.type == "toggle" then
			box:AddToggle(id, { Text = d.text, Default = f.Config[d.key] == true, Callback = function(v) f:SetConfig(d.key, v) end })
		elseif d.type == "input" then
			local numeric = type(f.Config[d.key]) == "number"
			box:AddInput(id, { Text = d.text, Default = tostring(f.Config[d.key] or ""), Placeholder = d.placeholder or "", Numeric = numeric, Finished = true,
				Callback = function(t)
					local v = t
					if numeric then
						v = tonumber(t)
						if not v then Notify.push(f.Name, "请输入数字", "warn") return end
					end
					f:SetConfig(d.key, v)
				end })
		elseif d.type == "choice" then
			local idx = 1
			for i, o in ipairs(d.options) do if o == f.Config[d.key] then idx = i end end
			box:AddDropdown(id, { Text = d.text, Values = d.options, Default = idx, Callback = function(v) f:SetConfig(d.key, v) end })
		elseif d.type == "button" then
			box:AddButton({ Text = d.text, Func = function() d.onClick(f) end })
		end
	end
end

-- 开关 / 一次性按钮
local function addControl(box, f)
	local desc = f.Description ~= "" and f.Description or nil
	if f.kind == "toggle" then
		local tg
		tg = box:AddToggle(ctlId(f), { Text = f.Name, Default = f.Enabled, Tooltip = desc, Keywords = desc or "", IgnoreConfig = f.def.noRestore == true,
			Callback = function(v)
				if v == f.Enabled then return end
				local r = f:Toggle(v)
				if r == false then tg:SetValue(f.Enabled, true) end   -- 启用失败：开关弹回（错误通知由功能注册表发出）
			end })
		f:Watch(function() tg:SetValue(f.Enabled, true) end)   -- 注意：不能交给 f.maid（关闭功能时 maid 会被清空，同步就断了）
		f.ctl = tg
	else
		local label = f.Category == "游戏脚本" and ("加载 " .. f.Name) or f.Name
		box:AddButton({ Text = label, Tooltip = desc, Keywords = desc or "", Func = function()
			if f.Enabled and f.def.once then Notify.push(f.Name, "已执行过", "info") return end
			f.Enabled = false
			f:Enable()
		end })
	end
end

local function hasSettings(f) return f.def.settings and #f.def.settings > 0 end

-- 估算分组高度，新分组放进较矮的一列，避免左右留白
local function weight(f)
	local w = 2.2 + (f.Description ~= "" and 0.9 or 0)
	if f.def.settings then w = w + #f.def.settings * 1.3 end
	return w
end
local function shorter(name)
	Main.colH = Main.colH or {}
	local h = Main.colH[name] or { Left = 0, Right = 0 }
	Main.colH[name] = h
	return h.Left <= h.Right and "Left" or "Right", h
end

function Main.addFeatureBox(tab, f, side, tabName)
	local h
	if not side then side, h = shorter(tabName or f.Category) end
	h = h or (Main.colH and Main.colH[tabName or f.Category])
	if h then h[side] = h[side] + weight(f) end
	local box = (side == "Left") and tab:AddLeftGroupbox(f.Name, { Icon = Config.Icons[f.Category], Collapsible = true })
		or tab:AddRightGroupbox(f.Name, { Icon = Config.Icons[f.Category], Collapsible = true })
	if f.Description ~= "" then box:AddLabel(f.Description, true) end
	if f.kind == "toggle" then addControl(box, f) end
	addSettings(box, f)
	if f.kind ~= "toggle" then addControl(box, f) end
	return box
end

function Main.buildCategory(name, arr)
	if #arr == 0 then return end
	local tab = Main.tabs[name]
	if not tab then
		tab = Main.window:AddTab(name, Config.Icons[name] or "layers")
		Main.tabs[name] = tab
	end
	local simple, rich = {}, {}
	for _, f in ipairs(arr) do table.insert(hasSettings(f) and rich or simple, f) end
	if #simple > 0 then
		local side, h = shorter(name)
		h[side] = h[side] + 1.5 + #simple
		local box = (side == "Left" and tab.AddLeftGroupbox or tab.AddRightGroupbox)(tab, name, { Icon = Config.Icons[name] })
		for _, f in ipairs(simple) do addControl(box, f) end
	end
	table.sort(rich, function(x, y) return weight(x) > weight(y) end)
	for _, f in ipairs(rich) do Main.addFeatureBox(tab, f, nil, name) end
end

-- 分时段背景图：早晨 / 黄昏 / 午夜（按执行时的本地时间；图片来自作者仓库，首次下载后缓存到 Folder）
Main.jelly = true
local BG_BASE = "https://raw.githubusercontent.com/Minions488/--script/main/"
Main.bgSets = {
	["早晨"] = { vis = 55, accent = Color3.fromRGB(255, 255, 255), font = "Gotham", remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E6%97%A9%E6%99%A8.png", file = "bg_morning.png", opacity = 0.32 },
	["黄昏"] = { vis = 65, accent = Color3.fromRGB(251, 146, 60), font = "Merriweather", remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E9%BB%84%E6%98%8F.jpg", file = "bg_dusk.jpg", opacity = 0.45 },
	["午夜"] = { vis = 70, accent = false, font = "Default", remote = "%E5%B7%AB%E6%BA%90%E7%A0%81%E8%83%8C%E6%99%AF%E5%9B%BE%E5%8D%88%E5%A4%9C.png", file = "bg_night.png", opacity = 0.55 },
}
Main.bgChoices = { "自动（按时间）", "早晨", "黄昏", "午夜", "关闭" }
function Main.bgAuto()
	local h = tonumber(os.date("%H")) or 12
	if h >= 5 and h < 17 then return "早晨" elseif h >= 17 and h < 20 then return "黄昏" end
	return "午夜"
end
-- 背景可见度 v(0–100)：同时调背景图浓度和面板（按钮 / 卡片）的透明度，数值越大背景越清楚
local function setGlass(g)
	pcall(function()
		Lib:SetGlass(g)
		local o = Lib.Options.WinOpacity
		if o then o:SetValue(math.floor(g * 100 + 0.5), true) end
	end)
end
function Main.setVis(v)
	Main.bgVis = v
	if not Main.bgOn or not Lib or not Lib.Skin then return end
	Lib.Skin.UiBgT = 0.3 + 0.7 * v / 100
	pcall(Lib.ApplyUiBg, Lib)
	setGlass(0.25 + 0.35 * v / 100)
end
-- 边框加重：把主题的边框色提亮
function Main.strengthenStroke()
	pcall(function()
		local c = Lib.Theme and Lib.Theme.Stroke
		if not c then return end
		Main.stroke0 = Main.stroke0 or c
		Lib:SetThemeColor("Stroke", Main.stroke0:Lerp(Color3.new(1, 1, 1), 0.34))
	end)
end
function Main.applyBg(choice)
	if not Lib or not Main.alive then return end
	choice = choice or Main.bgChoice or Main.bgChoices[1]
	Main.bgChoice = choice
	Main.bgToken = (Main.bgToken or 0) + 1
	local token = Main.bgToken
	local function accent(c)   -- 水印 / 悬浮按钮 / 强调色随时段变色
		Main.accent0 = Main.accent0 or (Lib.Theme and Lib.Theme.Accent)
		if c or Main.accent0 then pcall(Lib.SetAccent, Lib, c or Main.accent0) end
	end
	local function clear()
		if Main.accent0 then accent(nil) end
		do local ok, r = pcall(Lib.SetUIFont, Lib, "Default") if ok and r then Main.refont() end end
		Lib.Skin.UiBg = "" pcall(Lib.ApplyUiBg, Lib)
		if Main.bgOn and Main.preGlass then setGlass(Main.preGlass) end
		Main.bgOn, Main.preGlass = false, nil
	end
	if choice == "关闭" then clear() return end
	local set = Main.bgSets[choice] or Main.bgSets[Main.bgAuto()]
	accent(set.accent)
	do local ok, r = pcall(Lib.SetUIFont, Lib, set.font or "Default") if ok and r then Main.refont() end end   -- 字体随时段（中文走系统回退字体，主要影响英文 / 数字）
	if not (isfile and writefile and (getcustomasset or getsynasset)) then
		warn("[巫 script] 当前执行器不支持本地图片（getcustomasset），背景图已跳过")
		return
	end
	task.spawn(function()
		local path = Config.Folder .. "/" .. set.file
		local ok = pcall(function()
			if makefolder and isfolder and not isfolder(Config.Folder) then makefolder(Config.Folder) end
			local have = isfile(path) and #readfile(path) > 2000
			if not have then writefile(path, game:HttpGet(BG_BASE .. set.remote)) end
		end)
		if not ok or not isfile(path) then warn("[巫 script] 背景图下载失败，已跳过") return end
		if token ~= Main.bgToken or not Main.alive or not Lib.Skin then return end
		if not Main.bgOn then Main.preGlass = Lib.GlassT end
		Main.bgOn = true
		Lib.Skin.UiBg = "file:" .. path
		local o = Lib.Options.__wu_bgvis
		Main.bgVis = set.vis
		if o then o:SetValue(set.vis, true) end
		Main.setVis(set.vis)
	end)
end

-- 切换标签页：功能文字由透明逐渐淡入（iOS 风格；关闭「iOS 流畅动画」则不处理）
local fadeBase, fadeTw = {}, {}
local function isText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
function Main.hookFade(Window)
	local orig = Window.SelectTab
	if type(orig) ~= "function" then return end
	Window.SelectTab = function(self, tab)
		local prev = self.ActiveTab
		orig(self, tab)
		if prev == nil or prev == tab or not tab or not tab.Scroll then return end
		pcall(Main.sweep, self.Main, 0.75)   -- 切换标签页时窗口掠过一道光
		if not (Main.ios or Main.jelly) then return end
		pcall(function()
			if Main.jelly then   -- 内容从下方弹入，带果冻回弹
				tab.Scroll.Position = UDim2.fromOffset(0, 18)
				TweenService:Create(tab.Scroll, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
			end
			for o, base in pairs(fadeBase) do   -- 上一次没淡完的先还原
				if fadeTw[o] then fadeTw[o]:Cancel() fadeTw[o] = nil end
				if o.Parent then o.TextTransparency = base end
				fadeBase[o] = nil
			end
			local i = 0
			for _, o in ipairs(Main.ios and tab.Scroll:GetDescendants() or {}) do
				if isText(o) and o.TextTransparency < 0.99 then
					i += 1
					local base = o.TextTransparency
					fadeBase[o] = base
					o.TextTransparency = 1
					local t = TweenService:Create(o, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, math.min(i * 0.012, 0.18)), { TextTransparency = base })
					fadeTw[o] = t
					t.Completed:Connect(function() fadeBase[o] = nil fadeTw[o] = nil end)
					t:Play()
				end
			end
		end)
	end
end

function Main.build()
	local Window = Lib:CreateWindow({
		Title = Config.Name, Subtitle = "by " .. Config.Author, Icon = "sparkles", Folder = Config.Folder, Version = Config.Version,
		EnvKey = "__WU_AETHER", Chat = false, ESPPreview = false, Autoload = false,
	})
	Main.window, Main.tabs, Main.colH = Window, {}, {}
	Main.hookI18n()
	Main.strengthenStroke()
	pcall(Main.styleWindow)
	Main.styleFloaters()
	task.delay(1, function() if Main.alive then Main.styleFloaters() end end)   -- 水印 / 小球若稍后才创建，补做一次
	Main.hookFade(Window)
	Main.hookVisible(Window)
	Lib.OnUnload = function() Main.libGone = true Main.Destroy() end   -- 用户在 Aether 的 Settings 里点卸载时，同步清理功能

	-- 分类
	local groups, order = Features.byCategory()
	for _, name in ipairs(order) do Main.buildCategory(name, groups[name]) end

	-- 关于（含一键启动 / 停止、外观与动画开关）
	local about = Window:AddTab("关于", "info")
	local g = about:AddLeftGroupbox("控制", { Icon = "sparkles" })
	Main.stat = g:AddStat("__wu_status", { Text = "状态", Default = "未初始化" })
	g:AddButtonRow({
		{ Text = "一键启动", Func = Main.initAll },
		{ Text = "停止功能", Func = Main.stopAll },
	})
	Main.refreshStatus()
	local ap = about:AddRightGroupbox("外观", { Icon = "palette", Collapsible = true })
	ap:AddDropdown("__wu_bg", { Text = "背景图", Values = Main.bgChoices, Default = 1, Callback = function(v) Main.applyBg(v) end })
	ap:AddSlider("__wu_textsize", { Text = "字号", Min = 100, Max = 150, Default = 120, Rounding = 0, Suffix = "%", Callback = function(v) Main.setTextScale(v) end })
	ap:AddToggle("__wu_bold", { Text = "加粗字体", Default = true, Callback = function(v) Main.setBold(v) end })
	ap:AddToggle("__wu_blur", { Text = "界面模糊", Default = true, Callback = function(v) Main.setBlurOn(v) end })
	local a = about:AddLeftGroupbox("关于", { Icon = "info" })
	a:AddLabel(Config.Name .. " " .. Config.Version)
	a:AddLabel("联系：" .. Config.Contact)
	a:AddButton({ Text = "复制联系方式", Func = function()
		Notify.push("联系", copyText(Config.Contact) and "已复制" or Config.Contact, "info")
	end })
	local acc = about:AddLeftGroupbox("账号", { Icon = "key" })
	acc:AddButton({ Text = "重置卡密", Func = function()
		UI.Confirm("重置卡密", "下次启动需重新输入。", function()
			if delfile and isfile and isfile(Config.Files.Key) then pcall(delfile, Config.Files.Key) else writef(Config.Files.Key, "") end
			writef(Config.Files.ForceKey, "1")
			Notify.push("卡密", "已重置", "success")
		end, { yes = "重置" })
	end })
	acc:AddButton({ Text = "卸载脚本", Func = function()
		UI.Confirm("卸载", "关闭所有功能并移除界面。", function() Main.Destroy() end, { danger = true, yes = "卸载" })
	end })

-- 之后才注册的功能（外部脚本）自动补进对应分类
	Features.regSubs[function(f)
		if not Main.alive or not Main.window then return end
		local tab = Main.tabs[f.Category] or Main.window:AddTab(f.Category, Config.Icons[f.Category] or "layers")
		Main.tabs[f.Category] = tab
		Main.addFeatureBox(tab, f, nil, f.Category)
	end] = true
end

-- 当前游戏有专用脚本时询问是否启动（每局只问一次；不会自动开启）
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
	-- 分享链接检测（需要联网请求；失败只是不自动弹窗，仍可手动启动）
	if not env.__WU_SHARE_CHECKED then
		env.__WU_SHARE_CHECKED = true
		task.spawn(function()
			task.wait(2)
			local hit, err
			for i = 1, 3 do
				hit, err = Main.resolveDontStop()
				if hit ~= nil then break end
				task.wait(2)
			end
			if not Main.alive then return end
			if hit == nil then warn("[巫 script] 「不要停下」自动检测不可用：" .. tostring(err)) return end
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
	if UI.gui then pcall(function() UI.gui:Destroy() end) end
	local l = Lib
	if l and not Main.libGone then pcall(function() l.OnUnload = nil l:Unload() end) end
	if env.__WU_UI and env.__WU_UI.Destroy == Main.Destroy then env.__WU_UI = nil end
end

-- 加载 Aether 库（第三方库，来自你指定的仓库；加载失败不会影响功能注册表，只是没有界面）
-- iOS 风格动画：加载时对库源码做两处文本替换（必须精确匹配；库更新导致不匹配时自动跳过，界面照常使用）
--   1) Tween 默认缓动改为 Quint 减速，≥0.1s 的动画时长 ×1.4（拖动 / 悬停等短动画不变，避免跟手延迟）
--   2) 面板弹出由 0.96→1 改为 0.90→1 并带轻微回弹（Back）
-- 受 Lib.IOSAnim 控制，关于页的「iOS 流畅动画」开关可随时关闭。
function Main.patchLib(src)
	local hits, total = 0, 0
	local function sub(old, new, all)
		total = total + 1
		local from, count = 1, 0
		while true do
			local i, j = src:find(old, from, true)
			if not i then break end
			src = src:sub(1, i - 1) .. new .. src:sub(j + 1)
			from = i + #new
			count += 1
			if not all then break end
		end
		if count > 0 then hits += 1 end
	end
	sub([[local function Tween(inst, props, d, style, dir)
        local t = TweenService:Create(]], [[-- 果冻按压：按下缩小，松开弹性回弹（受 Lib.Jelly 控制）
Lib.JellyPress = function(btn, target)
        target = target or btn
        if target == btn and target.AnchorPoint == Vector2.new(0, 0) and target.Position == UDim2.new() then
                target.AnchorPoint, target.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
        end
        local sc = target:FindFirstChild("JellyScale") or Instance.new("UIScale")
        sc.Name, sc.Parent = "JellyScale", target
        local cur
        local function to(v, d, st)
                if cur then cur:Cancel() end
                cur = TweenService:Create(sc, TweenInfo.new(d, st, Enum.EasingDirection.Out), { Scale = v })
                cur:Play()
        end
        local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
        local function rel() if Lib.Jelly and sc.Scale ~= 1 then to(1, 0.6, Enum.EasingStyle.Elastic) end end
        btn.InputBegan:Connect(function(i) if Lib.Jelly and isPress(i) then to(0.9, 0.1, Enum.EasingStyle.Quad) end end)
        btn.InputEnded:Connect(function(i) if isPress(i) then rel() end end)
        btn.MouseLeave:Connect(rel)
end
local function Tween(inst, props, d, style, dir)
        if Lib.IOSAnim and (d or 0.14) >= 0.1 then
                d = (d or 0.14) * 1.4 + 0.04
                if style == nil or style == Enum.EasingStyle.Quad or style == Enum.EasingStyle.Sine then style = Enum.EasingStyle.Quint end
        end
        local t = TweenService:Create(]])
	sub([[scale.Scale = base * 0.96
                        Tween(scale, { Scale = base }, 0.2, Enum.EasingStyle.Quint)]], [[scale.Scale = base * ((Lib.Jelly or Lib.IOSAnim) and 0.9 or 0.96)
                        Tween(scale, { Scale = base }, Lib.Jelly and 0.4 or 0.2, Lib.Jelly and Enum.EasingStyle.Elastic or (Lib.IOSAnim and Enum.EasingStyle.Back or Enum.EasingStyle.Quint))]], true)
	sub([[Lib:_Glass(button, 0.7)
        local stroke = Stroke(button, "Stroke", 1, 0.3)]], [[Lib:_Glass(button, 0.7)
        Lib.JellyPress(button)
        local stroke = Stroke(button, "Stroke", 1, 0.3)]])
	sub([[Lib:_AttachPinMenu(hit, obj)]], [[Lib:_AttachPinMenu(hit, obj)
        Lib.JellyPress(hit, track)
        Lib.JellyPress(lhit, track)]])
	sub([[BackgroundColor3 = obj.Value and Lib.KnobOn() or Lib.Theme.Dim }, 0.18, Enum.EasingStyle.Quint)]], [[BackgroundColor3 = obj.Value and Lib.KnobOn() or Lib.Theme.Dim }, Lib.Jelly and 0.35 or 0.18, Lib.Jelly and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)]])
	sub([[local function Corner(p, r) return New("UICorner", { CornerRadius = UDim.new(0, r or 5), Parent = p }) end]], [[local function Corner(p, r)
        r = r or 5
        if Lib.Round then r = r * 1.7 + 2 end
        return New("UICorner", { CornerRadius = UDim.new(0, r), Parent = p })
end]])
	-- 去掉每个分组标题左侧的竖杠
	sub([[Name = "AccentMark", Size = UDim2.fromOffset(3, 12),]], [[Name = "AccentMark", Visible = false, Size = UDim2.fromOffset(3, 12),]])
	-- 左侧标签栏做成独立圆角卡片，与主内容留出间隙
	sub([[local SW = compact and 54 or 156]], [[local SW = compact and 62 or 164]])
	sub([[Name = "Sidebar", Size = UDim2.new(0, SW, 1, 0), Theme]], [[Name = "Sidebar", Size = UDim2.new(0, SW - 10, 1, -12), Position = UDim2.fromOffset(6, 6), Theme]])
	sub([[Corner(side, 8)
        win.Side = side]], [[Corner(side, 10) Stroke(side)
        win.Side = side]])
	sub([[win.SideFill = New("Frame", { Size = UDim2.new(0, 10, 1, 0),]], [[win.SideFill = New("Frame", { Visible = false, Size = UDim2.new(0, 10, 1, 0),]])
	sub([[New("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(SW, 0), Theme = { BackgroundColor3 = "Stroke" }, Parent = main })]], [[New("Frame", { Visible = false, Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(SW, 0), Theme = { BackgroundColor3 = "Stroke" }, Parent = main })]])
	return src, hits, total
end

function Main.loadLib()
	local ok, res = pcall(function()
		local src = game:HttpGet(Config.LibUrl)
		local patched, hits, total = Main.patchLib(src)
		if hits < total then warn("[巫 script] 界面补丁未完全生效（" .. hits .. "/" .. total .. "），库版本可能已更新；界面仍可正常使用") end
		local chunk, err = loadstring(patched)
		if not chunk and patched ~= src then chunk, err = loadstring(src) end   -- 补丁后无法编译就退回原版
		assert(chunk, err)
		local lib = chunk()
		if type(lib) == "table" then lib.IOSAnim, lib.Jelly, lib.Round = Main.ios, Main.jelly, true end
		return lib
	end)
	if ok and type(res) == "table" and res.CreateWindow then Lib = res return true end
	local why = ok and "库返回了无效内容" or tostring(res)
	warn("[巫 script] Aether UI 加载失败：" .. why)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = Config.Name, Text = "Aether UI 加载失败：" .. why:sub(1, 80), Duration = 8 })
	end)
	return false
end

env.__WU_UI = { Destroy = Main.Destroy, Features = Features, Notify = Notify, Config = Config, Main = Main }
Main.keyGate(function()
	if not Main.alive then return end
	if not Main.loadLib() then Main.Destroy() return end
	local ok, err = pcall(Main.build)
	Main.blurSrc.gate = false
	if not ok then
		pcall(Main.refreshBlur)
		warn("[巫 script] 界面构建失败：" .. tostring(err))
		Notify.push(Config.Name, "界面构建失败：" .. tostring(err), "error")
		return
	end
	if env.__WU_UI then env.__WU_UI.Lib = Lib end
	pcall(Main.onVisible, true)   -- 入场：画面模糊淡入、边框弹出、扫光
	Notify.push(Config.Name, "已加载", "success")
	Main.applyBg()
	task.delay(1.5, function() if Main.alive then Main.prompts() end end)
end)
return "WU_AETHER_READY"
