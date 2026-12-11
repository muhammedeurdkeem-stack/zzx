local UI = {}

function UI.Start(S, Change, Unload, Save)
    local UIS = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")

    local connections = {}
    local tweens = {}
    local alive = true
    local opened = false
    local version = 0
    local pointer
    local cameraConnection
    local currentTab
    local openDropdown
    local picker

    local W, H = 700, 390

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
                BackgroundColor3 = base:Lerp(C.Accent, 0.24)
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
        Name = "VioletV53",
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
        AnchorPoint = Vector2.zero,
        Position = UDim2.fromOffset(0, 0),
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

    local function viewport()
        local camera = workspace.CurrentCamera

        return camera and camera.ViewportSize
            or Vector2.new(1920, 1080)
    end

    local function fitScale(value)
        local view = viewport()

        local limit = math.max(
            0.1,
            math.min(
                1.65,
                (view.X - 16) / W,
                (view.Y - 16) / H
            )
        )

        return math.clamp(
            value,
            math.min(0.65, limit),
            limit
        )
    end

    local position = Vector2.zero
    local actualScale = fitScale(S.MenuScale)

    local function setPosition(value)
        local view = viewport()
        local size = Vector2.new(W, H) * actualScale

        position = Vector2.new(
            math.clamp(value.X, 0, math.max(0, view.X - size.X)),
            math.clamp(value.Y, 0, math.max(0, view.Y - size.Y))
        )

        main.Position = UDim2.fromOffset(
            position.X, position.Y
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
            cameraConnection = camera:GetPropertyChangedSignal(
                "ViewportSize"
            ):Connect(function()
                applyScale(S.MenuScale, false)
            end)
        end

        applyScale(S.MenuScale, false)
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
        side, "violet", 13, 10, 100, 32, 20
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
        local bar = make("Frame", close, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(13, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = rotation
        })

        round(bar, 1)
    end

    local function closeDropdown()
        if openDropdown then
            local fn = openDropdown
            openDropdown = nil
            fn()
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
                if alive and version == token and not opened then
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
            setPosition(
                original + current - start
            )
        end
    end, false)

    local resize = make("TextButton", shell, {
        Position = UDim2.fromOffset(W - 24, H - 24),
        Size = UDim2.fromOffset(22, 22),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 40
    })

    local gripLines = {}

    for i = 1, 3 do
        local length = i * 5

        local bar = make("Frame", resize, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(
                20 - length * 0.32,
                20 - length * 0.32
            ),
            Size = UDim2.fromOffset(length, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = -45,
            ZIndex = 41
        })

        round(bar, 1)
        gripLines[i] = bar
    end

    local function gripColor(color)
        for _, bar in ipairs(gripLines) do
            animate(bar, {
                BackgroundColor3 = color
            })
        end
    end

    connect(resize.MouseEnter, function()
        gripColor(C.Accent)
    end)

    connect(resize.MouseLeave, function()
        gripColor(C.Muted)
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

            local value = math.clamp(
                originalScale + adjustment,
                math.min(0.65, maximum),
                maximum
            )

            applyScale(value, true)
        end
    end, false)

    local pages = {}
    local tabs = {}

    local function selectTab(name)
        if currentTab == name then return end

        closeDropdown()
        closePicker()
        pointer = nil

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
    end

    local function page(name, index)
        local p = frame(
            shell, 150, 51, 534, 319, C.BG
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
        local p = frame(parent, x, y, w, h, C.Panel, 8)

        stroke(p)

        text(
            p, label, 14, 8, w - 28, 22, 12, C.Muted
        )

        return p
    end

    local function toggle(parent, label, key, x, y, w)
        local b = button(
            parent, "", x, y, w, 33, C.Panel
        )

        text(b, label, 7, 0, w - 60, 33)

        local track = frame(
            b, w - 43, 7, 34, 19, C.Off, 10
        )

        local knob = frame(
            track, 3, 3, 13, 13, C.White, 7
        )

        local function refresh(animated)
            local color = S[key] and C.Accent or C.Off

            local p = UDim2.fromOffset(
                S[key] and 18 or 3, 3
            )

            if animated then
                animate(track, {
                    BackgroundColor3 = color
                })

                animate(knob, {
                    Position = p
                })
            else
                track.BackgroundColor3 = color
                knob.Position = p
            end
        end

        connect(b.Activated, function()
            if opened and Change(key, not S[key]) then
                refresh(true)
            end
        end)

        refresh(false)
    end

    local function slider(
        parent, label, key, minimum,
        maximum, step, x, y, w
    )
        text(parent, label, x, y, w - 60, 20)

        local valueText = text(
            parent, "", x + w - 55,
            y, 55, 20, 11, C.Muted
        )

        valueText.TextXAlignment =
            Enum.TextXAlignment.Right

        local track = frame(
            parent, x + 7, y + 31,
            w - 14, 5, C.Off, 3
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
            Position = UDim2.fromOffset(x, y + 19),
            Size = UDim2.fromOffset(w, 28),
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

        beginPointer(hitbox, function()
            return function(current)
                local width = track.AbsoluteSize.X

                if width <= 0 then return end

                local ratio = math.clamp(
                    (current.X - track.AbsolutePosition.X) / width,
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
                Size = UDim2.fromOffset(16, 16)
            })
        end)

        connect(hitbox.MouseLeave, function()
            animate(knob, {
                Size = UDim2.fromOffset(13, 13)
            })
        end)

        refresh()
    end

    local function chevron(parent, x, y)
        local holder = frame(
            parent, x, y, 18, 18, C.Row
        )

        holder.BackgroundTransparency = 1

        local left = make("Frame", holder, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(6, 9),
            Size = UDim2.fromOffset(8, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = 45
        })

        local right = make("Frame", holder, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(11, 9),
            Size = UDim2.fromOffset(8, 1.5),
            BackgroundColor3 = C.Muted,
            BorderSizePixel = 0,
            Rotation = -45
        })

        round(left, 1)
        round(right, 1)

        return function(expanded)
            animate(holder, {
                Rotation = expanded and 180 or 0
            })

            local color = expanded and C.Accent or C.Muted

            animate(left, {BackgroundColor3 = color})
            animate(right, {BackgroundColor3 = color})
        end
    end

    local function dropdown(parent, label, key, options, x, y, w)
        text(parent, label, x, y, w, 20, 11, C.Muted)

        local b = button(
            parent, "", x, y + 24, w, 34
        )

        local selected = text(
            b, S[key], 11, 0, w - 42, 34
        )

        local rotate = chevron(b, w - 30, 8)
        local border = stroke(b)

        local list = frame(
            parent, x, y + 63, w, 0, C.Row, 7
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
                local active = S[key] == option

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
                if alive and token == current and not expanded then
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
                Size = UDim2.fromOffset(
                    w, #options * 30 + 8
                )
            }, 0.18)
        end)

        for i, option in ipairs(options) do
            local item = make("TextButton", list, {
                Position = UDim2.fromOffset(
                    4, 4 + (i - 1) * 30
                ),
                Size = UDim2.fromOffset(w - 8, 28),
                BackgroundColor3 = C.Row,
                BorderSizePixel = 0,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 21
            })

            round(item, 5)

            local labelObject = text(
                item, option, 10, 0, w - 48, 28
            )

            labelObject.ZIndex = 22

            local dot = frame(
                item, w - 28, 11, 6, 6, C.Accent, 3
            )

            dot.ZIndex = 22

            items[option] = {
                Button = item,
                Label = labelObject,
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
                        S[key] == option and C.Selected or C.Row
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

    local aimbot = panel(
        combat, "Aimbot", 0, 0, 534, 319
    )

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

    local components = panel(
        visual, "Components", 0, 0, 261, 319
    )

    local rendering = panel(
        visual, "Rendering", 273, 0, 261, 319
    )

    toggle(components, "Enabled", "Enabled", 8, 34, 245)
    toggle(components, "2D box", "Box2D", 8, 73, 245)
    toggle(components, "3D box", "Box3D", 8, 112, 245)
    toggle(components, "Skeleton", "Skeleton", 8, 151, 245)
    toggle(components, "NPC ESP", "NPCESP", 8, 190, 245)
    toggle(components, "Distance ESP", "DistanceESP", 8, 229, 245)

    slider(
        rendering, "Distance", "Distance",
        100, 3000, 50, 14, 38, 233
    )

    local colorButton = button(
        rendering, "", 12, 109, 237, 38
    )

    text(colorButton, "ESP color", 10, 0, 174, 38)

    local swatch = frame(
        colorButton, 195, 9, 30, 20, S.Color, 5
    )

    stroke(swatch)

    picker = frame(
        rendering, 5, 5, 251, 309, C.Panel, 8
    )

    picker.Visible = false
    picker.ZIndex = 20

    stroke(picker)

    text(picker, "ESP color", 12, 8, 160, 26)

    local done = button(
        picker, "Done", 188, 8, 51, 26
    )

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

    local hueBar = frame(
        picker, 222, 46, 16, 174, C.White, 5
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
        Size = UDim2.fromOffset(20, 5),
        BackgroundColor3 = C.White,
        BorderSizePixel = 0,
        ZIndex = 6
    })

    round(hueCursor, 3)
    stroke(hueCursor, C.BG)

    local preview = frame(
        picker, 12, 239, 42, 34, S.Color, 5
    )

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
        local color = Color3.fromHSV(
            hue, saturation, brightness
        )

        sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)

        cursor.Position = UDim2.fromScale(
            saturation, 1 - brightness
        )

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

    beginPointer(colorInput(sv), function()
        return function(current)
            local size = sv.AbsoluteSize

            if size.X <= 0 or size.Y <= 0 then return end

            saturation = math.clamp(
                (current.X - sv.AbsolutePosition.X) / size.X,
                0, 1
            )

            brightness = 1 - math.clamp(
                (current.Y - sv.AbsolutePosition.Y) / size.Y,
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
                (current.Y - hueBar.AbsolutePosition.Y) / height,
                0, 1
            )

            refreshColor(true)
        end
    end, true)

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
        pointer = nil

        hue, saturation, brightness = S.Color:ToHSV()

        refreshColor(false)
        picker.Visible = true
    end)

    connect(done.Activated, closePicker)

    local miscPanel = panel(
        misc, "Weapon", 0, 0, 261, 319
    )

    toggle(
        miscPanel, "No recoil", "NoRecoil", 8, 35, 245
    )

    connect(UIS.InputChanged, function(input)
        if not pointer then return end

        local mouseMove = input.UserInputType
            == Enum.UserInputType.MouseMovement

        if input == pointer.Input
            or (mouseMove and pointer.Input.UserInputType
                == Enum.UserInputType.MouseButton1) then

            pointer.Update(point(input))
        end
    end)

    connect(UIS.InputEnded, function(input)
        if pointer and (
            input == pointer.Input
            or input.UserInputType == Enum.UserInputType.MouseButton1
        ) then
            pointer = nil
        end
    end)

    connect(UIS.WindowFocusReleased, function()
        pointer = nil
    end)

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

        gui:Destroy()
    end

    selectTab("Combat")
    setVisible(true)

    return {
        Destroy = destroy
    }
end

return UI
