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
    es = {
        ["hub.title"] = "Configuración de Mosswork",
        ["mosswork.settings_title"] = "Configuración de Mosswork",
        ["mosswork.language"] = "Idioma de la interfaz",
        ["mosswork.language_tooltip"] =
            "Controla el idioma de la interfaz de todos los mods registrados en Mosswork.",
        ["common.apply"] = "Aplicar",
        ["common.reset"] = "Restaurar valores predeterminados",
        ["common.cancel"] = "Cancelar",
        ["common.close"] = "Cerrar",
    },
    ru = {
        ["hub.title"] = "Настройки Mosswork",
        ["mosswork.settings_title"] = "Настройки Mosswork",
        ["mosswork.language"] = "Язык интерфейса",
        ["mosswork.language_tooltip"] =
            "Управляет языком интерфейса всех модов, зарегистрированных в Mosswork.",
        ["common.apply"] = "Применить",
        ["common.reset"] = "Восстановить по умолчанию",
        ["common.cancel"] = "Отмена",
        ["common.close"] = "Закрыть",
    },
    fr = {
        ["hub.title"] = "Paramètres Mosswork",
        ["mosswork.settings_title"] = "Paramètres Mosswork",
        ["mosswork.language"] = "Langue de l’interface",
        ["mosswork.language_tooltip"] =
            "Définit la langue de l’interface de tous les mods enregistrés dans Mosswork.",
        ["common.apply"] = "Appliquer",
        ["common.reset"] = "Rétablir les valeurs par défaut",
        ["common.cancel"] = "Annuler",
        ["common.close"] = "Fermer",
    },
    de = {
        ["hub.title"] = "Mosswork-Einstellungen",
        ["mosswork.settings_title"] = "Mosswork-Einstellungen",
        ["mosswork.language"] = "Sprache der Benutzeroberfläche",
        ["mosswork.language_tooltip"] =
            "Legt die Sprache der Benutzeroberfläche für alle bei Mosswork registrierten Mods fest.",
        ["common.apply"] = "Anwenden",
        ["common.reset"] = "Standardeinstellungen",
        ["common.cancel"] = "Abbrechen",
        ["common.close"] = "Schließen",
    },
    ja = {
        ["hub.title"] = "Mosswork 設定",
        ["mosswork.settings_title"] = "Mosswork 設定",
        ["mosswork.language"] = "表示言語",
        ["mosswork.language_tooltip"] =
            "Mosswork に登録されたすべての Mod の表示言語を設定します。",
        ["common.apply"] = "適用",
        ["common.reset"] = "デフォルトに戻す",
        ["common.cancel"] = "キャンセル",
        ["common.close"] = "閉じる",
    },
    ko = {
        ["hub.title"] = "Mosswork 설정",
        ["mosswork.settings_title"] = "Mosswork 설정",
        ["mosswork.language"] = "인터페이스 언어",
        ["mosswork.language_tooltip"] =
            "Mosswork에 등록된 모든 모드의 인터페이스 언어를 설정합니다.",
        ["common.apply"] = "적용",
        ["common.reset"] = "기본값 복원",
        ["common.cancel"] = "취소",
        ["common.close"] = "닫기",
    },
}

function M.Get(key, language, ...)
    return Language.TranslateTable(STRINGS, key, language, ...)
end

return M
