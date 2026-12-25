-- FeedEmotes: which lines the player wants: the built-in ones per kind, and the own ones one by one.

local JERKY = 117

---A hunter with FeedEmotes on, a male cat out, and one built-in line of each kind.
---@return table client
---@return AddonFeedEmotes M
local function feeder()
    local client = NewClient():login()
    client.Addon:SetModuleOn("FeedEmotes", true)
    local M = client.Addon:GetModule("FeedEmotes")
    M:ChoosePetSex(client.Addon.sex.male)
    M.FoodGroups[JERKY] = "test"
    local emotes = M:LinesInUse().emotes
    wipe(emotes)
    emotes.any, emotes.male, emotes.female = { "any" }, { "sex" }, { "female" }
    emotes.food = { test = { "food" } }
    emotes.foodType = { [M.FoodTypes[JERKY]] = { "foodType" } }
    emotes.family = { [M.Family.CAT] = { "family" } }
    emotes.whole, emotes.wholeFamily = { "whole" }, { [M.Family.CAT] = { "wholeFamily" } }
    emotes.openings = { "opening" }
    return client, M
end

---The built-in lines that fit, as one text.
---@param M AddonFeedEmotes
---@return string
local function builtIn(M)
    local _, lines = M:LinePools(JERKY, "Tough Jerky")
    return table.concat(lines, " ")
end

---The page's options, made anew.
---@param M AddonFeedEmotes
---@return table
local function page(M)
    return M:GetOptions().args
end

---The emote for Tough Jerky with every roll a 1: the first opening and line.
---@param M AddonFeedEmotes
---@return string
local function emote(M)
    local original = math.random
    math.random = function()
        return 1
    end
    local text = M:BuildEmote(JERKY)
    math.random = original
    return text
end

describe("FeedEmotes' built-in lines", function()
    it("are all in use by default, one tick per kind on the page", function()
        local _, M = feeder()
        assert.are.equal("any sex food foodType family whole wholeFamily", builtIn(M))
        local ticks = page(M).builtIn
        local count = 0
        for kind in pairs(ticks.values) do
            assert.is_true(ticks.get(nil, kind), kind)
            count = count + 1
        end
        assert.are.equal(6, count)
    end)

    it("leave out the kinds the player unticks, and come back", function()
        local _, M = feeder()
        local ticks = page(M).builtIn
        for kind, left in pairs({
            any = "sex food foodType family whole wholeFamily",
            sex = "any food foodType family whole wholeFamily",
            food = "any sex family whole wholeFamily",
            family = "any sex food foodType whole wholeFamily",
            whole = "any sex food foodType family",
            openings = "any sex food foodType family whole wholeFamily",
        }) do
            ticks.set(nil, kind, false)
            assert.is_false(ticks.get(nil, kind), kind)
            assert.are.equal(left, builtIn(M), kind)
            ticks.set(nil, kind, true)
        end
        assert.are.equal("any sex food foodType family whole wholeFamily", builtIn(M))
    end)

    it("start with the plain feed sentence without the openings", function()
        local _, M = feeder()
        assert.are.equal("opening any", emote(M))
        page(M).builtIn.set(nil, "openings", false)
        assert.truthy(emote(M):find("^feeds Fluffy .* any$"))
    end)

    it("leave only the feed sentence, or an own line, when every kind is off", function()
        local _, M = feeder()
        local ticks = page(M).builtIn
        for kind in pairs(ticks.values) do
            ticks.set(nil, kind, false)
        end
        assert.are.equal("", builtIn(M))
        assert.truthy(emote(M):find("^feeds Fluffy .*%.$"))
        M:AddCustomLine("Chomp.")
        assert.truthy(emote(M):find("Chomp%.$"))
        M:Settings().customChance = 1
        assert.truthy(emote(M):find("Chomp%.$"), "also when the roll wants a built-in line")
    end)
end)

describe("FeedEmotes' own line switched off", function()
    ---The own lines that fit, as one text.
    ---@param M AddonFeedEmotes
    ---@return string
    local function own(M)
        return table.concat((M:LinePools(JERKY, "Tough Jerky")), " ")
    end

    it("stays in the list but is not said, until it is switched on again", function()
        local _, M = feeder()
        M:AddCustomLine("One.")
        M:AddCustomLine("Two.")
        assert.is_true(page(M).on1.get())
        page(M).on1.set(nil, false)
        assert.is_false(page(M).on1.get())
        assert.is_true(page(M).on2.get())
        assert.are.equal("Two.", own(M))
        assert.are.same({ "One.", "Two." }, M:CustomLines())
        page(M).on1.set(nil, true)
        assert.are.equal("One. Two.", own(M))
    end)

    it("stays off while it is edited", function()
        local _, M = feeder()
        M:AddCustomLine("One.")
        page(M).on1.set(nil, false)
        page(M).line1.set(nil, "Uno.")
        assert.is_false(page(M).on1.get())
        assert.are.equal("", own(M))
        page(M).line1.set(nil, "Uno.")
        assert.is_false(page(M).on1.get(), "saved unchanged")
    end)

    it("is on when it is added again after removal", function()
        local _, M = feeder()
        M:AddCustomLine("One.")
        page(M).on1.set(nil, false)
        M:RemoveCustomLine(1)
        M:AddCustomLine("One.")
        assert.are.equal("One.", own(M))
    end)

    it("is off in its own list only: the character's or the shared one", function()
        local _, M = feeder()
        M:AddCustomLine("One.")
        page(M).on1.set(nil, false)
        M:Char().sharedLines = true
        M:AddCustomLine("One.")
        assert.are.equal("One.", own(M))
        page(M).on1.set(nil, false)
        M:Char().sharedLines = false
        page(M).on1.set(nil, true)
        assert.are.equal("One.", own(M))
        M:Char().sharedLines = true
        assert.are.equal("", own(M))
    end)
end)
