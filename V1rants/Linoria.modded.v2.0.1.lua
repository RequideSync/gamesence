--[[
===
Linoria [V2.0.1] [ Modded ] [Gamesence]
Made by iksuwu ( discord: 6j2r )
===
discord.gg/dcus
]]
local InputService  = game:GetService('UserInputService')
local TextService   = game:GetService('TextService')
local CoreGui       = game:GetService('CoreGui')
local Teams         = game:GetService('Teams')
local Players       = game:GetService('Players')
local RunService    = game:GetService('RunService')
local TweenService  = game:GetService('TweenService')
local Lighting      = game:GetService('Lighting')
local LocalPlayer   = Players.LocalPlayer
local Mouse         = LocalPlayer:GetMouse()

local ProtectGui = (syn and syn.protect_gui) or (function() end)

local ScreenGui                 = Instance.new('ScreenGui')
ScreenGui.ZIndexBehavior        = Enum.ZIndexBehavior.Global
ScreenGui.ResetOnSpawn          = false
ScreenGui.Parent                = CoreGui
ProtectGui(ScreenGui)

local Toggles = {}
local Options  = {}
getgenv().Toggles = Toggles
getgenv().Options  = Options

-- ============================================================
--  デフォルトカラーパレット
-- ============================================================
local DefaultColors = {
    FontColor       = Color3.fromRGB(220, 220, 220),
    MainColor       = Color3.fromRGB(38,  38,  38 ),
    BackgroundColor = Color3.fromRGB(25,  25,  25 ),
    SidebarColor    = Color3.fromRGB(15,  15,  15 ),
    AccentColor     = Color3.fromRGB(0,   120, 255),
    OutlineColor    = Color3.fromRGB(55,  55,  55 ),
    RiskColor       = Color3.fromRGB(255, 60,  60 ),
    TitlebarColor   = Color3.fromRGB(18,  18,  18 ),
    FooterColor     = Color3.fromRGB(18,  18,  18 ),
    WatermarkBg     = Color3.fromRGB(20,  20,  20 ),
    TabIconInactive = Color3.fromRGB(120, 120, 120),
    TabIconActive   = Color3.fromRGB(255, 255, 255),
}

local Library = {
    Registry        = {},
    RegistryMap     = {},
    HudRegistry     = {},
    OpenedFrames    = {},
    DependencyBoxes = {},
    Signals         = {},
    ScreenGui       = ScreenGui,
    Black           = Color3.new(0, 0, 0),
    Font            = Enum.Font.Code,
}

-- デフォルトカラーを Library に展開
for k, v in next, DefaultColors do
    Library[k] = v
end
Library.AccentColorDark = Color3.fromRGB(0, 80, 200)

-- Rainbow
local RainbowHue = 0
table.insert(Library.Signals, RunService.RenderStepped:Connect(function(dt)
    RainbowHue = (RainbowHue + dt / 4) % 1
    Library.CurrentRainbowColor = Color3.fromHSV(RainbowHue, 0.8, 1)
end))

-- ============================================================
--  Util 関数
-- ============================================================
local function GetPlayersString()
    local t = Players:GetPlayers()
    for i = 1, #t do t[i] = t[i].Name end
    table.sort(t, function(a, b) return a < b end)
    return t
end

local function GetTeamsString()
    local t = Teams:GetTeams()
    for i = 1, #t do t[i] = t[i].Name end
    table.sort(t, function(a, b) return a < b end)
    return t
end

function Library:SafeCallback(f, ...)
    if not f then return end
    if not Library.NotifyOnError then return f(...) end
    local ok, err = pcall(f, ...)
    if not ok then
        local _, i = err:find(':%d+: ')
        Library:Notify(i and err:sub(i + 1) or err, 3)
    end
end

function Library:AttemptSave()
    if Library.SaveManager then Library.SaveManager:Save() end
end

function Library:Create(Class, Props)
    local inst = type(Class) == 'string' and Instance.new(Class) or Class
    for k, v in next, Props do inst[k] = v end
    return inst
end

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1
    Library:Create('UIStroke', {
        Color        = Color3.new(0, 0, 0),
        Thickness    = 1,
        LineJoinMode = Enum.LineJoinMode.Miter,
        Parent       = Inst,
    })
end

function Library:CreateLabel(Props, IsHud)
    local inst = Library:Create('TextLabel', {
        BackgroundTransparency = 1,
        Font                   = Library.Font,
        TextColor3             = Library.FontColor,
        TextSize               = 15,
        TextStrokeTransparency = 0,
    })
    Library:ApplyTextStroke(inst)
    Library:AddToRegistry(inst, { TextColor3 = 'FontColor' }, IsHud)
    return Library:Create(inst, Props)
end

function Library:GetTextBounds(Text, Font, Size, Res)
    local b = TextService:GetTextSize(Text, Size, Font, Res or Vector2.new(1920, 1080))
    return b.X, b.Y
end

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color)
    return Color3.fromHSV(H, S, V / 1.5)
end

function Library:MapValue(v, minA, maxA, minB, maxB)
    return (1 - ((v - minA) / (maxA - minA))) * minB + ((v - minA) / (maxA - minA)) * maxB
end

function Library:AddToRegistry(Inst, Props, IsHud)
    local Data = { Instance = Inst, Properties = Props, Idx = #Library.Registry + 1 }
    table.insert(Library.Registry, Data)
    Library.RegistryMap[Inst] = Data
    if IsHud then table.insert(Library.HudRegistry, Data) end
end

function Library:RemoveFromRegistry(Inst)
    local Data = Library.RegistryMap[Inst]
    if not Data then return end
    for i = #Library.Registry, 1, -1 do
        if Library.Registry[i] == Data then table.remove(Library.Registry, i) end
    end
    for i = #Library.HudRegistry, 1, -1 do
        if Library.HudRegistry[i] == Data then table.remove(Library.HudRegistry, i) end
    end
    Library.RegistryMap[Inst] = nil
end

function Library:UpdateColorsUsingRegistry()
    for _, Obj in next, Library.Registry do
        for Prop, ColorIdx in next, Obj.Properties do
            if type(ColorIdx) == 'string' and Library[ColorIdx] then
                Obj.Instance[Prop] = Library[ColorIdx]
            elseif type(ColorIdx) == 'function' then
                Obj.Instance[Prop] = ColorIdx()
            end
        end
    end
end

function Library:GiveSignal(Signal)
    table.insert(Library.Signals, Signal)
end

function Library:Unload()
    for i = #Library.Signals, 1, -1 do
        table.remove(Library.Signals, i):Disconnect()
    end
    if Library.OnUnload then Library.OnUnload() end
    ScreenGui:Destroy()
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Inst)
    if Library.RegistryMap[Inst] then Library:RemoveFromRegistry(Inst) end
end))

function Library:MouseIsOverOpenedFrame()
    for Frame in next, Library.OpenedFrames do
        local p, s = Frame.AbsolutePosition, Frame.AbsoluteSize
        if  Mouse.X >= p.X and Mouse.X <= p.X + s.X
        and Mouse.Y >= p.Y and Mouse.Y <= p.Y + s.Y then
            return true
        end
    end
end

function Library:IsMouseOverFrame(Frame)
    local p, s = Frame.AbsolutePosition, Frame.AbsoluteSize
    return Mouse.X >= p.X and Mouse.X <= p.X + s.X
       and Mouse.Y >= p.Y and Mouse.Y <= p.Y + s.Y
end

function Library:UpdateDependencyBoxes()
    for _, d in next, Library.DependencyBoxes do d:Update() end
end

function Library:OnHighlight(HoverInst, Inst, Props, Default)
    HoverInst.MouseEnter:Connect(function()
        local Reg = Library.RegistryMap[Inst]
        for P, C in next, Props do
            Inst[P] = Library[C] or C
            if Reg and Reg.Properties[P] then Reg.Properties[P] = C end
        end
    end)
    HoverInst.MouseLeave:Connect(function()
        local Reg = Library.RegistryMap[Inst]
        for P, C in next, Default do
            Inst[P] = Library[C] or C
            if Reg and Reg.Properties[P] then Reg.Properties[P] = C end
        end
    end)
end

function Library:AddToolTip(InfoStr, HoverInst)
    local X, Y = Library:GetTextBounds(InfoStr, Library.Font, 13)
    local Tip = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3     = Library.OutlineColor,
        Size             = UDim2.fromOffset(X + 6, Y + 4),
        ZIndex           = 100,
        Visible          = false,
        Parent           = Library.ScreenGui,
    })
    Library:CreateLabel({
        Position       = UDim2.fromOffset(3, 1),
        Size           = UDim2.fromOffset(X, Y),
        TextSize       = 13,
        Text           = InfoStr,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex         = 101,
        Parent         = Tip,
    })
    Library:AddToRegistry(Tip, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })

    local hovering = false
    HoverInst.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then return end
        hovering = true
        Tip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        Tip.Visible  = true
        while hovering do
            RunService.Heartbeat:Wait()
            Tip.Position = UDim2.fromOffset(Mouse.X + 15, Mouse.Y + 12)
        end
    end)
    HoverInst.MouseLeave:Connect(function()
        hovering = false
        Tip.Visible = false
    end)
end

-- ============================================================
--  Acrylic (DepthOfField による簡易実装)
-- ============================================================
local AcrylicEnabled = false
local AcrylicDOF     = nil

local function EnableAcrylic(power)
    if AcrylicEnabled then return end
    AcrylicEnabled = true
    power = math.clamp(power or 10, 1, 100) / 100
    AcrylicDOF                = Instance.new('DepthOfFieldEffect')
    AcrylicDOF.FarIntensity   = 0
    AcrylicDOF.NearIntensity  = power
    AcrylicDOF.InFocusRadius  = 0.01
    AcrylicDOF.FocusDistance  = 0
    AcrylicDOF.Parent         = Lighting
end

local function DisableAcrylic()
    if not AcrylicEnabled then return end
    AcrylicEnabled = false
    if AcrylicDOF then AcrylicDOF:Destroy(); AcrylicDOF = nil end
end

