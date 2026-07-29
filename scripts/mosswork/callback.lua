local M = {}
local Log = require("mosswork/log").Create("callback")

local DEFAULT_TIMEOUT_MS = 50
local DEFAULT_INSTRUCTION_LIMIT = 500000
local DEFAULT_HOOK_INTERVAL = 10000
local DEFAULT_QUARANTINE_SECONDS = 0
local TIMEOUT_ERROR = {}
local callback_health = setmetatable({}, { __mode = "k" })
local Unpack = unpack or table.unpack

local function GetRealTimeMilliseconds()
    if type(GetTimeReal) == "function" then
        return GetTimeReal()
    end
    if type(GetStaticTime) == "function" then
        return GetStaticTime() * 1000
    end
    return nil
end

local function GetRealTimeSeconds()
    if type(GetStaticTime) == "function" then
        return GetStaticTime()
    end
    local milliseconds = GetRealTimeMilliseconds()
    if milliseconds ~= nil then
        return milliseconds / 1000
    end
    return type(GetTime) == "function" and GetTime() or 0
end

local function PositiveInteger(value, fallback)
    value = tonumber(value)
    if value == nil or value ~= value or value < 1 then
        return fallback
    end
    return math.floor(value)
end

local function NonNegativeNumber(value, fallback)
    value = tonumber(value)
    if value == nil or value ~= value or value < 0 then
        return fallback
    end
    return value
end

local function GetDebugLibrary()
    local library = type(debug) == "table"
            and debug
        or type(GLOBAL) == "table"
            and type(GLOBAL.debug) == "table"
            and GLOBAL.debug
        or nil
    return library ~= nil
        and type(library.sethook) == "function"
        and library
        or nil
end

local function Quarantine(callback, seconds)
    if seconds <= 0 then
        return
    end
    callback_health[callback] = {
        quarantined_until = GetRealTimeSeconds() + seconds,
    }
end

local function IsQuarantined(callback)
    local health = callback_health[callback]
    if health == nil then
        return false
    end
    if GetRealTimeSeconds() < health.quarantined_until then
        return true
    end
    callback_health[callback] = nil
    return false
end

-- Executes one extension callback and returns:
-- completed, first_result_or_error, issue, elapsed_ms.
-- Pure Lua loops are interrupted by an instruction hook. Native C calls and
-- callbacks that deliberately replace the hook cannot be pre-empted in DST's
-- shared Lua VM; their elapsed time is logged after they return without
-- rejecting a successful result.
function M.Run(source, callback, options, ...)
    source = type(source) == "string" and source ~= ""
            and source
        or "extension callback"
    if type(callback) ~= "function" then
        return false,
            source .. " must be a function",
            "invalid",
            0
    end

    options = type(options) == "table" and options or {}
    local timeout_ms = NonNegativeNumber(
        rawget(options, "timeout_ms"),
        DEFAULT_TIMEOUT_MS
    )
    local instruction_limit = PositiveInteger(
        rawget(options, "instruction_limit"),
        DEFAULT_INSTRUCTION_LIMIT
    )
    local hook_interval = math.min(
        instruction_limit,
        PositiveInteger(
            rawget(options, "hook_interval"),
            DEFAULT_HOOK_INTERVAL
        )
    )
    local quarantine_seconds = NonNegativeNumber(
        rawget(options, "quarantine_seconds"),
        DEFAULT_QUARANTINE_SECONDS
    )

    if quarantine_seconds > 0 and IsQuarantined(callback) then
        return false, nil, "quarantined", 0
    end

    local started_at = GetRealTimeMilliseconds()
    local instruction_count = 0
    local timeout_reason = nil
    local debug_library = GetDebugLibrary()
    if debug_library == nil then
        return false,
            source .. " cannot run because debug.sethook is unavailable",
            "invalid",
            0
    end
    local set_hook = debug_library.sethook

    local function CheckBudget()
        instruction_count = instruction_count + hook_interval
        local now = GetRealTimeMilliseconds()
        if instruction_count >= instruction_limit then
            timeout_reason = "instruction_limit"
        elseif timeout_ms > 0
            and started_at ~= nil
            and now ~= nil
            and now - started_at >= timeout_ms then
            timeout_reason = "wall_time"
        end
        if timeout_reason ~= nil then
            error(TIMEOUT_ERROR, 0)
        end
    end

    local argument_count = select("#", ...)
    local arguments = { ... }
    local callback_coroutine = coroutine.create(function()
        return pcall(
            callback,
            Unpack(arguments, 1, argument_count)
        )
    end)

    local hook_installed, hook_error = pcall(
        set_hook,
        callback_coroutine,
        CheckBudget,
        "",
        hook_interval
    )
    if not hook_installed then
        return false,
            source .. " execution hook failed: "
                .. (
                    type(hook_error) == "string"
                        and hook_error
                    or "<" .. type(hook_error) .. ">"
                ),
            "invalid",
            0
    end

    local resumed, completed, result = coroutine.resume(callback_coroutine)

    pcall(set_hook, callback_coroutine)
    if not resumed then
        result = completed
        completed = false
    elseif coroutine.status(callback_coroutine) ~= "dead" then
        completed = false
        result = source .. " must not yield"
    end

    local finished_at = GetRealTimeMilliseconds()
    local elapsed_ms = started_at ~= nil
            and finished_at ~= nil
            and finished_at >= started_at
            and finished_at - started_at
        or 0

    if not completed then
        local issue = result == TIMEOUT_ERROR and "timeout" or "error"
        Quarantine(callback, quarantine_seconds)
        return false,
            issue == "timeout"
                and (timeout_reason or "execution_budget")
                or result,
            issue,
            elapsed_ms
    end

    if timeout_ms > 0 and elapsed_ms >= timeout_ms then
        Log:Warn(
            "%s exceeded wall-time budget elapsed_ms=%.2f budget_ms=%.2f;"
                .. " result accepted",
            source,
            elapsed_ms,
            timeout_ms
        )
    end
    return true, result, nil, elapsed_ms
end

function M.Reset(callback)
    if type(callback) ~= "function" then
        return false
    end
    callback_health[callback] = nil
    return true
end

return M
