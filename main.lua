local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"
local HttpService = game:GetService("HttpService")
local VERSION = "6.0.0"

local S = {
    Enabled = true,
    Box2D = true,
    Box3D = false,
    Skeleton = false,
    NPCESP = false,
    SelfESP = false,
    DistanceESP = false,
    Distance = 1500,
    Color = Color3.new(1, 1, 1),

    AimEnabled = false,
    TargetNPCs = false,
    AimPart = "Head",
    AimSensitivity = 50,
    MouseSmoothing = 50,
    AimFOV = 250,
    ShowFOV = false,

    NoRecoil = false,

    MenuScale = 1,
    MenuOpen = true,
    MenuKey = Enum.KeyCode.RightShift
}

local ConfigPath = "violet_settings.json"

local boolKeys = {
    "Enabled",
    "Box2D",
    "Box3D",
    "Skeleton",
    "NPCESP",
    "SelfESP",
    "DistanceESP",
    "AimEnabled",
    "TargetNPCs",
    "ShowFOV",
    "NoRecoil"
}

local numberKeys = {
    Distance = {100, 3000},
    AimSensitivity = {1, 100},
    MouseSmoothing = {0, 100},
    AimFOV = {50, 600},
    MenuScale = {0.65, 1.65}
}

local targets = {
    "Head",
    "UpperTorso",
    "LowerTorso",
    "Root"
}

local canSave = type(readfile) == "function"
    and type(writefile) == "function"

local environment = type(getgenv) == "function"
    and getgenv() or _G

local renderer
local combat
local interface
local saveTask
local unloaded = false

local previous = environment.VioletSession

if type(previous) == "table"
    and type(previous.Destroy) == "function" then

    pcall(previous.Destroy)
end

local function finite(value)
    return type(value) == "number"
        and value == value
        and math.abs(value) < math.huge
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
        if finite(data[key]) then
            S[key] = math.clamp(
                data[key], limits[1], limits[2]
            )
        end
    end

    if table.find(targets, data.AimPart) then
        S.AimPart = data.AimPart
    end

    local rgb = data.Color

    if type(rgb) == "table"
        and finite(rgb[1])
        and finite(rgb[2])
        and finite(rgb[3]) then

        local divisor = 255

        if (tonumber(data.Version) or 0) < 3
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

local function saveSettings()
    if not canSave then return end

    pcall(function()
        local data = {
            Version = 9,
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

        writefile(ConfigPath, HttpService:JSONEncode(data))
    end)
end

local function scheduleSave()
    if not canSave or unloaded then return end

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

local function change(key, value)
    if unloaded or S[key] == nil then
        return false
    end

    if numberKeys[key] then
        if not finite(value) then return false end

        local limits = numberKeys[key]

        value = math.clamp(value, limits[1], limits[2])

    elseif key == "AimPart" then
        if not table.find(targets, value) then
            return false
        end

    elseif key == "Color" then
        if typeof(value) ~= "Color3" then
            return false
        end

    elseif type(value) ~= type(S[key]) then
        return false
    end

    if S[key] == value then return true end

    if key == "NoRecoil" then
        if not combat then return false end

        local ok, result = pcall(combat.SetRecoil, value)

        if not ok or not result then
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

    assert(ok and type(source) == "string",
        "[Violet] Download failed: " .. name)

    local chunk, err = loadstring(source, "@" .. name .. ".lua")

    assert(chunk,
        "[Violet] Compilation failed: "
        .. name .. " | " .. tostring(err))

    local module = chunk()

    assert(
        type(module) == "table"
        and type(module.Start) == "function",
        "[Violet] Invalid module: " .. name
    )

    assert(
        module.Version == VERSION,
        "[Violet] Outdated module: " .. name
        .. " | Expected " .. VERSION
        .. " | Received " .. tostring(module.Version)
    )

    return module
end

local function unload()
    if unloaded then return end

    unloaded = true

    if saveTask then
        task.cancel(saveTask)
        saveTask = nil
    end

    saveSettings()

    if interface then
        pcall(interface.Destroy)
        interface = nil
    end

    if combat then
        pcall(combat.Destroy)
        combat = nil
    end

    if renderer then
        pcall(renderer.Destroy)
        renderer = nil
    end

    environment.VioletSession = nil
end

loadSettings()

local ok, err = pcall(function()
    local ESP = loadModule("esp")
    local Combat = loadModule("combat")
    local UI = loadModule("ui")

    renderer = ESP.Start(S)
    combat = Combat.Start(S, renderer)

    if S.NoRecoil and not combat.SetRecoil(true) then
        S.NoRecoil = false
    end

    interface = UI.Start(S, change, unload, saveSettings)
end)

if not ok then
    unload()
    error("[Violet] " .. tostring(err))
end

local session = {
    Version = VERSION,
    Settings = S,
    ESP = renderer,
    Combat = combat,
    UI = interface,
    Change = change,
    Save = saveSettings,
    Destroy = unload
}

environment.VioletSession = session

return session
