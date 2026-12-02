-- Huntsworn's window: a frame of its own with a tab per part (modules add them), opened by /huntsworn,
-- the broker, a key binding; styled by the chosen holder skin. The Pets tab (Pet Journal): every
-- pet of the character, the pet out first, and a card with its model and journal.

local FLUFFY, SHADOW = "3069428", "77"

---The window, opened by /huntsworn.
---@param client table
---@return table
local function open(client)
    client:slash("")
    return _G.HuntswornWindow
end

---Clicks a button by its OnClick script.
---@param button table
---@param mouse string?
local function click(button, mouse)
    button:GetScript("OnClick")(button, mouse or "LeftButton")
end

---The Pets panel.
---@param client table
---@return table
local function pets(client)
    return client.Addon.window.panels.pets
end

---A grid cell's text without colour codes.
---@param text string
---@return string
local function plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

---The texts of one column of the grid's shown lines (the pet's name by default).
---@param panel table
---@param key string?
---@return string[]
local function rows(panel, key)
    local grid, at = panel.grid, nil
    for i, entry in ipairs(grid.columns) do
        if entry.column.key == (key or "name") then at = i end
    end
    local texts = {}
    for _, line in ipairs(grid.lines) do
        if line.shown then texts[#texts + 1] = plain(line.cells[at].text) end
    end
    return texts
end

---Clicks the grid's line of the pet named `name`, which opens its card.
---@param panel table
---@param name string
local function pick(panel, name)
    for index, text in ipairs(rows(panel)) do
        if text == name then return click(panel.grid.lines[index]) end
    end
    error("no line " .. name)
end

---The grid's head of a column.
---@param panel table
---@param key string
local function head(panel, key)
    for _, button in ipairs(panel.grid.heads) do
        if button.key == key then return button end
    end
    error("no head " .. key)
end

---A client with Fluffy out and Shadow, a level 12 wolf, in the stable, read there once.
---@return table
local function withStable()
    local client = NewClient():login():advance(1)
    client.stable.stabled = {
        {
            petNumber = 77,
            name = "Shadow",
            level = 12,
            familyName = "Wolf",
            specialization = "Default",
            displayID = 903,
            creatureID = 1131,
        },
        { petNumber = 78, name = "Ash", level = 9, familyName = "Boar", specialization = "Default" },
    }
    client:fire("PET_STABLE_UPDATE")
    -- Tamed one after the other: Shadow first, then Ash, Fluffy last.
    local journal = client.Addon:GetModule("PetJournal"):Pets()
    journal[FLUFFY].first.t, journal["78"].first.t, journal[SHADOW].first.t = 300, 200, 100
    return client
end

describe("Huntsworn's window", function()
    it("opens with /huntsworn on its first tab, and closes again; /huntsworn config opens the options", function()
        local client = NewClient():login()
        local window = open(client)
        assert.is_true(window.shown)
        assert.are.equal("pets", client.Addon.window.current)
        assert.are.equal("Huntsworn", window.title.text)
        open(client)
        assert.is_false(window.shown)
        client:slash("config")
        assert.are.same({ client.Addon.optionsCategoryID }, client.opened)
    end)

    it("in Huntsworn's own look: the game's dark dialog background with a tooltip border", function()
        local client = NewClient():login()
        local window = open(client)
        assert.are.equal("Interface\\DialogFrame\\UI-DialogBox-Background-Dark", window.backdrop.bgFile)
        assert.are.equal("Interface\\Tooltips\\UI-Tooltip-Border", window.backdrop.edgeFile)
    end)

    it("underlines the tab that shows, in the look's accent, under a line across the window", function()
        local client = NewClient():login()
        local window = open(client)
        local tabs = client.Addon.window.tabs
        assert.is_true(tabs.pets.selected.shown)
        assert.are.same({ 1, 0.82, 0, 1 }, tabs.pets.selected.color, "the game's gold")
        client.Addon:ShowWindowTab("abilities")
        assert.is_false(tabs.pets.selected.shown)
        assert.is_true(tabs.abilities.selected.shown)
        assert.is_true(window.divider.shown)
    end)

    it("closes with Escape, moves by dragging, and keeps its place", function()
        local client = NewClient():login()
        local window = open(client)
        local found = false
        for _, name in ipairs(UISpecialFrames) do
            found = found or name == "HuntswornWindow"
        end
        assert.is_true(found)
        window:GetScript("OnDragStart")(window)
        window:GetScript("OnDragStop")(window)
        assert.are.same(
            { point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 300, y = 700 },
            client.Addon.db.profile.window.pos
        )
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        window = open(client)
        assert.are.same({ "TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700 }, window.points[#window.points])
    end)

    it("has the look of the chosen holder skin", function()
        local client = NewClient():login()
        open(client)
        assert.are.equal("Huntsworn", client.Addon.window.skin.name)
    end)

    it("shows a tab only while its module is on, and the options without any", function()
        local client = NewClient():login()
        local window = open(client)
        assert.is_true(client.Addon.window.tabs.pets.shown)
        window:Hide()
        client.Addon:SetModuleOn("PetJournal", false)
        client.Addon:SetModuleOn("BeastMap", false)
        open(client)
        assert.is_false(window.shown)
        assert.are.same({ client.Addon.optionsCategoryID }, client.opened)
    end)

    it("opens from the key binding's button and from the broker; the broker's right-click opens the options", function()
        local client = NewClient():login()
        assert.are.equal(
            "Huntsworn: open or close the window",
            _G["BINDING_NAME_CLICK HuntswornWindowButton:LeftButton"]
        )
        click(_G.HuntswornWindowButton)
        assert.is_true(_G.HuntswornWindow.shown)
        click(_G.HuntswornWindowButton)
        local broker = LibStub("LibDataBroker-1.1"):GetDataObjectByName("Huntsworn")
        broker.OnClick(nil, "LeftButton")
        assert.is_true(_G.HuntswornWindow.shown)
        broker.OnClick(nil, "RightButton")
        assert.are.same({ client.Addon.optionsCategoryID }, client.opened)
    end)
end)

describe("the Pets tab", function()
    it("lists every pet in a grid, the newest tame first, and a click opens its card", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        assert.are.same({ "Fluffy", "Ash", "Shadow" }, rows(panel))
        assert.are.same({ "Cat", "Boar", "Wolf" }, rows(panel, "family"))
        assert.are.same({ "15", "9", "12" }, rows(panel, "level"))
        assert.is_true(panel.browse.shown)
        assert.is_false(panel.card.shown, "no card before a click")
        pick(panel, "Fluffy")
        assert.is_true(panel.card.shown)
        assert.is_false(panel.browse.shown, "the card in the grid's place")
        assert.are.equal("Fluffy", panel.name.text)
        assert.are.equal("Level 15 Cat, loyalty 4 (|cff00cc7aDependable|r).", panel.level.text)
        assert.are.equal("Ferocity", panel.spec.text, "the cat's, not the client's \"Default\"")
        assert.is_truthy(panel.journal.text:find("Out together: 0 min.", 1, true), panel.journal.text)
        assert.is_truthy(panel.journal.text:find("Eats: Meat, Fish", 1, true), "the family's diet on the card")
        assert.is_nil(panel.journal.text:find("Abilities", 1, true), "abilities have their own line")
        click(panel.back)
        assert.is_true(panel.browse.shown)
        assert.is_nil(client.Addon:GetModule("PetJournal").picked)
        pick(panel, "Shadow")
        assert.are.equal(SHADOW, client.Addon:GetModule("PetJournal").picked)
        assert.are.equal("Shadow", panel.name.text)
        assert.are.equal("Level 12 Wolf, loyalty ?.", panel.level.text)
        assert.are.equal("Ferocity", panel.spec.text)
    end)

    it("shows each pet's stats as the journal last saw them while it was out", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        -- Fluffy is out: 100 health, 540 armor, 88 attack power, 20-30 damage every 2 seconds.
        assert.are.same({ "100", "", "" }, rows(panel, "health"), "never out since: empty")
        assert.are.same({ "540", "", "" }, rows(panel, "armor"))
        assert.are.same({ "88", "", "" }, rows(panel, "attackPower"))
        assert.are.same({ "12.5", "", "" }, rows(panel, "dps"))
        assert.are.same({ "2.0", "", "" }, rows(panel, "speed"))
        assert.are.same({ "5", "", "" }, rows(panel, "resistance"))
        client.statsSecret, client.petStats.armor = true, 999
        client.Addon:RefreshWindow("pets")
        assert.are.same({ "540", "", "" }, rows(panel, "armor"), "hidden in combat: the last seen stays")
    end)

    it("sorts by a column head, kept in the profile; the Stable tab follows", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        click(head(panel, "level"))
        assert.are.same({ "Ash", "Shadow", "Fluffy" }, rows(panel), "level, low first")
        local journal = client.Addon:GetModule("PetJournal")
        assert.are.same({ { key = "level" } }, journal:Settings().grid.sort)
        client.Addon:OpenWindow("stable")
        local cards = client.Addon.window.panels.stable.cards
        assert.are.same({ "Ash", "Shadow", "Fluffy" }, { cards[1].name.text, cards[2].name.text, cards[3].name.text })
        client.Addon:OpenWindow("pets")
        click(head(panel, "level"))
        click(head(panel, "level"))
        click(head(panel, "name"))
        assert.are.same({ "Ash", "Fluffy", "Shadow" }, rows(panel), "by name")
        click(head(panel, "name"))
        click(head(panel, "name"))
        click(head(panel, "tamed"))
        assert.are.same({ "Shadow", "Ash", "Fluffy" }, rows(panel), "by tame, the oldest first")
        click(head(panel, "tamed"))
        click(head(panel, "tamed"))
        click(head(panel, "health"))
        assert.are.equal("Fluffy", rows(panel)[1], "the one stat seen first, the rest after")
    end)

    it("filters by filter text, also the Stable tab", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        panel.view = client.Addon:GetModule("PetJournal").view
        assert.is_true(panel.view:SetFilterText("[Lvl] > 10"))
        assert.are.same({ "Fluffy", "Shadow" }, rows(panel))
        client.Addon:OpenWindow("stable")
        local cards = client.Addon.window.panels.stable.cards
        assert.are.same({ true, true, false }, { cards[1].shown, cards[2].shown, cards[3].shown })
        client.stable.stabled = { client.stable.stabled[2] } -- Shadow released
        client:fire("PET_STABLE_UPDATE")
        client.Addon:OpenWindow("pets")
        assert.is_true(panel.view:SetFilterText("[Past] = false"))
        assert.are.same({ "Fluffy", "Ash" }, rows(panel), "the pets the hunter has")
    end)

    it("has a training advice choice per pet: Upgrades, Tank or DPS, the chosen one lit", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        local journal = client.Addon:GetModule("PetJournal"):Pets()
        local advice = panel.advice
        assert.are.equal("Train: ", panel.adviceLabel.text)
        assert.are.same(
            { "Upgrades", "Tank", "DPS" },
            { advice[1].label.text, advice[2].label.text, advice[3].label.text }
        )
        local gold, grey = { 1, 0.82, 0 }, { 0.6, 0.6, 0.6 }
        assert.are.same(gold, advice[1].label.textColor, "Upgrades without a choice")
        click(advice[2])
        assert.are.equal("tank", journal[FLUFFY].advice)
        assert.are.same(gold, advice[2].label.textColor)
        assert.are.same(grey, advice[1].label.textColor)
        pick(panel, "Shadow")
        assert.are.same(gold, advice[1].label.textColor, "Shadow has its own")
        click(panel.back)
        pick(panel, "Fluffy")
        click(advice[1])
        assert.is_nil(journal[FLUFFY].advice, "Upgrades is the default, kept as none")
    end)

    it("shows what the pet out knows now, also a rank bought at Beast Training while out", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        assert.is_nil(panel.abilities.text:find("Charge", 1, true), panel.abilities.text)
        client.petBook[#client.petBook + 1] = { 7371 } -- Charge, bought while the pet is out
        client.Addon:RefreshWindow("pets")
        assert.is_truthy(panel.abilities.text:find("Charge", 1, true), panel.abilities.text)
    end)

    it("shows the advice right under the choice, indented, and not again in the journal", function()
        local client = withStable()
        local learned = client.Addon:GetModule("AbilityLearned")
        learned.db.global.costs.Dash = { [1] = { cost = 5, level = 1 } }
        learned.db.global.taught[2] = { Dash = true }
        learned:MarkKnown("Dash", 1)
        open(client)
        local panel = pets(client)
        assert.is_truthy(panel.adviceText.text:find("Train (Upgrades)", 1, true), panel.adviceText.text)
        assert.is_nil(panel.journal.text:find("Train (", 1, true), "once on the card")
        assert.are.same({ "TOPLEFT", panel.adviceLabel, "BOTTOMLEFT", 10, -4 }, panel.adviceText.points[1])
        assert.are.equal(panel.adviceText, panel.journal.points[1][2], "the journal below it")
        pick(panel, "Shadow")
        assert.are.equal("", panel.adviceText.text, "no advice for a pet not out")
    end)

    it("lists the newest tame first, the past pets last, each group from new to old", function()
        local client = withStable()
        local journal = client.Addon:GetModule("PetJournal"):Pets()
        open(client)
        assert.are.same({ "Fluffy", "Ash", "Shadow" }, rows(pets(client)))
        journal[FLUFFY].first.t = 50
        client.Addon:RefreshWindow("pets")
        assert.are.same({ "Ash", "Shadow", "Fluffy" }, rows(pets(client)), "not the pet out first")
        journal[FLUFFY].first.t = 200
        client.Addon:RefreshWindow("pets")
        assert.are.same({ "Ash", "Fluffy", "Shadow" }, rows(pets(client)), "a tie: by name")
        journal[FLUFFY].first.t = 300
        client.stable.stabled = { client.stable.stabled[2] } -- Shadow released
        client:fire("PET_STABLE_UPDATE")
        assert.are.same({ "Fluffy", "Ash", "Shadow" }, rows(pets(client)), "the past one last")
    end)

    it("greys the pets not out, dates the tame and the release, and takes a released pet back", function()
        local client = withStable()
        open(client)
        local panel = pets(client)
        assert.are.equal("Fluffy", panel.grid.lines[1].cells[1].text, "the pet out in white")
        assert.are.equal("|cff999999Ash|r", panel.grid.lines[2].cells[1].text)
        assert.are.same({ date("%Y-%m-%d", 300), date("%Y-%m-%d", 200), date("%Y-%m-%d", 100) }, rows(panel, "tamed"))
        client.stable.stabled = { client.stable.stabled[2] } -- Shadow released
        client:fire("PET_STABLE_UPDATE")
        local released = date("%Y-%m-%d", client.serverTime)
        assert.are.same({ "", "", released }, rows(panel, "released"))
        pick(panel, "Shadow")
        assert.are.equal("Shadow", panel.name.text, "a past pet's card still shows")
        click(panel.back)
        client.Addon:OpenWindow("stable")
        local cards = client.Addon.window.panels.stable.cards
        assert.are.same(
            { true, true, false },
            { cards[1].shown, cards[2].shown, cards[3].shown },
            "the stable: pets owned"
        )
        client.stable.stabled[2] = { petNumber = 77, name = "Shadow", level = 12, familyName = "Wolf" }
        client:fire("PET_STABLE_UPDATE")
        client.Addon:OpenWindow("pets")
        assert.are.same({ "Fluffy", "Ash", "Shadow" }, rows(panel), "back in the stable")
        assert.are.same({ "", "", "" }, rows(panel, "released"))
    end)

    it("gives the family's category and modifiers on Classic Era, on the Pets and Stable cards", function()
        local client = NewClient({ era = true }):login():advance(1)
        client.Addon:OpenWindow("pets")
        assert.are.equal("Offense: +10% damage, -2% health", client.Addon.window.panels.pets.spec.text)
        client.Addon:OpenWindow("stable")
        local card = client.Addon.window.panels.stable.cards[1]
        assert.are.equal("Offense: +10% damage, -2% health", card.spec.text)
    end)

    it("says so while the journal has no pet yet", function()
        local client = NewClient({ noPet = true }):login()
        open(client)
        assert.are.equal("No pets yet: summon one.", pets(client).empty.text)
        assert.is_true(pets(client).empty.shown)
        assert.are.same({}, rows(pets(client)))
        assert.is_false(pets(client).model.shown)
    end)

    it("switches between tabs, in their order", function()
        local client = NewClient():login()
        local made = 0
        client.Addon:RegisterWindowTab({
            id = "test",
            title = "Test",
            order = 5,
            Create = function()
                made = made + 1
            end,
            Refresh = function() end,
        })
        open(client)
        local window = client.Addon.window
        assert.are.equal("test", window.current, "the first in order")
        click(window.tabs.pets)
        assert.are.equal("pets", window.current)
        assert.is_false(window.panels.test.shown)
        click(window.tabs.test)
        assert.is_false(window.panels.pets.shown)
        assert.are.equal(1, made, "a panel is made once")
    end)

    it("shows the abilities, those the pet could teach you in green", function()
        local client = NewClient():login():advance(1)
        client:openTrainer({ { "Bite", "used", 17253 }, { "Cower", "used", 1742 } }):closeTrainer()
        open(client)
        assert.are.equal(
            "Abilities: Bite (Rank 1), |cff40ff40Claw (Rank 2)|r, Cower (Rank 1), Great Stamina (Rank 1), Growl.",
            pets(client).abilities.text,
            "Bite 1 and Cower 1 known; Great Stamina comes from a trainer"
        )
        client.Addon:SetModuleOn("AbilityLearned", false)
        client.Addon:RefreshWindow("pets")
        assert.are.equal(
            "Abilities: Bite (Rank 1), Claw (Rank 2), Cower (Rank 1), Great Stamina (Rank 1), Growl.",
            pets(client).abilities.text,
            "nothing to compare with"
        )
    end)

    it("turns the pet out's model, a stabled pet's from the stable, else the beast it was tamed as", function()
        local client = withStable()
        open(client)
        local model = pets(client).model
        assert.are.same({ unit = "pet" }, model.shownModel)
        pick(pets(client), "Shadow")
        assert.are.same({ displayID = 903 }, model.shownModel)
        client.Addon:GetModule("PetJournal"):Pets()[SHADOW].displayID = nil
        client.Addon:RefreshWindow("pets")
        assert.are.same({ creature = 1131 }, model.shownModel)
        client.Addon:GetModule("PetJournal"):Pets()[SHADOW].first.npc = nil
        client.Addon:RefreshWindow("pets")
        assert.is_false(model.shown)
    end)

    it("turns the model while the mouse drags it", function()
        local client = NewClient():login():advance(1)
        open(client)
        local model = pets(client).model
        client.cursorX = 100
        model:GetScript("OnMouseDown")(model)
        client.cursorX = 150
        model:GetScript("OnUpdate")(model)
        assert.are.equal(0.5, model.facing)
        model:GetScript("OnMouseUp")(model)
        client.cursorX = 300
        model:GetScript("OnUpdate")(model)
        assert.are.equal(0.5, model.facing, "not after the button is up")
    end)

    it("follows a pet summoned while it is open", function()
        local client = NewClient():login():advance(1)
        open(client)
        client.petGUID = "Pet-0-5250-0-1-3825-0100ABCDEF"
        client.serverTime = client.serverTime + 60 -- seen after Fluffy
        client:summon("Whiskers", {}):advance(1)
        assert.are.equal("Whiskers", pets(client).name.text)
        assert.are.equal("Whiskers", rows(pets(client))[1])
    end)

    it("keeps a stabled pet's name, level, family and model, and the beast it was", function()
        local client = withStable()
        local entry = client.Addon:GetModule("PetJournal"):Pets()[SHADOW]
        assert.are.equal("Shadow", entry.name)
        assert.are.equal(12, entry.level)
        assert.are.equal("Wolf", entry.family)
        assert.are.equal(903, entry.displayID)
        assert.are.equal(1131, entry.first.npc)
        assert.is_nil(entry.specialization, 'Forever says "Default" for every pet')
        assert.are.equal(FLUFFY, client.Addon:GetModule("PetJournal").current)
    end)

    it("reads no stable on a client without one", function()
        local client = NewClient({ noStableInfo = true }):login()
        client:fire("PET_STABLE_UPDATE")
        assert.is_nil(client.Addon:GetModule("PetJournal"):Pets()[SHADOW])
    end)
end)

describe("the Stable tab", function()
    ---The Stable panel, opened.
    local function stable(client)
        client.Addon:OpenWindow("stable")
        return client.Addon.window.panels.stable
    end

    it("shows every pet side by side, the newest tame first, with what each could teach you", function()
        local client = withStable()
        client.Addon:GetModule("PetJournal"):Pets()[SHADOW].abilities = { "Bite (Rank 2)", "Dash (Rank 1)" }
        local panel = stable(client)
        local fluffy, shadow = panel.cards[1], panel.cards[3]
        assert.are.equal("Fluffy", fluffy.name.text)
        assert.are.equal("Level 15 Cat, loyalty 4 (|cff00cc7aDependable|r).", fluffy.level.text)
        assert.are.equal("Can teach you 3 |4rank:ranks;", fluffy.teach.text, "Bite 1, Claw 2, Cower 1")
        assert.are.same({ unit = "pet" }, fluffy.model.shownModel)
        assert.are.equal("Shadow", shadow.name.text)
        assert.are.equal("Ferocity", shadow.spec.text)
        assert.are.equal("Abilities: |cff40ff40Bite (Rank 2)|r, Dash (Rank 1).", shadow.abilities.text)
        assert.are.equal("Can teach you 1 |4rank:ranks;", shadow.teach.text)
        assert.are.same({ displayID = 903 }, shadow.model.shownModel)
        assert.are.equal("Nothing new for you", panel.cards[2].teach.text, "Ash has no abilities seen")
        assert.are.equal("Cunning", panel.cards[2].spec.text, "a boar")
        assert.is_false(panel.cards[4].shown)
    end)

    it("opens a pet's card in the Pets tab on a click", function()
        local client = withStable()
        local card = stable(client).cards[3]
        click(card)
        assert.are.equal("pets", client.Addon.window.current)
        assert.are.equal("Shadow", pets(client).name.text)
    end)
end)
