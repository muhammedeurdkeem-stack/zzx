local ESP = {
    Version = "6.0.0"
}

function ESP.Start(S)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local CollectionService = game:GetService("CollectionService")

    local player = Players.LocalPlayer
    local cache = {}
    local connections = {}
    local alive = true

    local BLACK = Color3.fromRGB(8, 8, 10)

    local bodyNames = {
        "Head", "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
        "Torso", "Left Arm", "Right Arm",
        "Left Leg", "Right Leg"
    }

    local rootNames = {
        "humanoidrootpart", "root", "rootpart",
        "lowertorso", "uppertorso", "torso",
        "pelvis", "hips", "body", "head"
    }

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
        {1, 2}, {2, 3}, {3, 4}, {4, 1},
        {5, 6}, {6, 7}, {7, 8}, {8, 5},
        {1, 5}, {2, 6}, {3, 7}, {4, 8}
    }

    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        connections[#connections + 1] = connection
        return connection
    end

    local function isWorldModelExcluded(object)
        if not object then
            return false
        end

        local worldModel = player:FindFirstChild("WorldModel")

        if not worldModel then
            return false
        end

        return object == worldModel
            or object:IsDescendantOf(worldModel)
    end

    local function destroyDrawing(object)
        if not object then return end

        if not pcall(function()
            object:Destroy()
        end) then
            pcall(function()
                object:Remove()
            end)
        end
    end

    local function newLine(color, thickness, opacity, zindex)
        local line = Drawing.new("Line")

        line.Visible = false
        line.Color = color
        line.Thickness = thickness
        line.Transparency = opacity
        line.ZIndex = zindex

        return line
    end

    local function newLines(amount)
        local lines = table.create(amount)

        for i = 1, amount do
            lines[i] = {
                Main = newLine(S.Color, 1, 1, 2),
                Outline = newLine(BLACK, 2.5, 0.55, 1)
            }
        end

        return lines
    end

    local function hideLine(line)
        line.Main.Visible = false
        line.Outline.Visible = false
    end

    local function hideLines(lines)
        if not lines then return end

        for _, line in ipairs(lines) do
            hideLine(line)
        end
    end

    local function destroyLines(lines)
        if not lines then return end

        for _, line in ipairs(lines) do
            destroyDrawing(line.Main)
            destroyDrawing(line.Outline)
        end
    end

    local function newDistance()
        local label = Drawing.new("Text")

        label.Visible = false
        label.Center = true
        label.Outline = false
        label.Color = S.Color
        label.Transparency = 1
        label.Size = 13
        label.Font = 0
        label.ZIndex = 3

        return label
    end

    local function hideDistance(data)
        if data.distanceLabel then
            data.distanceLabel.Visible = false
        end
    end

    local function hideAll(data)
        if data.hidden then return end

        hideLines(data.box2D)
        hideLines(data.box3D)
        hideLines(data.skeleton)
        hideDistance(data)

        data.hidden = true
    end

    local function clearVisuals(data)
        destroyLines(data.box2D)
        destroyLines(data.box3D)
        destroyLines(data.skeleton)
        destroyDrawing(data.distanceLabel)

        data.box2D = nil
        data.box3D = nil
        data.skeleton = nil
        data.distanceLabel = nil
        data.lastDistance = nil
        data.hidden = true
    end

    local function remove(model)
        local data = cache[model]

        if not data then return end

        cache[model] = nil

        for _, connection in ipairs(data.events) do
            connection:Disconnect()
        end

        for _, connection in pairs(data.nameEvents) do
            connection:Disconnect()
        end

        clearVisuals(data)

        table.clear(data.events)
        table.clear(data.nameEvents)
        table.clear(data.parts)
        table.clear(data.lowerParts)
        table.clear(data.body)
        table.clear(data.bones)
        table.clear(data.projected)
        table.clear(data.corners)
    end

    local function customCharacter(model)
        return model.Name == "Male"
            or model.Name == "Female"
    end

    local function hasAIPrefix(object)
        if not object:IsA("BasePart")
            and not object:IsA("Model") then

            return false
        end

        return object.Name:sub(1, 2):lower() == "ai"
    end

    local function explicitlyNPC(model)
        return model:GetAttribute("NPC") == true
            or model:GetAttribute("IsNPC") == true
            or model:GetAttribute("AI") == true
            or CollectionService:HasTag(model, "NPC")
            or CollectionService:HasTag(model, "AI")
    end

    local function getOwner(model)
        local current = model

        while current and current ~= Workspace do
            if current:IsA("Model") then
                local owner =
                    Players:GetPlayerFromCharacter(current)

                if owner then
                    return owner
                end

                local userId =
                    current:GetAttribute("OwnerUserId")

                if type(userId) == "number" then
                    local resolved =
                        Players:GetPlayerByUserId(userId)

                    if resolved then
                        return resolved
                    end
                end
            end

            current = current.Parent
        end

        return nil
    end

    local function isSelf(model, data)
        if data.owner == player then
            return true
        end

        local character = player.Character

        return character ~= nil
            and (
                model == character
                or model:IsDescendantOf(character)
            )
    end

    local function isBodyPart(object, model)
        if not object:IsA("BasePart") then
            return false
        end

        if isWorldModelExcluded(object) then
            return false
        end

        if object.Name == "DefaultHigh"
            or object.Name == "FakeHead" then

            return false
        end

        local parent = object.Parent

        while parent and parent ~= model do
            if parent:IsA("Accessory")
                or parent:IsA("Tool") then

                return false
            end

            if parent:IsA("Model")
                and parent:FindFirstChildOfClass("Humanoid") then

                return false
            end

            parent = parent.Parent
        end

        return parent == model
    end

    local function refreshExclusion(model, data)
        local defaultHigh =
            customCharacter(model)
            and data.hasDefaultHigh

        local worldExcluded =
            isWorldModelExcluded(model)

        data.aimExcluded =
            worldExcluded
            or defaultHigh
            or data.hasHinge

        data.visualExcluded =
            worldExcluded
            or defaultHigh
            or (
                model.Name == "Male"
                and data.hasHinge
            )

        if data.visualExcluded
            or isSelf(model, data) then

            clearVisuals(data)

        elseif data.hasAIPrefix
            and not S.NPCESP then

            hideAll(data)
        end
    end

    local function refreshRig(model, data)
        if isWorldModelExcluded(model) then
            remove(model)
            return
        end

        table.clear(data.parts)
        table.clear(data.lowerParts)
        table.clear(data.body)
        table.clear(data.bones)

        data.owner = getOwner(model)

        data.humanoid =
            model:FindFirstChildOfClass("Humanoid")

        data.controller =
            model:FindFirstChildOfClass("AnimationController")

        data.hasHinge = false
        data.hasDefaultHigh = false
        data.hasAIMesh = false
        data.hasAIPrefix = hasAIPrefix(model)

        local allParts = {}
        local partSet = {}
        local joints = {}

        for _, object in ipairs(model:GetDescendants()) do
            if isWorldModelExcluded(object) then
                continue
            end

            if object:IsA("HingeConstraint") then
                data.hasHinge = true

            elseif object:IsA("Motor6D") then
                joints[#joints + 1] = object
            end

            if object:IsA("BasePart")
                and object.Name == "DefaultHigh" then

                data.hasDefaultHigh = true
            end

            if hasAIPrefix(object) then
                data.hasAIPrefix = true

                if object:IsA("MeshPart") then
                    data.hasAIMesh = true
                end
            end

            if isBodyPart(object, model) then
                local name = object.Name
                local lower = name:lower()

                allParts[#allParts + 1] = object
                partSet[object] = true

                if not data.parts[name]
                    or object.Parent == model then

                    data.parts[name] = object
                end

                if not data.lowerParts[lower]
                    or object.Parent == model then

                    data.lowerParts[lower] = object
                end
            end
        end

        local npcFlag =
            explicitlyNPC(model)
            or data.hasAIMesh

        data.isNPC =
            data.owner == nil
            and (
                npcFlag
                or not customCharacter(model)
            )

        data.eligible =
            data.humanoid ~= nil
            or customCharacter(model)
            or explicitlyNPC(model)
            or (
                data.controller ~= nil
                and data.hasAIPrefix
            )

        data.root = nil

        for _, name in ipairs(rootNames) do
            local part = data.lowerParts[name]

            if part then
                data.root = part
                break
            end
        end

        if not data.root
            and model.PrimaryPart
            and partSet[model.PrimaryPart] then

            data.root = model.PrimaryPart
        end

        data.root = data.root or allParts[1]

        for _, name in ipairs(bodyNames) do
            local part = data.lowerParts[name:lower()]

            if part then
                data.body[#data.body + 1] = part
            end
        end

        if #data.body < 3 then
            table.clear(data.body)

            for _, part in ipairs(allParts) do
                if part.Transparency < 1 then
                    data.body[#data.body + 1] = part
                end
            end

            if #data.body == 0 and data.root then
                data.body[1] = data.root
            end
        end

        local standardBones =
            data.lowerParts.uppertorso
            and bones15
            or bones6

        for _, bone in ipairs(standardBones) do
            local a = data.lowerParts[bone[1]:lower()]
            local b = data.lowerParts[bone[2]:lower()]

            if a and b then
                data.bones[#data.bones + 1] = {a, b}
            end
        end

        if #data.bones < 3 then
            table.clear(data.bones)

            for _, joint in ipairs(joints) do
                local a = joint.Part0
                local b = joint.Part1

                if a and b
                    and a ~= b
                    and partSet[a]
                    and partSet[b] then

                    data.bones[#data.bones + 1] = {a, b}
                end
            end
        end

        refreshExclusion(model, data)
    end

    local function register(model)
        if not alive
            or not model
            or not model:IsA("Model")
            or cache[model]
            or isWorldModelExcluded(model)
            or not model:IsDescendantOf(Workspace) then

            return
        end

        if not model:FindFirstChildOfClass("Humanoid")
            and not model:FindFirstChildOfClass("AnimationController")
            and not explicitlyNPC(model)
            and not customCharacter(model) then

            return
        end

        local data = {
            parts = {},
            lowerParts = {},
            body = {},
            bones = {},
            events = {},
            nameEvents = {},
            corners = table.create(8),
            projected = {},

            hidden = true,
            pending = false,

            hasHinge = false,
            hasDefaultHigh = false,
            hasAIMesh = false,
            hasAIPrefix = false
        }

        cache[model] = data

        local scheduleRefresh

        local function watchNames()
            local present = {}

            for _, object in ipairs(model:GetDescendants()) do
                if isWorldModelExcluded(object) then
                    continue
                end

                if object:IsA("BasePart")
                    or object:IsA("Model") then

                    present[object] = true

                    if not data.nameEvents[object] then
                        data.nameEvents[object] =
                            object:GetPropertyChangedSignal("Name")
                            :Connect(function()
                                if not alive
                                    or cache[model] ~= data then

                                    return
                                end

                                if object:IsA("BasePart")
                                    and object.Name == "DefaultHigh" then

                                    data.hasDefaultHigh = true
                                end

                                if hasAIPrefix(object) then
                                    data.hasAIPrefix = true

                                    if object:IsA("MeshPart") then
                                        data.hasAIMesh = true
                                    end
                                end

                                refreshExclusion(model, data)
                                scheduleRefresh()
                            end)
                    end
                end
            end

            for object, connection in pairs(data.nameEvents) do
                if not present[object] then
                    connection:Disconnect()
                    data.nameEvents[object] = nil
                end
            end
        end

        scheduleRefresh = function()
            if not alive
                or data.pending
                or cache[model] ~= data then

                return
            end

            if isWorldModelExcluded(model) then
                remove(model)
                return
            end

            data.pending = true

            task.defer(function()
                data.pending = false

                if not alive
                    or cache[model] ~= data then

                    return
                end

                if isWorldModelExcluded(model)
                    or not model:IsDescendantOf(Workspace) then

                    remove(model)
                    return
                end

                refreshRig(model, data)

                if cache[model] == data then
                    watchNames()
                end
            end)
        end

        data.Refresh = scheduleRefresh

        refreshRig(model, data)

        if cache[model] ~= data then
            return
        end

        watchNames()

        data.events[#data.events + 1] =
            model.DescendantAdded:Connect(function(object)
                if not alive
                    or cache[model] ~= data then

                    return
                end

                if isWorldModelExcluded(model) then
                    remove(model)
                    return
                end

                if isWorldModelExcluded(object) then
                    return
                end

                if object:IsA("HingeConstraint") then
                    data.hasHinge = true
                end

                if object:IsA("BasePart")
                    and object.Name == "DefaultHigh" then

                    data.hasDefaultHigh = true
                end

                if hasAIPrefix(object) then
                    data.hasAIPrefix = true

                    if object:IsA("MeshPart") then
                        data.hasAIMesh = true
                    end
                end

                refreshExclusion(model, data)
                scheduleRefresh()
            end)

        data.events[#data.events + 1] =
            model.DescendantRemoving:Connect(scheduleRefresh)

        data.events[#data.events + 1] =
            model:GetPropertyChangedSignal("Name")
            :Connect(function()
                if hasAIPrefix(model) then
                    data.hasAIPrefix = true
                end

                refreshExclusion(model, data)
                scheduleRefresh()
            end)

        data.events[#data.events + 1] =
            model:GetPropertyChangedSignal("PrimaryPart")
            :Connect(scheduleRefresh)

        data.events[#data.events + 1] =
            model.AncestryChanged:Connect(function()
                if isWorldModelExcluded(model)
                    or not model:IsDescendantOf(Workspace) then

                    remove(model)
                else
                    scheduleRefresh()
                end
            end)

        for _, attribute in ipairs({
            "NPC",
            "IsNPC",
            "AI",
            "OwnerUserId"
        }) do
            data.events[#data.events + 1] =
                model:GetAttributeChangedSignal(attribute)
                :Connect(scheduleRefresh)
        end
    end

    local function discover(object)
        if not alive
            or isWorldModelExcluded(object) then

            return
        end

        if object:IsA("Humanoid")
            or object:IsA("AnimationController") then

            local model = object.Parent

            if model and cache[model] then
                cache[model].Refresh()
            else
                register(model)
            end

        elseif object:IsA("Model") then
            if customCharacter(object)
                or explicitlyNPC(object)
                or object:FindFirstChildOfClass("Humanoid")
                or object:FindFirstChildOfClass("AnimationController") then

                register(object)
            end
        end
    end

    connect(Workspace.DescendantAdded, discover)

    connect(Workspace.DescendantRemoving, function(object)
        if cache[object] then
            remove(object)
        end
    end)

    connect(player.DescendantAdded, function(object)
        if not isWorldModelExcluded(object) then
            return
        end

        if cache[object] then
            remove(object)
        end

        if object:IsA("Model")
            or object.Name == "WorldModel" then

            for model in pairs(cache) do
                if isWorldModelExcluded(model) then
                    remove(model)
                end
            end
        end
    end)

    for _, tag in ipairs({"NPC", "AI"}) do
        connect(
            CollectionService:GetInstanceAddedSignal(tag),
            function(object)
                if not object:IsA("Model")
                    or isWorldModelExcluded(object) then

                    return
                end

                if cache[object] then
                    cache[object].Refresh()
                else
                    register(object)
                end
            end
        )

        connect(
            CollectionService:GetInstanceRemovedSignal(tag),
            function(object)
                if cache[object] then
                    cache[object].Refresh()
                end
            end
        )
    end

    for _, object in ipairs(Workspace:GetDescendants()) do
        discover(object)
    end

    local function valid(model, data)
        if isWorldModelExcluded(model)
            or not model:IsDescendantOf(Workspace)
            or not data.eligible
            or not data.root
            or isWorldModelExcluded(data.root)
            or not data.root:IsDescendantOf(model)
            or model:GetAttribute("Dead") == true then

            return false
        end

        if data.humanoid then
            return data.humanoid.Parent == model
                and data.humanoid.Health > 0
        end

        local health = model:GetAttribute("Health")

        return type(health) ~= "number"
            or health > 0
    end

    local function canTarget(model, data)
        if not valid(model, data) then
            return false
        end

        if isWorldModelExcluded(model)
            or isSelf(model, data)
            or data.aimExcluded
            or data.hasHinge then

            return false
        end

        if data.isNPC and not S.TargetNPCs then
            return false
        end

        return true
    end

    local function canRender(model, data)
        if not valid(model, data) then
            return false
        end

        if isWorldModelExcluded(model)
            or isSelf(model, data)
            or data.visualExcluded then

            return false
        end

        if data.hasAIPrefix then
            return S.NPCESP == true
        end

        return true
    end

    local function project(camera, position)
        local point = camera:WorldToViewportPoint(position)

        if point.Z <= 0.1 then
            return nil
        end

        return Vector2.new(point.X, point.Y)
    end

    local function drawLine(line, a, b, viewport)
        if not a or not b
            or (a.X < 0 and b.X < 0)
            or (a.Y < 0 and b.Y < 0)
            or (a.X > viewport.X and b.X > viewport.X)
            or (a.Y > viewport.Y and b.Y > viewport.Y) then

            hideLine(line)
            return
        end

        line.Main.From = a
        line.Main.To = b

        line.Outline.From = a
        line.Outline.To = b

        if line.Main.Color ~= S.Color then
            line.Main.Color = S.Color
        end

        line.Main.Visible = true
        line.Outline.Visible = true
    end

    local function updateDistance(data, distance, x, y, viewport)
        if not S.DistanceESP
            or x < 0
            or x > viewport.X
            or y < 0
            or y > viewport.Y - 15 then

            hideDistance(data)
            return
        end

        data.distanceLabel =
            data.distanceLabel or newDistance()

        local label = data.distanceLabel
        local rounded = math.round(distance)

        if data.lastDistance ~= rounded then
            data.lastDistance = rounded
            label.Text = tostring(rounded) .. " studs"
        end

        if label.Color ~= S.Color then
            label.Color = S.Color
        end

        label.Position = Vector2.new(x, y)
        label.Visible = true
    end

    local function updateBoxes(camera, model, data, viewport, distance)
        local need2D = S.Box2D or S.DistanceESP
        local need3D = S.Box3D

        if not need2D and not need3D then
            hideLines(data.box2D)
            hideLines(data.box3D)
            hideDistance(data)
            return
        end

        local basis = data.root.CFrame

        local minX, minY = math.huge, math.huge
        local maxX, maxY = -math.huge, -math.huge

        local lx, ly, lz = math.huge, math.huge, math.huge
        local hx, hy, hz = -math.huge, -math.huge, -math.huge

        local found = false
        local nearPlane = false

        for _, part in ipairs(data.body) do
            if isWorldModelExcluded(part)
                or not part:IsDescendantOf(model) then

                continue
            end

            found = true

            local cf = part.CFrame
            local half = part.Size * 0.5

            if need3D then
                local x, y, z,
                    r00, r01, r02,
                    r10, r11, r12,
                    r20, r21, r22 =
                    basis:ToObjectSpace(cf):GetComponents()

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

                lx = math.min(lx, x - ex)
                ly = math.min(ly, y - ey)
                lz = math.min(lz, z - ez)

                hx = math.max(hx, x + ex)
                hy = math.max(hy, y + ey)
                hz = math.max(hz, z + ez)
            end

            if need2D then
                for _, sign in ipairs(signs) do
                    local point = project(
                        camera,
                        cf:PointToWorldSpace(sign * half)
                    )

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

        if not found then
            hideLines(data.box2D)
            hideLines(data.box3D)
            hideDistance(data)
            return
        end

        local validBounds =
            need2D
            and not nearPlane
            and minX < maxX
            and minY < maxY
            and maxX >= 0
            and maxY >= 0
            and minX <= viewport.X
            and minY <= viewport.Y

        if S.Box2D and validBounds then
            data.box2D = data.box2D or newLines(4)

            local left = math.floor(minX)
            local top = math.floor(minY)
            local right = math.ceil(maxX)
            local bottom = math.ceil(maxY)

            local a = Vector2.new(left, top)
            local b = Vector2.new(right, top)
            local c = Vector2.new(right, bottom)
            local d = Vector2.new(left, bottom)

            drawLine(data.box2D[1], a, b, viewport)
            drawLine(data.box2D[2], b, c, viewport)
            drawLine(data.box2D[3], c, d, viewport)
            drawLine(data.box2D[4], d, a, viewport)
        else
            hideLines(data.box2D)
        end

        if S.DistanceESP and validBounds then
            updateDistance(
                data,
                distance,
                (minX + maxX) * 0.5,
                maxY + 5,
                viewport
            )
        else
            hideDistance(data)
        end

        if need3D then
            local center = Vector3.new(
                (lx + hx) * 0.5,
                (ly + hy) * 0.5,
                (lz + hz) * 0.5
            )

            local half = Vector3.new(
                (hx - lx) * 0.5,
                (hy - ly) * 0.5,
                (hz - lz) * 0.5
            )

            local allValid = true

            for i, sign in ipairs(signs) do
                local point = project(
                    camera,
                    basis:PointToWorldSpace(center + sign * half)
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
                        viewport
                    )
                end
            else
                hideLines(data.box3D)
            end
        else
            hideLines(data.box3D)
        end
    end

    local function updateSkeleton(camera, model, data, viewport)
        if not S.Skeleton or #data.bones == 0 then
            hideLines(data.skeleton)
            return
        end

        if not data.skeleton
            or #data.skeleton ~= #data.bones then

            destroyLines(data.skeleton)
            data.skeleton = newLines(#data.bones)
        end

        local projected = data.projected

        table.clear(projected)

        local function getPoint(part)
            local result = projected[part]

            if result == nil then
                if part:IsDescendantOf(model)
                    and not isWorldModelExcluded(part) then

                    result = project(camera, part.Position)
                        or false
                else
                    result = false
                end

                projected[part] = result
            end

            return result or nil
        end

        for i, bone in ipairs(data.bones) do
            drawLine(
                data.skeleton[i],
                getPoint(bone[1]),
                getPoint(bone[2]),
                viewport
            )
        end
    end

    local renderName =
        "VioletESP_" .. tostring(os.clock())

    RunService:BindToRenderStep(
        renderName,
        Enum.RenderPriority.Camera.Value + 1,
        function()
            if not alive then return end

            local camera = Workspace.CurrentCamera

            if not camera then
                for _, data in pairs(cache) do
                    hideAll(data)
                end

                return
            end

            local viewport = camera.ViewportSize
            local cameraPosition = camera.CFrame.Position

            local distanceLimit = tonumber(S.Distance) or 1500
            local maxDistance = distanceLimit * distanceLimit

            local localPosition = cameraPosition

            if S.DistanceESP then
                local character = player.Character

                if character then
                    local root =
                        character:FindFirstChild("HumanoidRootPart")
                        or character:FindFirstChild("Root")
                        or character:FindFirstChild("Head")

                    if root and root:IsA("BasePart") then
                        localPosition = root.Position
                    end
                else
                    for model, data in pairs(cache) do
                        if isSelf(model, data)
                            and data.root
                            and data.root.Parent then

                            localPosition = data.root.Position
                            break
                        end
                    end
                end
            end

            local enabled =
                S.Enabled
                and (
                    S.Box2D
                    or S.Box3D
                    or S.Skeleton
                    or S.DistanceESP
                )

            for model, data in pairs(cache) do
                if isWorldModelExcluded(model)
                    or not model:IsDescendantOf(Workspace) then

                    remove(model)

                elseif not enabled
                    or not canRender(model, data) then

                    hideAll(data)
                else
                    local offset =
                        data.root.Position - cameraPosition

                    if offset:Dot(offset) > maxDistance then
                        hideAll(data)
                    else
                        data.hidden = false

                        local distance = 0

                        if S.DistanceESP then
                            distance = (
                                data.root.Position - localPosition
                            ).Magnitude
                        end

                        updateBoxes(
                            camera,
                            model,
                            data,
                            viewport,
                            distance
                        )

                        updateSkeleton(
                            camera,
                            model,
                            data,
                            viewport
                        )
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
    end

    return {
        Version = ESP.Version,
        Destroy = destroy,
        CanTarget = canTarget,
        CanRender = canRender,

        GetTargets = function()
            return cache
        end
    }
end

return ESP
