-- The translations (Locales/): each has every string, and fits where the English one does.

local LANGUAGES = { "deDE", "esES", "frFR", "koKR", "ruRU" }
-- "Modules" in each, and in Mexico's Spanish, which is the same file as Spain's.
local MODULES =
    { deDE = "Module", esES = "Módulos", esMX = "Módulos", frFR = "Modules", koKR = "모듈", ruRU = "Модули" }
local ENGLISH = { "Locales/enUS.lua" }
for _, module in ipairs({
    "AbilityLearned",
    "AimMark",
    "Ammo",
    "Aspects",
    "AutocastCheck",
    "BeastMap",
    "Broker",
    "CareButton",
    "FeedEmotes",
    "Feeding",
    "PetJournal",
}) do
    ENGLISH[#ENGLISH + 1] = "Modules/" .. module .. "/Locale.lua"
end

---The strings the locale files set, by key.
---@param paths string[]
---@return table<string, string>
local function read(paths)
    local strings = {}
    local L = setmetatable({}, {
        __newindex = function(_, key, value)
            assert.is_nil(strings[key], key .. " is there twice")
            strings[key] = value
        end,
    })
    local AceLocale = {
        NewLocale = function()
            return L
        end,
    }
    for _, path in ipairs(paths) do
        local chunk = assert(loadfile(path))
        setfenv(chunk, {
            LibStub = function()
                return AceLocale
            end,
        })
        chunk("Tester")
    end
    return strings
end

---What has to be the same in a translation: %s and its like in their order, and the names that are typed as they are.
---@param text string
---@return string[]
local function marks(text)
    local found, names = {}, {}
    for mark in text:gmatch("%%[%+%d%.]*[%a%%]") do
        found[#found + 1] = mark
    end
    for name in text:gmatch("/?[Hh]untsworn%w*") do
        if name ~= "Huntsworn" and not names[name] then
            names[#names + 1], names[name] = name, true
        end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        found[#found + 1] = name
    end
    return found
end

describe("a translation", function()
    local english = read(ENGLISH)

    for _, locale in ipairs(LANGUAGES) do
        it("in " .. locale .. " has every string and no others, with the same placeholders and names", function()
            local strings = read({ "Locales/" .. locale .. ".lua" })
            local lacks, gone = {}, {}
            for key in pairs(english) do
                if not strings[key] then lacks[#lacks + 1] = key end
            end
            for key, text in pairs(strings) do
                if english[key] then
                    assert.are.same(marks(english[key]), marks(text), key)
                else
                    gone[#gone + 1] = key
                end
            end
            assert.are.same({}, lacks)
            assert.are.same({}, gone)
        end)
    end

    it("has the plural forms its language needs", function()
        local FORMS = { deDE = 2, esES = 2, frFR = 2, koKR = 0, ruRU = 3 }
        for locale, forms in pairs(FORMS) do
            for key, text in pairs(read({ "Locales/" .. locale .. ".lua" })) do
                local plural = text:match("|4([^;]*);")
                assert.are.equal(forms > 0 and english[key]:find("|4", 1, true) ~= nil, plural ~= nil, locale .. key)
                if plural then assert.are.equal(forms, select(2, plural:gsub(":", "")) + 1, locale .. key) end
            end
        end
    end)

    for locale, modules in pairs(MODULES) do
        it("is what Huntsworn speaks on a client in " .. locale .. ", in every tab", function()
            for _, era in ipairs({ false, true }) do
                local client = NewClient({ locale = locale, era = era }):login()
                assert.are.equal(modules, client.Addon.L.MODULES)
                for tab in pairs({ pets = 1, abilities = 1, beasts = 1, families = 1, stable = 1 }) do
                    client.Addon:OpenWindow(tab)
                end
                assert.are.same({}, client.errors)
            end
        end)
    end

    it("falls back to English in any other language", function()
        for _, locale in ipairs({ "enUS", "itIT", "ptBR", "zhCN", "zhTW" }) do
            local client = NewClient({ locale = locale }):login()
            assert.are.equal("Modules", client.Addon.L.MODULES)
            assert.are.equal("Beast Map", client.Addon.L.BEASTMAP_TITLE)
            assert.are.same({}, client.errors)
        end
    end)
end)
