local Callback = require("mosswork/callback")
local Registry = require("mosswork/registry")
local Log = require("mosswork/log").Create("settings")

local M = {}

local function CallExtension(entry, name, callback, ...)
    local completed, result, issue = Callback.Run(
        "mod '" .. tostring(entry.id) .. "' " .. name,
        callback,
        nil,
        ...
    )
    if not completed or issue ~= nil then
        Log:Error(
            "mod '%s' %s failed (%s): %s",
            tostring(entry.id),
            name,
            issue or "unknown",
            result
        )
        return false
    end
    return result ~= false
end

function M.Open(id)
    local entry = Registry.Get(id)
    if not Registry.HasSettings(entry) or TheFrontEnd == nil then
        return false
    end

    local settings = entry.settings
    if type(settings.open) == "function" then
        return CallExtension(entry, "settings.open", settings.open, entry)
    end

    if type(settings.fields) == "table" and #settings.fields > 0 then
        local ok, SettingsScreen = pcall(
            require,
            "screens/mosswork_settings_screen"
        )
        if not ok then
            Log:Error(
                "failed to load settings screen for '%s': %s",
                tostring(entry.id),
                SettingsScreen
            )
            return false
        end

        local created, screen = pcall(SettingsScreen, entry)
        if not created then
            Log:Error(
                "failed to create settings screen for '%s': %s",
                tostring(entry.id),
                screen
            )
            return false
        end

        local pushed, reason = pcall(TheFrontEnd.PushScreen, TheFrontEnd, screen)
        if not pushed then
            Log:Error(
                "failed to open settings screen for '%s': %s",
                tostring(entry.id),
                reason
            )
            return false
        end
        return true
    end

    Log:Warn("mod '%s' registered no usable settings page", entry.id)
    return false
end

function M.OpenDefault()
    local entries = Registry.List(true)
    if #entries == 0 or TheFrontEnd == nil then
        return false
    end

    local loaded, HubScreen = pcall(
        require,
        "screens/mosswork_hub_screen"
    )
    if not loaded then
        Log:Error("failed to load settings hub: %s", HubScreen)
        return false
    end

    local created, screen = pcall(HubScreen)
    if not created then
        Log:Error("failed to create settings hub: %s", screen)
        return false
    end

    local pushed, reason = pcall(TheFrontEnd.PushScreen, TheFrontEnd, screen)
    if not pushed then
        Log:Error("failed to open settings hub: %s", reason)
        return false
    end
    return true
end

function M.RefreshUI()
    Registry.Refresh()
end

return M