-- ============================================================
--  BaseAddons (ColorPicker / KeyPicker)
-- ============================================================
local BaseAddons = {}
do
    local Funcs = {}

    -- ----------------------------------------------------------
    --  ColorPicker
    -- ----------------------------------------------------------
    function Funcs:AddColorPicker(Idx, Info)
        local ToggleLabel = self.TextLabel
        assert(Info.Default, 'AddColorPicker: Missing default value.')

        local CP = {
            Value        = Info.Default,
            Transparency = Info.Transparency or 0,
            Type         = 'ColorPicker',
            Title        = type(Info.Title) == 'string' and Info.Title or 'Color picker',
            Callback     = Info.Callback or function() end,
        }

        function CP:SetHSVFromRGB(Color)
            CP.Hue, CP.Sat, CP.Vib = Color3.toHSV(Color)
        end
        CP:SetHSVFromRGB(CP.Value)

        -- ============================================================
        --  スウォッチ（色見本）の配置
        --
        --  ToggleLabel には UIListLayout(Right) があるため、その中に入れると
        --  右端に詰められて見えにくくなる。
        --  → ToggleLabel の親（ToggleInner 相当）に AnchorPoint で右揃えして置く。
        --    ToggleLabel の Size.X を少し縮めてスウォッチ分のスペースを確保する。
        -- ============================================================
        local SWATCH_W = 28
        local SWATCH_H = 14
        local SWATCH_PAD = 4   -- ToggleLabel 右端からの余白

        -- ToggleLabel の幅を縮めてスウォッチ用スペースを開ける
        ToggleLabel.Size = UDim2.new(
            ToggleLabel.Size.X.Scale,
            ToggleLabel.Size.X.Offset - SWATCH_W - SWATCH_PAD * 2,
            ToggleLabel.Size.Y.Scale,
            ToggleLabel.Size.Y.Offset
        )

        -- スウォッチは ToggleLabel の親に右揃えで配置
        local SwatchParent = ToggleLabel.Parent  -- ToggleInner
        local DisplayFrame = Library:Create('Frame', {
            BackgroundColor3 = CP.Value,
            BorderColor3     = Library:GetDarkerColor(CP.Value),
            BorderMode       = Enum.BorderMode.Inset,
            AnchorPoint      = Vector2.new(1, 0.5),
            Position         = UDim2.new(1, -SWATCH_PAD, 0.5, 0),
            Size             = UDim2.fromOffset(SWATCH_W, SWATCH_H),
            ZIndex           = 8,
            Parent           = SwatchParent,
        })

        -- 透明度チェッカー柄
        Library:Create('ImageLabel', {
            BackgroundTransparency = 1,
            BorderSizePixel        = 0,
            Size                   = UDim2.new(1, 0, 1, 0),
            ZIndex                 = 7,
            Image                  = 'http://www.roblox.com/asset/?id=12977615774',
            Visible                = not not Info.Transparency,
            Parent                 = DisplayFrame,
        })

        -- ============================================================
        --  PickerOuter レイアウト（ピクセル単位で全要素が見えるよう設計）
        --
        --  内部構成（Y座標）:
        --    0  〜  2  : アクセントライン
        --    4  〜 18  : タイトルラベル（14px）
        --   22  〜222  : SatVib マップ（200x200）
        --   22  〜222  : Hue バー（右隣、200px高）
        --  226  〜248  : Hex / RGB 入力ボックス（22px）
        --  [252〜268  : 透明度スライダー（オプション、16px）]
        --
        --  横幅:
        --    左4px + SatVib200px + 間4px + Hue16px + 右4px = 228px
        -- ============================================================

        local PICKER_W          = 236   -- 全体幅
        local SATVIB_X          = 4     -- SatVib の左端X
        local SATVIB_W          = 196   -- SatVib 幅
        local SATVIB_H          = 190   -- SatVib 高さ
        local SATVIB_Y          = 22    -- SatVib の上端Y
        local HUE_X             = SATVIB_X + SATVIB_W + 4   -- Hue の左端X
        local HUE_W             = 16    -- Hue バー幅
        local HUE_Y             = SATVIB_Y                  -- Hue の上端Y（SatVib と揃える）
        local HUE_H             = SATVIB_H                  -- Hue 高さ（SatVib と同じ）
        local INPUT_Y           = SATVIB_Y + SATVIB_H + 6   -- 入力ボックスのY
        local INPUT_H           = 20    -- 入力ボックス高さ
        local TRANS_Y           = INPUT_Y + INPUT_H + 4     -- 透明度スライダーのY
        local TRANS_H           = 14    -- 透明度スライダー高さ
        local PICKER_H_BASE     = INPUT_Y + INPUT_H + 6     -- 透明度なしの高さ
        local PICKER_H_TRANS    = TRANS_Y + TRANS_H + 6     -- 透明度ありの高さ

        local pickerH = Info.Transparency and PICKER_H_TRANS or PICKER_H_BASE

        -- PickerOuter: ScreenGui 直下に配置し RenderStepped で位置追跡
        local PickerOuter = Library:Create('Frame', {
            Name             = 'Color',
            BackgroundColor3 = Color3.new(0, 0, 0),  -- 外枠は黒
            BorderSizePixel  = 0,
            Size             = UDim2.fromOffset(PICKER_W + 2, pickerH + 2),
            Visible          = false,
            ZIndex           = 150,
            Parent           = ScreenGui,
        })

        -- 位置追跡ロジック
        local function UpdatePickerPosition()
            local absPos  = DisplayFrame.AbsolutePosition
            local absSize = DisplayFrame.AbsoluteSize
            -- 画面下にはみ出す場合は上方向に表示
            local spaceBelow = workspace.CurrentCamera.ViewportSize.Y - (absPos.Y + absSize.Y)
            local py
            if spaceBelow >= pickerH + 6 then
                py = absPos.Y + absSize.Y + 4
            else
                py = absPos.Y - pickerH - 4
            end
            -- 右にはみ出す場合は左寄せ
            local px = absPos.X
            if px + PICKER_W + 2 > workspace.CurrentCamera.ViewportSize.X then
                px = workspace.CurrentCamera.ViewportSize.X - PICKER_W - 6
            end
            PickerOuter.Position = UDim2.fromOffset(px, py)
        end

        DisplayFrame:GetPropertyChangedSignal('AbsolutePosition'):Connect(UpdatePickerPosition)
        DisplayFrame:GetPropertyChangedSignal('AbsoluteSize'):Connect(UpdatePickerPosition)

        local trackConnection = nil
        local function StartTracking()
            if trackConnection then return end
            trackConnection = RunService.RenderStepped:Connect(UpdatePickerPosition)
        end
        local function StopTracking()
            if trackConnection then
                trackConnection:Disconnect()
                trackConnection = nil
            end
        end

        -- PickerInner: 背景
        local PickerInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(1, 1),
            Size             = UDim2.fromOffset(PICKER_W, pickerH),
            ZIndex           = 151,
            Parent           = PickerOuter,
        })

        -- アクセントライン（上端）
        local PickerHighlight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel  = 0,
            Size             = UDim2.new(1, 0, 0, 2),
            ZIndex           = 152,
            Visible          = not RemoveHgLine,
            Parent           = PickerInner,
        })

        -- タイトルラベル
        Library:CreateLabel({
            Position       = UDim2.fromOffset(6, 4),
            Size           = UDim2.new(1, -8, 0, 16),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextSize       = 13,
            Text           = CP.Title,
            ZIndex         = 152,
            Parent         = PickerInner,
        })

        -- ---- Saturation / Value マップ ----
        local SatVibOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(SATVIB_X, SATVIB_Y),
            Size             = UDim2.fromOffset(SATVIB_W + 2, SATVIB_H + 2),
            ZIndex           = 152,
            Parent           = PickerInner,
        })
        local SatVibInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(1, 1),
            Size             = UDim2.fromOffset(SATVIB_W, SATVIB_H),
            ZIndex           = 153,
            Parent           = SatVibOuter,
        })
        local SatVibMap = Library:Create('ImageLabel', {
            BackgroundColor3 = Color3.new(1, 0, 0),
            BorderSizePixel  = 0,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 153,
            Image            = 'rbxassetid://4155801252',
            Parent           = SatVibInner,
        })

        -- カーソル（SatVib）
        local SVCursorOuter = Library:Create('Frame', {
            AnchorPoint      = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.fromOffset(8, 8),
            ZIndex           = 155,
            Parent           = SatVibMap,
        })
        Library:Create('UICorner', {
            CornerRadius = UDim.new(1, 0),
            Parent       = SVCursorOuter,
        })
        Library:Create('Frame', {
            AnchorPoint      = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel  = 0,
            Position         = UDim2.fromScale(0.5, 0.5),
            Size             = UDim2.fromOffset(4, 4),
            ZIndex           = 156,
            Parent           = SVCursorOuter,
        })

        -- ---- Hue セレクター ----
        local HueOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(HUE_X, HUE_Y),
            Size             = UDim2.fromOffset(HUE_W + 2, HUE_H + 2),
            ZIndex           = 152,
            Parent           = PickerInner,
        })
        local HueInner = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(1, 1),
            Size             = UDim2.fromOffset(HUE_W, HUE_H),
            ZIndex           = 153,
            Parent           = HueOuter,
        })

        -- Hue グラデーション
        local SeqTable = {}
        for h = 0, 1, 0.1 do
            table.insert(SeqTable, ColorSequenceKeypoint.new(h, Color3.fromHSV(h, 1, 1)))
        end
        Library:Create('UIGradient', {
            Color    = ColorSequence.new(SeqTable),
            Rotation = 90,
            Parent   = HueInner,
        })

        -- Hue カーソル（横ライン）
        local HueCursor = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            AnchorPoint      = Vector2.new(0, 0.5),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(1, 0, 0, 2),
            ZIndex           = 155,
            Parent           = HueInner,
        })

        -- ---- 入力ボックスエリア ----
        -- Hex ボックス（左半分）
        local HexBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(SATVIB_X, INPUT_Y),
            Size             = UDim2.fromOffset(math.floor((HUE_X + HUE_W + 2 - SATVIB_X) / 2) - 2, INPUT_H),
            ZIndex           = 152,
            Parent           = PickerInner,
        })
        local HexBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(1, 1),
            Size             = UDim2.new(1, -2, 1, -2),
            ZIndex           = 153,
            Parent           = HexBoxOuter,
        })
        local HexBox = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            Position               = UDim2.fromOffset(4, 0),
            Size                   = UDim2.new(1, -6, 1, 0),
            Font                   = Library.Font,
            PlaceholderColor3      = Color3.fromRGB(120, 120, 120),
            PlaceholderText        = '#RRGGBB',
            Text                   = '#FFFFFF',
            TextColor3             = Library.FontColor,
            TextSize               = 12,
            TextStrokeTransparency = 0,
            TextXAlignment         = Enum.TextXAlignment.Left,
            ZIndex                 = 154,
            Parent                 = HexBoxInner,
        })
        Library:ApplyTextStroke(HexBox)

        -- RGB ボックス（右半分）
        local hexW    = math.floor((HUE_X + HUE_W + 2 - SATVIB_X) / 2) - 2
        local rgbX    = SATVIB_X + hexW + 4
        local rgbW    = (HUE_X + HUE_W + 2 - SATVIB_X) - hexW - 4

        local RgbBoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(rgbX, INPUT_Y),
            Size             = UDim2.fromOffset(rgbW, INPUT_H),
            ZIndex           = 152,
            Parent           = PickerInner,
        })
        local RgbBoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(1, 1),
            Size             = UDim2.new(1, -2, 1, -2),
            ZIndex           = 153,
            Parent           = RgbBoxOuter,
        })
        local RgbBox = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            Position               = UDim2.fromOffset(4, 0),
            Size                   = UDim2.new(1, -6, 1, 0),
            Font                   = Library.Font,
            PlaceholderColor3      = Color3.fromRGB(120, 120, 120),
            PlaceholderText        = 'R, G, B',
            Text                   = '255, 255, 255',
            TextColor3             = Library.FontColor,
            TextSize               = 12,
            TextStrokeTransparency = 0,
            TextXAlignment         = Enum.TextXAlignment.Left,
            ZIndex                 = 154,
            Parent                 = RgbBoxInner,
        })
        Library:ApplyTextStroke(RgbBox)

        -- ---- 透明度スライダー（オプション） ----
        local TransOuter, TransInner, TransCursor
        if Info.Transparency then
            TransOuter = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderSizePixel  = 0,
                Position         = UDim2.fromOffset(SATVIB_X, TRANS_Y),
                Size             = UDim2.fromOffset(HUE_X + HUE_W + 2 - SATVIB_X, TRANS_H),
                ZIndex           = 152,
                Parent           = PickerInner,
            })
            TransInner = Library:Create('Frame', {
                BackgroundColor3 = CP.Value,
                BorderSizePixel  = 0,
                Position         = UDim2.fromOffset(1, 1),
                Size             = UDim2.new(1, -2, 1, -2),
                ZIndex           = 153,
                Parent           = TransOuter,
            })
            Library:AddToRegistry(TransInner, { BorderColor3 = 'OutlineColor' })
            Library:Create('ImageLabel', {
                BackgroundTransparency = 1,
                Size                   = UDim2.new(1, 0, 1, 0),
                Image                  = 'http://www.roblox.com/asset/?id=12978095818',
                ZIndex                 = 154,
                Parent                 = TransInner,
            })
            TransCursor = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(1, 1, 1),
                AnchorPoint      = Vector2.new(0.5, 0),
                BorderColor3     = Color3.new(0, 0, 0),
                Size             = UDim2.new(0, 2, 1, 0),
                ZIndex           = 155,
                Parent           = TransInner,
            })
        end

        -- Registry 登録
        Library:AddToRegistry(PickerInner,    { BackgroundColor3 = 'BackgroundColor' })
        Library:AddToRegistry(PickerHighlight, { BackgroundColor3 = 'AccentColor' })
        Library:AddToRegistry(SatVibInner,    { BackgroundColor3 = 'BackgroundColor' })
        Library:AddToRegistry(HexBoxInner,    { BackgroundColor3 = 'MainColor' })
        Library:AddToRegistry(RgbBoxInner,    { BackgroundColor3 = 'MainColor' })
        Library:AddToRegistry(RgbBox,  { TextColor3 = 'FontColor' })
        Library:AddToRegistry(HexBox,  { TextColor3 = 'FontColor' })

        -- Hex / RGB 入力確定時
        HexBox.FocusLost:Connect(function(enter)
            if enter then
                local ok, res = pcall(Color3.fromHex, HexBox.Text)
                if ok and typeof(res) == 'Color3' then
                    CP.Hue, CP.Sat, CP.Vib = Color3.toHSV(res)
                end
            end
            CP:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match('(%d+),%s*(%d+),%s*(%d+)')
                if r then
                    CP.Hue, CP.Sat, CP.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end
            CP:Display()
        end)

        -- 表示更新
        function CP:Display()
            CP.Value = Color3.fromHSV(CP.Hue, CP.Sat, CP.Vib)

            -- SatVib マップの背景色を現在の Hue に合わせる
            SatVibMap.BackgroundColor3 = Color3.fromHSV(CP.Hue, 1, 1)

            -- スウォッチ更新
            Library:Create(DisplayFrame, {
                BackgroundColor3       = CP.Value,
                BackgroundTransparency = CP.Transparency,
                BorderColor3           = Library:GetDarkerColor(CP.Value),
            })

            -- 透明度スライダー更新
            if TransInner then
                TransInner.BackgroundColor3 = CP.Value
                TransCursor.Position        = UDim2.fromScale(1 - CP.Transparency, 0)
            end

            -- SatVib カーソル（AnchorPoint 0.5,0.5 なので Scale でそのまま指定）
            SVCursorOuter.Position = UDim2.fromScale(CP.Sat, 1 - CP.Vib)

            -- Hue カーソル
            HueCursor.Position = UDim2.fromScale(0, CP.Hue)

            -- テキストボックス更新
            HexBox.Text = '#' .. CP.Value:ToHex()
            RgbBox.Text = table.concat({
                math.floor(CP.Value.R * 255),
                math.floor(CP.Value.G * 255),
                math.floor(CP.Value.B * 255),
            }, ', ')

            Library:SafeCallback(CP.Callback, CP.Value)
            Library:SafeCallback(CP.Changed,  CP.Value)
        end

        function CP:OnChanged(Func)
            CP.Changed = Func
            Func(CP.Value)
        end

        function CP:Show()
            -- 他のカラーピッカーを閉じる
            for F in next, Library.OpenedFrames do
                if F.Name == 'Color' then
                    F.Visible = false
                    Library.OpenedFrames[F] = nil
                end
            end
            UpdatePickerPosition()
            PickerOuter.Visible = true
            Library.OpenedFrames[PickerOuter] = true
            StartTracking()
        end

        function CP:Hide()
            PickerOuter.Visible = false
            Library.OpenedFrames[PickerOuter] = nil
            StopTracking()
        end

        function CP:SetValue(HSV, Trans)
            CP.Transparency = Trans or 0
            CP:SetHSVFromRGB(Color3.fromHSV(HSV[1], HSV[2], HSV[3]))
            CP:Display()
        end

        function CP:SetValueRGB(Color, Trans)
            CP.Transparency = Trans or 0
            CP:SetHSVFromRGB(Color)
            CP:Display()
        end

        -- Sat/Vib マップ操作
        SatVibMap.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    local minX = SatVibMap.AbsolutePosition.X
                    local maxX = minX + SatVibMap.AbsoluteSize.X
                    local minY = SatVibMap.AbsolutePosition.Y
                    local maxY = minY + SatVibMap.AbsoluteSize.Y
                    CP.Sat = (math.clamp(Mouse.X, minX, maxX) - minX) / (maxX - minX)
                    CP.Vib = 1 - ((math.clamp(Mouse.Y, minY, maxY) - minY) / (maxY - minY))
                    CP:Display()
                    RunService.RenderStepped:Wait()
                end
                Library:AttemptSave()
            end
        end)

        -- Hue セレクター操作
        HueInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    local minY = HueInner.AbsolutePosition.Y
                    local maxY = minY + HueInner.AbsoluteSize.Y
                    CP.Hue = (math.clamp(Mouse.Y, minY, maxY) - minY) / (maxY - minY)
                    CP:Display()
                    RunService.RenderStepped:Wait()
                end
                Library:AttemptSave()
            end
        end)

        -- 透明度スライダー操作
        if TransInner then
            TransInner.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                        local minX = TransInner.AbsolutePosition.X
                        local maxX = minX + TransInner.AbsoluteSize.X
                        CP.Transparency = 1 - ((math.clamp(Mouse.X, minX, maxX) - minX) / (maxX - minX))
                        CP:Display()
                        RunService.RenderStepped:Wait()
                    end
                    Library:AttemptSave()
                end
            end)
        end

        -- スウォッチクリックで開閉
        DisplayFrame.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1
            and not Library:MouseIsOverOpenedFrame() then
                if PickerOuter.Visible then CP:Hide() else CP:Show() end
            end
        end)

        -- PickerOuter の外クリックで閉じる
        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if not PickerOuter.Visible then return end
                if Library:IsMouseOverFrame(PickerOuter) then return end
                if Library:IsMouseOverFrame(DisplayFrame) then return end
                CP:Hide()
            end
        end))

        CP:Display()
        CP.DisplayFrame = DisplayFrame
        Options[Idx] = CP

        return self
    end

    -- ----------------------------------------------------------
    --  KeyPicker
    -- ----------------------------------------------------------
    function Funcs:AddKeyPicker(Idx, Info)
        local ParentObj   = self
        local ToggleLabel = self.TextLabel
        assert(Info.Default, 'AddKeyPicker: Missing default value.')

        local KP = {
            Value           = Info.Default,
            Toggled         = false,
            Mode            = Info.Mode or 'Toggle',
            Type            = 'KeyPicker',
            Callback        = Info.Callback or function() end,
            ChangedCallback = Info.ChangedCallback or function() end,
            SyncToggleState = Info.SyncToggleState or false,
        }
        if KP.SyncToggleState then
            Info.Modes = { 'Toggle' }
            Info.Mode  = 'Toggle'
        end

        local PickOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(0, 28, 0, 15),
            ZIndex           = 6,
            Parent           = ToggleLabel,
        })
        local PickInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 7,
            Parent           = PickOuter,
        })
        Library:AddToRegistry(PickInner, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })

        local DisplayLabel = Library:CreateLabel({
            Size        = UDim2.new(1, 0, 1, 0),
            TextSize    = 12,
            Text        = Info.Default,
            TextWrapped = true,
            ZIndex      = 8,
            Parent      = PickInner,
        })

        local ModeOuter = Library:Create('Frame', {
            BorderColor3 = Color3.new(0, 0, 0),
            Position     = UDim2.fromOffset(
                ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4,
                ToggleLabel.AbsolutePosition.Y + 1
            ),
            Size         = UDim2.new(0, 60, 0, 47),
            Visible      = false,
            ZIndex       = 14,
            Parent       = ScreenGui,
        })
        ToggleLabel:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
            ModeOuter.Position = UDim2.fromOffset(
                ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4,
                ToggleLabel.AbsolutePosition.Y + 1
            )
        end)

        local ModeInner = Library:Create('Frame', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 15,
            Parent           = ModeOuter,
        })
        Library:AddToRegistry(ModeInner, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })
        Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder     = Enum.SortOrder.LayoutOrder,
            Parent        = ModeInner,
        })

        local ContainerLabel = Library:CreateLabel({
            TextXAlignment = Enum.TextXAlignment.Left,
            Size           = UDim2.new(1, 0, 0, 18),
            TextSize       = 13,
            Visible        = false,
            ZIndex         = 110,
            Parent         = Library.KeybindContainer,
        }, true)

        local Modes      = Info.Modes or { 'Always', 'Toggle', 'Hold' }
        local ModeButtons = {}

        for _, Mode in next, Modes do
            local MB  = {}
            local Lbl = Library:CreateLabel({
                Active   = false,
                Size     = UDim2.new(1, 0, 0, 15),
                TextSize = 13,
                Text     = Mode,
                ZIndex   = 16,
                Parent   = ModeInner,
            })
            function MB:Select()
                for _, B in next, ModeButtons do B:Deselect() end
                KP.Mode = Mode
                Lbl.TextColor3 = Library.AccentColor
                Library.RegistryMap[Lbl].Properties.TextColor3 = 'AccentColor'
                ModeOuter.Visible = false
            end
            function MB:Deselect()
                KP.Mode = nil
                Lbl.TextColor3 = Library.FontColor
                Library.RegistryMap[Lbl].Properties.TextColor3 = 'FontColor'
            end
            Lbl.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    MB:Select()
                    Library:AttemptSave()
                end
            end)
            if Mode == KP.Mode then MB:Select() end
            ModeButtons[Mode] = MB
        end

        function KP:Update()
            if Info.NoUI then return end
            local State = KP:GetState()
            ContainerLabel.Text    = string.format('[%s] %s (%s)', KP.Value, Info.Text, KP.Mode)
            ContainerLabel.Visible = true
            ContainerLabel.TextColor3 = State and Library.AccentColor or Library.FontColor
            Library.RegistryMap[ContainerLabel].Properties.TextColor3 = State and 'AccentColor' or 'FontColor'
            local YSize, XSize = 0, 0
            for _, Lbl in next, Library.KeybindContainer:GetChildren() do
                if Lbl:IsA('TextLabel') and Lbl.Visible then
                    YSize = YSize + 18
                    if Lbl.TextBounds.X > XSize then XSize = Lbl.TextBounds.X end
                end
            end
            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10, 210), 0, YSize + 23)
        end

        function KP:GetState()
            if KP.Mode == 'Always' then return true end
            if KP.Mode == 'Hold' then
                if KP.Value == 'None' then return false end
                local K = KP.Value
                if K == 'MB1' or K == 'MB2' then
                    return K == 'MB1' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
                        or K == 'MB2' and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
                end
                return InputService:IsKeyDown(Enum.KeyCode[KP.Value])
            end
            return KP.Toggled
        end

        function KP:SetValue(Data)
            DisplayLabel.Text = Data[1]
            KP.Value = Data[1]
            ModeButtons[Data[2]]:Select()
            KP:Update()
        end
        function KP:OnClick(CB)   KP.Clicked  = CB end
        function KP:OnChanged(CB) KP.Changed  = CB; CB(KP.Value) end

        if ParentObj.Addons then table.insert(ParentObj.Addons, KP) end

        function KP:DoClick()
            if ParentObj.Type == 'Toggle' and KP.SyncToggleState then
                ParentObj:SetValue(not ParentObj.Value)
            end
            Library:SafeCallback(KP.Callback, KP.Toggled)
            Library:SafeCallback(KP.Clicked,  KP.Toggled)
        end

        local Picking = false
        PickOuter.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1
            and not Library:MouseIsOverOpenedFrame() then
                Picking = true
                DisplayLabel.Text = ''
                local Break, Text = false, ''
                task.spawn(function()
                    while not Break do
                        if Text == '...' then Text = '' end
                        Text = Text .. '.'
                        DisplayLabel.Text = Text
                        wait(0.4)
                    end
                end)
                wait(0.2)
                local Ev
                Ev = InputService.InputBegan:Connect(function(In)
                    local Key
                    if     In.UserInputType == Enum.UserInputType.Keyboard       then Key = In.KeyCode.Name
                    elseif In.UserInputType == Enum.UserInputType.MouseButton1   then Key = 'MB1'
                    elseif In.UserInputType == Enum.UserInputType.MouseButton2   then Key = 'MB2'
                    end
                    Break = true; Picking = false
                    DisplayLabel.Text = Key; KP.Value = Key
                    Library:SafeCallback(KP.ChangedCallback, In.KeyCode or In.UserInputType)
                    Library:SafeCallback(KP.Changed,         In.KeyCode or In.UserInputType)
                    Library:AttemptSave()
                    Ev:Disconnect()
                end)
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2
            and not Library:MouseIsOverOpenedFrame() then
                ModeOuter.Visible = true
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if not Picking then
                if KP.Mode == 'Toggle' then
                    local K = KP.Value
                    if K == 'MB1' or K == 'MB2' then
                        if  (K == 'MB1' and Input.UserInputType == Enum.UserInputType.MouseButton1)
                        or  (K == 'MB2' and Input.UserInputType == Enum.UserInputType.MouseButton2) then
                            KP.Toggled = not KP.Toggled; KP:DoClick()
                        end
                    elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == K then
                            KP.Toggled = not KP.Toggled; KP:DoClick()
                        end
                    end
                end
                KP:Update()
            end
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                local p, s = ModeOuter.AbsolutePosition, ModeOuter.AbsoluteSize
                if  Mouse.X < p.X or Mouse.X > p.X + s.X
                or  Mouse.Y < (p.Y - 20 - 1) or Mouse.Y > p.Y + s.Y then
                    ModeOuter.Visible = false
                end
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function()
            if not Picking then KP:Update() end
        end))

        KP:Update()
        Options[Idx] = KP

        return self
    end

    BaseAddons.__index    = Funcs
    BaseAddons.__namecall = function(T, K, ...) return Funcs[K](...) end
