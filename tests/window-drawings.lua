-- Writes what Huntsworn's window shows as JSON for tools/window-drawings.mjs, which runs this with busted: the test client
-- (tests/helper.lua) loads the addon with its real data, and a hunter with a few pets opens each tab.

local DAY = 86400
-- The Alliance's zones round Elwynn Forest, by map: name, and the edges in the world (left, right, top, bottom).
local ZONES = {
    [1426] = { "Dun Morogh", 1802, -3123, -3877, -7160 },
    [1429] = { "Elwynn Forest", 1535, -1935, -7940, -10254 },
    [1431] = { "Duskwood", 833, -1867, -9717, -11517 },
    [1432] = { "Loch Modan", -1994, -4752, -4488, -6327 },
    [1433] = { "Redridge Mountains", -1571, -3742, -8575, -10023 },
    [1434] = { "Stranglethorn Vale", 2221, -4160, -11169, -15423 },
    [1436] = { "Westfall", 3017, -483, -9400, -11733 },
    [1437] = { "Wetlands", -390, -4525, -2148, -4904 },
}
-- Other zones with teaching beasts, by name only: without their place they get no distance.
local NAMES = {
    [1411] = "Durotar",
    [1413] = "The Barrens",
    [1416] = "Alterac Mountains",
    [1417] = "Arathi Highlands",
    [1424] = "Hillsbrad Foothills",
    [1439] = "Darkshore",
    [1442] = "Stonetalon Mountains",
    [1443] = "Desolace",
}

---The spells' names, from the SpellName table of the game's data (WINDOW_SPELLS, a .csv).
---@return table<number, string>
local function SpellNames()
    local names = {}
    for line in io.lines(assert(os.getenv("WINDOW_SPELLS"), "WINDOW_SPELLS")) do
        local id, name = line:match('^(%d+),"?(.-)"?\r?$')
        if id then names[tonumber(id)] = name end
    end
    return names
end

---The simulated client with the game's own names and places: spells, and the zones above.
---@param client table
local function RealWorld(client)
    local names, spellName, mapInfo = SpellNames(), C_Spell.GetSpellName, C_Map.GetMapInfo
    C_Spell.GetSpellName = function(id)
        return names[id] or spellName(id)
    end
    C_Map.GetMapInfo = function(map)
        local name = ZONES[map] and ZONES[map][1] or NAMES[map]
        return name and { mapID = map, name = name } or mapInfo(map)
    end
    for map, zone in pairs(ZONES) do
        client.mapWorld[map] = {
            y = (zone[4] + zone[5]) / 2,
            x = (zone[2] + zone[3]) / 2,
            width = zone[2] - zone[3],
            height = zone[4] - zone[5],
            continent = 0,
        }
    end
    client.worldPos = { client.mapWorld[1429].y, client.mapWorld[1429].x, 0 }
end

---@param value any
---@return string
local function json(value)
    if type(value) == "table" then
        local parts = {}
        for _, item in ipairs(value) do
            parts[#parts + 1] = json(item)
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end
    return '"'
        .. tostring(value == nil and "" or value):gsub('[%c"\\]', function(c)
            return ("\\u%04x"):format(c:byte())
        end)
        .. '"'
end

---A grid's lines as texts; of a cell with an icon its label.
---@param grid table
---@return table[]
local function Lines(grid)
    local lines = {}
    for _, line in ipairs(grid.lines) do
        if line.row or (line.cells[1] and line:IsShown()) then
            local texts = {}
            for index, cell in ipairs(line.cells) do
                if cell.label then
                    texts[index] = cell.label.text
                else
                    texts[index] = cell.text or ""
                end
            end
            lines[#lines + 1] = texts
        end
    end
    return lines
end

---@param family string
---@param level number
---@param loyalty number
---@param stats number[] health, armor, attack power, damage per second, speed, resistance, training points
---@param tamed number days ago
---@param more table
---@return table
local function Pet(now, name, family, level, loyalty, stats, tamed, more)
    local entry = {
        name = name,
        family = family,
        level = level,
        loyalty = loyalty,
        stats = {
            health = stats[1],
            armor = stats[2],
            attackPower = stats[3],
            dps = stats[4],
            speed = stats[5],
            resistance = stats[6],
            points = stats[7],
        },
        first = { t = now - tamed * DAY, zone = "Darkshore" },
        out = 0,
        deaths = 0,
        rises = {},
        abilities = {},
    }
    for key, value in pairs(more) do
        entry[key] = value
    end
    return entry
end

describe("Huntsworn's window", function()
    it("is written down", function()
        local client = NewClient()
        RealWorld(client)
        client.playerLevel = 16
        client.pet.max = 588
        -- A pet has its level times (its loyalty - 1) training points: 45 for level 15 at loyalty 4.
        client.trainingPoints = { 45, 40 }
        client:login():advance(6)
        local learned = client.Addon:GetModule("AbilityLearned")
        for name, ranks in pairs({ Bite = 2, Charge = 1, Claw = 2 }) do
            for rank = 1, ranks do
                learned:MarkKnown(name, rank)
            end
        end
        local journal = client.Addon:GetModule("PetJournal")
        local pets, now = journal:Pets(), client.serverTime
        local current = pets[journal.current]
        current.first.t = now - 12 * DAY
        pets[1] = Pet(now, "Kaldor", "Boar", 14, 6, { 634, 846, 96, 13.8, 2.0, 0, 9 }, 30, {
            loyaltyName = "Best Friend",
            abilities = { "Bite (Rank 2)", "Charge (Rank 1)", "Cower (Rank 1)", "Growl (Rank 2)" },
            out = 7 * 3600 + 35 * 60,
            deaths = 2,
        })
        pets[2] = Pet(now, "Webster", "Spider", 9, 2, { 318, 402, 58, 8.1, 1.8, 0, 4 }, 48, {
            past = true,
            released = now - 40 * DAY,
        })
        pets[3] = Pet(now, "Hoot", "Owl", 6, 1, { 214, 290, 44, 6.2, 2.0, 0, 0 }, 60, {
            past = true,
            released = now - 55 * DAY,
        })
        local window = {}
        client.Addon:OpenWindow("pets")
        local panels = client.Addon.window.panels
        window[1] = Lines(panels.pets.grid)
        journal.picked = 1
        client.Addon:RefreshWindow("pets")
        local card = panels.pets
        window[4] = { card.name.text, card.level.text, card.spec.text, card.journal.text, card.abilities.text }
        journal.picked = nil
        client.Addon:OpenWindow("stable")
        local cards = {}
        for _, one in ipairs(panels.stable.cards) do
            if one.key then
                cards[#cards + 1] = {
                    one.name.text,
                    one.level.text,
                    one.spec.text,
                    one.abilities.text,
                    one.teach.text,
                }
            end
        end
        window[2] = cards
        client.Addon:OpenWindow("abilities")
        window[3] = Lines(panels.abilities.grid)
        local file = assert(io.open(os.getenv("WINDOW_JSON"), "w"))
        file:write(json(window))
        file:close()
    end)
end)
