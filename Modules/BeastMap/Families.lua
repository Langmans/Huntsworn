local _, ns = ...

-- The Families tab of Huntsworn's window (Core\Window.lua): every pet family (Core\Constants\Families.lua)
-- in LibDataGrid's grid, by name, with its portrait, its role (Ferocity, Tenacity, Cunning; on the
-- classic clients its category, Offense, Defense, General), its strongest modifier for that role on
-- the classic clients, what it eats, how many of the hunter's pets are of it, how many of the ranks
-- it can learn the hunter knows, and its rare and all its teaching beasts in the data. Filter text
-- above the grid narrows it, a click on a head sorts.
--
-- A click on a line opens the family's card in the grid's place, with Back: its specialization,
-- diet, the abilities beasts teach it with how many ranks the hunter knows (a click opens the
-- ability in the Abilities tab), and the beasts of that family nearest first (BeastMap.lua's
-- Nearest), each with a button that goes there, and the first one's model.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("BeastMap") --[[@as AddonBeastMap]]
local DG = LibStub("LibDataGrid-1.0") --[[@as LibDataGrid]]
local T = DG.types

local ROW_HEIGHT, GRID_ROWS, BOX_HEIGHT, BACK_WIDTH = 18, 19, 24, 80
local BEAST_ROWS, BEAST_HEIGHT, MODEL_SIZE = 6, 22, 150
-- A family's abilities, a row each (no family learns more from beasts), and the quest giver's "!"
-- on one with a rank to learn now, as in the Abilities tab.
local ABILITY_ROWS, ABILITY_HEIGHT, ABILITY_WIDTH = 7, 18, 200
local LEARN_ICON, LEARN_SIZE = "Interface\\GossipFrame\\AvailableQuestIcon", 14
local GO_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local KNOWN_CODE = "|cff40ff40%s|r"
-- The grid's columns, by key (the names filter text also takes).
local COLUMNS = {
    name = "name",
    role = "role",
    bonus = "bonus",
    diet = "diet",
    pets = "pets",
    ranks = "ranks",
    rares = "rares",
    beasts = "beasts",
}

-- The families in list order, a family's beasts, and a family's abilities with each one's count of
-- ranks and of known ranks; refilled for each look.
---@type number[], number[], number[]
local order, beasts, abilities = {}, {}, {}
---@type table<number, number>, table<number, number>
local rankCount, knownCount = {}, {}
-- Per family, for the grid: the ranks it can learn and those known, its rare and all its teaching
-- beasts, the hunter's pets of it; refilled for each look.
---@type table<number, number>, table<number, number>, table<number, number>, table<number, number>, table<number, number>
local ranksOf, knownOf, raresOf, beastsOf, petsOf = {}, {}, {}, {}, {}

---@param a number
---@param b number
---@return boolean
local function ByName(a, b)
    return (Addon.FamilyName(a) or "") < (Addon.FamilyName(b) or "")
end

