local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"
local VERSION = "6.0.0"
local ConfigPath = "violet_settings.json"

local HttpService = game:GetService("HttpService")
local environment = type(getgenv) == "function" and getgenv() or _G

local previous = environment.VioletSession

if type(previous) == "table"
    and type(previous.Destroy) == "function" then

    pcall(previous.Destroy)
end

local S = {
    Enabled = true,
    Box2D = true,
    Box3D = false,
    Skeleton = false,
    DistanceESP = false,

    Distance = 1500,
    Color = Color3.fromRGB(255, 255, 255),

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

local boolKeys = {
    Enabled = true,
    Box2D = true,
    Box3D = true,
    Skeleton = true,
    DistanceESP = true,

    AimEnabled = true,
    TargetNPCs = true,
    ShowFOV = true,

    NoRecoil = true
}

local numberKeys = {
    Distance = {100, 3000},
    AimSensitivity = {1, 100},
    MouseSmoothing = {0, 100},
    AimFOV = {50, 600},
    MenuScale = {0.65, 1.65}
}

local aimParts = {
    Head = true,
    UpperTorso = true,
    LowerTorso = true,
    Root = true
}

local canSave =
    type(readfile) == "function"
    and type(writefile) == "function"

local renderer
local combat
local interface
local session

local unloaded = false
local pendingSave

local function finite(value)
    return type(value) == "number"
        and value == value
        and math.abs(value) < math.huge
end

local function loadSettings()
    if not canSave then
        return
    end

    local ok, result = pcall(function()
        return HttpService:JSONDecode(
            readfile(ConfigPath)
        )
    end)

    if not ok or type(result) ~= "table" then
        return
    end

    for key in pairs(boolKeys) do
        if type(result[key]) == "boolean" then
            S[key] = result[key]
        end
    end

    for key, limits in pairs(numberKeys) do
        if finite(result[key]) then
            S[key] = math.clamp(
                result[key],
                limits[1],
                limits[2]
            )
        end
    end

    if aimParts[result.AimPart] then
        S.AimPart = result.AimPart
    end

    local rgb = result.Color

    if type(rgb) == "table"
        and finite(rgb[1])
        and finite(rgb[2])
        and finite(rgb[3]) then

        local multiplier = 1

        if type(result.Version) == "number"
            and result.Version < 3 then

            multiplier = 255
        end

        S.Color = Color3.fromRGB(
            math.clamp(rgb[1] * multiplier, 0, 255),
            math.clamp(rgb[2] * multiplier, 0, 255),
            math.clamp(rgb[3] * multiplier, 0, 255)
        )
    end
end

local function saveSettings()
    if not canSave then
        return false
    end

    local data = {
        Version = 11,

        AimPart = S.AimPart,

        Color = {
            math.round(S.Color.R * 255),
            math.round(S.Color.G * 255),
            math.round(S.Color.B * 255)
        }
    }

    for key in pairs(boolKeys) do
        data[key] = S[key] == true
    end

    for key in pairs(numberKeys) do
        data[key] = S[key]
    end

    local ok, err = pcall(function()
        writefile(
            ConfigPath,
            HttpService:JSONEncode(data)
        )
    end)

    if not ok then
        warn("[Violet] Save failed:", err)
    end

    return ok
end

local function cancelSave()
    if pendingSave then
        pcall(task.cancel, pendingSave)
        pendingSave = nil
    end
end

local function scheduleSave()
    if not canSave or unloaded then
        return
    end

    cancelSave()

    pendingSave = task.delay(0.45, function()
        pendingSave = nil

        if not unloaded then
            saveSettings()
        end
    end)
end

local function change(key, value)
    if unloaded then
        return false
    end

    if boolKeys[key] then
        if type(value) ~= "boolean" then
            return false
        end

    elseif numberKeys[key] then
        if not finite(value) then
            return false
        end

        local limits = numberKeys[key]

        value = math.clamp(
            value,
            limits[1],
            limits[2]
        )

    elseif key == "AimPart" then
        if not aimParts[value] then
            return false
        end

    elseif key == "Color" then
        if typeof(value) ~= "Color3" then
            return false
        end

    elseif key == "MenuOpen" then
        if type(value) ~= "boolean" then
            return false
        end

    elseif key == "MenuKey" then
        if typeof(value) ~= "EnumItem"
            or value.EnumType ~= Enum.KeyCode then

            return false
        end

    else
        return false
    end

    if S[key] == value then
        return true
    end

    if key == "NoRecoil" and combat then
        local ok, result = pcall(
            combat.SetRecoil,
            value
        )

        if not ok or result == false then
            return false
        end
    end

    S[key] = value

    if key ~= "MenuOpen" then
        scheduleSave()
    end

    return true
end

local function loadModule(name)
    local url = BASE .. name .. ".lua"

    local fetched, source = pcall(function()
        return game:HttpGet(url)
    end)

    assert(
        fetched and type(source) == "string",
        "[Violet] Failed to fetch " .. name
    )

    assert(
        #source > 0,
        "[Violet] Empty module: " .. name
    )

    local chunk, compileError =
        loadstring(source, "@" .. name .. ".lua")

    assert(chunk, compileError)

    local executed, module = pcall(chunk)

    assert(executed, module)

    assert(
        type(module) == "table"
            and type(module.Start) == "function",
        "[Violet] Invalid module: " .. name
    )

    assert(
        module.Version == VERSION,
        "[Violet] Version mismatch: " .. name
    )

    return module
end

local function validate(name, module, methods)
    assert(
        type(module) == "table",
        "[Violet] Invalid instance: " .. name
    )

    for _, method in ipairs(methods) do
        assert(
            type(module[method]) == "function",
            "[Violet] Missing method: "
                .. name .. "." .. method
        )
    end
end

local function unload()
    if unloaded then
        return
    end

    unloaded = true

    cancelSave()
    saveSettings()

    if interface then
        pcall(interface.Destroy)
    end

    if combat then
        pcall(combat.Destroy)
    end

    if renderer then
        pcall(renderer.Destroy)
    end

    if environment.VioletSession == session then
        environment.VioletSession = nil
    end

    print("[Violet] Unloaded")
end

loadSettings()

local ok, err = pcall(function()
    local ESP = loadModule("esp")
    local Combat = loadModule("combat")
    local UI = loadModule("ui")

    renderer = ESP.Start(S)

    validate("ESP", renderer, {
        "Destroy",
        "GetTargets",
        "CanTarget",
        "CanRender"
    })

    combat = Combat.Start(S, renderer)

    validate("Combat", combat, {
        "Destroy",
        "SetRecoil"
    })

    if S.NoRecoil then
        local applied, result = pcall(
            combat.SetRecoil,
            true
        )

        if not applied or result == false then
            S.NoRecoil = false
        end
    end

    interface = UI.Start(
        S,
        change,
        unload,
        saveSettings
    )

    validate("UI", interface, {
        "Destroy"
    })
end)

if not ok then
    unload()
    error(err)
end

session = {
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

print("[Violet] Loaded | Version:", VERSION)

return session
