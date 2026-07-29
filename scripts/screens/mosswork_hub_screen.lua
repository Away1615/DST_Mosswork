local TextListPopup = require("screens/redux/textlistpopup")
local TEMPLATES = require("widgets/redux/templates")
local Language = require("mosswork/language")
local Log = require("mosswork/log").Create("settings_hub")
local Preferences = require("mosswork/preferences")
local Registry = require("mosswork/registry")
local Settings = require("mosswork/settings")
local Strings = require("mosswork/strings")

local function CreateListItem(screen, entry)
    local text = Registry.ResolveName(entry)
    return {
        text = text ~= "" and text or entry.id,
        onclick = function()
            screen:OpenModule(entry.id)
        end,
    }
end

local function CreateModuleItems(screen)
    local items = {}
    for _, entry in ipairs(Registry.List(true)) do
        if entry.id ~= "mosswork" then
            local ok, item = pcall(CreateListItem, screen, entry)
            if ok and type(item) == "table" and type(item.text) == "string" then
                items[#items + 1] = item
            else
                Log:Error(
                    "mod '%s' list item failed: %s",
                    entry.id,
                    ok and "invalid item" or item
                )
            end
        end
    end
    return items
end

local MossworkHubScreen = Class(TextListPopup, function(self)
    local language = Language.GetResolvedLanguage()
    local items = CreateModuleItems(self)

    local buttons = {
        {
            text = Strings.Get("common.close", language),
            cb = function()
                self:_Cancel()
            end,
            controller_control = CONTROL_CANCEL,
        },
    }
    TextListPopup._ctor(
        self,
        items,
        Strings.Get("hub.title", language),
        " ",
        buttons,
        220,
        true
    )

    self.dialog.body:Hide()
    self.updating_language = true
    self.language_selector = self.dialog:AddChild(
        TEMPLATES.LabelSpinner(
            Strings.Get("mosswork.language", language),
            Language.GetModeOptions(language),
            200,
            180,
            50,
            20,
            CHATFONT,
            27,
            0,
            function(value)
                self:SetLanguage(value)
            end
        )
    )
    self.language_selector:SetPosition(0, 190)
    self.language_selector.label:SetHoverText(
        Strings.Get("mosswork.language_tooltip", language)
    )
    self.language_selector.spinner:SetSelected(
        Preferences.GetLanguage()
    )
    self.updating_language = false

    self:ConfigureFocus(#items > 0)

    self.registry_listener = function()
        self:RefreshModuleItems()
    end
    Registry.AddListener(
        self.registry_listener,
        "mosswork.settings_hub"
    )
end)

function MossworkHubScreen:SetLanguage(language)
    if self.updating_language then
        return
    end

    Preferences.SetLanguage(language)
    self:RefreshLocalizedText()
end

function MossworkHubScreen:RefreshLocalizedText()
    local language = Language.GetResolvedLanguage()
    self.updating_language = true
    self.dialog.title:SetString(Strings.Get("hub.title", language))
    self.dialog.actions.items[1]:SetText(
        Strings.Get("common.close", language)
    )
    self.language_selector.label:SetString(
        Strings.Get("mosswork.language", language)
    )
    self.language_selector.label:SetHoverText(
        Strings.Get("mosswork.language_tooltip", language)
    )
    self.language_selector.spinner:SetOptions(
        Language.GetModeOptions(language)
    )
    self.language_selector.spinner:SetSelected(
        Preferences.GetLanguage()
    )
    self:RefreshModuleItems()
    self.updating_language = false
end

function MossworkHubScreen:RefreshModuleItems()
    local items = CreateModuleItems(self)
    self.scroll_list:SetItemsData(items)
    self:ConfigureFocus(#items > 0)
end

function MossworkHubScreen:ConfigureFocus(has_items)
    local language_spinner = self.language_selector.spinner
    language_spinner:SetFocusChangeDir(
        MOVE_DOWN,
        has_items and self.scroll_list or self.dialog.actions
    )
    self.scroll_list:SetFocusChangeDir(MOVE_UP, language_spinner)
    self.dialog.actions:SetFocusChangeDir(
        MOVE_UP,
        has_items and self.scroll_list or language_spinner
    )
    self.default_focus = language_spinner
end

function MossworkHubScreen:OpenModule(id)
    Settings.Open(id)
end

function MossworkHubScreen:OnDestroy()
    Registry.RemoveListener(self.registry_listener)
    self.registry_listener = nil
    MossworkHubScreen._base.OnDestroy(self)
end

return MossworkHubScreen