end

-- ============================================================
--  BaseGroupbox (全 UI コンポーネント)
-- ============================================================
local BaseGroupbox = {}
do
    local Funcs = {}

    function Funcs:AddBlank(Size)
        Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size                   = UDim2.new(1, 0, 0, Size),
            ZIndex                 = 1,
            Parent                 = self.Container,
        })
    end

    function Funcs:AddLabel(Text, DoesWrap)
        local Label = {}
        local GB    = self
        local cW    = GB.ContainerWidth or 240
        local h     = 15
        if DoesWrap then
            local _, th = Library:GetTextBounds(Text, Library.Font, 14, Vector2.new(cW - 8, math.huge))
            h = math.max(th, 16)
        end
        local Lbl = Library:CreateLabel({
            Size           = UDim2.new(1, -4, 0, h),
            TextSize       = 14,
            Text           = Text,
            TextWrapped    = DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex         = 5,
            Parent         = GB.Container,
        })
        if not DoesWrap then
            Library:Create('UIListLayout', {
                Padding             = UDim.new(0, 4),
                FillDirection       = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                SortOrder           = Enum.SortOrder.LayoutOrder,
                Parent              = Lbl,
            })
        end
        Label.TextLabel = Lbl
        Label.Container = GB.Container
        function Label:SetText(T)
            Lbl.Text = T
            if DoesWrap then
                local _, th = Library:GetTextBounds(T, Library.Font, 14, Vector2.new(cW - 8, math.huge))
                Lbl.Size = UDim2.new(1, -4, 0, math.max(th, 16))
            end
            GB:Resize()
        end
        function Label:Hide(v)
            Lbl.Visible = not v
            GB:Resize()
        end
        if not DoesWrap then setmetatable(Label, BaseAddons) end
        GB:AddBlank(4)
        GB:Resize()
        return Label
    end

    function Funcs:AddButton(...)
        local Button = {}
        local function ProcessParams(Obj, ...)
            local P = select(1, ...)
            if type(P) == 'table' then
                Obj.Text        = P.Text
                Obj.Func        = P.Func
                Obj.DoubleClick = P.DoubleClick
                Obj.Tooltip     = P.Tooltip
            else
                Obj.Text = select(1, ...)
                Obj.Func = select(2, ...)
            end
            assert(type(Obj.Func) == 'function', 'AddButton: Func callback is missing.')
        end
        ProcessParams(Button, ...)

        local GB = self

        local function MakeButton(B)
            local Outer = Library:Create('Frame', {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3     = Color3.new(0, 0, 0),
                Size             = UDim2.new(1, -4, 0, 20),
                ZIndex           = 5,
            })
            local Inner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3     = Library.OutlineColor,
                BorderMode       = Enum.BorderMode.Inset,
                Size             = UDim2.new(1, 0, 1, 0),
                ZIndex           = 6,
                Parent           = Outer,
            })
            local Lbl = Library:CreateLabel({
                Size     = UDim2.new(1, 0, 1, 0),
                TextSize = 14,
                Text     = B.Text,
                ZIndex   = 6,
                Parent   = Inner,
            })
            Library:Create('UIGradient', {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
                }),
                Rotation = 90,
                Parent   = Inner,
            })
            Library:AddToRegistry(Outer, { BorderColor3 = 'Black' })
            Library:AddToRegistry(Inner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
            Library:OnHighlight(Outer, Outer, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
            return Outer, Inner, Lbl
        end

        local function InitEvents(B)
            local function WaitForEvent(event, timeout, validator)
                local bind = Instance.new('BindableEvent')
                local conn = event:Once(function(...)
                    bind:Fire(type(validator) == 'function' and validator(...) or false)
                end)
                task.delay(timeout, function() conn:disconnect(); bind:Fire(false) end)
                return bind.Event:Wait()
            end
            local function ValidClick(Input)
                return not Library:MouseIsOverOpenedFrame()
                    and Input.UserInputType == Enum.UserInputType.MouseButton1
            end
            B.Outer.InputBegan:Connect(function(Input)
                if not ValidClick(Input) or B.Locked then return end
                if B.DoubleClick then
                    Library:RemoveFromRegistry(B.Label)
                    Library:AddToRegistry(B.Label, { TextColor3 = 'AccentColor' })
                    B.Label.TextColor3 = Library.AccentColor
                    B.Label.Text       = 'Are you sure?'
                    B.Locked           = true
                    local clicked = WaitForEvent(B.Outer.InputBegan, 0.5, ValidClick)
                    Library:RemoveFromRegistry(B.Label)
                    Library:AddToRegistry(B.Label, { TextColor3 = 'FontColor' })
                    B.Label.TextColor3 = Library.FontColor
                    B.Label.Text       = B.Text
                    task.defer(rawset, B, 'Locked', false)
                    if clicked then Library:SafeCallback(B.Func) end
                    return
                end
                Library:SafeCallback(B.Func)
            end)
        end

        Button.Outer, Button.Inner, Button.Label = MakeButton(Button)
        Button.Outer.Parent = GB.Container
        InitEvents(Button)

        function Button:AddTooltip(tip)
            if type(tip) == 'string' then Library:AddToolTip(tip, self.Outer) end
            return self
        end
        function Button:Hide(v)
            self.Outer.Visible = not v
            GB:Resize()
        end
        function Button:AddButton(...)
            local Sub = {}
            ProcessParams(Sub, ...)
            self.Outer.Size = UDim2.new(0.5, -2, 0, 20)
            Sub.Outer, Sub.Inner, Sub.Label = MakeButton(Sub)
            Sub.Outer.Position = UDim2.new(1, 3, 0, 0)
            Sub.Outer.Size     = UDim2.fromOffset(self.Outer.AbsoluteSize.X - 2, self.Outer.AbsoluteSize.Y)
            Sub.Outer.Parent   = self.Outer
            function Sub:AddTooltip(tip)
                if type(tip) == 'string' then Library:AddToolTip(tip, self.Outer) end
                return Sub
            end
            function Sub:Hide(v) self.Outer.Visible = not v; GB:Resize() end
            if type(Sub.Tooltip) == 'string' then Sub:AddTooltip(Sub.Tooltip) end
            InitEvents(Sub)
            return Sub
        end
        if type(Button.Tooltip) == 'string' then Button:AddTooltip(Button.Tooltip) end
        GB:AddBlank(5)
        GB:Resize()
        return Button
    end

    function Funcs:AddDivider()
        local GB = self
        GB:AddBlank(2)
        local DO = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(1, -4, 0, 5),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        local DI = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 6,
            Parent           = DO,
        })
        Library:AddToRegistry(DO, { BorderColor3 = 'Black' })
        Library:AddToRegistry(DI, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        GB:AddBlank(9)
        GB:Resize()
    end

    function Funcs:AddInput(Idx, Info)
        assert(Info.Text, 'AddInput: Missing Text.')
        local TB = {
            Value    = Info.Default or '',
            Numeric  = Info.Numeric  or false,
            Finished = Info.Finished or false,
            Type     = 'Input',
            Callback = Info.Callback or function() end,
        }
        local GB = self
        Library:CreateLabel({
            Size           = UDim2.new(1, 0, 0, 15),
            TextSize       = 14,
            Text           = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex         = 5,
            Parent         = GB.Container,
        })
        GB:AddBlank(1)
        local BoxOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(1, -4, 0, 20),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        local BoxInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 6,
            Parent           = BoxOuter,
        })
        Library:AddToRegistry(BoxInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        Library:OnHighlight(BoxOuter, BoxOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
        if type(Info.Tooltip) == 'string' then Library:AddToolTip(Info.Tooltip, BoxOuter) end
        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
            }),
            Rotation = 90,
            Parent   = BoxInner,
        })
        local Clip = Library:Create('Frame', {
            BackgroundTransparency = 1,
            ClipsDescendants       = true,
            Position               = UDim2.new(0, 5, 0, 0),
            Size                   = UDim2.new(1, -5, 1, 0),
            ZIndex                 = 7,
            Parent                 = BoxInner,
        })
        local Box = Library:Create('TextBox', {
            BackgroundTransparency = 1,
            Position               = UDim2.fromOffset(0, 0),
            Size                   = UDim2.fromScale(5, 1),
            Font                   = Library.Font,
            PlaceholderColor3      = Color3.fromRGB(190, 190, 190),
            PlaceholderText        = Info.Placeholder or '',
            Text                   = Info.Default or '',
            TextColor3             = Library.FontColor,
            TextSize               = 14,
            TextStrokeTransparency = 0,
            TextXAlignment         = Enum.TextXAlignment.Left,
            ZIndex                 = 7,
            Parent                 = Clip,
        })
        Library:ApplyTextStroke(Box)
        function TB:SetValue(Text)
            if Info.MaxLength and #Text > Info.MaxLength then Text = Text:sub(1, Info.MaxLength) end
            if TB.Numeric and not tonumber(Text) and #Text > 0 then Text = TB.Value end
            TB.Value = Text; Box.Text = Text
            Library:SafeCallback(TB.Callback, TB.Value)
            Library:SafeCallback(TB.Changed,  TB.Value)
        end
        if TB.Finished then
            Box.FocusLost:Connect(function(enter)
                if enter then TB:SetValue(Box.Text); Library:AttemptSave() end
            end)
        else
            Box:GetPropertyChangedSignal('Text'):Connect(function()
                TB:SetValue(Box.Text); Library:AttemptSave()
            end)
        end
        Library:AddToRegistry(Box, { TextColor3 = 'FontColor' })
        function TB:OnChanged(Func) TB.Changed = Func; Func(TB.Value) end
        function TB:Hide(v) BoxOuter.Visible = not v; GB:Resize() end
        GB:AddBlank(5)
        GB:Resize()
        Options[Idx] = TB
        return TB
    end

    function Funcs:AddToggle(Idx, Info)
        assert(Info.Text, 'AddToggle: Missing Text.')
        local Toggle = {
            Value    = Info.Default or false,
            Type     = 'Toggle',
            Callback = Info.Callback or function() end,
            Addons   = {},
            Risky    = Info.Risky,
        }
        local GB = self
        local ToggleOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(0, 13, 0, 13),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        Library:AddToRegistry(ToggleOuter, { BorderColor3 = 'Black' })
        local ToggleInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 6,
            Parent           = ToggleOuter,
        })
        Library:AddToRegistry(ToggleInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        local ToggleLabel = Library:CreateLabel({
            Size           = UDim2.new(0, 216, 1, 0),
            Position       = UDim2.new(1, 6, 0, 0),
            TextSize       = 14,
            Text           = Info.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex         = 6,
            Parent         = ToggleInner,
        })
        Library:Create('UIListLayout', {
            Padding             = UDim.new(0, 4),
            FillDirection       = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            SortOrder           = Enum.SortOrder.LayoutOrder,
            Parent              = ToggleLabel,
        })
        local ToggleRegion = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size                   = UDim2.new(0, 170, 1, 0),
            ZIndex                 = 8,
            Parent                 = ToggleOuter,
        })
        Library:OnHighlight(ToggleRegion, ToggleOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
        if type(Info.Tooltip) == 'string' then Library:AddToolTip(Info.Tooltip, ToggleRegion) end

        function Toggle:Display()
            ToggleInner.BackgroundColor3 = Toggle.Value and Library.AccentColor    or Library.MainColor
            ToggleInner.BorderColor3     = Toggle.Value and Library.AccentColorDark or Library.OutlineColor
            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and 'AccentColor'     or 'MainColor'
            Library.RegistryMap[ToggleInner].Properties.BorderColor3     = Toggle.Value and 'AccentColorDark' or 'OutlineColor'
        end
        function Toggle:OnChanged(Func) Toggle.Changed = Func; Func(Toggle.Value) end
        function Toggle:SetValue(Bool)
            Bool = not not Bool
            Toggle.Value = Bool
            Toggle:Display()
            for _, Addon in next, Toggle.Addons do
                if Addon.Type == 'KeyPicker' and Addon.SyncToggleState then
                    Addon.Toggled = Bool; Addon:Update()
                end
            end
            Library:SafeCallback(Toggle.Callback, Toggle.Value)
            Library:SafeCallback(Toggle.Changed,  Toggle.Value)
            Library:UpdateDependencyBoxes()
        end
        function Toggle:Hide(v)
            ToggleOuter.Visible = not v
            GB:Resize()
        end
        ToggleRegion.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1
            and not Library:MouseIsOverOpenedFrame() then
                Toggle:SetValue(not Toggle.Value)
                Library:AttemptSave()
            end
        end)
        if Toggle.Risky then
            Library:RemoveFromRegistry(ToggleLabel)
            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = 'RiskColor' })
        end
        Toggle:Display()
        GB:AddBlank(Info.BlankSize or 7)
        GB:Resize()
        Toggle.TextLabel = ToggleLabel
        Toggle.Container = GB.Container
        setmetatable(Toggle, BaseAddons)
        Toggles[Idx] = Toggle
        Library:UpdateDependencyBoxes()
        return Toggle
    end

    function Funcs:AddSlider(Idx, Info)
        assert(Info.Default  ~= nil, 'AddSlider: Missing default.')
        assert(Info.Text,            'AddSlider: Missing text.')
        assert(Info.Min,             'AddSlider: Missing min.')
        assert(Info.Max,             'AddSlider: Missing max.')
        assert(Info.Rounding ~= nil, 'AddSlider: Missing rounding.')

        local Slider = {
            Value    = Info.Default,
            Min      = Info.Min,
            Max      = Info.Max,
            Rounding = Info.Rounding,
            MaxSize  = 232,
            Type     = 'Slider',
            Callback = Info.Callback or function() end,
        }
        local GB = self
        if not Info.Compact then
            Library:CreateLabel({
                Size           = UDim2.new(1, 0, 0, 12),
                TextSize       = 14,
                Text           = Info.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                ZIndex         = 5,
                Parent         = GB.Container,
            })
            GB:AddBlank(3)
        end
        local SliderOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(1, -4, 0, 13),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        Library:AddToRegistry(SliderOuter, { BorderColor3 = 'Black' })
        local SliderInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 6,
            Parent           = SliderOuter,
        })
        Library:AddToRegistry(SliderInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        local Fill = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderColor3     = Library.AccentColorDark,
            Size             = UDim2.new(0, 0, 1, 0),
            ZIndex           = 7,
            Parent           = SliderInner,
        })
        Library:AddToRegistry(Fill, { BackgroundColor3 = 'AccentColor', BorderColor3 = 'AccentColorDark' })
        local HideBorderRight = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel  = 0,
            Position         = UDim2.new(1, 0, 0, 0),
            Size             = UDim2.new(0, 1, 1, 0),
            ZIndex           = 8,
            Parent           = Fill,
        })
        Library:AddToRegistry(HideBorderRight, { BackgroundColor3 = 'AccentColor' })
        local DisplayLabel = Library:CreateLabel({
            Size     = UDim2.new(1, 0, 1, 0),
            TextSize = 14,
            Text     = '',
            ZIndex   = 9,
            Parent   = SliderInner,
        })
        Library:OnHighlight(SliderOuter, SliderOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
        if type(Info.Tooltip) == 'string' then Library:AddToolTip(Info.Tooltip, SliderOuter) end

        function Slider:Display()
            local Suf = Info.Suffix or ''
            if Info.Compact then
                DisplayLabel.Text = Info.Text .. ': ' .. Slider.Value .. Suf
            elseif Info.HideMax then
                DisplayLabel.Text = tostring(Slider.Value .. Suf)
            else
                DisplayLabel.Text = string.format('%s/%s', Slider.Value .. Suf, Slider.Max .. Suf)
            end
            local X = math.ceil(Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, Slider.MaxSize))
            Fill.Size = UDim2.new(0, X, 1, 0)
            HideBorderRight.Visible = not (X == Slider.MaxSize or X == 0)
        end
        function Slider:OnChanged(Func) Slider.Changed = Func; Func(Slider.Value) end

        local function Round(v)
            if Slider.Rounding == 0 then return math.floor(v) end
            return tonumber(string.format('%.' .. Slider.Rounding .. 'f', v))
        end
        function Slider:GetValueFromXOffset(X)
            return Round(Library:MapValue(X, 0, Slider.MaxSize, Slider.Min, Slider.Max))
        end
        function Slider:SetValue(Str)
            local Num = tonumber(Str); if not Num then return end
            Num = math.clamp(Num, Slider.Min, Slider.Max)
            Slider.Value = Num; Slider:Display()
            Library:SafeCallback(Slider.Callback, Slider.Value)
            Library:SafeCallback(Slider.Changed,  Slider.Value)
        end
        function Slider:Hide(v) SliderOuter.Visible = not v; GB:Resize() end

        SliderInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1
            and not Library:MouseIsOverOpenedFrame() then
                local mPos = Mouse.X
                local gPos = Fill.Size.X.Offset
                local Diff = mPos - (Fill.AbsolutePosition.X + gPos)
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    local nX   = math.clamp(gPos + (Mouse.X - mPos) + Diff, 0, Slider.MaxSize)
                    local nVal = Slider:GetValueFromXOffset(nX)
                    local old  = Slider.Value
                    Slider.Value = nVal
                    Slider:Display()
                    if nVal ~= old then
                        Library:SafeCallback(Slider.Callback, Slider.Value)
                        Library:SafeCallback(Slider.Changed,  Slider.Value)
                    end
                    RunService.RenderStepped:Wait()
                end
                Library:AttemptSave()
            end
        end)
        Slider:Display()
        GB:AddBlank(Info.BlankSize or 6)
        GB:Resize()
        Options[Idx] = Slider
        return Slider
    end

    function Funcs:AddDropdown(Idx, Info)
        if Info.SpecialType == 'Player' then
            Info.Values   = GetPlayersString()
            Info.AllowNull = true
        elseif Info.SpecialType == 'Team' then
            Info.Values   = GetTeamsString()
            Info.AllowNull = true
        end
        assert(Info.Values,                      'AddDropdown: Missing values.')
        assert(Info.AllowNull or Info.Default,   'AddDropdown: Missing default.')
        if not Info.Text then Info.Compact = true end

        local DD = {
            Values      = Info.Values,
            Value       = Info.Multi and {},
            Multi       = Info.Multi,
            Type        = 'Dropdown',
            SpecialType = Info.SpecialType,
            Callback    = Info.Callback or function() end,
        }
        local GB = self
        if not Info.Compact then
            Library:CreateLabel({
                Size           = UDim2.new(1, 0, 0, 12),
                TextSize       = 14,
                Text           = Info.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                ZIndex         = 5,
                Parent         = GB.Container,
            })
            GB:AddBlank(3)
        end
        local DropOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            Size             = UDim2.new(1, -4, 0, 20),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        Library:AddToRegistry(DropOuter, { BorderColor3 = 'Black' })
        local DropInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 6,
            Parent           = DropOuter,
        })
        Library:AddToRegistry(DropInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
            }),
            Rotation = 90,
            Parent   = DropInner,
        })
        Library:Create('ImageLabel', {
            AnchorPoint          = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            Position             = UDim2.new(1, -16, 0.5, 0),
            Size                 = UDim2.new(0, 12, 0, 12),
            Image                = 'http://www.roblox.com/asset/?id=6282522798',
            ZIndex               = 8,
            Parent               = DropInner,
        })
        local ItemList = Library:CreateLabel({
            Position       = UDim2.new(0, 5, 0, 0),
            Size           = UDim2.new(1, -5, 1, 0),
            TextSize       = 14,
            Text           = '--',
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped    = true,
            ZIndex         = 7,
            Parent         = DropInner,
        })
        Library:OnHighlight(DropOuter, DropOuter, { BorderColor3 = 'AccentColor' }, { BorderColor3 = 'Black' })
        if type(Info.Tooltip) == 'string' then Library:AddToolTip(Info.Tooltip, DropOuter) end

        local MAX_ITEMS = 8
        local ListOuter = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3     = Color3.new(0, 0, 0),
            ZIndex           = 20,
            Visible          = false,
            Parent           = ScreenGui,
        })
        local function RecalcPos()
            ListOuter.Position = UDim2.fromOffset(
                DropOuter.AbsolutePosition.X,
                DropOuter.AbsolutePosition.Y + DropOuter.Size.Y.Offset + 1
            )
        end
        local function RecalcSize(Y)
            ListOuter.Size = UDim2.fromOffset(DropOuter.AbsoluteSize.X, Y or (MAX_ITEMS * 20 + 2))
        end
        RecalcPos(); RecalcSize()
        DropOuter:GetPropertyChangedSignal('AbsolutePosition'):Connect(RecalcPos)

        local ListInner = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            BorderSizePixel  = 0,
            Size             = UDim2.new(1, 0, 1, 0),
            ZIndex           = 21,
            Parent           = ListOuter,
        })
        Library:AddToRegistry(ListInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
        local Scrolling = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1,
            BorderSizePixel        = 0,
            CanvasSize             = UDim2.new(0, 0, 0, 0),
            Size                   = UDim2.new(1, 0, 1, 0),
            ZIndex                 = 21,
            TopImage               = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            BottomImage            = 'rbxasset://textures/ui/Scroll/scroll-middle.png',
            ScrollBarThickness     = 3,
            ScrollBarImageColor3   = Library.AccentColor,
            Parent                 = ListInner,
        })
        Library:AddToRegistry(Scrolling, { ScrollBarImageColor3 = 'AccentColor' })
        Library:Create('UIListLayout', {
            Padding       = UDim.new(0, 0),
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder     = Enum.SortOrder.LayoutOrder,
            Parent        = Scrolling,
        })

        function DD:Display()
            local Str = ''
            if Info.Multi then
                for _, V in next, DD.Values do
                    if DD.Value[V] then Str = Str .. V .. ', ' end
                end
                Str = Str:sub(1, #Str - 2)
            else
                Str = DD.Value or ''
            end
            ItemList.Text = Str == '' and '--' or Str
        end

        function DD:GetActiveValues()
            if Info.Multi then
                local t = {}
                for V in next, DD.Value do table.insert(t, V) end
                return t
            end
            return DD.Value and 1 or 0
        end

        function DD:BuildDropdownList()
            for _, E in next, Scrolling:GetChildren() do
                if not E:IsA('UIListLayout') then E:Destroy() end
            end
            local Count   = 0
            local Buttons = {}
            for _, V in next, DD.Values do
                Count = Count + 1
                local Btn = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor,
                    BorderColor3     = Library.OutlineColor,
                    BorderMode       = Enum.BorderMode.Middle,
                    Size             = UDim2.new(1, -1, 0, 20),
                    ZIndex           = 23,
                    Active           = true,
                    Parent           = Scrolling,
                })
                Library:AddToRegistry(Btn, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })
                local BtnLabel = Library:CreateLabel({
                    Active         = false,
                    Size           = UDim2.new(1, -6, 1, 0),
                    Position       = UDim2.new(0, 6, 0, 0),
                    TextSize       = 14,
                    Text           = V,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex         = 25,
                    Parent         = Btn,
                })
                Library:OnHighlight(Btn, Btn,
                    { BorderColor3 = 'AccentColor', ZIndex = 24 },
                    { BorderColor3 = 'OutlineColor', ZIndex = 23 }
                )
                local Sel = Info.Multi and DD.Value[V] or DD.Value == V
                local T   = {}
                function T:UpdateButton()
                    Sel = Info.Multi and DD.Value[V] or DD.Value == V
                    BtnLabel.TextColor3 = Sel and Library.AccentColor or Library.FontColor
                    Library.RegistryMap[BtnLabel].Properties.TextColor3 = Sel and 'AccentColor' or 'FontColor'
                end
                BtnLabel.InputBegan:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                        local Try = not Sel
                        if DD:GetActiveValues() == 1 and not Try and not Info.AllowNull then
                            -- 最後の1つは外せない
                        else
                            if Info.Multi then
                                Sel = Try
                                if Sel then DD.Value[V] = true else DD.Value[V] = nil end
                            else
                                Sel = Try
                                if Sel then DD.Value = V else DD.Value = nil end
                                for _, OB in next, Buttons do OB:UpdateButton() end
                            end
                            T:UpdateButton()
                            DD:Display()
                            Library:SafeCallback(DD.Callback, DD.Value)
                            Library:SafeCallback(DD.Changed,  DD.Value)
                            Library:AttemptSave()
                        end
                    end
                end)
                T:UpdateButton()
                DD:Display()
                Buttons[Btn] = T
            end
            Scrolling.CanvasSize = UDim2.fromOffset(0, Count * 20 + 1)
            RecalcSize(math.clamp(Count * 20, 0, MAX_ITEMS * 20) + 1)
        end

        function DD:SetValues(NV)
            if NV then DD.Values = NV end
            DD:BuildDropdownList()
        end
        function DD:OpenDropdown()
            ListOuter.Visible = true
            Library.OpenedFrames[ListOuter] = true
        end
        function DD:CloseDropdown()
            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
        end
        function DD:OnChanged(Func) DD.Changed = Func; Func(DD.Value) end
        function DD:SetValue(Val)
            if DD.Multi then
                local nt = {}
                for V in next, Val do
                    if table.find(DD.Values, V) then nt[V] = true end
                end
                DD.Value = nt
            else
                DD.Value = Val and table.find(DD.Values, Val) and Val or nil
            end
            DD:BuildDropdownList()
            Library:SafeCallback(DD.Callback, DD.Value)
            Library:SafeCallback(DD.Changed,  DD.Value)
        end
        function DD:Hide(v) DropOuter.Visible = not v; GB:Resize() end

        DropOuter.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1
            and not Library:MouseIsOverOpenedFrame() then
                if ListOuter.Visible then DD:CloseDropdown() else DD:OpenDropdown() end
            end
        end)
        InputService.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                local p, s = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize
                if  Mouse.X < p.X or Mouse.X > p.X + s.X
                or  Mouse.Y < (p.Y - 20 - 1) or Mouse.Y > p.Y + s.Y then
                    DD:CloseDropdown()
                end
            end
        end)

        DD:BuildDropdownList()
        DD:Display()

        -- デフォルト値の適用
        local Defaults = {}
        if type(Info.Default) == 'string' then
            local i = table.find(DD.Values, Info.Default)
            if i then table.insert(Defaults, i) end
        elseif type(Info.Default) == 'table' then
            for _, V in next, Info.Default do
                local i = table.find(DD.Values, V)
                if i then table.insert(Defaults, i) end
            end
        elseif type(Info.Default) == 'number' and DD.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end
        if next(Defaults) then
            for i = 1, #Defaults do
                local idx = Defaults[i]
                if Info.Multi then DD.Value[DD.Values[idx]] = true
                else DD.Value = DD.Values[idx] end
                if not Info.Multi then break end
            end
            DD:BuildDropdownList()
            DD:Display()
        end

        GB:AddBlank(Info.BlankSize or 5)
        GB:Resize()
        Options[Idx] = DD
        return DD
    end

    function Funcs:AddPlayerCard(UserId, Info)
        Info = Info or {}
        local GB   = self
        local Card = {}

        local CardFrame = Library:Create('Frame', {
            BackgroundColor3 = Library.MainColor,
            BorderColor3     = Library.OutlineColor,
            BorderMode       = Enum.BorderMode.Inset,
            Size             = UDim2.new(1, -4, 0, 46),
            ZIndex           = 5,
            Parent           = GB.Container,
        })
        Library:AddToRegistry(CardFrame, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' })

        local AvatarImage = Library:Create('ImageLabel', {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3     = Library.OutlineColor,
            Position         = UDim2.fromOffset(4, 4),
            Size             = UDim2.fromOffset(38, 38),
            ZIndex           = 6,
            Image            = 'rbxassetid://0',
            Parent           = CardFrame,
        })
        Library:Create('UICorner', { CornerRadius = UDim.new(0, 4), Parent = AvatarImage })

        local DisplayNameLabel = Library:CreateLabel({
            Position       = UDim2.fromOffset(48, 4),
            Size           = UDim2.new(1, -52, 0, 20),
            TextSize       = 14,
            Text           = '--',
            Font           = Enum.Font.GothamBold,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate   = Enum.TextTruncate.AtEnd,
            ZIndex         = 6,
            Parent         = CardFrame,
        })

        local UserNameLabel = Library:CreateLabel({
            Position       = UDim2.fromOffset(48, 24),
            Size           = UDim2.new(1, -52, 0, 16),
            TextSize       = 12,
            Text           = '',
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate   = Enum.TextTruncate.AtEnd,
            TextColor3     = Color3.fromRGB(150, 150, 150),
            ZIndex         = 6,
            Parent         = CardFrame,
        })
        Library:RemoveFromRegistry(UserNameLabel)
        Library:AddToRegistry(UserNameLabel, {})

        local function LoadPlayer(uid)
            if not uid or uid == 0 then
                AvatarImage.Image      = 'rbxassetid://0'
                DisplayNameLabel.Text  = '--'
                UserNameLabel.Text     = ''
                return
            end
            task.spawn(function()
                local okName, name = pcall(function()
                    return Players:GetNameFromUserIdAsync(uid)
                end)
                if okName then
                    UserNameLabel.Text = '@' .. name
                    -- DisplayName は Players インスタンスから取得を試みる
                    local p = Players:GetPlayerByUserId(uid)
                    DisplayNameLabel.Text = p and p.DisplayName or name
                end
                local okThumb, content = pcall(function()
                    return Players:GetUserThumbnailAsync(
                        uid,
                        Enum.ThumbnailType.HeadShot,
                        Enum.ThumbnailSize.Size60x60
                    )
                end)
                if okThumb then AvatarImage.Image = content end
            end)
        end

        LoadPlayer(UserId)

        function Card:SetUser(uid) LoadPlayer(uid) end
        function Card:Hide(v) CardFrame.Visible = not v; GB:Resize() end

        GB:AddBlank(5)
        GB:Resize()
        return Card
    end

    function Funcs:AddDependencyBox()
        local Depbox = { Dependencies = {} }
        local GB     = self
        local Holder = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size                   = UDim2.new(1, 0, 0, 0),
            Visible                = false,
            Parent                 = GB.Container,
        })
        local Frame = Library:Create('Frame', {
            BackgroundTransparency = 1,
            Size                   = UDim2.new(1, 0, 1, 0),
            Visible                = true,
            Parent                 = Holder,
        })
        local Layout = Library:Create('UIListLayout', {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder     = Enum.SortOrder.LayoutOrder,
            Parent        = Frame,
        })

        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y)
            GB:Resize()
        end
        Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
            Depbox:Resize()
        end)
        Holder:GetPropertyChangedSignal('Visible'):Connect(function()
            Depbox:Resize()
        end)

        function Depbox:Update()
            for _, D in next, Depbox.Dependencies do
                if D[1].Type == 'Toggle' and D[1].Value ~= D[2] then
                    Holder.Visible = false
                    Depbox:Resize()
                    return
                end
            end
            Holder.Visible = true
            Depbox:Resize()
        end

        function Depbox:SetupDependencies(Deps)
            for _, D in next, Deps do
                assert(type(D) == 'table')
                assert(D[1])
                assert(D[2] ~= nil)
            end
            Depbox.Dependencies = Deps
            Depbox:Update()
        end

        Depbox.Container = Frame
        setmetatable(Depbox, BaseGroupbox)
        table.insert(Library.DependencyBoxes, Depbox)
        return Depbox
    end

    BaseGroupbox.__index    = Funcs
    BaseGroupbox.__namecall = function(T, K, ...) return Funcs[K](...) end
