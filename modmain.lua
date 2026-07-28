local require = GLOBAL.require
local Mosswork = require("mosswork")

local registration = {
    id = "mosswork",
    name = {
        en = "Mosswork",
        zh = "Mosswork",
    },
    version = Mosswork.VERSION,
    api_version = Mosswork.API_VERSION,
    order = -1000,
}

if not GLOBAL.TheNet:IsDedicated() then
    registration.settings = require(
        "mosswork/preferences"
    ).GetSettings()
end

Mosswork.RegisterMod(registration)

if not GLOBAL.TheNet:IsDedicated() then
    AddClassPostConstruct("widgets/redux/craftingmenu_pinbar", function(pinbar)
        Mosswork.UI.Attach(pinbar)
    end)
end
