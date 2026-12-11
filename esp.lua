local UI = {}

function UI.Start(S, Change, Unload, Save)
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")

    local connections = {}
    local tweens = {}
    local alive = true
    local opened = false
    local visibilityVersion = 0
    local activeInput
    local drag
    local currentTab
    local openDropdown
    local picker
    local baseScale = 1

    local W, H = 700, 380

    local C = {
        BG = Color3.fromRGB(15, 15, 18),
        Side = Color3.fromRGB(20, 20, 24),
        Panel = Color3.fromRGB(19, 19, 23),
        Row = Color3.fromRGB(27, 27, 33),
        Border = Color3.fromRGB(36, 36, 44),
        Hover = Color3.fromRGB(38, 32, 46),
        Selected = Color3.fromRGB(40, 30, 52),
        Accent = Color3.fromRGB(164, 94, 232),
        Text = Color3.fromRGB(235, 235, 240),
        Muted = Color3.fromRGB(140, 140, 150),
        Off = Color3.fromRGB(49, 49, 58),
        White = Color3.fromRGB(250, 250, 252)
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

    local function stroke(object, color, thickness)
        return make("UIStroke", object, {
            Color = color or C.Border,
            Thickness = thickness or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
    end

    local function animate(object, properties, duration)
        if tweens[object] then
            tweens[object]:Cancel()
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

        tweens[object] = tween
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
            TextSize = size or 12,
            TextColor3 = color or C.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = Enum.Font.GothamMedium
        })
    end

    local function button(parent, label, x, y, w, h, color)
        local base = color or C.Row

        local object = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = base,
            BorderSizePixel = 0,
            Text = label,
            TextSize = 12,
            TextColor3 = C.Text,
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false
        })

        round(object, 6)

        connect(object.MouseEnter, function()
            animate(object, {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        connect(object.MouseLeave, function()
            animate(object, {
                BackgroundColor3 = base
            })
        end)

        connect(object.MouseButton1Down, function()
            animate(object, {
                BackgroundColor3 = base:Lerp(C.Accent, 0.22)
            })
        end)

        connect(object.MouseButton1Up, function()
            animate(object, {
                BackgroundColor3 = base:Lerp(C.Accent, 0.12)
            })
        end)

        return object
    end

    local gui = make("ScreenGui", nil, {
        Name = "VioletV52",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = false
    })

    local parented = pcall(function()
        gui.Parent = game:GetService("CoreGui")
    end)

    if not parented then
        gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end

    local main = make("CanvasGroup", gui, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Visible = false
    })

    local shell = frame(main, 0, 0, W, H, C.BG, 11)
    shell.ClipsDescendants = true

    local scale = make("UIScale", main, {
        Scale = 1
    })

    local side = frame(
        shell, 8, 8, 126, H - 16, C.Side, 8
    )

    local logo = text(side, "violet", 13, 10, 100, 32, 20)
    logo.Font = Enum.Font.GothamBold

    local header = text(shell, "Combat", 150, 8, 490, 36, 16)
    header.Font = Enum.Font.GothamBold
    header.Active = true

    local close = button(shell, "×", W - 42, 13, 28, 28)
    close.TextSize = 19
    close.TextColor3 = C.Muted

    local function cancelInput()
        activeInput = nil
        drag = nil
    end

    local function closeDropdown()
        if openDropdown then
            local callback = openDropdown
            openDropdown = nil
            callback()
        end
    end

    local function closePicker()
        if picker then
            picker.Visible = false
        end

        activeInput = nil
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
            main.Visible = true

            if main.GroupTransparency >= 0.99 then
                scale.Scale = baseScale * 0.96
            end

            animate(main, {
                GroupTransparency = 0
            }, 0.22)

            animate(scale, {
                Scale = baseScale
            }, 0.22)
        else
            Save()

            animate(main, {
                GroupTransparency = 1
            }, 0.18)

            animate(scale, {
                Scale = baseScale * 0.96
            }, 0.18)

            task.delay(0.18, function()
                if alive
                    and version == visibilityVersion
                    and not opened then

                    main.Visible = false
                    gui.Enabled = false
                    S.MenuOpen = false
                end
            end)
        end
    end

    connect(close.Activated, function()
        setVisible(false)
    end)

    local function clampWindow()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize
        local half = Vector2.new(W, H) * baseScale * 0.5
        local center = main.AbsolutePosition + main.AbsoluteSize * 0.5

        main.Position = UDim2.fromOffset(
            math.clamp(center.X, half.X, math.max(half.X, view.X - half.X)),
            math.clamp(center.Y, half.Y, math.max(half.Y, view.Y - half.Y))
        )
    end

    local function updateScale()
        local camera = workspace.CurrentCamera
        if not camera then return end

        local view = camera.ViewportSize

        baseScale = math.max(
            0.05,
            math.min(1, (view.X - 24) / W, (view.Y - 24) / H)
        )

        if tweens[scale] then
            tweens[scale]:Cancel()
        end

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
            cameraConnection = camera:GetPropertyChangedSignal(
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

    local function selectTab(name)
        if currentTab == name then return end

        closeDropdown()
        closePicker()
        cancelInput()

        currentTab = name
        header.Text = name

        for key, page in pairs(pages) do
            local selected = key == name
            page.Visible = selected

            if selected then
                page.Position = UDim2.fromOffset(155, 51)

                animate(page, {
                    Position = UDim2.fromOffset(150, 51)
                }, 0.18)
            end

            local tab = tabs[key]

            animate(tab.Button, {
                BackgroundColor3 = selected and C.Selected or C.Side
            })

            animate(tab.Marker, {
                BackgroundTransparency = selected and 0 or 1
            })

            animate(tab.Label, {
                TextColor3 = selected and C.Text or C.Muted
            })
        end
    end

    local function page(name, index)
        local p = frame(shell, 150, 51, 534, 313, C.BG)
        p.BackgroundTransparency = 1
        p.Visible = false

        local b = make("TextButton", side, {
            Position = UDim2.fromOffset(8, 53 + (index - 1) * 42),
            Size = UDim2.fromOffset(110, 35),
            BackgroundColor3 = C.Side,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = ""
        })

        round(b, 6)

        local marker = frame(b, 4, 8, 3, 19, C.Accent, 2)
        marker.BackgroundTransparency = 1

        local label = text(b, name, 16, 0, 86, 35, 12, C.Muted)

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
                animate(b, {BackgroundColor3 = C.Hover})
            end
        end)

        connect(b.MouseLeave, function()
            if currentTab ~= name then
                animate(b, {BackgroundColor3 = C.Side})
            end
        end)

        return p
    end

    local combat = page("Combat", 1)
    local visual = page("Visual", 2)
    local misc = page("Misc", 3)

    local function panel(parent, label, x, y, w, h)
        local p = frame(parent, x, y, w, h, C.Panel, 8)
        stroke(p)

        text(p, label, 14, 8, w - 28, 22, 12, C.Muted)

        return p
    end

    local function toggle(parent, label, key, x, y, w)
        local b = button(parent, "", x, y, w, 33, C.Panel)

        text(b, label, 7, 0, w - 60, 33)

        local track = frame(b, w - 43, 7, 34, 19, C.Off, 10)
        local knob = frame(track, 3, 3, 13, 13, C.White, 7)

        local function refresh(animated)
            local color = S[key] and C.Accent or C.Off
            local position = UDim2.fromOffset(S[key] and 18 or 3, 3)

            if animated then
                animate(track, {BackgroundColor3 = color})
                animate(knob, {Position = position})
            else
                track.BackgroundColor3 = color
                knob.Position = position
            end
        end

        connect(b.Activated, function()
            if opened and Change(key, not S[key]) then
                refresh(true)
            end
        end)

        refresh(false)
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

    local function slider(parent, label, key, minimum, maximum, step, x, y, w)
        text(parent, label, x, y, w - 60, 20)

        local valueText = text(
            parent, "", x + w - 55, y, 55, 20, 11, C.Muted
        )

        valueText.TextXAlignment = Enum.TextXAlignment.Right

        local track = frame(parent, x + 7, y + 31, w - 14, 5, C.Off, 3)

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
            Position = UDim2.fromOffset(x, y + 19),
            Size = UDim2.fromOffset(w, 28),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 3
        })

        local function refresh()
            local value = S[key]
            local ratio = math.clamp(
                (value - minimum) / (maximum - minimum), 0, 1
            )

            fill.Size = UDim2.fromScale(ratio, 1)
            knob.Position = UDim2.fromScale(ratio, 0.5)
            valueText.Text = tostring(value)
        end

        pointerControl(hitbox, function(position)
            local width = track.AbsoluteSize.X
            if width <= 0 then return end

            local ratio = math.clamp(
                (position.X - track.AbsolutePosition.X) / width, 0, 1
            )

            local value = minimum + math.round(
                ratio * (maximum - minimum) / step
            ) * step

            Change(key, math.clamp(value, minimum, maximum))
            refresh()
        end)

        connect(hitbox.MouseEnter, function()
            animate(knob, {Size = UDim2.fromOffset(16, 16)})
        end)

        connect(hitbox.MouseLeave, function()
            animate(knob, {Size = UDim2.fromOffset(13, 13)})
        end)

        refresh()
    end

    local function dropdown(parent, label, key, options, x, y, w)
        text(parent, label, x, y, w, 20, 11, C.Muted)

        local b = button(parent, "", x, y + 24, w, 34)

        local selected = text(b, S[key], 11, 0, w - 42, 34)

        local arrow = make("TextLabel", b, {
            Position = UDim2.fromOffset(w - 31, 0),
            Size = UDim2.fromOffset(25, 34),
            BackgroundTransparency = 1,
            Text = "⌄",
            TextColor3 = C.Muted,
            TextSize = 17,
            Font = Enum.Font.GothamBold
        })

        local border = stroke(b)

        local list = frame(
            parent, x, y + 63, w, 0, C.Row, 7
        )

        list.Visible = false
        list.ClipsDescendants = true
        list.ZIndex = 20

        stroke(list)

        local expanded = false
        local version = 0
        local items = {}

        local function refresh()
            selected.Text = S[key]

            for option, item in pairs(items) do
                local active = option == S[key]

                item.Label.TextColor3 = active and C.Accent or C.Text
                item.Check.Visible = active
                item.Button.BackgroundColor3 = active and C.Selected or C.Row
            end
        end

        local function collapse()
            version += 1
            local token = version

            expanded = false

            animate(arrow, {Rotation = 0, TextColor3 = C.Muted})
            animate(border, {Color = C.Border})

            animate(list, {
                Size = UDim2.fromOffset(w, 0)
            }, 0.14)

            task.delay(0.14, function()
                if alive and version == token and not expanded then
                    list.Visible = false
                end
            end)
        end

        connect(b.Activated, function()
            if expanded then
                closeDropdown()
                return
            end

            closeDropdown()

            version += 1
            expanded = true
            list.Visible = true
            openDropdown = collapse

            refresh()

            animate(arrow, {
                Rotation = 180,
                TextColor3 = C.Accent
            })

            animate(border, {Color = C.Accent})

            animate(list, {
                Size = UDim2.fromOffset(w, #options * 30 + 8)
            }, 0.18)
        end)

        for i, option in ipairs(options) do
            local item = make("TextButton", list, {
                Position = UDim2.fromOffset(4, 4 + (i - 1) * 30),
                Size = UDim2.fromOffset(w - 8, 28),
                BackgroundColor3 = C.Row,
                BorderSizePixel = 0,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 21
            })

            round(item, 5)

            local itemLabel = text(item, option, 10, 0, w - 48, 28)
            itemLabel.ZIndex = 22

            local check = text(item, "✓", w - 35, 0, 20, 28, 12, C.Accent)
            check.ZIndex = 22

            items[option] = {
                Button = item,
                Label = itemLabel,
                Check = check
            }

            connect(item.MouseEnter, function()
                animate(item, {BackgroundColor3 = C.Hover})
            end)

            connect(item.MouseLeave, function()
                animate(item, {
                    BackgroundColor3 = S[key] == option and C.Selected or C.Row
                })
            end)

            connect(item.Activated, function()
                Change(key, option)
                refresh()
                closeDropdown()
            end)
        end

        refresh()
    end

    local aimbot = panel(combat, "Aimbot", 0, 0, 534, 313)

    toggle(aimbot, "Enabled", "AimEnabled", 8, 35, 250)
    toggle(aimbot, "Show FOV", "ShowFOV", 8, 74, 250)

    dropdown(
        aimbot, "Target", "AimPart",
        {"Head", "UpperTorso", "LowerTorso", "Root"},
        15, 118, 236
    )

    slider(
        aimbot, "Sensitivity", "AimSensitivity",
        1, 100, 1, 284, 38, 234
    )

    slider(
        aimbot, "Smoothing", "MouseSmoothing",
        0, 100, 1, 284, 108, 234
    )

    slider(
        aimbot, "FOV radius", "AimFOV",
        50, 600, 10, 284, 178, 234
    )

    local components = panel(visual, "Components", 0, 0, 261, 313)
    local rendering = panel(visual, "Rendering", 273, 0, 261, 313)

    toggle(components, "Enabled", "Enabled", 8, 34, 245)
    toggle(components, "2D box", "Box2D", 8, 73, 245)
    toggle(components, "3D box", "Box3D", 8, 112, 245)
    toggle(components, "Skeleton", "Skeleton", 8, 151, 245)
    toggle(components, "NPC ESP", "NPCESP", 8, 190, 245)

    slider(
        rendering, "Distance", "Distance",
        100, 3000, 50, 14, 38, 233
    )

    local colorButton = button(rendering, "", 12, 109, 237, 38)

    text(colorButton, "ESP color", 10, 0, 174, 38)

    local swatch = frame(
        colorButton, 195, 9, 30, 20, S.Color, 5
    )

    stroke(swatch)

    picker = frame(rendering, 5, 5, 251, 303, C.Panel, 8)
    picker.Visible = false
    picker.ZIndex = 20

    stroke(picker)

    text(picker, "ESP color", 12, 8, 160, 26)

    local done = button(picker, "Done", 188, 8, 51, 26)

    local sv = frame(
        picker, 12, 46, 200, 174,
        Color3.fromHSV(0, 1, 1), 5
    )

    local white = make("Frame", sv, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0
    })

    round(white, 5)

    make("UIGradient", white, {
        Transparency = NumberSequence.new(0, 1)
    })

    local black = make("Frame", sv, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0
    })

    round(black, 5)

    make("UIGradient", black, {
        Rotation = 90,
        Transparency = NumberSequence.new(1, 0)
    })

    local cursor = make("Frame", sv, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(11, 11),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(cursor, 6)
    stroke(cursor, C.White, 2)

    local hueBar = frame(picker, 222, 46, 16, 174, C.White, 5)

    local hueColors = {}

    for i = 0, 6 do
        hueColors[#hueColors + 1] = ColorSequenceKeypoint.new(
            i / 6,
            Color3.fromHSV(i / 6, 1, 1)
        )
    end

    make("UIGradient", hueBar, {
        Rotation = 90,
        Color = ColorSequence.new(hueColors)
    })

    local hueCursor = make("Frame", hueBar, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(20, 5),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(hueCursor, 3)
    stroke(hueCursor, C.BG)

    local preview = frame(picker, 12, 239, 42, 34, S.Color, 5)

    local hex = make("TextBox", picker, {
        Position = UDim2.fromOffset(64, 239),
        Size = UDim2.fromOffset(174, 34),
        BackgroundColor3 = C.Row,
        BorderSizePixel = 0,
        TextColor3 = C.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = false
    })

    round(hex, 5)
    stroke(hex)

    local hue, saturation, brightness = S.Color:ToHSV()

    local function refreshColor(apply)
        local color = Color3.fromHSV(hue, saturation, brightness)

        sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
        cursor.Position = UDim2.fromScale(saturation, 1 - brightness)
        hueCursor.Position = UDim2.fromScale(0.5, hue)

        preview.BackgroundColor3 = color
        swatch.BackgroundColor3 = color
        hex.Text = "#" .. string.upper(color:ToHex())

        if apply then
            Change("Color", color)
        end
    end

    local function colorInput(parent)
        return make("TextButton", parent, {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 8
        })
    end

    pointerControl(colorInput(sv), function(position)
        local size = sv.AbsoluteSize

        if size.X <= 0 or size.Y <= 0 then return end

        saturation = math.clamp(
            (position.X - sv.AbsolutePosition.X) / size.X, 0, 1
        )

        brightness = 1 - math.clamp(
            (position.Y - sv.AbsolutePosition.Y) / size.Y, 0, 1
        )

        refreshColor(true)
    end)

    pointerControl(colorInput(hueBar), function(position)
        local height = hueBar.AbsoluteSize.Y
        if height <= 0 then return end

        hue = math.clamp(
            (position.Y - hueBar.AbsolutePosition.Y) / height, 0, 1
        )

        refreshColor(true)
    end)

    connect(hex.FocusLost, function()
        local value = hex.Text:gsub("#", ""):gsub("%s", "")

        if #value == 6 and value:match("^%x+$") then
            local ok, color = pcall(Color3.fromHex, value)

            if ok then
                hue, saturation, brightness = color:ToHSV()
                refreshColor(true)
                return
            end
        end

        refreshColor(false)
    end)

    connect(colorButton.Activated, function()
        closeDropdown()
        cancelInput()

        hue, saturation, brightness = S.Color:ToHSV()
        refreshColor(false)

        picker.Visible = true
    end)

    connect(done.Activated, closePicker)

    local miscPanel = panel(misc, "Weapon", 0, 0, 261, 313)

    toggle(miscPanel, "No recoil", "NoRecoil", 8, 35, 245)

    connect(header.InputBegan, function(input)
        if not opened then return end

        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            drag = {
                Input = input,
                Start = input.Position,
                Center = main.AbsolutePosition + main.AbsoluteSize * 0.5
            }
        end
    end)

    connect(UIS.InputChanged, function(input)
        local mouseMove = input.UserInputType
            == Enum.UserInputType.MouseMovement

        if activeInput then
            if input == activeInput.Input
                or (mouseMove and activeInput.Input.UserInputType
                    == Enum.UserInputType.MouseButton1) then

                activeInput.Callback(input.Position)
            end
        elseif drag then
            if input == drag.Input
                or (mouseMove and drag.Input.UserInputType
                    == Enum.UserInputType.MouseButton1) then

                local delta = input.Position - drag.Start

                main.Position = UDim2.fromOffset(
                    drag.Center.X + delta.X,
                    drag.Center.Y + delta.Y
                )

                clampWindow()
            end
        end
    end)

    connect(UIS.InputEnded, function(input)
        if activeInput and input == activeInput.Input then
            activeInput = nil
        end

        if drag and input == drag.Input then
            drag = nil
        end

        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            cancelInput()
        end
    end)

    connect(UIS.WindowFocusReleased, cancelInput)

    connect(UIS.InputBegan, function(input, processed)
        if processed or UIS:GetFocusedTextBox() then return end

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

        gui.Enabled = false
        main.Visible = false

        if cameraConnection then
            cameraConnection:Disconnect()
        end

        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end

        for _, tween in pairs(tweens) do
            tween:Cancel()
        end

        table.clear(connections)
        table.clear(tweens)

        gui:Destroy()
    end

    selectTab("Combat")
    setVisible(true)

    return {Destroy = destroy}
end

return UI
