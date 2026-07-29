local Callback = require("mosswork/callback")
local Log = require("mosswork/log").Create("language")

local M = {}
local MAX_RESOLVED_TEXT_BYTES = 4096

M.LANGUAGE_AUTO = "auto"
M.LANGUAGE_ENGLISH = "en"
M.LANGUAGE_CHINESE = "zh"
M.LANGUAGE_SPANISH = "es"
M.LANGUAGE_RUSSIAN = "ru"
M.LANGUAGE_FRENCH = "fr"
M.LANGUAGE_GERMAN = "de"
M.LANGUAGE_JAPANESE = "ja"
M.LANGUAGE_KOREAN = "ko"

local LANGUAGE_MODES = {
    M.LANGUAGE_AUTO,
    M.LANGUAGE_ENGLISH,
    M.LANGUAGE_CHINESE,
    M.LANGUAGE_SPANISH,
    M.LANGUAGE_RUSSIAN,
    M.LANGUAGE_FRENCH,
    M.LANGUAGE_GERMAN,
    M.LANGUAGE_JAPANESE,
    M.LANGUAGE_KOREAN,
}

local AUTO_LABELS = {
    en = "Automatic",
    zh = "自动",
    es = "Automático",
    ru = "Автоматически",
    fr = "Automatique",
    de = "Automatisch",
    ja = "自動",
    ko = "자동",
}

local LANGUAGE_LABELS = {
    en = "English",
    zh = "简体中文",
    es = "Español",
    ru = "Русский",
    fr = "Français",
    de = "Deutsch",
    ja = "日本語",
    ko = "한국어",
}

local AUTOMATIC_LANGUAGE_BY_LOCALE = {
    en = M.LANGUAGE_ENGLISH,
    zh = M.LANGUAGE_CHINESE,
    zhr = M.LANGUAGE_CHINESE,
    zht = M.LANGUAGE_CHINESE,
    es = M.LANGUAGE_SPANISH,
    mex = M.LANGUAGE_SPANISH,
    ru = M.LANGUAGE_RUSSIAN,
    fr = M.LANGUAGE_FRENCH,
    de = M.LANGUAGE_GERMAN,
    ja = M.LANGUAGE_JAPANESE,
    jp = M.LANGUAGE_JAPANESE,
    ko = M.LANGUAGE_KOREAN,
    kr = M.LANGUAGE_KOREAN,
}

local language_mode = M.LANGUAGE_AUTO
local resolved_language = nil
local listeners = {}
local Unpack = unpack or table.unpack

local function SafeToString(value)
    local value_type = type(value)
    if value_type == "string" then
        return value
    end
    if value_type == "number"
        or value_type == "boolean"
        or value_type == "nil" then
        return tostring(value)
    end
    return "<" .. value_type .. ">"
end

local function NormalizeResolvedText(value, source)
    if value == nil then
        return ""
    end

    local value_type = type(value)
    if value_type == "string" then
        if #value > MAX_RESOLVED_TEXT_BYTES then
            Log:Error(
                "text source '%s' exceeded %d bytes",
                source,
                MAX_RESOLVED_TEXT_BYTES
            )
            return ""
        end
        return value
    end
    if value_type == "number" or value_type == "boolean" then
        return SafeToString(value)
    end

    Log:Error(
        "text source '%s' returned unsupported type %s",
        source,
        value_type
    )
    return ""
end

local function ResolveTextTable(value, language, source)
    local ok, localized, english = pcall(function()
        return rawget(value, language), rawget(value, M.LANGUAGE_ENGLISH)
    end)
    if not ok then
        Log:Error(
            "text table '%s' failed: %s",
            source,
            SafeToString(localized)
        )
        return ""
    end

    if localized ~= nil and type(localized) ~= "string" then
        Log:Error(
            "text table '%s' language '%s' returned unsupported type %s",
            source,
            language,
            type(localized)
        )
    elseif type(localized) == "string" then
        return localized
    end

    if type(english) == "string" then
        return english
    end
    Log:Error("text table '%s' requires an English fallback", source)
    return ""
end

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

function M.GetAutomaticLanguage()
    local code = LOC ~= nil
        and LOC.GetLocaleCode ~= nil
        and LOC.GetLocaleCode()
        or nil
    if code == nil and LanguageTranslator ~= nil then
        code = LanguageTranslator.defaultlang
    end

    code = type(code) == "string" and string.lower(code) or "en"
    return AUTOMATIC_LANGUAGE_BY_LOCALE[code]
        or M.LANGUAGE_ENGLISH
end

function M.NormalizeLanguage(language)
    for _, mode in ipairs(LANGUAGE_MODES) do
        if language == mode then
            return language
        end
    end
    return M.LANGUAGE_AUTO
end

function M.ResolveLanguage(language)
    language = M.NormalizeLanguage(language)
    return language == M.LANGUAGE_AUTO
            and M.GetAutomaticLanguage()
        or language
end

