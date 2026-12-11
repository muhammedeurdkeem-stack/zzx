local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"
local HttpService = game:GetService("HttpService")

local VERSION = "6.0.0"
local ConfigPath = "violet_settings.json"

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

local declarations = {
    esp = "local ESP",
    combat = "local Combat",
    ui = "local UI"
}

local canSave =
    type(readfile) == "function"
    and type(writefile) == "function"

local environment =
    type(getgenv) == "function"
    and getgenv()
    or _G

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
    if not canSave then
        return
    end

    local success, data = pcall(function()
        return HttpService:JSONDecode(
            readfile(ConfigPath)
        )
    end)

    if not success
        or type(data) ~= "table" then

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
                data[key],
                limits[1],
                limits[2]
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
            and math.max(
                rgb[1],
                rgb[2],
                rgb[3]
            ) <= 1 then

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
    if not canSave then
        return false
    end

    local success = pcall(function()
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

        writefile(
            ConfigPath,
            HttpService:JSONEncode(data)
        )
    end)

    return success
end

local function cancelSave()
    if saveTask then
        pcall(task.cancel, saveTask)
        saveTask = nil
    end
end

local function scheduleSave()
    if not canSave or unloaded then
        return
    end

    cancelSave()

    saveTask = task.delay(0.45, function()
        saveTask = nil

        if not unloaded then
            saveSettings()
        end
    end)
end

local function change(key, value)
    if unloaded
        or type(key) ~= "string"
        or S[key] == nil then

        return false
    end

    if numberKeys[key] then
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
        if not table.find(targets, value) then
            return false
        end

    elseif key == "Color" then
        if typeof(value) ~= "Color3" then
            return false
        end

    elseif key == "MenuKey" then
        if typeof(value) ~= "EnumItem"
            or value.EnumType ~= Enum.KeyCode then

            return false
        end

    elseif type(value) ~= type(S[key]) then
        return false
    end

    if S[key] == value then
        return true
    end

    if key == "NoRecoil" then
        if not combat
            or type(combat.SetRecoil) ~= "function" then

            return false
        end

        local success, result = pcall(
            combat.SetRecoil,
            value
        )

        if not success or not result then
            return false
        end
    end

    S[key] = value

    scheduleSave()

    return true
end

local function loadModule(name)
    local url = BASE .. name .. ".lua"

    local downloaded, source = pcall(function()
        return game:HttpGet(url)
    end)

    assert(
        downloaded and type(source) == "string",
        "[Violet] Failed to download "
            .. name .. ".lua"
    )

    assert(
        #source > 0,
        "[Violet] Empty source: "
            .. name .. ".lua"
    )

    local expected = declarations[name]

    assert(
        not expected
            or source:find(expected, 1, true),

        "[Violet] Incorrect source received for "
            .. name .. ".lua"
    )

    local chunk, compileError = loadstring(
        source,
        "@" .. name .. ".lua"
    )

    assert(
        chunk,

        "[Violet] Compilation failed: "
            .. name .. ".lua | "
            .. tostring(compileError)
    )

    local executed, module = pcall(chunk)

    assert(
        executed,

        "[Violet] Module execution failed: "
            .. name .. ".lua | "
            .. tostring(module)
    )

    assert(
        type(module) == "table"
            and type(module.Start) == "function",

        "[Violet] Invalid module: "
            .. name .. ".lua"
    )

    assert(
        module.Version == VERSION,

        "[Violet] Outdated module: "
            .. name .. ".lua"
            .. " | Expected: " .. VERSION
            .. " | Received: "
            .. tostring(module.Version)
    )

    return module
end

local function validateInstance(name, instance, methods)
    assert(
        type(instance) == "table",

        "[Violet] Invalid "
            .. name .. " instance"
    )

    for _, method in ipairs(methods) do
        assert(
            type(instance[method]) == "function",

            "[Violet] Missing "
                .. name .. "." .. method
        )
    end

    return instance
end

local function unload()
    if unloaded then
        return
    end

    unloaded = true

    cancelSave()
    saveSettings()

    if interface then
        pcall(function()
            interface.Destroy()
        end)

        interface = nil
    end

    if combat then
        pcall(function()
            combat.Destroy()
        end)

        combat = nil
    end

    if renderer then
        pcall(function()
            renderer.Destroy()
        end)

        renderer = nil
    end

    environment.VioletSession = nil
end

loadSettings()

local success, startupError = pcall(function()
    local ESP = loadModule("esp")
    local Combat = loadModule("combat")
    local UI = loadModule("ui")

    renderer = ESP.Start(S)

    validateInstance("ESP", renderer, {
        "Destroy",
        "GetTargets",
        "CanTarget",
        "CanRender"
    })

    combat = Combat.Start(
        S,
        renderer
    )

    validateInstance("Combat", combat, {
        "Destroy",
        "SetRecoil"
    })

    if S.NoRecoil then
        local recoilSuccess, result = pcall(
            combat.SetRecoil,
            true
        )

        if not recoilSuccess or not result then
            S.NoRecoil = false
        end
    end

    interface = UI.Start(
        S,
        change,
        unload,
        saveSettings
    )

    validateInstance("UI", interface, {
        "Destroy"
    })
end)

if not success then
    unload()

    error(
        "[Violet] Startup failed: "
            .. tostring(startupError)
    )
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
