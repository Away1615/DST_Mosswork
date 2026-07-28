local Values = require("mosswork/values")

local M = {}
local PROFILE_PREFIX = "mosswork.settings.v1."

local Store = {}
Store.__index = Store

local function IsNamespace(value)
    return value == "mosswork"
        or type(value) == "string"
        and value:match(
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
    local defaults = type(self.defaults) == "function"
        and self.defaults()
        or self.defaults
    return Values.CopyTable(defaults or {})
end

function Store:Normalize(settings)
    local normalized = Merge(self:GetDefaults(), settings)
    if self.normalize ~= nil then
        normalized = self.normalize(normalized)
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

function M.Create(namespace, options)
    assert(
        IsNamespace(namespace),
        "profile namespace must be a namespaced value such as author.mod"
    )

    options = type(options) == "table" and options or {}
    return setmetatable({
        key = PROFILE_PREFIX .. namespace,
        defaults = options.defaults or {},
        normalize = type(options.normalize) == "function"
                and options.normalize
            or nil,
    }, Store)
end

return M
