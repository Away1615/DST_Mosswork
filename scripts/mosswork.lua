local M = {
    API_VERSION = 1,
    VERSION = "0.1.0",
}

M.Language = require("mosswork/language")
M.Profile = require("mosswork/profile")
M.Values = require("mosswork/values")
M.Log = require("mosswork/log")
local Registry = require("mosswork/registry")
local Settings = require("mosswork/settings")

M.Registry = {
    Get = Registry.Get,
    List = Registry.List,
    AddListener = Registry.AddListener,
    RemoveListener = Registry.RemoveListener,
}
M.Settings = Settings

function M.AssertAPIVersion(required_version, consumer)
    required_version = tonumber(required_version)
    assert(
        required_version ~= nil
            and required_version == math.floor(required_version),
        "Mosswork API version must be an integer"
    )
    if required_version ~= M.API_VERSION then
        error(string.format(
            "%s requires Mosswork API %d, but API %d is installed",
            tostring(consumer or "A mod"),
            required_version,
            M.API_VERSION
        ))
    end
    return true
end

function M.RegisterMod(definition)
    M.AssertAPIVersion(
        definition ~= nil and definition.api_version or nil,
        definition ~= nil and definition.id or "A mod"
    )
    return Registry.Register(definition)
end

function M.UpdateMod(handle, definition)
    M.AssertAPIVersion(
        definition ~= nil and definition.api_version or nil,
        definition ~= nil and definition.id or "A mod"
    )
    return Registry.Update(handle, definition)
end

function M.UnregisterMod(handle)
    return Registry.Unregister(handle)
end

function M.GetRegisteredMods(settings_only)
    return Registry.List(settings_only)
end

M.UI = {
    Attach = function(controls)
        return require("mosswork/ui").Attach(controls)
    end,
    Refresh = function()
        return require("mosswork/ui").Refresh()
    end,
}

return M
