# Mosswork API Reference / Mosswork API 接口文档

This document describes the public API exposed by Mosswork `0.1.0`, API `1`.
本文说明 Mosswork `0.1.0`、公共 API `1` 的第三方接入接口。

> The Lua entry point is `mosswork`. Public consumers should not require
> files below `mosswork/` directly.
>
> Lua 公开入口只有 `mosswork`。第三方模组不应直接依赖
> `mosswork/` 下的内部文件。

## 1. Dependency and load order / 依赖与加载顺序

During local development, a consumer can declare the Mosswork folder aliases:

```lua
-- modinfo.lua
priority = 0

mod_dependencies = {
    {
        ["Mosswork"] = false,
    },
}
```

After Mosswork receives a Steam Workshop ID, keep the local aliases for
development and add the Workshop dependency used by published copies:

```lua
mod_dependencies = {
    {
        workshop = "workshop-<MOSSWORK_WORKSHOP_ID>",
        ["Mosswork"] = false,
    },
}
```

Mosswork uses `priority = 1000`. Normal gameplay consumers should use a lower
priority. Dedicated servers must download and enable both Mosswork and the
consumer.

Mosswork is not intended as a hidden client-only dependency. It and its current
consumers use `all_clients_require_mod = true`.

## 2. Import and compatibility / 导入与兼容检查

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(1, "Example Mod")
```

### Constants / 常量

| Symbol | Value | Description |
| --- | ---: | --- |
| `Mosswork.API_VERSION` | `1` | Public API contract version / 公共接口版本 |
| `Mosswork.VERSION` | `"0.1.0"` | Installed Mosswork mod version / 基础模组版本 |

### `Mosswork.AssertAPIVersion(required_version, consumer)`

Requires an integer and performs an exact comparison with
`Mosswork.API_VERSION`. It returns `true` on success and raises a descriptive error
on mismatch.

参数必须是整数，并与 `Mosswork.API_VERSION` 精确匹配。成功时返回 `true`；
不兼容时尽早抛出包含消费模组名称的错误。

Mosswork only increases `API_VERSION` for a breaking public API change. Patch
releases within one API version must remain compatible.

## 3. Minimal registration / 最小注册

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(1, "Example Mod")

local registration = Mosswork.RegisterMod({
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "1.0.0",
    api_version = 1,
    order = 100,
})
```

### Registration schema / 注册 Schema

| Field | Required | Contract |
| --- | --- | --- |
| `id` | yes | Unique lowercase namespace such as `author.mod_name` |
| `name` | yes | `TextValue`, described below |
| `api_version` | yes | Integer equal to `Mosswork.API_VERSION` |
| `version` | no | Consumer version string |
| `order` | no | Finite number used to sort the settings hub |
| `settings` | no | Declarative settings definition |
| `open_settings` | no | Custom settings-page callback |

`id` may contain lowercase letters, digits, `_`, `-`, and namespace dots. A
third-party ID must contain at least one dot. The exact ID `mosswork` is
reserved for the base mod. Use a stable author or project prefix to avoid
global collisions.

注册 ID 可以包含小写字母、数字、下划线、短横线和命名空间点，并且必须
至少包含一个点。精确 ID `mosswork` 只保留给基础模组。推荐使用稳定的
作者或项目名前缀。

### Ownership / 所有权

- `Mosswork.RegisterMod(definition)` validates the schema, rejects a duplicate ID,
  stores a copy, and returns a private handle.
- `Mosswork.UpdateMod(handle, definition)` replaces the original definition. The
  ID cannot change.
- `Mosswork.UnregisterMod(handle)` removes the registration and returns `true`;
  invalid handles return `false`.
- Only the original handle can update or remove a registration. An ID alone is
  never sufficient.
- A mod must register once. Do not register the same ID again from both
  `modmain.lua` and a client module.

注册时会复制定义表。重复 ID 会立即拒绝，不会静默覆盖。更新或注销必须
持有首次注册返回的句柄，因此其他模组不能只凭 ID 篡改条目。