---The families on this client, by name: one Huntsworn has for one client only (the Fox on WoW:
---Forever, Burning Crusade's on Burning Crusade) only there.
---@return number[]
local function Order()
    wipe(order)
    local client = (LibStub("LibTameable-1.0") --[[@as LibTameable]]):GetClient()
    for familyID, info in pairs(Addon.familyInfo) do
        if not info.client or info.client == client then order[#order + 1] = familyID end
    end
    table.sort(order, ByName)
    return order
end

---A family's role's name: on the classic clients the category (Offense, Defense, General), or
---Wrath's specialization when the page says so; elsewhere the specialization; "Other" without one.
---@param familyID number
---@return string
local function RoleName(familyID)
    local role = Addon.FamilyRole(familyID)
    if not role then return L.BEASTMAP_ROLE_OTHER end
    local client = (LibStub("LibTameable-1.0") --[[@as LibTameable]]):GetClient()
    local classic = client == "era" or client == "tbc"
    return Addon.RoleName(role, classic and not M:Settings().familySpecNames)
end

---How strongly a family fills its role on the classic clients: damage for Ferocity, armor and
---health for Tenacity; 0 elsewhere and on WoW: Forever, which has no modifiers.
---@param familyID number
---@return number
local function Strength(familyID)
    local client = (LibStub("LibTameable-1.0") --[[@as LibTameable]]):GetClient()
    local mods = (client == "era" or client == "tbc") and Addon.familyMods[familyID]
    if not mods then return 0 end
    local role = Addon.FamilyRole(familyID)
    if role == Addon.petSpecs.ferocity then return mods.damage end
    if role == Addon.petSpecs.tenacity then return mods.armor + mods.health end
    return 0
end

---The family's strongest modifier for its role: "+10% damage", "+9% armor"; "" without one.
---@param familyID number
---@return string
local function Bonus(familyID)
    if Strength(familyID) <= 0 then return "" end
    local mods = Addon.familyMods[familyID] --[[@as AddonFamilyMods]]
    if Addon.FamilyRole(familyID) == Addon.petSpecs.ferocity then return L.FAMILY_DAMAGE:format(mods.damage) end
    if mods.health > mods.armor then return L.FAMILY_HEALTH:format(mods.health) end
    return L.FAMILY_ARMOR:format(mods.armor)
end

---How many of the hunter's pets in the Pet Journal are of the family; 0 while it is off.
---@param familyID number
---@return number
local function PetCount(familyID)
    local journal = Addon:GetModule("PetJournal", true) --[[@as AddonPetJournal?]]
    if not journal or not journal:IsEnabled() then return 0 end
    local name, count = Addon.FamilyName(familyID), 0
    for _, entry in pairs(journal:Pets()) do
        if entry.family == name then count = count + 1 end
    end
    return count
end

---Whether a rank can be learned by the family: its list names it, or names none (every family).
---@param rank AddonPetAbilityRank
---@param familyID number
---@return boolean
local function ForFamily(rank, familyID)
    if #rank.families == 0 then return true end
    for _, id in ipairs(rank.families) do
        if id == familyID then return true end
    end
    return false
end

---Fills, for the grid, each family's ranks and known ranks, its rare and all teaching beasts, and
---the hunter's pets of it.
---@param families number[]
local function FillCounts(families)
    wipe(ranksOf)
    wipe(knownOf)
    wipe(raresOf)
    wipe(beastsOf)
    wipe(petsOf)
    local ranks = Addon.data.petAbilityRanks --[[@as table<number, AddonPetAbilityRank>]]
    for _, familyID in ipairs(families) do
        ranksOf[familyID], knownOf[familyID], raresOf[familyID], beastsOf[familyID] = 0, 0, 0, 0
        petsOf[familyID] = PetCount(familyID)
        for spellID, rank in pairs(ranks) do
            if ForFamily(rank, familyID) then
                ranksOf[familyID] = ranksOf[familyID] + 1
                if not M.Lacking(spellID) then knownOf[familyID] = knownOf[familyID] + 1 end
            end
        end
    end
    for _, beast in
        pairs(Addon.data.beasts --[[@as table<number, AddonBeast>]])
    do
        local familyID = beast.family
        if beastsOf[familyID] then
            beastsOf[familyID] = beastsOf[familyID] + 1
            if beast.rare then raresOf[familyID] = raresOf[familyID] + 1 end
        end
    end
end

---@param a number
---@param b number
---@return boolean
local function ByAbilityName(a, b)
    return M.AbilityName(a) < M.AbilityName(b)
end

---The abilities beasts teach the family, by name, with per ability how many of the family's ranks
---there are and how many the hunter knows (in rankCount and knownCount).
---@param familyID number
---@return number[]
local function FamilyAbilities(familyID)
    wipe(abilities)
    wipe(rankCount)
    wipe(knownCount)
    local ranks = Addon.data.petAbilityRanks --[[@as table<number, AddonPetAbilityRank>]]
    for spellID, rank in pairs(ranks) do
        if ForFamily(rank, familyID) then
            local ability = rank.ability
            if not rankCount[ability] then abilities[#abilities + 1] = ability end
            rankCount[ability] = (rankCount[ability] or 0) + 1
            knownCount[ability] = (knownCount[ability] or 0) + (M.Lacking(spellID) and 0 or 1)
        end
    end
    table.sort(abilities, ByAbilityName)
    return abilities
end

---Fills the ability rows from the family's abilities; hides the rest.
---@param panel AddonFamiliesPanel
---@param familyID number
local function FillAbilities(panel, familyID)
    local list = FamilyAbilities(familyID)
    for index, row in ipairs(panel.abilityRows) do
        local ability = list[index] ---@type number?
        row.ability = ability
        row:SetShown(ability ~= nil)
        if ability then
            row.icon:SetTexture(M.AbilityIcon(ability))
            row.label:SetText(M.AbilityName(ability))
            row.count:SetText(L.BEASTMAP_ABILITY_COUNT:format(knownCount[ability], rankCount[ability]))
            row.learnable:SetShown(M.AnyLearnable(ability))
        end
    end
end

---The family's beasts in the data, nearest first.
---@param familyID number
---@return number[]
local function Beasts(familyID)
    wipe(beasts)
    for npc, beast in
        pairs(Addon.data.beasts --[[@as table<number, AddonBeast>]])
    do
        if beast.family == familyID then beasts[#beasts + 1] = npc end
    end
    return M.Nearest(beasts)
end

---A text in the skin's font.
---@param parent Frame
---@param skin AddonButtonHolderSkin
---@param template string?
---@param size number?
---@return FontString
local function Text(parent, skin, template, size)
    local text = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    text:SetJustifyH("LEFT")
    skin.Font(text, size or 12)
    return text
end

---A family's portrait, cropped as the look crops icons (Huntsworn:CropIcon).
---@param parent Frame
---@param skin AddonButtonHolderSkin
---@param size number
---@return Texture
local function Portrait(parent, skin, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    Addon:CropIcon(icon, skin.CropIcon)
    return icon
end

---The Family column's cells: the family's portrait, then its name.
---@param skin AddonButtonHolderSkin
---@return LibDataGridRenderer
local function NameCells(skin)
    ---@type LibDataGridRenderer
    local renderer = {}

    ---@param line Button
    ---@return Region
    function renderer:Create(line)
        local cell = CreateFrame("Frame", nil, line) --[[@as AddonIconNameCell]]
        cell:SetHeight(ROW_HEIGHT)
        cell.icon = Portrait(cell, skin, ROW_HEIGHT - 2)
        cell.icon:SetPoint("LEFT", 2, 0)
        cell.label = Text(cell, skin)
        cell.label:SetPoint("LEFT", cell.icon, "RIGHT", 4, 0)
        cell.label:SetPoint("RIGHT", -4, 0)
        cell.label:SetWordWrap(false)
        return cell
    end

    ---@param region Region
    ---@param row LibDataGridRow
    function renderer:Fill(region, row)
        local cell = region --[[@as AddonIconNameCell]]
        local familyID = row --[[@as number]]
        cell.icon:SetTexture(Addon.FamilyIcon(familyID))
        cell.label:SetText(Addon.FamilyName(familyID) or "?")
    end

    return renderer
end

---A whole-number column of a count per family, right-aligned.
---@param key string
---@param label string
---@param counts table<number, number>
---@return LibDataGridColumnDef
local function CountColumn(key, label, counts)
    return {
        key = key,
        label = label,
        type = T.number,
        align = DG.aligns.right,
        ---@param row LibDataGridRow
        value = function(row)
            return counts[row]
        end,
    }
end

---The families' columns, for the grid and filter text.
---@param skin AddonButtonHolderSkin
---@return LibDataGridSchema
local function Schema(skin)
    return DG:NewSchema({
        {
            key = COLUMNS.name,
            label = L.BEASTMAP_COLUMN_FAMILY,
            ---@param row LibDataGridRow
            value = function(row)
                return Addon.FamilyName(row --[[@as number]])
            end,
            renderer = NameCells(skin),
        },
        {
            key = COLUMNS.role,
            label = L.BEASTMAP_COLUMN_ROLE,
            ---@param row LibDataGridRow
            value = function(row)
                return RoleName(row --[[@as number]])
            end,
        },
        {
            key = COLUMNS.bonus,
            label = L.BEASTMAP_COLUMN_BONUS,
            type = T.number,
            -- By how strongly it fills its role; the words say which modifier.
            ---@param row LibDataGridRow
            value = function(row)
                return Strength(row --[[@as number]])
            end,
            ---@param row LibDataGridRow
            text = function(row)
                return Bonus(row --[[@as number]])
            end,
        },
        {
            key = COLUMNS.diet,
            label = L.BEASTMAP_COLUMN_DIET,
            ---@param row LibDataGridRow
            value = function(row)
                return Addon.DietList(row --[[@as number]])
            end,
        },
        CountColumn(COLUMNS.pets, L.BEASTMAP_COLUMN_PETS, petsOf),
        {
            key = COLUMNS.ranks,
            label = L.BEASTMAP_COLUMN_RANKS,
            type = T.number,
            align = DG.aligns.right,
            ---@param row LibDataGridRow
            value = function(row)
                return knownOf[row]
            end,
            -- "4/22", green once every rank is known.
            ---@param row LibDataGridRow
            text = function(row)
                local known, total = knownOf[row] or 0, ranksOf[row] or 0
                local count = L.BEASTMAP_ABILITY_COUNT:format(known, total)
                return known == total and total > 0 and KNOWN_CODE:format(count) or count
            end,
        },
        CountColumn(COLUMNS.rares, L.BEASTMAP_COLUMN_RARES, raresOf),
        CountColumn(COLUMNS.beasts, L.BEASTMAP_COLUMN_BEASTS, beastsOf),
    })
end

---The filter text and the sort changed: kept in the profile.
---@param panel AddonFamiliesPanel
local function OnGridChanged(panel)
    local settings = M:Settings().families.grid
    settings.filter, settings.sort = panel.view:GetFilterModel(), panel.view:GetSort()
    Addon:RefreshWindow("families")
end

local function OnAbilityLeave()
    GameTooltip:Hide()
end

---An ability clicked: its teachers in the Abilities tab.
---@param row AddonFamilyAbilityRow
local function OnAbilityClick(row)
    M:ShowAbility(row.ability --[[@as number]])
end

---A row of the family's abilities, under its diet: icon, name, the "!" and "known/total", as in
---the Abilities tab's grid, with a tooltip of the ranks known and to learn.
---@param panel AddonFamiliesPanel
---@param skin AddonButtonHolderSkin
---@param index number
---@return AddonFamilyAbilityRow
local function AbilityRow(panel, skin, index)
    local row = CreateFrame("Button", nil, panel.detail) --[[@as AddonFamilyAbilityRow]]
    row:SetSize(ABILITY_WIDTH, ABILITY_HEIGHT)
    row:SetPoint("TOPLEFT", panel.diet, "BOTTOMLEFT", 0, -8 - (index - 1) * ABILITY_HEIGHT)
    row.icon = Portrait(row, skin, ABILITY_HEIGHT - 2)
    row.icon:SetPoint("LEFT")
    row.label = Text(row, skin)
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.count = Text(row, skin)
    row.count:SetPoint("RIGHT", -4, 0)
    row.learnable = row:CreateTexture(nil, "OVERLAY")
    row.learnable:SetSize(LEARN_SIZE, LEARN_SIZE)
    row.learnable:SetTexture(LEARN_ICON)
    row.learnable:SetPoint("RIGHT", row.count, "LEFT", -2, 0)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:SetScript("OnClick", OnAbilityClick)
    row:SetScript("OnEnter", M.OnAbilityEnter)
    row:SetScript("OnLeave", OnAbilityLeave)
    return row
end

---Builds the browse part: the filter box over the grid of families.
---@param panel AddonFamiliesPanel
---@param skin AddonButtonHolderSkin
local function CreateBrowse(panel, skin)
    panel.browse = CreateFrame("Frame", nil, panel)
    panel.browse:SetAllPoints()
    local settings = M:Settings().families.grid
    panel.view = Schema(skin):NewView()
    panel.view:SetFilterModel(settings.filter)
    panel.view:SetSort(settings.sort)
    local gridSkin = Addon.GridSkin(skin)
    panel.filterBox = DG:CreateFilterBox(panel.browse, panel.view, gridSkin)
    panel.filterBox:SetPoint("TOPLEFT")
    panel.filterBox:SetPoint("TOPRIGHT")
    ---A click on a line opens the family's card.
    ---@type table
    local opensCard = {}
    ---@param row LibDataGridRow
    function opensCard:OnRowClick(row)
        panel.chosen = row --[[@as number]]
        Addon:RefreshWindow("families")
    end
    panel.grid = DG:CreateGrid(panel.browse, panel.view, gridSkin, opensCard)
    panel.grid:SetPoint("TOPLEFT", 0, -BOX_HEIGHT - 8)
    panel.grid:SetSize(Addon.WINDOW_PANEL_WIDTH, 20 + GRID_ROWS * ROW_HEIGHT)
    panel.grid:AddFixedWidthColumn(COLUMNS.name, 130)
    panel.grid:AddFixedWidthColumn(COLUMNS.role, 70)
    panel.grid:AddFixedWidthColumn(COLUMNS.bonus, 84)
    panel.grid:AddFillColumn(COLUMNS.diet)
    panel.grid:AddFixedWidthColumn(COLUMNS.pets, 60)
    panel.grid:AddFixedWidthColumn(COLUMNS.ranks, 76)
    panel.grid:AddFixedWidthColumn(COLUMNS.rares, 44)
    panel.grid:AddFixedWidthColumn(COLUMNS.beasts, 48)
    for _, event in pairs(DG.events) do
        panel.view:RegisterCallback(event, OnGridChanged, panel)
    end
end

---Builds the card, in the grid's place: Back, the title, specialization and diet, the abilities'
---rows, the beasts' rows and the model.
---@param panel AddonFamiliesPanel
---@param skin AddonButtonHolderSkin
local function CreateDetail(panel, skin)
    panel.detail = CreateFrame("Frame", nil, panel)
    panel.detail:SetAllPoints()
    panel.back = CreateFrame("Button", nil, panel.detail, "UIPanelButtonTemplate")
    panel.back:SetSize(BACK_WIDTH, 22)
    panel.back:SetPoint("TOPLEFT")
    panel.back:SetText(L.BEASTMAP_BACK)
    if skin.Button then skin.Button(panel.back) end
    panel.back:SetScript("OnClick", function()
        panel.chosen = nil
        Addon:RefreshWindow("families")
    end)
    panel.model = CreateFrame("PlayerModel", nil, panel.detail)
    panel.model:SetSize(MODEL_SIZE, MODEL_SIZE)
    panel.model:SetPoint("TOPRIGHT")
    panel.titleIcon = Portrait(panel.detail, skin, 20)
    panel.titleIcon:SetPoint("LEFT", panel.back, "RIGHT", 10, 0)
    panel.title = Text(panel.detail, skin, "GameFontNormalLarge", 16)
    panel.title:SetPoint("LEFT", panel.titleIcon, "RIGHT", 6, 0)
    panel.spec = Text(panel.detail, skin, "GameFontNormal")
    panel.spec:SetPoint("TOPLEFT", 0, -32)
    panel.diet = Text(panel.detail, skin)
    panel.diet:SetPoint("TOPLEFT", panel.spec, "BOTTOMLEFT", 0, -4)
    panel.abilityRows = {}
    for index = 1, ABILITY_ROWS do
        panel.abilityRows[index] = AbilityRow(panel, skin, index)
    end
    panel.none = Text(panel.detail, skin)
    panel.none:SetPoint("BOTTOMLEFT", 0, BEAST_ROWS * BEAST_HEIGHT + 4)
    panel.beasts = {}
    for index = 1, BEAST_ROWS do
        local row = CreateFrame("Frame", nil, panel.detail) --[[@as AddonFamilyBeastRow]]
        row:SetHeight(BEAST_HEIGHT)
        row:SetPoint("BOTTOMLEFT", 0, (BEAST_ROWS - index) * BEAST_HEIGHT)
        row:SetPoint("RIGHT")
        row.text = Text(row, skin)
        row.text:SetPoint("LEFT")
        row.go = CreateFrame("Button", nil, row)
        row.go:SetSize(BEAST_HEIGHT - 4, BEAST_HEIGHT - 4)
        row.go:SetPoint("RIGHT")
        row.go:SetNormalTexture(GO_ICON)
        row.go:SetScript("OnClick", function()
            M:GoToBeast(row.npc --[[@as number]])
        end)
        panel.beasts[index] = row
    end
end

---Builds the panel: the grid of families, and a family's card in its place.
---@param panel AddonFamiliesPanel
---@param skin AddonButtonHolderSkin
local function Create(panel, skin)
    CreateBrowse(panel, skin)
    CreateDetail(panel, skin)
end

---Fills the beasts' rows and the model from the family's beasts.
---@param panel AddonFamiliesPanel
---@param familyID number
local function FillBeasts(panel, familyID)
    local list = Beasts(familyID)
    for index, row in ipairs(panel.beasts) do
        local npc = list[index]
        row.npc = npc
        row:SetShown(npc ~= nil)
        if npc then
            local beast = Addon.data.beasts[npc] --[[@as AddonBeast]]
            row.text:SetText(L.BEASTMAP_TEACHER_LINE:format(M.Place(npc), M.LevelText(beast)))
            row.go:SetShown(beast.pins ~= nil)
        end
    end
    panel.none:SetText(#list == 0 and L.BEASTMAP_NO_BEASTS or "")
    -- By display ID the model shows at once; by NPC ID only once the client has the creature in its
    -- cache, else the old model stays: so cleared first.
    local first = list[1] and Addon.data.beasts[list[1]]
    if first then
        panel.model:ClearModel()
        if first.display then
            panel.model:SetDisplayInfo(first.display)
        else
            panel.model:SetCreature(list[1])
        end
        panel.model:Show()
    else
        panel.model:Hide()
    end
end

---Fills the chosen family's card, or else the grid of families.
---@param panel AddonFamiliesPanel
local function Refresh(panel)
    panel.browse:SetShown(not panel.chosen)
    panel.detail:SetShown(panel.chosen ~= nil)
    if not panel.chosen then
        local families = Order()
        FillCounts(families)
        panel.grid:SetRows(families)
        return
    end
    local familyID = panel.chosen --[[@as number]]
    panel.title:SetText(Addon.FamilyName(familyID) or "?")
    panel.titleIcon:SetTexture(Addon.FamilyIcon(familyID))
    panel.spec:SetText(Addon.FamilyLine(familyID))
    panel.diet:SetText(Addon.DietText(familyID) or "")
    FillAbilities(panel, familyID)
    FillBeasts(panel, familyID)
end

Addon:RegisterWindowTab({
    id = "families",
    title = L.BEASTMAP_TAB_FAMILIES,
    order = 30,
    module = "BeastMap",
    Create = Create,
    Refresh = Refresh,
})
