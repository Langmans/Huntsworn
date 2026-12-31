-- Aspect Check: a toast when combat starts in Aspect of the Cheetah or the Pack (a hit dazes) or
-- without an aspect, gone once an aspect to fight in is cast. WoW: Forever hides the buffs in
-- combat; the hunter's casts tell the aspect then.

local HAWK, MONKEY, CHEETAH, PACK = 13165, 13163, 5118, 13159

---A logged-in hunter with `aspect` on, and the toasts and pull messages from then on.
---@param aspect number?
---@param opts TestClientOptions?
---@return table client
---@return AddonToastInfo[] toasts
---@return string[] pulls
local function hunter(aspect, opts)
    local client = NewClient(opts):login()
    if aspect ~= HAWK and not (opts and opts.noSpellAPI) then client:playerAura(HAWK, false) end
    if aspect then client:playerAura(aspect, true) end
    local toasts, pulls = {}, {}
    client.Addon.RegisterMessage(toasts, "HUNTSWORN_TOAST", function(_, event)
        if event.module == "Aspects" then toasts[#toasts + 1] = event.toast end
    end)
    client.Addon.RegisterMessage(pulls, "HUNTSWORN_ASPECT_AT_PULL", function(_, event)
        pulls[#pulls + 1] = event.state
    end)
    return client, toasts, pulls
end

---A mob after the hunter, `yards` away, as the first nameplate.
---@param client table
---@param yards number
---@return table mob
local function chased(client, yards)
    client.mobs.nameplate1 = { yards = yards, threat = 3 }
    return client.mobs.nameplate1
end

describe("Aspect Check", function()
    it("toasts in a running aspect with a mob close by", function()
        for aspect, name in pairs({ [CHEETAH] = "Aspect of the Cheetah", [PACK] = "Aspect of the Pack" }) do
            local client, toasts, pulls = hunter(aspect)
            chased(client, 5)
            client:enterCombat()
            assert.are.equal(1, #toasts)
            assert.are.equal(name .. " is on", toasts[1].title)
            assert.are.equal(
                aspect == PACK and "Every hit on you or your party dazes." or "Every hit you take dazes you.",
                toasts[1].text
            )
            assert.are.equal("Switch to Aspect of the Hawk.", toasts[1].hint)
            assert.are.same({ "daze" }, pulls)
        end
    end)

    it("knows the aspect when the buffs are hidden as combat starts", function()
        local client, toasts = hunter(CHEETAH)
        client.aurasSecret = true
        chased(client, 5)
        client:enterCombat()
        assert.are.equal("Aspects:daze", toasts[1].key)
    end)

    it("takes the toast away once another aspect is cast, or the fight ends", function()
        local client = hunter(CHEETAH)
        client.aurasSecret = true
        chased(client, 5)
        client:enterCombat():castSucceeded(136):animate(0.1)
        assert.is_true(client:toast().shown, "Mend Pet is no aspect")
        client:castSucceeded(HAWK):animate(1)
        assert.is_false(client:toast().shown)
        client = hunter(CHEETAH)
        chased(client, 5)
        client:enterCombat():leaveCombat():animate(1)
        assert.is_false(client:toast().shown)
    end)

    it("toasts when combat starts without an aspect, at most every 5 minutes", function()
        local client, toasts, pulls = hunter()
        client:enterCombat()
        assert.are.equal("No aspect on", toasts[1].title)
        assert.are.equal("Switch to Aspect of the Hawk.", toasts[1].hint)
        client:leaveCombat():animate(1):enterCombat()
        assert.are.equal(1, #toasts)
        assert.are.same({ "missing", "missing" }, pulls)
        client:leaveCombat():animate(1):advance(300):enterCombat()
        assert.are.equal(2, #toasts)
    end)

    it("points to the monkey before the hawk is learned, and misses nothing before either", function()
        local client, toasts = hunter()
        for _, rank in ipairs({ HAWK, 14318, 14319, 14320, 14321, 14322, 25296, 27044 }) do
            client.unknownSpells[rank] = true
        end
        local withoutHawk = client.unknownSpells
        client:enterCombat()
        assert.are.equal("Switch to Aspect of the Monkey.", toasts[1].hint)
        client, toasts = hunter()
        client.unknownSpells = withoutHawk
        client.unknownSpells[MONKEY] = true
        client:enterCombat()
        assert.are.same({}, toasts)
        chased(client, 5)
        client:leaveCombat():playerAura(CHEETAH, true):enterCombat()
        assert.is_nil(toasts[1].hint)
    end)

    it("is quiet in an aspect to fight in, and while it never could read the buffs", function()
        local client, toasts = hunter(HAWK)
        client:enterCombat()
        assert.are.same({}, toasts)
        client = NewClient()
        client.aurasSecret = true
        client:login():enterCombat()
        assert.is_falsy(client:toast() and client:toast().shown and client:toastTitle() == "No aspect on")
    end)

    it("leaves another hunter's Aspect of the Pack alone", function()
        local client, toasts = hunter(HAWK)
        client:playerAura(PACK, true, "party1"):enterCombat()
        assert.are.same({}, toasts)
    end)

    it("has a switch per toast", function()
        for _, case in ipairs({ { "daze", CHEETAH }, { "missing" } }) do
            local client, toasts, pulls = hunter(case[2])
            client.Addon:GetModule("Aspects"):GetOptions().args[case[1]].set(nil, false)
            chased(client, 5)
            client:enterCombat()
            assert.are.same({}, toasts)
            assert.are.same({ case[1] }, pulls)
        end
    end)

    it("makes a macro from its page: the hawk in combat, the cheetah out of it", function()
        local client = hunter()
        assert.is_nil(client:macro("HuntswornAspect"), "not by itself")
        client.Addon:GetModule("Aspects"):GetOptions().args.macros.args.HuntswornAspect.func()
        assert.are.equal(
            "#showtooltip\n/cast [combat] !Aspect of the Hawk; !Aspect of the Cheetah",
            client:macroBody("HuntswornAspect")
        )
        assert.are.equal(
            "Huntsworn: Aspect of the Hawk in combat, Aspect of the Cheetah out of it.",
            client:hoverAction(1, "HuntswornAspect")[1].text
        )
        client = hunter(nil, { noSpellAPI = true })
        client.Addon:GetModule("Aspects"):GetOptions().args.macros.args.HuntswornAspect.func()
        assert.is_nil(client:macro("HuntswornAspect"), "no names, no macro")
        assert.is_true(client:printedContains("There is nothing for the macro"))
    end)

    it("does nothing on another class or switched off", function()
        local client, toasts = hunter(nil, { class = "MAGE" })
        client:enterCombat()
        assert.are.same({}, toasts)
        client, toasts = hunter(CHEETAH)
        client.Addon:SetModuleOn("Aspects", false)
        chased(client, 5)
        client:playerAura(CHEETAH, true):enterCombat()
        assert.are.same({}, toasts)
    end)
end)

describe("Aspect Check in the Cheetah", function()
    it("waits until a mob after the hunter is within 15 yards, and says it once", function()
        local client, toasts, pulls = hunter(CHEETAH)
        local mob = chased(client, 30)
        client:enterCombat():advance(1)
        assert.are.same({}, toasts)
        assert.are.same({ "daze" }, pulls, "other addons hear it at the pull")
        mob.yards = 16
        client:advance(1)
        assert.are.same({}, toasts)
        mob.yards = 15
        client:advance(1):advance(1)
        assert.are.equal(1, #toasts)
    end)

    it("toasts for a mob that casts or channels at any distance, also when the spell is hidden", function()
        for _, does in ipairs({ "casting", "channelling" }) do
            for _, spell in ipairs({ "Fireball", SECRET }) do
                local client, toasts = hunter(CHEETAH)
                local mob = chased(client, 30)
                client:enterCombat():advance(1)
                assert.are.same({}, toasts)
                mob[does] = spell
                client:advance(1)
                assert.are.equal(1, #toasts, does)
            end
        end
    end)

    it("takes the target too, for a hunter without nameplates", function()
        local client, toasts = hunter(CHEETAH)
        client.mobs.target = { yards = 10, threat = 3 }
        client:enterCombat()
        assert.are.equal(1, #toasts)
    end)

    it("passes over a mob that is not after the hunter", function()
        for name, change in pairs({
            ["on the pet"] = { "threat", 1 },
            ["on someone else"] = { "threat" },
            ["not fighting"] = { "idle", true },
            ["a friend"] = { "friend", true },
        }) do
            local client, toasts = hunter(CHEETAH)
            chased(client, 5)[change[1]] = change[2]
            client:enterCombat():advance(1)
            assert.are.same({}, toasts, name)
        end
    end)

    it("goes by the distance alone while the client hides whom the mob is after", function()
        local client, toasts = hunter(CHEETAH)
        local mob = chased(client, 30)
        mob.threat, mob.casting = SECRET, "Fireball"
        client:enterCombat():advance(1)
        assert.are.same({}, toasts)
        mob.yards = 5
        client:advance(1)
        assert.are.equal(1, #toasts)
    end)

    it("uses the trade distance, 11 yards, while the client has no 15 yard item", function()
        local client, toasts = hunter(CHEETAH)
        client.unloadedItems[4559] = true
        local mob = chased(client, 14)
        client:enterCombat():advance(1)
        assert.are.same({}, toasts)
        mob.yards = 11
        client:advance(1)
        assert.are.equal(1, #toasts)
    end)

    it("stops looking once another aspect is cast, the fight ends or the module goes off", function()
        for name, stop in pairs({
            cast = function(client)
                client:castSucceeded(HAWK)
            end,
            ["end"] = function(client)
                client:leaveCombat()
            end,
            off = function(client)
                client.Addon:SetModuleOn("Aspects", false)
            end,
        }) do
            local client, toasts = hunter(CHEETAH)
            local mob = chased(client, 30)
            client.aurasSecret = true
            client:enterCombat():advance(1)
            stop(client)
            mob.yards = 5
            client:advance(1)
            assert.are.same({}, toasts, name)
        end
    end)

    it("looks at the mobs only in a fight in a running aspect, 4 times a second, until the toast", function()
        ---How often the mobs are looked at in 3 seconds.
        local function looks(client)
            local exists, count = _G.UnitExists, 0
            _G.UnitExists = function(unit)
                if unit == "nameplate1" then count = count + 1 end
                return exists(unit)
            end
            for _ = 1, 30 do
                client:advance(0.1)
            end
            _G.UnitExists = exists
            return count
        end
        local client = hunter(HAWK)
        chased(client, 5)
        assert.are.equal(0, looks(client:enterCombat()), "in the hawk")
        client = hunter(CHEETAH)
        local mob = chased(client, 30)
        assert.are.equal(0, looks(client), "out of combat")
        local fighting = looks(client:enterCombat())
        assert.is_true(fighting > 0 and fighting <= 12, "in a fight: " .. fighting)
        mob.yards = 5
        client:advance(1)
        assert.are.equal(0, looks(client), "after the toast")
    end)

    it("toasts at the pull, wherever the mob is, when the page says so", function()
        local client, toasts = hunter(CHEETAH)
        local option = client.Addon:GetModule("Aspects"):GetOptions().args.dazeAtPull
        assert.is_false(option.get())
        option.set(nil, true)
        client:enterCombat()
        assert.are.equal(1, #toasts)
        assert.is_false(option.disabled())
        client.Addon:GetModule("Aspects"):Settings().daze = false
        assert.is_true(option.disabled())
    end)
end)

describe("Aspect Check in the Pack", function()
    ---A hunter in `aspect` whose tank pulls a mob, 30 yards away; the hunter is not in combat.
    ---@param aspect number
    ---@return table client
    ---@return AddonToastInfo[] toasts
    local function tankPulls(aspect)
        local client, toasts = hunter(aspect)
        client.mobs.nameplate1 = { yards = 30, on = "party1" }
        client.party.party1 = true
        client:fire("UNIT_FLAGS", "party1")
        return client, toasts
    end

    it("toasts for a mob on someone in the party, before the hunter fights", function()
        local client, toasts = tankPulls(PACK)
        assert.are.equal(1, #toasts)
        client:enterCombat():advance(1)
        assert.are.equal(1, #toasts, "once a fight")
    end)

    it("is no matter of the party in the Cheetah", function()
        local client, toasts = tankPulls(CHEETAH)
        client:enterCombat():advance(1)
        assert.are.same({}, toasts)
    end)

    it("waits for the mob when someone in the party fights without one on them", function()
        local client, toasts = hunter(PACK)
        client.party.party1 = true
        client.mobs.nameplate1 = { yards = 30, on = "someone else" }
        client:fire("UNIT_FLAGS", "party1"):advance(1)
        assert.are.same({}, toasts)
        client.mobs.nameplate1.on = "party1"
        client:advance(1)
        assert.are.equal(1, #toasts)
    end)

    it("stops looking when the one who fought leaves the party", function()
        local client, toasts = hunter(PACK)
        client.party.party1 = true
        client:fire("UNIT_FLAGS", "party1")
        client.party.party1 = nil
        client:advance(1)
        chased(client, 5)
        client:advance(1)
        assert.are.same({}, toasts)
    end)

    it("ends with the party's fight, not with the hunter's own", function()
        local client, toasts = tankPulls(PACK)
        client:enterCombat():leaveCombat():animate(0.1)
        assert.is_true(client:toast().shown)
        client.party.party1 = nil
        client:fire("UNIT_FLAGS", "party1"):animate(1)
        assert.is_false(client:toast().shown)
        client.party.party1 = true
        client:fire("UNIT_FLAGS", "party1")
        assert.are.equal(2, #toasts, "the next fight")
    end)

    it("watches again when the Pack is put back on in the same fight", function()
        local client, toasts = tankPulls(PACK)
        client:castSucceeded(HAWK):animate(1):castSucceeded(PACK):fire("UNIT_FLAGS", "party1")
        assert.are.equal(2, #toasts)
    end)

    it("passes over the flags of others", function()
        local client, toasts = hunter(PACK)
        client.mobs.nameplate1 = { yards = 5, on = "party1" }
        client:fire("UNIT_FLAGS", "nameplate1"):advance(1)
        assert.are.same({}, toasts)
    end)
end)
