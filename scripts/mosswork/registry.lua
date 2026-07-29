local Callback = require("mosswork/callback")
local Language = require("mosswork/language")
local Log = require("mosswork/log").Create("registry")
local Schema = require("mosswork/schema")
local Values = require("mosswork/values")

local M = {}
local records = {}
local handles = {}
local listeners = {}
local OFFICIAL_IDS = {
    ["mosswork.planting_assistant"] = true,
}

local function GetListenerSource(source)
    if type(source) == "string" and source ~= "" then
        return source
    end

    local info = debug ~= nil
        and debug.getinfo ~= nil
        and debug.getinfo(3, "S")
        or nil
    return info ~= nil and info.short_src or "anonymous"
end

local function Notify()
    local snapshot = {}
    for index, listener in ipairs(listeners) do
        snapshot[index] = listener
    end
    for _, listener in ipairs(snapshot) do
        local completed, reason, issue = Callback.Run(
            listener.source,
            listener.callback
        )
        if not completed or issue ~= nil then
            Log:Error(
                "listener '%s' failed (%s): %s",
                listener.source,
                issue or "unknown",
                reason
            )
        end
    end
end

local function CopyDefinition(definition, reserved_id)
    return Schema.CopyRegistration(definition, reserved_id)
end

local function Register(definition, reserved_id)
    local entry = CopyDefinition(definition, reserved_id)
    assert(
        records[entry.id] == nil,
        "registered mod id is already in use: " .. entry.id
    )

    local handle = {}
    records[entry.id] = {
        entry = entry,
        handle = handle,
        reserved_id = reserved_id,
    }
    handles[handle] = entry.id
    Notify()
    return handle
end

function M.Register(definition)
    return Register(definition)
end

function M.RegisterBase(definition)
    assert(
        type(definition) == "table"
            and rawget(definition, "id") == "mosswork",
        "base registration id must be mosswork"
    )
    return Register(definition, "mosswork")
end

function M.RegisterOfficial(definition)
    local id = type(definition) == "table"
        and rawget(definition, "id")
        or nil
    assert(OFFICIAL_IDS[id], "unknown official Mosswork registration id")
    return Register(definition, id)
end

function M.Update(handle, definition)
    local id = handles[handle]
    local record = id ~= nil and records[id] or nil
    assert(record ~= nil and record.handle == handle, "invalid registration handle")

    assert(type(definition) == "table", "mod registration must be a table")
    local input = {}
    local key = nil
    while true do
        key = next(definition, key)
        if key == nil then
            break
        end
        input[key] = rawget(definition, key)
    end
    input.id = input.id or id
    assert(input.id == id, "registered mod id cannot be changed")
    local updated = CopyDefinition(input, record.reserved_id)

    record.entry = updated
    Notify()
    return handle
end

function M.Unregister(handle)
    local id = handles[handle]
    local record = id ~= nil and records[id] or nil
    if record == nil or record.handle ~= handle then
        return false
    end

    records[id] = nil
    handles[handle] = nil
    Notify()
    return true
end

function M.Get(id)
    local record = records[id]
    return record ~= nil and Values.CopyTable(record.entry) or nil
end

function M.HasSettings(entry)
    if type(entry) == "string" then
        entry = M.Get(entry)
    end
    if entry == nil then
        return false
    end

    local settings = entry.settings
    return type(settings) == "table"
        and (
            type(settings.open) == "function"
            or (
                type(settings.fields) == "table"
                and #settings.fields > 0
            )
        )
end

function M.ResolveName(entry, values)
    entry = type(entry) == "string" and M.Get(entry) or entry
    if entry == nil then
        return ""
    end

    return Language.ResolveText(
        entry.name,
        Language.GetResolvedLanguage(),
        values,
        "mod '" .. tostring(entry.id) .. "' name"
    )
end

function M.List(settings_only)
    local result = {}
    for _, record in pairs(records) do
        local entry = record.entry
        if not settings_only or M.HasSettings(entry) then
            result[#result + 1] = Values.CopyTable(entry)
        end
    end
    table.sort(result, function(left, right)
        if left.order == right.order then
            return left.id < right.id
        end
        return left.order < right.order
    end)
    return result
end

function M.AddListener(listener, source)
    source = GetListenerSource(source)
    if type(listener) ~= "function" then
        Log:Error(
            "listener '%s' must be a function, got %s",
            source,
            type(listener)
        )
        return false
    end
    for _, registered in ipairs(listeners) do
        if registered.callback == listener then
            return false
        end
    end
    listeners[#listeners + 1] = {
        callback = listener,
        source = source,
    }
    return true
end

function M.RemoveListener(listener)
    for index = #listeners, 1, -1 do
        if listeners[index].callback == listener then
            table.remove(listeners, index)
        end
    end
end

function M.Refresh()
    Notify()
end

Language.AddListener(Notify, "mosswork.registry")

return M