## 4. i18n

Mosswork owns one language preference shared by all registered mods:

| Mode | Meaning |
| --- | --- |
| `"auto"` | Follow the current DST locale / 跟随 DST |
| `"en"` | Force English / 强制英语 |
| `"zh"` | Force Simplified Chinese / 强制简体中文 |
| `"es"` | Force Spanish / 强制西班牙语 |
| `"ru"` | Force Russian / 强制俄语 |
| `"fr"` | Force French / 强制法语 |
| `"de"` | Force German / 强制德语 |
| `"ja"` | Force Japanese / 强制日语 |
| `"ko"` | Force Korean / 强制韩语 |

In automatic mode, Mosswork recognizes the following DST locale aliases:

| Resolved language | Locale codes |
| --- | --- |
| `"en"` | `en`, and any unsupported locale |
| `"zh"` | `zh`, `zhr`, `zht` |
| `"es"` | `es`, `mex` |
| `"ru"` | `ru` |
| `"fr"` | `fr` |
| `"de"` | `de` |
| `"ja"` | `ja`, `jp` |
| `"ko"` | `ko`, `kr` |

自动模式会按上表识别 DST 语言代码；不受支持的语言回退到英语。业务模组
不应再创建自己的语言设置，应直接使用 Mosswork 的共享选择。

### Create a translator / 创建翻译器

```lua
local Mosswork = GLOBAL.require("mosswork")

local I18N = Mosswork.Language.Create({
    en = {
        ["mod.name"] = "Example Mod",
        ["message.count"] = "Placed %d items",
    },
    zh = {
        ["mod.name"] = "示例模组",
        ["message.count"] = "已放置 %d 个物品",
    },
    es = {
        ["mod.name"] = "Mod de ejemplo",
        ["message.count"] = "Se colocaron %d objetos",
    },
}, "author.example_mod")

print(I18N.Translate("mod.name"))
print(I18N.Translate("message.count", 3))
```

Fallback order is:

1. the resolved language table;
2. the English table;
3. the translation key itself.

翻译回退顺序是：当前语言、英语、翻译键本身。传入额外参数时使用
`string.format`；格式错误会记录到 Mosswork 日志，并返回未格式化文字。

### Translator methods / 翻译器方法

| Method | Description |
| --- | --- |
| `I18N.GetLanguage()` | Returns `"auto"` or one of the eight language codes |
| `I18N.GetResolvedLanguage()` | Returns one of the eight effective language codes |
| `I18N.Translate(key, ...)` | Resolves and optionally formats one key |
| `I18N.AddListener(callback)` | Runs callback after the shared language changes |
| `I18N.RemoveListener(callback)` | Removes the exact callback |
| `I18N.NormalizeLanguage(value)` | Returns a valid mode, otherwise `"auto"` |
| `I18N.GetSupportedLanguages()` | Returns a new array containing the eight language codes |

The translator also exposes `LANGUAGE_AUTO`, `LANGUAGE_ENGLISH`,
`LANGUAGE_CHINESE`, `LANGUAGE_SPANISH`, `LANGUAGE_RUSSIAN`,
`LANGUAGE_FRENCH`, `LANGUAGE_GERMAN`, `LANGUAGE_JAPANESE`, and
`LANGUAGE_KOREAN`.

Listener callbacks receive `(language_mode, resolved_language)`. Each listener
runs inside its own `pcall`; one failure is logged without interrupting the
remaining listeners.

语言监听器参数为 `(language_mode, resolved_language)`。每个监听器独立
执行，一个监听器抛错不会阻止其他模组刷新。

Example for runtime DST action text:

```lua
local function RefreshActionText()
    MY_ACTION.str = I18N.Translate("action.name")
end

I18N.AddListener(RefreshActionText)
```

### TextValue

Registration names, settings titles, labels, hover text, and option text accept
one of these forms:

```lua
"Static text"

{
    en = "English text",
    zh = "中文文字",
    es = "Texto en español",
    ru = "Русский текст",
    fr = "Texte français",
    de = "Deutscher Text",
    ja = "日本語のテキスト",
    ko = "한국어 텍스트",
}

function(values, language)
    return language == "zh" and "动态文字" or "Dynamic text"
end
```

Text functions are isolated with `pcall`. A failed resolver is logged with the
registration source and produces an empty string.

### Direct language functions / 直接语言函数

These functions are public, although normal consumer mods usually need only
`Language.Create`:

| Function | Result |
| --- | --- |
| `Language.GetAutomaticLanguage()` | Effective locale from DST |
| `Language.NormalizeLanguage(value)` | Valid mode or `"auto"` |
| `Language.ResolveLanguage(value)` | One of the eight effective language codes |
| `Language.SetLanguage(value)` | Sets runtime state and broadcasts listeners |
| `Language.GetLanguage()` | Current mode |
| `Language.GetResolvedLanguage()` | Current effective language |
| `Language.GetSupportedLanguages()` | New array of the eight supported language codes |
| `Language.AddListener(fn, source)` | Adds an isolated global listener |
| `Language.RemoveListener(fn)` | Removes a global listener |
| `Language.TranslateTable(strings, key, language, ...)` | Translates a raw table |
| `Language.ResolveText(value, language, values, source)` | Resolves `TextValue` |
| `Language.GetModeOptions(language)` | Spinner options for auto plus eight languages |
| `Language.Create(strings, source)` | Creates a scoped translator |

Mosswork's settings hub is the owner of the saved language preference.
Consumers should not call `SetLanguage` to create a second language UI.

### `modinfo.lua`

`modinfo.lua` is evaluated before the in-world Mosswork profile is available.
Localize pre-world metadata independently:

```lua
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

local translations = {
    en = { name = "Example Mod", description = "English description" },
    zh = { name = "示例模组", description = "中文说明" },
    es = { name = "Mod de ejemplo", description = "Descripción en español" },
    ru = { name = "Пример мода", description = "Описание на русском" },
    fr = { name = "Mod exemple", description = "Description française" },
    de = { name = "Beispiel-Mod", description = "Deutsche Beschreibung" },
    ja = { name = "サンプル Mod", description = "日本語の説明" },
    ko = { name = "예제 모드", description = "한국어 설명" },
}

local language = LANGUAGE_BY_LOCALE[string.lower(locale or "")] or "en"
local text = translations[language]

name = text.name
description = text.description
```

This follows the current DST locale, not the manual Mosswork choice.

## 5. Namespaced local profiles / 本机档案

```lua
local Values = Mosswork.Values

local function Defaults()
    return {
        enabled = true,
        amount = 5,
    }
end

local function Normalize(settings)
    settings = type(settings) == "table" and settings or {}
    return {
        enabled = Values.NormalizeBoolean(settings.enabled, true),
        amount = Values.ClampInteger(settings.amount, 1, 10, 5),
    }
end

local store = Mosswork.Profile.Create("author.example_mod", {
    defaults = Defaults,
    normalize = Normalize,
})

local current = store:Load()
current = store:Save(current)
```

The actual DST profile key is:

```text
mosswork.settings.v1.<namespace>
```

Each namespace is isolated. Mosswork does not migrate legacy keys.

### Store methods / Store 方法

| Method | Contract |
| --- | --- |
| `store:GetDefaults()` | Returns a copied default table |
| `store:Normalize(settings)` | Merges defaults, calls the normalizer, returns a copy |
| `store:Load()` | Reads and normalizes the current local profile value |
| `store:Save(settings)` | Normalizes, writes, calls `Profile:Save()`, returns a copy |
| `store:Reset()` | Returns normalized defaults without saving |
| `store:GetKey()` | Returns the complete DST profile key |

Use a normalizer that returns the complete canonical shape. It should clamp
numbers and remove stale or unknown values when desired.

## 6. Declarative settings / 声明式设置页面

Attach settings only where client UI is available:

