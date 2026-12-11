local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"

local HttpService = game:GetService("HttpService")

local S = {
    Enabled = true,
    Box2D = true,
    Box3D = false,
    Skeleton = false,
    Chams = false,
    NPCESP = false,

    Distance = 1500,
    Color = Color3.new(1, 1, 1),
    ChamsColor = Color3.fromRGB(163, 92, 232),

    AimEnabled = false,
    AimMode = "Mouse",
    AimPart = "Head",
    AimSensitivity = 50,
    MouseSmoothing = 50,
    MemorySmoothing = 50,
    AimFOV = 250,
    MemoryMethod = "CFrame",

    NoRecoil = false,
    MenuOpen = true,
    MenuKey = Enum.KeyCode.RightShift
}

local ConfigPath = "violet_settings.json"

local canSave =
    type(readfile) == "function"
    and type(writefile) == "function"

local saveKeys = {
    "Enabled", "Box2D", "Box3D",
    "Skeleton", "Chams", "NPCESP",
    "Distance", "Color", "ChamsColor",
    "AimEnabled", "AimMode", "AimPart",
    "AimSensitivity", "MouseSmoothing",
    "MemorySmoothing", "AimFOV",
    "MemoryMethod", "NoRecoil"
}

local function loadSettings()
    if not canSave then return end

    pcall(function()
        local data = HttpService:JSONDecode(readfile(ConfigPath))

        for _, key in ipairs(saveKeys) do
            local value = data[key]
            local original = S[key]

            if typeof(original) == "Color3" then
                if type(value) == "table" and #value == 3 then
                    S[key] = Color3.new(
                        math.clamp(value[1], 0, 1),
                        math.clamp(value[2], 0, 1),
                        math.clamp(value[3], 0, 1)
                    )
                end
            elseif type(value) == type(original) then
                S[key] = value
            end
        end
    end)

    S.Distance = math.clamp(S.Distance, 100, 3000)
    S.AimFOV = math.clamp(S.AimFOV, 50, 600)
    S.AimSensitivity = math.clamp(S.AimSensitivity, 1, 100)
    S.MouseSmoothing = math.clamp(S.MouseSmoothing, 0, 100)
    S.MemorySmoothing = math.clamp(S.MemorySmoothing, 0, 100)

    if S.AimMode ~= "Mouse" and S.AimMode ~= "Memory" then
        S.AimMode = "Mouse"
    end
end

local saveVersion = 0

local function saveSettings()
    if not canSave then return end

    pcall(function()
        local data = {}

        for _, key in ipairs(saveKeys) do
            local value = S[key]

            if typeof(value) == "Color3" then
                data[key] = {value.R, value.G, value.B}
            else
                data[key] = value
            end
        end

        writefile(ConfigPath, HttpService:JSONEncode(data))
    end)
end

local function scheduleSave()
    saveVersion += 1

    local version = saveVersion

    task.delay(0.4, function()
        if version == saveVersion then
            saveSettings()
        end
    end)
end

local originals = setmetatable({}, {__mode = "k"})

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

    local modified = 0

    for _, object in pairs(objects) do
        if type(object) == "table" and not table.isfrozen(object) then
            local value = rawget(object, "RecoilForce")

            if type(value) == "number" then
                if originals[object] == nil then
                    originals[object] = value
                end

                if pcall(rawset, object, "RecoilForce", 0) then
                    modified += 1
                end
            end
        end
    end

    return modified > 0
end

local function change(key, value)
    if key == "NoRecoil" then
        if not setRecoil(value) then
            return false
        end
    end

    S[key] = value
    scheduleSave()

    return true
end

local function loadModule(name)
    local source = game:HttpGet(BASE .. name .. ".lua")
    local chunk, err = loadstring(source, "@" .. name .. ".lua")

    assert(chunk, err)

    local module = chunk()

    assert(
        type(module) == "table"
        and type(module.Start) == "function",
        "Invalid module: " .. name
    )

    return module
end

loadSettings()

local ESP = loadModule("esp")
local UI = loadModule("ui")

local renderer
local interface
local unloaded = false

local function unload()
    if unloaded then return end

    unloaded = true
    saveVersion += 1

    saveSettings()
    setRecoil(false)

    if renderer then
        pcall(renderer.Destroy)
    end

    if interface then
        pcall(interface.Destroy)
    end
end

local ok, err = pcall(function()
    if S.NoRecoil and not setRecoil(true) then
        S.NoRecoil = false
    end

    renderer = ESP.Start(S)

    interface = UI.Start(
        S,
        change,
        renderer.GetCount,
        unload
    )
end)

if not ok then
    unload()
    error("[Violet] " .. tostring(err))
end

return {
    Destroy = unload,
    Settings = S
}
