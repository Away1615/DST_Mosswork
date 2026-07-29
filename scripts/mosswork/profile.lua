local Callback = require("mosswork/callback")
local Log = require("mosswork/log").Create("profile")
local Values = require("mosswork/values")

local M = {}
local PROFILE_PREFIX = "mosswork.settings.v1."
local MAX_NAMESPACE_BYTES = 128
local OFFICIAL_NAMESPACES = {
    ["mosswork.planting_assistant"] = true,
}

local Store = {}
Store.__index = Store

local function IsNamespace(value, reserved_namespace)
    if type(value) ~= "string"
        or value == ""
        or #value > MAX_NAMESPACE_BYTES then
        return false
    end
    if value == "mosswork"
        or value:sub(1, #"mosswork.") == "mosswork." then
        return value == reserved_namespace
    end
    return value:match(
            "^[a-z0-9][a-z0-9_-]*%.[a-z0-9][a-z0-9_.-]*$"
        ) ~= nil
end

local function Merge(defaults, saved)
    local merged = Values.CopyTable(defaults)
    if type(saved) ~= "table" then
        return merged
    end

    for key, value in pairs(saved) do
        if type(value) == "table" and type(merged[key]) == "table" then
            merged[key] = Merge(merged[key], value)
        else
            merged[key] = Values.CopyTable(value)
        end
    end
    return merged
end

function Store:GetDefaults()
    local defaults = self.defaults
    if type(defaults) == "function" then
        local completed, result, issue = Callback.Run(
            "profile '" .. self.namespace .. "' defaults",
            defaults
        )
        if not completed or issue ~= nil then
            Log:Error(
                "profile '%s' defaults failed (%s): %s",
                self.namespace,
                issue or "unknown",
                result
            )
            defaults = {}
        else
            defaults = result
        end
    end
    return Values.CopyTable(defaults or {})
end

function Store:Normalize(settings)
    local normalized = Merge(self:GetDefaults(), settings)
    if self.normalize ~= nil then
        local completed, result, issue = Callback.Run(
            "profile '" .. self.namespace .. "' normalizer",
            self.normalize,
            nil,
            normalized
        )
        if not completed or issue ~= nil then
            Log:Error(
                "profile '%s' normalizer failed (%s): %s",
                self.namespace,
                issue or "unknown",
                result
            )
        else
            normalized = result
        end
    end
    assert(
        type(normalized) == "table",
        "profile normalizer must return a table"
    )
    return Values.CopyTable(normalized)
end

local function ReadValue(key)
    return Profile ~= nil
        and Profile.GetValue ~= nil
        and Profile:GetValue(key)
        or nil
end

function Store:Load()
    return self:Normalize(ReadValue(self.key))
end

function Store:Save(settings)
    local normalized = self:Normalize(settings)
    if Profile ~= nil
        and Profile.SetValue ~= nil
        and Profile.Save ~= nil then
        Profile:SetValue(self.key, Values.CopyTable(normalized))
        Profile:Save()
    end
    return normalized
end

function Store:Reset()
    return self:Normalize(nil)
end

function Store:GetKey()
    return self.key
end

local function Create(namespace, options, reserved_namespace)
    assert(
        IsNamespace(namespace, reserved_namespace),
        reserved_namespace ~= nil
                and "reserved profile namespace must be " .. reserved_namespace
            or "profile namespace must use a non-mosswork namespace"
    )

    options = type(options) == "table" and options or {}
    local defaults = rawget(options, "defaults")
    local normalize = rawget(options, "normalize")
    return setmetatable({
        key = PROFILE_PREFIX .. namespace,
        namespace = namespace,
        defaults = defaults or {},
        normalize = type(normalize) == "function"
                and normalize
            or nil,
    }, Store)
end

function M.Create(namespace, options)
    return Create(namespace, options)
end

function M.CreateBase(options)
    return Create("mosswork", options, "mosswork")
end

function M.CreateOfficial(namespace, options)
    assert(
        OFFICIAL_NAMESPACES[namespace],
        "unknown official Mosswork profile namespace"
    )
    return Create(namespace, options, namespace)
end

return M
