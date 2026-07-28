local LANGUAGE_BY_LOCALE = {
    zh = "zh",
    zhr = "zh",
    zht = "zh",
    es = "es",
    mex = "es",
    ru = "ru",
    fr = "fr",
    de = "de",
    ja = "ja",
    jp = "ja",
    ko = "ko",
    kr = "ko",
}

local TRANSLATIONS = {
    en = {
        name = "Mosswork",
        description = [[
Shared foundation for Mosswork mods.

Provides one shared language setting, namespaced local player profiles, a unified settings hub, mod registration, logging, API checks, and value helpers.

Library dependency only; adds no gameplay content.
]],
    },
    zh = {
        name = "Mosswork",
        description = [[
Mosswork 系列模组的公共基础。

提供统一语言设置、按命名空间隔离的玩家本机档案、统一设置中心、模组注册、日志、API 检查和通用数值工具。

这是一个库依赖，本身不添加玩法内容。
]],
    },
    es = {
        name = "Mosswork",
        description = [[
Base compartida para los mods de Mosswork.

Ofrece un idioma compartido, perfiles locales separados por espacio de nombres, un centro de ajustes unificado, registro de mods, registros de eventos, comprobaciones de API y utilidades de valores.

Es solo una dependencia de biblioteca; no añade contenido jugable.
]],
    },
    ru = {
        name = "Mosswork",
        description = [[
Общая основа для модов Mosswork.

Предоставляет единый выбор языка, локальные профили с пространствами имён, общий центр настроек, регистрацию модов, журналирование, проверку API и утилиты значений.

Это только библиотечная зависимость; игровой контент не добавляется.
]],
    },
    fr = {
        name = "Mosswork",
        description = [[
Base commune pour les mods Mosswork.

Fournit une langue partagée, des profils locaux isolés par espace de noms, un centre de paramètres unifié, l’enregistrement des mods, les journaux, la vérification d’API et des outils de valeurs.

Il s’agit uniquement d’une dépendance de bibliothèque, sans contenu de jeu.
]],
    },
    de = {
        name = "Mosswork",
        description = [[
Gemeinsame Grundlage für Mosswork-Mods.

Bietet eine gemeinsame Spracheinstellung, getrennte lokale Profile, ein einheitliches Einstellungszentrum, Mod-Registrierung, Protokollierung, API-Prüfungen und Werthilfen.

Nur eine Bibliotheksabhängigkeit; fügt keine Spielinhalte hinzu.
]],
    },
    ja = {
        name = "Mosswork",
        description = [[
Mosswork Mod 共通の基盤です。

共通の言語設定、名前空間で分離されたローカルプロフィール、統一設定画面、Mod 登録、ログ、API 確認、値の補助機能を提供します。

ライブラリ依存関係のみで、ゲーム内容は追加しません。
]],
    },
    ko = {
        name = "Mosswork",
        description = [[
Mosswork 모드를 위한 공통 기반입니다.

공용 언어 설정, 네임스페이스로 분리된 로컬 프로필, 통합 설정 화면, 모드 등록, 로그, API 검사 및 값 보정 도구를 제공합니다.

라이브러리 의존성 전용이며 게임 콘텐츠는 추가하지 않습니다.
]],
    },
}

local language = LANGUAGE_BY_LOCALE[
    type(locale) == "string" and string.lower(locale) or ""
] or "en"
local selected = TRANSLATIONS[language]

name = selected.name
description = selected.description
author = "Nooobad"
version = "0.1.0"

icon_atlas = "modicon.xml"
icon = "modicon.tex"

api_version = 10
dst_compatible = true
all_clients_require_mod = true
client_only_mod = false
priority = 1000

server_filter_tags = {
    "mosswork",
    "library",
}
