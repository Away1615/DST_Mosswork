# Mosswork

[English](#english) · [简体中文](#简体中文)

Mosswork is a shared runtime and settings framework for Don't Starve Together
mods. It does not add gameplay content by itself.

- Mod version: `0.3.0`
- Public API version: `3`
- Author: `Nooobad`
- License: [MIT](LICENSE)

## English

### What Mosswork provides

- One shared i18n preference for every registered mod:
  `Automatic`, `English`, and `简体中文`.
- Runtime language switching with English fallback.
- Namespaced local player profiles.
- A shared green settings entry beside the crafting menu.
- A settings hub and declarative, scrollable settings screens.
- A collision-safe registry for Mosswork and third-party mods.
- Isolated extension callbacks, logging, API checks, and value helpers.

Mosswork is a required library for mods that use these services. Players must
install and enable it together with each dependent mod.

### Player use

Open the small green button beside the crafting menu to enter the Mosswork
settings hub.

- The language selector is always shown at the top.
- `Automatic` follows the current DST language.
- Chinese DST locales use Simplified Chinese; unsupported locales fall back to
  English.
- Registered gameplay mods appear below the language selector.
- Each mod stores its own settings in a separate local profile namespace.

Changing the Mosswork language immediately updates every registered mod that
uses the i18n API.

### For mod authors

Load the framework through DST's global `require`, check API compatibility, and
register exactly once:

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(3, "Example Mod")

local registration = Mosswork.RegisterMod({
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "1.0.0",
    api_version = 3,
})
```

The public API includes:

- `Mosswork.Language`: i18n, automatic/manual language resolution, translators,
  and listeners.
- `Mosswork.Profile`: namespaced local settings storage.
- `Mosswork.Settings`: settings hub and settings-page access.
- `Mosswork.Registry`: read-only registry access and change listeners.
- `Mosswork.Log`: namespaced logging.
- `Mosswork.Values`: number, boolean, enum, and table normalization helpers.

See the complete [Mosswork API Reference](docs/API.md) for dependency metadata,
registration ownership, i18n fallback rules, settings schemas, callback
contracts, examples, and every public function.

### Runtime and compatibility

- Mosswork uses `all_clients_require_mod = true`.
- Dependent gameplay mods should load after Mosswork and declare it through
  `mod_dependencies`.
- Dedicated servers must download and enable both Mosswork and the dependent
  mod.
- Registration IDs and profile namespaces must be globally unique, lowercase,
  namespaced values such as `author.mod_name`. The exact ID `mosswork` is
  reserved for the base mod.
- Duplicate IDs are rejected. Updates and unregister operations require the
  private handle returned by the original registration.
- Third-party callbacks are validated and executed independently. One extension
  error is logged without stopping other registered mods.
- API version checks use exact matching. API `3` consumers will fail early
  against an incompatible framework version.
- There is no legacy profile or registration compatibility layer.

### Repository files

- `modinfo.lua`: in-game metadata and localized in-game description.
- `modmain.lua`: Mosswork registration and shared UI attachment.
- `scripts/mosswork.lua`: public API entry point.
- `scripts/mosswork/`: Mosswork modules.
- `scripts/screens/`: shared settings hub and scrollable settings page.
- `docs/API.md`: public third-party API documentation.

## 简体中文

### Mosswork 提供什么

Mosswork 是面向 Don't Starve Together 模组的公共运行时与设置框架，本身
不添加玩法内容。

- 所有接入模组共用一份 i18n 语言偏好：
  `自动`、`English`、`简体中文`。
- 支持运行时切换语言，并以英语作为缺失翻译的后备语言。
- 使用命名空间隔离每个模组的玩家本机档案。
- 在制作栏旁提供统一的绿色设置入口。
- 提供模组列表和可滚动的声明式设置页面。
- 提供不会静默覆盖重复 ID 的模组注册表。
- 提供扩展回调故障隔离、日志、API 检查和通用数值工具。

玩家需要把 Mosswork 与依赖它的业务模组一起安装并启用。

### 玩家如何使用

点击制作栏旁的小绿点即可打开 Mosswork 设置中心。

- 顶部始终直接显示语言切换。
- `自动`会跟随当前 DST 语言。
- DST 中文语言代码会使用简体中文，尚未支持的语言回退为英语。
- 语言选项下方列出已经接入并提供设置页面的业务模组。
- 每个模组的个人设置分别保存在独立的本机档案命名空间中。

修改 Mosswork 语言后，所有使用 i18n API 的接入模组会立即刷新。

### 模组作者接入

通过 DST 的全局 `require` 加载框架，检查 API 版本，并且只注册一次：

```lua
local Mosswork = GLOBAL.require("mosswork")

Mosswork.AssertAPIVersion(3, "Example Mod")

local registration = Mosswork.RegisterMod({
    id = "author.example_mod",
    name = {
        en = "Example Mod",
        zh = "示例模组",
    },
    version = "1.0.0",
    api_version = 3,
})
```

公开能力包括：

- `Mosswork.Language`：i18n、自动/手动语言解析、翻译器与语言监听器。
- `Mosswork.Profile`：使用命名空间隔离的本机设置存储。
- `Mosswork.Settings`：设置中心和设置页面入口。
- `Mosswork.Registry`：注册表只读查询与变化监听。
- `Mosswork.Log`：带来源命名空间的日志。
- `Mosswork.Values`：数值、布尔、枚举和表复制工具。

完整的依赖声明、注册所有权、i18n 回退规则、设置 Schema、回调参数、
接入示例和公开函数列表，请阅读
[Mosswork API 接口文档](docs/API.md)。

### 运行与兼容约定

- Mosswork 使用 `all_clients_require_mod = true`。
- 业务模组应在 Mosswork 之后加载，并通过 `mod_dependencies` 声明依赖。
- 专用服务器需要同时下载并启用 Mosswork 与业务模组。
- 注册 ID 和档案命名空间必须是全局唯一的小写命名空间，例如
  `author.mod_name`；精确 ID `mosswork` 只保留给基础模组。
- 重复 ID 会被拒绝；更新和注销只能使用首次注册返回的私有句柄。
- 第三方回调会先验证并逐个隔离执行；一个扩展报错只会记录日志，
  不会中断其他接入模组。
- API 版本采用精确匹配。依赖 API `3` 的模组遇到不兼容版本会尽早报错。
- 不提供旧档案键或旧注册格式的兼容迁移层。

### 仓库结构

- `modinfo.lua`：游戏内元数据与双语游戏内说明。
- `modmain.lua`：Mosswork 自身注册和统一 UI 入口挂载。
- `scripts/mosswork.lua`：公开 API 入口。
- `scripts/mosswork/`：Mosswork 模块。
- `scripts/screens/`：设置中心与可滚动设置页。
- `docs/API.md`：第三方公开接入文档。

## License

Mosswork 的原创代码采用 [MIT License](LICENSE)。Don't Starve Together、
Klei 以及第三方名称和游戏资源不属于本许可证授权范围。
