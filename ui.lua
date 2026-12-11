local UI = {}

function UI.Start(S, getCount, onUnload)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local Workspace = game:GetService("Workspace")
    local TweenService = game:GetService("TweenService")
    local HttpService = game:GetService("HttpService")
    local player = Players.LocalPlayer
    local connections = {}
    local alive = true
    local function connect(signal, fn)
        local connection = signal:Connect(fn)
        connections[#connections + 1] = connection
        return connection
    end

    local configPath = "violet_settings.json"
    local canSave = type(writefile) == "function" and type(readfile) == "function"
    local saveAt, saveState, saveLabel
    local boolKeys = {"Enabled", "Box2D", "Box3D", "Skeleton", "ShowCount", "Chams", "NoRecoil"}
    local numberKeys = {Distance = {100, 3000, 50}}
    local colorKeys = {"Color", "ChamsColor"}
    local function validNumber(n)
        return type(n) == "number" and n == n and math.abs(n) < math.huge
    end
    local function normalize(n, limits)
        local lo, hi, step = limits[1], limits[2], limits[3]
        return math.clamp(lo + math.floor((math.clamp(n, lo, hi) - lo) / step + 0.5) * step, lo, hi)
    end
    local function setSaveState(value)
        saveState = value
        if saveLabel then saveLabel.Text = value end
    end
    local function loadSettings()
        if not canSave then setSaveState("Session only"); return end
        local ok, result = pcall(function()
            return HttpService:JSONDecode(readfile(configPath))
        end)
        if not ok or type(result) ~= "table" or (result.Version ~= 1 and result.Version ~= 2) then
            setSaveState("Not saved yet")
            return
        end
        for _, key in ipairs(boolKeys) do
            if type(result[key]) == "boolean" then S[key] = result[key] end
        end
        for key, limits in pairs(numberKeys) do
            if validNumber(result[key]) then S[key] = normalize(result[key], limits) end
        end
        for _, key in ipairs(colorKeys) do
            local rgb = result[key]
            if type(rgb) == "table" and validNumber(rgb[1]) and validNumber(rgb[2]) and validNumber(rgb[3]) then
                S[key] = Color3.fromRGB(math.clamp(rgb[1], 0, 255), math.clamp(rgb[2], 0, 255), math.clamp(rgb[3], 0, 255))
            end
        end
        setSaveState("Saved")
    end
    local function scheduleSave()
        if not canSave then return end
        saveAt = os.clock() + 0.4
        setSaveState("Saving…")
    end
    local function saveSettings()
        if not canSave or not saveAt then return end
        saveAt = nil
        local ok = pcall(function()
            local data = {Version = 2}
            for _, key in ipairs(boolKeys) do data[key] = S[key] == true end
            for key, limits in pairs(numberKeys) do data[key] = normalize(tonumber(S[key]) or limits[1], limits) end
            for _, key in ipairs(colorKeys) do
                local color = S[key] or Color3.new(1, 1, 1)
                data[key] = {math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255)}
            end
            writefile(configPath, HttpService:JSONEncode(data))
        end)
        setSaveState(ok and "Saved" or "Save failed")
    end
    S.ChamsColor = S.ChamsColor or Color3.fromRGB(163, 92, 232)
    loadSettings()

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
        off = Color3.fromRGB(52, 52, 61),
        hover = Color3.fromRGB(42, 39, 49),
        selected = Color3.fromRGB(37, 29, 48)
    }
    local W, H = 740, 344
    local tweens = {}
    local function animate(object, channel, properties, duration)
        local slots = tweens[object]
        if not slots then slots = {}; tweens[object] = slots end
        if slots[channel] then slots[channel]:Cancel() end
        local tween = TweenService:Create(object, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
        slots[channel] = tween
        tween:Play()
    end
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
    local function button(parent, value, x, y, w, h, color, customHover)
        local b = make("TextButton", parent, {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color or C.row, BorderSizePixel = 0,
            AutoButtonColor = false, Text = value, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12
        })
        round(b, 6)
        if not customHover then
            local base = color or C.row
            local hover = base:Lerp(C.white, 0.08)
            local pressed = base:Lerp(C.accent, 0.25)
            local over, down = false, false
            local function refresh()
                animate(b, "background", {BackgroundColor3 = down and pressed or over and hover or base}, 0.14)
            end
            connect(b.MouseEnter, function() over = true; refresh() end)
            connect(b.MouseLeave, function() over = false; down = false; refresh() end)
            connect(b.MouseButton1Down, function() down = true; refresh() end)
            connect(b.MouseButton1Up, function() down = false; refresh() end)
        end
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
    local header = text(main, "Combat", 156, 10, 500, 36, 16, C.text, Enum.Font.GothamBold)
    local close = button(main, "×", W - 44, 14, 28, 28, C.row)
    close.TextSize = 20
    close.TextColor3 = C.muted
    local pages, tabs = {}, {}
    local currentTab
    local activeSlider, drag
    local function cancelInput()
        activeSlider = nil
        drag = nil
    end
    local function hide()
        cancelInput()
        saveSettings()
        gui.Enabled = false
    end
    connect(close.Activated, hide)
    local function page(name, index)
        local p = frame(main, 156, 54, 568, 274, C.bg)
        p.BackgroundTransparency = 1
        local b = button(side, "", 8, 56 + (index - 1) * 42, 116, 36, C.sidebar, true)
        local marker = frame(b, 4, 8, 3, 20, C.accent, 2)
        local label = text(b, name, 16, 0, 94, 36, 12, C.muted)
        marker.BackgroundTransparency = 1
        p.Visible = false
        pages[name] = p
        tabs[name] = {button = b, marker = marker, label = label, hovered = false}
        return p
    end
    local function refreshTab(name)
        local t = tabs[name]
        local selected = currentTab == name
        animate(t.button, "background", {BackgroundColor3 = selected and C.selected or t.hovered and C.hover or C.sidebar})
        animate(t.marker, "marker", {BackgroundTransparency = selected and 0 or 1})
        animate(t.label, "label", {TextColor3 = (selected or t.hovered) and C.text or C.muted})
    end
    local function selectTab(name)
        if currentTab == name then return end
        cancelInput()
        currentTab = name
        for key, p in pairs(pages) do
            local selected = key == name
            p.Visible = selected
            if selected then
                p.Position = UDim2.fromOffset(164, 54)
                animate(p, "position", {Position = UDim2.fromOffset(156, 54)}, 0.18)
            end
            refreshTab(key)
        end
        header.Text = name
    end
    local combat = page("Combat", 1)
    local visual = page("Visual", 2)
    local world = page("World", 3)
    local misc = page("Misc", 4)
    for name, t in pairs(tabs) do
        local tabName, tab = name, t
        connect(tab.button.Activated, function() selectTab(tabName) end)
        connect(tab.button.MouseEnter, function() tab.hovered = true; refreshTab(tabName) end)
        connect(tab.button.MouseLeave, function() tab.hovered = false; refreshTab(tabName) end)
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
    local function toggle(parent, label, key, y, w, onChange)
        local b = button(parent, "", 8, y, w - 16, 33, C.panel)
        text(b, label, 4, 0, w - 80, 33, 12, C.text)
        local track = frame(b, w - 62, 7, 36, 19, C.off, 10)
        local knob = frame(track, 3, 3, 13, 13, C.white, 7)
        local function refresh(animated)
            local color = S[key] and C.accent or C.off
            local position = UDim2.fromOffset(S[key] and 20 or 3, 3)
            if animated then
                animate(track, "background", {BackgroundColor3 = color})
                animate(knob, "position", {Position = position})
            else
                track.BackgroundColor3 = color
                knob.Position = position
            end
        end
        connect(b.Activated, function()
            local nextValue = not S[key]
            if onChange and onChange(nextValue) == false then return end
            S[key] = nextValue
            refresh(true)
            scheduleSave()
        end)
        refresh(false)
    end
    local function isPointer(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end
    local function matches(pointer, input, moving)
        if pointer.UserInputType == Enum.UserInputType.Touch then return pointer == input end
        return input.UserInputType == (moving and Enum.UserInputType.MouseMovement or Enum.UserInputType.MouseButton1)
    end
    local function slider(parent, label, key, min, max, step, y, w, getter, setter, gradient)
        text(parent, label, 12, y, w - 76, 20, 12, C.text)
        local value = text(parent, "", w - 65, y, 53, 20, 12, C.muted)
        value.TextXAlignment = Enum.TextXAlignment.Right
        local bar = frame(parent, 22, y + 30, w - 44, 5, gradient and C.white or C.off, 3)
        local fill = frame(bar, 0, 0, 0, 5, C.accent, 3)
        local barGradient
        if gradient then
            barGradient = make("UIGradient", bar, {Color = gradient()})
        end
        local knob = frame(bar, 0, -7, 19, 19, C.row, 7)
        local knobStroke = stroke(knob, C.accent)
        local grip = text(knob, "≡", 0, 0, 19, 19, 14, C.white)
        grip.TextXAlignment = Enum.TextXAlignment.Center
        local hit = make("TextButton", parent, {
            Position = UDim2.fromOffset(10, y + 19), Size = UDim2.fromOffset(w - 20, 29),
            BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
            BorderSizePixel = 0, ZIndex = 3
        })
        local function get() return getter and getter() or S[key] end
        local function refresh()
            local n = math.clamp(tonumber(get()) or min, min, max)
            local a = (n - min) / (max - min)
            fill.Size = UDim2.new(a, 0, 1, 0)
            fill.Visible = not gradient and a > 0
            knob.Position = UDim2.new(a, -9, 0, -7)
            value.Text = tostring(math.round(n * 100) / 100)
            if barGradient then barGradient.Color = gradient() end
        end
        local function set(x)
            local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
            local n = math.clamp(min + math.floor((max - min) * a / step + 0.5) * step, min, max)
            if get() ~= n then
                if setter then setter(n) else S[key] = n end
                refresh()
                scheduleSave()
            end
        end
        connect(hit.MouseEnter, function() animate(knob, "hover", {BackgroundColor3 = C.selected}) end)
        connect(hit.MouseLeave, function() animate(knob, "hover", {BackgroundColor3 = C.row}) end)
        connect(hit.InputBegan, function(input)
            if not isPointer(input) then return end
            cancelInput()
            activeSlider = {pointer = input, set = set}
            set(input.Position.X)
        end)
        refresh()
        return refresh
    end
    local v1 = panel(visual, "Components", 0, 0, 278, 274)
    toggle(v1, "Enable", "Enabled", 32, 278)
    toggle(v1, "2D box", "Box2D", 70, 278)
    toggle(v1, "3D box", "Box3D", 108, 278)
    toggle(v1, "Skeleton", "Skeleton", 146, 278)
    toggle(v1, "Outline chams", "Chams", 184, 278)
    local v2 = panel(visual, "Rendering", 290, 0, 278, 274)
    slider(v2, "Distance", "Distance", 100, 3000, 50, 34, 278)
    local swatches = {}
    local picker = panel(visual, "Color picker", 290, 0, 278, 274)
    picker.Visible = false
    local pickerTitle = text(picker, "", 12, 29, 190, 20, 13, C.text)
    local back = button(picker, "Done", 206, 9, 60, 26, C.row)
    local sample = frame(picker, 12, 49, 254, 25, C.white, 5)
    stroke(sample)
    local hex = text(sample, "", 0, 0, 254, 25, 11, C.text)
    hex.TextXAlignment = Enum.TextXAlignment.Center
    local colorKey = "Color"
    local hsv = {0, 0, 100}
    local refreshers = {}
    local function syncColor()
        local c = S[colorKey]
        sample.BackgroundColor3 = c
        hex.Text = string.format("#%02X%02X%02X", math.round(c.R*255), math.round(c.G*255), math.round(c.B*255))
        hex.TextColor3 = (c.R * 0.299 + c.G * 0.587 + c.B * 0.114) > 0.55 and Color3.new(0,0,0) or C.white
        if swatches[colorKey] then swatches[colorKey].BackgroundColor3 = c end
        for _, refresh in ipairs(refreshers) do refresh() end
    end
    local function setChannel(i, n)
        hsv[i] = n
        S[colorKey] = Color3.fromHSV(hsv[1] / 360, hsv[2] / 100, hsv[3] / 100)
        syncColor()
    end
    local function hueGradient()
        local keys = {}
        for i = 0, 6 do keys[#keys+1] = ColorSequenceKeypoint.new(i/6, Color3.fromHSV(i/6,1,1)) end
        return ColorSequence.new(keys)
    end
    local function saturationGradient()
        return ColorSequence.new(Color3.fromHSV(hsv[1]/360,0,hsv[3]/100), Color3.fromHSV(hsv[1]/360,1,hsv[3]/100))
    end
    local function brightnessGradient()
        return ColorSequence.new(Color3.new(0,0,0), Color3.fromHSV(hsv[1]/360,hsv[2]/100,1))
    end
    local channels = {{"Hue",360,hueGradient},{"Saturation",100,saturationGradient},{"Brightness",100,brightnessGradient}}
    for i, channel in ipairs(channels) do
        local index = i
        refreshers[i] = slider(picker, channel[1], nil, 0, channel[2], 1, 82 + (i-1)*57, 278,
            function() return hsv[index] end, function(n) setChannel(index,n) end, channel[3])
    end
    local function openPicker(key, label)
        cancelInput()
        colorKey = key
        local h,s,v = S[key]:ToHSV()
        hsv = {math.round(h*360), math.round(s*100), math.round(v*100)}
        pickerTitle.Text = label
        syncColor()
        v2.Visible = false
        picker.Visible = true
    end
    connect(back.Activated, function()
        cancelInput()
        picker.Visible = false
        v2.Visible = true
    end)
    local function colorRow(label, key, y)
        local b = button(v2, "", 12, y, 254, 38, C.row)
        text(b, label, 10, 0, 174, 38, 12, C.text)
        local swatch = frame(b, 208, 8, 35, 22, S[key], 5)
        stroke(swatch)
        swatches[key] = swatch
        connect(b.Activated, function() openPicker(key, label) end)
    end
    colorRow("ESP color", "Color", 105)
    colorRow("Chams color", "ChamsColor", 151)
    local c1 = panel(combat, "Combat", 0, 0, 568, 80)
    text(c1, "No modules", 12, 35, 544, 24, 12, C.muted)
    local w1 = panel(world, "World", 0, 0, 568, 80)
    text(w1, "No modules", 12, 35, 544, 24, 12, C.muted)
    local m1 = panel(misc, "Interface", 0, 0, 278, 122)
    toggle(m1, "Target count", "ShowCount", 32, 278)
    local hideButton = button(m1, "Hide menu", 12, 77, 254, 32, C.row)
    connect(hideButton.Activated, hide)
    local m2 = panel(misc, "Session", 290, 0, 278, 122)
    saveLabel = text(m2, saveState or "Session only", 12, 30, 254, 22, 11, C.muted)
    local unload = button(m2, "Unload", 12, 70, 254, 36, C.row)
    unload.TextColor3 = Color3.fromRGB(255, 145, 155)
    local m3 = panel(misc, "Weapon", 0, 134, 568, 140)
    local recoilStatus = text(m3, "Off", 12, 72, 544, 20, 11, C.muted)
    local originals = setmetatable({}, {__mode = "k"})
    local function restoreRecoil()
        local failed = 0
        for object, previous in pairs(originals) do
            local ok = pcall(function()
                if rawget(object, "RecoilForce") == 0 then rawset(object, "RecoilForce", previous) end
            end)
            if ok then originals[object] = nil else failed += 1 end
        end
        recoilStatus.Text = failed == 0 and "Off" or "Restore incomplete"
        return failed == 0
    end
    local function setRecoil(enabled)
        if not enabled then return restoreRecoil() end
        if type(getgc) ~= "function" then recoilStatus.Text = "Unavailable"; return false end
        local ok, objects = pcall(getgc, true)
        if not ok or type(objects) ~= "table" then recoilStatus.Text = "Scan failed"; return false end
        local modified = 0
        for _, object in pairs(objects) do
            if type(object) == "table" and not table.isfrozen(object) then
                local previous = rawget(object, "RecoilForce")
                if type(previous) == "number" then
                    local written = pcall(rawset, object, "RecoilForce", 0)
                    if written then
                        if originals[object] == nil then originals[object] = previous end
                        modified += 1
                    end
                end
            end
        end
        recoilStatus.Text = tostring(modified) .. " matched"
        return modified > 0
    end
    if S.NoRecoil and not setRecoil(true) then S.NoRecoil = false; scheduleSave() end
    toggle(m3, "No recoil", "NoRecoil", 32, 568, setRecoil)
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
            if gui.Enabled then
                hide()
            else
                gui.Enabled = true
                resize()
            end
        end
    end)
    connect(gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
    local function cleanup()
        if not alive then return end
        alive = false
        saveSettings()
        restoreRecoil()
        cancelInput()
        for _, slots in pairs(tweens) do
            for _, tween in pairs(slots) do tween:Cancel() end
        end
        table.clear(tweens)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        table.clear(connections)
        gui:Destroy()
    end
    connect(unload.Activated, onUnload)
    selectTab("Combat")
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
        if saveAt and os.clock() >= saveAt then saveSettings() end
        elapsed += dt
        if elapsed < 0.25 then return end
        elapsed = 0
        if gui.Enabled then resize(); updateCount() end
    end)
    return {Destroy = cleanup}
end

return UI
