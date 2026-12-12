local UI = {
    Version = "6.0.0"
}

function UI.Start(S, change, unload, saveSettings)
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Workspace = game:GetService("Workspace")

    local player = Players.LocalPlayer
    local connections = {}
    local refreshers = {}
    local alive = true

    local W, H = 700, 445

    local C = {
        bg = Color3.fromRGB(15, 15, 19),
        sidebar = Color3.fromRGB(19, 19, 24),
        panel = Color3.fromRGB(22, 22, 28),
        row = Color3.fromRGB(29, 29, 36),
        border = Color3.fromRGB(42, 42, 51),
        text = Color3.fromRGB(235, 235, 240),
        muted = Color3.fromRGB(132, 132, 145),
        accent = Color3.fromRGB(163, 92, 232),
        white = Color3.fromRGB(255, 255, 255)
    }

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

    local function stroke(object, color)
        return make("UIStroke", object, {
            Color = color or C.border,
            Thickness = 1
        })
    end

    local function tween(object, properties, duration)
        TweenService:Create(
            object,
            TweenInfo.new(
                duration or 0.15,
                Enum.EasingStyle.Quad,
                Enum.EasingDirection.Out
            ),
            properties
        ):Play()
    end

    local function frame(parent, x, y, w, h, color)
        return make("Frame", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color or C.panel,
            BorderSizePixel = 0
        })
    end

    local function text(parent, value, x, y, w, h, size, color, font)
        return make("TextLabel", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),

            BackgroundTransparency = 1,

            Text = value,
            TextColor3 = color or C.text,
            TextSize = size or 12,
            Font = font or Enum.Font.GothamMedium,

            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center
        })
    end

    local function button(parent, value, x, y, w, h, color)
        local object = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),

            BackgroundColor3 = color or C.row,
            BorderSizePixel = 0,
            AutoButtonColor = false,

            Text = value,
            TextColor3 = C.text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium
        })

        round(object, 6)

        return object
    end

    local gui = make("ScreenGui", nil, {
        Name = "VioletV60",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })

    local parented = pcall(function()
        gui.Parent = game:GetService("CoreGui")
    end)

    if not parented then
        gui.Parent = player:WaitForChild("PlayerGui")
    end

    local main = frame(gui, 0, 0, W, H, C.bg)

    round(main, 10)
    stroke(main)

    local scale = make("UIScale", main, {
        Scale = S.MenuScale or 1
    })

    local function viewport()
        local camera = Workspace.CurrentCamera

        return camera and camera.ViewportSize
            or Vector2.new(1920, 1080)
    end

    local function clampPosition(x, y)
        local view = viewport()

        local maxX = math.max(0, view.X - W * scale.Scale)
        local maxY = math.max(0, view.Y - H * scale.Scale)

        main.Position = UDim2.fromOffset(
            math.clamp(x, 0, maxX),
            math.clamp(y, 0, maxY)
        )
    end

    local function applyScale(value)
        local view = viewport()

        local fit = math.min(
            (view.X - 12) / W,
            (view.Y - 12) / H
        )

        scale.Scale = math.min(value, math.max(0.1, fit))

        clampPosition(
            main.Position.X.Offset,
            main.Position.Y.Offset
        )
    end

    applyScale(S.MenuScale or 1)

    local view = viewport()

    clampPosition(
        (view.X - W * scale.Scale) / 2,
        (view.Y - H * scale.Scale) / 2
    )

    local sidebar = frame(main, 8, 8, 126, H - 16, C.sidebar)
    round(sidebar, 8)

    text(
        sidebar,
        "violet",
        15, 12, 96, 30,
        21,
        C.text,
        Enum.Font.GothamBold
    )

    local heading = text(
        main,
        "Combat",
        150, 10, 480, 34,
        17,
        C.text,
        Enum.Font.GothamBold
    )

    local close = button(main, "×", W - 39, 12, 27, 27)
    close.TextSize = 20
    close.TextColor3 = C.muted

    local pages = {}
    local tabs = {}
    local currentPage

    local activeSlider
    local drag
    local resizing
    local openDropdown

    local function mouse()
        return UIS:GetMouseLocation()
    end

    local function cancelInput()
        activeSlider = nil
        drag = nil
        resizing = nil
    end

    local function setOpen(value)
        cancelInput()

        gui.Enabled = value

        change("MenuOpen", value)

        if not value then
            saveSettings()
        end
    end

    connect(close.Activated, function()
        setOpen(false)
    end)

    local function selectPage(name)
        currentPage = name
        heading.Text = name

        if openDropdown then
            openDropdown()
            openDropdown = nil
        end

        for pageName, page in pairs(pages) do
            page.Visible = pageName == name
        end

        for pageName, tab in pairs(tabs) do
            local selected = pageName == name

            tab.marker.Visible = selected

            tween(tab.button, {
                BackgroundColor3 =
                    selected and C.row or C.sidebar
            })

            tween(tab.label, {
                TextColor3 =
                    selected and C.text or C.muted
            })
        end
    end

    local function newPage(name, index)
        local page = frame(
            main,
            150, 56, 534, 373,
            C.bg
        )

        page.BackgroundTransparency = 1
        page.Visible = false

        pages[name] = page

        local tab = button(
            sidebar,
            "",
            8,
            62 + (index - 1) * 42,
            110,
            36,
            C.sidebar
        )

        local marker = frame(
            tab, 3, 8, 3, 20, C.accent
        )

        round(marker, 2)

        local label = text(
            tab,
            name,
            14, 0, 90, 36,
            12,
            C.muted
        )

        tabs[name] = {
            button = tab,
            marker = marker,
            label = label
        }

        connect(tab.Activated, function()
            selectPage(name)
        end)

        return page
    end

    local function section(parent, name, x, y, w, h)
        local panel = frame(parent, x, y, w, h, C.panel)

        round(panel, 8)
        stroke(panel)

        text(
            panel,
            name,
            12, 5, w - 24, 28,
            12,
            C.muted,
            Enum.Font.GothamBold
        )

        return panel
    end

    local function toggle(parent, name, key, x, y, w)
        local row = button(
            parent, "", x, y, w, 32, C.row
        )

        text(row, name, 10, 0, w - 58, 32, 12)

        local track = frame(
            row, w - 43, 8, 33, 16, C.border
        )

        round(track, 8)

        local dot = frame(
            track, 3, 3, 10, 10, C.white
        )

        round(dot, 5)

        local function refresh()
            local enabled = S[key] == true

            tween(track, {
                BackgroundColor3 =
                    enabled and C.accent or C.border
            })

            tween(dot, {
                Position = UDim2.fromOffset(
                    enabled and 20 or 3,
                    3
                )
            })
        end

        refreshers[#refreshers + 1] = refresh

        connect(row.Activated, function()
            change(key, not S[key])
            refresh()
        end)

        refresh()
    end

    local function slider(parent, name, key, x, y, w, min, max, step)
        local row = frame(
            parent, x, y, w, 56, C.row
        )

        round(row, 6)

        text(row, name, 10, 3, w - 75, 22, 12)

        local valueLabel = text(
            row,
            "",
            w - 68, 3, 58, 22,
            11,
            C.muted
        )

        valueLabel.TextXAlignment =
            Enum.TextXAlignment.Right

        local track = frame(
            row,
            12, 37, w - 24, 4,
            C.border
        )

        round(track, 2)

        local fill = make("Frame", track, {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.accent,
            BorderSizePixel = 0
        })

        round(fill, 2)

        local dot = make("Frame", track, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(8, 8),

            BackgroundColor3 = C.white,
            BorderSizePixel = 0
        })

        round(dot, 4)

        local hit = button(
            row,
            "",
            8, 25, w - 16, 28
        )

        hit.BackgroundTransparency = 1

        local function refresh()
            local value = S[key]

            local alpha = math.clamp(
                (value - min) / (max - min),
                0,
                1
            )

            fill.Size = UDim2.fromScale(alpha, 1)

            dot.Position =
                UDim2.fromScale(alpha, 0.5)

            valueLabel.Text = tostring(value)
        end

        local function update()
            local alpha = math.clamp(
                (mouse().X - track.AbsolutePosition.X)
                    / math.max(track.AbsoluteSize.X, 1),
                0,
                1
            )

            local value =
                min + alpha * (max - min)

            value = min + math.round(
                (value - min) / step
            ) * step

            value = math.clamp(value, min, max)

            change(key, value)
            refresh()
        end

        connect(hit.InputBegan, function(input)
            if input.UserInputType
                == Enum.UserInputType.MouseButton1 then

                activeSlider = update
                update()
            end
        end)

        refreshers[#refreshers + 1] = refresh
        refresh()
    end

    local function dropdown(parent, name, key, options, x, y, w)
        text(parent, name, x, y, w, 20, 12, C.muted)

        local control = button(
            parent, "", x, y + 24, w, 34
        )

        local selected = text(
            control,
            tostring(S[key]),
            10, 0, w - 42, 34,
            12
        )

        local arrow = text(
            control,
            "⌄",
            w - 30, 0, 20, 34,
            18,
            C.muted
        )

        arrow.TextXAlignment =
            Enum.TextXAlignment.Center

        local list = frame(
            parent,
            x,
            y + 62,
            w,
            #options * 30 + 8,
            C.row
        )

        list.ZIndex = 20
        list.Visible = false

        round(list, 6)
        stroke(list)

        local opened = false

        local function closeDropdown()
            opened = false
            list.Visible = false

            tween(arrow, {
                Rotation = 0
            })
        end

        connect(control.Activated, function()
            if opened then
                closeDropdown()
                openDropdown = nil
                return
            end

            if openDropdown then
                openDropdown()
            end

            opened = true
            list.Visible = true
            openDropdown = closeDropdown

            tween(arrow, {
                Rotation = 180
            })
        end)

        for i, value in ipairs(options) do
            local option = button(
                list,
                value,
                4,
                4 + (i - 1) * 30,
                w - 8,
                28,
                C.panel
            )

            option.ZIndex = 21

            connect(option.Activated, function()
                change(key, value)
                selected.Text = tostring(S[key])

                closeDropdown()
                openDropdown = nil
            end)
        end

        refreshers[#refreshers + 1] = function()
            selected.Text = tostring(S[key])
        end
    end

    local combatPage = newPage("Combat", 1)
    local visualPage = newPage("Visual", 2)
    local miscPage = newPage("Misc", 3)

    local aimPanel = section(
        combatPage,
        "Aimbot",
        0, 0, 261, 373
    )

    toggle(aimPanel, "Enabled", "AimEnabled", 8, 35, 245)
    toggle(aimPanel, "Show FOV", "ShowFOV", 8, 74, 245)
    toggle(aimPanel, "Target NPCs", "TargetNPCs", 8, 113, 245)

    dropdown(
        aimPanel,
        "Target part",
        "AimPart",
        {"Head", "UpperTorso", "LowerTorso", "Root"},
        12, 156, 237
    )

    local aimSettings = section(
        combatPage,
        "Settings",
        273, 0, 261, 373
    )

    slider(
        aimSettings,
        "Aim sensitivity",
        "AimSensitivity",
        8, 35, 245,
        1, 100, 1
    )

    slider(
        aimSettings,
        "Mouse smoothing",
        "MouseSmoothing",
        8, 100, 245,
        0, 100, 1
    )

    slider(
        aimSettings,
        "Field of view",
        "AimFOV",
        8, 165, 245,
        50, 600, 5
    )

    local visualOptions = section(
        visualPage,
        "ESP",
        0, 0, 261, 373
    )

    toggle(visualOptions, "Enabled", "Enabled", 8, 35, 245)
    toggle(visualOptions, "2D box", "Box2D", 8, 74, 245)
    toggle(visualOptions, "3D box", "Box3D", 8, 113, 245)
    toggle(visualOptions, "Skeleton", "Skeleton", 8, 152, 245)
    toggle(visualOptions, "Distance ESP", "DistanceESP", 8, 191, 245)

    local renderOptions = section(
        visualPage,
        "Rendering",
        273, 0, 261, 373
    )

    slider(
        renderOptions,
        "Maximum distance",
        "Distance",
        8, 35, 245,
        100, 3000, 50
    )

    local colorPanel = frame(
        renderOptions,
        8, 102, 245, 195,
        C.row
    )

    round(colorPanel, 6)

    text(
        colorPanel,
        "ESP color",
        10, 3, 160, 24, 12
    )

    local preview = frame(
        colorPanel,
        202, 8, 30, 16,
        S.Color
    )

    round(preview, 4)
    stroke(preview)

    local hue, saturation, brightness =
        S.Color:ToHSV()

    local sv = frame(
        colorPanel,
        10, 34, 199, 110,
        Color3.fromHSV(hue, 1, 1)
    )

    round(sv, 4)

    local whiteGradient = make("Frame", sv, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = C.white,
        BorderSizePixel = 0
    })

    make("UIGradient", whiteGradient, {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1)
        })
    })

    local blackGradient = make("Frame", sv, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0
    })

    make("UIGradient", blackGradient, {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0)
        })
    })

    local svDot = make("Frame", sv, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = C.white,
        BorderSizePixel = 0,
        ZIndex = 3
    })

    round(svDot, 4)
    stroke(svDot, C.bg)

    local hueBar = frame(
        colorPanel,
        218, 34, 14, 110,
        C.white
    )

    round(hueBar, 4)

    make("UIGradient", hueBar, {
        Rotation = 90,

        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
            ColorSequenceKeypoint.new(1/6, Color3.fromHSV(1/6, 1, 1)),
            ColorSequenceKeypoint.new(2/6, Color3.fromHSV(2/6, 1, 1)),
            ColorSequenceKeypoint.new(3/6, Color3.fromHSV(3/6, 1, 1)),
            ColorSequenceKeypoint.new(4/6, Color3.fromHSV(4/6, 1, 1)),
            ColorSequenceKeypoint.new(5/6, Color3.fromHSV(5/6, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1))
        })
    })

    local hueDot = make("Frame", hueBar, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(18, 3),
        BackgroundColor3 = C.white,
        BorderSizePixel = 0
    })

    round(hueDot, 2)

    local hex = make("TextBox", colorPanel, {
        Position = UDim2.fromOffset(10, 153),
        Size = UDim2.fromOffset(222, 30),

        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,

        TextColor3 = C.text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,

        ClearTextOnFocus = false
    })

    round(hex, 5)
    stroke(hex)

    local function refreshColor()
        preview.BackgroundColor3 = S.Color

        sv.BackgroundColor3 =
            Color3.fromHSV(hue, 1, 1)

        svDot.Position = UDim2.fromScale(
            saturation,
            1 - brightness
        )

        hueDot.Position =
            UDim2.fromScale(0.5, hue)

        hex.Text = string.format(
            "#%02X%02X%02X",
            math.round(S.Color.R * 255),
            math.round(S.Color.G * 255),
            math.round(S.Color.B * 255)
        )
    end

    local function applyColor()
        change(
            "Color",
            Color3.fromHSV(hue, saturation, brightness)
        )

        refreshColor()
    end

    local function updateSV()
        local position = sv.AbsolutePosition
        local size = sv.AbsoluteSize
        local point = mouse()

        saturation = math.clamp(
            (point.X - position.X) / math.max(size.X, 1),
            0,
            1
        )

        brightness = 1 - math.clamp(
            (point.Y - position.Y) / math.max(size.Y, 1),
            0,
            1
        )

        applyColor()
    end

    local function updateHue()
        hue = math.clamp(
            (mouse().Y - hueBar.AbsolutePosition.Y)
                / math.max(hueBar.AbsoluteSize.Y, 1),
            0,
            1
        )

        applyColor()
    end

    local svHit = button(sv, "", 0, 0, 199, 110)

    svHit.BackgroundTransparency = 1
    svHit.ZIndex = 5

    local hueHit = button(hueBar, "", 0, 0, 14, 110)

    hueHit.BackgroundTransparency = 1
    hueHit.ZIndex = 5

    connect(svHit.InputBegan, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton1 then

            activeSlider = updateSV
            updateSV()
        end
    end)

    connect(hueHit.InputBegan, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton1 then

            activeSlider = updateHue
            updateHue()
        end
    end)

    connect(hex.FocusLost, function()
        local value =
            hex.Text:gsub("#", ""):gsub("%s", "")

        if #value == 6
            and value:match("^%x%x%x%x%x%x$") then

            local color = Color3.fromRGB(
                tonumber(value:sub(1, 2), 16),
                tonumber(value:sub(3, 4), 16),
                tonumber(value:sub(5, 6), 16)
            )

            hue, saturation, brightness = color:ToHSV()

            change("Color", color)
        end

        refreshColor()
    end)

    refreshers[#refreshers + 1] = function()
        hue, saturation, brightness = S.Color:ToHSV()
        refreshColor()
    end

    refreshColor()

    local weaponPanel = section(
        miscPage,
        "Weapon settings",
        0, 0, 261, 373
    )

    toggle(
        weaponPanel,
        "No recoil",
        "NoRecoil",
        8, 35, 245
    )

    local menuPanel = section(
        miscPage,
        "Interface",
        273, 0, 261, 373
    )

    local saveButton = button(
        menuPanel,
        "Save settings",
        8, 35, 245, 32
    )

    connect(saveButton.Activated, function()
        local success = saveSettings()

        saveButton.Text =
            success and "Settings saved" or "Save unavailable"

        task.delay(1.5, function()
            if alive and saveButton.Parent then
                saveButton.Text = "Save settings"
            end
        end)
    end)

    local resetScale = button(
        menuPanel,
        "Reset menu size",
        8, 74, 245, 32
    )

    connect(resetScale.Activated, function()
        change("MenuScale", 1)
        applyScale(1)
    end)

    local unloadButton = button(
        menuPanel,
        "Unload Violet",
        8, 113, 245, 32
    )

    connect(unloadButton.Activated, unload)

    text(
        menuPanel,
        "RightShift  /  Toggle menu",
        12, 158, 237, 24, 11, C.muted
    )

    text(
        menuPanel,
        "End  /  Unload",
        12, 181, 237, 24, 11, C.muted
    )

    local dragSpot = button(
        main,
        "",
        145, 0, W - 190, 48
    )

    dragSpot.BackgroundTransparency = 1

    connect(dragSpot.InputBegan, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton1 then

            drag = {
                mouse = mouse(),

                position = Vector2.new(
                    main.Position.X.Offset,
                    main.Position.Y.Offset
                )
            }
        end
    end)

    local resize = button(
        main,
        "",
        W - 16, H - 16, 14, 14
    )

    resize.BackgroundTransparency = 1

    local grip = frame(
        resize,
        6, 6, 5, 5,
        C.muted
    )

    round(grip, 3)

    connect(resize.InputBegan, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton1 then

            resizing = {
                mouse = mouse(),
                scale = scale.Scale
            }
        end
    end)

    connect(UIS.InputChanged, function(input)
        if not alive
            or input.UserInputType
                ~= Enum.UserInputType.MouseMovement then

            return
        end

        if activeSlider then
            activeSlider()

        elseif drag then
            local delta = mouse() - drag.mouse

            clampPosition(
                drag.position.X + delta.X,
                drag.position.Y + delta.Y
            )

        elseif resizing then
            local delta = mouse() - resizing.mouse

            local adjustment = (
                delta.X / W + delta.Y / H
            ) * 0.5

            local value = math.clamp(
                resizing.scale + adjustment,
                0.65,
                1.65
            )

            change("MenuScale", value)
            applyScale(value)
        end
    end)

    connect(UIS.InputEnded, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton1 then

            cancelInput()
        end
    end)

    connect(UIS.WindowFocusReleased, cancelInput)

    connect(UIS.InputBegan, function(input, processed)
        if not alive then
            return
        end

        if UIS:GetFocusedTextBox() then
            return
        end

        if input.KeyCode == S.MenuKey then
            setOpen(not gui.Enabled)

        elseif input.KeyCode == Enum.KeyCode.End
            and not processed then

            unload()
        end
    end)

    local cameraConnection

    local function watchCamera()
        if cameraConnection then
            cameraConnection:Disconnect()
            cameraConnection = nil
        end

        local camera = Workspace.CurrentCamera

        if camera then
            cameraConnection =
                camera:GetPropertyChangedSignal("ViewportSize")
                :Connect(function()
                    applyScale(S.MenuScale or 1)
                end)
        end
    end

    connect(
        Workspace:GetPropertyChangedSignal("CurrentCamera"),
        watchCamera
    )

    watchCamera()

    local function refresh()
        for _, callback in ipairs(refreshers) do
            callback()
        end

        applyScale(S.MenuScale or 1)
    end

    selectPage("Combat")

    gui.Enabled = S.MenuOpen ~= false

    local function destroy()
        if not alive then
            return
        end

        alive = false

        cancelInput()

        if cameraConnection then
            cameraConnection:Disconnect()
        end

        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end

        table.clear(connections)
        table.clear(refreshers)

        gui:Destroy()
    end

    return {
        Version = UI.Version,
        Destroy = destroy,
        Refresh = refresh
    }
end

return UI
