local M = {}

local LEVELS = {
    debug = 1,
    info = 2,
    warn = 3,
    error = 4,
}
local Unpack = unpack or table.unpack

local function NormalizeLevel(level)
    level = type(level) == "string" and string.lower(level) or level
    return LEVELS[level] or tonumber(level) or LEVELS.info
end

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

local function FormatMessage(message, ...)
    message = SafeToString(message)
    local argument_count = select("#", ...)
    if argument_count > 0 then
        local arguments = {}
        for index = 1, argument_count do
            local value = select(index, ...)
            local value_type = type(value)
            if value_type == "number" or value_type == "string" then
                arguments[index] = value
            else
                arguments[index] = SafeToString(value)
            end
        end
        local ok, formatted = pcall(
            string.format,
            message,
            Unpack(arguments, 1, argument_count)
        )
        if ok then
            return formatted
        end
        for index = 1, argument_count do
            arguments[index] = SafeToString(arguments[index])
        end
        return message
            .. " [arguments: "
            .. table.concat(arguments, ", ")
            .. "]"
            .. " [format error: "
            .. SafeToString(formatted)
            .. "]"
    end
    return message
end

function M.Create(namespace)
    namespace = SafeToString(namespace or "unknown")
    local logger = {
        level = LEVELS.info,
    }

    function logger:SetLevel(level)
        self.level = NormalizeLevel(level)
    end

    local function Write(level, message, ...)
        if LEVELS[level] < logger.level then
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
