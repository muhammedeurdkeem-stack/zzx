-- Violet bootstrap. Upload all three files to the repository root.
local BASE = "https://raw.githubusercontent.com/muhammedeurdkeem-stack/zzx/main/"

local function loadModule(name)
    local source = game:HttpGet(BASE .. name .. ".lua")
    local chunk, err = loadstring(source, "@" .. name .. ".lua")
    assert(chunk, err)
    local module = chunk()
    assert(type(module) == "table" and type(module.Start) == "function", "Invalid module: " .. name)
    return module
end

local S = { Enabled = true, Box2D = true, Box3D = false, Skeleton = false,
    Distance = 1500, Thickness = 1, Padding = 3, Color = Color3.new(1,1,1),
    ShowCount = true, MenuKey = Enum.KeyCode.RightShift }

local ESP = loadModule("esp")
local UI = loadModule("ui")
local renderer, interface
local unloaded = false
local function unload()
    if unloaded then return end
    unloaded = true
    if renderer then renderer.Destroy() end
    if interface then interface.Destroy() end
end

local ok, err = pcall(function()
    renderer = ESP.Start(S)
    interface = UI.Start(S, renderer.GetCount, unload)
end)
if not ok then
    unload()
    error(err)
end
return {Destroy = unload, Settings = S}