end

-- ============================================================
--  共通 UI (Notification / Watermark / Keybind)
-- ============================================================
do
    -- 通知エリア
    Library.NotificationArea = Library:Create('Frame', {
        BackgroundTransparency = 1,
        Position               = UDim2.new(0, 0, 0, 40),
        Size                   = UDim2.new(0, 300, 0, 200),
        ZIndex                 = 100,
        Parent                 = ScreenGui,
    })
    Library:Create('UIListLayout', {
        Padding       = UDim.new(0, 4),
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder     = Enum.SortOrder.LayoutOrder,
        Parent        = Library.NotificationArea,
    })

    -- ウォーターマーク
    local WMOuter = Library:Create('Frame', {
        BorderColor3 = Color3.new(0, 0, 0),
        Position     = UDim2.new(0, 10, 0, 6),
        Size         = UDim2.new(0, 300, 0, 22),
        ZIndex       = 200,
        Visible      = false,
        Parent       = ScreenGui,
    })
    local WMInner = Library:Create('Frame', {
        BackgroundColor3 = Library.WatermarkBg,
        BorderColor3     = Library.AccentColor,
        BorderMode       = Enum.BorderMode.Inset,
        Size             = UDim2.new(1, 0, 1, 0),
        ZIndex           = 201,
        Parent           = WMOuter,
    })
    Library:AddToRegistry(WMInner, { BorderColor3 = 'AccentColor' })
    Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(0, 2, 1, 0),
        ZIndex           = 203,
        Parent           = WMInner,
    })
    local WMGradient = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel  = 0,
        Position         = UDim2.new(0, 2, 0, 0),
        Size             = UDim2.new(1, -2, 1, 0),
        ZIndex           = 202,
        Parent           = WMInner,
    })
    Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.WatermarkBg)),
            ColorSequenceKeypoint.new(1, Library.WatermarkBg),
        }),
        Rotation = -90,
        Parent   = WMGradient,
    })
    local WMLabel = Library:CreateLabel({
        Position       = UDim2.new(0, 8, 0, 0),
        Size           = UDim2.new(1, -10, 1, 0),
        TextSize       = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex         = 203,
        Parent         = WMGradient,
    })
    Library.Watermark     = WMOuter
    Library.WatermarkText = WMLabel

    -- キーバインドフレーム
    local KBOuter = Library:Create('Frame', {
        AnchorPoint  = Vector2.new(0, 0.5),
        BorderColor3 = Color3.new(0, 0, 0),
        Position     = UDim2.new(0, 10, 0.5, 0),
        Size         = UDim2.new(0, 210, 0, 20),
        Visible      = false,
        ZIndex       = 100,
        Parent       = ScreenGui,
    })
    local KBInner = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3     = Library.OutlineColor,
        BorderMode       = Enum.BorderMode.Inset,
        Size             = UDim2.new(1, 0, 1, 0),
        ZIndex           = 101,
        Parent           = KBOuter,
    })
    Library:AddToRegistry(KBInner, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }, true)
    Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(1, 0, 0, 2),
        ZIndex           = 102,
        Parent           = KBInner,
    })
    Library:CreateLabel({
        Size           = UDim2.new(1, 0, 0, 20),
        Position       = UDim2.fromOffset(5, 2),
        TextXAlignment = Enum.TextXAlignment.Left,
        Text           = 'Keybinds',
        ZIndex         = 104,
        Parent         = KBInner,
    })
    local KBContainer = Library:Create('Frame', {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(1, 0, 1, -20),
        Position               = UDim2.new(0, 0, 0, 20),
        ZIndex                 = 1,
        Parent                 = KBInner,
    })
    Library:Create('UIListLayout', {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder     = Enum.SortOrder.LayoutOrder,
        Parent        = KBContainer,
    })
    Library:Create('UIPadding', { PaddingLeft = UDim.new(0, 5), Parent = KBContainer })
    Library.KeybindFrame     = KBOuter
    Library.KeybindContainer = KBContainer
