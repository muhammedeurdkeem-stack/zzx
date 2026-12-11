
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
    local alive = true

    local aiming = false
    local target
    local remainder = Vector2.zero

    local bodyNames = {
        "Head",
        "UpperTorso",
        "LowerTorso",

        "LeftUpperArm",
        "LeftLowerArm",
        "LeftHand",

        "RightUpperArm",
        "RightLowerArm",
        "RightHand",

        "LeftUpperLeg",
        "LeftLowerLeg",
        "LeftFoot",

        "RightUpperLeg",
        "RightLowerLeg",
        "RightFoot",

        "Torso",
        "Left Arm",
        "Right Arm",
        "Left Leg",
        "Right Leg"
    }

    local allowed = {}

    for _, name in ipairs(bodyNames) do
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

    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        connections[#connections + 1] = connection
        return connection
    end

    local function newLines(amount)
        local lines = table.create(amount)

        for i = 1, amount do
            local drawing = Drawing.new("Line")

            drawing.Visible = false
            drawing.Thickness = 1
            drawing.Transparency = 1
            drawing.Color = S.Color

            lines[i] = drawing
        end

        return lines
    end

    local function hide(lines)
        if not lines then return end

        for _, drawing in ipairs(lines) do
            if drawing.Visible then
                drawing.Visible = false
            end
        end
    end

    local function destroyLines(lines)
        if not lines then return end

        for _, drawing in ipairs(lines) do
            local ok = pcall(function()
                drawing:Destroy()
            end)

            if not ok then
                pcall(function()
                    drawing:Remove()
                end)
            end
        end
    end

    local function hideAll(data)
        if data.hidden then return end

        hide(data.box2D)
        hide(data.box3D)
        hide(data.skeleton)

        data.hidden = true
    end

    local function remove(model)
        local data = cache[model]

        if not data then return end

        cache[model] = nil

        if target == model then
            target = nil
        end

        for _, connection in ipairs(data.events) do
            connection:Disconnect()
        end

        destroyLines(data.box2D)
        destroyLines(data.box3D)
        destroyLines(data.skeleton)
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
        table.clear(data.body)

        data.isNPC = false

        for _, object in ipairs(model:GetDescendants()) do
            if object:IsA("MeshPart")
                and object.Name:sub(1, 2):upper() == "AI" then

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

        for _, name in ipairs(bodyNames) do
            local part = data.parts[name]

            if part then
                data.body[#data.body + 1] = part
            end
        end

        data.bones =
            data.parts.UpperTorso and bones15 or bones6

        data.root =
            data.parts.HumanoidRootPart
            or data.parts.Root
            or data.parts.LowerTorso
            or data.parts.UpperTorso
            or data.parts.Torso
            or data.parts.Head
    end

    local function register(humanoid)
        local model = humanoid.Parent

        if not model
            or not model:IsA("Model")
            or model == player.Character
            or cache[model] then

            return
        end

        local data = {
            humanoid = humanoid,
            parts = {},
            body = {},
            events = {},
            corners = table.create(8),
            projected = {},
            hidden = true,
            isNPC = false,
            pending = false
        }

        cache[model] = data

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
            local data = cache[model]

            if data and data.humanoid == object then
                remove(model)
            end
        end
    end)

    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Humanoid") then
            register(object)
        end
    end

    local function valid(model, data)
        return model ~= player.Character
            and data.humanoid.Parent == model
            and data.humanoid.Health > 0
            and data.root ~= nil
            and data.root.Parent ~= nil
    end

    local function project(camera, position)
        local p = camera:WorldToViewportPoint(position)

        if p.Z <= 0.1 then
            return nil
        end

        return Vector2.new(p.X, p.Y)
    end

    local function drawLine(drawing, a, b, view)
        if not a or not b
            or (a.X < 0 and b.X < 0)
            or (a.Y < 0 and b.Y < 0)
            or (a.X > view.X and b.X > view.X)
            or (a.Y > view.Y and b.Y > view.Y) then

            drawing.Visible = false
            return
        end

        drawing.From = a
        drawing.To = b

        if drawing.Color ~= S.Color then
            drawing.Color = S.Color
        end

        drawing.Visible = true
    end

    local function updateBoxes(camera, data, view)
        if not S.Box2D and not S.Box3D then
            hide(data.box2D)
            hide(data.box3D)
            return
        end

        local basis = data.root.CFrame

        local minX, minY =
            math.huge, math.huge

        local maxX, maxY =
            -math.huge, -math.huge

        local lowX, lowY, lowZ =
            math.huge, math.huge, math.huge

        local highX, highY, highZ =
            -math.huge, -math.huge, -math.huge

        local found = false
        local nearPlane = false

        for _, part in ipairs(data.body) do
            if part.Parent then
                found = true

                local cf = part.CFrame
                local half = part.Size * 0.5

                if S.Box3D then
                    local relative = basis:ToObjectSpace(cf)

                    local x, y, z,
                        r00, r01, r02,
                        r10, r11, r12,
                        r20, r21, r22 =
                        relative:GetComponents()

                    local ex =
                        math.abs(r00) * half.X
                        + math.abs(r01) * half.Y
                        + math.abs(r02) * half.Z

                    local ey =
                        math.abs(r10) * half.X
                        + math.abs(r11) * half.Y
                        + math.abs(r12) * half.Z

                    local ez =
                        math.abs(r20) * half.X
                        + math.abs(r21) * half.Y
                        + math.abs(r22) * half.Z

                    lowX = math.min(lowX, x - ex)
                    lowY = math.min(lowY, y - ey)
                    lowZ = math.min(lowZ, z - ez)

                    highX = math.max(highX, x + ex)
                    highY = math.max(highY, y + ey)
                    highZ = math.max(highZ, z + ez)
                end

                if S.Box2D then
                    for _, sign in ipairs(signs) do
                        local world = cf:PointToWorldSpace(
                            sign * half
                        )

                        local point = project(camera, world)

                        if point then
                            minX = math.min(minX, point.X)
                            minY = math.min(minY, point.Y)

                            maxX = math.max(maxX, point.X)
                            maxY = math.max(maxY, point.Y)
                        else
                            nearPlane = true
                        end
                    end
                end
            end
        end

        if not found then
            hide(data.box2D)
            hide(data.box3D)
            return
        end

        if S.Box2D
            and not nearPlane
            and minX < maxX
            and minY < maxY
            and maxX >= 0
            and maxY >= 0
            and minX <= view.X
            and minY <= view.Y then

            data.box2D = data.box2D or newLines(4)

            local left = math.floor(minX)
            local top = math.floor(minY)
            local right = math.ceil(maxX)
            local bottom = math.ceil(maxY)

            local a = Vector2.new(left, top)
            local b = Vector2.new(right, top)
            local c = Vector2.new(right, bottom)
            local d = Vector2.new(left, bottom)

            drawLine(data.box2D[1], a, b, view)
            drawLine(data.box2D[2], b, c, view)
            drawLine(data.box2D[3], c, d, view)
            drawLine(data.box2D[4], d, a, view)
        else
            hide(data.box2D)
        end

        if S.Box3D then
            local center = Vector3.new(
                (lowX + highX) * 0.5,
                (lowY + highY) * 0.5,
                (lowZ + highZ) * 0.5
            )

            local half = Vector3.new(
                (highX - lowX) * 0.5,
                (highY - lowY) * 0.5,
                (highZ - lowZ) * 0.5
            )

            local allValid = true

            for i, sign in ipairs(signs) do
                local point = project(
                    camera,
                    basis:PointToWorldSpace(
                        center + sign * half
                    )
                )

                data.corners[i] = point

                if not point then
                    allValid = false
                end
            end

            if allValid then
                data.box3D = data.box3D or newLines(12)

                for i, edge in ipairs(edges) do
                    drawLine(
                        data.box3D[i],
                        data.corners[edge[1]],
                        data.corners[edge[2]],
                        view
                    )
                end
            else
                hide(data.box3D)
            end
        else
            hide(data.box3D)
        end
    end

    local function updateSkeleton(camera, data, view)
        if not S.Skeleton then
            hide(data.skeleton)
            return
        end

        data.skeleton =
            data.skeleton or newLines(#bones15)

        local projected = data.projected
        table.clear(projected)

        for name, part in pairs(data.parts) do
            if allowed[name] and part.Parent then
                projected[name] = project(
                    camera,
                    part.Position
                )
            end
        end

        for i, drawing in ipairs(data.skeleton) do
            local bone = data.bones[i]

            if bone then
                drawLine(
                    drawing,
                    projected[bone[1]],
                    projected[bone[2]],
                    view
                )
            else
                drawing.Visible = false
            end
        end
    end

    local function aimOrigin(camera)
        if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
            return camera.ViewportSize * 0.5
        end

        local inset = GuiService:GetGuiInset()

        return UIS:GetMouseLocation() - inset
    end

    local function getAimPart(data)
        if S.AimPart == "Root" then
            return data.root
        end

        return data.parts[S.AimPart]
            or data.parts.Torso
            or data.parts.Head
            or data.root
    end

    local function candidate(camera, model, data, origin)
        if not valid(model, data) or data.isNPC then
            return nil
        end

        local part = getAimPart(data)

        if not part or not part.Parent then
            return nil
        end

        local offset =
            part.Position - camera.CFrame.Position

        if offset:Dot(offset) > S.Distance * S.Distance then
            return nil
        end

        local point, visible =
            camera:WorldToViewportPoint(part.Position)

        if not visible or point.Z <= 0.1 then
            return nil
        end

        local screenPoint =
            Vector2.new(point.X, point.Y)

        local difference =
            screenPoint - origin

        local distance =
            difference:Dot(difference)

        if distance > S.AimFOV * S.AimFOV then
            return nil
        end

        return screenPoint, distance
    end

    local function updateAim(camera, dt)
        if not aiming
            or not S.AimEnabled
            or S.MenuOpen
            or type(mousemoverel) ~= "function" then

            target = nil
            remainder = Vector2.zero
            return
        end

        local origin = aimOrigin(camera)
        local screenPoint

        if target and cache[target] then
            screenPoint = candidate(
                camera,
                target,
                cache[target],
                origin
            )
        end

        if not screenPoint then
            target = nil

            local closest = math.huge

            for model, data in pairs(cache) do
                local point, distance = candidate(
                    camera,
                    model,
                    data,
                    origin
                )

                if point and distance < closest then
                    closest = distance
                    screenPoint = point
                    target = model
                end
            end
        end

        if not screenPoint then
            remainder = Vector2.zero
            return
        end

        local smoothing = S.MouseSmoothing / 100
        local speed = S.AimSensitivity / 100

        local response =
            3 + (1 - smoothing) * 45

        local alpha = math.clamp(
            (1 - math.exp(-response * math.min(dt, 0.1)))
                * speed,
            0, 1
        )

        local movement =
            (screenPoint - origin) * alpha
            + remainder

        local x = math.round(movement.X)
        local y = math.round(movement.Y)

        remainder =
            movement - Vector2.new(x, y)

        if x ~= 0 or y ~= 0 then
            mousemoverel(x, y)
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
            local maxDistance = S.Distance * S.Distance

            local visualsEnabled = S.Enabled and (
                S.Box2D or S.Box3D or S.Skeleton
            )

            for model, data in pairs(cache) do
                if data.humanoid.Parent ~= model
                    or not model:IsDescendantOf(Workspace) then

                    remove(model)
                elseif not visualsEnabled
                    or not valid(model, data)
                    or (data.isNPC and not S.NPCESP) then

                    hideAll(data)
                else
                    local offset =
                        data.root.Position - cameraPosition

                    if offset:Dot(offset) > maxDistance then
                        hideAll(data)
                    else
                        data.hidden = false

                        updateBoxes(camera, data, view)
                        updateSkeleton(camera, data, view)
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
        Destroy = destroy
    }
end

return ESP
