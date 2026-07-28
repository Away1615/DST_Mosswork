local Language = require("mosswork/language")

local M = {}

local STRINGS = {
    en = {
        ["hub.title"] = "Mosswork Settings",
        ["mosswork.settings_title"] = "Mosswork Settings",
        ["mosswork.language"] = "Interface Language",
        ["mosswork.language_tooltip"] =
            "Controls the interface language of every mod registered with Mosswork.",
        ["common.apply"] = "Apply",
        ["common.reset"] = "Restore Defaults",
        ["common.cancel"] = "Cancel",
        ["common.close"] = "Close",
    },
    zh = {
        ["hub.title"] = "Mosswork 设置",
        ["mosswork.settings_title"] = "Mosswork 设置",
        ["mosswork.language"] = "界面语言",
        ["mosswork.language_tooltip"] =
            "统一控制所有接入 Mosswork 模组的界面语言。",
        ["common.apply"] = "应用",
        ["common.reset"] = "恢复默认",
        ["common.cancel"] = "取消",
        ["common.close"] = "关闭",
    },
}

function M.Get(key, language, ...)
    return Language.TranslateTable(STRINGS, key, language, ...)
end

return M