end

-- Watermark ヘルパー
function Library:SetWatermarkVisibility(Bool)
    Library.Watermark.Visible = Bool
end
function Library:SetWatermark(Text)
    local X = Library:GetTextBounds(Text, Library.Font, 13)
    Library.Watermark.Size    = UDim2.new(0, X + 20, 0, 22)
    Library.WatermarkText.Text = Text
    Library:SetWatermarkVisibility(true)
end

-- 通知
function Library:Notify(Text, Time)
    local X, Y = Library:GetTextBounds(Text, Library.Font, 14)
    Y = Y + 7
    local NO = Library:Create('Frame', {
        BorderColor3     = Color3.new(0, 0, 0),
        Position         = UDim2.new(0, 100, 0, 10),
        Size             = UDim2.new(0, 0, 0, Y),
        ClipsDescendants = true,
        ZIndex           = 100,
        Parent           = Library.NotificationArea,
    })
    local NI = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3     = Library.OutlineColor,
        BorderMode       = Enum.BorderMode.Inset,
        Size             = UDim2.new(1, 0, 1, 0),
        ZIndex           = 101,
        Parent           = NO,
    })
    Library:AddToRegistry(NI, { BackgroundColor3 = 'MainColor', BorderColor3 = 'OutlineColor' }, true)
    local IF = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel  = 0,
        Position         = UDim2.new(0, 1, 0, 1),
        Size             = UDim2.new(1, -2, 1, -2),
        ZIndex           = 102,
        Parent           = NI,
    })
    Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        }),
        Rotation = -90,
        Parent   = IF,
    })
    Library:CreateLabel({
        Position       = UDim2.new(0, 4, 0, 0),
        Size           = UDim2.new(1, -4, 1, 0),
        Text           = Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextSize       = 14,
        ZIndex         = 103,
        Parent         = IF,
    })
    Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel  = 0,
        Position         = UDim2.new(0, -1, 0, -1),
        Size             = UDim2.new(0, 3, 1, 2),
        ZIndex           = 104,
        Parent           = NO,
    })
    pcall(NO.TweenSize, NO, UDim2.new(0, X + 12, 0, Y), 'Out', 'Quad', 0.4, true)
    task.spawn(function()
        wait(Time or 5)
        pcall(NO.TweenSize, NO, UDim2.new(0, 0, 0, Y), 'Out', 'Quad', 0.4, true)
        wait(0.4)
        NO:Destroy()
    end)
