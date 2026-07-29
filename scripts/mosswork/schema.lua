local Language = require("mosswork/language")

local M = {}

local MAX_FIELDS = 64
local MAX_OPTIONS = 256
local MAX_TEXT_BYTES = 4096
local MAX_IDENTIFIER_BYTES = 128
local MAX_VERSION_BYTES = 64
local MIN_WIDGET_WIDTH = 80
local MAX_WIDGET_WIDTH = 600

local REGISTRATION_KEYS = {
    id = true,
    name = true,
    api_version = true,
    version = true,
    order = true,
    settings = true,
}
local SETTINGS_KEYS = {
    open = true,
    get_values = true,
    get_defaults = true,
    normalize = true,
    apply = true,
    preview = true,
    cancel = true,
    title = true,
    fields = true,
    label_width = true,
    spinner_width = true,
}
local SETTINGS_CALLBACK_KEYS = {
    "open",
    "get_values",
    "get_defaults",
    "normalize",
    "apply",
    "preview",
    "cancel",
}
local FIELD_KEYS = {
    key = true,
    label = true,
    hover = true,
    options = true,
}
local OPTION_KEYS = {
    text = true,
    data = true,
}
local TEXT_LANGUAGES = {}

for _, language in ipairs(Language.GetSupportedLanguages()) do
    TEXT_LANGUAGES[language] = true
end

local function DescribeKey(key)
    local key_type = type(key)
    if key_type == "string"
        or key_type == "number"
        or key_type == "boolean" then
        return tostring(key)
    end
    return "<" .. key_type .. ">"
end

local function AssertKnownKeys(value, allowed, context)
    local key = nil
    while true do
        key = next(value, key)
        if key == nil then
            return
        end
        assert(
            type(key) == "string" and allowed[key],
            context .. " has unsupported field: " .. DescribeKey(key)
        )
    end
end

local function GetStrictArrayLength(value, maximum, context)
    assert(type(value) == "table", context .. " must be a table")
    local count = 0
    local maximum_index = 0
    local key = nil
    while true do
        key = next(value, key)
        if key == nil then
            break
        end
        assert(
            type(key) == "number"
                and key == math.floor(key)
                and key >= 1
                and key <= maximum,
            context .. " must be a dense array with at most "
                .. maximum .. " entries"
        )
        count = count + 1
        maximum_index = math.max(maximum_index, key)
    end
    assert(count > 0, context .. " must not be empty")
    assert(
        count == maximum_index,
        context .. " must not contain missing array entries"
    )
    return count
end

