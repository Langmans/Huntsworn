-- The options table and the pages in the settings window.

local function modules(Addon)
    local alpha = Addon:NewModule("Alpha")
    alpha.title = "Alpha Title"
    alpha.description = "Does alpha things."
    function alpha:GetOptions()
        return { args = { size = { type = "range", name = "Size", min = 1, max = 5, step = 1 } } }
    end
    local beta = Addon:NewModule("Beta")
    beta.enabledByDefault = false
    function beta:GetOptions()
        return { name = "Beta Page", args = {} }
    end
    Addon:NewModule("Gamma")
end

describe("the options", function()
    local client, options

    before_each(function()
        client = NewClient({ modules = modules }):login()
        options = client.Addon:GetOptionsTable()
    end)

    it("pass AceConfig's validation", function()
        -- Raises on any malformed entry.
        LibStub("AceConfigRegistry-3.0"):ValidateOptionsTable(options, "Huntsworn")
        assert.are.same({}, client.errors)
    end)

    describe("module switches", function()
        it("carry the module's title, or its name", function()
            local switches = options.args.modules.args
            assert.are.equal("Alpha Title", switches.Alpha.name)
            assert.are.equal("Does alpha things.", switches.Alpha.desc)
            assert.are.equal("Gamma", switches.Gamma.name)
            assert.is_table(switches.intro, "explains the switches")
        end)

        it("show and change the module's state", function()
            local switches = options.args.modules.args
            assert.is_false(switches.Beta.get())
            switches.Beta.set({}, true)
            assert.is_true(client.Addon:GetModule("Beta"):IsEnabled())
            assert.is_true(client.Addon:GetOptionsTable().args.modules.args.Beta.get())
        end)
    end)

    it("let the hunter choose which route addon shows the way", function()
        local GoThere = LibStub("LibGoThere-1.0")
        local function Yes()
            return true
        end
        GoThere:RegisterProvider({ id = "best", order = 1, Usable = Yes, Navigate = Yes })
        GoThere:RegisterProvider({ id = "other", order = 2, Usable = Yes, Navigate = Yes })
        local route = options.args.modules.args.route
        assert.are.equal("auto", route.get())
        assert.are.equal("best", GoThere:Navigate("Huntsworn", 1411, 0.5, 0.5))
        route.set({}, "other")
        assert.are.equal("other", client.Addon.db.profile.route)
        assert.are.equal("other", GoThere:Navigate("Huntsworn", 1411, 0.5, 0.5))
    end)

    it("give a module with options its own page, greyed out while it is off", function()
        local args = options.args
        assert.are.equal("group", args.Alpha.type)
        assert.are.equal("Alpha Title", args.Alpha.name, "named after the module")
        assert.are.equal("Beta Page", args.Beta.name, "a name of its own wins")
        assert.is_nil(args.Gamma, "no options, no page")
        assert.is_false(args.Alpha.disabled())
        assert.is_true(args.Beta.disabled())
    end)

    describe("Reset button", function()
        it("is on the page of every module with settings, and on no other", function()
            for name, module in pairs(client.Addon.modules) do
                local page = options.args[name]
                if page then
                    local settings = module.defaults and module.defaults.profile
                    assert.are.equal(settings ~= nil, page.args.reset ~= nil, name)
                end
            end
            assert.is_table(options.args.CareButton.args.reset)
            assert.is_nil(options.args.Alpha.args.reset, "no settings, nothing to reset")
        end)

        it("asks first, naming the module", function()
            local reset = options.args.CareButton.args.reset
            assert.is_true(reset.confirm)
            assert.is_truthy(reset.confirmText:find("Care Button", 1, true))
        end)

        it("puts the module's settings back and starts it on them, and touches no other module", function()
            local care, ammo = client.Addon:GetModule("CareButton"), client.Addon:GetModule("Ammo")
            care:Settings().low, care:Settings().position = 70, { "CENTER", "CENTER", 5, 5 }
            ammo:Settings().low = 900
            local seen
            local OnEnable = care.OnEnable
            function care:OnEnable()
                seen = self:Settings().low
                OnEnable(self)
            end
            options.args.CareButton.args.reset.func()
            assert.are.equal(40, care:Settings().low)
            assert.is_nil(care:Settings().position)
            assert.are.equal(40, seen, "started again on the defaults")
            assert.is_true(care:IsEnabled())
            assert.are.equal(900, ammo:Settings().low)
            assert.are.same({}, client.errors)
        end)

        it("clears the filter and sort of the lists in the window at once", function()
            local Addon = client.Addon
            local lists = {
                { module = "BeastMap", id = "beasts", filter = "[Speed] > 1" },
                { module = "BeastMap", id = "abilities", filter = "[Next lvl] > 1" },
                { module = "BeastMap", id = "families", filter = "[Rares] > 1" },
                { module = "PetJournal", id = "pets", filter = "[Lvl] > 1" },
            }
            for _, list in ipairs(lists) do
                Addon:OpenWindow(list.id)
                local view = Addon.window.panels[list.id].view or Addon:GetModule(list.module).view
                local none = view:GetFilterText()
                view:SetSort({ { key = "name", descending = true } })
                assert.is_true(view:SetFilterText(list.filter))
                assert.are_not.equal(none, view:GetFilterText())
                options.args[list.module].args.reset.func()
                assert.are.equal(none, view:GetFilterText(), list.id)
                assert.are.same({}, view:GetSort(), list.id)
            end
            assert.are.same({}, Addon:GetModule("BeastMap"):Settings().beasts.grid.sort)
            assert.are.same({}, client.errors)
        end)

        it("draws an open Families tab again", function()
            client.Addon:OpenWindow("families")
            local drawn = {}
            local RefreshWindow = client.Addon.RefreshWindow
            function client.Addon:RefreshWindow(id)
                drawn[id] = true
                RefreshWindow(self, id)
            end
            options.args.BeastMap.args.reset.func()
            assert.is_true(drawn.families)
        end)

        it("brings the low health marker back at once", function()
            assert.is_true(_G.HuntswornLowHealthMarker:IsShown())
            options.args.CareButton.args.reset.func()
            assert.is_true(_G.HuntswornLowHealthMarker:IsShown())
        end)

        it("leaves a module that is off, off", function()
            local emotes = client.Addon:GetModule("FeedEmotes")
            emotes:Settings().petName = true
            client.Addon:ResetModule(emotes)
            assert.is_false(emotes:Settings().petName)
            assert.is_false(emotes:IsEnabled())
        end)

        it("keeps what the player wrote and what the modules gathered", function()
            local emotes = client.Addon:GetModule("FeedEmotes")
            local journal = client.Addon:GetModule("PetJournal")
            local learned = client.Addon:GetModule("AbilityLearned")
            emotes.db.char.customLines[1] = "Good hunter!"
            emotes.db.global.customLines[1] = "Good girl!"
            journal.db.char.pets.Fluffy = { name = "Fluffy" }
            learned.db.char.history[1] = { name = "Claw" }
            for _, module in ipairs({ emotes, journal, learned }) do
                options.args[module:GetName()].args.reset.func()
            end
            assert.are.equal("Good hunter!", emotes.db.char.customLines[1])
            assert.are.equal("Good girl!", emotes.db.global.customLines[1])
            assert.is_table(journal.db.char.pets.Fluffy)
            assert.are.equal("Claw", learned.db.char.history[1].name)
        end)

        it("works in combat without touching a protected button", function()
            client.inCombat = true
            for name, page in pairs(options.args) do
                if client.Addon.modules[name] and page.args.reset then page.args.reset.func() end
            end
            assert.are.same({}, client.errors)
        end)
    end)

    describe("Profiles page", function()
        local function keys(tbl)
            local list = {}
            for key in pairs(tbl) do
                list[#list + 1] = key
            end
            table.sort(list)
            return list
        end

        it("lists every entry of AceDBOptions' own page", function()
            -- No other addon is loaded here, so the shared table holds only AceDBOptions' entries.
            -- A new AceDBOptions version with more entries fails this until PROFILE_OPTIONS has them.
            local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(client.Addon.db)
            assert.are.same(keys(shared.args), keys(options.args.profiles.args))
        end)

        it("leaves out what other addons write into AceDBOptions' shared table", function()
            -- As RestedXP Guides does with its guide buttons.
            local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(client.Addon.db)
            shared.args.resetGuideProgress = { type = "execute", name = "Reset Guide Progress", func = function() end }
            local profiles = client.Addon:GetOptionsTable().args.profiles
            assert.is_nil(profiles.args.resetGuideProgress)
            assert.is_table(profiles.args.reset)
            shared.args.resetGuideProgress = nil
        end)

        it("still changes HuntswornDB's profile", function()
            local profiles = options.args.profiles
            -- AceConfig calls a string `set` on the handler with AceConfig's info for the option.
            profiles.handler:SetProfile({ arg = nil }, "Tank")
            assert.are.equal("Tank", client.Addon.db:GetCurrentProfile())
        end)
    end)
end)

describe("the settings window", function()
    it("gets Huntsworn, a page per module with options, Profiles and About", function()
        local client = NewClient({ modules = modules }):login()
        local names = {}
        for _, category in pairs(client.categories) do
            local parent = category.parent and category.parent.name or "-"
            names[#names + 1] = parent .. " > " .. category.name
        end
        table.sort(names)
        assert.are.same({
            "- > Huntsworn",
            "Huntsworn > Ability Learned",
            "Huntsworn > About",
            "Huntsworn > Alpha Title",
            "Huntsworn > Ammo",
            "Huntsworn > Aspect Check",
            "Huntsworn > Autocast Check",
            "Huntsworn > Beast Map",
            "Huntsworn > Beta Page",
            "Huntsworn > Care Button",
            "Huntsworn > Data Broker",
            "Huntsworn > Feed Emotes",
            "Huntsworn > Feeding",
            "Huntsworn > Pet Journal",
            "Huntsworn > Profiles",
        }, names)
    end)

    it("uses the page name as category ID on a client without C_SettingsUtil", function()
        local client = NewClient({ modules = modules, noSettingsPanel = true }):login()
        assert.are.equal("Huntsworn", client.Addon.optionsCategoryID)
    end)

    it("draws every page when shown", function()
        local client = NewClient({ modules = modules }):login()
        local shown = 0
        for _, category in pairs(client.categories) do
            local onShow = category.frame.scripts.OnShow
            assert.is_function(onShow, category.name .. " has an OnShow")
            onShow(category.frame)
            shown = shown + 1
        end
        assert.are.equal(15, shown)
        assert.are.same({}, client.errors)
    end)

    it("can also be drawn by AceConfigDialog in a window of its own", function()
        local client = NewClient({ modules = modules }):login()
        local dialog = LibStub("AceConfigDialog-3.0")
        for _, path in ipairs({ "modules", "Alpha", "Beta", "AutocastCheck", "CareButton", "profiles", "about" }) do
            dialog:Open("Huntsworn", path)
        end
        dialog:Close("Huntsworn")
        assert.are.same({}, client.errors)
    end)
end)

describe("the About page", function()
    ---The page's lines as AceConfig shows them: each field's name, an input's value after it.
    ---@return string
    local function about()
        local client = NewClient():login()
        local page = client.Addon:GetOptionsTable().args.about
        assert.are.equal("group", page.type)
        local lines = {}
        for _, field in pairs(page.args) do
            lines[#lines + 1] = field.name .. (field.get and field.get() or "")
        end
        return table.concat(lines, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    end

    it("reads the title, notes, author and license from the .toc", function()
        local text = about()
        assert.truthy(text:find("Huntsworn", 1, true))
        assert.truthy(text:find("For hunters: care and food for your pet", 1, true))
        assert.truthy(text:find("Author: Langmans", 1, true))
        assert.truthy(text:find("License: GNU GPL 3.0 or later", 1, true))
    end)

    it("gives the website to copy", function()
        assert.truthy(about():find("github.com/Langmans/Huntsworn", 1, true))
    end)

    it("is there in every language LibAboutPanel had `true` strings in", function()
        for _, locale in ipairs({ "deDE", "esES", "frFR", "itIT" }) do
            local client = NewClient({ locale = locale }):login()
            assert.are.equal("group", client.Addon:GetOptionsTable().args.about.type, locale)
            assert.are.same({}, client.errors, locale)
        end
    end)
end)
