local Screen = require("widgets/screen")
local Image = require("widgets/image")
local ScrollableList = require("widgets/scrollablelist")
local TEMPLATES = require("widgets/redux/templates")
local Callback = require("mosswork/callback")
local Language = require("mosswork/language")
local Log = require("mosswork/log").Create("settings_screen")
local Schema = require("mosswork/schema")
local Strings = require("mosswork/strings")
local Values = require("mosswork/values")

local MAX_OPTIONS = 256
local MAX_VISIBLE_FIELD_ROWS = 5
local FIELD_HEIGHT = 50
local FIELD_PADDING = 10
local DIALOG_VERTICAL_PADDING = 150

local MossworkSettingsScreen = Class(Screen, function(self, entry)
    Screen._ctor(self, "MossworkSettingsScreen:" .. entry.id)

    self.entry = entry
    self.settings = entry.settings
    self.fields = self.settings.fields
    self.updating = false

    local current = self:CallCallback("get_values", {})
    local defaults = self:CallCallback("get_defaults", {})
    self.original_values = self:Normalize(current)
    self.values = Values.CopyTable(self.original_values)
    self.default_values = self:Normalize(defaults)

    self.black = self:AddChild(Image("images/global.xml", "square.tex"))
    self.black:SetVRegPoint(ANCHOR_MIDDLE)
    self.black:SetHRegPoint(ANCHOR_MIDDLE)
    self.black:SetVAnchor(ANCHOR_MIDDLE)
    self.black:SetHAnchor(ANCHOR_MIDDLE)
    self.black:SetScaleMode(SCALEMODE_FILLSCREEN)
    self.black:SetTint(0, 0, 0, 0.75)

    self.root = self:AddChild(TEMPLATES.ScreenRoot())

    local language = self:GetDisplayLanguage()
    local buttons = {
        {
            text = Strings.Get("common.apply", language),
            cb = function()
                self:Apply()
            end,
        },
        {
            text = Strings.Get("common.reset", language),
            cb = function()
                self:ResetToDefaults()
            end,
        },
        {
            text = Strings.Get("common.cancel", language),
            cb = function()
                self:Close()
            end,
        },
    }

    local visible_rows = math.min(#self.fields, MAX_VISIBLE_FIELD_ROWS)
    local list_height = visible_rows * (FIELD_HEIGHT + FIELD_PADDING)
    local height = math.max(
        300,
        list_height + DIALOG_VERTICAL_PADDING
    )
    self.dialog = self.root:AddChild(
        TEMPLATES.CurlyWindow(
            760,
            height,
            self:GetTitle(),
            buttons,
            220
        )
    )

    self.field_widgets = {}
    local rows = {}
    for index, field in ipairs(self.fields) do
        local field_definition = field
        local option = TEMPLATES.LabelSpinner(
            self:ResolveText(field_definition.label),
            self:BuildOptions(field_definition),
            self.settings.label_width or 280,
            self.settings.spinner_width or 210,
            FIELD_HEIGHT,
            20,
            CHATFONT,
            27,
            0,
            function(value)
                self:SetValue(field_definition.key, value)
            end
        )
        rows[index] = option
        self.field_widgets[index] = {
            definition = field_definition,
            widget = option,
        }
    end
    self.scroll_list = self.dialog:AddChild(ScrollableList(
        rows,
        680,
        list_height,
        FIELD_HEIGHT,
        FIELD_PADDING,
        nil,
        nil,
        340,
        nil,
        nil,
        nil,
        nil,
        nil,
        "GOLD"
    ))
    self.scroll_list:SetPosition(0, 20)

    self:RefreshLocalizedText()
    self:ConfigureFocus()
end)

function MossworkSettingsScreen:CallCallback(name, fallback, ...)
    local callback = self.settings ~= nil and self.settings[name] or nil
    if type(callback) ~= "function" then
        return Values.CopyTable(fallback)
    end

    local completed, result, issue = Callback.Run(
        "mod '" .. tostring(self.entry.id) .. "' settings." .. name,
        callback,
        nil,
        ...
    )
    if not completed or issue ~= nil then
        Log:Error(
            "mod '%s' settings.%s failed (%s): %s",
            tostring(self.entry.id),
            name,
            issue or "unknown",
            result
        )
        return Values.CopyTable(fallback)
    end
    return result
end

function MossworkSettingsScreen:Normalize(values, changed_key)
    values = Values.CopyTable(values or {})
    if type(self.settings.normalize) == "function" then
        values = self:CallCallback(
            "normalize",
            values,
            values,
            changed_key
        )
    end
    if type(values) ~= "table" then
        Log:Error(
            "mod '%s' settings normalizer returned %s",
            tostring(self.entry.id),
            type(values)
        )
        values = {}
    end
    return Values.CopyTable(values)
end

function MossworkSettingsScreen:GetDisplayLanguage()
    return Language.GetResolvedLanguage()
end

function MossworkSettingsScreen:ResolveText(value)
    return Language.ResolveText(
        value,
        self:GetDisplayLanguage(),
        Values.CopyTable(self.values),
        "mod '" .. tostring(self.entry.id) .. "' settings text"
    )
end

function MossworkSettingsScreen:GetTitle()
    return self:ResolveText(
        self.settings.title or self.entry.name
    )
end

function MossworkSettingsScreen:BuildOptions(field)
    local source = field.options
    if type(source) == "function" then
        local completed, result, issue = Callback.Run(
            "mod '" .. tostring(self.entry.id)
                .. "' field '" .. tostring(field.key) .. "' options",
            source,
            nil,
            Values.CopyTable(self.values),
            self:GetDisplayLanguage()
        )
        if not completed or issue ~= nil then
            Log:Error(
                "mod '%s' field '%s' options callback failed (%s): %s",
                tostring(self.entry.id),
                tostring(field.key),
                issue or "unknown",
                result
            )
            source = {}
        else
            local valid, validated = pcall(function()
                return Schema.CopyResolvedOptions(
                    result,
                    string.format(
                        "mod '%s' field '%s'",
                        tostring(self.entry.id),
                        tostring(field.key)
                    )
                )
            end)
            if valid then
                source = validated
            else
                Log:Error("%s", validated)
                source = {}
            end
        end
    end

    local options = {}
    for _, option in ipairs(source or {}) do
        if type(option) == "table"
            and Schema.IsOptionData(option.data) then
            options[#options + 1] = {
                text = self:ResolveText(option.text),
                data = option.data,
            }
            if #options >= MAX_OPTIONS then
                break
            end
        end
    end
    if #options == 0 then
        local current = self.values[field.key]
        local fallback_data = Schema.IsOptionData(current) and current or false
        options[1] = {
            text = Schema.IsOptionData(current)
                    and self:ResolveText(current)
                or "-",
            data = fallback_data,
        }
    end
    return options
end

function MossworkSettingsScreen:RefreshLocalizedText()
    local language = self:GetDisplayLanguage()
    self.dialog.title:SetString(self:GetTitle())
    self.dialog.actions.items[1]:SetText(
        Strings.Get("common.apply", language)
    )
    self.dialog.actions.items[2]:SetText(
        Strings.Get("common.reset", language)
    )
    self.dialog.actions.items[3]:SetText(
        Strings.Get("common.cancel", language)
    )

    self.updating = true
    for _, item in ipairs(self.field_widgets) do
        local field = item.definition
        local widget = item.widget
        widget.label:SetString(self:ResolveText(field.label))
        widget.label:SetHoverText(self:ResolveText(field.hover))
        widget.spinner:SetOptions(self:BuildOptions(field))
        widget.spinner:SetSelected(self.values[field.key])
    end
    self.updating = false
end

function MossworkSettingsScreen:ConfigureFocus()
    self.scroll_list:SetFocusChangeDir(
        MOVE_DOWN,
        self.dialog.actions
    )
    self.dialog.actions:SetFocusChangeDir(
        MOVE_UP,
        self.scroll_list
    )
    self.default_focus = #self.field_widgets > 0
            and self.scroll_list
        or self.dialog.actions
end

function MossworkSettingsScreen:SetValue(key, value)
    if self.updating then
        return
    end

    local next_values = Values.CopyTable(self.values)
    next_values[key] = value
    self.values = self:Normalize(next_values, key)
    if type(self.settings.preview) == "function" then
        self:CallCallback(
            "preview",
            nil,
            Values.CopyTable(self.values),
            key
        )
    end
    self:RefreshLocalizedText()
end

function MossworkSettingsScreen:ResetToDefaults()
    self.values = Values.CopyTable(self.default_values)
    if type(self.settings.preview) == "function" then
        self:CallCallback(
            "preview",
            nil,
            Values.CopyTable(self.values),
            "__reset"
        )
    end
    self:RefreshLocalizedText()
end

function MossworkSettingsScreen:Apply()
    local values = self:Normalize(self.values)
    if type(self.settings.apply) == "function" then
        local result = self:CallCallback(
            "apply",
            false,
            Values.CopyTable(values)
        )
        if result == false then
            return
        end
    end
    self:Disable()
    TheFrontEnd:PopScreen()
end

function MossworkSettingsScreen:Close()
    if type(self.settings.cancel) == "function" then
        self:CallCallback(
            "cancel",
            nil,
            Values.CopyTable(self.original_values),
            Values.CopyTable(self.values)
        )
    end
    self:Disable()
    TheFrontEnd:PopScreen()
end

function MossworkSettingsScreen:OnControl(control, down)
    if MossworkSettingsScreen._base.OnControl(self, control, down) then
        return true
    end

    if control == CONTROL_CANCEL and not down then
        self:Close()
        return true
    end
    return false
end

return MossworkSettingsScreen
