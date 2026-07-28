local M = {}

function M.IsFiniteNumber(value)
    value = tonumber(value)
    return value ~= nil
        and value == value
        and value > -math.huge
        and value < math.huge
end

function M.ClampNumber(value, minimum, maximum, fallback)
    minimum = tonumber(minimum)
    maximum = tonumber(maximum)
    assert(
        M.IsFiniteNumber(minimum)
            and M.IsFiniteNumber(maximum)
            and minimum <= maximum,
        "ClampNumber requires a valid minimum and maximum"
    )

    value = M.IsFiniteNumber(value) and tonumber(value) or tonumber(fallback)
    if not M.IsFiniteNumber(value) then
        value = minimum
    end
    return math.max(minimum, math.min(maximum, value))
end

function M.ClampInteger(value, minimum, maximum, fallback)
    return math.floor(
        M.ClampNumber(value, minimum, maximum, fallback)
    )
end

function M.NormalizeBoolean(value, fallback)
    return type(value) == "boolean" and value or fallback == true
end

function M.NormalizeEnum(value, allowed, fallback)
    assert(type(allowed) == "table", "NormalizeEnum requires an option list")

    for _, option in ipairs(allowed) do
        if value == option then
            return value
        end
    end
    for _, option in ipairs(allowed) do
        if fallback == option then
            return fallback
        end
    end
    return allowed[1]
end

function M.CopyTable(value, seen)
    if type(value) ~= "table" then
        return value
    end

    seen = seen or {}
    if seen[value] ~= nil then
        return seen[value]
    end

    local copy = {}
    seen[value] = copy
    for key, item in pairs(value) do
        copy[M.CopyTable(key, seen)] = M.CopyTable(item, seen)
    end
    return copy
end

return M
