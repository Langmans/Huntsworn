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

describe("Aspect Check", function()
    it("toasts when combat starts in a running aspect", function()
        for aspect, name in pairs({ [CHEETAH] = "Aspect of the Cheetah", [PACK] = "Aspect of the Pack" }) do
            local client, toasts, pulls = hunter(aspect)
            client:enterCombat()
            assert.are.equal(1, #toasts)
            assert.are.equal(name .. " is on", toasts[1].title)
            assert.are.equal("Every hit you take dazes you.", toasts[1].text)
            assert.are.equal("Switch to Aspect of the Hawk.", toasts[1].hint)
            assert.are.same({ "daze" }, pulls)
        end
    end)

    it("knows the aspect when the buffs are hidden as combat starts", function()
        local client, toasts = hunter(CHEETAH)
        client.aurasSecret = true
        client:enterCombat()
        assert.are.equal("Aspects:daze", toasts[1].key)
    end)

    it("takes the toast away once another aspect is cast, or the fight ends", function()
        local client = hunter(CHEETAH)
        client.aurasSecret = true
        client:enterCombat():castSucceeded(136):animate(0.1)
        assert.is_true(client:toast().shown, "Mend Pet is no aspect")
        client:castSucceeded(HAWK):animate(1)
        assert.is_false(client:toast().shown)
        client = hunter(CHEETAH)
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
            client:enterCombat()
            assert.are.same({}, toasts)
            assert.are.same({ case[1] }, pulls)
        end
    end)

    it("makes a macro from its page: the hawk in combat, the cheetah out of it", function()
        local client = hunter()
        assert.is_nil(client:macro("HuntswornAspect"), "not by itself")
        client.Addon:GetModule("Aspects"):GetOptions().args.macro.func()
        assert.are.equal(
            "#showtooltip\n/cast [combat] !Aspect of the Hawk; !Aspect of the Cheetah",
            client:macroBody("HuntswornAspect")
        )
        client = hunter(nil, { noSpellAPI = true })
        assert.are.same({}, client.Addon:GetModule("Aspects"):Macros(), "no names, no macro")
    end)

    it("does nothing on another class or switched off", function()
        local client, toasts = hunter(nil, { class = "MAGE" })
        client:enterCombat()
        assert.are.same({}, toasts)
        client, toasts = hunter(CHEETAH)
        client.Addon:SetModuleOn("Aspects", false)
        client:playerAura(CHEETAH, true):enterCombat()
        assert.are.same({}, toasts)
    end)
end)
