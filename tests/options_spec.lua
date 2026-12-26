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
        assert.truthy(text:find("License: MIT", 1, true))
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
