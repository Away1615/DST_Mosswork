local Image = require("widgets/image")
local ImageButton = require("widgets/imagebutton")
local Language = require("mosswork/language")
local Registry = require("mosswork/registry")
local Settings = require("mosswork/settings")
local Strings = require("mosswork/strings")
local Log = require("mosswork/log").Create("ui")

local M = {}
local buttons = setmetatable({}, { __mode = "k" })

local function GetHoverText()
    return Strings.Get(
        "hub.title",
        Language.GetResolvedLanguage()
    )
end

function M.Refresh()
    local entries = Registry.List(true)
    local hover_text = GetHoverText()
    for button, metadata in pairs(buttons) do
        if #entries == 0 then
            button:Hide()
        else
            button:Show()
            button:SetHoverText(
                hover_text,
                metadata.hover_options
            )
        end
    end
end

function M.Attach(pinbar)
    local root = pinbar ~= nil and pinbar.root or nil
    if root == nil then
        Log:Warn("crafting pin bar has no root; settings entry was not attached")
        return nil
    end

    local existing = pinbar.mosswork_settings_button
    if existing ~= nil then
        buttons[existing] = existing._mosswork_metadata
        M.Refresh()
        return existing
    end

    local crafting_hud = pinbar.crafting_hud
    local is_left = crafting_hud == nil or crafting_hud.is_left_aligned
    local open_button = pinbar.open_menu_button
    local open_position = open_button ~= nil
            and open_button.GetPosition ~= nil
            and open_button:GetPosition()
        or nil
    local open_x = open_position ~= nil and open_position.x or 0
    local button_x = open_x + (is_left and 51 or -51)
    local button_y = open_position ~= nil and open_position.y or 378
    local crafting_atlas = resolvefilepath(CRAFTING_ATLAS)
    local button = root:AddChild(ImageButton(
        crafting_atlas,
        "crafting_tab.tex",
        "crafting_tab.tex",
        nil,
        nil,
        nil,
        { 1, 1 },
        { 0, 0 }
    ))
    button:SetPosition(button_x, button_y)
    button:SetNormalScale(is_left and 0.32 or -0.32, 0.32)
    button:SetFocusScale(is_left and 0.32 or -0.32, 0.32)
    button:SetOnClick(Settings.OpenDefault)

    local indicator_x = is_left and 52 or -52
    button.indicator_glow = button.image:AddChild(
        Image("images/global_redux.xml", "shop_glow.tex")
    )
    button.indicator_glow:SetPosition(indicator_x, 0)
    button.indicator_glow:SetScale(0.4)
    button.indicator_glow:SetTint(0.18, 0.82, 0.12, 0.38)

    button.indicator = button.image:AddChild(
        Image("images/button_icons.xml", "circle.tex")
    )
    button.indicator:SetPosition(indicator_x, 0)
    button.indicator:SetScale(is_left and 1 or -1, 1)
    button.indicator:SetTint(0.25, 0.58, 0.18, 1)

    button:SetOnGainFocus(function()
        button.indicator:SetTint(0.42, 0.82, 0.28, 1)
        button.indicator_glow:SetScale(0.46)
        button.indicator_glow:SetTint(0.28, 1, 0.18, 0.62)
    end)
    button:SetOnLoseFocus(function()
        button.indicator:SetTint(0.25, 0.58, 0.18, 1)
        button.indicator_glow:SetScale(0.4)
        button.indicator_glow:SetTint(0.18, 0.82, 0.12, 0.38)
    end)

    local metadata = {
        hover_options = {
            offset_x = is_left and 180 or -180,
            offset_y = 0,
        },
    }
    button._mosswork_metadata = metadata
    buttons[button] = metadata
    button:MoveToBack()
    pinbar.mosswork_settings_button = button
    M.Refresh()
    return button
end

Registry.AddListener(M.Refresh, "mosswork.ui")

return M