local function IsNamespace(value, reserved_id)
    if type(value) ~= "string"
        or value == ""
        or #value > MAX_IDENTIFIER_BYTES then
        return false
    end
    if value == "mosswork"
        or value:sub(1, #"mosswork.") == "mosswork." then
        return value == reserved_id
    end
    return value:match(
        "^[a-z0-9][a-z0-9_-]*%.[a-z0-9][a-z0-9_.-]*$"
    ) ~= nil
end

local function ValidateText(value, context)
    if type(value) == "function" then
        return
    end
    if type(value) == "string" then
        assert(
            #value <= MAX_TEXT_BYTES,
            context .. " exceeds " .. MAX_TEXT_BYTES .. " bytes"
        )
        return
    end

    assert(type(value) == "table", context .. " must be text")
    assert(
        type(rawget(value, Language.LANGUAGE_ENGLISH)) == "string",
        context .. " requires an English fallback"
    )
    local count = 0
    local language = nil
    while true do
        language = next(value, language)
        if language == nil then
            break
        end
        local text = rawget(value, language)
        assert(
            TEXT_LANGUAGES[language] and type(text) == "string",
            context .. " has unsupported language or text value"
        )
        assert(
            #text <= MAX_TEXT_BYTES,
            context .. " language '" .. language .. "' exceeds "
                .. MAX_TEXT_BYTES .. " bytes"
        )
        count = count + 1
    end
    assert(
        count <= #Language.GetSupportedLanguages(),
        context .. " has too many language entries"
    )
end

local function CopyText(value)
    if type(value) ~= "table" then
        return value
    end
    local copied = {}
    for language in pairs(TEXT_LANGUAGES) do
        local text = rawget(value, language)
        if text ~= nil then
            copied[language] = text
        end
    end
    return copied
end

local function IsOptionData(value)
    local value_type = type(value)
    if value_type == "string" or value_type == "boolean" then
        return value_type ~= "string" or #value <= MAX_TEXT_BYTES
    end
    return value_type == "number"
        and value == value
        and value > -math.huge
        and value < math.huge
end

local function ValidateOptions(options, context)
    assert(
        type(options) == "table" or type(options) == "function",
        context .. " options must be a table or function"
    )
    if type(options) == "function" then
        return
    end

    local count = GetStrictArrayLength(options, MAX_OPTIONS, context .. " options")
    local option_values = {}
    for index = 1, count do
        local option = rawget(options, index)
        local option_context = string.format("%s option %d", context, index)
        assert(type(option) == "table", option_context .. " must be a table")
        AssertKnownKeys(option, OPTION_KEYS, option_context)
        ValidateText(rawget(option, "text"), option_context .. " text")
        assert(
            IsOptionData(rawget(option, "data")),
            option_context
                .. " data must be a bounded string, boolean, or finite number"
        )
        for _, existing in ipairs(option_values) do
            assert(
                existing ~= rawget(option, "data"),
                option_context .. " duplicates an earlier data value"
            )
        end
        option_values[#option_values + 1] = rawget(option, "data")
    end
end

local function CopyOptions(options)
    if type(options) == "function" then
        return options
    end
    local copied = {}
    for index = 1, GetStrictArrayLength(
        options,
        MAX_OPTIONS,
        "settings field options"
    ) do
        local option = rawget(options, index)
        copied[index] = {
            text = CopyText(rawget(option, "text")),
            data = rawget(option, "data"),
        }
    end
    return copied
end

M.IsOptionData = IsOptionData

function M.ValidateResolvedOptions(options, context)
    context = type(context) == "string" and context ~= ""
            and context
        or "settings field"
    assert(
        type(options) == "table",
        context .. " options callback must return a table"
    )
    ValidateOptions(options, context)
    return true
end

function M.CopyResolvedOptions(options, context)
    M.ValidateResolvedOptions(options, context)
    return CopyOptions(options)
end

local function ValidateFields(fields)
    local count = GetStrictArrayLength(fields, MAX_FIELDS, "settings fields")
    local keys = {}
    for index = 1, count do
        local field = rawget(fields, index)
        local context = string.format("settings field %d", index)
        assert(type(field) == "table", context .. " must be a table")
        AssertKnownKeys(field, FIELD_KEYS, context)

        local key = rawget(field, "key")
        assert(
            type(key) == "string"
                and key ~= ""
                and #key <= MAX_IDENTIFIER_BYTES,
            context .. " requires a bounded key"
        )
        assert(not keys[key], "duplicate settings field key: " .. key)
        ValidateText(rawget(field, "label"), context .. " label")
        if rawget(field, "hover") ~= nil then
            ValidateText(rawget(field, "hover"), context .. " hover")
        end
        ValidateOptions(rawget(field, "options"), context)
        keys[key] = true
    end
end

local function CopyFields(fields)
    local copied = {}
    local count = GetStrictArrayLength(fields, MAX_FIELDS, "settings fields")
    for index = 1, count do
        local field = rawget(fields, index)
        copied[index] = {
            key = rawget(field, "key"),
            label = CopyText(rawget(field, "label")),
            options = CopyOptions(rawget(field, "options")),
        }
        if rawget(field, "hover") ~= nil then
            copied[index].hover = CopyText(rawget(field, "hover"))
        end
    end
    return copied
end

local function ValidateWidgetWidth(value, context)
    assert(
        type(value) == "number"
            and value == value
            and value >= MIN_WIDGET_WIDTH
            and value <= MAX_WIDGET_WIDTH,
        context .. " must be between "
            .. MIN_WIDGET_WIDTH .. " and " .. MAX_WIDGET_WIDTH
    )
end

function M.ValidateSettings(settings)
    assert(type(settings) == "table", "settings definition must be a table")
    AssertKnownKeys(settings, SETTINGS_KEYS, "settings definition")

    for _, key in ipairs(SETTINGS_CALLBACK_KEYS) do
        if rawget(settings, key) ~= nil then
            assert(
                type(rawget(settings, key)) == "function",
                "settings." .. key .. " must be a function"
            )
        end
    end

    if rawget(settings, "title") ~= nil then
        ValidateText(rawget(settings, "title"), "settings title")
    end
    if rawget(settings, "fields") ~= nil then
        ValidateFields(rawget(settings, "fields"))
    end
    if rawget(settings, "label_width") ~= nil then
        ValidateWidgetWidth(rawget(settings, "label_width"), "settings.label_width")
    end
    if rawget(settings, "spinner_width") ~= nil then
        ValidateWidgetWidth(
            rawget(settings, "spinner_width"),
            "settings.spinner_width"
        )
    end
    assert(
        type(rawget(settings, "open")) == "function"
            or rawget(settings, "fields") ~= nil,
        "settings requires an open callback or at least one field"
    )
    return true
end

local function CopySettings(settings)
    local copied = {}
    for _, key in ipairs(SETTINGS_CALLBACK_KEYS) do
        local callback = rawget(settings, key)
        if callback ~= nil then
            copied[key] = callback
        end
    end
    if rawget(settings, "title") ~= nil then
        copied.title = CopyText(rawget(settings, "title"))
    end
    if rawget(settings, "fields") ~= nil then
        copied.fields = CopyFields(rawget(settings, "fields"))
    end
    if rawget(settings, "label_width") ~= nil then
        copied.label_width = rawget(settings, "label_width")
    end
    if rawget(settings, "spinner_width") ~= nil then
        copied.spinner_width = rawget(settings, "spinner_width")
    end
    return copied
end

function M.ValidateRegistration(definition, reserved_id)
    assert(type(definition) == "table", "mod registration must be a table")
    AssertKnownKeys(definition, REGISTRATION_KEYS, "mod registration")
    assert(
        IsNamespace(rawget(definition, "id"), reserved_id),
        reserved_id ~= nil
                and "reserved registration id must be " .. reserved_id
            or "registered mod id must use a non-mosswork namespace"
    )
    ValidateText(rawget(definition, "name"), "registered mod name")
    assert(
        type(rawget(definition, "api_version")) == "number"
            and rawget(definition, "api_version")
                == math.floor(rawget(definition, "api_version")),
        "registered mod requires an integer api_version"
    )

    if rawget(definition, "version") ~= nil then
        assert(
            type(rawget(definition, "version")) == "string"
                and #rawget(definition, "version") <= MAX_VERSION_BYTES,
            "registered mod version must be a bounded string"
        )
    end
    if rawget(definition, "order") ~= nil then
        local order = tonumber(rawget(definition, "order"))
        assert(
            order ~= nil
                and order == order
                and order > -math.huge
                and order < math.huge,
            "registered mod order must be finite"
        )
    end
    if rawget(definition, "settings") ~= nil then
        M.ValidateSettings(rawget(definition, "settings"))
    end
    return true
end

function M.CopyRegistration(definition, reserved_id)
    M.ValidateRegistration(definition, reserved_id)
    local copied = {
        id = rawget(definition, "id"),
        name = CopyText(rawget(definition, "name")),
        api_version = rawget(definition, "api_version"),
        order = tonumber(rawget(definition, "order")) or 0,
    }
    if rawget(definition, "version") ~= nil then
        copied.version = rawget(definition, "version")
    end
    if rawget(definition, "settings") ~= nil then
        copied.settings = CopySettings(rawget(definition, "settings"))
    end
    return copied
end

return M
