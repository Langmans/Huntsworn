-- The macros a module makes: once per character, per character or account-wide, never in combat.
-- AutocastCheck's three (HuntswornKite, HuntswornGrowl, HuntswornAutocast) serve as the example; CareButton, with a macro of its own, is switched off
-- here so the counts and the order are AutocastCheck's alone.

local NAMES = { "HuntswornKite", "HuntswornGrowl", "HuntswornAutocast" }

---A client with only AutocastCheck making macros; `modules` adds module switches.
local function NewClient(opts, modules)
    opts = opts or {}
    local switches = { CareButton = false }
    for name, on in pairs(modules or {}) do
        switches[name] = on
    end
    opts.saved = opts.saved or { profiles = { Default = { modules = switches } } }
    return _G.NewClient(opts)
end

describe("module macros", function()
    it("are made for the character at the first login, with the spells' names", function()
        local client = NewClient():login()
        assert.are.equal(3, #client.charMacros)
        assert.are.same({
            name = "HuntswornKite",
            icon = 134400,
            body = "#showtooltip Distracting Shot\n/huntsworn autocast cower\n/petautocaston Cower\n"
                .. "/petautocastoff Growl\n/use Distracting Shot",
        }, client:macro("HuntswornKite"))
        assert.are.same({
            name = "HuntswornGrowl",
            icon = 132270,
            body = "/huntsworn autocast growl\n/petautocaston Growl\n/petautocastoff Cower",
        }, client:macro("HuntswornGrowl"))
        assert.are.same({
            name = "HuntswornAutocast",
            icon = 132162, -- Ability_Hunter_BeastTraining
            body = "/petautocaston Growl\n/petautocastoff Cower",
        }, client:macro("HuntswornAutocast"))
        assert.is_true(
            client:printedContains(
                "Made the macros HuntswornKite, HuntswornGrowl, HuntswornAutocast for this character"
            )
        )
        assert.is_true(client.Addon.db.char.macrosMade.AutocastCheck)
    end)

    it("use the client's spell names, or English ones and a question mark without them", function()
        local german = NewClient({ locale = "deDE" }):login()
        assert.truthy(german:macro("HuntswornKite").body:find("/use Ablenkender Schuss", 1, true))
        assert.truthy(
            german:macro("HuntswornGrowl").body:find("/petautocaston Knurren\n/petautocastoff Ducken", 1, true)
        )
        local bare = NewClient({ noSpellAPI = true }):login()
        assert.truthy(bare:macro("HuntswornKite").body:find("/use Distracting Shot", 1, true))
        assert.are.equal(134400, bare:macro("HuntswornGrowl").icon)
    end)

    it("are made once: deleted afterwards, they stay gone", function()
        local client = NewClient():login()
        client:logout()
        local again = NewClient({ saved = Saved() }):login()
        assert.are.equal(0, #again.charMacros)
    end)

    it("leave a macro of the same name alone", function()
        local client = NewClient()
        client.charMacros[1] = { name = "HuntswornGrowl", icon = 1, body = "mine" }
        client:login()
        assert.are.equal("mine", client:macro("HuntswornGrowl").body)
        assert.are.equal(3, #client.charMacros)
    end)

    it("go among the account's when the character's are full, or say there is no room", function()
        local client = NewClient({ noMacroConsts = true })
        for i = 1, 18 do
            client.charMacros[i] = { name = "c" .. i }
        end
        for i = 1, 119 do
            client.macros[i] = { name = "a" .. i }
        end
        client:login()
        assert.is_table(client.macros[120])
        assert.are.equal("HuntswornKite", client.macros[120].name)
        assert.is_true(client:printedContains("Made the macros HuntswornKite for all characters"))
        assert.is_true(client:printedContains("No room for HuntswornGrowl, HuntswornAutocast"))
    end)

    it("go among those for all characters when the player likes that better", function()
        local client = NewClient({}, { AutocastCheck = false }):login()
        local general = client.Addon:GetOptionsTable().args.modules.args.macros
        assert.is_false(general.get())
        general.set(nil, true)
        assert.is_true(general.get())
        client.Addon:SetModuleOn("AutocastCheck", true)
        assert.are.equal(0, #client.charMacros)
        assert.are.equal(3, #client.macros)
        assert.is_true(
            client:printedContains("Made the macros HuntswornKite, HuntswornGrowl, HuntswornAutocast for all")
        )
    end)

    it("wait for the end of combat", function()
        local client = NewClient()
        client.inCombat = true
        client:login()
        assert.are.equal(0, #client.charMacros)
        client.inCombat = false
        client:fire("PLAYER_REGEN_ENABLED")
        assert.are.equal(3, #client.charMacros)
    end)

    it("are made at once for a module switched on after login", function()
        local client = NewClient({}, { AutocastCheck = false }):login()
        assert.are.equal(0, #client.charMacros)
        client.Addon:SetModuleOn("AutocastCheck", true)
        assert.are.equal(3, #client.charMacros)
    end)

    it("each have a button on the module's page that puts them on the mouse, made again when gone", function()
        local client = NewClient():login()
        local box = client.Addon:GetOptionsTable().args.AutocastCheck.args.macros
        assert.are.equal("For the action bar", box.name)
        assert.is_true(box.inline)
        local args = box.args
        client.charMacros = {}
        for _, name in ipairs(NAMES) do
            local button = args[name]
            assert.are.equal(name, button.name)
            assert.truthy(button.desc:find("Huntsworn: ", 1, true), "says what the macro does")
            client.printed = {}
            button.func()
            assert.are.equal(name, client.mouse)
            assert.is_true(client:printedContains(name .. '" is on your mouse'))
        end
        assert.are.equal(3, #client.charMacros)
        assert.is_true(args.HuntswornKite.order < args.HuntswornGrowl.order)
        args.HuntswornKite.func()
        assert.are.equal(3, #client.charMacros, "there already: only picked up")
    end)

    it("cannot be made by hand in combat", function()
        local client = NewClient():login()
        client.charMacros = {}
        local button = client.Addon:GetOptionsTable().args.AutocastCheck.args.macros.args.HuntswornKite
        assert.is_false(button.disabled())
        client.inCombat = true
        assert.is_true(button.disabled())
        button.func()
        assert.are.equal(0, #client.charMacros)
        assert.is_nil(client.mouse)
        assert.is_true(client:printedContains("That can't be done right now"))
    end)

    it("have no working button while the module is off", function()
        local client = NewClient({}, { AutocastCheck = false }):login()
        local button = client.Addon:GetOptionsTable().args.AutocastCheck.args.macros.args.HuntswornKite
        assert.is_true(button.disabled())
        client.Addon:SetModuleOn("AutocastCheck", true)
        assert.is_false(button.disabled())
    end)

    it("stay as they are when the lines no longer fit beside the player's own", function()
        local client = NewClient({}, { AutocastCheck = false, CareButton = true }):login()
        local body = client:macroBody("HuntswornCare") .. "\n/say "
        body = body .. ("x"):rep(255 - #body)
        client:macro("HuntswornCare").body = body
        client.unknownSpells[982] = true
        client:fire("SPELLS_CHANGED")
        assert.are_not.equal(body, client:macroBody("HuntswornCare"), "shorter: it fits")
        client:macro("HuntswornCare").body = client:macroBody("HuntswornCare") .. ("x"):rep(20)
        body = client:macroBody("HuntswornCare")
        client.unknownSpells[982] = nil
        client:fire("SPELLS_CHANGED")
        assert.are.equal(body, client:macroBody("HuntswornCare"))
    end)

    it("say what they do in the tooltip of the action button they are on", function()
        local client = NewClient({}, { CareButton = true }):login()
        local lines = client:hoverAction(1, "HuntswornKite")
        assert.are.equal(1, #lines)
        assert.are.equal(
            "Huntsworn: puts Cower on and Growl off, then casts Distracting Shot. Holds until you enter or "
                .. "leave a dungeon group.",
            lines[1].text
        )
        assert.is_true(lines[1].wrap)
        assert.truthy(client:hoverAction(2, "HuntswornGrowl")[1].text:find("puts Growl on and Cower off", 1, true))
        assert.truthy(client:hoverAction(3, "HuntswornAutocast")[1].text:find("sets Growl and Cower as fits", 1, true))
        assert.truthy(client:hoverAction(4, "HuntswornCare")[1].text:find("Mend Pet while your pet lives", 1, true))
    end)

    it("leave other actions' tooltips alone, and those of a module switched off", function()
        local client = NewClient():login()
        client.charMacros[#client.charMacros + 1] = { name = "Mine", icon = 1, body = "/dance" }
        assert.are.same({}, client:hoverAction(1, "Mine"))
        client.actions[2] = { "spell", 136 }
        assert.are.same({}, client:hoverAction(2))
        assert.are.same({}, client:hoverAction(3))
        client.Addon:SetModuleOn("AutocastCheck", false)
        assert.are.same({}, client:hoverAction(4, "HuntswornKite"))
    end)

    it("are not made on another class", function()
        local client = NewClient({ class = "WARRIOR" }):login()
        assert.are.equal(0, #client.charMacros)
        for _, name in ipairs(NAMES) do
            assert.is_nil(client:macro(name))
        end
    end)
end)
