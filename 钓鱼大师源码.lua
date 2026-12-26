-- ===================== PlaceId 校验 (仅限指定游戏运行) =====================
do
    local EXPECTED_PLACE_ID = 99925503388128
    if game.PlaceId ~= EXPECTED_PLACE_ID then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "游戏不匹配",
                Text = "此脚本仅支持 [Remastered] Fishing Master (PlaceId: 99925503388128)",
                Duration = 5,
            })
        end)
        return
    end
end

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
local WU_BAR = { destroy = function() end, make = function() end }
local WU_BG = { apply = function() end, tab = function() end }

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

                    local sliding = nil -- 正在拖动本滑条的那个输入对象
                    local page = wrap:FindFirstAncestorOfClass("ScrollingFrame")
                    local function updateFromX(x)
                        local absPos = barBg.AbsolutePosition.X
                        local absSize = math.max(1, barBg.AbsoluteSize.X)
                        local n = minV + (maxV - minV) * math.clamp((x - absPos) / absSize, 0, 1)
                        local m = 10 ^ math.max(0, rounding)
                        n = math.clamp(math.floor(n * m + 0.5) / m, minV, maxV)
                        if n ~= obj.Value then obj:SetValue(n) end
                    end
                    local function isMine(inp)
                        if not sliding then return false end
                        if inp == sliding then return true end
                        return sliding.UserInputType == Enum.UserInputType.MouseButton1
                            and (inp.UserInputType == Enum.UserInputType.MouseMovement
                                or inp.UserInputType == Enum.UserInputType.MouseButton1)
                    end
                    barBg.InputBegan:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            playClick()
                            sliding = inp
                            if page then page.ScrollingEnabled = false end
                            updateFromX(inp.Position.X)
                            tw(dot, 0.20, { Size = UDim2.fromOffset(16, 16) }, Enum.EasingStyle.Back)
                            tw(dotHalo, 0.26, { Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 0.72 }, Enum.EasingStyle.Quart)
                        end
                    end)
                    Lib:GiveSignal(UIS.InputChanged:Connect(function(inp)
                        if isMine(inp) then
                            updateFromX(inp.Position.X)
                        end
                    end))
                    Lib:GiveSignal(UIS.InputEnded:Connect(function(inp)
                        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                            if isMine(inp) then
                                sliding = nil
                                if page then page.ScrollingEnabled = true end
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

            -- Bottom axis labels
            local unit = (title == "ms") and "ms" or ""
            local axis = new("Frame", {
                AnchorPoint = Vector2.new(0, 1),
                Position = UDim2.new(0, 0, 1, 2),
                Size = UDim2.new(1, 0, 0, 14),
                BackgroundTransparency = 1,
                ZIndex = 15,
            }, card)
            new("TextLabel", {
                Size = UDim2.fromOffset(44, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = "0" .. unit, TextSize = 9, TextColor3 = T.TextDim,
                TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16,
            }, axis)
            new("TextLabel", {
                AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
                Size = UDim2.fromOffset(44, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = tostring(math.floor(maxVal / 2 + 0.5)) .. unit, TextSize = 9, TextColor3 = T.TextDim, ZIndex = 16,
            }, axis)
            new("TextLabel", {
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0),
                Size = UDim2.fromOffset(44, 14), BackgroundTransparency = 1,
                Font = T.FontMain, Text = tostring(maxVal) .. unit, TextSize = 9, TextColor3 = T.TextDim,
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
        local pushPing = makeBarCard(gridColR, "ms", 1, 500)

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

local Obsidian = __ZH_CREATE_LIB()
env.__FISH_OBSIDIAN = Obsidian
Obsidian.ForceCheckbox = false
local function alive()
	return MY_GEN == env.__FISH_GEN and env.__FISH_OBSIDIAN == Obsidian and not Obsidian.Unloaded
end

local FishCat = require(RS.Data.Catalog.Fish)
local PDCMod = require(RS.Controllers:FindFirstChild("PlayerDataV2Controller"))
local RARITY_LV = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Divine = 7 }
local RAINBOW_IDS = { abyssal_toxic_eel = true, flame_dragon_fish = true, molten_boarfish = true }
local invCache = nil
local function refreshInv()
		local ok, m = pcall(function()
			local inv = PDCMod:Fetch().Inventory.Fishes
			local t = {}
			for k, f in pairs(inv) do
				t[tostring(f.uid or k)] = { id = tostring(f.fishId or ""), w = tonumber(f.weight) or 0, locked = f.locked == true }
			end
			return t
		end)
		if ok and type(m) == "table" then invCache = m end
		return invCache
end
task.spawn(function()
	while MY_GEN == env.__FISH_GEN and not Obsidian.Unloaded do
		refreshInv()
		task.wait(0.2)
	end
	invCache = nil
end)
local ghostOn = false
local function applyGhost()
	local ch = me.Character
	if not ch then return end
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") then
			pcall(function() d.LocalTransparencyModifier = ghostOn and 1 or 0 end)
		elseif d:IsA("BillboardGui") then
			pcall(function() d.Enabled = not ghostOn end)
		end
	end
end
local function setGhost(v)
	ghostOn = (v == true)
	applyGhost()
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
	loopGap = 0.25,
	pollGap = 0.2,
	tapHold = 0.07,
	tapGap = 0.14,
	fast = false,
	useSkill = false,
	skillInterval = 0.35,
	skillSlots = { true, true, true, true },
	reelMode = "fp",
	reelIdleInterval = 0.15,
	reelBurstEvery = 3.0,
	reelBurstDuration = 0.6,
	reelBurstInterval = 0.04,
	autoRepeatQuest = false,
	autoQTE = false,
	firstPull10x = false,
	autoCraftRainbow = false,
	questDifficulty = "Easy",
	autoLock = { enabled = false, minRarity = 5, rainbow = false, lockQuest = false },
}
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
	wanted = false,
	lastToggle = 0,
	skillEnabled = CFG.useSkill == true,
	currentIsland = "检测中",
	currentIslandId = nil,
	selling = false,
	craftBusy = false,
	busyJob = nil,
	stopWhenRoundDone = false,
	runId = 0,
	loops = 0,
	starting = false,
	startCancel = false,
}
local startAuto, stopAuto, startQuestRepeat, stopQuestRepeat, stopNav, nav
local detectCurrentIsland
local startQteWorker, stopQteWorker
local skillToggle, startSkillWorker, stopSkillWorker
local waitFishingRoundDone
-- ===================== 4. 钓鱼核心逻辑 =====================
local cachedSlots = {}
local slotMiss = {}
local function getSkillSlot(n)
	if slotMiss[n] and os.clock() < slotMiss[n] then return nil end
	local cached = cachedSlots[n]
	if cached and cached.Parent then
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
	slotMiss[n] = os.clock() + 3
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
local _fishPackets
local _fpScanAt = -99
local function giveUpFishing()
	local ok, before = pcall(function()
		local fc = getFC()
		return fc and fc.GetState and fc.GetState(fc) or nil
	end)
	if not ok then return false end
	if before == "Idling" or before == "Idle" or before == "Escaped" then return true end
	local fired = pcall(function()
		if not _fishPackets and os.clock() - _fpScanAt > 10 then
			_fpScanAt = os.clock()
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
local fpBar = { start = nil, limit = 2 }
do
	local ok, pk = pcall(function() return require(RS.Data.Packets.FishingPackets) end)
	if ok and pk then
		pk.FishFirstPullStart.OnClientEvent:Connect(function(_, _, _, tl, st)
			fpBar.start = tonumber(st)
			fpBar.limit = tonumber(tl) or 2
		end)
	end
end
local function barPos(t)
	local v = (t * 2.4) % 2
	return v <= 1 and v or 2 - v
end
local function fireFirstPull()
	local fp = getFP()
	if not fp then return end
	pcall(function() fp:Fire(true) end)
	task.wait(0.006)
	pcall(function() fp:Fire(false) end)
end
task.spawn(function()
	local busy = false
	while alive() do
		local st = getState()
		if st ~= "FirstPull" then
			busy = false
		elseif CFG.firstPull10x and not busy then
			busy = true
			local start = fpBar.start
			if start then
				local lag = 0.03
				local peak, period = 1 / 2.4, 2 / 2.4
				local el = workspace:GetServerTimeNow() - start
				local fireAt
				if barPos(el + lag) >= 0.90 then
					fireAt = el
				else
					local k = math.max(0, math.ceil((el + lag - peak) / period))
					fireAt = peak + k * period - lag
					if fireAt > fpBar.limit - lag - 0.05 then fireAt = el end
				end
				local deadline = start + fireAt
				local waitStep = 0.05
				while alive() and getState() == "FirstPull" do
					local remain = deadline - workspace:GetServerTimeNow()
					if remain <= 0 then break end
					if remain > waitStep then
						local t0 = os.clock()
						task.wait(0.004)
						local dt = os.clock() - t0
						if dt > 0.02 then waitStep = math.clamp(dt * 1.6, 0.03, 0.09) end
					else
						while workspace:GetServerTimeNow() < deadline do end
						break
					end
				end
				if alive() and getState() == "FirstPull" then fireFirstPull() end
			else
				local fc = getFC()
				local prev = fcall(fc, "GetPullBarValue") or 0
				local t0 = os.clock()
				while alive() and getState() == "FirstPull" and os.clock() - t0 < 1.9 do
					local v = fcall(fc, "GetPullBarValue") or 0
					if v > prev and v >= 0.92 then break end
					prev = v
					task.wait(0.004)
				end
				if alive() and getState() == "FirstPull" then fireFirstPull() end
			end
		end
		task.wait(0.005)
	end
end)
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
				if state.selling or state.busyJob ~= nil then return end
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
	pcall(function() a:Fire(false) end)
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
	if not lootWasVis then lootWasVis = true; lootScanAt = -99 end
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
local tapDown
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
local function lootPageOpen()
	local pg = me.PlayerGui
	local loot = pg and pg:FindFirstChild("Loot")
	local fishing = loot and loot:FindFirstChild("Fishing")
	if not fishing then return false end
	local ok, v = pcall(function() return fishing.Visible end)
	return ok and v == true
end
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
-- ===================== 自动锁鱼（真实稀有度） =====================
local _sellMod
local function getSellMod()
	if not _sellMod then
		pcall(function() _sellMod = require(RS.Controllers:FindFirstChild("SellController")) end)
	end
	return _sellMod
end
local function setFishLock(uid, want)
	if not uid then return false end
	local m = getSellMod()
	if not m then return false end
	for _ = 1, 2 do
		local ok, st, lockedNow = pcall(function() return m.ToggleLock(m, tostring(uid)) end)
		if not ok or st ~= 0 then return false end
		if lockedNow == want then return true end
	end
	return false
end
local function lockFishByUid(uid)
	return setFishLock(uid, true)
end
local LOCKED = {}
local function parseQuestRequiredFish()
	local reqs, seen = {}, {}
	local qg = me.PlayerGui and me.PlayerGui:FindFirstChild("Quests")
	if not qg then return reqs end
	for _, d in ipairs(qg:GetDescendants()) do
		if d:IsA("TextLabel") then
			local ok, raw = pcall(function() return d.Text end)
			if ok and type(raw) == "string" and raw:lower():find("required fish") then
				local text = raw:gsub("<[^>]+>", "")
				local name = text:match("Required fish:%s*(.-)%s*%(")
				local minW = tonumber(((text:match("over%s*([%d,]+)%s*kg") or ""):gsub(",", "")))
				if name and minW then
					local id = name:lower():gsub("%s+", "_")
					local key = id .. "@" .. minW
					if not seen[key] then
						seen[key] = true
						reqs[#reqs + 1] = { id = id, name = name, minWeight = minW }
					end
				end
			end
		end
	end
	return reqs
end
local function lockQuestFish()
	local reqs = parseQuestRequiredFish()
	local bp = me:FindFirstChild("Backpack")
	if not bp or #reqs == 0 then return 0, reqs end
	local fish = {}
	for _, t in ipairs(bp:GetChildren()) do
		local uid, id = t:GetAttribute("uid"), t:GetAttribute("id")
		if uid and id then
			fish[#fish + 1] = { uid = uid, id = tostring(id):lower(), w = tonumber(t:GetAttribute("weight")) or 0 }
		end
	end
	local locked = 0
	for _, r in ipairs(reqs) do
		local done, best = false, nil
		for _, f in ipairs(fish) do
			if f.id == r.id and f.w >= r.minWeight then
				local rec = invCache and invCache[tostring(f.uid)]
				local lt = LOCKED[tostring(f.uid)]
				if (lt and os.clock() - lt < 1.5) or (rec and rec.locked) then done = true break end
				if not best or f.w < best.w then best = f end
			end
		end
		if not done and best then
			local key = tostring(best.uid)
			LOCKED[key] = os.clock()
			if lockFishByUid(best.uid) then locked = locked + 1 else LOCKED[key] = nil end
		end
	end
	return locked, reqs
end
local function lockOnce(uid)
	local lt = LOCKED[uid]
	if lt and os.clock() - lt < 1.5 then return false end
	LOCKED[uid] = os.clock()
	if lockFishByUid(uid) then return true end
	LOCKED[uid] = nil
	return false
end
local function lockAllFish()
	local inv = refreshInv()
	if not inv then return 0 end
	local n = 0
	for uid, f in pairs(inv) do
		if not f.locked and lockFishByUid(uid) then
			LOCKED[uid] = os.clock()
			n = n + 1
		end
	end
	return n
end
local function runAutoLock()
	if state.craftBusy then return end
	local L = CFG.autoLock
	if L.lockQuest then
		local nq = lockQuestFish()
		if nq > 0 then notify("已锁定 " .. nq .. " 条任务要求的鱼", 3) end
	end
	if not (L.enabled or L.rainbow) then return end
	local inv = refreshInv() -- 读最新背包，刚钓到的鱼也能锁上
	if not inv then return end
	local now = os.clock()
	for u, t in pairs(LOCKED) do if not inv[u] or now - t > 2 then LOCKED[u] = nil end end
	local n = 0
	if L.rainbow then
		for uid, f in pairs(inv) do
			if RAINBOW_IDS[f.id] and not f.locked and lockOnce(uid) then
				n = n + 1
			end
		end
	end
	if L.enabled then
		for uid, f in pairs(inv) do
			local c = FishCat[f.id]
			local lv = c and RARITY_LV[c.rarity] or 0
			if not f.locked and lv >= L.minRarity and lockOnce(uid) then
				n = n + 1
			end
		end
	end
	if n > 0 then notify("已自动锁定 " .. n .. " 条", 3) end
end
local lockBusy, lockAgain = false, false
local function autoLockNewFish()
	if lockBusy then lockAgain = true return end
	lockBusy = true
	repeat
		lockAgain = false
		local ok, err = pcall(runAutoLock)
		if not ok then warn("[钓鱼大师] 自动锁鱼异常:", err) end
	until not lockAgain
	lockBusy = false
end
-- 兜底巡检：手动钓到、或上次漏掉的鱼
task.spawn(function()
	while alive() do
		task.wait(0.2)
		local L = CFG.autoLock
		if L.enabled or L.rainbow or L.lockQuest then autoLockNewFish() end
	end
end)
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
		return true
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
		if lootVisible() then pcall(collect) end
		if clickDialogueOption(name) then
			task.wait(0.12)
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
local AVOID = {
	enabled = false,
	speed = 70,
	sampleStep = 8,
	clearance = 3,
	timeout = 8,
	sellSpeed = 40,
	ignoreGroundNormalY = 0.5,
}
AVOID.grantVisible = function()
	local pg = me.PlayerGui
	local loot = pg and pg:FindFirstChild("Loot")
	local g = loot and loot:FindFirstChild("Grant")
	if not g then return false end
	local ok, v = pcall(function() return g.Visible end)
	return ok and v == true
end
AVOID.dismissGrant = function(timeout)
	local t0 = os.clock()
	local limit = timeout or 8
	local saw = false
	local quietFrom = os.clock()
	while alive() and os.clock() - t0 < limit do
		if AVOID.grantVisible() then
			saw = true
			local cx, cy = screenCenter()
			local n = 0
			while alive() and AVOID.grantVisible() and os.clock() - t0 < limit do
				n = n + 1
				tap((n % 2 == 1) and "touchU" or "touchG", cx, cy, CFG.tapHold)
				task.wait(0.2)
			end
			quietFrom = os.clock()
		else
			task.wait(0.12)
			if os.clock() - quietFrom >= (saw and 1.0 or 2.2) then break end
		end
	end
	if lootVisible() then clearLootBlocking(1.5) end
	return saw
end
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
local function wallHit(hit, target)
	if not (hit and hit.Instance and hit.Instance.CanCollide) then return false end
	if math.abs(hit.Normal.Y) >= AVOID.ignoreGroundNormalY then return false end
	if target and (hit.Position - target).Magnitude < 5 then return false end
	return true
end
local function standHeight(hum, hrp)
	local h = 3
	pcall(function()
		if hum and hum.RigType == Enum.HumanoidRigType.R15 then h = hum.HipHeight + hrp.Size.Y / 2
		else h = 2 + hrp.Size.Y / 2 end
	end)
	return math.clamp(h, 2, 6)
end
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
	if hum.SeatPart then
		hum.Sit = false
		task.wait(0.25)
	end
	maxDist = maxDist or 10
	local away = Vector3.new(hrp.Position.X - nh.Position.X, 0, hrp.Position.Z - nh.Position.Z)
	if away.Magnitude < 0.1 then away = Vector3.new(nh.CFrame.LookVector.X, 0, nh.CFrame.LookVector.Z) end
	if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
	local dest = groundDest(nh.Position + away.Unit * math.max(4, maxDist - 1.5), npc)
	glideTo(dest, { ignore = npc })
	task.wait(0.1)
	return alive() and (hrp.Position - nh.Position).Magnitude <= maxDist + 2
end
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
	clearLootBlocking(4)
	local npc, dist = nearestQuestNPC()
	if not npc then notify("接任务失败：找不到当前岛任务 NPC", 3) return false end
	if (dist or math.huge) > 10 then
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
		glideTo(groundDest(returnCF.Position))
		pcall(function() hrp.CFrame = CFrame.new(hrp.Position) * returnCF.Rotation end)
	end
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
	local wantDiff = currentQuestDifficulty() or CFG.questDifficulty
	if hasOpt("Easy") or hasOpt("Medium") or hasOpt("Hard") then
		if not hasOpt(wantDiff) then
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
		if hasOpt("Let's Go") or hasOpt("Let's go") or hasOpt("Lets go") then
			waitClickOption("Let's Go", 5)
			waitClickOption("Let's go", 2)
		end
		notify("新任务已接取 (" .. wantDiff .. ")", 3)
		task.wait(0.25)
		returnSpot()
		return true
	end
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
local function questJob(startDelay, fn)
	if quest.busy then return false end
	quest.busy = true
	task.spawn(function()
		local cw = os.clock()
		while state.craftBusy and alive() and os.clock() - cw < 30 do task.wait(0.2) end
		if state.busyJob == "sell" then
			state.sellAbort = true
			for _ = 1, 40 do
				if state.busyJob ~= "sell" or not alive() then break end
				task.wait(0.3)
			end
		end
		state.busyJob = "quest"
		state.sellAbort = false
		local wasActive = state.active
		if wasActive then state.wanted = true end
		if wasActive then
			state.pausedByQuest = true
			waitFishingRoundDone()
		end
		if startDelay and startDelay > 0 then task.wait(startDelay) end
		pcall(clearLootBlocking, 3)
		local ok, err = pcall(fn)
		if not ok then
			warn("[钓鱼大师] 任务流程异常:", err)
			notify("任务流程异常，已自动恢复", 3)
		end
		pcall(closeDialogue)
		pcall(unlockView, "quest")
		state.pausedByQuest = false
		state.busyJob = nil
		quest.busy = false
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
			local ok, err = pcall(function()
				hookNotif(me.PlayerGui and me.PlayerGui:FindFirstChild("NotificationGui"))
				pollN = pollN + 1
				if pollN % 3 == 1 then checkQuestNotification() end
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
end
stopQuestRepeat = function(silent)
	CFG.autoRepeatQuest = false
	quest.listening = false
	quest.token = quest.token + 1
	quest.workerAlive = false
	for _, c in ipairs(quest.conns) do pcall(function() c:Disconnect() end) end
	quest.conns = {}
	quest.seen = setmetatable({}, { __mode = "k" })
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
				if stg ~= "Idle" and stg ~= "Idling" and stg ~= "?" then pcall(giveUpFishing) end
			end
			if lootVisible() then
				state.phase = "收获"
				collect()
				local now = fishCount(true)
				if now > lastFish then
					state.caught = state.caught + (now - lastFish)
					lastFish = now
					autoLockNewFish()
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
					pcall(giveUpFishing)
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
					if st == "FirstPull" and CFG.firstPull10x then
						task.wait(0.01)
					else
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
					end
				end
				if not running() then break end
				if os.clock() - tr >= CFG.reelTimeout then pcall(giveUpFishing) end
				state.phase = "收获"
				local tc = os.clock()
				while running() and os.clock() - tc < 6 do
					local looted = lootVisible()
					if looted then collect() end
					local now = fishCount(looted)
					if now > lastFish then
						state.caught = state.caught + (now - lastFish)
						lastFish = now
						notify("钓到 " .. state.fishName .. " · 累计 " .. state.caught .. " 条", 2)
						autoLockNewFish()
						break
					end
					if looted then break end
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
			state.active = false
			notify("自动钓鱼多次异常，稍后自动重启", 4)
			break
		end
		task.wait(1)
	end
	state.loops = math.max(0, state.loops - 1)
end
startAuto = function(silent)
	if state.active or state.starting or state.craftBusy then return end
	state.starting = true
	state.startCancel = false
	local okAll, err = pcall(function()
		local t0 = os.clock()
		while state.loops > 0 and os.clock() - t0 < 2 do task.wait(0.05) end
		if state.loops > 0 then
			if not silent then notify("上一轮钓鱼尚未退出，请稍后再试") end
			return
		end
		state.stopWhenRoundDone = false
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
stopAuto = function(silent)
	if not silent then state.wanted = false end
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
waitFishingRoundDone = function(timeout)
	if not state.active then return true end
	state.stopWhenRoundDone = true
	local deadline = os.clock() + (timeout or 40)
	while state.active and alive() and os.clock() < deadline do
		task.wait(0.2)
	end
	if state.active then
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
	step = 0,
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
		stallSampleAcc = stallSampleAcc + stepDt
		if stallSampleAcc >= 0.25 then
			if avoiding then
				stallT = 0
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
	env.__FPSBOOST = FPS
end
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
-- ===================== 8. UI =====================
local Window = Obsidian:CreateWindow({
	Title = "钓鱼大师",
	Footer = "钓鱼 · 任务 · 导航",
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
local function remoteOpen(ctrlName, method)
	local ok, mod = pcall(function() return require(RS.Controllers:FindFirstChild(ctrlName)) end)
	if not ok or type(mod) ~= "table" then notify("控制器不可用：" .. ctrlName) return end
	local fn = mod[method or "Open"]
	if type(fn) ~= "function" then notify("入口不存在：" .. ctrlName) return end
	local ok2, e = pcall(function() return fn(mod) end)
	notify(ok2 and ("已打开 " .. ctrlName) or ("打开失败：" .. tostring(e):sub(1, 36)))
end
local sellCfg = {
	enabled = false,
	threshold = 50,
	timerEnabled = false,
	intervalMin = 30,
	nextAt = 0,
	retryAt = 0,
}
-- ===== 自动卖鱼：找最近鱼贩→微步靠近→Sell All→Confirm（实测流程） =====
local function findFishMerchant()
	local char=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not char then return nil,math.huge end
	local best,bestD=nil,math.huge
	local function consider(c)
		if not c:IsA("Model") then return end
		local h=c:FindFirstChild("HumanoidRootPart")
		if not h then return end
		local d=(h.Position-char.Position).Magnitude
		if d<bestD then bestD=d;best=c end
	end
	local islands=WS:FindFirstChild("World") and WS.World:FindFirstChild("Islands")
	if islands then
		for _,is in ipairs(islands:GetChildren()) do
			local inter=is:FindFirstChild("Interactives")
			if inter then for _,c in ipairs(inter:GetChildren()) do
				local n=c.Name:lower()
				if n:find("fish_seller") or n:find("fish_merchant") then consider(c) end
			end end
		end
	end
	if not best then
		for _,c in ipairs(WS:GetDescendants()) do
			local n=c.Name:lower()
			if c:IsA("Model") and (n:find("fish_seller") or n:find("fish_merchant")) then consider(c) end
		end
	end
	return best,bestD
end
local function sellAllFish(immediate)
	if state.selling then notify("卖鱼进行中") return false end
	if state.craftBusy then notify("正在兑换彩虹饵料，请稍后") return false end
	if state.busyJob == "quest" or quest.busy then return false end
	if fishCount(true) <= 0 then notify("库存为 0，无需卖出") return false end
	state.selling=true
	state.busyJob="sell"
	state.sellAbort=false
	local wasActive=state.active
	local wasSkill=state.skillEnabled
	local restored = false
	local function restoreAfterSell()
		if restored then return end
		restored = true
		state.selling=false
		local tookOver = state.busyJob ~= "sell"
		if not tookOver then state.busyJob=nil end
		if wasSkill then
			state.skillEnabled=true; startSkillWorker()
			pcall(function() skillToggle:SetValue(true) end)
		end
		if tookOver then return end
		if wasActive then state.wanted=true end
		if wasActive and state.wanted and alive() then pcall(startAuto,true) end
	end
	if wasSkill then
		state.skillEnabled=false; stopSkillWorker()
		pcall(function() skillToggle:SetValue(false) end)
	end
	if wasActive then state.wanted=false end
	if wasActive and not immediate then notify("等待本轮结束后卖鱼", 3) end
	local function sellFlow()
		if wasActive and immediate then
			stopAuto(true)
			pcall(giveUpFishing)
			task.wait(0.3)
		elseif wasActive then
			state.stopWhenRoundDone = true
			local deadline = os.clock() + 40
			while state.active and alive() and os.clock() < deadline do
				if state.sellAbort then
					state.stopWhenRoundDone = false
					sellCfg.retryAt = os.clock() + 2
					notify("卖鱼让位任务，已中止"); restoreAfterSell(); return
				end
				task.wait(0.2)
			end
			if state.active then
				state.stopWhenRoundDone = false
				stopAuto(true)
			end
		end
		if state.sellAbort then sellCfg.retryAt = os.clock() + 2 notify("卖鱼让位任务，已中止"); restoreAfterSell(); return end
		local npc=findFishMerchant()
		if not npc then sellCfg.retryAt = os.clock() + 6 notify("找不到鱼贩NPC"); restoreAfterSell(); return end
		local hrp=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local nh=npc:FindFirstChild("HumanoidRootPart")
		local pp=nh and nh:FindFirstChildOfClass("ProximityPrompt")
		if not (hrp and nh and pp) then sellCfg.retryAt = os.clock() + 6 notify("鱼贩交互异常"); restoreAfterSell(); return end
		local returnCF = hrp.CFrame
		local function returnToOrigin()
			if not hrp or not hrp.Parent then return end
			glideTo(groundDest(returnCF.Position), { speed = AVOID.sellSpeed })
		end
		do
			local away = Vector3.new(hrp.Position.X - nh.Position.X, 0, hrp.Position.Z - nh.Position.Z)
			if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
			local destS = groundDest(nh.Position + away.Unit * 8, npc)
			glideTo(destS, { ignore = npc, speed = AVOID.sellSpeed, abort = function() return state.sellAbort end })
			if state.sellAbort then sellCfg.retryAt = os.clock() + 2 notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
		end
		task.wait(0.3)
		autoLockNewFish() -- Sell All 会卖掉所有未锁的鱼，卖之前先锁一遍
		local lockWait = os.clock()
		while lockBusy and os.clock() - lockWait < 8 do task.wait(0.1) end
		pcall(function() firesignal(pp.Triggered,pp) end)
		for _ = 1, 9 do
			if state.sellAbort then sellCfg.retryAt = os.clock() + 2 notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			task.wait(0.3)
		end
		local dlg=me.PlayerGui:FindFirstChild("Dialogue")
		local f=dlg and dlg:FindFirstChild("Frame")
		local function clickOpt(name)
			local a=f and f:FindFirstChild("Actions"); if not a then return false end
			for _,c in ipairs(a:GetDescendants()) do if c:IsA("TextButton") then local t=c:FindFirstChild("Title"); if t then local ok,x=pcall(function() return t.Text end); if ok and x and x:lower():find(name:lower()) then pcall(function() firesignal(c.Activated) end); return true end end end end
			return false
		end
		if not clickOpt("Sell All") then sellCfg.retryAt = os.clock() + 6 notify("未找到 Sell All 选项"); returnToOrigin(); restoreAfterSell(); return end
		for _ = 1, 8 do
			if state.sellAbort then sellCfg.retryAt = os.clock() + 2 notify("卖鱼让位任务，已中止"); returnToOrigin(); restoreAfterSell(); return end
			task.wait(0.3)
		end
		local sold = clickOpt("Confirm")
		sellCfg.retryAt = os.clock() + (sold and 2 or 6)
		notify(sold and "已确认出售" or "未找到确认选项")
		task.wait(2)
		for k=1,3 do
			if clickOpt("Goodbye") then break end
			task.wait(0.5)
		end
		task.wait(0.5)
		closeDialogue()
		returnToOrigin()
		notify(sold and "卖鱼完成，已回到原位置" or "这次没卖出去，已回到原位置")
	end
	task.spawn(function()
		local ok, err = pcall(sellFlow)
		if not ok then
			sellCfg.retryAt = os.clock() + 6
			warn("[钓鱼大师] 卖鱼流程异常:", err)
			notify("卖鱼流程异常，已自动恢复", 3)
		end
		if state.busyJob == "sell" then pcall(closeDialogue) end
		pcall(unlockView, "sell")
		restoreAfterSell()
	end)
	return true
end
local function openCrate(crateId, label)
	local ok, mod = pcall(function() return require(RS.Controllers:FindFirstChild("CrateGachaController")) end)
	if not ok or type(mod) ~= "table" then notify("宝箱控制器不可用") return end
	pcall(function() mod._crateId = crateId end)
	local ok2, e = pcall(function() return mod.Open(mod, crateId) end)
	notify(ok2 and ("已打开 " .. label .. " [" .. tostring(crateId) .. "]") or ("打开失败：" .. tostring(e):sub(1, 40)))
end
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
	WU_BAR.destroy()
	setGhost(false)
end
local function fullCleanup()
	cleanupAll()
	pcall(function() if not Obsidian.Unloaded then Obsidian:Unload() end end)
end
local tabFish = Window:AddTab("钓鱼", "fish")
local tabSell = Window:AddTab("卖鱼 / 锁鱼", "coins")
local tabNav = Window:AddTab("导航", "ship")
local tabGacha = Window:AddTab("抽卡 / 宝箱", "cube")
local tabSys = Window:AddTab("系统", "settings")

local gFish = tabFish:AddLeftGroupbox("自动钓鱼")
local gQuest = tabFish:AddLeftGroupbox("任务")
local gStat = tabFish:AddRightGroupbox("状态")

local fishToggle = gFish:AddToggle("AutoFishEnabled", {
	Text = "自动钓鱼",
	Default = false,
	Callback = function(v)
		state.lastToggle = os.clock()
		if v then
			startAuto(false)
		else
			stopAuto(false)
			if state.skillEnabled then
				state.skillEnabled = false
				CFG.useSkill = false
				stopSkillWorker()
				pcall(function() skillToggle:SetValue(false) end)
			end
		end
	end,
})
gFish:AddToggle("FastFishing", {
	Text = "极速钓鱼",
	Default = CFG.fast,
	Tooltip = "压缩收鱼页点击与抛竿间隔",
	Callback = function(v) applySpeed(v == true) end,
})
gFish:AddToggle("FirstPull10x", {
	Text = "自动 10X 伤害",
	Default = CFG.firstPull10x,
	Tooltip = "首拉甜点自动打 x10",
	Callback = function(v) CFG.firstPull10x = (v == true) end,
})
gFish:AddToggle("AutoQTE", {
	Text = "自动小游戏",
	Default = CFG.autoQTE,
	Callback = function(v)
		CFG.autoQTE = (v == true)
		if CFG.autoQTE then startQteWorker() else stopQteWorker() end
	end,
})
skillToggle = gFish:AddToggle("AutoUseSkillEnabled_v2", {
	Text = "自动技能",
	Default = state.skillEnabled,
	Callback = function(v)
		local on = (v == true)
		state.skillEnabled = on
		CFG.useSkill = on
		if on then startSkillWorker() else stopSkillWorker() end
	end,
})
gQuest:AddToggle("AutoQuest", {
	Text = "自动重复任务",
	Default = CFG.autoRepeatQuest,
	Callback = function(v) setQuestRepeatEnabled(v == true, false) end,
})
local islandStatusLbl = addWrapLabel(gStat, "岛屿：检测中")
local statusLbl = addWrapLabel(gStat, "待机")

local gSell = tabSell:AddLeftGroupbox("自动卖鱼")
local gSellStat = tabSell:AddRightGroupbox("库存")
local gLock = tabSell:AddRightGroupbox("自动锁鱼")

gSell:AddToggle("AutoSellByStock", {
	Text = "库存达标卖出",
	Default = false,
	Callback = function(v)
		sellCfg.enabled = (v == true)
		sellCfg.retryAt = 0
	end,
})
gSell:AddSlider("AutoSellThreshold", {
	Text = "库存阈值（条）",
	Default = sellCfg.threshold,
	Min = 1, Max = 50, Rounding = 0, Compact = false,
	Callback = function(v)
		sellCfg.threshold = math.clamp(math.floor(tonumber(v) or 50), 1, 50)
		sellCfg.retryAt = 0
	end,
})
gSell:AddToggle("AutoSellByTimer", {
	Text = "定时卖出",
	Default = false,
	Callback = function(v)
		sellCfg.timerEnabled = (v == true)
		sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
		sellCfg.retryAt = 0
	end,
})
gSell:AddSlider("AutoSellInterval", {
	Text = "定时间隔（分钟）",
	Default = sellCfg.intervalMin,
	Min = 1, Max = 120, Rounding = 0, Compact = false,
	Callback = function(v)
		sellCfg.intervalMin = math.max(1, math.floor(tonumber(v) or 30))
		sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60
	end,
})
gSell:AddSlider("SellGlideSpeed", {
	Text = "平移速度",
	Default = AVOID.sellSpeed,
	Min = 10, Max = 95, Rounding = 0, Compact = false,
	Suffix = " 格/秒",
	Callback = function(v) AVOID.sellSpeed = math.clamp(tonumber(v) or 40, 10, 95) end,
})
gSell:AddButton({ Text = "卖鱼（等本轮钓完）", Func = function() sellAllFish(false) end })
gSell:AddButton({ Text = "立即卖鱼", Func = function() sellAllFish(true) end })
local sellStatusLbl = addWrapLabel(gSellStat, "0 条")

gLock:AddToggle("AutoLockFish", {
	Text = "自动锁定高品质鱼",
	Default = false,
	Tooltip = "按图鉴真实稀有度，锁定所选稀有度及以上的全部鱼",
	Callback = function(v)
		CFG.autoLock.enabled = (v == true)
		if v then autoLockNewFish() end
	end,
})
local RARITY_NAMES = { "普通", "优秀", "稀有", "史诗", "传说", "神话", "神圣" }
local rarityEdit = 0
gLock:AddSlider("AutoLockRarity", {
	Text = "锁定稀有度",
	Default = CFG.autoLock.minRarity,
	Min = 1, Max = 7, Rounding = 0, Compact = false,
	FormatDisplayValue = function(_, v)
		local name = RARITY_NAMES[math.floor(v + 0.5)] or "?"
		return v >= 7 and ("仅" .. name) or (name .. "及以上")
	end,
	Callback = function(v)
		CFG.autoLock.minRarity = math.clamp(math.floor((tonumber(v) or 5) + 0.5), 1, 7)
		-- 停手后再锁：避免拖动途中经过低档位时把杂鱼全锁了
		rarityEdit = rarityEdit + 1
		local mine = rarityEdit
		task.delay(0.35, function()
			if mine == rarityEdit and CFG.autoLock.enabled and alive() then autoLockNewFish() end
		end)
	end,
})
gLock:AddToggle("AutoLockRainbow", {
	Text = "自动锁定彩虹饵料鱼",
	Default = false,
	Tooltip = "Abyssal Toxic Eel / Flame Dragon Fish / Molten Boarfish 各留 1 条",
	Callback = function(v)
		CFG.autoLock.rainbow = (v == true)
		if v then autoLockNewFish() end
	end,
})
gLock:AddButton({ Text = "锁定背包全部鱼", Func = function()
	notify("已锁定 " .. lockAllFish() .. " 条", 3)
end })
gLock:AddToggle("AutoLockQuestFish", {
	Text = "自动锁任务要求的鱼",
	Default = false,
	Tooltip = "按任务的 Required fish 要求，每条要求只锁一条符合的鱼",
	Callback = function(v)
		CFG.autoLock.lockQuest = (v == true)
		if v then lockQuestFish() end
	end,
})
gLock:AddButton({ Text = "立即锁任务要求的鱼", Func = function()
	local n, req = lockQuestFish()
	notify("任务要求 " .. #req .. " 条 · 新锁 " .. n .. " 条", 4)
end })
gLock:AddToggle("AutoCraftRainbow", {
	Text = "自动兑换彩虹饵料",
	Default = CFG.autoCraftRainbow,
	Tooltip = "集齐 3 种传说鱼各 1 条后：解锁→走近 NPC→打开 Craft→兑换",
	Callback = function(v)
		CFG.autoCraftRainbow = (v == true)
		if v ~= true then state.craftOrigin = nil end
	end,
})
local craftNpc
local function findCraftNpc()
	if craftNpc and craftNpc.Parent then return craftNpc end
	for _, d in ipairs(WS:GetDescendants()) do
		if d:GetAttribute("InteractiveId") == "npc_rainbow_bait_crafter" then
			craftNpc = d
			return d
		end
	end
	return nil
end
local function rainbowCraftTodo()
	local inv = refreshInv()
	if not inv then return nil, "读取背包失败" end
	local have, best = {}, {}
	for uid, f in pairs(inv) do
		if RAINBOW_IDS[f.id] then
			if f.locked then
				local b = best[f.id]
				if not b or f.w < b.w then best[f.id] = { uid = uid, w = f.w } end
			else
				have[f.id] = true
			end
		end
	end
	local todo = {}
	for id in pairs(RAINBOW_IDS) do
		if not have[id] then
			local b = best[id]
			if not b then
				local c = FishCat[id]
				return nil, "缺少 " .. (c and c.name or id)
			end
			todo[#todo + 1] = b.uid
		end
	end
	return todo
end
local function craftRainbow()
	if state.craftBusy then return false, "忙碌中", false end
	if state.selling or nav.active or state.busyJob or state.pausedByQuest or quest.busy or state.starting then
		return false, "忙碌中", false
	end
	local todo, missing = rainbowCraftTodo()
	if not todo then return false, missing, false end
	local st = getState()
	if not state.active and st ~= "Idling" and st ~= "Idle" then return false, "钓鱼中", false end
	local origin = state.craftOrigin
	if origin and os.clock() - (origin.t or 0) > 180 then origin = nil end
	if not origin then
		local ho = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if ho then
			origin = { cf = ho.CFrame, island = detectCurrentIsland and detectCurrentIsland() or nil, t = os.clock() }
			state.craftOrigin = origin
		end
	end
	local function restoreOrigin()
		if not origin or not origin.cf then return end
		local curIsl = detectCurrentIsland and detectCurrentIsland()
		if origin.island and curIsl and origin.island.id and curIsl.id and origin.island.id ~= curIsl.id then
			pcall(travelTo, origin.island.id)
			curIsl = detectCurrentIsland and detectCurrentIsland()
		end
		local h = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if not h then return end
		local sameIsland = (not origin.island) or (not curIsl) or (not origin.island.id) or (not curIsl.id) or origin.island.id == curIsl.id
		if sameIsland and (h.Position - origin.cf.Position).Magnitude > 1.5 then
			pcall(function() glideTo(groundDest(origin.cf.Position), { speed = AVOID.sellSpeed }) end)
		end
	end
	state.craftBusy = true
	local wasAuto = state.active
	if wasAuto then
		stopAuto(true)
		local tw = os.clock()
		while state.loops > 0 and os.clock() - tw < 1.5 do task.wait(0.05) end
		tw = os.clock()
		while getState() ~= "Idling" and getState() ~= "Idle" and os.clock() - tw < 2.5 do task.wait(0.1) end
	end
	local st2 = getState()
	if st2 ~= "Idling" and st2 ~= "Idle" then
		state.craftBusy = false
		if fishToggle and fishToggle.Value then pcall(startAuto, true) end
		return false, "钓鱼中", false
	end
	local ok, a, b = pcall(function()
		for _, uid in ipairs(todo) do
			if not setFishLock(uid, false) then return false, "解锁材料鱼失败" end
		end
		local npc = findCraftNpc()
		if not npc then
			local isl = detectCurrentIsland and detectCurrentIsland()
			if isl and isl.id ~= "island_lotus" then
				travelTo("island_lotus")
				return false, "正在前往莲花岛"
			end
			return false, "未找到兑换 NPC（请到莲花岛 Hua Heshang 附近）"
		end
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local nh = npc:FindFirstChild("HumanoidRootPart")
		if not (hrp and nh) then return false, "角色未就绪" end
		if (hrp.Position - nh.Position).Magnitude > 9 then
			if not approachNPC(npc, 8) then approachNPC(npc, 10) end
			task.wait(0.2)
		end
		local dist = (hrp.Position - nh.Position).Magnitude
		if dist > 12 then return false, string.format("距 NPC 太远(%.0f)", dist) end
		local ic = require(RS.Controllers:FindFirstChild("InteractiveController"))
		if not (ic and ic:Activate(me, "npc_rainbow_bait_crafter", npc)) then
			return false, "打开 Craft 界面失败"
		end
		task.wait(0.35)
		local SP = require(RS.Data.Packets.SuperBossPackets)
		local msgs = { [1] = "数据未加载", [2] = "距离太远", [3] = "缺少材料", [4] = "已达上限", [5] = "缺少材料鱼", [6] = "正在制作", [7] = "兑换失败", [8] = "岛屿未解锁" }
		local function totalFish()
			local inv2 = refreshInv()
			if not inv2 then return 0 end
			local n = 0
			for _, f in pairs(inv2) do
				if RAINBOW_IDS[f.id] then n = n + 1 end
			end
			return n
		end
		local made, stop = 0, nil
		for _ = 1, 50 do
			local todo2, missing2 = rainbowCraftTodo()
			if not todo2 then
				if made == 0 then stop = missing2 end
				break
			end
			local unlockedOk = true
			for _, uid in ipairs(todo2) do
				if not setFishLock(uid, false) then unlockedOk = false; break end
			end
			if not unlockedOk then stop = "解锁材料鱼失败"; break end
			local before = totalFish()
			local okReq, status = pcall(function() return SP.CraftBait:Fire() end)
			if not okReq then stop = "兑换请求失败"; break end
			if status ~= 0 then stop = msgs[status] or ("兑换失败(" .. tostring(status) .. ")"); break end
			made = made + 1
			local tw2 = os.clock()
			local after = totalFish()
			while after > before - 3 and os.clock() - tw2 < 1.5 do
				task.wait(0.08)
				after = totalFish()
			end
			if after > before - 3 then stop = "库存未刷新，已停止"; break end
			task.wait(0.1)
		end
		pcall(function() require(RS.Controllers:FindFirstChild("UIController")):Close("Craft") end)
		if made > 0 then
			task.wait(0.15)
			pcall(AVOID.dismissGrant, 8)
			local msg = "已兑换彩虹饵料 x" .. made
			if stop and not stop:find("^缺少") then msg = msg .. "（" .. stop .. "）" end
			return true, msg
		end
		return false, stop or "缺少材料鱼"
	end)
	local msg = tostring(b or a)
	local keepOrigin = (not ok) or (a == false and (msg == "正在前往莲花岛" or msg:find("未找到兑换 NPC") ~= nil))
	if origin and not keepOrigin then
		restoreOrigin()
		state.craftOrigin = nil
	end
	state.craftBusy = false
	if fishToggle and fishToggle.Value then pcall(startAuto, true) end
	if not ok then return false, "异常: " .. tostring(a), true end
	return a == true, msg, true
end
task.spawn(function()
	local lastMsg, lastAt = "", 0
	while alive() do
		task.wait(0.5)
		if CFG.autoCraftRainbow and not state.craftBusy then
			local ok, msg, tried = craftRainbow()
			if tried then
				if ok then
					notify(msg, 4)
					lastMsg, lastAt = "", 0
					task.wait(1)
				else
					if msg ~= lastMsg or os.clock() - lastAt > 6 then
						notify(msg, 4)
						lastMsg, lastAt = msg, os.clock()
					end
					task.wait(2)
				end
			end
		end
	end
end)

local gIsland = tabNav:AddLeftGroupbox("岛屿")
local gCar = tabNav:AddRightGroupbox("车辆")
for _, is in ipairs(ISLANDS) do
	gIsland:AddButton({
		Text = string.format("%s (Lv.%d)", is.name, is.level),
		Func = function() travelTo(is.id) end,
	})
end
gCar:AddSlider("NavigationSpeed", {
	Text = "导航速度",
	Default = CAR_CFG.step,
	Min = 0, Max = 6, Rounding = 0, Compact = false,
	FormatDisplayValue = function(_, v)
		return v <= 0 and "原生驾驶" or ("自定义 " .. v)
	end,
	Callback = function(v) CAR_CFG.step = math.clamp(math.floor((tonumber(v) or 0) + 0.5), 0, 6) end,
})
gCar:AddButton({
	Text = "生成卡车并上车",
	Func = function()
		local ok, msg = spawnCar()
		if not ok then notify(msg) return end
		local _, m2 = enterCar()
		notify(m2)
	end,
})
gCar:AddButton({ Text = "下车", Func = function() notify(exitCar() and "已下车" or "未在驾驶座") end })
gCar:AddButton({ Text = "停止导航", Func = function() stopNav(false) end })

local gGacha = tabGacha:AddLeftGroupbox("抽卡")
local gCrate = tabGacha:AddRightGroupbox("宝箱 / 市场")
gGacha:AddButton({ Text = "光环抽卡", Func = function() remoteOpen("AuraGachaController", "Open") end })
gGacha:AddButton({ Text = "技能抽卡", Func = function() remoteOpen("SkillGachaController", "Open") end })
gGacha:AddButton({ Text = "角色抽卡", Func = function() remoteOpen("UnitGachaController", "OpenFor") end })
gGacha:AddButton({ Text = "角色技能抽卡", Func = function() remoteOpen("UnitSkillGachaController", "Open") end })
gCrate:AddButton({ Text = "技能市场", Func = function()
	local ps = me.PlayerGui:FindFirstChild("PremiumSkill")
	local f = ps and ps:FindFirstChild("Frame")
	if f then pcall(function() f.Visible = true end) else notify("技能市场界面不存在") end
end })
gCrate:AddButton({ Text = "海洋宝箱", Func = function() openCrate("crate_ocean_chest", "海洋宝箱") end })
gCrate:AddButton({ Text = "龙宝箱", Func = function() openCrate("crate_dragon_chest", "龙宝箱") end })

local gPerf = tabSys:AddLeftGroupbox("性能 / 挂机")
local gMaint = tabSys:AddRightGroupbox("维护")
gPerf:AddToggle("FpsBoost", {
	Text = "FPS 优化",
	Default = false,
	Tooltip = "一次性清理贴图、特效与阴影，关闭后恢复",
	Callback = function(v)
		if v == true then
			FPS.on({ onDone = function(c)
				notify(string.format("FPS 优化完成：贴图%d 网格%d 材质%d 特效%d 后处理%d", c.tex, c.mesh, c.part, c.fx, c.post), 5)
			end })
		else
			notify(FPS.off())
		end
	end,
})
gPerf:AddToggle("AntiAfk", {
	Text = "防掉线",
	Default = false,
	Callback = function(v) if v == true then AFK.on() else AFK.off() end end,
})
gPerf:AddToggle("AvoidObstacle", {
	Text = "穿墙平移",
	Default = false,
	Tooltip = "靠近NPC时升空绕过障碍；关闭则直线平移",
	Callback = function(v) AVOID.enabled = (v == true) end,
})
gPerf:AddToggle("LocalGhost", {
	Text = "本地隐身",
	Default = false,
	Tooltip = "只在自己屏幕上隐藏角色，不影响别人",
	Callback = function(v)
		setGhost(v == true)
	end,
})
gMaint:AddButton({
	Text = "解锁视角 / 清除卡死",
	Tooltip = "释放残留触摸、关对话框、恢复相机",
	Func = function() unlockView("manual"); notify("已尝试解锁") end,
})
gMaint:AddButton({ Text = "卸载脚本", Func = fullCleanup })

do
local function __srv()
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local AGE_FILE = "WuScript/hop_server_age.json"
local ageDb, ageLoaded = nil, false
local function loadAge()
	if ageLoaded then return ageDb end
	ageLoaded = true
	ageDb = {}
	pcall(function()
		if isfile and isfile(AGE_FILE) then
			local d = HttpService:JSONDecode(readfile(AGE_FILE))
			if type(d) == "table" then ageDb = d end
		end
	end)
	local now = os.time()
	local cur = ageDb[game.JobId]
	if type(cur) ~= "table" then cur = {} ageDb[game.JobId] = cur end
	if not cur.first then cur.first = now end
	cur.last = now
	return ageDb
end
local function saveAge()
	if not ageDb then return end
	pcall(function()
		if writefile then writefile(AGE_FILE, HttpService:JSONEncode(ageDb)) end
	end)
end
local function noteServers(set)
	local db = loadAge()
	local now = os.time()
	local present = {}
	for id in pairs(set) do
		present[id] = true
		local rec = db[id]
		if type(rec) ~= "table" then rec = {} db[id] = rec end
		if not rec.first then rec.first = now end
		rec.last = now
	end
	for id, rec in pairs(db) do
		if not present[id] and type(rec) == "table" and now - (tonumber(rec.last) or 0) > 43200 then
			db[id] = nil
		end
	end
	saveAge()
end
local function httpGet(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" and #res > 0 then return res end
	if type(request) == "function" then
		local ok2, r = pcall(request, { Url = url, Method = "GET" })
		if ok2 and type(r) == "table" and type(r.Body) == "string" then return r.Body end
	end
	if type(http_request) == "function" then
		local ok3, r = pcall(http_request, { Url = url, Method = "GET" })
		if ok3 and type(r) == "table" and type(r.Body) == "string" then return r.Body end
	end
	return nil
end
local function fetchServers(order)
	local list, set = {}, {}
	local cursor
	for _ = 1, 6 do
		local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=" .. order .. "&limit=100&excludeFullGames=false"
		if cursor then url = url .. "&cursor=" .. cursor end
		local raw = httpGet(url)
		if not raw then break end
		local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if not ok or type(data) ~= "table" or type(data.data) ~= "table" then break end
		for _, s in ipairs(data.data) do
			if type(s) == "table" and type(s.id) == "string" and not set[s.id] then
				set[s.id] = s
				list[#list + 1] = s
			end
		end
		cursor = data.nextPageCursor
		if not cursor or cursor == "" then break end
		task.wait(0.05)
	end
	return list, set
end
local function sortCandidates(list)
	table.sort(list, function(a, b)
		local pa, pb = tonumber(a.playing) or 0, tonumber(b.playing) or 0
		if pa ~= pb then return pa < pb end
		local fa, fb = tonumber(a.ping) or 9999, tonumber(b.ping) or 9999
		return fa < fb
	end)
end
local trackerStarted = false
local function startTracker()
	if trackerStarted then return end
	trackerStarted = true
	task.spawn(function()
		task.wait(10)
		while alive() do
			local _, set = fetchServers("Asc")
			if next(set) then noteServers(set) end
			task.wait(45)
		end
	end)
end
local function queueReload()
	local q
	if type(queue_on_teleport) == "function" then q = queue_on_teleport
	elseif type(syn) == "table" and type(syn.queue_on_teleport) == "function" then q = syn.queue_on_teleport
	elseif type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" then q = fluxus.queue_on_teleport
	elseif type(Krnl) == "table" and type(Krnl.queue_on_teleport) == "function" then q = Krnl.queue_on_teleport
	elseif type(getgenv) == "function" and type(getgenv().queue_on_teleport) == "function" then q = getgenv().queue_on_teleport
	end
	if not q then return false end
	local payload = [==[
repeat task.wait() until game:IsLoaded()
pcall(function()
	if game.PlaceId ~= 99925503388128 then return end
	if not isfile then return end
	local paths = { "WuScript/fishing_master.lua", "fishing_master.lua", "钓鱼大师源码.lua" }
	for _, path in ipairs(paths) do
		if isfile(path) then
			local src = readfile(path)
			if type(src) == "string" and #src > 0 then
				local fn = loadstring(src)
				if fn then fn() return end
			end
		end
	end
end)
]==]
	local ok = pcall(q, payload)
	return ok
end
local function doTeleport(jobId)
	pcall(releaseInputs)
	local queued = queueReload()
	local ok = pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, me) end)
	if ok then
		if not queued then notify("执行器不支持跳服自动加载，跳转后请手动加载", 4) end
		return true
	end
	local ok2, err = pcall(function()
		local opts = Instance.new("TeleportOptions")
		opts.ServerInstanceId = jobId
		TeleportService:TeleportAsync(game.PlaceId, { me }, opts)
	end)
	if ok2 then
		if not queued then notify("执行器不支持跳服自动加载，跳转后请手动加载", 4) end
		return true
	end
	notify("跳转失败：" .. tostring(err), 4)
	return false
end
AVOID.queueReload = queueReload
local function hopServer(mode, dry, waitSec)
	if mode == "specified" then
		local raw = tostring(AVOID.hopJobId or ""):gsub("%s+", "")
		local job = raw:match("[?&]gameInstanceId=([%w%-_]+)") or raw:match("[?&]jobId=([%w%-_]+)") or raw
		if #job < 6 or not job:match("^[%w%-_]+$") then
			notify("请输入有效的服务器 JobId 或链接", 3)
			return nil
		end
		if job == game.JobId then notify("已经是当前服务器", 3) return nil end
		if dry then return { id = job } end
		notify("正在跳转到指定服务器…", 3)
		task.wait(0.4)
		if doTeleport(job) then return { id = job } end
		return nil
	end
	if mode == "min" or mode == "max" then
		local _, set = fetchServers(mode == "min" and "Asc" or "Desc")
		if not next(set) then notify("获取服务器列表失败", 3) return nil end
		noteServers(set)
		startTracker()
		local list = {}
		for _, s in pairs(set) do
			local playing = tonumber(s.playing) or 0
			local maxp = tonumber(s.maxPlayers) or 20
			if s.id ~= game.JobId and playing < maxp then list[#list + 1] = s end
		end
		if #list == 0 then notify("没有可加入的服务器", 3) return nil end
		sortCandidates(list)
		local pick = list[1]
		if mode == "max" then
			for _, s in ipairs(list) do
				local pp, bp = tonumber(s.playing) or 0, tonumber(pick.playing) or 0
				if pp > bp or (pp == bp and (tonumber(s.ping) or 9999) < (tonumber(pick.ping) or 9999)) then pick = s end
			end
		end
		if dry then return pick end
		notify(string.format("跳转到%s：%d/%d 人 · ping %sms",
			mode == "min" and "最少人服" or "最多人服",
			tonumber(pick.playing) or 0, tonumber(pick.maxPlayers) or 20,
			tostring(math.floor(tonumber(pick.ping) or 0))), 3)
		task.wait(0.5)
		doTeleport(pick.id)
		return pick
	end
	startTracker()
	notify("正在查找最新服务器…", 3)
	local _, baseSet = fetchServers("Asc")
	if not next(baseSet) then notify("获取服务器列表失败", 3) return nil end
	noteServers(baseSet)
	local db = loadAge()
	local minFirst, maxFirst
	for id, s in pairs(baseSet) do
		local playing = tonumber(s.playing) or 0
		local maxp = tonumber(s.maxPlayers) or 20
		if id ~= game.JobId and playing < maxp then
			local rec = db[id]
			local f = type(rec) == "table" and (tonumber(rec.first) or 0) or 0
			if not minFirst or f < minFirst then minFirst = f end
			if not maxFirst or f > maxFirst then maxFirst = f end
		end
	end
	local settle = waitSec
	if settle == nil then settle = (maxFirst and minFirst and maxFirst > minFirst) and 0 or 18 end
	local set = baseSet
	local freshList = nil
	if settle > 0 then
		local deadline = os.clock() + settle
		while alive() and os.clock() < deadline do
			task.wait(2.5)
			local _, s2 = fetchServers("Asc")
			if next(s2) then
				local fresh = nil
				for id, s in pairs(s2) do
					if not baseSet[id] and id ~= game.JobId and db[id] == nil then
						local playing = tonumber(s.playing) or 0
						local maxp = tonumber(s.maxPlayers) or 20
						if playing < maxp then
							fresh = fresh or {}
							fresh[#fresh + 1] = s
						end
					end
				end
				set = s2
				noteServers(s2)
				if fresh then freshList = fresh break end
			end
		end
	end
	local cands
	if freshList and #freshList > 0 then
		sortCandidates(freshList)
		cands = freshList
	else
		local wrapped = {}
		for id, s in pairs(set) do
			local playing = tonumber(s.playing) or 0
			local maxp = tonumber(s.maxPlayers) or 20
			if id ~= game.JobId and playing < maxp then
				local rec = db[id]
				local first = type(rec) == "table" and (tonumber(rec.first) or 0) or 0
				wrapped[#wrapped + 1] = { s = s, first = first }
			end
		end
		if #wrapped == 0 then notify("没有可加入的服务器", 3) return nil end
		table.sort(wrapped, function(a, b)
			if a.first ~= b.first then return a.first > b.first end
			local pa, pb = tonumber(a.s.playing) or 0, tonumber(b.s.playing) or 0
			if pa ~= pb then return pa < pb end
			return (tonumber(a.s.ping) or 9999) < (tonumber(b.s.ping) or 9999)
		end)
		cands = {}
		for i, w in ipairs(wrapped) do cands[i] = w.s end
	end
	local pick = cands[1]
	if dry then return pick end
	notify(string.format("跳转到最新：%d/%d 人 · ping %sms",
		tonumber(pick.playing) or 0, tonumber(pick.maxPlayers) or 20,
		tostring(math.floor(tonumber(pick.ping) or 0))), 3)
	task.wait(0.5)
	doTeleport(pick.id)
	return pick
end

local gServer = tabSys:AddLeftGroupbox("服务器")
AVOID.serverStatusLbl = addWrapLabel(gServer, "当前服务器：-")
AVOID.hopServer = hopServer
gServer:AddButton({ Text = "跳到人数最少", Func = function() hopServer("min") end })
gServer:AddButton({ Text = "跳到人数最多", Func = function() hopServer("max") end })
gServer:AddButton({
	Text = "跳到最新服务器",
	Tooltip = "按首见时间选相对最新；无记录时短等新服出现",
	Func = function() hopServer("new") end,
})
gServer:AddInput("HopJobId", {
	Text = "指定服务器 JobId / 链接",
	Placeholder = "粘贴 JobId 或含 gameInstanceId= 的链接",
	Callback = function(v) AVOID.hopJobId = tostring(v or "") end,
})
gServer:AddButton({
	Text = "跳转到指定服务器",
	Tooltip = "跳转后自动重新加载本脚本（仅限钓鱼大师）",
	Func = function() hopServer("specified") end,
})
AVOID.startTracker = startTracker
end
__srv()
end

Obsidian:OnUnload(cleanupAll)
pcall(function() WU_BG.tab(Obsidian, Window) end)
-- ===================== 9. 实时状态面板刷新（0.4s 低频） =====================
local qTick, qActive = 0, false
local lblCache = setmetatable({}, { __mode = "k" })
local function setLbl(lbl, txt)
	if not lbl or lblCache[lbl] == txt then return end
	lblCache[lbl] = txt
	pcall(function() lbl:SetText(txt) end)
end
local dlgSince, camBadSince = nil, nil
local superAt, superFails, zombieSince = 0, 0, nil
task.spawn(function()
	while alive() do
		if ghostOn then pcall(applyGhost) end
		local okTick, errTick = pcall(function()
		qTick = qTick + 1
		local invCount = fishCount()
		if qTick % 5 == 1 then qActive = hasActiveQuest() end
		if qTick % 8 == 1 then
			local current = detectCurrentIsland and detectCurrentIsland() or nil
			state.currentIsland = current and current.name or "未识别"
			state.currentIslandId = current and current.id or nil
		end
		setLbl(islandStatusLbl, "岛屿：" .. tostring(state.currentIsland))
		if AVOID.serverStatusLbl then
			setLbl(AVOID.serverStatusLbl, string.format("当前服务器：%d 人 · JobId %s", #Players:GetPlayers(), tostring(game.JobId):sub(1, 8)))
		end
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
		-- 库存达标看总数，但必须至少有 1 条可卖的（锁定的卖不掉）
		local sellable = invCount
		if invCache then
			sellable = 0
			for _, fish in pairs(invCache) do
				if not fish.locked then sellable = sellable + 1 end
			end
		end
		local stockDue = sellCfg.enabled and invCount >= sellCfg.threshold and sellable > 0
		if not state.selling and not state.craftBusy and not state.busyJob and not quest.busy and sellable > 0 and os.clock() >= sellCfg.retryAt then
			local dueTimer = sellCfg.timerEnabled and os.time() >= sellCfg.nextAt
			if stockDue or dueTimer then
				if dueTimer then sellCfg.nextAt = os.time() + sellCfg.intervalMin * 60 end
				if not sellAllFish() then sellCfg.retryAt = os.clock() + 2 end
			end
		end
		if state.active and not state.busyJob and not state.selling and dialogueOpen() then
			dlgSince = dlgSince or os.clock()
			if os.clock() - dlgSince > 8 then dlgSince = nil; task.spawn(closeDialogue) end
		else
			dlgSince = nil
		end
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
			local txt = string.format("当前库存：%d 条（可卖 %d）\n库存达标：%s（≥ %d）\n定时卖出：%s",
				invCount, sellable, not sellCfg.enabled and "关" or (stockDue and "是" or "否"), sellCfg.threshold,
				sellCfg.timerEnabled and "开" or "关")
			if sellCfg.timerEnabled then
				local left = math.max(0, sellCfg.nextAt - os.time())
				txt = txt .. string.format(" · 剩余 %02d:%02d", math.floor(left / 60), left % 60)
			end
			if state.selling then txt = txt .. "\n正在卖出…" end
			if state.busyJob == "quest" then txt = txt .. "\n[任务作业中·卖鱼让位]" end
			setLbl(sellStatusLbl, txt)
		end
		if fishToggle.Value == true then
			if state.active then
				superFails = 0
				if state.loops == 0 and not state.starting then
					zombieSince = zombieSince or os.clock()
					if os.clock() - zombieSince > 3 then zombieSince = nil; state.active = false end
				else
					zombieSince = nil
				end
			else
				zombieSince = nil
				if not state.starting and state.loops == 0 and not state.pausedByQuest and not state.busyJob
					and not state.selling and not state.craftBusy and not quest.busy and not nav.active and isAliveChar()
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
notify("钓鱼大师已加载")
if CFG.autoQTE then startQteWorker() end
if state.skillEnabled then startSkillWorker() end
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
	AVOID = AVOID,
	spawnCar = spawnCar,
	enterCar = enterCar,
	exitCar = exitCar,
	cleanup = fullCleanup,
	autoLockFish = autoLockNewFish,
	lockAllFish = lockAllFish,
	craftRainbow = craftRainbow,
	hopServer = AVOID.hopServer,
	applyGhost = applyGhost,
	setGhost = setGhost,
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
env.__AUTO_FISH = env.__FISH_MASTER
env.__CAR_TRANS = { CFG = CAR_CFG, travelTo = travelTo, stopNav = stopNav, spawnCar = spawnCar, enterCar = enterCar, ISLANDS = ISLANDS }
return "AUTO_FISH_OPTIMIZED_READY"

