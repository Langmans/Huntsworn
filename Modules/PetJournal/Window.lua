local _, ns = ...

-- The Pets tab of Huntsworn's window (Core\Window.lua): every pet in the journal in LibDataGrid's
-- grid, one per line with its family, level, loyalty, combat stats (as the journal last saw them
-- while it was out), tame and release dates; the pet out in white, the rest grey. Unsorted, the
-- pets the hunter has come first, each group from the newest tame to the oldest; a click on a head
-- sorts by it, and filter text above the grid narrows it (`[Past] = false`). The Stable tab
-- (Stable.lua) follows the same filter and sort.
--
-- A click on a line opens the pet's card in the grid's place, with Back: its model, name, level
-- and loyalty, its family's specialization (Ferocity, Cunning, Tenacity: Huntsworn.SpecName), the
-- training advice, the journal (Journal.lua) and its abilities, those it could teach you in green.
-- The model is the pet out itself; a stabled pet's as the stable showed it (its displayID), else the
-- beast it was tamed as. Dragging turns it.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("PetJournal") --[[@as AddonPetJournal]]
local DG = LibStub("LibDataGrid-1.0") --[[@as LibDataGrid]]
local T = DG.types

local MODEL_SIZE, BACK_WIDTH, BOX_HEIGHT, ROW_HEIGHT, ROWS = 180, 80, 24, 18, 18
-- How far a pixel of drag turns the model, in radians.
local TURN = 0.01
local AWAY, HEADING = { 0.6, 0.6, 0.6 }, { 1, 0.82, 0 }
local AWAY_CODE = "|cff999999%s|r"
local DAY = "%Y-%m-%d"
-- The grid's columns, by key (the names filter text also takes).
local COLUMNS = {
    name = "name",
    family = "family",
    level = "level",
    loyalty = "loyalty",
    health = "health",
    armor = "armor",
    attackPower = "attackPower",
    dps = "dps",
    speed = "speed",
    resistance = "resistance",
    points = "points",
    tamed = "tamed",
    released = "released",
    past = "past",
}

-- The grid's pets in their own order; the Stable tab's before and after the view's filter and
-- sort. Refilled for each look.
---@type string[], string[], string[]
local order, owned, sorted = {}, {}, {}

---The hunter's pets before the past ones, each group from the newest tame (or first sighting) to
---the oldest, then by name.
---@param a string
---@param b string
---@return boolean
local function Earlier(a, b)
    local pets = M:Pets()
    local entryA, entryB = pets[a], pets[b]
    local pastA, pastB = entryA.past == true, entryB.past == true
    if pastA ~= pastB then return pastB end
    if entryA.first.t ~= entryB.first.t then return entryA.first.t > entryB.first.t end
    return (entryA.name or "") < (entryB.name or "")
end