```lua
local registration = {
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "1.0.0",
    api_version = 1,
    order = 100,
}

if not GLOBAL.TheNet:IsDedicated() then
    registration.settings = BuildSettingsDefinition()
end

local handle = Mosswork.RegisterMod(registration)
```

A complete definition:

```lua
local current = store:Load()

local function Text(en, zh)
    return {
        en = en,
        zh = zh,
    }
end

local function BuildSettingsDefinition()
    return {
        title = Text("Example Settings", "示例设置"),
        label_width = 280,
        spinner_width = 210,

        get_values = function()
            return Mosswork.Values.CopyTable(current)
        end,
        get_defaults = function()
            return store:Reset()
        end,
        normalize = function(values, changed_key)
            return store:Normalize(values)
        end,
        preview = function(values, changed_key)
            ApplyPreview(values)
        end,
        apply = function(values)
            current = store:Save(values)
        end,
        cancel = function(original_values, current_values)
            ApplyPreview(original_values)
        end,

        fields = {
            {
                key = "enabled",
                label = Text("Enabled", "启用"),
                hover = Text(
                    "Enable this feature.",
                    "启用此功能。"
                ),
                options = {
                    {
                        text = Text("Yes", "是"),
                        data = true,
                    },
                    {
                        text = Text("No", "否"),
                        data = false,
                    },
                },
            },
            {
                key = "amount",
                label = Text("Amount", "数量"),
                options = function(values, language)
                    return {
                        { text = "1", data = 1 },
                        { text = "5", data = 5 },
                        { text = "10", data = 10 },
                    }
                end,
            },
        },
    }
end
```

### Settings callbacks / 设置回调

| Callback | Arguments | Behavior |
| --- | --- | --- |
| `get_values` | none | Returns current values; fallback `{}` |
| `get_defaults` | none | Returns defaults; fallback `{}` |
| `normalize` | `values, changed_key` | Returns a complete normalized table |
| `preview` | `values, changed_key` | Optional immediate preview |
| `apply` | `values` | Saves/applies; returning `false` keeps the screen open |
| `cancel` | `original_values, current_values` | Reverts optional previews |
| `open` | `entry` | Opens a custom page instead of declarative fields |

`changed_key` is a field key or `"__reset"`. The framework copies values at
callback boundaries.

设置回调都通过独立 `pcall` 执行并记录注册 ID。单个业务模组的异常不会
中断设置中心。`apply` 返回 `false` 时页面保持打开。

### Field schema / 字段 Schema

| Field | Required | Contract |
| --- | --- | --- |
| `key` | yes | Unique string key in the settings table |
| `label` | yes | `TextValue` |
| `hover` | no | `TextValue` |
| `options` | yes | Non-empty array or callback returning an array |

Each option is:

```lua
{
    text = TextValue,
    data = any_non_nil_value,
}
```

Limits:

- at most `64` fields per settings definition;
- at most `256` options per field;
- five field rows are visible at once;
- additional fields use the built-in scroll area.

Static schemas are validated during registration. Dynamic options are validated
when the page builds them.

### Custom settings page / 自定义设置页

```lua
Mosswork.RegisterMod({
    id = "author.custom_mod",
    name = "Custom Mod",
    version = "1.0.0",
    api_version = 1,
    open_settings = function(entry)
        GLOBAL.TheFrontEnd:PushScreen(CreateCustomScreen())
    end,
})
```

`open_settings` takes priority over `settings`. `settings.open` is the equivalent
callback inside a settings definition.

## 7. Registry, settings, and UI / 注册表、设置与 UI

### Registration API

| Function | Description |
| --- | --- |
| `Mosswork.RegisterMod(definition)` | Register and return private handle |
| `Mosswork.UpdateMod(handle, definition)` | Replace owned registration |
| `Mosswork.UnregisterMod(handle)` | Remove owned registration |
| `Mosswork.GetRegisteredMods(settings_only)` | Return copied, sorted entries |

### `Mosswork.Registry`

