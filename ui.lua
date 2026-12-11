
local UI = {}

function UI.Start(S, Change, Unload, Save)
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")

    local player = Players.LocalPlayer
    local connections = {}
    local tweens = {}
    local alive = true

    local C = {
        BG = Color3.fromRGB(15, 15, 17),
        Side = Color3.fromRGB(21, 21, 25),
        Panel = Color3.fromRGB(20, 20, 24),
        Border = Color3.fromRGB(36, 36, 43),
        Row = Color3.fromRGB(27, 27, 33),
        Hover = Color3.fromRGB(38, 33, 46),
        Selected = Color3.fromRGB(40, 31, 51),
        Accent = Color3.fromRGB(164, 94, 232),
        Text = Color3.fromRGB(235, 235, 240),
        Muted = Color3.fromRGB(139, 139, 150),
        Off = Color3.fromRGB(49, 49, 58),
        White = Color3.fromRGB(250, 250, 252)
    }

    local W, H = 720, 370
    local activeInput
    local windowDrag
    local opened = false
    local visibilityVersion = 0
    local baseScale = 1

    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        connections[#connections + 1] = connection
        return connection
    end

    local function make(class, parent, properties)
        local object = Instance.new(class)

        for key, value in pairs(properties or {}) do
            object[key] = value
        end

        object.Parent = parent
        return object
    end

    local function round(object, radius)
        return make("UICorner", object, {
            CornerRadius = UDim.new(0, radius or 6)
        })
    end

    local function stroke(object, color, thickness)
        return make("UIStroke", object, {
            Color = color or C.Border,
            Thickness = thickness or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
    end

    local function animate(object, channel, properties, duration)
        local slots = tweens[object]

        if not slots then
            slots = {}
            tweens[object] = slots
        end

        if slots[channel] then
            slots[channel]:Cancel()
        end

        local tween = TweenService:Create(
            object,
            TweenInfo.new(
                duration or 0.15,
                Enum.EasingStyle.Quint,
                Enum.EasingDirection.Out
            ),
            properties
        )

        slots[channel] = tween
        tween:Play()

        return tween
    end

    local function frame(parent, x, y, w, h, color, radius)
        local object = make("Frame", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color or C.Panel,
            BorderSizePixel = 0
        })

        if radius then
            round(object, radius)
        end

        return object
    end

    local function text(parent, label, x, y, w, h, size, color)
        return make("TextLabel", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1,
            Text = label,
            TextColor3 = color or C.Text,
            TextSize = size or 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = Enum.Font.GothamMedium
        })
    end

    local function button(parent, label, x, y, w, h, color)
        local base = color or C.Row

        local b = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = base,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = label,
            TextColor3 = C.Text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium
        })

        round(b, 6)

        connect(b.MouseEnter, function()
            animate(b, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        connect(b.MouseLeave, function()
            animate(b, "hover", {
                BackgroundColor3 = base
            })
        end)

        connect(b.MouseButton1Down, function()
            animate(b, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.25)
            })
        end)

        connect(b.MouseButton1Up, function()
            animate(b, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        return b
    end

    local gui = make("ScreenGui", nil, {
        Name = "VioletV51",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })

    local parented = pcall(function()
        gui.Parent = game:GetService("CoreGui")
    end)

    if not parented then
        gui.Parent = player:WaitForChild("PlayerGui")
    end

    local main = make("CanvasGroup", gui, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(W, H),
        BackgroundColor3 = C.BG,
        BorderSizePixel = 0,
        GroupTransparency = 1
    })

    round(main, 10)
    stroke(main)

    local scale = make("UIScale", main, {
        Scale = 1
    })

    local side = frame(
        main, 8, 8, 126, H - 16,
        C.Side, 8
    )

    local logo = text(
        side, "violet",
        13, 10, 100, 32, 20
    )

    logo.Font = Enum.Font.GothamBold

    local header = text(
        main, "Combat",
        150, 9, 500, 36, 16
    )

    header.Font = Enum.Font.GothamBold
    header.Active = true

    local close = button(
        main, "×",
        W - 43, 13, 28, 28
    )

    close.TextSize = 19
    close.TextColor3 = C.Muted

    local function cancelInput()
        activeInput = nil
        windowDrag = nil
    end

    local function clampWindow()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize
        local size = Vector2.new(W, H) * baseScale

        local center = main.AbsolutePosition
            + main.AbsoluteSize * 0.5

        local half = size * 0.5

        main.Position = UDim2.fromOffset(
            math.clamp(
                center.X,
                half.X,
                math.max(half.X, view.X - half.X)
            ),
            math.clamp(
                center.Y,
                half.Y,
                math.max(half.Y, view.Y - half.Y)
            )
        )
    end

    local function updateScale()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize

        baseScale = math.max(
            0.05,
            math.min(
                1,
                (view.X - 24) / W,
                (view.Y - 24) / H
            )
        )

        scale.Scale = baseScale

        if opened then
            clampWindow()
        end
    end

    local cameraConnection

    local function bindCamera()
        if cameraConnection then
            cameraConnection:Disconnect()
            cameraConnection = nil
        end

        local camera = workspace.CurrentCamera

        if camera then
            cameraConnection =
                camera:GetPropertyChangedSignal(
                    "ViewportSize"
                ):Connect(updateScale)
        end

        updateScale()
    end

    connect(
        workspace:GetPropertyChangedSignal("CurrentCamera"),
        bindCamera
    )

    bindCamera()

    local pages = {}
    local tabs = {}
    local currentTab
    local openDropdown
    local picker

    local function closeDropdown()
        if openDropdown then
            openDropdown.Visible = false
            openDropdown = nil
        end
    end

    local function closePicker()
        if picker then
            picker.Visible = false
        end

        cancelInput()
    end

    local function setVisible(value)
        visibilityVersion += 1
        local version = visibilityVersion

        opened = value
        cancelInput()
        closeDropdown()
        closePicker()

        if value then
            S.MenuOpen = true
            gui.Enabled = true

            if main.GroupTransparency >= 0.99 then
                scale.Scale = baseScale * 0.96
            end

            animate(main, "visibility", {
                GroupTransparency = 0
            }, 0.22)

            animate(scale, "visibility", {
                Scale = baseScale
            }, 0.22)
        else
            Save()

            animate(main, "visibility", {
                GroupTransparency = 1
            }, 0.18)

            animate(scale, "visibility", {
                Scale = baseScale * 0.96
            }, 0.18)

            task.delay(0.18, function()
                if alive
                    and version == visibilityVersion
                    and not opened then

                    gui.Enabled = false
                    S.MenuOpen = false
                end
            end)
        end
    end

    connect(close.Activated, function()
        setVisible(false)
    end)

    local function selectTab(name)
        if currentTab == name then return end

        cancelInput()
        closeDropdown()
        closePicker()

        currentTab = name
        header.Text = name

        for key, page in pairs(pages) do
            local selected = key == name
            page.Visible = selected

            if selected then
                page.Position = UDim2.fromOffset(156, 52)

                animate(page, "position", {
                    Position = UDim2.fromOffset(150, 52)
                }, 0.18)
            end

            local tab = tabs[key]

            animate(tab.Button, "selection", {
                BackgroundColor3 =
                    selected and C.Selected or C.Side
            })

            animate(tab.Marker, "selection", {
                BackgroundTransparency =
                    selected and 0 or 1
            })

            animate(tab.Label, "selection", {
                TextColor3 =
                    selected and C.Text or C.Muted
            })
        end
    end

    local function page(name, index)
        local p = frame(
            main, 150, 52, 554, 302,
            C.BG
        )

        p.BackgroundTransparency = 1
        p.Visible = false

        local b = make("TextButton", side, {
            Position = UDim2.fromOffset(
                8, 53 + (index - 1) * 42
            ),
            Size = UDim2.fromOffset(110, 35),
            BackgroundColor3 = C.Side,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = ""
        })

        round(b, 6)

        local marker = frame(
            b, 4, 8, 3, 19,
            C.Accent, 2
        )

        marker.BackgroundTransparency = 1

        local label = text(
            b, name,
            16, 0, 86, 35, 12, C.Muted
        )

        pages[name] = p

        tabs[name] = {
            Button = b,
            Marker = marker,
            Label = label
        }

        connect(b.Activated, function()
            selectTab(name)
        end)

        connect(b.MouseEnter, function()
            if currentTab ~= name then
                animate(b, "selection", {
                    BackgroundColor3 = C.Hover
                })
            end
        end)

        connect(b.MouseLeave, function()
            if currentTab ~= name then
                animate(b, "selection", {
                    BackgroundColor3 = C.Side
                })
            end
        end)

        return p
    end

    local combat = page("Combat", 1)
    local visual = page("Visual", 2)
    local world = page("World", 3)

    local function panel(parent, label, x, y, w, h)
        local p = frame(
            parent, x, y, w, h,
            C.Panel, 8
        )

        stroke(p)

        text(
            p, label,
            13, 8, w - 26, 22,
            11, C.Muted
        )

        return p
    end

    local function toggle(parent, label, key, y, w)
        local b = button(
            parent, "",
            8, y, w - 16, 33,
            C.Panel
        )

        text(
            b, label,
            6, 0, w - 80, 33
        )

        local track = frame(
            b, w - 62, 7, 34, 19,
            C.Off, 10
        )

        local knob = frame(
            track, 3, 3, 13, 13,
            C.White, 7
        )

        local function refresh(animated)
            local color = S[key] and C.Accent or C.Off

            local position = UDim2.fromOffset(
                S[key] and 18 or 3,
                3
            )

            if animated then
                animate(track, "toggle", {
                    BackgroundColor3 = color
                })

                animate(knob, "toggle", {
                    Position = position
                })
            else
                track.BackgroundColor3 = color
                knob.Position = position
            end
        end

        connect(b.Activated, function()
            if Change(key, not S[key]) then
                refresh(true)
            end
        end)

        refresh(false)

        return b
    end

    local function pointerControl(object, callback)
        object.Active = true

        connect(object.InputBegan, function(input)
            if not opened then return end

            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then

                activeInput = {
                    Input = input,
                    Callback = callback
                }

                callback(input.Position)
            end
        end)
    end

    local function slider(
        parent, label, key,
        minimum, maximum, step, y, w
    )
        text(
            parent, label,
            14, y, w - 92, 20
        )

        local valueText = text(
            parent, "",
            w - 78, y, 64, 20,
            11, C.Muted
        )

        valueText.TextXAlignment =
            Enum.TextXAlignment.Right

        local track = frame(
            parent, 20, y + 32,
            w - 40, 5,
            C.Off, 3
        )

        local fill = make("Frame", track, {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.Accent,
            BorderSizePixel = 0
        })

        round(fill, 3)

        local knob = make("Frame", track, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(13, 13),
            BackgroundColor3 = C.White,
            BorderSizePixel = 0,
            ZIndex = 2
        })

        round(knob, 7)
        stroke(knob, C.Accent, 1.5)

        local hitbox = make("TextButton", parent, {
            Position = UDim2.fromOffset(
                12, y + 19
            ),
            Size = UDim2.fromOffset(
                w - 24, 30
            ),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 3
        })

        local function refresh()
            local value = S[key]

            local ratio = math.clamp(
                (value - minimum) / (maximum - minimum),
                0, 1
            )

            fill.Size = UDim2.fromScale(ratio, 1)
            knob.Position = UDim2.fromScale(ratio, 0.5)
            valueText.Text = tostring(value)
        end

        pointerControl(hitbox, function(position)
            local width = track.AbsoluteSize.X
            if width <= 0 then return end

            local ratio = math.clamp(
                (position.X - track.AbsolutePosition.X) / width,
                0, 1
            )

            local value = minimum + math.round(
                ratio * (maximum - minimum) / step
            ) * step

            Change(
                key,
                math.clamp(value, minimum, maximum)
            )

            refresh()
        end)

        connect(hitbox.MouseEnter, function()
            animate(knob, "hover", {
                Size = UDim2.fromOffset(16, 16)
            })
        end)

        connect(hitbox.MouseLeave, function()
            animate(knob, "hover", {
                Size = UDim2.fromOffset(13, 13)
            })
        end)

        refresh()
    end

    local function dropdown(parent, label, key, options, y, w)
        text(
            parent, label,
            14, y, w - 28, 20,
            11, C.Muted
        )

        local b = button(
            parent, "",
            12, y + 25, w - 24, 32
        )

        local selected = text(
            b, S[key],
            10, 0, w - 74, 32
        )

        text(
            b, "▾",
            w - 48, 0, 20, 32,
            13, C.Muted
        )

        local list = frame(
            parent, 12, y + 62,
            w - 24, #options * 29 + 8,
            C.Row, 6
        )

        list.ZIndex = 10
        list.Visible = false
        stroke(list)

        connect(b.Activated, function()
            local visible = not list.Visible

            closeDropdown()

            list.Visible = visible
            openDropdown = visible and list or nil
        end)

        for i, option in ipairs(options) do
            local item = button(
                list, option,
                4, 4 + (i - 1) * 29,
                w - 32, 27
            )

            item.ZIndex = 11

            connect(item.Activated, function()
                if Change(key, option) then
                    selected.Text = option
                end

                closeDropdown()
            end)
        end
    end

    local combatGeneral = panel(
        combat, "Mouse aimbot",
        0, 0, 271, 302
    )

    local combatSettings = panel(
        combat, "Settings",
        283, 0, 271, 302
    )

    toggle(
        combatGeneral,
        "Enabled",
        "AimEnabled",
        34, 271
    )

    toggle(
        combatGeneral,
        "No recoil",
        "NoRecoil",
        73, 271
    )

    dropdown(
        combatGeneral,
        "Target",
        "AimPart",
        {
            "Head",
            "UpperTorso",
            "LowerTorso",
            "Root"
        },
        112, 271
    )

    slider(
        combatSettings,
        "Sensitivity", "AimSensitivity",
        1, 100, 1, 38, 271
    )

    slider(
        combatSettings,
        "Smoothing", "MouseSmoothing",
        0, 100, 1, 108, 271
    )

    slider(
        combatSettings,
        "FOV", "AimFOV",
        50, 600, 10, 178, 271
    )

    local components = panel(
        visual, "Components",
        0, 0, 271, 302
    )

    local rendering = panel(
        visual, "Rendering",
        283, 0, 271, 302
    )

    toggle(components, "Enabled", "Enabled", 34, 271)
    toggle(components, "2D box", "Box2D", 73, 271)
    toggle(components, "3D box", "Box3D", 112, 271)
    toggle(components, "Skeleton", "Skeleton", 151, 271)
    toggle(components, "NPC ESP", "NPCESP", 190, 271)

    slider(
        rendering,
        "Distance", "Distance",
        100, 3000, 50, 38, 271
    )

    local colorButton = button(
        rendering, "",
        12, 110, 247, 38
    )

    text(
        colorButton, "ESP color",
        10, 0, 180, 38
    )

    local swatch = frame(
        colorButton, 204, 9, 30, 20,
        S.Color, 5
    )

    stroke(swatch)

    picker = frame(
        rendering, 5, 5, 261, 292,
        C.Panel, 7
    )

    picker.Visible = false
    picker.ZIndex = 20
    stroke(picker)

    text(
        picker, "ESP color",
        12, 7, 170, 26,
        12
    )

    local done = button(
        picker, "Done",
        198, 8, 51, 26
    )

    local sv = frame(
        picker, 12, 46, 210, 166,
        Color3.fromHSV(0, 1, 1), 5
    )

    sv.ClipsDescendants = true

    local whiteLayer = frame(
        sv, 0, 0, 210, 166,
        Color3.new(1, 1, 1), 5
    )

    make("UIGradient", whiteLayer, {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1)
        })
    })

    local blackLayer = frame(
        sv, 0, 0, 210, 166,
        Color3.new(0, 0, 0), 5
    )

    make("UIGradient", blackLayer, {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0)
        })
    })

    local svCursor = make("Frame", sv, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 5
    })

    round(svCursor, 6)
    stroke(svCursor, C.White, 2)

    local hueBar = frame(
        picker, 232, 46, 16, 166,
        C.White, 5
    )

    make("UIGradient", hueBar, {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(
                0, Color3.fromRGB(255, 0, 0)
            ),
            ColorSequenceKeypoint.new(
                1/6, Color3.fromRGB(255, 255, 0)
            ),
            ColorSequenceKeypoint.new(
                2/6, Color3.fromRGB(0, 255, 0)
            ),
            ColorSequenceKeypoint.new(
                3/6, Color3.fromRGB(0, 255, 255)
            ),
            ColorSequenceKeypoint.new(
                4/6, Color3.fromRGB(0, 0, 255)
            ),
            ColorSequenceKeypoint.new(
                5/6, Color3.fromRGB(255, 0, 255)
            ),
            ColorSequenceKeypoint.new(
                1, Color3.fromRGB(255, 0, 0)
            )
        })
    })

    local hueCursor = make("Frame", hueBar, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.fromOffset(20, 5),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(hueCursor, 3)
    stroke(hueCursor, C.BG)

    local preview = frame(
        picker, 12, 230, 42, 34,
        S.Color, 5
    )

    local hex = make("TextBox", picker, {
        Position = UDim2.fromOffset(64, 230),
        Size = UDim2.fromOffset(184, 34),
        BackgroundColor3 = C.Row,
        BorderSizePixel = 0,
        Text = "#" .. S.Color:ToHex(),
        TextColor3 = C.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = false
    })

    round(hex, 5)
    stroke(hex)

    local svInput = make("TextButton", sv, {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 8
    })

    local hueInput = make("TextButton", hueBar, {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 8
    })

    local hue, saturation, brightness = S.Color:ToHSV()

    local function refreshColor(apply)
        local color = Color3.fromHSV(
            hue,
            saturation,
            brightness
        )

        sv.BackgroundColor3 = Color3.fromHSV(
            hue, 1, 1
        )

        svCursor.Position = UDim2.fromScale(
            saturation,
            1 - brightness
        )

        hueCursor.Position = UDim2.fromScale(
            0.5, hue
        )

        preview.BackgroundColor3 = color
        swatch.BackgroundColor3 = color
        hex.Text = "#" .. string.upper(color:ToHex())

        if apply then
            Change("Color", color)
        end
    end

    pointerControl(svInput, function(position)
        local size = sv.AbsoluteSize

        if size.X <= 0 or size.Y <= 0 then
            return
        end

        saturation = math.clamp(
            (position.X - sv.AbsolutePosition.X) / size.X,
            0, 1
        )

        brightness = 1 - math.clamp(
            (position.Y - sv.AbsolutePosition.Y) / size.Y,
            0, 1
        )

        refreshColor(true)
    end)

    pointerControl(hueInput, function(position)
        local height = hueBar.AbsoluteSize.Y

        if height <= 0 then return end

        hue = math.clamp(
            (position.Y - hueBar.AbsolutePosition.Y) / height,
            0, 1
        )

        refreshColor(true)
    end)

    connect(hex.FocusLost, function()
        local value = hex.Text:gsub("#", ""):gsub("%s", "")

        if #value == 6 and value:match("^%x+$") then
            local ok, color = pcall(
                Color3.fromHex, value
            )

            if ok then
                hue, saturation, brightness =
                    color:ToHSV()

                refreshColor(true)
                return
            end
        end

        refreshColor(false)
    end)

    connect(colorButton.Activated, function()
        cancelInput()
        closeDropdown()

        hue, saturation, brightness = S.Color:ToHSV()

        refreshColor(false)

        picker.Visible = true
    end)

    connect(done.Activated, closePicker)

    panel(
        world, "Environment",
        0, 0, 554, 302
    )

    connect(header.InputBegan, function(input)
        if not opened then return end

        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            windowDrag = {
                Input = input,
                Start = input.Position,
                Center = main.AbsolutePosition
                    + main.AbsoluteSize * 0.5
            }
        end
    end)

    connect(UIS.InputChanged, function(input)
        local mouseMove =
            input.UserInputType == Enum.UserInputType.MouseMovement

        if activeInput then
            if mouseMove or input == activeInput.Input then
                activeInput.Callback(input.Position)
            end
        elseif windowDrag then
            if mouseMove or input == windowDrag.Input then
                local delta =
                    input.Position - windowDrag.Start

                main.Position = UDim2.fromOffset(
                    windowDrag.Center.X + delta.X,
                    windowDrag.Center.Y + delta.Y
                )

                clampWindow()
            end
        end
    end)

    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            cancelInput()
        end
    end)

    connect(UIS.WindowFocusReleased, cancelInput)

    connect(UIS.InputBegan, function(input, processed)
        if processed or UIS:GetFocusedTextBox() then
            return
        end

        if input.KeyCode == S.MenuKey then
            setVisible(not opened)
        elseif input.KeyCode == Enum.KeyCode.End then
            Unload()
        end
    end)

    local function destroy()
        if not alive then return end

        alive = false
        visibilityVersion += 1

        cancelInput()

        if cameraConnection then
            cameraConnection:Disconnect()
            cameraConnection = nil
        end

        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end

        for _, slots in pairs(tweens) do
            for _, tween in pairs(slots) do
                tween:Cancel()
            end
        end

        table.clear(connections)
        table.clear(tweens)

        gui:Destroy()
    end

    selectTab("Combat")
    setVisible(true)

    return {
        Destroy = destroy
    }
end

return UI
