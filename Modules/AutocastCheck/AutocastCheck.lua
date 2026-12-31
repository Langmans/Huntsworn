local _, ns = ...

-- Growl or Cower on autocast, as fits: who holds the mobs decides, someone else in a dungeon group
-- (Cower) or the pet elsewhere (Growl), unless the player chose (the HuntswornKite and HuntswornGrowl
-- macros) until a dungeon group is entered or left. Where Growl fits and the pet has a Cower rank
-- the hunter lacks, Cower goes on too: the hunter learns it only from the pet's use. A problem toasts when it starts and its toast
-- goes away when solved; Button.lua sets it right with one key. The pet's spellbook shows every
-- ability (Cower is often not on the bar); names come from spell IDs, so any language and rank
-- work. On another class the module registers nothing.

---@type Addon
local Addon = ns
local L = Addon.L

-- Its fields and settings are described in annotations\Addon.lua (AddonAutocastCheck,
-- AddonAutocastSettings).
---@type AddonAutocastCheck
local M = Addon:NewModule("AutocastCheck")
M.title = L.AUTOCAST_TITLE
M.description = L.AUTOCAST_DESC
M.command = "autocast"
-- Its one kind of toast, which can have a look of its own (Huntsworn's page).
M.toastTypes = { problem = L.AUTOCAST_TOASTTYPE_PROBLEM }
M.defaults = {
    profile = {
        growl = true,
        cower = true,
        learnCower = true,
        remind = true,
        remindEvery = 5,
        sound = "family",
    },
}

---The settings of the profile in use.
---@return AddonAutocastSettings
function M:Settings()
    return self.db.profile --[[@as AddonAutocastSettings]]
end

local GROWL, COWER, DISTRACTING_SHOT = 2649, 1742, 20736
M.SPELLS = { growl = GROWL, cower = COWER }
-- The English names, for a client that cannot name a spell itself (test toasts and macros only).
local FALLBACK_NAMES = { [GROWL] = "Growl", [COWER] = "Cower", [DISTRACTING_SHOT] = "Distracting Shot" }
local RAID_WARNING = SOUNDKIT.RAID_WARNING --[[@as number]]
-- The pet bar sends several updates for one change (a summon fills every slot); one check a
-- moment later covers them all.
local CHECK_DELAY = 0.2
-- After a choice the macro's next lines set autocast, and the pet bar shows it only once the
-- server answers: the check waits that long.
local CHOICE_DELAY = 1

-- The toast's text saying why: by what decided, and for a choice by what was chosen.
---@type table<string, string>
local REASONS = {
    solo = L.AUTOCAST_REASON_SOLO,
    dungeon = L.AUTOCAST_REASON_DUNGEON,
    growl = L.AUTOCAST_REASON_CHOSEN_GROWL,
    cower = L.AUTOCAST_REASON_CHOSEN_COWER,
}

-- The order toasts are shown in when several problems start at once.
local ORDER = { "growlOn", "growlOff", "cowerOn", "cowerOff" }

-- Per problem: the ability it is about and the title. "On" is on autocast while it should be off.
---@type table<string, {spell: number, title: string}>
local PROBLEMS = {
    growlOn = { spell = GROWL, title = L.AUTOCAST_TOAST_ON },
    growlOff = { spell = GROWL, title = L.AUTOCAST_TOAST_OFF },
    cowerOn = { spell = COWER, title = L.AUTOCAST_TOAST_ON },
    cowerOff = { spell = COWER, title = L.AUTOCAST_TOAST_OFF },
}

---A spell's name and icon as the client gives them, with the English name when it has none.
---@param id number
---@return string name
---@return (number|string)? icon
local function Spell(id)
    local name, icon = Addon.SpellInfo(id)
    return name or FALLBACK_NAMES[id], icon
end
M.Spell = Spell

-- What the last read found: the pet's abilities that can autocast, by name. A check runs on every
-- pet bar update, so the table and each ability's entry are kept and refilled, not built anew.
---@type table<string, AddonAutocastState>, table<string, AddonAutocastState>
local states, entries = {}, {}

---Adds an ability that can autocast to `states`, unless its state is unreadable.
---@param name GameValue
---@param allowed GameValue
---@param enabled GameValue
---@param icon (number|string)?
local function Add(name, allowed, enabled, icon)
    if type(name) == "string" and allowed and Addon.Readable(enabled) then
        local entry = entries[name] or {}
        entries[name] = entry
        entry.on, entry.icon = enabled and true or false, icon
        states[name] = entry
    end
end

---Reads the pet's spellbook (Huntsworn.PetBookEntry and PetBookAutocast). A client without a
---spellbook API is left to the pet bar. A command (Attack, Follow) is in the book too, with no
---autocast values; an entry that cannot be read is skipped.
local function ReadBook()
    for index = 1, Addon.PetBookSize() do
        local name = Addon.PetBookEntry(index)
        local allowed, enabled = Addon.PetBookAutocast(index)
        if name then Add(name, allowed, enabled) end
    end
end

---Reads the pet bar; it also gives each ability's icon.
local function ReadBar()
    if not GetPetActionInfo then return end
    for slot = 1, NUM_PET_ACTION_SLOTS or 10 do
        local name, texture, isToken, _, allowed, enabled = GetPetActionInfo(slot)
        -- Attack, Follow and the stances are tokens; they never autocast.
        if not isToken then Add(name, allowed, enabled, texture) end
    end
end

---The pet's abilities that can autocast, by name, with whether autocast is on. Empty without a
---pet. The same table each time, refilled: read it before the next call.
---@return table<string, AddonAutocastState>
function M:PetAutocasts()
    wipe(states)
    if not UnitExists("pet") then return states end
    ReadBook()
    ReadBar()
    return states
end

---Whether the player is in a group inside a dungeon or raid instance (not a battleground or arena).
---@return boolean
local function InDungeonGroup()
    local inInstance, kind = IsInInstance()
    return IsInGroup() and inInstance == true and (kind == "party" or kind == "raid")
end

---Which ability fits now, and what decided: the player's choice while the player stays in or out
---of a dungeon group, else Cower in one and Growl elsewhere. Entering or leaving a dungeon group
---ends a choice.
---@return "growl"|"cower" wanted
---@return "solo"|"dungeon"|"chosen" why
function M:Wanted()
    local dungeon = InDungeonGroup()
    if self.choice and self.choiceInDungeon ~= dungeon then self.choice = nil end
    if self.choice then return self.choice, "chosen" end
    if dungeon then return "cower", "dungeon" end
    return "growl", "solo"
end

---The player chose an ability (the HuntswornKite or HuntswornGrowl macro, through /huntsworn); says so
---when it changes what fits, and checks again once the macro's own autocast lines have landed.
---@param ability "growl"|"cower"
function M:Choose(ability)
    local wanted, why = self:Wanted()
    if why == "chosen" and wanted == ability then return end
    self.choice, self.choiceInDungeon = ability, InDungeonGroup()
    M:Print(ability == "growl" and L.AUTOCAST_CHOSE_GROWL or L.AUTOCAST_CHOSE_COWER)
    self:ApplyButton()
    self:CheckAfter(CHOICE_DELAY)
end

---How to set it right: the button's key binding, or the macro.
---@return string
local function PressHint()
    local key = GetBindingKey("CLICK " .. Addon.Global("AutocastButton") .. ":LeftButton")
    return key and L.AUTOCAST_HINT_KEY:format(GetBindingText(key)) or L.AUTOCAST_HINT_MACRO
end

---The sound for a toast, as the sound setting asks: the pet's call, or the raid warning.
---@return AddonSound?
function M:Sound()
    local setting = self:Settings().sound
    if setting == "off" then return nil end
    return setting == "family" and Addon.PetSound("AGGRO") or { kit = RAID_WARNING }
end

---The toast for a problem.
---@param key string one of ORDER
---@param reason string the toast's text: why
---@param name string? the ability's name; looked up when nil
---@param icon (number|string)? its icon; looked up when nil
---@return AddonToastInfo
function M:ProblemToast(key, reason, name, icon)
    local problem = PROBLEMS[key]
    local spellName, spellIcon = Spell(problem.spell)
    name = name or spellName
    return {
        key = self.moduleName .. ":" .. key,
        type = self.moduleName .. ":problem",
        source = self.title,
        title = problem.title:format(name),
        icon = icon or spellIcon,
        text = reason,
        hint = PressHint(),
        sound = self:Sound(),
    }
end

---Whether Cower goes on beside Growl: Growl fits, and the hunter learns Cower from the pet (it has
---a rank the hunter surely lacks, Ability Learned says; the hunter learns it only when the pet uses
---it), with that setting on.
---@return boolean
function M:LearningCower()
    if not self:Settings().learnCower or self:Wanted() ~= "growl" then return false end
    local learned = Addon:GetModule("AbilityLearned", true) --[[@as AddonAbilityLearned?]]
    local name = Addon.SpellInfo(COWER)
    local spell = name and Addon.PetSpells()[name]
    return learned ~= nil
        and learned:IsEnabled()
        and spell ~= nil
        and learned:SurelyTeaches(name --[[@as string]], spell.rank)
end

---The lines that set autocast as fits now (AutocastLines), Cower on too while learning it.
---@return string
function M:WantedLines()
    return M.AutocastLines((self:Wanted()), self:LearningCower())
end

---The toast's text for what fits now.
---@return string
function M:Reason()
    if self:LearningCower() then return L.AUTOCAST_REASON_LEARNING end
    local wanted, why = self:Wanted()
    return REASONS[why == "chosen" and wanted or why]
end

-- The problems the next check fills in: it swaps roles with self.active (the last check's) on every
-- check. Per problem key, the ability's name and icon for its toast, which is only built when shown.
---@type table<string, true>, table<string, string>, table<string, (number|string)?>
local spare, problemName, problemIcon = {}, {}, {}

---Notes the problem of one ability in `found`, when it is watched and not as it should be.
---@param found table<string, true>
---@param ability "growl"|"cower"
---@param wanted boolean whether it belongs on autocast
function M:Compare(found, ability, wanted)
    local name = Addon.SpellInfo(M.SPELLS[ability])
    local state = name and states[name]
    if not state or state.on == wanted then return end
    local key = ability .. (state.on and "On" or "Off")
    found[key], problemName[key], problemIcon[key] = true, name, state.icon
end

---What is wrong right now, by problem key, in `found` (emptied first).
---@param found table<string, true>
---@return table<string, true>
function M:Problems(found)
    wipe(found)
    local settings = self:Settings()
    self:PetAutocasts()
    local growlWanted = self:Wanted() == "growl"
    if settings.growl then self:Compare(found, "growl", growlWanted) end
    if settings.cower then self:Compare(found, "cower", not growlWanted or self:LearningCower()) end
    return found
end

---Sends HUNTSWORN_AUTOCAST_WANTED when what fits, or what decided it, changed since the last check.
function M:TellWanted()
    local wanted, why = self:Wanted()
    if wanted == self.lastWanted and why == self.lastWhy then return end
    local before = self.lastWanted
    self.lastWanted, self.lastWhy = wanted, why
    -- The first check after the module started only takes note.
    if not before then return end
    Addon:SendMessage(
        Addon.messages.autocastWanted,
        { module = self.moduleName, wanted = wanted, why = why, before = before }
    )
end

---Whether a problem that is still there toasts again at a pull: its last toast is at least the
---reminder's minutes ago (0: every pull).
---@param key string
---@return boolean
function M:ReminderDue(key)
    local last = self.toasted[key]
    return last == nil or GetTime() - last >= self:Settings().remindEvery * 60
end

---Compares what is wrong now with the last check: a new problem toasts, a solved one takes its
---toast away. With remindAll, a problem still there toasts again once the reminder is due. The
---button follows what fits.
---@param remindAll boolean?
function M:Check(remindAll)
    self:TellWanted()
    self:ApplyButton()
    local found, active = self:Problems(spare), self.active
    for _, key in ipairs(ORDER) do
        if found[key] and (not active[key] or remindAll and self:ReminderDue(key)) then
            self.toasted[key] = GetTime()
            Addon:ShowToast(self:ProblemToast(key, self:Reason(), problemName[key], problemIcon[key]))
        elseif not found[key] and active[key] then
            Addon:DropToast(self.moduleName .. ":" .. key)
        end
    end
    self.active, spare = found, active
end

---The check ScheduleCheck asked for; nothing when switched off in the meantime.
local function RunScheduledCheck()
    M.checkPending = false
    if M:IsEnabled() then M:Check() end
end

---Checks once, `delay` seconds from now, however often it is asked in the meantime.
---@param delay number
function M:CheckAfter(delay)
    if self.checkPending then return end
    self.checkPending = true
    C_Timer.After(delay, RunScheduledCheck)
end

---Checks once, a moment from now: the handler of the events that may change what fits.
function M:ScheduleCheck()
    self:CheckAfter(CHECK_DELAY)
end

---A pet summoned, tamed or dismissed.
---@param _ string the event
---@param unit string
function M:UNIT_PET(_, unit)
    if unit == "player" then self:ScheduleCheck() end
end

---HUNTSWORN_RANKS_KNOWN: Cower may no longer be one the hunter learns from the pet.
function M:OnRanksKnown()
    self:Check()
end

---Combat starts: the moment a wrong autocast costs something.
function M:PLAYER_REGEN_DISABLED()
    self:Check(self:Settings().remind)
end

function M:OnEnable()
    ---@type table<string, true>
    self.active = {}
    ---@type table<string, number>
    self.toasted = {}
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    -- Autocast switched (Blizzard's spellbook redraws its pet autocast on this event too) or the
    -- bar filled after a summon; a group joined or left; a loading screen into or out of a dungeon.
    self:RegisterEvent("PET_BAR_UPDATE", "ScheduleCheck")
    self:RegisterEvent("GROUP_ROSTER_UPDATE", "ScheduleCheck")
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "ScheduleCheck")
    self:RegisterEvent("UNIT_PET")
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    -- A rank learned: Cower on may be wrong again. At once: a check already on its way may have
    -- read the pet before.
    Addon:Listen(self, Addon.messages.ranksKnown, "OnRanksKnown")
    Addon:OfferMacros(self)
    self:ApplyButton()
    self:ScheduleCheck()
end

-- AceEvent drops the events by itself; the toasts, messages and the button go here.
function M:OnDisable()
    Addon:StopListening(self)
    Addon:DropToasts(self.moduleName .. ":")
    self.active = {}
    self.lastWanted, self.lastWhy = nil, nil
    self:ApplyButton()
end

---/huntsworn autocast growl: the HuntswornGrowl macro's line.
---@param module AddonAutocastCheck
local function ChooseGrowl(module)
    module:Choose("growl")
end

---/huntsworn autocast cower: the HuntswornKite macro's line.
---@param module AddonAutocastCheck
local function ChooseCower(module)
    module:Choose("cower")
end

M.commands = {
    growl = { desc = L.AUTOCAST_CMD_GROWL, func = ChooseGrowl },
    cower = { desc = L.AUTOCAST_CMD_COWER, func = ChooseCower },
}

---The lines that put `on` on autocast and the other one off, or with `both` the other one on too,
---with the client's spell names.
---@param on "growl"|"cower"
---@param both boolean?
---@return string
function M.AutocastLines(on, both)
    local other = on == "growl" and "cower" or "growl"
    local verb = both and "\n/petautocaston " or "\n/petautocastoff "
    return "/petautocaston " .. Spell(M.SPELLS[on]) .. verb .. Spell(M.SPELLS[other])
end

---The lines of a macro that chooses an ability: it tells the module the choice and sets autocast
---itself, which the game lets only a macro or a button the player presses do.
---@param ability "growl"|"cower"
---@return string
local function ChoiceLines(ability)
    return ("/%s autocast %s\n%s"):format(Addon.NAME:lower(), ability, M.AutocastLines(ability))
end

-- Both are the player's once made; HuntswornAutocast is in Button.lua.
Addon:NewMacro(M, {
    name = "Kite",
    head = function()
        return "#showtooltip " .. Spell(DISTRACTING_SHOT)
    end,
    Text = function()
        return ChoiceLines("cower") .. "\n/use " .. Spell(DISTRACTING_SHOT)
    end,
    desc = L.AUTOCAST_MACRO_KITE,
})
Addon:NewMacro(M, {
    name = "Growl",
    icon = function()
        return (select(2, Spell(GROWL))) --[[@as number?]]
    end,
    Text = function()
        return ChoiceLines("growl")
    end,
    desc = L.AUTOCAST_MACRO_GROWL,
})

---Shows an example toast for what fits now, whatever the pet says: that ability off. Its own key,
---so a real toast for the same problem is not taken for this one.
function M:TestToast()
    local info = self:ProblemToast(self:Wanted() .. "Off", self:Reason())
    info.key = info.key .. ":test"
    Addon:ShowToast(info)
end

_G["BINDING_HEADER_" .. Addon.NAME:upper()] = Addon.NAME
