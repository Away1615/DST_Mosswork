local Log = require("mosswork/log").Create("language")

local M = {}

M.LANGUAGE_AUTO = "auto"
M.LANGUAGE_ENGLISH = "en"
M.LANGUAGE_CHINESE = "zh"

local LANGUAGE_MODES = {
    M.LANGUAGE_AUTO,
    M.LANGUAGE_ENGLISH,
    M.LANGUAGE_CHINESE,
}

local MODE_LABELS = {
    en = {
        auto = "Automatic",
        en = "English",
        zh = "简体中文",
    },
    zh = {
        auto = "自动",
        en = "English",
        zh = "简体中文",
    },
}

local language_mode = M.LANGUAGE_AUTO
local resolved_language = nil
local listeners = {}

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
    return (code == "zh"
            or code == "zhr"
            or code == "zht")
        and M.LANGUAGE_CHINESE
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
            local ok, reason = pcall(
                listener.callback,
                language_mode,
                resolved_language
            )
            if not ok then
                Log:Error(
                    "listener '%s' failed: %s",
                    listener.source,
                    tostring(reason)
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
    local language_strings = strings[language] or {}
    local english_strings = strings[M.LANGUAGE_ENGLISH] or {}
    local text = language_strings[key] or english_strings[key] or key
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then
            return formatted
        end
        Log:Error("translation format failed for '%s': %s", key, formatted)
    end
    return text
end

function M.ResolveText(value, language, values, source)
    source = GetListenerSource(source)
    if type(value) == "function" then
        local ok, resolved = pcall(
            value,
            values,
            M.ResolveLanguage(language)
        )
        if not ok then
            Log:Error(
                "text resolver '%s' failed: %s",
                source,
                tostring(resolved)
            )
            return ""
        end
        value = resolved
    end
    if type(value) == "table" then
        language = M.ResolveLanguage(language)
        local ok, resolved = pcall(function()
            return value[language]
                or value[M.LANGUAGE_ENGLISH]
                or value[1]
                or ""
        end)
        if not ok then
            Log:Error(
                "text table '%s' failed: %s",
                source,
                tostring(resolved)
            )
            return ""
        end
        return resolved
    end
    return value ~= nil and tostring(value) or ""
end

function M.GetModeOptions(language)
    language = M.ResolveLanguage(language)
    local labels = MODE_LABELS[language]
    local options = {}
    for _, mode in ipairs(LANGUAGE_MODES) do
        options[#options + 1] = {
            text = labels[mode],
            data = mode,
        }
    end
    return options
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
        NormalizeLanguage = M.NormalizeLanguage,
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
