local function isNPC(model)
    for _, object in ipairs(model:GetDescendants()) do
        if object:IsA("MeshPart") then
            if string.sub(string.upper(object.Name), 1, 2) == "AI" then
                return true
            end
        end
    end

    return false
end

local function isBodyPart(object, model)
    if not object:IsA("BasePart") then
        return false
    end

    local parent = object.Parent

    while parent and parent ~= model do
        if parent:IsA("Accessory") or parent:IsA("Tool") then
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
            and string.sub(string.upper(object.Name), 1, 2) == "AI" then

            data.isNPC = true
        end

        if isBodyPart(object, model) then
            local name = object.Name

            if allowed[name]
                or name == "Root"
                or name == "HumanoidRootPart" then

                local previous = data.parts[name]

                if not previous or object.Parent == model then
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
        if not object:IsA("BasePart") then return end
        if data.pending then return end

        data.pending = true

        task.defer(function()
            data.pending = false

            if cache[model] == data then
                refreshRig(model, data)
            end
        end)
    end

    data.events[1] =
        model.DescendantAdded:Connect(scheduleRefresh)

    data.events[2] =
        model.DescendantRemoving:Connect(scheduleRefresh)
end

local function canRender(model, data)
    return S.Enabled
        and model ~= player.Character
        and data.h.Parent == model
        and data.h.Health > 0
        and (not data.isNPC or S.NPCESP)
end
