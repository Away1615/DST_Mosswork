local Language = require("mosswork/language")
local Profile = require("mosswork/profile")
local Strings = require("mosswork/strings")
local Values = require("mosswork/values")

local M = {}

local function GetDefaults()
    return {
        language = Language.LANGUAGE_AUTO,
    }
end

local function Normalize(settings)
    settings = type(settings) == "table" and settings or {}
    return {
        language = Language.NormalizeLanguage(settings.language),
    }
end

local store = Profile.Create(
    "mosswork",
    {
        defaults = GetDefaults,
        normalize = Normalize,
    }
)
local current = store:Load()
Language.SetLanguage(current.language)

local function Translated(key)
    return function(_, language)
        return Strings.Get(key, language)
    end
end

function M.GetLanguage()
    return current.language
end

function M.SetLanguage(language)
    current = store:Save({
        language = language,
    })
    Language.SetLanguage(current.language)
    return current.language
end

function M.GetSettings()
    return {
        title = Translated("mosswork.settings_title"),
        get_values = function()
            return Values.CopyTable(current)
        end,
        get_defaults = GetDefaults,
        normalize = Normalize,
        apply = function(values)
            M.SetLanguage(values.language)
        end,
        preview = function(values)
            Language.SetLanguage(values.language)
        end,
        cancel = function(original_values)
            Language.SetLanguage(original_values.language)
        end,
        fields = {
            {
                key = "language",
                label = Translated("mosswork.language"),
                hover = Translated("mosswork.language_tooltip"),
                options = function(_, language)
                    return Language.GetModeOptions(language)
                end,
            },
        },
    }
end

return M