| Function | Description |
| --- | --- |
| `Registry.Get(id)` | Return a copied entry or `nil` |
| `Registry.List(settings_only)` | Return copied entries sorted by `order`, then ID |
| `Registry.AddListener(fn, source)` | Listen for registry or language changes |
| `Registry.RemoveListener(fn)` | Remove the exact listener |

Registry listeners execute independently. Entries returned by the registry are
copies; editing them does not mutate the stored registration.

### `Mosswork.Settings`

| Function | Description |
| --- | --- |
| `Settings.Open(id)` | Open one registered settings page |
| `Settings.OpenDefault()` | Open the Mosswork settings hub |
| `Settings.RefreshUI()` | Refresh registry-driven UI |

These functions return `true` when a page was opened and `false` when no usable
page or front end is available.

### `Mosswork.UI`

| Function | Description |
| --- | --- |
| `UI.Attach(crafting_pinbar)` | Attach the shared green entry to a crafting pin bar |
| `UI.Refresh()` | Refresh entry visibility and localized hover text |

`UI.Attach` is intended for Mosswork's own integration. Consumers normally only
register settings and should not create another global entry.

## 8. Logging / 日志

```lua
local Log = Mosswork.Log.Create("author.example_mod")

Log:Debug("value = %s", tostring(value))
Log:Info("loaded version %s", "1.0.0")
Log:Warn("using fallback")
Log:Error("callback failed: %s", tostring(reason))
```

Output format:

```text
[Mosswork][author.example_mod][INFO] loaded version 1.0.0
```

| Function | Description |
| --- | --- |
| `Mosswork.Log.SetLevel(level)` | Set global threshold |
| `Mosswork.Log.Create(namespace)` | Create a namespaced logger |
| `logger:SetLevel(level)` | Override threshold for this logger |
| `logger:Debug/Info/Warn/Error(message, ...)` | Formatted output |

Valid level names are `debug`, `info`, `warn`, and `error`. The default global
level is `info`.

## 9. Value helpers / 数值工具

| Function | Contract |
| --- | --- |
| `Values.IsFiniteNumber(value)` | Accepts finite numeric values or numeric strings |
| `Values.ClampNumber(value, min, max, fallback)` | Converts and clamps |
| `Values.ClampInteger(value, min, max, fallback)` | Clamps, then floors |
| `Values.NormalizeBoolean(value, fallback)` | Accepts only real booleans |
| `Values.NormalizeEnum(value, allowed, fallback)` | Returns matching value, fallback, or first option |
| `Values.CopyTable(value)` | Deep-copies tables and preserves cycles |

`ClampNumber` raises an error when the supplied minimum and maximum are invalid.
`NormalizeEnum` requires an option array.

## 10. Failure isolation and limits / 故障隔离与限制

Mosswork isolates:

- language listeners;
- registry listeners;
- dynamic text resolvers;
- dynamic settings options;
- settings lifecycle callbacks;
- custom page open callbacks.

Errors are logged with the registration or listener source. They do not abort
the remaining broadcast or settings hub.

Schema errors and API mismatches are intentionally not hidden: registration
fails immediately so the author can fix an invalid public contract.

Mosswork does not:

- provide server-authoritative gameplay rules;
- synchronize arbitrary settings between players;
- migrate legacy profile keys;
- permit one mod to overwrite another registration;
- guarantee compatibility across different public API versions.

## 11. Public API index / 公开接口索引

```text
Mosswork.API_VERSION
Mosswork.VERSION
Mosswork.AssertAPIVersion(required_version, consumer)
Mosswork.RegisterMod(definition)
Mosswork.UpdateMod(handle, definition)
Mosswork.UnregisterMod(handle)
Mosswork.GetRegisteredMods(settings_only)

Mosswork.Language
Mosswork.Profile
Mosswork.Settings
Mosswork.Registry
Mosswork.Log
Mosswork.Values
Mosswork.UI
```

For a production integration, use only this index and the documented members of
its submodules. Internal files may change without increasing
`Mosswork.API_VERSION`.

正式接入只应依赖本索引及本文明确列出的子模块成员。内部文件结构可能在
不增加公共 API 版本的情况下调整。