---The journal's pets in their own order, into `into`; with `withPast` the ones the hunter no longer
---has too.
---@param into string[]
---@param withPast boolean
---@return string[]
local function Order(into, withPast)
    wipe(into)
    for key, entry in pairs(M:Pets()) do
        if withPast or not entry.past then into[#into + 1] = key end
    end
    table.sort(into, Earlier)
    return into
end

---A stat of a pet as the journal last saw it; nil before it was ever read.
---@param key string
---@param stat string an AddonPetStats field
---@return number?
local function Stat(key, stat)
    local stats = M:Pets()[key].stats
    return stats and stats[stat] --[[@as number?]]
end

---A number column of a stat, right-aligned, empty before it was read.
---@param key string the column's key, the stat's field
---@param label string
---@param format string? how its text shows; the whole number without one
---@return LibDataGridColumnDef
local function StatColumn(key, label, format)
    return {
        key = key,
        label = label,
        type = T.number,
        align = DG.aligns.right,
        ---@param row LibDataGridRow
        value = function(row)
            return Stat(row --[[@as string]], key)
        end,
        ---@param row LibDataGridRow
        text = function(row)
            local value = Stat(row --[[@as string]], key)
            if not value then return "" end
            return format and format:format(value) or tostring(math.floor(value + 0.5))
        end,
    }
end

---A date column of a time in the journal entry, as `Time` gives it.
---@param key string
---@param label string
---@param Time fun(entry: AddonJournalEntry): number?
---@return LibDataGridColumnDef
local function DateColumn(key, label, Time)
    return {
        key = key,
        label = label,
        type = T.date,
        value = function(row)
            return Time(M:Pets()[row])
        end,
        text = function(row)
            local t = Time(M:Pets()[row])
            return t and date(DAY, t) or ""
        end,
    }
end

---When the pet was tamed, or first seen.
---@param entry AddonJournalEntry
---@return number
local function TamedAt(entry)
    return entry.first.t
end

---When the pet was first found gone; nil while the hunter has it.
---@param entry AddonJournalEntry
---@return number?
local function ReleasedAt(entry)
    return entry.released
end

---The pets' columns, for the grid and filter text.
---@return LibDataGridSchema
local function Schema()
    return DG:NewSchema({
        {
            key = COLUMNS.name,
            label = L.PETJOURNAL_COLUMN_PET,
            value = function(row)
                return M:Pets()[row].name
            end,
            -- The pet out in white, the others grey.
            text = function(row)
                local name = M:Pets()[row].name or "?"
                return row == M.current and name or AWAY_CODE:format(name)
            end,
        },
        {
            key = COLUMNS.family,
            label = L.PETJOURNAL_COLUMN_FAMILY,
            value = function(row)
                return M:Pets()[row].family
            end,
        },
        {
            key = COLUMNS.level,
            label = L.PETJOURNAL_COLUMN_LEVEL,
            type = T.number,
            align = DG.aligns.right,
            value = function(row)
                return M:Pets()[row].level
            end,
        },
        {
            key = COLUMNS.loyalty,
            label = L.PETJOURNAL_COLUMN_LOYALTY,
            type = T.number,
            align = DG.aligns.right,
            value = function(row)
                return M:Pets()[row].loyalty
            end,
        },
        StatColumn(COLUMNS.health, L.PETJOURNAL_COLUMN_HEALTH),
        StatColumn(COLUMNS.armor, L.PETJOURNAL_COLUMN_ARMOR),
        StatColumn(COLUMNS.attackPower, L.PETJOURNAL_COLUMN_AP),
        StatColumn(COLUMNS.dps, L.PETJOURNAL_COLUMN_DPS, "%.1f"),
        StatColumn(COLUMNS.speed, L.PETJOURNAL_COLUMN_SPEED, "%.1f"),
        StatColumn(COLUMNS.resistance, L.PETJOURNAL_COLUMN_RESIST),
        StatColumn(COLUMNS.points, L.PETJOURNAL_COLUMN_TP),
        DateColumn(COLUMNS.tamed, L.PETJOURNAL_COLUMN_TAMED, TamedAt),
        DateColumn(COLUMNS.released, L.PETJOURNAL_COLUMN_RELEASED, ReleasedAt),
        {
            key = COLUMNS.past,
            label = L.PETJOURNAL_COLUMN_PAST,
            type = T.boolean,
            value = function(row)
                return M:Pets()[row].past == true
            end,
        },
    })
end

---The Pets tab's view, made the first time asked, with the filter and sort the profile keeps.
---@return LibDataGridView
local function View()
    if not M.view then
        local settings = M:Settings().grid
        M.view = Schema():NewView()
        M.view:SetFilterModel(settings.filter)
        M.view:SetSort(settings.sort)
    end
    return M.view --[[@as LibDataGridView]]
end

---The pets the hunter has, in the Pets tab's filter and sort: the Stable tab's order.
---@return string[]
function M.PetOrder()
    return (View():Refresh(Order(owned, false), sorted)) --[[@as string[] ]]
end

---Shows the pet's model: the pet out, else its stable model, else the beast it was; none without.
---@param model PlayerModel
---@param key string
---@param entry AddonJournalEntry
local function ShowModel(model, key, entry)
    model:ClearModel()
    if key == M.current and UnitExists("pet") then
        model:SetUnit("pet")
    elseif entry.displayID then
        model:SetDisplayInfo(entry.displayID)
    elseif entry.first.npc then
        model:SetCreature(entry.first.npc)
    else
        model:Hide()
        return
    end
    model:Show()
end
M.ShowModel = ShowModel

---Turns the model while the mouse drags it.
---@param model AddonPetModel
local function OnUpdate(model)
    if not model.dragX then return end
    local x = GetCursorPosition()
    model:SetFacing(model:GetFacing() + (x - model.dragX) * TURN)
    model.dragX = x
end

---@param model AddonPetModel
local function OnMouseDown(model)
    model.dragX = GetCursorPosition()
end

---@param model AddonPetModel
local function OnMouseUp(model)
    model.dragX = nil
end

---A text on the card, in the skin's font.
---@param panel AddonPetsPanel
---@param template string
---@param size number
---@return FontString
local function Text(panel, template, size)
    local text = panel.card:CreateFontString(nil, "OVERLAY", template)
    text:SetJustifyH("LEFT")
    text:SetWidth(Addon.WINDOW_PANEL_WIDTH - MODEL_SIZE - 20)
    panel.skin.Font(text, size)
    return text
end

-- The kinds of training advice on the card, in order (AbilityLearned's adviceRoles values), and
-- how far the advice below them is indented.
local ADVICE_ORDER = { "upgrades", "tank", "dps" }
local ADVICE_INDENT = 10

---A kind of advice clicked: the chosen pet keeps it (none for Upgrades, the default).
---@param button AddonAdviceButton
local function OnAdviceClick(button)
    local key = M:Chosen()
    local entry = key and M:Pets()[key]
    if not entry then return end
    entry.advice = button.role ~= ADVICE_ORDER[1] and button.role or nil
    Addon:RefreshWindow("pets")
end

---The filter text and the sort changed: kept in the profile, and the Stable tab follows.
local function OnGridChanged()
    local settings, view = M:Settings().grid, View()
    settings.filter, settings.sort = view:GetFilterModel(), view:GetSort()
    Addon:RefreshWindow("pets")
end

---Builds the browse part: the filter box over the grid, and the line for an empty journal.
---@param panel AddonPetsPanel
---@param skin AddonButtonHolderSkin
local function CreateBrowse(panel, skin)
    panel.browse = CreateFrame("Frame", nil, panel)
    panel.browse:SetAllPoints()
    local gridSkin, view = Addon.GridSkin(skin), View()
    panel.filterBox = DG:CreateFilterBox(panel.browse, view, gridSkin)
    panel.filterBox:SetPoint("TOPLEFT")
    panel.filterBox:SetPoint("TOPRIGHT")
    ---A click on a line opens the pet's card.
    ---@type table
    local opensCard = {}
    ---@param row LibDataGridRow
    function opensCard:OnRowClick(row)
        M.picked = row --[[@as string]]
        Addon:RefreshWindow("pets")
    end
    panel.grid = DG:CreateGrid(panel.browse, view, gridSkin, opensCard)
    panel.grid:SetPoint("TOPLEFT", 0, -BOX_HEIGHT - 8)
    panel.grid:SetSize(Addon.WINDOW_PANEL_WIDTH, 20 + ROWS * ROW_HEIGHT)
    panel.grid:AddFillColumn(COLUMNS.name)
    panel.grid:AddFixedWidthColumn(COLUMNS.family, 70)
    panel.grid:AddFixedWidthColumn(COLUMNS.level, 30)
    panel.grid:AddFixedWidthColumn(COLUMNS.loyalty, 30)
    panel.grid:AddFixedWidthColumn(COLUMNS.health, 44)
    panel.grid:AddFixedWidthColumn(COLUMNS.armor, 40)
    panel.grid:AddFixedWidthColumn(COLUMNS.attackPower, 34)
    panel.grid:AddFixedWidthColumn(COLUMNS.dps, 36)
    panel.grid:AddFixedWidthColumn(COLUMNS.speed, 36)
    panel.grid:AddFixedWidthColumn(COLUMNS.resistance, 40)
    panel.grid:AddFixedWidthColumn(COLUMNS.points, 28)
    panel.grid:AddFixedWidthColumn(COLUMNS.tamed, 66)
    panel.grid:AddFixedWidthColumn(COLUMNS.released, 66)
    for _, event in pairs(DG.events) do
        view:RegisterCallback(event, OnGridChanged, panel)
    end
    panel.empty = panel.browse:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    panel.empty:SetPoint("TOP", panel.grid, "TOP", 0, -40)
    skin.Font(panel.empty, 12)
    panel.empty:SetText(L.PETJOURNAL_NONE)
end

---Builds the card, in the grid's place: Back, the model and the texts.
---@param panel AddonPetsPanel
---@param skin AddonButtonHolderSkin
local function CreateCard(panel, skin)
    panel.card = CreateFrame("Frame", nil, panel)
    panel.card:SetAllPoints()
    panel.back = CreateFrame("Button", nil, panel.card, "UIPanelButtonTemplate")
    panel.back:SetSize(BACK_WIDTH, 22)
    panel.back:SetPoint("TOPLEFT")
    panel.back:SetText(L.PETJOURNAL_BACK)
    if skin.Button then skin.Button(panel.back) end
    panel.back:SetScript("OnClick", function()
        M.picked = nil
        Addon:RefreshWindow("pets")
    end)
    local model = CreateFrame("PlayerModel", nil, panel.card) --[[@as AddonPetModel]]
    model:SetSize(MODEL_SIZE, MODEL_SIZE)
    model:SetPoint("TOPRIGHT")
    model:EnableMouse(true)
    model:SetScript("OnMouseDown", OnMouseDown)
    model:SetScript("OnMouseUp", OnMouseUp)
    model:SetScript("OnUpdate", OnUpdate)
    panel.model = model
    panel.name = Text(panel, "GameFontNormalLarge", 16)
    panel.name:SetWidth(0)
    panel.name:SetPoint("LEFT", panel.back, "RIGHT", 10, 0)
    panel.level = Text(panel, "GameFontHighlight", 12)
    panel.level:SetPoint("TOPLEFT", 0, -32)
    panel.spec = Text(panel, "GameFontNormal", 12)
    panel.spec:SetPoint("TOPLEFT", panel.level, "BOTTOMLEFT", 0, -4)
    panel.adviceLabel = Text(panel, "GameFontNormal", 12)
    panel.adviceLabel:SetWidth(0)
    panel.adviceLabel:SetPoint("TOPLEFT", panel.spec, "BOTTOMLEFT", 0, -8)
    panel.adviceLabel:SetText(L.PETJOURNAL_ADVICE_LABEL)
    panel.advice = {}
    ---@type Region
    local before = panel.adviceLabel
    for index, role in ipairs(ADVICE_ORDER) do
        local button = CreateFrame("Button", nil, panel.card) --[[@as AddonAdviceButton]]
        button.role = role
        button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        button.label:SetPoint("LEFT")
        skin.Font(button.label, 12)
        button.label:SetText(M.ADVICE_NAMES[role])
        button:SetSize(button.label:GetStringWidth() + 4, 16)
        button:SetPoint("LEFT", before, "RIGHT", index == 1 and 0 or 8, 0)
        button:SetScript("OnClick", OnAdviceClick)
        panel.advice[index] = button
        before = button
    end
    panel.adviceText = Text(panel, "GameFontHighlight", 12)
    panel.adviceText:SetWidth(panel.adviceText:GetWidth() - ADVICE_INDENT)
    panel.adviceText:SetPoint("TOPLEFT", panel.adviceLabel, "BOTTOMLEFT", ADVICE_INDENT, -4)
    panel.journal = Text(panel, "GameFontHighlight", 12)
    panel.journal:SetPoint("TOPLEFT", panel.adviceText, "BOTTOMLEFT", -ADVICE_INDENT, -10)
    panel.abilities = Text(panel, "GameFontHighlight", 12)
    panel.abilities:SetPoint("TOPLEFT", panel.journal, "BOTTOMLEFT", 0, -10)
end

---Builds the panel: the grid, and the card in its place.
---@param panel AddonPetsPanel
---@param skin AddonButtonHolderSkin
local function Create(panel, skin)
    panel.skin = skin
    CreateBrowse(panel, skin)
    CreateCard(panel, skin)
end

---Fills the card with the chosen pet: the one picked, else the pet out.
---@param panel AddonPetsPanel
local function FillCard(panel)
    local pets = M:Pets()
    local key = M:Chosen()
    -- The pet out's abilities as they are now: a rank bought at Beast Training while it is out.
    if key and key == M.current then M:Snapshot() end
    local entry = key and pets[key]
    if not key or not entry then
        panel.model:Hide()
        return
    end
    local chosen = entry.advice or ADVICE_ORDER[1]
    local accent = panel.skin.Accent and panel.skin.Accent() or HEADING
    for _, button in ipairs(panel.advice) do
        local colour = button.role == chosen and accent or AWAY
        button.label:SetTextColor(colour[1], colour[2], colour[3])
    end
    panel.name:SetText(entry.name or "?")
    panel.level:SetText(M.LevelLine(entry))
    panel.spec:SetText(Addon.FamilyLine(Addon.FamilyID(entry.family)))
    local train, saving = M.AdviceLines(key, entry)
    panel.adviceText:SetText(train and saving and (train .. "\n" .. saving) or train or saving or "")
    panel.journal:SetText(table.concat(M:JournalLines(key, true, true), "\n"))
    panel.abilities:SetText(M.AbilitiesLine(entry, true) or "")
    ShowModel(panel.model, key, entry)
end

---Shows the picked pet's card, or else the grid of every pet.
---@param panel AddonPetsPanel
local function Refresh(panel)
    local pets = M:Pets()
    -- The pet out's stats as they are now: a level gained or gear changed while the tab is shut.
    if M.current then M:Record() end
    local open = M.picked ~= nil and pets[M.picked] ~= nil
    panel.browse:SetShown(not open)
    panel.card:SetShown(open)
    FillCard(panel)
    if open then return end
    local rows = Order(order, true)
    panel.empty:SetShown(#rows == 0)
    panel.grid:SetRows(rows)
end

Addon:RegisterWindowTab({
    id = "pets",
    title = L.PETJOURNAL_TAB,
    order = 10,
    module = "PetJournal",
    Create = Create,
    Refresh = Refresh,
})
