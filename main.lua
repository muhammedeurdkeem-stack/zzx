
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
    MemoryMethod = "CFrame",
    AimFOV = 250,

    NoRecoil = false,
    MenuOpen = true,
    MenuKey = Enum.KeyCode.RightShift
}

local ConfigPath = "violet_settings.json"

local canSave =
    type(readfile) == "function"
    and type(writefile) == "function"

local boolKeys = {
    "Enabled", "Box2D", "Box3D",
    "Skeleton", "Chams", "NPCESP",
    "AimEnabled", "NoRecoil"
}

local numberKeys = {
    Distance = {100, 3000},
    AimSensitivity = {1, 100},
    MouseSmoothing = {0, 100},
    MemorySmoothing = {0, 100},
    AimFOV = {50, 600}
}

local colorKeys = {
    "Color",
    "ChamsColor"
}

local stringKeys = {
    AimMode = {"Mouse", "Memory"},
    AimPart = {"Head", "UpperTorso", "LowerTorso", "Root"},
    MemoryMethod = {"CFrame", "Focus"}
}

local function validNumber(n)
    return type(n) == "number"
        and n == n
        and math.abs(n) < math.huge
end

local function loadSettings()
    if not canSave then return end

    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(ConfigPath))
    end)

    if not ok or type(data) ~= "table" then
        return
    end

    for _, key in ipairs(boolKeys) do
        if type(data[key]) == "boolean" then
            S[key] = data[key]
        end
    end

    for key, limits in pairs(numberKeys) do
        if validNumber(data[key]) then
            S[key] = math.clamp(
                data[key],
                limits[1],
                limits[2]
            )
        end
    end

    for key, values in pairs(stringKeys) do
        if table.find(values, data[key]) then
            S[key] = data[key]
        end
    end

    for _, key in ipairs(colorKeys) do
        local rgb = data[key]

        if type(rgb) == "table"
            and validNumber(rgb[1])
            and validNumber(rgb[2])
            and validNumber(rgb[3]) then

            S[key] = Color3.fromRGB(
                math.clamp(rgb[1], 0, 255),
                math.clamp(rgb[2], 0, 255),
                math.clamp(rgb[3], 0, 255)
            )
        end
    end
end

local saveVersion = 0
local unloaded = false

local function saveSettings()
    if not canSave then return end

    local ok, err = pcall(function()
        local data = {Version = 3}

        for _, key in ipairs(boolKeys) do
            data[key] = S[key]
        end

        for key in pairs(numberKeys) do
            data[key] = S[key]
        end

        for key in pairs(stringKeys) do
            data[key] = S[key]
        end

        for _, key in ipairs(colorKeys) do
            local color = S[key]

            data[key] = {
                math.round(color.R * 255),
                math.round(color.G * 255),
                math.round(color.B * 255)
            }
        end

        writefile(
            ConfigPath,
            HttpService:JSONEncode(data)
        )
    end)

    if not ok then
        warn("[Violet] Config save failed:", err)
    end
end

local function scheduleSave()
    saveVersion += 1
    local version = saveVersion

    task.delay(0.4, function()
        if not unloaded and version == saveVersion then
            saveSettings()
        end
    end)
end

local recoilOriginals = setmetatable({}, {
    __mode = "k"
})

local function setRecoil(enabled)
    if not enabled then
        for object, original in pairs(recoilOriginals) do
            pcall(function()
                if rawget(object, "RecoilForce") == 0 then
                    rawset(object, "RecoilForce", original)
                end
            end)
        end

        table.clear(recoilOriginals)
        return true
    end

    if type(getgc) ~= "function" then
        warn("[Violet] getgc unavailable")
        return false
    end

    local ok, objects = pcall(getgc, true)

    if not ok or type(objects) ~= "table" then
        return false
    end

    local modified = 0

    for _, object in pairs(objects) do
        if type(object) == "table"
            and not table.isfrozen(object) then

            local value = rawget(object, "RecoilForce")

            if type(value) == "number" then
                if recoilOriginals[object] == nil then
                    recoilOriginals[object] = value
                end

                if pcall(rawset, object, "RecoilForce", 0) then
                    modified += 1
                end
            end
        end
    end

    print("[Violet] Recoil tables modified:", modified)

    return modified > 0
end

local function change(key, value)
    if unloaded or S[key] == nil then
        return false
    end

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
    local ok, source = pcall(function()
        return game:HttpGet(BASE .. name .. ".lua")
    end)

    assert(ok, "Download failed: " .. name)

    local chunk, err = loadstring(
        source,
        "@" .. name .. ".lua"
    )

    assert(chunk, err)

    local module = chunk()

    assert(
        type(module) == "table"
        and type(module.Start) == "function",
        "Invalid module: " .. name
    )

    return module
end

local environment =
    type(getgenv) == "function"
    and getgenv()
    or _G

if type(environment.VioletSession) == "table"
    and type(environment.VioletSession.Destroy) == "function" then

    pcall(environment.VioletSession.Destroy)
end

loadSettings()

local renderer
local interface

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

    environment.VioletSession = nil
end

local ok, err = pcall(function()
    local ESP = loadModule("esp")
    local UI = loadModule("ui")

    if S.NoRecoil and not setRecoil(true) then
        S.NoRecoil = false
    end

    renderer = ESP.Start(S)

    interface = UI.Start(
        S,
        change,
        renderer.GetCount,
        unload,
        saveSettings
    )
end)

if not ok then
    unload()
    error("[Violet] " .. tostring(err))
end

local session = {
    Destroy = unload,
    Settings = S
}

environment.VioletSession = session

return session
