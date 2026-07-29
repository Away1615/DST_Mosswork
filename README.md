# Mosswork

[English](#english) · [简体中文](#简体中文)

Shared infrastructure for the Mosswork mod family and third-party Don't
Starve Together mods.

- Mod version: `0.1.0`
- Public API version: `1`
- Author: `Nooobad`
- License: [MIT](LICENSE)

## English

### Overview

Mosswork is a required base mod. It does not add gameplay content by itself.

It provides:

- one shared language preference for every registered mod;
- automatic locale detection and manual language selection;
- namespaced local player profiles;
- a unified green settings entry and mod settings hub;
- declarative, scrollable settings pages;
- stable scalar option values for reliable save and spinner selection;
- collision-safe mod registration with handle-owned updates;
- execution-budgeted extension callbacks, strict nested schemas, safe text
  parsing, logging, API checks, and value helpers.

### Supported languages

Mosswork supports eight runtime languages:

| Language | Mosswork code | Automatic DST locale |
| --- | --- | --- |
| English | `en` | `en` and unsupported locales |
| Simplified Chinese | `zh` | `zh`, `zhr`, `zht` |
| Spanish | `es` | `es`, `mex` |
| Russian | `ru` | `ru` |
| French | `fr` | `fr` |
| German | `de` | `de` |
| Japanese | `ja` | `ja`, `jp` |
| Korean | `ko` | `ko`, `kr` |

`Automatic` follows DST. Players can manually select any supported language
from the Mosswork settings hub. Missing translation keys fall back to English.
The selected language is stored locally and updates every registered Mosswork
mod at runtime.

Traditional Chinese DST locales currently use the Simplified Chinese Mosswork
translation.

### Player use

Install and enable Mosswork together with every mod that depends on it. Click
the small green button beside the crafting menu to open the shared settings
hub.

- The language selector is always at the top.
- Registered gameplay mods appear below it.
- Each mod saves settings in its own local namespace.
- Dedicated servers and all joining players load the same base version.

### Mod author quick start

Declare Mosswork as a dependency, then load the public entry point:

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(1, "Example Mod")

local registration = Mosswork.RegisterMod({
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "0.1.0",
    api_version = 1,
})
```

Public modules:

- `Mosswork.Language`
- `Mosswork.Profile`
- `Mosswork.Settings`
- `Mosswork.Registry`
- `Mosswork.Log`
- `Mosswork.Callback`
- `Mosswork.Values`
- `Mosswork.UI`

See the complete [Mosswork API Reference](docs/API.md) for dependency metadata,
eight-language i18n, profile storage, registration ownership, settings schemas,
callbacks, limits, and public function signatures.

### Compatibility contract

- The public entry point is `require("mosswork")`.
- API versions use exact matching.
- The complete `mosswork` and `mosswork.*` registration/profile namespace is
  reserved for official Mosswork modules.
- Third-party IDs must be unique namespaced values such as
  `author.mod_name`.
- Unknown schema fields are rejected at registration, settings, field, and
  option levels; field and option arrays must be dense and respect their hard
  limits.
- Extension callbacks must return without yielding. Pure-Lua infinite loops
  are interrupted by execution budgets; native C calls cannot be pre-empted
  inside DST's shared Lua VM.
- `TextValue` translation tables require an English fallback.
- Custom settings pages use `registration.settings.open` only.
- Duplicate registrations are rejected.
- Updates and unregister operations require the private registration handle.
- There is no legacy API or profile migration layer.

## 简体中文

### 简介

Mosswork 是 Mosswork 系列和第三方 DST 模组共用的必需基础模组，本身
不添加玩法内容。

它提供：

- 所有接入模组共用的一份语言偏好；
- DST 语言自动检测与手动语言选择；
- 按命名空间隔离的玩家本机档案；
- 统一的小绿点设置入口和模组设置中心；
- 支持滚动的声明式设置页面；
- 能可靠保存并回选的标量设置选项契约；
- 不会静默覆盖重复 ID 的模组注册机制；
- 带执行预算的第三方回调、严格的嵌套 Schema、安全文本解析、日志、
  API 检查和通用数值工具。

### 支持语言

Mosswork 支持八种运行时语言：

| 语言 | Mosswork 代码 | 自动识别的 DST locale |
| --- | --- | --- |
| 英语 | `en` | `en` 和尚未支持的语言 |
| 简体中文 | `zh` | `zh`、`zhr`、`zht` |
| 西班牙语 | `es` | `es`、`mex` |
| 俄语 | `ru` | `ru` |
| 法语 | `fr` | `fr` |
| 德语 | `de` | `de` |
| 日语 | `ja` | `ja`、`jp` |
| 韩语 | `ko` | `ko`、`kr` |

`自动`会跟随 DST。玩家也可以在 Mosswork 设置中心手动选择任意一种
支持语言。缺失翻译键回退到英语；语言偏好保存在当前玩家本机，并在
运行时统一刷新所有接入 Mosswork 的模组。

DST 繁体中文 locale 当前使用 Mosswork 的简体中文翻译。

### 玩家使用

把 Mosswork 与所有依赖它的业务模组一起安装并启用。点击制作栏旁的
小绿点即可打开设置中心。

- 顶部始终显示语言切换。
- 下方列出已经注册的业务模组。
- 每个模组分别保存自己的玩家本机设置。
- 专用服务器和所有加入的玩家加载同一个基础版本。

### 模组作者快速接入

先在 `modinfo.lua` 声明 Mosswork 依赖，再加载公开入口：

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(1, "Example Mod")

local registration = Mosswork.RegisterMod({
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "0.1.0",
    api_version = 1,
})
```

公开模块：

- `Mosswork.Language`
- `Mosswork.Profile`
- `Mosswork.Settings`
- `Mosswork.Registry`
- `Mosswork.Log`
- `Mosswork.Callback`
- `Mosswork.Values`
- `Mosswork.UI`

完整的依赖声明、八语言 i18n、档案存储、注册所有权、设置 Schema、回调
参数、限制和公开函数签名，请阅读
[Mosswork API 接口文档](docs/API.md)。

### 兼容约定

- 公开入口为 `require("mosswork")`。
- 公共 API 版本采用精确匹配。
- 完整的 `mosswork` 与 `mosswork.*` 注册/档案命名空间只保留给官方
  Mosswork 模组。
- 第三方 ID 必须使用 `author.mod_name` 形式的全局唯一命名空间。
- 注册、设置、字段和选项层级中的未知 Schema 字段都会被拒绝；字段与
  选项必须是连续数组并遵守硬上限。
- 扩展回调必须正常返回且不能 yield。纯 Lua 死循环会被执行预算中断；
  DST 共享 Lua VM 中正在执行的原生 C 调用无法被抢占。
- `TextValue` 翻译表必须提供英语回退。
- 自定义设置页面只使用 `registration.settings.open`。
- 重复注册会被拒绝。
- 更新和注销必须使用首次注册返回的私有句柄。
- 不提供旧 API 或旧档案迁移层。

## License

Mosswork 的原创代码采用 [MIT License](LICENSE)。Don't Starve Together、
Klei 以及第三方名称和游戏资源不属于本许可证授权范围。
