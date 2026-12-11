local UI = {
    Version = "6.0.0"
}

function UI.Start(S, Change, Unload, Save)
    local UIS = game:GetService("UserInputService")
    local TS = game:GetService("TweenService")
    local Players = game:GetService("Players")

    local connections = {}
    local tweens = {}
    local pages = {}
    local tabs = {}
    local toggleRefresh = {}

    local alive = true
    local opened = false
    local version = 0

    local pointer
    local currentTab
    local openDropdown
    local picker
    local cameraConnection

    local W, H = 700, 445
    local PW, PH = 534, 373

    local C = {
        BG = Color3.fromRGB(15, 15, 18),
        Side = Color3.fromRGB(20, 20, 24),
        Panel = Color3.fromRGB(19, 19, 23),
        Row = Color3.fromRGB(27, 27, 33),
        Border = Color3.fromRGB(34, 34, 41),
        Hover = Color3.fromRGB(38, 32, 46),
        Selected = Color3.fromRGB(40, 30, 52),
        Accent = Color3.fromRGB(164, 94, 232),
        Text = Color3.fromRGB(235, 235, 240),
        Muted = Color3.fromRGB(140, 140, 150),
        Off = Color3.fromRGB(49, 49, 58),
        White = Color3.fromRGB(245, 245, 248)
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
            Color = color or C.Border,
            Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
    end

    local function animate(object, properties, duration)
        if tweens[object] then
            tweens[object]:Cancel()
        end

        local tween = TS:Create(
            object,
            TweenInfo.new(
                duration or 0.14,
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
            TextColor3 = color or C.Text,
            TextSize = size or 12,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
    end

    local function button(parent, label, x, y, w, h, color)
        local base = color or C.Row

        local b = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y),
            Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = base,
            BorderSizePixel = 0,
            Text = label,
            TextColor3 = C.Text,
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false
        })

        round(b, 6)

        connect(b.MouseEnter, function()
            animate(b, {
                BackgroundColor3 = base:Lerp(C.Accent, 0.1)
            })
        end)

        connect(b.MouseLeave, function()
            animate(b, {
                BackgroundColor3 = base
            })
        end)

        return b
    end

    local gui = make("ScreenGui", nil, {
        Name = "VioletV60",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 100,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = false
    })

    if not pcall(function()
        gui.Parent = game:GetService("CoreGui")
    end) then
        gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end

    local main = make("CanvasGroup", gui, {
        AnchorPoint = Vector2.zero,
        Size = UDim2.fromOffset(W, H),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Visible = false
    })

    local shell = frame(main, 0, 0, W, H, C.BG, 10)

    shell.ClipsDescendants = true

    local scale = make("UIScale", main, {
        Scale = 1
    })

    local function viewport()
        local camera = workspace.CurrentCamera

        return camera and camera.ViewportSize
            or Vector2.new(1920, 1080)
    end

    local function fitScale(value)
        local view = viewport()

        local maximum = math.max(
            0.1,
            math.min(
                1.65,
                (view.X - 16) / W,
                (view.Y - 16) / H
            )
        )

        return math.clamp(
            value,
            math.min(0.65, maximum),
            maximum
        )
    end

    local position = Vector2.zero
    local actualScale = fitScale(S.MenuScale or 1)

    local function setPosition(p)
        local view = viewport()
        local size = Vector2.new(W, H) * actualScale

        position = Vector2.new(
            math.clamp(
                p.X,
                0,
                math.max(0, view.X - size.X)
            ),
            math.clamp(
                p.Y,
                0,
                math.max(0, view.Y - size.Y)
            )
        )

        main.Position = UDim2.fromOffset(
            position.X,
            position.Y
        )
    end

    local function applyScale(value, save)
        actualScale = fitScale(value)

        if tweens[scale] then
            tweens[scale]:Cancel()
        end

        scale.Scale = actualScale

        setPosition(position)

        if save then
            Change("MenuScale", actualScale)
        end
    end

    scale.Scale = actualScale

    setPosition(
        (viewport() - Vector2.new(W, H) * actualScale) * 0.5
    )

    local function bindCamera()
        if cameraConnection then
            cameraConnection:Disconnect()
            cameraConnection = nil
        end

        local camera = workspace.CurrentCamera

        if camera then
            cameraConnection =
                camera:GetPropertyChangedSignal("ViewportSize")
                :Connect(function()
                    applyScale(S.MenuScale or 1, false)
                end)
        end

        applyScale(S.MenuScale or 1, false)
    end

    connect(
        workspace:GetPropertyChangedSignal("CurrentCamera"),
        bindCamera
    )

    bindCamera()

    local side = frame(
        shell, 8, 8, 126, H - 16, C.Side, 8
    )

    local logo = text(
        side, "violet", 14, 10, 98, 32, 20
    )

    logo.Font = Enum.Font.GothamBold

    local header = text(
        shell, "Combat", 150, 8, 490, 36, 16
    )

    header.Font = Enum.Font.GothamBold

    local dragArea = make("TextButton", shell, {
        Position = UDim2.fromOffset(145, 5),
        Size = UDim2.fromOffset(505, 40),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 5
    })

    local close = button(
        shell, "", W - 42, 13, 28, 28
    )

    for _, rotation in ipairs({45, -45}) do
        local line = make("Frame", close, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = rotation
        })

        round(line, 1)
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

        pointer = nil
    end

    local function setVisible(value)
        version += 1

        local token = version

        opened = value
        pointer = nil

        closeDropdown()
        closePicker()

        if value then
            S.MenuOpen = true
            gui.Enabled = true
            main.Visible = true

            if main.GroupTransparency >= 0.99 then
                scale.Scale = actualScale * 0.97
            end

            animate(main, {
                GroupTransparency = 0
            }, 0.22)

            animate(scale, {
                Scale = actualScale
            }, 0.22)
        else
            Save()

            animate(main, {
                GroupTransparency = 1
            }, 0.18)

            animate(scale, {
                Scale = actualScale * 0.97
            }, 0.18)

            task.delay(0.18, function()
                if alive
                    and version == token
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

    local function point(input)
        return Vector2.new(
            input.Position.X,
            input.Position.Y
        )
    end

    local function beginPointer(object, callback, immediate)
        object.Active = true

        connect(object.InputBegan, function(input)
            if not opened then return end

            local kind = input.UserInputType

            if kind ~= Enum.UserInputType.MouseButton1
                and kind ~= Enum.UserInputType.Touch then
                return
            end

            local start = point(input)
            local update = callback(start)

            if not update then return end

            pointer = {
                Input = input,
                Update = update
            }

            if immediate then
                update(start)
            end
        end)
    end

    beginPointer(dragArea, function(start)
        local original = position

        return function(current)
            setPosition(original + current - start)
        end
    end, false)

    local resize = make("TextButton", shell, {
        Position = UDim2.fromOffset(W - 23, H - 23),
        Size = UDim2.fromOffset(21, 21),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 40
    })

    local grip = {}

    for i = 1, 3 do
        local length = i * 5

        grip[i] = make("Frame", resize, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(
                19 - length * 0.32,
                19 - length * 0.32
            ),
            Size = UDim2.fromOffset(length, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = -45,
            ZIndex = 41
        })
    end

    connect(resize.MouseEnter, function()
        for _, line in ipairs(grip) do
            animate(line, {
                BackgroundColor3 = C.Accent
            })
        end
    end)

    connect(resize.MouseLeave, function()
        for _, line in ipairs(grip) do
            animate(line, {
                BackgroundColor3 = C.Muted
            })
        end
    end)

    beginPointer(resize, function(start)
        local originalScale = actualScale
        local originalPosition = position
        local dimensions = Vector2.new(W, H)

        return function(current)
            local delta = current - start

            local adjustment =
                delta:Dot(dimensions)
                / dimensions:Dot(dimensions)

            local view = viewport()

            local maximum = math.max(
                0.1,
                math.min(
                    1.65,
                    (view.X - originalPosition.X) / W,
                    (view.Y - originalPosition.Y) / H
                )
            )

            applyScale(
                math.clamp(
                    originalScale + adjustment,
                    math.min(0.65, maximum),
                    maximum
                ),
                true
            )
        end
    end, false)

    local function refreshToggles()
        for _, group in pairs(toggleRefresh) do
            for _, refresh in ipairs(group) do
                refresh(false)
            end
        end
    end

    local function selectTab(name)
        if currentTab == name then return end

        closeDropdown()
        closePicker()

        currentTab = name
        header.Text = name

        for key, p in pairs(pages) do
            local selected = key == name

            p.Visible = selected

            local tab = tabs[key]

            animate(tab.Button, {
                BackgroundColor3 =
                    selected and C.Selected or C.Side
            })

            animate(tab.Marker, {
                BackgroundTransparency =
                    selected and 0 or 1
            })

            animate(tab.Label, {
                TextColor3 =
                    selected and C.Text or C.Muted
            })
        end

        refreshToggles()
    end

    local function page(name, index)
        local p = frame(
            shell, 150, 51, PW, PH, C.BG
        )

        p.BackgroundTransparency = 1
        p.ClipsDescendants = true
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
            b, 4, 8, 3, 19, C.Accent, 2
        )

        marker.BackgroundTransparency = 1

        local label = text(
            b, name, 16, 0, 86, 35, 12, C.Muted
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
                animate(b, {
                    BackgroundColor3 = C.Hover
                })
            end
        end)

        connect(b.MouseLeave, function()
            if currentTab ~= name then
                animate(b, {
                    BackgroundColor3 = C.Side
                })
            end
        end)

        return p
    end

    local combat = page("Combat", 1)
    local visual = page("Visual", 2)
    local misc = page("Misc", 3)

    local function panel(parent, label, x, y, w, h)
        local p = frame(
            parent, x, y, w, h, C.Panel, 8
        )

        p.ClipsDescendants = true

        stroke(p)

        text(
            p, label, 14, 9,
            w - 28, 22, 12, C.Muted
        )

        return p
    end

    local function toggle(parent, label, key, x, y, w)
        local b = button(
            parent, "", x, y, w, 32, C.Panel
        )

        text(b, label, 8, 0, w - 62, 32)

        local track = frame(
            b, w - 42, 7, 32, 17, C.Off, 9
        )

        local knob = frame(
            track, 3, 3, 11, 11, C.White, 6
        )

        local function refresh(animated)
            local enabled = S[key] == true

            local color =
                enabled and C.Accent or C.Off

            local p = UDim2.fromOffset(
                enabled and 18 or 3,
                3
            )

            if animated then
                animate(track, {
                    BackgroundColor3 = color
                })

                animate(knob, {
                    Position = p
                })
            else
                if tweens[track] then
                    tweens[track]:Cancel()
                end

                if tweens[knob] then
                    tweens[knob]:Cancel()
                end

                track.BackgroundColor3 = color
                knob.Position = p
            end
        end

        toggleRefresh[key] = toggleRefresh[key] or {}

        table.insert(toggleRefresh[key], refresh)

        connect(b.Activated, function()
            if not opened then return end

            if Change(key, not S[key]) then
                for _, update in ipairs(toggleRefresh[key]) do
                    update(true)
                end
            end
        end)

        refresh(false)
    end

    local function slider(
        parent, label, key,
        minimum, maximum, step,
        x, y, w
    )
        text(parent, label, x, y, w - 62, 20)

        local valueText = text(
            parent, "",
            x + w - 58, y,
            58, 20, 11, C.Muted
        )

        valueText.TextXAlignment =
            Enum.TextXAlignment.Right

        local track = frame(
            parent,
            x + 4, y + 29,
            w - 8, 4,
            C.Off, 2
        )

        local fill = make("Frame", track, {
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = C.Accent,
            BorderSizePixel = 0
        })

        round(fill, 2)

        local knob = make("Frame", track, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(8, 8),
            BackgroundColor3 = C.White,
            BorderSizePixel = 0,
            ZIndex = 2
        })

        round(knob, 4)

        local hitbox = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y + 18),
            Size = UDim2.fromOffset(w, 26),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 3
        })

        local function refresh()
            local value = S[key]

            local ratio = math.clamp(
                (value - minimum)
                / (maximum - minimum),
                0, 1
            )

            fill.Size = UDim2.fromScale(ratio, 1)

            knob.Position =
                UDim2.fromScale(ratio, 0.5)

            valueText.Text = tostring(value)
        end

        beginPointer(hitbox, function()
            return function(current)
                local width = track.AbsoluteSize.X

                if width <= 0 then return end

                local ratio = math.clamp(
                    (current.X - track.AbsolutePosition.X)
                    / width,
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
            end
        end, true)

        connect(hitbox.MouseEnter, function()
            animate(knob, {
                Size = UDim2.fromOffset(10, 10)
            })
        end)

        connect(hitbox.MouseLeave, function()
            animate(knob, {
                Size = UDim2.fromOffset(8, 8)
            })
        end)

        refresh()
    end

    local function chevron(parent, x, y)
        local holder = frame(
            parent, x, y, 18, 18, C.Row
        )

        holder.BackgroundTransparency = 1

        local lines = {}

        for i, rotation in ipairs({45, -45}) do
            lines[i] = make("Frame", holder, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(
                    6 + (i - 1) * 5, 9
                ),
                Size = UDim2.fromOffset(8, 1.5),
                BackgroundColor3 = C.Muted,
                BorderSizePixel = 0,
                Rotation = rotation
            })

            round(lines[i], 1)
        end

        return function(expanded)
            animate(holder, {
                Rotation = expanded and 180 or 0
            })

            for _, line in ipairs(lines) do
                animate(line, {
                    BackgroundColor3 =
                        expanded and C.Accent or C.Muted
                })
            end
        end
    end

    local function dropdown(
        parent, label, key, options, x, y, w
    )
        text(parent, label, x, y, w, 20, 11, C.Muted)

        local b = button(
            parent, "", x, y + 23, w, 33
        )

        local selected = text(
            b, S[key], 10, 0, w - 42, 33
        )

        local rotate = chevron(b, w - 30, 8)
        local border = stroke(b)

        local listHeight = #options * 28 + 8
        local listY = y + 61

        if listY + listHeight > PH - 10 then
            listY = y + 23 - listHeight - 5
        end

        local list = frame(
            parent, x, listY, w, 0, C.Row, 6
        )

        list.Visible = false
        list.ClipsDescendants = true
        list.ZIndex = 20

        stroke(list)

        local expanded = false
        local token = 0
        local items = {}

        local function refresh()
            selected.Text = S[key]

            for option, item in pairs(items) do
                local active = option == S[key]

                item.Label.TextColor3 =
                    active and C.Accent or C.Text

                item.Button.BackgroundColor3 =
                    active and C.Selected or C.Row

                item.Dot.Visible = active
            end
        end

        local function collapse()
            token += 1

            local current = token

            expanded = false

            rotate(false)

            animate(border, {
                Color = C.Border
            })

            animate(list, {
                Size = UDim2.fromOffset(w, 0)
            }, 0.14)

            task.delay(0.14, function()
                if alive
                    and token == current
                    and not expanded then

                    list.Visible = false
                end
            end)
        end

        connect(b.Activated, function()
            if not opened then return end

            if expanded then
                closeDropdown()
                return
            end

            closeDropdown()

            token += 1
            expanded = true
            list.Visible = true

            openDropdown = collapse

            refresh()
            rotate(true)

            animate(border, {
                Color = C.Accent
            })

            animate(list, {
                Size = UDim2.fromOffset(w, listHeight)
            }, 0.17)
        end)

        for i, option in ipairs(options) do
            local item = make("TextButton", list, {
                Position = UDim2.fromOffset(
                    4, 4 + (i - 1) * 28
                ),
                Size = UDim2.fromOffset(w - 8, 26),
                BackgroundColor3 = C.Row,
                BorderSizePixel = 0,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 21
            })

            round(item, 4)

            local itemLabel = text(
                item, option,
                9, 0, w - 42, 26
            )

            itemLabel.ZIndex = 22

            local dot = frame(
                item, w - 27, 10, 5, 5, C.Accent, 3
            )

            dot.ZIndex = 22

            items[option] = {
                Button = item,
                Label = itemLabel,
                Dot = dot
            }

            connect(item.MouseEnter, function()
                animate(item, {
                    BackgroundColor3 = C.Hover
                })
            end)

            connect(item.MouseLeave, function()
                animate(item, {
                    BackgroundColor3 =
                        S[key] == option
                        and C.Selected or C.Row
                })
            end)

            connect(item.Activated, function()
                if not expanded or not opened then
                    return
                end

                Change(key, option)

                refresh()
                closeDropdown()
            end)
        end

        refresh()
    end

    local aimbot = panel(
        combat, "Aimbot", 0, 0, PW, PH
    )

    toggle(
        aimbot, "Enabled", "AimEnabled",
        8, 34, 250
    )

    toggle(
        aimbot, "Show FOV", "ShowFOV",
        8, 68, 250
    )

    toggle(
        aimbot, "Target NPCs", "TargetNPCs",
        8, 102, 250
    )

    dropdown(
        aimbot,
        "Target part",
        "AimPart",
        {
            "Head",
            "UpperTorso",
            "LowerTorso",
            "Root"
        },
        16, 145, 234
    )

    slider(
        aimbot,
        "Sensitivity", "AimSensitivity",
        1, 100, 1,
        284, 40, 234
    )

    slider(
        aimbot,
        "Smoothing", "MouseSmoothing",
        0, 100, 1,
        284, 105, 234
    )

    slider(
        aimbot,
        "FOV radius", "AimFOV",
        50, 600, 10,
        284, 170, 234
    )

    local components = panel(
        visual, "Components",
        0, 0, 261, PH
    )

    local rendering = panel(
        visual, "Rendering",
        273, 0, 261, PH
    )

    local visualOptions = {
        {"Enabled", "Enabled"},
        {"2D box", "Box2D"},
        {"3D box", "Box3D"},
        {"Skeleton", "Skeleton"},
        {"NPC ESP", "NPCESP"},
        {"Distance ESP", "DistanceESP"}
    }

    for i, option in ipairs(visualOptions) do
        toggle(
            components,
            option[1],
            option[2],
            8,
            35 + (i - 1) * 39,
            245
        )
    end

    slider(
        rendering,
        "Distance", "Distance",
        100, 3000, 50,
        14, 39, 233
    )

    local colorButton = button(
        rendering, "",
        12, 104, 237, 37
    )

    text(
        colorButton, "ESP color",
        10, 0, 175, 37
    )

    local swatch = frame(
        colorButton,
        195, 9, 30, 19,
        S.Color, 4
    )

    stroke(swatch)

    picker = frame(
        rendering,
        5, 5, 251, PH - 10,
        C.Panel, 7
    )

    picker.Visible = false
    picker.ZIndex = 20

    stroke(picker)

    text(picker, "ESP color", 12, 8, 160, 27)

    local done = button(
        picker, "Done",
        188, 8, 51, 27
    )

    local sv = frame(
        picker,
        12, 47, 200, 200,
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
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(cursor, 5)
    stroke(cursor, C.White)

    local hueBar = frame(
        picker,
        222, 47, 16, 200,
        C.White, 5
    )

    local hueColors = {}

    for i = 0, 6 do
        hueColors[#hueColors + 1] =
            ColorSequenceKeypoint.new(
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
        Size = UDim2.fromOffset(19, 4),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(hueCursor, 2)

    local preview = frame(
        picker,
        12, 266, 42, 34,
        S.Color, 5
    )

    local hex = make("TextBox", picker, {
        Position = UDim2.fromOffset(64, 266),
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

    local hue, saturation, brightness =
        S.Color:ToHSV()

    local function refreshColor(apply)
        local color = Color3.fromHSV(
            hue, saturation, brightness
        )

        sv.BackgroundColor3 =
            Color3.fromHSV(hue, 1, 1)

        cursor.Position = UDim2.fromScale(
            saturation,
            1 - brightness
        )

        hueCursor.Position =
            UDim2.fromScale(0.5, hue)

        preview.BackgroundColor3 = color
        swatch.BackgroundColor3 = color

        hex.Text =
            "#" .. string.upper(color:ToHex())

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

    beginPointer(colorInput(sv), function()
        return function(current)
            local size = sv.AbsoluteSize

            if size.X <= 0 or size.Y <= 0 then
                return
            end

            saturation = math.clamp(
                (current.X - sv.AbsolutePosition.X)
                / size.X,
                0, 1
            )

            brightness = 1 - math.clamp(
                (current.Y - sv.AbsolutePosition.Y)
                / size.Y,
                0, 1
            )

            refreshColor(true)
        end
    end, true)

    beginPointer(colorInput(hueBar), function()
        return function(current)
            local height = hueBar.AbsoluteSize.Y

            if height <= 0 then return end

            hue = math.clamp(
                (current.Y - hueBar.AbsolutePosition.Y)
                / height,
                0, 1
            )

            refreshColor(true)
        end
    end, true)

    connect(hex.FocusLost, function()
        local value = hex.Text
            :gsub("#", "")
            :gsub("%s", "")

        if #value == 6 and value:match("^%x+$") then
            local ok, color = pcall(
                Color3.fromHex,
                value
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
        closeDropdown()

        pointer = nil

        hue, saturation, brightness =
            S.Color:ToHSV()

        refreshColor(false)

        picker.Visible = true
    end)

    connect(done.Activated, closePicker)

    local miscPanel = panel(
        misc, "Weapon", 0, 0, PW, PH
    )

    toggle(
        miscPanel, "No recoil", "NoRecoil",
        8, 35, 250
    )

    connect(UIS.InputChanged, function(input)
        if not pointer then return end

        local mouseMove =
            input.UserInputType
            == Enum.UserInputType.MouseMovement

        if input == pointer.Input
            or (
                mouseMove
                and pointer.Input.UserInputType
                == Enum.UserInputType.MouseButton1
            ) then

            pointer.Update(point(input))
        end
    end)

    connect(UIS.InputEnded, function(input)
        if pointer and (
            input == pointer.Input
            or input.UserInputType
            == Enum.UserInputType.MouseButton1
        ) then
            pointer = nil
        end
    end)

    connect(UIS.WindowFocusReleased, function()
        pointer = nil
    end)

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
        version += 1

        pointer = nil

        main.Visible = false
        gui.Enabled = false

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
        table.clear(toggleRefresh)

        gui:Destroy()
    end

    selectTab("Combat")
    setVisible(true)

    return {
        Version = UI.Version,
        Destroy = destroy,
        Refresh = refreshToggles
    }
end

return UI
