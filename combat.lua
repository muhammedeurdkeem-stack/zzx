local Combat = {}

function Combat.Start(S, ESP)
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    local Workspace = game:GetService("Workspace")
    local Players = game:GetService("Players")

    local player = Players.LocalPlayer
    local connections = {}
    local originals = setmetatable({}, {__mode = "k"})

    local alive = true
    local aiming = false
    local target
    local remainder = Vector2.zero

    local function connect(signal, callback)
        local connection = signal:Connect(callback)
        connections[#connections + 1] = connection
        return connection
    end

    local function destroyDrawing(object)
        if not object then return end

        local ok = pcall(function()
            object:Destroy()
        end)

        if not ok then
            pcall(function()
                object:Remove()
            end)
        end
    end

    local function newCircle(color, thickness, opacity, zindex)
        local circle = Drawing.new("Circle")

        circle.Visible = false
        circle.Filled = false
        circle.NumSides = 96
        circle.Thickness = thickness
        circle.Transparency = opacity
        circle.Color = color
        circle.ZIndex = zindex
        circle.Radius = S.AimFOV

        return circle
    end

    local circle = newCircle(
        Color3.fromRGB(235, 235, 240),
        1, 0.85, 4
    )

    local outline = newCircle(
        Color3.fromRGB(8, 8, 10),
        2.5, 0.45, 3
    )

    local function resetAim()
        target = nil
        remainder = Vector2.zero
    end

    local function hideFOV()
        circle.Visible = false
        outline.Visible = false
    end

    local function setRecoil(enabled)
        if not enabled then
            for object, value in pairs(originals) do
                pcall(function()
                    if rawget(object, "RecoilForce") == 0 then
                        rawset(object, "RecoilForce", value)
                    end
                end)
            end

            table.clear(originals)

            return true
        end

        if type(getgc) ~= "function" then
            return false
        end

        local ok, objects = pcall(getgc, true)

        if not ok or type(objects) ~= "table" then
            return false
        end

        local modified = false

        for _, object in pairs(objects) do
            if type(object) == "table"
                and not table.isfrozen(object) then

                local value = rawget(object, "RecoilForce")

                if type(value) == "number" then
                    if originals[object] == nil then
                        originals[object] = value
                    end

                    if pcall(rawset, object, "RecoilForce", 0) then
                        modified = true
                    end
                end
            end
        end

        return modified
    end

    local function valid(model, data)
        return model ~= player.Character
            and model:IsDescendantOf(Workspace)
            and data.humanoid.Parent == model
            and data.humanoid.Health > 0
            and not data.isNPC
            and data.root ~= nil
            and data.root.Parent ~= nil
    end

    local function aimOrigin(camera)
        if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
            return camera.ViewportSize * 0.5
        end

        local inset = GuiService:GetGuiInset()

        return UIS:GetMouseLocation() - inset
    end

    local function updateFOV(origin)
        if not S.ShowFOV
            or not S.AimEnabled
            or S.MenuOpen then

            hideFOV()
            return
        end

        circle.Position = origin
        outline.Position = origin

        if circle.Radius ~= S.AimFOV then
            circle.Radius = S.AimFOV
            outline.Radius = S.AimFOV
        end

        outline.Visible = true
        circle.Visible = true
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
        if not valid(model, data) then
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

        local projected, visible =
            camera:WorldToViewportPoint(part.Position)

        if not visible or projected.Z <= 0.1 then
            return nil
        end

        local screen = Vector2.new(
            projected.X,
            projected.Y
        )

        local delta = screen - origin
        local distance = delta:Dot(delta)

        if distance > S.AimFOV * S.AimFOV then
            return nil
        end

        return screen, distance
    end

    local function updateAim(camera, dt, origin)
        if not aiming
            or not S.AimEnabled
            or S.MenuOpen
            or type(mousemoverel) ~= "function" then

            resetAim()
            return
        end

        local cache = ESP.GetTargets()
        local point

        if target and cache[target] then
            point = candidate(
                camera,
                target,
                cache[target],
                origin
            )
        end

        if not point then
            target = nil

            local best = math.huge

            for model, data in pairs(cache) do
                local position, distance = candidate(
                    camera,
                    model,
                    data,
                    origin
                )

                if position and distance < best then
                    best = distance
                    point = position
                    target = model
                end
            end
        end

        if not point then
            remainder = Vector2.zero
            return
        end

        local smoothing = S.MouseSmoothing / 100
        local speed = S.AimSensitivity / 100
        local response = 3 + (1 - smoothing) * 45

        local alpha = math.clamp(
            (1 - math.exp(
                -response * math.min(dt, 0.1)
            )) * speed,
            0, 1
        )

        local movement =
            (point - origin) * alpha + remainder

        local x = math.round(movement.X)
        local y = math.round(movement.Y)

        remainder = movement - Vector2.new(x, y)

        if x ~= 0 or y ~= 0 then
            mousemoverel(x, y)
        end
    end

    connect(UIS.InputBegan, function(input, processed)
        if processed or S.MenuOpen then
            return
        end

        if input.UserInputType
            == Enum.UserInputType.MouseButton2 then

            aiming = true
        end
    end)

    connect(UIS.InputEnded, function(input)
        if input.UserInputType
            == Enum.UserInputType.MouseButton2 then

            aiming = false
            resetAim()
        end
    end)

    connect(UIS.WindowFocusReleased, function()
        aiming = false

        resetAim()
        hideFOV()
    end)

    local renderName =
        "VioletCombat_" .. tostring(os.clock())

    RunService:BindToRenderStep(
        renderName,
        Enum.RenderPriority.Camera.Value + 2,
        function(dt)
            local camera = Workspace.CurrentCamera

            if not camera then
                hideFOV()
                resetAim()
                return
            end

            local origin = aimOrigin(camera)

            updateFOV(origin)
            updateAim(camera, dt, origin)
        end
    )

    local function destroy()
        if not alive then return end

        alive = false
        aiming = false

        RunService:UnbindFromRenderStep(renderName)

        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end

        setRecoil(false)
        resetAim()

        destroyDrawing(circle)
        destroyDrawing(outline)

        table.clear(connections)
    end

    return {
        Destroy = destroy,
        SetRecoil = setRecoil
    }
end

return Combat
