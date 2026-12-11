local UI = {}

function UI.Start(S, getCount, onUnload)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local player = Players.LocalPlayer
    local connections = {}
    local alive = true
    local function connect(signal, fn)
        local connection = signal:Connect(fn)
        connections[#connections + 1] = connection
        return connection
    end

    local C = {
        bg = Color3.fromRGB(15, 15, 18),
        sidebar = Color3.fromRGB(20, 20, 24),
        panel = Color3.fromRGB(20, 20, 24),
        border = Color3.fromRGB(38, 38, 44),
        row = Color3.fromRGB(29, 29, 35),
        text = Color3.fromRGB(230, 230, 235),
        muted = Color3.fromRGB(145, 145, 156),
        accent = Color3.fromRGB(163, 92, 232),
        white = Color3.fromRGB(250, 250, 252),
        off = Color3.fromRGB(52, 52, 61)
    }
    local W, H = 740, 344
    local function make(class, parent, props)
        local object = Instance.new(class)
        for key, value in pairs(props) do object[key] = value end
        object.Parent = parent
        return object
    end
    local function round(object, radius)
        return make("UICorner", object, {CornerRadius = UDim.new(0, radius)})
    end
    local function stroke(object, color)
        return make("UIStroke", object, {Color = color or C.border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
    end
    local function frame(parent, x, y, w, h, color, radius)
        local f = make("Frame", parent, {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color, BorderSizePixel = 0
        })
        if radius then round(f, radius) end
        return f
    end
    local function text(parent, value, x, y, w, h, size, color, font)
        return make("TextLabel", parent, {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Text = value, TextColor3 = color or C.text, TextSize = size or 12,
            Font = font or Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, Active = false
        })
    end
    local function button(parent, value, x, y, w, h, color)
        local b = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color or C.row, BorderSizePixel = 0,
            AutoButtonColor = false, Text = value, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12
        })
        round(b, 6)
        return b
    end
    local gui = make("ScreenGui", nil, {
        Name = "VioletVisualsV2", ResetOnSpawn = false, IgnoreGuiInset = true,
        DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    local parented = pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not parented then gui.Parent = player:WaitForChild("PlayerGui") end
    local main = make("Frame", gui, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(W, H), BackgroundColor3 = C.bg, BorderSizePixel = 0
    })
    round(main, 12)
    stroke(main)
    local scale = make("UIScale", main, {Scale = 1})
    local side = frame(main, 8, 8, 132, H - 16, C.sidebar, 8)
    text(side, "violet", 14, 12, 104, 30, 19, C.text, Enum.Font.GothamBold)
    local header = text(main, "Visual", 156, 10, 500, 36, 16, C.text, Enum.Font.GothamBold)
    local close = button(main, "×", W - 44, 14, 28, 28, C.row)
    close.TextSize = 20
    close.TextColor3 = C.muted
    local pages, tabs = {}, {}
    local activeSlider, drag
    local function cancelInput()
        activeSlider = nil
        drag = nil
    end
    local function hide()
        cancelInput()
        gui.Enabled = false
    end
    connect(close.Activated, hide)
    local function page(name, index)
        local p = frame(main, 156, 54, 568, 274, C.bg)
        p.BackgroundTransparency = 1
        local b = button(side, "", 8, 56 + (index - 1) * 42, 116, 36, C.sidebar)
        local marker = frame(b, 4, 8, 3, 20, C.accent, 2)
        local label = text(b, name, 16, 0, 94, 36, 12, C.muted)
        pages[name] = p
        tabs[name] = {button = b, marker = marker, label = label}
        return p
    end
    local function selectTab(name)
        cancelInput()
        for key, p in pairs(pages) do
            local selected = key == name
            local t = tabs[key]
            p.Visible = selected
            t.marker.Visible = selected
            t.button.BackgroundColor3 = selected and C.row or C.sidebar
            t.label.TextColor3 = selected and C.text or C.muted
        end
        header.Text = name
    end
    local visual, combat, misc = page("Visual", 1), page("Combat", 2), page("Misc", 3)
    for name, t in pairs(tabs) do
        local tabName = name
        connect(t.button.Activated, function() selectTab(tabName) end)
    end
    local status = text(side, "0 tracked", 14, H - 68, 104, 18, 11, C.muted)
    local keyName = S.MenuKey and S.MenuKey.Name or "RightShift"
    text(side, keyName == "RightShift" and "Right Shift" or keyName, 14, H - 46, 104, 16, 10, C.muted)
    local function panel(parent, title, x, y, w, h)
        local f = frame(parent, x, y, w, h, C.panel, 8)
        stroke(f)
        text(f, title, 12, 8, w - 24, 22, 12, C.muted)
        return f
    end
    local function toggle(parent, label, key, y, w)
        local b = button(parent, "", 8, y, w - 16, 33, C.panel)
        text(b, label, 4, 0, w - 80, 33, 12, C.text)
        local track = frame(b, w - 62, 7, 36, 19, C.off, 10)
        local knob = frame(track, 3, 3, 13, 13, C.white, 7)
        local function refresh()
            track.BackgroundColor3 = S[key] and C.accent or C.off
            knob.Position = UDim2.fromOffset(S[key] and 20 or 3, 3)
        end
        connect(b.Activated, function()
            S[key] = not S[key]
            refresh()
        end)
        refresh()
    end
    local function isPointer(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end
    local function matches(pointer, input, moving)
        if pointer.UserInputType == Enum.UserInputType.Touch then return pointer == input end
        return input.UserInputType == (moving and Enum.UserInputType.MouseMovement or Enum.UserInputType.MouseButton1)
    end
    local function slider(parent, label, key, min, max, step, y, w)
        text(parent, label, 12, y, w - 76, 20, 12, C.text)
        local value = text(parent, "", w - 65, y, 53, 20, 12, C.muted)
        value.TextXAlignment = Enum.TextXAlignment.Right
        local bar = frame(parent, 19, y + 29, w - 38, 4, C.off, 2)
        local fill = frame(bar, 0, 0, 0, 4, C.accent, 2)
        local knob = frame(bar, 0, -4, 12, 12, C.white, 6)
        local hit = make("TextButton", parent, {
            Position = UDim2.fromOffset(10, y + 19), Size = UDim2.fromOffset(w - 20, 24),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
            BorderSizePixel = 0, ZIndex = 3
        })
        local function refresh()
            local n = math.clamp(tonumber(S[key]) or min, min, max)
            local a = (n - min) / (max - min)
            fill.Size = UDim2.new(a, 0, 1, 0)
            fill.Visible = a > 0
            knob.Position = UDim2.new(a, -6, 0, -4)
            value.Text = tostring(n)
        end
        local function set(x)
            local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
            S[key] = math.clamp(min + math.floor((max - min) * a / step + 0.5) * step, min, max)
            refresh()
        end
        connect(hit.InputBegan, function(input)
            if not isPointer(input) then return end
            cancelInput()
            activeSlider = {pointer = input, set = set}
            set(input.Position.X)
        end)
        refresh()
    end
    local v1 = panel(visual, "Components", 0, 0, 278, 190)
    toggle(v1, "Enable", "Enabled", 32, 278)
    toggle(v1, "2D box", "Box2D", 70, 278)
    toggle(v1, "3D box", "Box3D", 108, 278)
    toggle(v1, "Skeleton", "Skeleton", 146, 278)
    local v2 = panel(visual, "Rendering", 290, 0, 278, 190)
    slider(v2, "Distance", "Distance", 100, 3000, 50, 34, 278)
    slider(v2, "Thickness", "Thickness", 1, 4, 1, 85, 278)
    slider(v2, "Padding", "Padding", 0, 12, 1, 136, 278)
    local v3 = panel(visual, "Color", 0, 202, 568, 72)
    local palette = {
        Color3.new(1, 1, 1), Color3.fromRGB(168, 85, 247), Color3.fromRGB(65, 204, 255),
        Color3.fromRGB(77, 232, 148), Color3.fromRGB(255, 94, 106), Color3.fromRGB(255, 201, 92)
    }
    local swatches = {}
    for i, color in ipairs(palette) do
        local b = button(v3, "", 12 + (i - 1) * 91, 36, 80, 24, color)
        local selection = stroke(b, C.accent)
        selection.Thickness = 2
        selection.Enabled = S.Color == color or (i == 1 and S.Color == nil)
        swatches[i] = selection
        connect(b.Activated, function()
            S.Color = color
            for j, s in ipairs(swatches) do s.Enabled = j == i end
        end)
    end
    local c1 = panel(combat, "Combat", 0, 0, 568, 80)
    text(c1, "No modules", 12, 35, 544, 24, 12, C.muted)
    local m1 = panel(misc, "Interface", 0, 0, 278, 122)
    toggle(m1, "Target count", "ShowCount", 32, 278)
    local hideButton = button(m1, "Hide menu", 12, 77, 254, 32, C.row)
    connect(hideButton.Activated, hide)
    local m2 = panel(misc, "Session", 290, 0, 278, 122)
    local unload = button(m2, "Unload", 12, 42, 254, 36, C.row)
    unload.TextColor3 = Color3.fromRGB(255, 145, 155)
    local dragArea = make("TextButton", main, {
        Position = UDim2.fromOffset(148, 6), Size = UDim2.fromOffset(W - 200, 42),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
        BorderSizePixel = 0, ZIndex = 4
    })
    local function viewport()
        local size = gui.AbsoluteSize
        if size.X > 0 and size.Y > 0 then return size end
        local camera = Workspace.CurrentCamera
        return camera and camera.ViewportSize or Vector2.new(W, H)
    end
    local function place(center, view)
        local half = Vector2.new(W, H) * scale.Scale * 0.5
        local function clampAxis(value, extent, radius)
            if extent <= radius * 2 + 16 then return extent * 0.5 end
            return math.clamp(value, radius + 8, extent - radius - 8)
        end
        main.Position = UDim2.fromOffset(clampAxis(center.X, view.X, half.X), clampAxis(center.Y, view.Y, half.Y))
    end
    local lastView
    local function resize()
        local view = viewport()
        if lastView == view then return end
        local position = main.Position
        local center = lastView and Vector2.new(position.X.Offset / lastView.X * view.X, position.Y.Offset / lastView.Y * view.Y) or view * 0.5
        scale.Scale = math.max(0.01, math.min(1, (view.X - 16) / W, (view.Y - 16) / H))
        lastView = view
        cancelInput()
        place(center, view)
    end
    connect(dragArea.InputBegan, function(input)
        if not isPointer(input) then return end
        cancelInput()
        drag = {pointer = input, start = Vector2.new(input.Position.X, input.Position.Y), center = main.AbsolutePosition + main.AbsoluteSize * 0.5}
    end)
    connect(UIS.InputChanged, function(input)
        if activeSlider and matches(activeSlider.pointer, input, true) then
            activeSlider.set(input.Position.X)
        elseif drag and matches(drag.pointer, input, true) then
            place(drag.center + Vector2.new(input.Position.X, input.Position.Y) - drag.start, viewport())
        end
    end)
    connect(UIS.InputEnded, function(input)
        if activeSlider and matches(activeSlider.pointer, input, false) then activeSlider = nil end
        if drag and matches(drag.pointer, input, false) then drag = nil end
    end)
    connect(UIS.WindowFocusReleased, cancelInput)
    connect(UIS.InputBegan, function(input, processed)
        if not processed and input.KeyCode == S.MenuKey then
            cancelInput()
            gui.Enabled = not gui.Enabled
            if gui.Enabled then resize() end
        end
    end)
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
    local function cleanup()
        if not alive then return end
        alive = false
        cancelInput()
        for _, connection in ipairs(connections) do connection:Disconnect() end
        table.clear(connections)
        gui:Destroy()
    end
    connect(unload.Activated, onUnload)
    selectTab("Visual")
    resize()
    local elapsed = 0
    local function updateCount()
        status.Visible = S.ShowCount == true
        if gui.Enabled and status.Visible then
            local value = tostring(getCount()) .. " tracked"
            if status.Text ~= value then status.Text = value end
        end
    end
    updateCount()
    connect(RunService.Heartbeat, function(dt)
        elapsed += dt
        if elapsed < 0.25 then return end
        elapsed = 0
        if gui.Enabled then resize(); updateCount() end
    end)
    return {Destroy = cleanup}
end

return UI