end

-- TargetHud 設定
Library.TargetHud = {
    HideOnMinimized = true,
}

function Library:AddTargetHud(Info)
    Info = Info or {}
    local Hud      = { _frame = nil, _visible = true }
    local TopbarH  = 20
    local hudW, hudH = 220, 58

    local HudRoot = Library:Create('Frame', {
        BackgroundColor3 = Library.MainColor,
        BorderColor3     = Library.AccentColor,
        BorderMode       = Enum.BorderMode.Inset,
        Position         = UDim2.fromOffset(300, 300),
        Size             = UDim2.fromOffset(hudW, TopbarH + hudH),
        ZIndex           = 50,
        Visible          = false,
        Parent           = ScreenGui,
    })
    Library:AddToRegistry(HudRoot, { BackgroundColor3 = 'MainColor', BorderColor3 = 'AccentColor' })
    Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(1, 0, 0, 2),
        ZIndex           = 51,
        Parent           = HudRoot,
    })

    -- トップバー（ドラッグ用）
    local TopBar = Library:Create('Frame', {
        BackgroundColor3 = Library.TitlebarColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(1, 0, 0, TopbarH),
        ZIndex           = 51,
        Parent           = HudRoot,
    })
    Library:CreateLabel({
        Position       = UDim2.fromOffset(6, 0),
        Size           = UDim2.new(1, -6, 1, 0),
        TextSize       = 12,
        Text           = Info.Title or 'Target HUD',
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex         = 52,
        Parent         = TopBar,
    })

    -- ドラッグ
    if Info.CanDrag ~= false then
        local dragging, dragStart, startPos = false, nil, nil
        TopBar.InputBegan:Connect(function(I)
            if I.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true; dragStart = I.Position; startPos = HudRoot.Position
            end
        end)
        TopBar.InputEnded:Connect(function(I)
            if I.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
        end)
        InputService.InputChanged:Connect(function(I)
            if dragging and I.UserInputType == Enum.UserInputType.MouseMovement then
                local d = I.Position - dragStart
                HudRoot.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y
                )
            end
        end)
    end

    -- コンテンツ
    local Content = Library:Create('Frame', {
        BackgroundTransparency = 1,
        Position               = UDim2.fromOffset(0, TopbarH),
        Size                   = UDim2.new(1, 0, 0, hudH),
        ZIndex                 = 51,
        Parent                 = HudRoot,
    })
    local AvatarImg = Library:Create('ImageLabel', {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3     = Library.OutlineColor,
        Position         = UDim2.fromOffset(5, 5),
        Size             = UDim2.fromOffset(44, 44),
        ZIndex           = 52,
        Image            = 'rbxassetid://0',
        Parent           = Content,
    })
    Library:Create('UICorner', { CornerRadius = UDim.new(0, 5), Parent = AvatarImg })
    local HudDispLabel = Library:CreateLabel({
        Position       = UDim2.fromOffset(54, 4),
        Size           = UDim2.new(1, -58, 0, 20),
        TextSize       = 14,
        Text           = '--',
        Font           = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate   = Enum.TextTruncate.AtEnd,
        ZIndex         = 52,
        Parent         = Content,
    })
    local HudUserLabel = Library:CreateLabel({
        Position       = UDim2.fromOffset(54, 24),
        Size           = UDim2.new(1, -58, 0, 15),
        TextSize       = 12,
        Text           = '',
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3     = Color3.fromRGB(150, 150, 150),
        ZIndex         = 52,
        Parent         = Content,
    })
    Library:RemoveFromRegistry(HudUserLabel)
    Library:AddToRegistry(HudUserLabel, {})

    local function LoadTarget(uid)
        if not uid or uid == 0 then
            AvatarImg.Image       = 'rbxassetid://0'
            HudDispLabel.Text     = '--'
            HudUserLabel.Text     = ''
            return
        end
        task.spawn(function()
            local ok, name = pcall(function()
                return Players:GetNameFromUserIdAsync(uid)
            end)
            if ok then
                HudUserLabel.Text = '@' .. name
                local p = Players:GetPlayerByUserId(uid)
                HudDispLabel.Text = p and p.DisplayName or name
            end
            local okT, content = pcall(function()
                return Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size60x60)
            end)
            if okT then AvatarImg.Image = content end
        end)
    end

    if Info.Target then LoadTarget(Info.Target) end

    function Hud:SetTarget(uid)      LoadTarget(uid)           end
    function Hud:Show()              HudRoot.Visible = true;  self._visible = true  end
    function Hud:Hide()              HudRoot.Visible = false; self._visible = false end
    function Hud:SetTitle(t)
        for _, c in next, TopBar:GetChildren() do
            if c:IsA('TextLabel') then c.Text = t end
        end
    end
    Hud._frame = HudRoot
    return Hud
end

