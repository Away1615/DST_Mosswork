local is_chinese = locale == "zh"
    or locale == "zhr"
    or locale == "zht"

local function T(english, chinese)
    return is_chinese and chinese or english
end

name = "Mosswork"
description = T(
    [[
Shared foundation for Mosswork mods.

Provides:
- One shared English/Chinese language preference for all registered mods
- Namespaced local player profiles
- A shared settings entry and declarative settings pages
- An open registry for Mosswork and third-party mods
- Logging, API checks, and value normalization helpers

This is a library dependency and does not add gameplay content by itself.
]],
    [[
Mosswork 系列模组的公共基础框架。

提供：
- 统一控制所有接入模组的中英文语言设置
- 隔离命名空间的玩家本机档案
- 统一设置入口与声明式设置页面
- 面向 Mosswork 和第三方模组的开放注册机制
- 日志、API 检查和通用数值规范化工具

这是一个库依赖模组，本身不添加游戏内容。
]]
)
author = "Nooobad"
version = "0.3.0"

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