function M.SetLanguage(language)
    language = M.NormalizeLanguage(language)
    local resolved = M.ResolveLanguage(language)
    local changed = language_mode ~= language
        or resolved_language ~= resolved

    language_mode = language
    resolved_language = resolved
    if changed then
        local snapshot = {}
        for index, listener in ipairs(listeners) do
            snapshot[index] = listener
        end
        for _, listener in ipairs(snapshot) do
            local completed, reason, issue = Callback.Run(
                listener.source,
                listener.callback,
                nil,
                language_mode,
                resolved_language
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
    return resolved_language
end

function M.GetLanguage()
    return language_mode
end

function M.GetResolvedLanguage()
    if resolved_language == nil then
        resolved_language = M.ResolveLanguage(language_mode)
    end
    return resolved_language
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

function M.TranslateTable(strings, key, language, ...)
    language = M.ResolveLanguage(language)
    strings = type(strings) == "table" and strings or {}
    local language_value = rawget(strings, language)
    local english_value = rawget(strings, M.LANGUAGE_ENGLISH)
    local language_strings = type(language_value) == "table"
            and language_value
        or {}
    local english_strings = type(english_value) == "table"
            and english_value
        or {}
    local text = rawget(language_strings, key)
        or rawget(english_strings, key)
        or key

    text = NormalizeResolvedText(
        text,
        "translation '" .. SafeToString(key) .. "'"
    )
    local argument_count = select("#", ...)
    if argument_count > 0 then
        local arguments = {}
        for index = 1, argument_count do
            local value = select(index, ...)
            local value_type = type(value)
            if value_type == "string" then
                arguments[index] = NormalizeResolvedText(
                    value,
                    "translation argument"
                )
            elseif value_type == "number" then
                arguments[index] = value
            else
                arguments[index] = SafeToString(value)
            end
        end
        local formatted_ok, formatted = pcall(
            string.format,
            text,
            Unpack(arguments, 1, argument_count)
        )
        if formatted_ok then
            return NormalizeResolvedText(
                formatted,
                "formatted translation '" .. SafeToString(key) .. "'"
            )
        end
        Log:Error(
            "translation format failed for '%s': %s",
            SafeToString(key),
            SafeToString(formatted)
        )
    end
    return text
end

function M.ResolveText(value, language, values, source)
    source = GetListenerSource(source)
    if type(value) == "function" then
        local completed, resolved, issue = Callback.Run(
            source,
            value,
            nil,
            values,
            M.ResolveLanguage(language)
        )
        if not completed or issue ~= nil then
            Log:Error(
                "text resolver '%s' failed (%s): %s",
                source,
                issue or "unknown",
                SafeToString(resolved)
            )
            return ""
        end
        value = resolved
    end
    if type(value) == "table" then
        language = M.ResolveLanguage(language)
        value = ResolveTextTable(value, language, source)
    end
    return NormalizeResolvedText(value, source)
end

function M.GetModeOptions(language)
    language = M.ResolveLanguage(language)
    local options = {}
    for _, mode in ipairs(LANGUAGE_MODES) do
        options[#options + 1] = {
            text = mode == M.LANGUAGE_AUTO
                    and (AUTO_LABELS[language] or AUTO_LABELS.en)
                or LANGUAGE_LABELS[mode],
            data = mode,
        }
    end
    return options
end

function M.GetSupportedLanguages()
    local languages = {}
    for index = 2, #LANGUAGE_MODES do
        languages[#languages + 1] = LANGUAGE_MODES[index]
    end
    return languages
end

function M.Create(strings, source)
    source = GetListenerSource(source)
    if type(strings) ~= "table" then
        Log:Error(
            "translator '%s' strings must be a table, got %s",
            source,
            type(strings)
        )
        strings = {}
    end
    local translator = {
        LANGUAGE_AUTO = M.LANGUAGE_AUTO,
        LANGUAGE_ENGLISH = M.LANGUAGE_ENGLISH,
        LANGUAGE_CHINESE = M.LANGUAGE_CHINESE,
        LANGUAGE_SPANISH = M.LANGUAGE_SPANISH,
        LANGUAGE_RUSSIAN = M.LANGUAGE_RUSSIAN,
        LANGUAGE_FRENCH = M.LANGUAGE_FRENCH,
        LANGUAGE_GERMAN = M.LANGUAGE_GERMAN,
        LANGUAGE_JAPANESE = M.LANGUAGE_JAPANESE,
        LANGUAGE_KOREAN = M.LANGUAGE_KOREAN,
        NormalizeLanguage = M.NormalizeLanguage,
        GetSupportedLanguages = M.GetSupportedLanguages,
    }

    function translator.GetLanguage()
        return M.GetLanguage()
    end

    function translator.GetResolvedLanguage()
        return M.GetResolvedLanguage()
    end

    function translator.Translate(key, ...)
        return M.TranslateTable(
            strings,
            key,
            M.GetResolvedLanguage(),
            ...
        )
    end

    function translator.AddListener(listener)
        M.AddListener(listener, source)
    end

    function translator.RemoveListener(listener)
        M.RemoveListener(listener)
    end

    return translator
end

return M
