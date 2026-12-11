
local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"
local HttpService = game:GetService("HttpService")

local S = {
    Enabled = true,
    Box2D = true,
    Box3D = false,
    Skeleton = false,
    NPCESP = false,

    Distance = 1500,
    Color = Color3.new(1, 1, 1),

    AimEnabled = false,
    AimPart = "Head",
    AimSensitivity = 50,
    MouseSmoothing = 50,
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
    "Enabled",
    "Box2D",
    "Box3D",
    "Skeleton",
    "NPCESP",
    "AimEnabled",
    "NoRecoil"
}

local numberKeys = {
    Distance = {100, 3000},
    AimSensitivity = {1, 100},
    MouseSmoothing = {0, 100},
    AimFOV = {50, 600}
}

local targetOptions = {
    "Head",
    "UpperTorso",
    "LowerTorso",
    "Root"
}

local function validNumber(value)
    return type(value) == "number"
        and value == value
        and math.abs(value) < math.huge
end

local function loadSettings()
    if not canSave then return end

    local ok, data = pcall(function()
        return HttpService:JSONDecode(
            readfile(ConfigPath)
        )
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

    if table.find(targetOptions, data.AimPart) then
        S.AimPart = data.AimPart
    end

    local rgb = data.Color

    if type(rgb) == "table"
        and validNumber(rgb[1])
        and validNumber(rgb[2])
        and validNumber(rgb[3]) then

        local divisor = 255

        if (data.Version or 0) < 3
            and math.max(rgb[1], rgb[2], rgb[3]) <= 1 then
            divisor = 1
        end

        S.Color = Color3.new(
            math.clamp(rgb[1] / divisor, 0, 1),
            math.clamp(rgb[2] / divisor, 0, 1),
            math.clamp(rgb[3] / divisor, 0, 1)
        )
    end
end

local unloaded = false
local saveTask

local function saveSettings()
    if not canSave then return end

    pcall(function()
        local data = {
            Version = 4,
            AimPart = S.AimPart,
            Color = {
                math.round(S.Color.R * 255),
                math.round(S.Color.G * 255),
                math.round(S.Color.B * 255)
            }
        }

        for _, key in ipairs(boolKeys) do
            data[key] = S[key]
        end

        for key in pairs(numberKeys) do
            data[key] = S[key]
        end

        writefile(
            ConfigPath,
            HttpService:JSONEncode(data)
        )
    end)
end

local function scheduleSave()
    if not canSave then return end

    if saveTask then
        task.cancel(saveTask)
    end

    saveTask = task.delay(0.45, function()
        saveTask = nil

        if not unloaded then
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

    return modified > 0
end

local function change(key, value)
    if unloaded or S[key] == nil then
        return false
    end

    if S[key] == value then
        return true
    end

    if key == "NoRecoil" then
        if not setRecoil(value) then
            return false
        end
    end

    if numberKeys[key] then
        if not validNumber(value) then
            return false
        end

        local limits = numberKeys[key]

        value = math.clamp(
            value,
            limits[1],
            limits[2]
        )
    end

    S[key] = value
    scheduleSave()

    return true
end

local function loadModule(name)
    local source = game:HttpGet(
        BASE .. name .. ".lua"
    )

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

    if saveTask then
        task.cancel(saveTask)
        saveTask = nil
    end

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
        unload,
        saveSettings
    )
end)

if not ok then
    unload()
    error("[Violet] " .. tostring(err))
end

local session = {
    Settings = S,
    Destroy = unload
}

environment.VioletSession = session

return session
