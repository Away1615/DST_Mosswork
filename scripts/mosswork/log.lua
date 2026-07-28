local M = {}

local LEVELS = {
    debug = 1,
    info = 2,
    warn = 3,
    error = 4,
}
local global_level = LEVELS.info

local function NormalizeLevel(level)
    level = type(level) == "string" and string.lower(level) or level
    return LEVELS[level] or tonumber(level) or LEVELS.info
end

local function FormatMessage(message, ...)
    message = tostring(message)
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, message, ...)
        if ok then
            return formatted
        end
        return message .. " [format error: " .. tostring(formatted) .. "]"
    end
    return message
end

function M.SetLevel(level)
    global_level = NormalizeLevel(level)
end

function M.Create(namespace)
    namespace = tostring(namespace or "unknown")
    local logger = {
        level = nil,
    }

    function logger:SetLevel(level)
        self.level = NormalizeLevel(level)
    end

    local function Write(level, message, ...)
        local threshold = logger.level or global_level
        if LEVELS[level] < threshold then
            return
        end
        print(string.format(
            "[Mosswork][%s][%s] %s",
            namespace,
            string.upper(level),
            FormatMessage(message, ...)
        ))
    end

    function logger:Debug(message, ...)
        Write("debug", message, ...)
    end

    function logger:Info(message, ...)
        Write("info", message, ...)
    end

    function logger:Warn(message, ...)
        Write("warn", message, ...)
    end

    function logger:Error(message, ...)
        Write("error", message, ...)
    end

    return logger
end

return M
