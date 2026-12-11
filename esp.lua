local ESP = {}

function ESP.Start(S)
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local CollectionService = game:GetService("CollectionService")

    local player = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")

    local cache = {}
    local connections = {}
    local markedOwners = {}
    local alive = true

    local BLACK = Color3.fromRGB(8, 8, 10)
    local MARKER_ASSET = "92347778607419"
    local MATCH_RADIUS = 20
    local MATCH_MARGIN = 8

    local names = {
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

    local function newLine(color, thickness, transparency, zindex)
        local line = Drawing.new("Line")

        line.Visible = false
        line.Color = color
        line.Thickness = thickness
        line.Transparency = transparency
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

    local function hide(lines)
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

        hide(data.box2D)
        hide(data.box3D)
        hide(data.skeleton)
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

        for _, event in ipairs(data.events) do
            event:Disconnect()
        end

        clearVisuals(data)
    end

    local function customCharacter(model)
        return model.Name == "Male"
            or model.Name == "Female"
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
                local owner = Players:GetPlayerFromCharacter(current)

                if owner then
                    return owner
                end

                local userId = current:GetAttribute("OwnerUserId")

                if type(userId) == "number" then
                    local resolved = Players:GetPlayerByUserId(userId)

                    if resolved then
                        return resolved
                    end
                end
            end

            current = current.Parent
        end

        return nil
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

            if parent:IsA("Model") and (
                parent:FindFirstChildOfClass("Humanoid")
                or parent:FindFirstChildOfClass("AnimationController")
            ) then
                return false
            end

            parent = parent.Parent
        end

        return parent == model
    end

    local function refreshExclusion(model, data)
        data.aimExcluded =
            customCharacter(model) and data.hasDefaultHigh

        data.visualExcluded =
            data.aimExcluded
            or (model.Name == "Male" and data.hasHinge)

        if data.visualExcluded then
            clearVisuals(data)
        end
    end

    local function refreshRig(model, data)
        table.clear(data.parts)
        table.clear(data.lowerParts)
        table.clear(data.body)
        table.clear(data.bones)

        data.owner = getOwner(model)
        data.humanoid = model:FindFirstChildOfClass("Humanoid")
        data.controller = model:FindFirstChildOfClass("AnimationController")

        data.hasHinge = false
        data.hasDefaultHigh = false
        data.hasAIMesh = false

        local allParts = {}
        local partSet = {}
        local joints = {}

        for _, object in ipairs(model:GetDescendants()) do
            if object:IsA("HingeConstraint") then
                data.hasHinge = true

            elseif object:IsA("Motor6D") then
                joints[#joints + 1] = object
            end

            if object:IsA("BasePart")
                and object.Name == "DefaultHigh" then

                data.hasDefaultHigh = true
            end

            if object:IsA("MeshPart")
                and object.Name:sub(1, 2):upper() == "AI" then

                data.hasAIMesh = true
            end

            if isBodyPart(object, model) then
                allParts[#allParts + 1] = object
                partSet[object] = true

                local name = object.Name
                local lower = name:lower()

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

        local npcFlag = explicitlyNPC(model) or data.hasAIMesh

        data.isNPC = data.owner == nil
            and (npcFlag or not customCharacter(model))

        data.eligible =
            data.humanoid ~= nil
            or explicitlyNPC(model)
            or customCharacter(model)
            or (data.controller ~= nil and data.hasAIMesh)

        data.root = nil

        for _, name in ipairs(rootNames) do
            if data.lowerParts[name] then
                data.root = data.lowerParts[name]
                break
            end
        end

        if not data.root
            and model.PrimaryPart
            and partSet[model.PrimaryPart] then

            data.root = model.PrimaryPart
        end

        data.root = data.root or allParts[1]

        for _, name in ipairs(names) do
            local part = data.lowerParts[name:lower()]

            if part then
                data.body[#data.body + 1] = part
            end
        end

        if #data.body < 3 then
            table.clear(data.body)

            for _, part in ipairs(allParts) do
                if part.Transparency < 1
                    and part.Name ~= "DefaultHigh" then

                    data.body[#data.body + 1] = part
                end
            end

            if #data.body == 0 and data.root then
                data.body[1] = data.root
            end
        end

        local standardBones =
            data.lowerParts.uppertorso and bones15 or bones6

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
        if not model
            or not model:IsA("Model")
            or cache[model]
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
            corners = table.create(8),
            projected = {},
            hidden = true,
            pending = false,
            taggedTeam = false
        }

        cache[model] = data

        refreshRig(model, data)

        local function scheduleRefresh()
            if data.pending then return end

            data.pending = true

            task.defer(function()
                data.pending = false

                if alive and cache[model] == data then
                    refreshRig(model, data)
                end
            end)
        end

        data.events[#data.events + 1] =
            model.DescendantAdded:Connect(function(object)
                if object:IsA("HingeConstraint") then
                    data.hasHinge = true
                    refreshExclusion(model, data)

                elseif object:IsA("BasePart")
                    and object.Name == "DefaultHigh" then

                    data.hasDefaultHigh = true
                    refreshExclusion(model, data)
                end

                scheduleRefresh()
            end)

        data.events[#data.events + 1] =
            model.DescendantRemoving:Connect(scheduleRefresh)

        data.events[#data.events + 1] =
            model:GetPropertyChangedSignal("Name"):Connect(
                scheduleRefresh
            )

        data.events[#data.events + 1] =
            model:GetPropertyChangedSignal("PrimaryPart"):Connect(
                scheduleRefresh
            )

        for _, attribute in ipairs({
            "NPC", "IsNPC", "AI", "OwnerUserId"
        }) do
            data.events[#data.events + 1] =
                model:GetAttributeChangedSignal(attribute):Connect(
                    scheduleRefresh
                )
        end
    end

    local function discover(object)
        if object:IsA("Humanoid")
            or object:IsA("AnimationController") then

            register(object.Parent)

        elseif object:IsA("Model") then
            if explicitlyNPC(object)
                or customCharacter(object) then

                register(object)
            end

        elseif object:IsA("MeshPart")
            and object.Name:sub(1, 2):upper() == "AI" then

            local model = object:FindFirstAncestorOfClass("Model")

            if model then
                register(model)
            end
        end
    end

    connect(Workspace.DescendantAdded, discover)

    connect(Workspace.DescendantRemoving, function(object)
        if cache[object] then
            remove(object)
        end
    end)

    for _, tag in ipairs({"NPC", "AI"}) do
        connect(
            CollectionService:GetInstanceAddedSignal(tag),
            function(object)
                if object:IsA("Model") then
                    if cache[object] then
                        refreshRig(object, cache[object])
                    else
                        register(object)
                    end
                end
            end
        )

        connect(
            CollectionService:GetInstanceRemovedSignal(tag),
            function(object)
                if cache[object] then
                    refreshRig(object, cache[object])
                end
            end
        )
    end

    for _, object in ipairs(Workspace:GetDescendants()) do
        discover(object)
    end

    local function valid(model, data)
        if not model:IsDescendantOf(Workspace)
            or not data.eligible
            or not data.root
            or not data.root:IsDescendantOf(model)
            or model:GetAttribute("Dead") == true then

            return false
        end

        if data.humanoid then
            return data.humanoid.Parent == model
                and data.humanoid.Health > 0
        end

        local health = model:GetAttribute("Health")

        return type(health) ~= "number" or health > 0
    end

    local function normalizeName(name)
        return name:gsub("<[^>]+>", "")
            :gsub("^%s+", "")
            :gsub("%s+$", "")
            :lower()
    end

    local function resolvePlayer(name)
        name = normalizeName(name)

        local result

        for _, other in ipairs(Players:GetPlayers()) do
            if other.Name:lower() == name
                or other.DisplayName:lower() == name then

                if result and result ~= other then
                    return nil
                end

                result = other
            end
        end

        return result
    end

    local function visibleGui(object, root)
        local current = object

        while current and current ~= root do
            if current:IsA("GuiObject")
                and not current.Visible then

                return false
            end

            current = current.Parent
        end

        return current == root and root.Enabled
    end

    local function getMarkers()
        local markers = {}

        local interface = playerGui:FindFirstChild("TagInterface")

        if not interface
            or not interface:IsA("ScreenGui")
            or not interface.Enabled then

            return markers
        end

        local container = interface:FindFirstChild("Frame")

        if not container then return markers end

        for _, frame in ipairs(container:GetChildren()) do
            if not frame:IsA("Frame") then
                continue
            end

            local icon = frame:FindFirstChild("1")
            local label = frame:FindFirstChild("2")
            local distance = frame:FindFirstChild("3")

            if not icon
                or not icon:IsA("ImageLabel")
                or not icon.Image:find(MARKER_ASSET, 1, true)
                or not label
                or not label:IsA("TextLabel")
                or not distance
                or not distance:IsA("TextLabel")
                or not visibleGui(icon, interface)
                or label.Text == "" then

                continue
            end

            local owner = resolvePlayer(label.Text)

            if owner then
                markedOwners[owner] = true
            end

            markers[#markers + 1] = {
                owner = owner,
                name = label.Text,
                distance = distance.Text,
                position = icon.AbsolutePosition
                    + icon.AbsoluteSize * 0.5
            }
        end

        return markers
    end

    local function markerPoints(camera, data)
        local points = {}

        local parts = {
            data.lowerParts.uppertorso or false,
            data.lowerParts.lowertorso or false,
            data.lowerParts.torso or false,
            data.root or false
        }

        local seen = {}

        for _, part in ipairs(parts) do
            if part and part.Parent and not seen[part] then
                seen[part] = true

                local p, visible =
                    camera:WorldToScreenPoint(part.Position)

                if visible and p.Z > 0.1 then
                    points[#points + 1] = Vector2.new(p.X, p.Y)
                end
            end
        end

        return points
    end

    local function updateTeamCheck(camera)
        table.clear(markedOwners)

        for _, data in pairs(cache) do
            data.taggedTeam = false
        end

        if not S.TeamCheck then return end

        local markers = getMarkers()

        if #markers == 0 then return end

        local candidates = {}

        for model, data in pairs(cache) do
            if data.owner and markedOwners[data.owner] then
                data.taggedTeam = true

            elseif not data.owner
                and not data.isNPC
                and not data.aimExcluded
                and not data.visualExcluded
                and valid(model, data) then

                local points = markerPoints(camera, data)

                if #points > 0 then
                    candidates[#candidates + 1] = {
                        data = data,
                        points = points
                    }
                end
            end
        end

        local assignments = {}

        for _, marker in ipairs(markers) do
            local best
            local bestDistance = math.huge
            local secondDistance = math.huge

            for _, candidate in ipairs(candidates) do
                local nearest = math.huge

                for _, point in ipairs(candidate.points) do
                    nearest = math.min(
                        nearest,
                        (point - marker.position).Magnitude
                    )
                end

                if nearest < bestDistance then
                    secondDistance = bestDistance
                    bestDistance = nearest
                    best = candidate

                elseif nearest < secondDistance then
                    secondDistance = nearest
                end
            end

            if best
                and bestDistance <= MATCH_RADIUS
                and secondDistance - bestDistance >= MATCH_MARGIN then

                assignments[best.data] =
                    (assignments[best.data] or 0) + 1
            end
        end

        for data, amount in pairs(assignments) do
            if amount == 1 then
                data.taggedTeam = true
            end
        end
    end

    local function isTeammate(data)
        if not S.TeamCheck then return false end

        if data.taggedTeam then
            return true
        end

        local owner = data.owner

        if not owner then return false end

        if markedOwners[owner] then
            return true
        end

        return player.Team ~= nil
            and not player.Neutral
            and not owner.Neutral
            and player.Team == owner.Team
    end

    local function isSelf(model, data)
        return model == player.Character
            or data.owner == player
    end

    local function canTarget(model, data)
        return valid(model, data)
            and not isSelf(model, data)
            and not data.aimExcluded
            and not isTeammate(data)
            and (not data.isNPC or S.TargetNPCs)
    end

    local function canRender(model, data)
        if not valid(model, data) then
            return false
        end

        if isSelf(model, data) then
            return S.SelfESP == true
        end

        return not data.visualExcluded
            and not isTeammate(data)
            and (not data.isNPC or S.NPCESP)
    end

    local function project(camera, position)
        local p = camera:WorldToViewportPoint(position)

        if p.Z <= 0.1 then
            return nil
        end

        return Vector2.new(p.X, p.Y)
    end

    local function drawLine(line, a, b, view)
        if not a or not b
            or (a.X < 0 and b.X < 0)
            or (a.Y < 0 and b.Y < 0)
            or (a.X > view.X and b.X > view.X)
            or (a.Y > view.Y and b.Y > view.Y) then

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

        line.Outline.Visible = true
        line.Main.Visible = true
    end

    local function updateDistance(data, distance, x, y, view)
        if not S.DistanceESP
            or x < 0
            or x > view.X
            or y < 0
            or y > view.Y - 15 then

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

    local function updateBoxes(camera, data, view, distance)
        local needScreen = S.Box2D or S.DistanceESP
        local need3D = S.Box3D

        if not needScreen and not need3D then
            hide(data.box2D)
            hide(data.box3D)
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
            if not part.Parent then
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

                local ex = math.abs(r00) * half.X
                    + math.abs(r01) * half.Y
                    + math.abs(r02) * half.Z

                local ey = math.abs(r10) * half.X
                    + math.abs(r11) * half.Y
                    + math.abs(r12) * half.Z

                local ez = math.abs(r20) * half.X
                    + math.abs(r21) * half.Y
                    + math.abs(r22) * half.Z

                lx = math.min(lx, x - ex)
                ly = math.min(ly, y - ey)
                lz = math.min(lz, z - ez)

                hx = math.max(hx, x + ex)
                hy = math.max(hy, y + ey)
                hz = math.max(hz, z + ez)
            end

            if needScreen then
                for _, sign in ipairs(signs) do
                    local p = project(
                        camera,
                        cf:PointToWorldSpace(sign * half)
                    )

                    if p then
                        minX = math.min(minX, p.X)
                        minY = math.min(minY, p.Y)

                        maxX = math.max(maxX, p.X)
                        maxY = math.max(maxY, p.Y)
                    else
                        nearPlane = true
                    end
                end
            end
        end

        if not found then
            hide(data.box2D)
            hide(data.box3D)
            hideDistance(data)
            return
        end

        local validBounds =
            needScreen
            and not nearPlane
            and minX < maxX
            and minY < maxY
            and maxX >= 0
            and maxY >= 0
            and minX <= view.X
            and minY <= view.Y

        if S.Box2D and validBounds then
            data.box2D = data.box2D or newLines(4)

            local a = Vector2.new(
                math.floor(minX), math.floor(minY)
            )

            local b = Vector2.new(
                math.ceil(maxX), math.floor(minY)
            )

            local c = Vector2.new(
                math.ceil(maxX), math.ceil(maxY)
            )

            local d = Vector2.new(
                math.floor(minX), math.ceil(maxY)
            )

            drawLine(data.box2D[1], a, b, view)
            drawLine(data.box2D[2], b, c, view)
            drawLine(data.box2D[3], c, d, view)
            drawLine(data.box2D[4], d, a, view)
        else
            hide(data.box2D)
        end

        if S.DistanceESP and validBounds then
            updateDistance(
                data,
                distance,
                (minX + maxX) * 0.5,
                maxY + 5,
                view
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
                local p = project(
                    camera,
                    basis:PointToWorldSpace(center + sign * half)
                )

                data.corners[i] = p

                if not p then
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
        if not S.Skeleton or #data.bones == 0 then
            hide(data.skeleton)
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
                result = part.Parent
                    and project(camera, part.Position)
                    or false

                projected[part] = result
            end

            return result or nil
        end

        for i, bone in ipairs(data.bones) do
            drawLine(
                data.skeleton[i],
                getPoint(bone[1]),
                getPoint(bone[2]),
                view
            )
        end
    end

    local renderName =
        "VioletESP_" .. tostring(os.clock())

    RunService:BindToRenderStep(
        renderName,
        Enum.RenderPriority.Camera.Value + 1,
        function()
            local camera = Workspace.CurrentCamera

            if not camera then
                for _, data in pairs(cache) do
                    hideAll(data)
                end

                return
            end

            updateTeamCheck(camera)

            local view = camera.ViewportSize
            local cameraPosition = camera.CFrame.Position
            local maxDistance = S.Distance * S.Distance

            local character = player.Character

            local localRoot = character and (
                character:FindFirstChild("HumanoidRootPart")
                or character:FindFirstChild("Root")
                or character:FindFirstChild("Head")
            )

            local localPosition =
                localRoot and localRoot:IsA("BasePart")
                and localRoot.Position
                or cameraPosition

            local enabled = S.Enabled and (
                S.Box2D
                or S.Box3D
                or S.Skeleton
                or S.DistanceESP
            )

            for model, data in pairs(cache) do
                if not model:IsDescendantOf(Workspace) then
                    remove(model)

                elseif not enabled or not canRender(model, data) then
                    hideAll(data)

                else
                    local offset = data.root.Position - cameraPosition

                    if offset:Dot(offset) > maxDistance then
                        hideAll(data)
                    else
                        data.hidden = false

                        local distance = S.DistanceESP
                            and (data.root.Position - localPosition).Magnitude
                            or 0

                        updateBoxes(camera, data, view, distance)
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
        table.clear(markedOwners)
    end

    return {
        Destroy = destroy,
        CanTarget = canTarget,
        CanRender = canRender,

        GetTargets = function()
            return cache
        end
    }
end

return ESP
