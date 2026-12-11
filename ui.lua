
local UI = {}

function UI.Start(S, Change, GetCount, Unload, Save)
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local RunService = game:GetService("RunService")

    local player = Players.LocalPlayer
    local connections = {}
    local tweens = {}
    local alive = true

    local C = {
        BG = Color3.fromRGB(15, 15, 18),
        Side = Color3.fromRGB(20, 20, 24),
        Panel = Color3.fromRGB(19, 19, 23),
        Border = Color3.fromRGB(38, 38, 45),
        Row = Color3.fromRGB(27, 27, 33),
        Hover = Color3.fromRGB(39, 35, 47),
        Selected = Color3.fromRGB(38, 29, 49),
        Accent = Color3.fromRGB(163, 92, 232),
        Text = Color3.fromRGB(235, 235, 240),
        Muted = Color3.fromRGB(145, 145, 156),
        Off = Color3.fromRGB(52, 52, 61),
        White = Color3.fromRGB(250, 250, 252)
    }

    local W, H = 740, 400

    local function connect(signal, fn)
        local connection = signal:Connect(fn)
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

    local function stroke(object)
        return make("UIStroke", object, {
            Color = C.Border,
            Thickness = 1,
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
                duration or 0.16,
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
            BackgroundColor3 = color,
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
            Font = Enum.Font.GothamMedium,
            Active = false
        })
    end

    local function button(parent, label, x, y, w, h, color)
        local base = color or C.Row

        local object = make("TextButton", parent, {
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

        round(object, 6)

        connect(object.MouseEnter, function()
            animate(object, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        connect(object.MouseLeave, function()
            animate(object, "hover", {
                BackgroundColor3 = base
            })
        end)

        connect(object.MouseButton1Down, function()
            animate(object, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.28)
            })
        end)

        connect(object.MouseButton1Up, function()
            animate(object, "hover", {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        return object
    end

    local gui = make("ScreenGui", nil, {
        Name = "VioletV5",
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

    round(main, 11)
    stroke(main)

    local scale = make("UIScale", main, {
        Scale = 1
    })

    local function updateScale()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize

        scale.Scale = math.min(
            1,
            (view.X - 24) / W,
            (view.Y - 24) / H
        )

        scale.Scale = math.max(0.1, scale.Scale)
    end

    updateScale()

    local side = frame(
        main, 8, 8, 132, H - 16,
        C.Side, 8
    )

    local logo = text(
        side, "violet",
        14, 12, 104, 30, 20
    )

    logo.Font = Enum.Font.GothamBold

    local header = text(
        main, "Combat",
        156, 10, 480, 36, 17
    )

    header.Font = Enum.Font.GothamBold
    header.Active = true

    local close = button(
        main, "×",
        W - 44, 14, 28, 28
    )

    close.TextSize = 20
    close.TextColor3 = C.Muted

    local pages = {}
    local tabs = {}
    local currentTab
    local activeSlider
    local dragStart
    local opened = false
    local visibilityVersion = 0

    local function cancelInput()
        activeSlider = nil
        dragStart = nil
    end

    local function setVisible(value)
        visibilityVersion += 1
        local version = visibilityVersion

        opened = value
        cancelInput()

        if value then
            S.MenuOpen = true
            gui.Enabled = true
        else
            Save()
        end

        animate(main, "visibility", {
            GroupTransparency = value and 0 or 1
        }, 0.22)

        if not value then
            task.delay(0.22, function()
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
        currentTab = name
        header.Text = name

        for key, page in pairs(pages) do
            local selected = key == name
            page.Visible = selected

            if selected then
                page.Position = UDim2.fromOffset(164, 54)

                animate(page, "position", {
                    Position = UDim2.fromOffset(156, 54)
                }, 0.18)
            end

            local tab = tabs[key]

            animate(tab.Button, "selection", {
                BackgroundColor3 =
                    selected and C.Selected
                    or C.Side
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
            main, 156, 54, 568, H - 66,
            C.BG
        )

        p.BackgroundTransparency = 1
        p.Visible = false

        local b = make("TextButton", side, {
            Position = UDim2.fromOffset(
                8, 56 + (index - 1) * 42
            ),
            Size = UDim2.fromOffset(116, 36),
            BackgroundColor3 = C.Side,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = ""
        })

        round(b, 6)

        local marker = frame(
            b, 4, 8, 3, 20,
            C.Accent, 2
        )

        marker.BackgroundTransparency = 1

        local label = text(
            b, name,
            16, 0, 94, 36, 12, C.Muted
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

    local status = text(
        side, "0 tracked",
        14, H - 108, 104, 20,
        11, C.Muted
    )

    text(
        side, "Right Shift",
        14, H - 87, 104, 18,
        10, C.Muted
    )

    local unloadButton = button(
        side, "Unload",
        8, H - 54, 116, 28
    )

    unloadButton.TextColor3 =
        Color3.fromRGB(235, 119, 133)

    connect(unloadButton.Activated, Unload)

    local function panel(parent, label, x, y, w, h)
        local p = frame(
            parent, x, y, w, h,
            C.Panel, 8
        )

        stroke(p)

        text(
            p, label,
            12, 8, w - 24, 22,
            11, C.Muted
        )

        return p
    end

    local function toggle(parent, label, key, y, w)
        local b = button(
            parent, "",
            8, y, w - 16, 32,
            C.Panel
        )

        text(
            b, label,
            6, 0, w - 80, 32
        )

        local track = frame(
            b, w - 64, 7, 36, 18,
            C.Off, 9
        )

        local knob = frame(
            track, 3, 3, 12, 12,
            C.White, 6
        )

        local function refresh()
            animate(track, "toggle", {
                BackgroundColor3 =
                    S[key] and C.Accent or C.Off
            })

            animate(knob, "toggle", {
                Position = UDim2.fromOffset(
                    S[key] and 21 or 3,
                    3
                )
            })
        end

        connect(b.Activated, function()
            if Change(key, not S[key]) then
                refresh()
            end
        end)

        refresh()

        return b
    end

    local function slider(
        parent, label, minimum, maximum,
        step, y, w, getter, setter
    )
        text(parent, label, 14, y, w - 90, 18)

        local valueText = text(
            parent, "",
            w - 78, y, 64, 18,
            11, C.Muted
        )

        valueText.TextXAlignment =
            Enum.TextXAlignment.Right

        local track = frame(
            parent, 14, y + 28,
            w - 28, 4,
            C.Off, 2
        )

        local fill = make("Frame", track, {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.Accent,
            BorderSizePixel = 0
        })

        round(fill, 2)

        local grip = make("TextLabel", track, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(15, 15),
            BackgroundColor3 = C.White,
            BorderSizePixel = 0,
            Text = "⋮",
            TextSize = 11,
            TextColor3 = C.BG,
            Font = Enum.Font.GothamBold
        })

        round(grip, 5)

        local hitbox = make("TextButton", parent, {
            Position = UDim2.fromOffset(8, y + 18),
            Size = UDim2.fromOffset(w - 16, 24),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 3
        })

        local function refresh()
            local value = getter()

            local ratio = math.clamp(
                (value - minimum) / (maximum - minimum),
                0, 1
            )

            fill.Size = UDim2.fromScale(ratio, 1)
            grip.Position = UDim2.fromScale(ratio, 0.5)
            valueText.Text = tostring(value)
        end

        local function update(inputX)
            local width = track.AbsoluteSize.X

            if width <= 0 then return end

            local ratio = math.clamp(
                (inputX - track.AbsolutePosition.X) / width,
                0, 1
            )

            local value = minimum
                + math.round(
                    ratio * (maximum - minimum) / step
                ) * step

            setter(math.clamp(value, minimum, maximum))
            refresh()
        end

        connect(hitbox.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then

                activeSlider = {
                    Update = update,
                    Input = input
                }

                update(input.Position.X)
            end
        end)

        refresh()

        return refresh
    end

    local function settingSlider(
        parent, label, key,
        minimum, maximum, step, y, w
    )
        return slider(
            parent, label,
            minimum, maximum, step, y, w,
            function()
                return S[key]
            end,
            function(value)
                Change(key, value)
            end
        )
    end

    local openDropdown

    local function dropdown(
        parent, label, key,
        options, y, w, callback
    )
        text(
            parent, label,
            14, y, w - 28, 18,
            11, C.Muted
        )

        local b = button(
            parent, S[key] .. "  ▾",
            12, y + 22, w - 24, 30
        )

        local list = frame(
            parent, 12, y + 54,
            w - 24, #options * 29 + 8,
            C.Row, 6
        )

        list.ZIndex = 10
        list.Visible = false
        stroke(list)

        local function hideList()
            list.Visible = false

            if openDropdown == list then
                openDropdown = nil
            end
        end

        connect(b.Activated, function()
            local visible = not list.Visible

            if openDropdown then
                openDropdown.Visible = false
            end

            list.Visible = visible
            openDropdown = visible and list or nil
        end)

        for i, option in ipairs(options) do
            local item = button(
                list, option,
                4, 4 + (i - 1) * 29,
                w - 32, 27,
                C.Row
            )

            item.ZIndex = 11

            connect(item.Activated, function()
                if Change(key, option) then
                    b.Text = option .. "  ▾"

                    if callback then
                        callback(option)
                    end
                end

                hideList()
            end)
        end

        return hideList
    end

    local general = panel(
        combat, "General",
        0, 0, 278, 328
    )

    local methods = panel(
        combat, "Settings",
        290, 0, 278, 328
    )

    toggle(general, "Enabled", "AimEnabled", 36, 278)
    toggle(general, "No recoil", "NoRecoil", 72, 278)

    local mouseOptions = frame(
        methods, 0, 32, 278, 290,
        C.Panel
    )

    local memoryOptions = frame(
        methods, 0, 32, 278, 290,
        C.Panel
    )

    mouseOptions.BackgroundTransparency = 1
    memoryOptions.BackgroundTransparency = 1

    local function refreshMode()
        mouseOptions.Visible = S.AimMode == "Mouse"
        memoryOptions.Visible = S.AimMode == "Memory"
    end

    dropdown(
        general, "Mode", "AimMode",
        {"Mouse", "Memory"},
        116, 278, refreshMode
    )

    dropdown(
        general, "Target", "AimPart",
        {"Head", "UpperTorso", "LowerTorso", "Root"},
        220, 278
    )

    settingSlider(
        mouseOptions,
        "Sensitivity", "AimSensitivity",
        1, 100, 1, 8, 278
    )

    settingSlider(
        mouseOptions,
        "Smoothing", "MouseSmoothing",
        0, 100, 1, 68, 278
    )

    settingSlider(
        mouseOptions,
        "FOV", "AimFOV",
        50, 600, 10, 128, 278
    )

    dropdown(
        memoryOptions,
        "Method", "MemoryMethod",
        {"CFrame", "Focus"},
        132, 278
    )

    settingSlider(
        memoryOptions,
        "Smoothing", "MemorySmoothing",
        0, 100, 1, 8, 278
    )

    settingSlider(
        memoryOptions,
        "FOV", "AimFOV",
        50, 600, 10, 68, 278
    )

    text(
        methods, "Hold RMB",
        14, 296, 250, 20,
        11, C.Muted
    )

    refreshMode()

    local components = panel(
        visual, "Components",
        0, 0, 278, 328
    )

    local rendering = panel(
        visual, "Rendering",
        290, 0, 278, 328
    )

    toggle(components, "Enabled", "Enabled", 36, 278)
    toggle(components, "2D box", "Box2D", 73, 278)
    toggle(components, "3D box", "Box3D", 110, 278)
    toggle(components, "Skeleton", "Skeleton", 147, 278)
    toggle(components, "Outline chams", "Chams", 184, 278)
    toggle(components, "NPC ESP", "NPCESP", 221, 278)

    settingSlider(
        rendering,
        "Distance", "Distance",
        100, 3000, 50, 36, 278
    )

    local picker
    local swatches = {}

    local function updateSwatches()
        for key, swatch in pairs(swatches) do
            swatch.BackgroundColor3 = S[key]
        end
    end

    local function openPicker(label, key)
        if picker then
            picker:Destroy()
            picker = nil
        end

        picker = frame(
            rendering, 8, 8,
            262, 312,
            C.Panel, 8
        )

        picker.ZIndex = 20
        stroke(picker)

        text(
            picker, label,
            12, 8, 180, 28,
            13
        ).ZIndex = 21

        local done = button(
            picker, "Done",
            196, 10, 54, 26
        )

        done.ZIndex = 21

        local preview = frame(
            picker, 12, 46, 238, 42,
            S[key], 6
        )

        preview.ZIndex = 21

        local hex = text(
            picker, "#" .. S[key]:ToHex(),
            12, 92, 238, 20,
            11, C.Muted
        )

        hex.ZIndex = 21

        local h, s, v = S[key]:ToHSV()

        local hsv = {
            math.round(h * 360),
            math.round(s * 100),
            math.round(v * 100)
        }

        local function updateColor(index, value)
            hsv[index] = value

            local color = Color3.fromHSV(
                hsv[1] / 360,
                hsv[2] / 100,
                hsv[3] / 100
            )

            Change(key, color)

            preview.BackgroundColor3 = color
            hex.Text = "#" .. color:ToHex()

            updateSwatches()
        end

        local labels = {
            "Hue",
            "Saturation",
            "Brightness"
        }

        for i, name in ipairs(labels) do
            local index = i

            slider(
                picker,
                name,
                0,
                i == 1 and 360 or 100,
                1,
                118 + (i - 1) * 58,
                262,
                function()
                    return hsv[index]
                end,
                function(value)
                    updateColor(index, value)
                end
            )
        end

        for _, object in ipairs(picker:GetDescendants()) do
            if object:IsA("GuiObject") then
                object.ZIndex = math.max(
                    object.ZIndex + 20,
                    21
                )
            end
        end

        connect(done.Activated, function()
            cancelInput()

            if picker then
                picker:Destroy()
                picker = nil
            end
        end)
    end

    local function colorButton(label, key, y)
        local b = button(
            rendering, "",
            12, y, 254, 38
        )

        text(
            b, label,
            10, 0, 172, 38
        )

        local swatch = frame(
            b, 206, 9, 36, 20,
            S[key], 4
        )

        stroke(swatch)
        swatches[key] = swatch

        connect(b.Activated, function()
            openPicker(label, key)
        end)
    end

    colorButton("ESP color", "Color", 102)
    colorButton("Chams color", "ChamsColor", 148)

    local worldPanel = panel(
        world, "Environment",
        0, 0, 568, 328
    )

    local function clampWindow()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize
        local size = main.AbsoluteSize
        local position = main.AbsolutePosition + size * 0.5

        local x = math.clamp(
            position.X,
            size.X * 0.5,
            math.max(size.X * 0.5, view.X - size.X * 0.5)
        )

        local y = math.clamp(
            position.Y,
            size.Y * 0.5,
            math.max(size.Y * 0.5, view.Y - size.Y * 0.5)
        )

        main.Position = UDim2.fromOffset(x, y)
    end

    connect(header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragStart = {
                Input = input,
                Position = input.Position,
                Center = main.AbsolutePosition
                    + main.AbsoluteSize * 0.5
            }
        end
    end)

    connect(UIS.InputChanged, function(input)
        local mouseMove =
            input.UserInputType == Enum.UserInputType.MouseMovement

        if activeSlider then
            if mouseMove or input == activeSlider.Input then
                activeSlider.Update(input.Position.X)
            end
        elseif dragStart then
            if mouseMove or input == dragStart.Input then
                local delta =
                    input.Position - dragStart.Position

                main.Position = UDim2.fromOffset(
                    dragStart.Center.X + delta.X,
                    dragStart.Center.Y + delta.Y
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
        if processed then return end

        if input.KeyCode == S.MenuKey then
            setVisible(not opened)
        end
    end)

    local previousViewport
    local elapsed = 0

    connect(RunService.Heartbeat, function(dt)
        elapsed += dt

        if elapsed < 0.25 then return end
        elapsed = 0

        if gui.Enabled then
            status.Text = tostring(GetCount()) .. " tracked"
        end

        local camera = workspace.CurrentCamera

        if camera
            and camera.ViewportSize ~= previousViewport then

            previousViewport = camera.ViewportSize

            updateScale()
            clampWindow()
        end
    end)

    local function destroy()
        if not alive then return end

        alive = false
        visibilityVersion += 1

        cancelInput()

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
