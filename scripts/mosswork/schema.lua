local M = {}

local MAX_FIELDS = 64
local MAX_OPTIONS = 256

local function IsNamespace(value)
    return value == "mosswork"
        or type(value) == "string"
        and value:match(
            "^[a-z0-9][a-z0-9_-]*%.[a-z0-9][a-z0-9_.-]*$"
        ) ~= nil
end

local function IsText(value)
    if type(value) == "string" or type(value) == "function" then
        return true
    end
    if type(value) ~= "table" then
        return false
    end
    return type(value.en) == "string"
        or type(value.zh) == "string"
        or type(value[1]) == "string"
end

local function ValidateOptions(options, context)
    assert(
        type(options) == "table" or type(options) == "function",
        context .. " options must be a table or function"
    )
    if type(options) == "function" then
        return
    end

    assert(#options > 0, context .. " options must not be empty")
    assert(#options <= MAX_OPTIONS, context .. " has too many options")
    for index, option in ipairs(options) do
        local option_context = string.format(
            "%s option %d",
            context,
            index
        )
        assert(type(option) == "table", option_context .. " must be a table")
        assert(IsText(option.text), option_context .. " requires text")
        assert(option.data ~= nil, option_context .. " requires data")
    end
end

function M.ValidateResolvedOptions(options, context)
    context = type(context) == "string"
            and context ~= ""
            and context
        or "settings field"
    assert(
        type(options) == "table",
        context .. " options callback must return a table"
    )
    ValidateOptions(options, context)
    return true
end

local function ValidateFields(fields)
    assert(type(fields) == "table", "settings fields must be a table")
    assert(#fields > 0, "settings fields must not be empty")
    assert(#fields <= MAX_FIELDS, "settings has too many fields")

    local keys = {}
    for index, field in ipairs(fields) do
        local context = string.format("settings field %d", index)
        assert(type(field) == "table", context .. " must be a table")
        assert(
            type(field.key) == "string" and field.key ~= "",
            context .. " requires a key"
        )
        assert(not keys[field.key], "duplicate settings field key: " .. field.key)
        assert(IsText(field.label), context .. " requires a label")
        if field.hover ~= nil then
            assert(IsText(field.hover), context .. " hover must be text")
        end
        ValidateOptions(field.options, context)
        keys[field.key] = true
    end
end

function M.ValidateSettings(settings)
    assert(type(settings) == "table", "settings definition must be a table")

    for _, key in ipairs({
        "open",
        "get_values",
        "get_defaults",
        "normalize",
        "apply",
        "preview",
        "cancel",
    }) do
        if settings[key] ~= nil then
            assert(
                type(settings[key]) == "function",
                "settings." .. key .. " must be a function"
            )
        end
    end

    if settings.title ~= nil then
        assert(IsText(settings.title), "settings title must be text")
    end
    if settings.fields ~= nil then
        ValidateFields(settings.fields)
    end
    assert(
        type(settings.open) == "function"
            or (
                type(settings.fields) == "table"
                and #settings.fields > 0
            ),
        "settings requires an open callback or at least one field"
    )
end

function M.ValidateRegistration(definition)
    assert(type(definition) == "table", "mod registration must be a table")
    assert(
        IsNamespace(definition.id),
        "registered mod id must be a namespaced value such as author.mod"
    )
    assert(IsText(definition.name), "registered mod requires a name")
    assert(
        type(definition.api_version) == "number"
            and definition.api_version == math.floor(definition.api_version),
        "registered mod requires an integer api_version"
    )

    if definition.version ~= nil then
        assert(
            type(definition.version) == "string",
            "registered mod version must be a string"
        )
    end
    if definition.order ~= nil then
        local order = tonumber(definition.order)
        assert(
            order ~= nil
                and order == order
                and order > -math.huge
                and order < math.huge,
            "registered mod order must be finite"
        )
    end
    if definition.open_settings ~= nil then
        assert(
            type(definition.open_settings) == "function",
            "open_settings must be a function"
        )
    end
    if definition.settings ~= nil then
        M.ValidateSettings(definition.settings)
    end
end

return M
