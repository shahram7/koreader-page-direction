local BD = require("ui/bidi")
local IsoLanguage = require("ui/data/isolanguage")
local Language = require("ui/language")
local Notification = require("ui/widget/notification")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local logger = require("logger")
local _ = require("gettext")
local T = require("ffi/util").template

local BookPageDirection = WidgetContainer:extend{
    name = "bookpagedirection",
    is_doc_only = true,
}

local SETTING_KEY = "book_page_direction"

-- Codes not mapped by ui/data/isolanguage.lua to a code in Language.languages_rtl.
local RTL_ALIASES = {
    arb = "ar", -- Standard Arabic
    iw = "he",  -- old Hebrew code
    ji = "yi",  -- old Yiddish code
    per = "fa", -- bibliographic Persian
    pes = "fa", -- Iranian Persian
    prs = "fa", -- Dari
}

local UNKNOWN_CODES = {
    mis = true, -- uncoded language
    mul = true, -- multiple languages
    und = true, -- undetermined
    zxx = true, -- no linguistic content
}

local function detectLanguage(document)
    local ok, props = pcall(document.getProps, document)
    if not ok or type(props) ~= "table" or type(props.language) ~= "string" then
        return
    end
    for token in props.language:lower():gmatch("[%a]+") do
        if #token == 2 or #token == 3 then
            if UNKNOWN_CODES[token] then return end
            local code = #token == 3 and IsoLanguage:getBCPLanguageTag(token) or token
            code = RTL_ALIASES[code] or code
            return code, Language:isLanguageRTL(code) and true or false
        end
    end
end

local function getInverseReadingOrder(rtl)
    -- inverse_reading_order is relative to the UI layout, not an absolute direction.
    return rtl ~= BD.mirroredUILayout()
end

function BookPageDirection:apply(doc_settings, language, rtl)
    local inverse = getInverseReadingOrder(rtl)
    doc_settings:saveSetting("inverse_reading_order", inverse)
    doc_settings:saveSetting(SETTING_KEY, {
        language = language,
        rtl = rtl,
        inverse = inverse,
    })
    return inverse
end

function BookPageDirection:onPreRenderDocument()
    -- This runs after the document is loaded, so metadata is available, and
    -- before ReaderReady registers touch zones from view.inverse_reading_order.
    local doc_settings = self.ui.doc_settings
    local view = self.ui.view
    local language, rtl = detectLanguage(self.ui.document)
    logger.info("BookPageDirection: metadata language", language or "unknown", "RTL", rtl)

    local marker = doc_settings:readSetting(SETTING_KEY)
    if type(marker) == "table" and marker.inverse ~= nil and marker.rtl ~= nil then
        -- Keep the absolute direction correct if the UI language changed, unless
        -- the user has changed the per-book direction themselves in the meantime.
        if language and rtl == marker.rtl
                and doc_settings:readSetting("inverse_reading_order") == marker.inverse then
            local inverse = getInverseReadingOrder(rtl)
            if inverse ~= marker.inverse then
                doc_settings:saveSetting("inverse_reading_order", inverse)
                marker.inverse = inverse
                doc_settings:saveSetting(SETTING_KEY, marker)
                view.inverse_reading_order = inverse
            end
        end
        return
    end

    if rtl == nil then return end
    view.inverse_reading_order = self:apply(doc_settings, language, rtl)
end

function BookPageDirection:redetectFromMetadata()
    local language, rtl = detectLanguage(self.ui.document)
    if rtl == nil then
        Notification:notify(_("Book language is missing or not recognized."))
        return
    end

    local inverse = self:apply(self.ui.doc_settings, language, rtl)
    local view = self.ui.view
    if view.inverse_reading_order ~= inverse then
        view.inverse_reading_order = inverse
        view:setupTouchZones()
        if self.ui.footer then
            self.ui.footer:onToggleReadingOrder()
        end
    end
    Notification:notify(T(_("Page turning: %1 (%2)."), rtl and _("RTL") or _("LTR"), language))
end

function BookPageDirection:init()
    self.ui.menu:registerToMainMenu(self)
end

function BookPageDirection:addToMainMenu(menu_items)
    menu_items.book_page_direction = {
        sorting_hint = "navi",
        text = _("Page direction from book language"),
        text_func = function()
            local marker = self.ui.doc_settings:readSetting(SETTING_KEY)
            if type(marker) == "table" and marker.rtl ~= nil then
                return T(_("Page direction from book language: %1"),
                    marker.rtl and _("RTL") or _("LTR"))
            end
            return _("Detect page direction from book language")
        end,
        help_text = _([[Tap to reapply the direction from the book's language metadata, even if the page direction was changed manually.]]),
        callback = function(touchmenu_instance)
            self:redetectFromMetadata()
            if touchmenu_instance then touchmenu_instance:updateItems() end
        end,
    }
end

return BookPageDirection
