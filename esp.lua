
local ESP = {}

function ESP.Start(S)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    local Workspace = game:GetService("Workspace")

    local player = Players.LocalPlayer

    assert(Drawing and Drawing.new, "Drawing API unavailable")

    local cache = {}
    local connections = {}
    local tracked = 0
    local alive = true
    local aiming = false
    local target
    local remainder = Vector2.zero

    local names = {
        "Head",
        "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
        "Torso", "Left Arm", "Right Arm",
        "Left Leg", "Right Leg"
    }

    local allowed = {}

    for _, name in ipairs(names) do
        allowed[name] = true
    end

    local bones15 = {
        {"Head", "UpperTorso"},
        {"UpperTorso", "LowerTorso"},

        {"UpperTorso", "LeftUpperArm"},
        {"LeftUpperArm", "LeftLowerArm"},
        {"LeftLowerArm", "LeftHand"},

        {"UpperTorso", "RightUpperArm"},
        {"RightUpperArm", "RightLowerArm"},
        {"RightLowerArm", "RightHand"},

        {"LowerTorso", "LeftUpperLeg"},
        {"LeftUpperLeg", "LeftLowerLeg"},
        {"LeftLowerLeg", "LeftFoot"},

        {"LowerTorso", "RightUpperLeg"},
        {"RightUpperLeg", "RightLowerLeg"},
        {"RightLowerLeg", "RightFoot"}
    }

    local bones6 = {
        {"Head", "Torso"},
        {"Torso", "Left Arm"},
        {"Torso", "Right Arm"},
        {"Torso", "Left Leg"},
        {"Torso", "Right Leg"}
    }

    local signs = {
        Vector3.new(-1, -1, -1),
        Vector3.new(1, -1, -1),
        Vector3.new(1, 1, -1),
        Vector3.new(-1, 1, -1),

        Vector3.new(-1, -1, 1),
        Vector3.new(1, -1, 1),
        Vector3.new(1, 1, 1),
        Vector3.new(-1, 1, 1)
    }

    local edges = {
        {1, 2}, {2, 3},
        {3, 4}, {4, 1},

        {5, 6}, {6, 7},
        {7, 8}, {8, 5},

        {1, 5}, {2, 6},
        {3, 7}, {4, 8}
    }

    local function connect(signal, fn)
        local connection = signal:Connect(fn)

        connections[#connections + 1] = connection

        return connection
    end

    local function newLines(amount)
        local lines = table.create(amount)

        for i = 1, amount do
            local line = Drawing.new("Line")

            line.Visible = false
            line.Thickness = 1
            line.Transparency = 1
            line.Color = S.Color

            lines[i] = line
        end

        return lines
    end

    local function hide(lines)
        if not lines then return end

        for _, line in ipairs(lines) do
            if line.Visible then
                line.Visible = false
            end
        end
    end

    local function destroyLines(lines)
        if not lines then return end

        for _, line in ipairs(lines) do
            local ok = pcall(function()
                line:Destroy()
            end)

            if not ok then
                pcall(function()
                    line:Remove()
                end)
            end
        end
    end

    local function hideAll(data)
        if data.hidden then return end

        hide(data.b2)
        hide(data.b3)
        hide(data.sk)

        if data.highlight then
            data.highlight.Enabled = false
        end

        data.hidden = true
    end

    local function remove(model)
        local data = cache[model]
        if not data then return end

        cache[model] = nil
        tracked -= 1

        if target == model then
            target = nil
        end

        for _, connection in ipairs(data.events) do
            connection:Disconnect()
        end

        destroyLines(data.b2)
        destroyLines(data.b3)
        destroyLines(data.sk)

        if data.highlight then
            data.highlight:Destroy()
        end
    end

    local function isBodyPart(object, model)
        if not object:IsA("BasePart") then
            return false
        end

        local parent = object.Parent

        while parent and parent ~= model do
            if parent:IsA("Accessory")
                or parent:IsA("Tool") then

                return false
            end

            parent = parent.Parent
        end

        return parent == model
    end

    local function refreshRig(model, data)
        table.clear(data.parts)

        data.isNPC = false

        for _, object in ipairs(model:GetDescendants()) do
            if object:IsA("MeshPart")
                and string.sub(
                    string.upper(object.Name), 1, 2
                ) == "AI" then

                data.isNPC = true
            end

            if isBodyPart(object, model) then
                local name = object.Name

                if allowed[name]
                    or name == "Root"
                    or name == "HumanoidRootPart" then

                    local previous = data.parts[name]

                    if not previous
                        or object.Parent == model then

                        data.parts[name] = object
                    end
                end
            end
        end
    end

    local function register(humanoid)
        local model = humanoid.Parent

        if not model
            or not model:IsA("Model")
            or cache[model]
            or model == player.Character then

            return
        end

        local data = {
            h = humanoid,
            parts = {},
            events = {},
            points = table.create(8),
            hidden = true,
            isNPC = false,
            pending = false
        }

        cache[model] = data
        tracked += 1

        refreshRig(model, data)

        local function scheduleRefresh(object)
            if not object:IsA("BasePart")
                and not object:IsA("Model")
                and not object:IsA("Folder") then

                return
            end

            if data.pending then return end

            data.pending = true

            task.defer(function()
                data.pending = false

                if alive and cache[model] == data then
                    refreshRig(model, data)
                end
            end)
        end

        data.events[1] =
            model.DescendantAdded:Connect(scheduleRefresh)

        data.events[2] =
            model.DescendantRemoving:Connect(scheduleRefresh)
    end

    connect(Workspace.DescendantAdded, function(object)
        if object:IsA("Humanoid") then
            register(object)
        end
    end)

    connect(Workspace.DescendantRemoving, function(object)
        if cache[object] then
            remove(object)
        elseif object:IsA("Humanoid") then
            local model = object.Parent

            if cache[model] and cache[model].h == object then
                remove(model)
            end
        end
    end)

    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Humanoid") then
            register(object)
        end
    end

    local function getRoot(data)
        return data.parts.HumanoidRootPart
            or data.parts.Root
            or data.parts.LowerTorso
            or data.parts.UpperTorso
            or data.parts.Torso
            or data.parts.Head
    end

    local function getAimPart(data)
        if S.AimPart == "Root" then
            return getRoot(data)
        end

        return data.parts[S.AimPart]
            or data.parts.Torso
            or data.parts.Head
            or getRoot(data)
    end

    local function valid(model, data)
        return model ~= player.Character
            and data.h.Parent == model
            and data.h.Health > 0
            and model:IsDescendantOf(Workspace)
    end

    local function project(camera, position)
        local point = camera:WorldToViewportPoint(position)

        if point.Z <= 0.1 then
            return nil
        end

        return Vector2.new(point.X, point.Y)
    end

    local function line(object, a, b, view)
        if not a or not b
            or (a.X < 0 and b.X < 0)
            or (a.Y < 0 and b.Y < 0)
            or (a.X > view.X and b.X > view.X)
            or (a.Y > view.Y and b.Y > view.Y) then

            object.Visible = false
            return
        end

        object.From = a
        object.To = b

        if object.Color ~= S.Color then
            object.Color = S.Color
        end

        object.Visible = true
    end

    local function updateBoxes(camera, data, root, view)
        if not S.Box2D and not S.Box3D then
            hide(data.b2)
            hide(data.b3)
            return
        end

        local basis = root.CFrame

        local lx, ly, lz =
            math.huge, math.huge, math.huge

        local hx, hy, hz =
            -math.huge, -math.huge, -math.huge

        local x0, y0 = math.huge, math.huge
        local x1, y1 = -math.huge, -math.huge

        local found = false
        local near = false

        for name, part in pairs(data.parts) do
            if allowed[name] and part.Parent then
                local cf = part.CFrame
                local half = part.Size * 0.5

                for _, sign in ipairs(signs) do
                    local world =
                        cf:PointToWorldSpace(sign * half)

                    found = true

                    if S.Box3D then
                        local p =
                            basis:PointToObjectSpace(world)

                        lx = math.min(lx, p.X)
                        ly = math.min(ly, p.Y)
                        lz = math.min(lz, p.Z)

                        hx = math.max(hx, p.X)
                        hy = math.max(hy, p.Y)
                        hz = math.max(hz, p.Z)
                    end

                    if S.Box2D then
                        local q = project(camera, world)

                        if q then
                            x0 = math.min(x0, q.X)
                            y0 = math.min(y0, q.Y)
                            x1 = math.max(x1, q.X)
                            y1 = math.max(y1, q.Y)
                        else
                            near = true
                        end
                    end
                end
            end
        end

        if not found then
            hide(data.b2)
            hide(data.b3)
            return
        end

        if S.Box2D
            and not near
            and x1 >= 0
            and y1 >= 0
            and x0 <= view.X
            and y0 <= view.Y then

            data.b2 = data.b2 or newLines(4)

            local pad = 3

            local a = Vector2.new(x0 - pad, y0 - pad)
            local b = Vector2.new(x1 + pad, y0 - pad)
            local c = Vector2.new(x1 + pad, y1 + pad)
            local d = Vector2.new(x0 - pad, y1 + pad)

            line(data.b2[1], a, b, view)
            line(data.b2[2], b, c, view)
            line(data.b2[3], c, d, view)
            line(data.b2[4], d, a, view)
        else
            hide(data.b2)
        end

        if S.Box3D then
            local center = Vector3.new(
                (lx + hx) * 0.5,
                (ly + hy) * 0.5,
                (lz + hz) * 0.5
            )

            local half = Vector3.new(
                (hx - lx) * 0.5,
                (hy - ly) * 0.5,
                (hz - lz) * 0.5
            ) + Vector3.new(0.03, 0.03, 0.03)

            local allValid = true

            for i, sign in ipairs(signs) do
                data.points[i] = project(
                    camera,
                    basis:PointToWorldSpace(
                        center + sign * half
                    )
                )

                if not data.points[i] then
                    allValid = false
                end
            end

            if allValid then
                data.b3 = data.b3 or newLines(12)

                for i, edge in ipairs(edges) do
                    line(
                        data.b3[i],
                        data.points[edge[1]],
                        data.points[edge[2]],
                        view
                    )
                end
            else
                hide(data.b3)
            end
        else
            hide(data.b3)
        end
    end

    local function updateSkeleton(camera, data, view)
        if not S.Skeleton then
            hide(data.sk)
            return
        end

        data.sk = data.sk or newLines(#bones15)

        local bones =
            data.parts.UpperTorso and bones15 or bones6

        for i, drawing in ipairs(data.sk) do
            local bone = bones[i]
            local a = bone and data.parts[bone[1]]
            local b = bone and data.parts[bone[2]]

            if a and b then
                line(
                    drawing,
                    project(camera, a.Position),
                    project(camera, b.Position),
                    view
                )
            else
                drawing.Visible = false
            end
        end
    end

    local function updateChams(model, data)
        if not S.Chams then
            if data.highlight then
                data.highlight.Enabled = false
            end

            return
        end

        if not data.highlight then
            local highlight = Instance.new("Highlight")

            highlight.Name = "VioletOutline"
            highlight.Adornee = model
            highlight.FillTransparency = 1
            highlight.OutlineTransparency = 0
            highlight.OutlineColor = S.ChamsColor

            highlight.DepthMode =
                Enum.HighlightDepthMode.AlwaysOnTop

            highlight.Parent = model

            data.highlight = highlight
        end

        if data.highlight.OutlineColor ~= S.ChamsColor then
            data.highlight.OutlineColor = S.ChamsColor
        end

        data.highlight.Enabled = true
    end

    local function aimOrigin(camera)
        if S.AimMode == "Memory"
            or UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then

            return camera.ViewportSize * 0.5
        end

        local inset = GuiService:GetGuiInset()

        return UIS:GetMouseLocation() - inset
    end

    local function candidate(camera, model, data, origin)
        if not valid(model, data) or data.isNPC then
            return nil
        end

        local part = getAimPart(data)

        if not part then return nil end

        local offset =
            part.Position - camera.CFrame.Position

        if offset:Dot(offset) > S.Distance * S.Distance then
            return nil
        end

        local point, visible =
            camera:WorldToViewportPoint(part.Position)

        if not visible or point.Z <= 0 then
            return nil
        end

        local screenPoint =
            Vector2.new(point.X, point.Y)

        local difference = screenPoint - origin
        local distance = difference:Dot(difference)

        if distance > S.AimFOV * S.AimFOV then
            return nil
        end

        return part, screenPoint, distance
    end

    local function updateAim(camera, dt)
        if not aiming
            or not S.AimEnabled
            or S.MenuOpen then

            target = nil
            remainder = Vector2.zero
            return
        end

        local origin = aimOrigin(camera)
        local part
        local screenPoint

        if target and cache[target] then
            part, screenPoint =
                candidate(camera, target, cache[target], origin)
        end

        if not part then
            target = nil

            local bestDistance = math.huge

            for model, data in pairs(cache) do
                local p, screen, distance =
                    candidate(camera, model, data, origin)

                if p and distance < bestDistance then
                    bestDistance = distance
                    part = p
                    screenPoint = screen
                    target = model
                end
            end
        end

        if not part then
            remainder = Vector2.zero
            return
        end

        if S.AimMode == "Mouse" then
            if type(mousemoverel) ~= "function" then
                return
            end

            local smooth = S.MouseSmoothing / 100
            local speed = S.AimSensitivity / 100

            local response = 3 + (1 - smooth) * 45

            local alpha = math.clamp(
                (1 - math.exp(-response * dt)) * speed,
                0, 1
            )

            local movement =
                (screenPoint - origin) * alpha + remainder

            local x = math.round(movement.X)
            local y = math.round(movement.Y)

            remainder =
                movement - Vector2.new(x, y)

            if x ~= 0 or y ~= 0 then
                mousemoverel(x, y)
            end
        else
            local smooth = S.MemorySmoothing / 100
            local response = 2 + (1 - smooth) * 48

            local alpha =
                1 - math.exp(-response * dt)

            local desired = CFrame.lookAt(
                camera.CFrame.Position,
                part.Position
            )

            camera.CFrame =
                camera.CFrame:Lerp(desired, alpha)

            if S.MemoryMethod == "Focus" then
                camera.Focus = CFrame.new(part.Position)
            end
        end
    end

    connect(UIS.InputBegan, function(input, processed)
        if processed then return end

        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            aiming = true
        end
    end)

    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            aiming = false
            target = nil
            remainder = Vector2.zero
        end
    end)

    connect(UIS.WindowFocusReleased, function()
        aiming = false
        target = nil
        remainder = Vector2.zero
    end)

    local renderName =
        "VioletRender_" .. tostring(os.clock())

    RunService:BindToRenderStep(
        renderName,
        Enum.RenderPriority.Camera.Value + 1,
        function(dt)
            local camera = Workspace.CurrentCamera

            if not camera then
                for _, data in pairs(cache) do
                    hideAll(data)
                end

                return
            end

            updateAim(camera, dt)

            local view = camera.ViewportSize
            local cameraPosition = camera.CFrame.Position

            local maxDistanceSquared =
                S.Distance * S.Distance

            for model, data in pairs(cache) do
                if data.h.Parent ~= model
                    or not model:IsDescendantOf(Workspace) then

                    remove(model)

                elseif not S.Enabled
                    or model == player.Character
                    or data.h.Health <= 0
                    or (data.isNPC and not S.NPCESP) then

                    hideAll(data)

                else
                    local root = getRoot(data)

                    if root and root.Parent then
                        local offset =
                            root.Position - cameraPosition

                        if offset:Dot(offset) <= maxDistanceSquared then
                            data.hidden = false

                            updateBoxes(camera, data, root, view)
                            updateSkeleton(camera, data, view)
                            updateChams(model, data)
                        else
                            hideAll(data)
                        end
                    else
                        hideAll(data)
                    end
                end
            end
        end
    )

    local function destroy()
        if not alive then return end

        alive = false

        RunService:UnbindFromRenderStep(renderName)

        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end

        for model in pairs(cache) do
            remove(model)
        end

        table.clear(connections)
        table.clear(cache)

        target = nil
    end

    return {
        Destroy = destroy,

        GetCount = function()
            return tracked
        end
    }
end

return ESP