-- ============================================================
--  CreateWindow
-- ============================================================
function Library:CreateWindow(...)
    local Arguments = { ... }
    local Config    = { AnchorPoint = Vector2.zero }
    if type(...) == 'table' then
        Config = ...
    else
        Config.Title    = Arguments[1]
        Config.AutoShow = Arguments[2] or false
    end

    -- デフォルト値
    if type(Config.Title)        ~= 'string' then Config.Title        = 'Script' end
    if type(Config.MenuFadeTime) ~= 'number' then Config.MenuFadeTime = 0.15     end
    if type(Config.DragLeap)     ~= 'number' then Config.DragLeap     = 0        end

    -- Color テーマ適用
    if type(Config.Color) == 'table' then
        for k, v in next, Config.Color do
            if DefaultColors[k] and typeof(v) == 'Color3' then
                Library[k] = v
            end
        end
        Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    end

    -- サイズ設定
    local SC            = type(Config.Size) == 'table' and Config.Size or {}
    local WindowSize    = typeof(SC.Window)           == 'UDim2'  and SC.Window           or UDim2.fromOffset(550, 500)
    local TabIconSize   = typeof(SC.TabIcon)          == 'UDim2'  and SC.TabIcon          or UDim2.fromOffset(28, 28)
    local SidebarW      = type(SC.SidebarWidth)       == 'number' and SC.SidebarWidth      or (TabIconSize.X.Offset + 20)
    local TabBtnH       = type(SC.TabButtonHeight)    == 'number' and SC.TabButtonHeight   or (TabIconSize.Y.Offset + 22)
    local TitleBarH     = type(SC.TitleBarHeight)     == 'number' and SC.TitleBarHeight    or 26
    local FooterH       = type(SC.FooterHeight)       == 'number' and SC.FooterHeight      or 22

    -- フッター設定
    local FooterCfg = type(Config.Footer)  == 'table' and Config.Footer
                   or type(Config.Foother) == 'table' and Config.Foother
                   or nil
    local HasFooter = FooterCfg ~= nil

    -- タイトルアイコン
    local TitleIconId = nil
    if type(Config.TitleIcon) == 'string' or type(Config.TitleIcon) == 'number' then
        TitleIconId = tostring(Config.TitleIcon):match('^rbxassetid://(.+)') or tostring(Config.TitleIcon)
    end

    -- 位置
    if typeof(Config.Position) ~= 'UDim2' then Config.Position = UDim2.fromOffset(160, 50) end
    if Config.Center then
        Config.AnchorPoint = Vector2.new(0.5, 0.5)
        Config.Position    = UDim2.fromScale(0.5, 0.5)
    end

    -- RemoveHgLine: false(default)=ラインを表示, true=全アクセントラインを非表示
    local RemoveHgLine = Config.RemoveHgLine == true
    if type(Config.UI) == 'table' and type(Config.UI.AcrylicUI) == 'table' then
        useAcrylic  = Config.UI.AcrylicUI.Enabled == true
        acrylicPow  = type(Config.UI.AcrylicUI.Acrylic_Power) == 'number' and Config.UI.AcrylicUI.Acrylic_Power or 10
    end
    if useAcrylic then EnableAcrylic(acrylicPow) end

    -- Tabs は配列で管理する
    -- キーを IconOrName の文字列にすると同じアイコンIDで上書きされ
    -- ShowTab() の HideTab ループが機能しなくなるため
    local Window   = { Tabs = {}, _TabList = {} }
    local TabCount = 0

    -- ============================================================
    --  RootFrame (TitleBar + Window本体 + Footer)
    -- ============================================================
    local totalH   = TitleBarH + WindowSize.Y.Offset + (HasFooter and FooterH or 0)
    local totalW   = WindowSize.X.Offset

    local RootFrame = Library:Create('Frame', {
        AnchorPoint          = Config.AnchorPoint,
        BackgroundTransparency = 1,
        Position             = Config.Position,
        Size                 = UDim2.fromOffset(totalW, totalH),
        Visible              = false,
        ZIndex               = 1,
        Parent               = ScreenGui,
    })

    -- ----------------------------------------------------------
    --  タイトルバー
    -- ----------------------------------------------------------
    local TitleBar = Library:Create('Frame', {
        BackgroundColor3 = Library.TitlebarColor,
        BorderColor3     = Library.AccentColor,
        BorderMode       = Enum.BorderMode.Inset,
        Size             = UDim2.new(1, 0, 0, TitleBarH),
        ZIndex           = 10,
        Parent           = RootFrame,
    })
    Library:AddToRegistry(TitleBar, { BorderColor3 = 'AccentColor' })

    -- 左端アクセントライン（RemoveHgLine = true で非表示）
    Library:Create('Frame', {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(0, 2, 1, 0),
        ZIndex           = 11,
        Visible          = not RemoveHgLine,
        Parent           = TitleBar,
    })

    local TitleGradFrame = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel  = 0,
        Position         = UDim2.new(0, RemoveHgLine and 0 or 2, 0, 0),
        Size             = UDim2.new(1, RemoveHgLine and 0 or -2, 1, 0),
        ZIndex           = 10,
        Parent           = TitleBar,
    })
    Library:Create('UIGradient', {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.TitlebarColor)),
            ColorSequenceKeypoint.new(1, Library.TitlebarColor),
        }),
        Rotation = -90,
        Parent   = TitleGradFrame,
    })

    -- タイトルアイコン（オプション）
    local titleTextOffX = 8
    if TitleIconId then
        Library:Create('ImageLabel', {
            BackgroundTransparency = 1,
            Position               = UDim2.fromOffset(8, 3),
            Size                   = UDim2.fromOffset(TitleBarH - 6, TitleBarH - 6),
            Image                  = 'rbxassetid://' .. TitleIconId,
            ZIndex                 = 11,
            Parent                 = TitleGradFrame,
        })
        titleTextOffX = TitleBarH + 4
    end

    local TitleLabel = Library:CreateLabel({
        Position       = UDim2.fromOffset(titleTextOffX, 0),
        Size           = UDim2.new(1, -(titleTextOffX + 4), 1, 0),
        TextSize       = 13,
        Text           = Config.Title,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex         = 11,
        Parent         = TitleGradFrame,
    })

    -- タイトルバーでドラッグ → RootFrame 全体を移動
    do
        local dragging, dragStart, startPos = false, nil, nil
        TitleBar.InputBegan:Connect(function(I)
            if I.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging  = true
                dragStart = I.Position
                startPos  = RootFrame.Position
            end
        end)
        TitleBar.InputEnded:Connect(function(I)
            if I.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        InputService.InputChanged:Connect(function(I)
            if dragging and I.UserInputType == Enum.UserInputType.MouseMovement then
                local d  = I.Position - dragStart
                local tp = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y
                )
                local leap = Config.DragLeap or 0
                if leap <= 0 then
                    RootFrame.Position = tp
                else
                    TweenService:Create(
                        RootFrame,
                        TweenInfo.new(leap, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                        { Position = tp }
                    ):Play()
                end
            end
        end)
    end

    -- ----------------------------------------------------------
    --  メインウィンドウ本体
    -- ----------------------------------------------------------
    local Outer = Library:Create('Frame', {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel  = 0,
        Position         = UDim2.fromOffset(0, TitleBarH),
        Size             = WindowSize,
        ZIndex           = 1,
        Parent           = RootFrame,
    })
    local Inner = Library:Create('Frame', {
        BackgroundColor3       = useAcrylic and Color3.fromRGB(0, 0, 0) or Library.BackgroundColor,
        BackgroundTransparency = useAcrylic and 0.5 or 0,
        BorderColor3           = Library.AccentColor,
        BorderMode             = Enum.BorderMode.Inset,
        Position               = UDim2.new(0, 1, 0, 1),
        Size                   = UDim2.new(1, -2, 1, -2),
        ZIndex                 = 1,
        Parent                 = Outer,
    })
    Library:AddToRegistry(Inner, { BorderColor3 = 'AccentColor' })

    -- ----------------------------------------------------------
    --  左サイドバー
    -- ----------------------------------------------------------
    local Sidebar = Library:Create('Frame', {
        BackgroundColor3 = Library.SidebarColor,
        BorderSizePixel  = 0,
        Size             = UDim2.new(0, SidebarW, 1, 0),
        ZIndex           = 2,
        Parent           = Inner,
    })
    Library:AddToRegistry(Sidebar, { BackgroundColor3 = 'SidebarColor' })

    -- サイドバー右ボーダーライン
    Library:Create('Frame', {
        BackgroundColor3 = Library.OutlineColor,
        BorderSizePixel  = 0,
        Position         = UDim2.new(1, -1, 0, 0),
        Size             = UDim2.new(0, 1, 1, 0),
        ZIndex           = 3,
        Parent           = Sidebar,
    })

    -- タブボタンリスト
    local TabButtonList = Library:Create('Frame', {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(1, 0, 1, 0),
        ZIndex                 = 3,
        Parent                 = Sidebar,
    })
    Library:Create('UIListLayout', {
        FillDirection       = Enum.FillDirection.Vertical,
        SortOrder           = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Parent              = TabButtonList,
    })

    -- ----------------------------------------------------------
    --  コンテンツエリア
    -- ----------------------------------------------------------
    local ContentArea = Library:Create('Frame', {
        BackgroundTransparency = 1,
        BorderSizePixel        = 0,
        Position               = UDim2.new(0, SidebarW, 0, 0),
        Size                   = UDim2.new(1, -SidebarW, 1, 0),
        ZIndex                 = 2,
        Parent                 = Inner,
    })
    Library:Create('UIPadding', {
        PaddingLeft   = UDim.new(0, 8),
        PaddingRight  = UDim.new(0, 8),
        PaddingTop    = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        Parent        = ContentArea,
    })
    local TabContainer = Library:Create('Frame', {
        BackgroundTransparency = 1,
        Size                   = UDim2.new(1, 0, 1, 0),
        ZIndex                 = 2,
        Parent                 = ContentArea,
    })

    -- ----------------------------------------------------------
    --  フッター（オプション）
    -- ----------------------------------------------------------
    if HasFooter then
        Library:Create('Frame', {
            BackgroundColor3 = Library.OutlineColor,
            BorderSizePixel  = 0,
            Position         = UDim2.fromOffset(0, TitleBarH + WindowSize.Y.Offset),
            Size             = UDim2.new(1, 0, 0, 1),
            ZIndex           = 5,
            Parent           = RootFrame,
        })
        local FooterFrame = Library:Create('Frame', {
            BackgroundColor3 = Library.FooterColor,
            BorderColor3     = Library.AccentColor,
            BorderMode       = Enum.BorderMode.Inset,
            Position         = UDim2.fromOffset(0, TitleBarH + WindowSize.Y.Offset + 1),
            Size             = UDim2.new(1, 0, 0, FooterH - 1),
            ZIndex           = 4,
            Parent           = RootFrame,
        })
        Library:AddToRegistry(FooterFrame, { BorderColor3 = 'AccentColor' })

        -- 左端アクセントライン（RemoveHgLine = true で非表示）
        Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel  = 0,
            Size             = UDim2.new(0, 2, 1, 0),
            ZIndex           = 6,
            Visible          = not RemoveHgLine,
            Parent           = FooterFrame,
        })

        local FooterGrad = Library:Create('Frame', {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel  = 0,
            Position         = UDim2.new(0, RemoveHgLine and 0 or 2, 0, 0),
            Size             = UDim2.new(1, RemoveHgLine and 0 or -2, 1, 0),
            ZIndex           = 5,
            Parent           = FooterFrame,
        })
        Library:Create('UIGradient', {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.FooterColor)),
                ColorSequenceKeypoint.new(1, Library.FooterColor),
            }),
            Rotation = -90,
            Parent   = FooterGrad,
        })
        local iconOff = 5
        if FooterCfg.Icon and FooterCfg.Icon ~= 0 then
            Library:Create('ImageLabel', {
                BackgroundTransparency = 1,
                Position               = UDim2.new(0, 5, 0.5, -7),
                Size                   = UDim2.new(0, 14, 0, 14),
                Image                  = 'rbxassetid://' .. tostring(FooterCfg.Icon),
                ZIndex                 = 6,
                Parent                 = FooterGrad,
            })
            iconOff = 24
        end
        local FooterLabel = Library:Create('TextLabel', {
            BackgroundTransparency = 1,
            Position               = UDim2.new(0, iconOff, 0, 0),
            Size                   = UDim2.new(1, -(iconOff + 4), 1, 0),
            Font                   = Library.Font,
            RichText               = true,
            Text                   = FooterCfg.Text or '',
            TextColor3             = Library.FontColor,
            TextSize               = 12,
            TextXAlignment         = Enum.TextXAlignment.Left,
            TextStrokeTransparency = 0,
            ZIndex                 = 6,
            Parent                 = FooterGrad,
        })
        Library:ApplyTextStroke(FooterLabel)
        Library:AddToRegistry(FooterLabel, { TextColor3 = 'FontColor' })

        function Window:SetFooterText(T)  FooterLabel.Text = T end
        function Window:SetFooterIcon(id)
            local img = FooterGrad:FindFirstChildWhichIsA('ImageLabel')
            if img then img.Image = 'rbxassetid://' .. tostring(id) end
        end
    end

    function Window:SetWindowTitle(T) TitleLabel.Text = T end

    -- ----------------------------------------------------------
    --  AddTab
    -- ----------------------------------------------------------
    function Window:AddTab(IconOrName)
        local Tab = { Groupboxes = {}, Tabboxes = {} }
        TabCount = TabCount + 1
        local thisTabIndex = TabCount  -- このタブの番号を保存

        -- サイドバーボタン
        local TabBtn = Library:Create('TextButton', {
            BackgroundColor3 = Library.SidebarColor,
            BorderSizePixel  = 0,
            Size             = UDim2.new(1, 0, 0, TabBtnH),
            Text             = '',
            ZIndex           = 4,
            AutoButtonColor  = false,
            Parent           = TabButtonList,
        })
        Library:AddToRegistry(TabBtn, { BackgroundColor3 = 'SidebarColor' })

        -- 選択インジケーター（左端ライン）
        local BtnIndicator = Library:Create('Frame', {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel  = 0,
            Size             = UDim2.new(0, 3, 1, 0),
            Visible          = false,
            ZIndex           = 5,
            Parent           = TabBtn,
        })
        Library:AddToRegistry(BtnIndicator, { BackgroundColor3 = 'AccentColor' })

        -- アイコン or テキスト
        local isAsset  = type(IconOrName) == 'string'
                      and (IconOrName:match('^rbxassetid://') or IconOrName:match('^%d+$'))
        local assetId  = isAsset and (IconOrName:match('^rbxassetid://(.+)') or IconOrName) or nil
        local TabIcon  = nil

        if isAsset then
            TabIcon = Library:Create('ImageLabel', {
                BackgroundTransparency = 1,
                AnchorPoint            = Vector2.new(0.5, 0.5),
                Position               = UDim2.new(0.5, 0, 0.5, 0),
                Size                   = TabIconSize,
                Image                  = 'rbxassetid://' .. assetId,
                ImageColor3            = Library.TabIconInactive,  -- 初期はグレー
                ZIndex                 = 5,
                Parent                 = TabBtn,
            })
        else
            Library:CreateLabel({
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position    = UDim2.new(0.5, 0, 0.5, 0),
                Size        = UDim2.new(1, -4, 1, -4),
                TextSize    = 11,
                Text        = IconOrName,
                TextWrapped = true,
                ZIndex      = 5,
                Parent      = TabBtn,
            })
        end

        -- ホバー効果
        TabBtn.MouseEnter:Connect(function()
            if not BtnIndicator.Visible then
                TabBtn.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
            end
        end)
        TabBtn.MouseLeave:Connect(function()
            if not BtnIndicator.Visible then
                TabBtn.BackgroundColor3 = Library.SidebarColor
            end
        end)

        -- タブコンテンツフレーム
        local TabFrame = Library:Create('Frame', {
            Name                   = 'TabFrame',
            BackgroundTransparency = 1,
            Size                   = UDim2.new(1, 0, 1, 0),
            Visible                = false,   -- ← 初期は必ず非表示
            ZIndex                 = 2,
            Parent                 = TabContainer,
        })

        -- 左右スクロールフレーム
        local LeftSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1,
            BorderSizePixel        = 0,
            Position               = UDim2.new(0, 0, 0, 0),
            Size                   = UDim2.new(0.5, -6, 1, 0),
            CanvasSize             = UDim2.new(0, 0, 0, 0),
            BottomImage            = '',
            TopImage               = '',
            ScrollBarThickness     = 0,
            ZIndex                 = 2,
            Parent                 = TabFrame,
        })
        local RightSide = Library:Create('ScrollingFrame', {
            BackgroundTransparency = 1,
            BorderSizePixel        = 0,
            Position               = UDim2.new(0.5, 6, 0, 0),
            Size                   = UDim2.new(0.5, -6, 1, 0),
            CanvasSize             = UDim2.new(0, 0, 0, 0),
            BottomImage            = '',
            TopImage               = '',
            ScrollBarThickness     = 0,
            ZIndex                 = 2,
            Parent                 = TabFrame,
        })
        for _, Side in next, { LeftSide, RightSide } do
            Library:Create('UIListLayout', {
                Padding             = UDim.new(0, 8),
                FillDirection       = Enum.FillDirection.Vertical,
                SortOrder           = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Parent              = Side,
            })
            Side:WaitForChild('UIListLayout'):GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y)
            end)
        end

        -- ============================================================
        --  ShowTab / HideTab
        --  _TabList (配列) を使って全タブを確実に HideTab する
        --  Window.Tabs[key] は同じ文字列キーで上書きされる可能性があるため
        --  _TabList に push して配列で管理する
        -- ============================================================
        function Tab:ShowTab()
            -- 配列に入っている全タブを非表示
            for _, T in ipairs(Window._TabList) do
                T:HideTab()
            end
            BtnIndicator.Visible    = true
            TabFrame.Visible        = true
            TabBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
            Library.RegistryMap[TabBtn].Properties.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
            if TabIcon then TabIcon.ImageColor3 = Library.TabIconActive end
        end

        function Tab:HideTab()
            BtnIndicator.Visible    = false
            TabFrame.Visible        = false
            TabBtn.BackgroundColor3 = Library.SidebarColor
            Library.RegistryMap[TabBtn].Properties.BackgroundColor3 = 'SidebarColor'
            if TabIcon then TabIcon.ImageColor3 = Library.TabIconInactive end
        end

        function Tab:Hide(v)
            TabBtn.Visible = not v
            if v then Tab:HideTab() end
        end
        function Tab:SetLayoutOrder(P) TabBtn.LayoutOrder = P end

        -- AddGroupbox
        function Tab:AddGroupbox(Info)
            local Groupbox  = {}
            local contW     = math.floor((WindowSize.X.Offset - SidebarW - 16) / 2) - 12

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor,
                BorderColor3     = Library.OutlineColor,
                BorderMode       = Enum.BorderMode.Inset,
                Size             = UDim2.new(1, 0, 0, 40),
                ZIndex           = 2,
                Parent           = Info.Side == 1 and LeftSide or RightSide,
            })
            Library:AddToRegistry(BoxOuter, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3     = Color3.new(0, 0, 0),
                Size             = UDim2.new(1, -2, 1, -2),
                Position         = UDim2.new(0, 1, 0, 1),
                ZIndex           = 4,
                Parent           = BoxOuter,
            })
            Library:AddToRegistry(BoxInner, { BackgroundColor3 = 'MainColor' })

            -- 上部アクセントライン（RemoveHgLine = true で非表示）
            Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor,
                BorderSizePixel  = 0,
                Size             = UDim2.new(1, 0, 0, 2),
                ZIndex           = 5,
                Visible          = not RemoveHgLine,
                Parent           = BoxInner,
            })

            -- グループボックスタイトル
            Library:CreateLabel({
                Size           = UDim2.new(1, 0, 0, 18),
                Position       = UDim2.new(0, 6, 0, 2),
                TextSize       = 13,
                Text           = Info.Name,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex         = 5,
                Parent         = BoxInner,
            })

            -- コンテナ
            local Container = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Position               = UDim2.new(0, 6, 0, 22),
                Size                   = UDim2.new(1, -12, 1, -24),
                ZIndex                 = 1,
                Parent                 = BoxInner,
            })
            Library:Create('UIListLayout', {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder     = Enum.SortOrder.LayoutOrder,
                Parent        = Container,
            })

            function Groupbox:Resize()
                local Size = 0
                for _, E in next, Groupbox.Container:GetChildren() do
                    if not E:IsA('UIListLayout') and E.Visible then
                        Size = Size + E.Size.Y.Offset
                    end
                end
                BoxOuter.Size = UDim2.new(1, 0, 0, 24 + Size + 6)
            end

            Groupbox.Container     = Container
            Groupbox.ContainerWidth = contW
            setmetatable(Groupbox, BaseGroupbox)
            Groupbox:AddBlank(2)
            Groupbox:Resize()
            Tab.Groupboxes[Info.Name] = Groupbox
            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name)  return Tab:AddGroupbox({ Side = 1, Name = Name }) end
        function Tab:AddRightGroupbox(Name) return Tab:AddGroupbox({ Side = 2, Name = Name }) end

        -- AddTabbox
        function Tab:AddTabbox(Info)
            local Tabbox = { Tabs = {} }

            local BoxOuter = Library:Create('Frame', {
                BackgroundColor3 = Library.BackgroundColor,
                BorderColor3     = Library.OutlineColor,
                BorderMode       = Enum.BorderMode.Inset,
                Size             = UDim2.new(1, 0, 0, 0),
                ZIndex           = 2,
                Parent           = Info.Side == 1 and LeftSide or RightSide,
            })
            Library:AddToRegistry(BoxOuter, { BackgroundColor3 = 'BackgroundColor', BorderColor3 = 'OutlineColor' })

            local BoxInner = Library:Create('Frame', {
                BackgroundColor3 = Library.MainColor,
                BorderColor3     = Color3.new(0, 0, 0),
                Size             = UDim2.new(1, -2, 1, -2),
                Position         = UDim2.new(0, 1, 0, 1),
                ZIndex           = 4,
                Parent           = BoxOuter,
            })
            Library:AddToRegistry(BoxInner, { BackgroundColor3 = 'MainColor' })

            Library:Create('Frame', {
                BackgroundColor3 = Library.AccentColor,
                BorderSizePixel  = 0,
                Size             = UDim2.new(1, 0, 0, 2),
                ZIndex           = 10,
                Visible          = not RemoveHgLine,
                Parent           = BoxInner,
            })

            local TBButtons = Library:Create('Frame', {
                BackgroundTransparency = 1,
                Position               = UDim2.new(0, 0, 0, 1),
                Size                   = UDim2.new(1, 0, 0, 18),
                ZIndex                 = 5,
                Parent                 = BoxInner,
            })
            Library:Create('UIListLayout', {
                FillDirection       = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                SortOrder           = Enum.SortOrder.LayoutOrder,
                Parent              = TBButtons,
            })

            local TBTabCount = 0  -- タブボックス内のタブ数

            function Tabbox:AddTab(Name)
                local TBTab = {}
                TBTabCount  = TBTabCount + 1

                local Btn = Library:Create('Frame', {
                    BackgroundColor3 = Library.MainColor,
                    BorderColor3     = Color3.new(0, 0, 0),
                    Size             = UDim2.new(0.5, 0, 1, 0),
                    ZIndex           = 6,
                    Parent           = TBButtons,
                })
                Library:AddToRegistry(Btn, { BackgroundColor3 = 'MainColor' })
                Library:CreateLabel({
                    Size     = UDim2.new(1, 0, 1, 0),
                    TextSize = 14,
                    Text     = Name,
                    ZIndex   = 7,
                    Parent   = Btn,
                })
                local Block = Library:Create('Frame', {
                    BackgroundColor3 = Library.BackgroundColor,
                    BorderSizePixel  = 0,
                    Position         = UDim2.new(0, 0, 1, 0),
                    Size             = UDim2.new(1, 0, 0, 1),
                    Visible          = false,
                    ZIndex           = 9,
                    Parent           = Btn,
                })
                Library:AddToRegistry(Block, { BackgroundColor3 = 'BackgroundColor' })

                local Container = Library:Create('Frame', {
                    BackgroundTransparency = 1,
                    Position               = UDim2.new(0, 6, 0, 22),
                    Size                   = UDim2.new(1, -12, 1, -24),
                    ZIndex                 = 1,
                    Visible                = false,
                    Parent                 = BoxInner,
                })
                Library:Create('UIListLayout', {
                    FillDirection = Enum.FillDirection.Vertical,
                    SortOrder     = Enum.SortOrder.LayoutOrder,
                    Parent        = Container,
                })

                function TBTab:Show()
                    for _, T in next, Tabbox.Tabs do T:_Hide() end
                    Container.Visible        = true
                    Block.Visible            = true
                    Btn.BackgroundColor3     = Library.BackgroundColor
                    Library.RegistryMap[Btn].Properties.BackgroundColor3 = 'BackgroundColor'
                    TBTab:Resize()
                end
                function TBTab:_Hide()
                    Container.Visible    = false
                    Block.Visible        = false
                    Btn.BackgroundColor3 = Library.MainColor
                    Library.RegistryMap[Btn].Properties.BackgroundColor3 = 'MainColor'
                end
                function TBTab:Resize()
                    local cnt = 0
                    for _ in next, Tabbox.Tabs do cnt = cnt + 1 end
                    for _, B in next, TBButtons:GetChildren() do
                        if not B:IsA('UIListLayout') then
                            B.Size = UDim2.new(1 / cnt, 0, 1, 0)
                        end
                    end
                    if not Container.Visible then return end
                    local Size = 0
                    for _, E in next, TBTab.Container:GetChildren() do
                        if not E:IsA('UIListLayout') and E.Visible then
                            Size = Size + E.Size.Y.Offset
                        end
                    end
                    BoxOuter.Size = UDim2.new(1, 0, 0, 22 + Size + 4)
                end

                Btn.InputBegan:Connect(function(Input)
                    if Input.UserInputType == Enum.UserInputType.MouseButton1
                    and not Library:MouseIsOverOpenedFrame() then
                        TBTab:Show()
                        TBTab:Resize()
                    end
                end)

                TBTab.Container = Container
                Tabbox.Tabs[Name] = TBTab
                setmetatable(TBTab, BaseGroupbox)
                TBTab:AddBlank(3)
                TBTab:Resize()

                -- 最初のタブだけ自動表示（UIListLayout を除いた実際のタブ数で判定）
                if TBTabCount == 1 then
                    TBTab:Show()
                end

                return TBTab
            end

            Tab.Tabboxes[Info.Name or ''] = Tabbox
            return Tabbox
        end

        function Tab:AddLeftTabbox(Name)  return Tab:AddTabbox({ Name = Name, Side = 1 }) end
        function Tab:AddRightTabbox(Name) return Tab:AddTabbox({ Name = Name, Side = 2 }) end

        -- ボタンクリックでタブ切り替え
        TabBtn.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                Tab:ShowTab()
            end
        end)

        -- ============================================================
        --  最初のタブを自動選択
        --  バグ修正: TabCount で UIListLayout を含まない純粋なタブ数を管理
        -- ============================================================
        if thisTabIndex == 1 then
            Tab:ShowTab()
        end

        -- _TabList (配列) に追加することで ShowTab のループが確実に動く
        -- Window.Tabs[IconOrName] は後方互換のために残す（同名キーは上書きされるが
        -- 実際の HideTab ループは _TabList を使うので問題ない）
        table.insert(Window._TabList, Tab)
        Window.Tabs[IconOrName] = Tab
        return Tab
    end

    -- ----------------------------------------------------------
    --  Toggle（即時表示、フェードなし）
    -- ----------------------------------------------------------
    local Toggled = false

    function Library:Toggle()
        Toggled = not Toggled
        RootFrame.Visible = Toggled

        -- TargetHud 連動
        if Library.TargetHud.HideOnMinimized then
            for _, child in next, ScreenGui:GetChildren() do
                if child ~= RootFrame and child:IsA('Frame') and child.ZIndex == 50 then
                    child.Visible = Toggled
                end
            end
        end
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed)
        if type(Library.ToggleKeybind) == 'table' and Library.ToggleKeybind.Type == 'KeyPicker' then
            if Input.UserInputType == Enum.UserInputType.Keyboard
            and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end
        elseif Input.KeyCode == Enum.KeyCode.RightControl
        or    (Input.KeyCode == Enum.KeyCode.RightShift and not Processed) then
            task.spawn(Library.Toggle)
        end
    end))

    -- AutoShow: 即時表示
    if Config.AutoShow then
        RootFrame.Visible = true
        Toggled           = true
    end

    Window.Holder = RootFrame
    return Window
end

-- Player変更イベント
local function OnPlayerChange()
    local t = GetPlayersString()
    for _, V in next, Options do
        if V.Type == 'Dropdown' and V.SpecialType == 'Player' then
            V:SetValues(t)
        end
    end
end
Players.PlayerAdded:Connect(OnPlayerChange)
Players.PlayerRemoving:Connect(OnPlayerChange)

getgenv().Library = Library
return Library
