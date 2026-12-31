local _, ns = ...

-- The hunter's aspect in a fight: a toast in the Cheetah or the Pack, with which every hit dazes,
-- once a mob is about to hit, and one as combat starts without any. Each goes once an aspect to
-- fight in is cast. The Pack dazes the party too, so there its fights count as well.
--
-- WoW: Forever hides the hunter's own buffs in combat, so the aspect is read from them out of
-- combat, at every change, and in combat follows the hunter's casts. An addon cannot switch the
-- aspect; the HuntswornAspect macro (made from the page) does, on the player's key.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonAspects
local M = Addon:NewModule("Aspects")
local canaccessvalue = canaccessvalue or Addon.Readable
M.title = L.ASPECTS_TITLE
M.description = L.ASPECTS_DESC
M.toastTypes = { daze = L.ASPECTS_TOASTTYPE_DAZE, missing = L.ASPECTS_TOASTTYPE_MISSING }
M.defaults = { profile = { daze = true, dazeAtPull = false, missing = true } }

local QUIET = 300 -- seconds between two toasts about a missing aspect
local LOOK = 0.25 -- seconds between two looks at the mobs
-- An item that reaches 15 yards, what a mob runs in two seconds; owning it is not needed. The
-- distance to trade, 11 yards, stands in where the client does not know the item.
local ITEM_15_YARDS, TRADE_DISTANCE = 4559, 2
local TANKING = 2 -- UnitThreatSituation from here on: the mob is after that unit
local PARTY = { "party1", "party2", "party3", "party4" }
-- The enemies an addon can ask about: the target and the nameplates.
local MOBS = { "target" }
for i = 1, 40 do
    MOBS[i + 1] = "nameplate" .. i
end

-- Every aspect with its ranks' spell IDs. The Viper is Burning Crusade's and Season of
-- Discovery's, the Falcon the latter's.
---@type table<string, number[]>
local RANKS = {
    hawk = { 13165, 14318, 14319, 14320, 14321, 14322, 25296, 27044 },
    monkey = { 13163 },
    cheetah = { 5118 },
    pack = { 13159 },
    beast = { 13161 },
    wild = { 20043, 20190, 27045 },
    viper = { 34074, 415423 },
    falcon = { 469145 },
}
-- The aspects a hit dazes in.
local RUNNING = { cheetah = true, pack = true }
-- What to fight in, the best first.
local FIGHTING = { "hawk", "monkey" }

---@type table<number, string>
local byID = {}
for aspect, ranks in pairs(RANKS) do
    for _, id in ipairs(ranks) do
        byID[id] = aspect
    end
end

---The settings of the profile in use.
---@return AddonAspectsSettings
function M:Settings()
    return self.db.profile --[[@as AddonAspectsSettings]]
end

---An aspect's name, as the client calls it; nil when the client does not have it.
---@param aspect string
---@return string?
local function Name(aspect)
    return (Addon.SpellInfo(RANKS[aspect][1]))
end

---Whether the hunter knows any rank of an aspect.
---@param aspect string
---@return boolean
local function Knows(aspect)
    for _, id in ipairs(RANKS[aspect]) do
        if Addon.KnowsSpell(id) then return true end
    end
    return false
end

---The aspect to fight in: the hawk, else the monkey; nil for a hunter who knows neither.
---@return string?
local function ToFightIn()
    for _, aspect in ipairs(FIGHTING) do
        if Knows(aspect) and Name(aspect) then return aspect end
    end
end

---Reads which aspect of the hunter's own is on; false for none. What was known stays while the
---client hides the buffs. Another hunter's Aspect of the Pack is not this one's to switch.
function M:Read()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret() then return end
    self.aspect = false
    for aspect in pairs(RANKS) do
        local name = Name(aspect)
        local aura = name and C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
        if aura and (not aura.sourceUnit or aura.sourceUnit == "player") then self.aspect = aspect end
    end
end

---Whether a mob is within 15 yards (11 while the client does not know the item).
---@param mob string
---@return boolean
local function IsClose(mob)
    local near = C_Item.IsItemInRange(ITEM_15_YARDS, mob)
    if canaccessvalue(near) and near then return true end
    near = CheckInteractDistance(mob, TRADE_DISTANCE)
    if canaccessvalue(near) and near then return true end
    return false
end

---Whether a mob is after a unit; nil while the client hides it.
---@param unit string
---@param mob string
---@return boolean?
local function IsAfter(unit, mob)
    local threat = UnitThreatSituation(unit, mob)
    if not canaccessvalue(threat) then return nil end
    return threat ~= nil and threat >= TANKING
end

---Whether a mob is after someone in the party. How far it is from them cannot be asked.
---@param mob string
---@return boolean
local function IsAfterParty(mob)
    for _, member in ipairs(PARTY) do
        if IsAfter(member, mob) then return true end
    end
    return false
end

---Whether a mob is about to hit someone the aspect dazes: close to the hunter it is after, or
---casting; in the Pack, after someone in the party. Where the client hides whom it is after, a
---fighting mob close by will do.
---@return boolean
local function InDanger()
    for _, mob in ipairs(MOBS) do
        if UnitExists(mob) and UnitCanAttack("player", mob) and UnitAffectingCombat(mob) then
            local after = IsAfter("player", mob)
            if after ~= false and IsClose(mob) then return true end
            -- A hidden spell still counts as one.
            if after and (UnitCastingInfo(mob) or UnitChannelInfo(mob)) then return true end
            if M.aspect == "pack" and IsAfterParty(mob) then return true end
        end
    end
    return false
end

---Whether someone in the party fights.
---@return boolean
local function PartyFights()
    for _, member in ipairs(PARTY) do
        if UnitAffectingCombat(member) then return true end
    end
    return false
end

---Stops looking at the mobs.
function M:StopWatch()
    if self.watch then self.watch:Cancel() end
    self.watch = nil
end

---Toasts the running aspect once a mob is about to hit, once a fight: now, or as soon as a look at
---the mobs says so.
function M:Watch()
    local settings = self:Settings()
    if self.watch or self.toldDaze or not settings.daze then return end
    local function Look()
        -- Nobody fights any more: someone left the party in the middle of it.
        if self.watch and not InCombatLockdown() and not PartyFights() then return self:StopWatch() end
        if not settings.dazeAtPull and not InDanger() then return end
        self:StopWatch()
        self.toldDaze = true
        Addon:ShowToast(self:Toast("daze", ToFightIn()))
    end
    Look()
    if not self.toldDaze then self.watch = C_Timer.NewTicker(LOOK, Look) end
end

---Takes away the toasts an aspect answers.
function M:Settle()
    if not RUNNING[self.aspect] then
        self:StopWatch()
        self.toldDaze = nil
        Addon:DropToast("Aspects:daze")
    end
    if self.aspect then Addon:DropToast("Aspects:missing") end
end

---The toast for `kind`.
---@param kind "daze"|"missing"
---@param better string? the aspect to switch to
---@return AddonToastInfo
function M:Toast(kind, better)
    local on = kind == "daze"
    local shown = on and self.aspect or better --[[@as string]]
    local _, icon = Addon.SpellInfo(RANKS[shown][1])
    return {
        key = "Aspects:" .. kind,
        type = "Aspects:" .. kind,
        source = self.title,
        title = on and L.ASPECTS_TOAST_DAZE:format(Name(shown)) or L.ASPECTS_TOAST_MISSING,
        text = on and (shown == "pack" and L.ASPECTS_REASON_PACK or L.ASPECTS_REASON_DAZE) or L.ASPECTS_REASON_MISSING,
        hint = better and L.ASPECTS_HINT:format(Name(better)) or nil,
        icon = icon,
    }
end

---Combat starts: HUNTSWORN_ASPECT_AT_PULL for other addons when the aspect is a running one or
---there is none. The toast for none comes now, the other once a mob is about to hit. Without an
---aspect to fight in there is none to miss.
function M:PLAYER_REGEN_DISABLED()
    self:Read()
    local better = ToFightIn()
    ---@type "daze"|"missing"|nil
    local state
    if RUNNING[self.aspect] then
        state = "daze"
    elseif self.aspect == false and better then
        state = "missing"
    end
    if not state then return end
    Addon:SendMessage(Addon.messages.aspectAtPull, { module = self:GetName(), state = state })
    if state == "daze" then return self:Watch() end
    if not self:Settings().missing then return end
    if self.toldMissing and GetTime() - self.toldMissing < QUIET then return end
    self.toldMissing = GetTime()
    Addon:ShowToast(self:Toast(state, better))
end

---The fight is over, the party's too in the Pack: a running aspect is fine again.
function M:PLAYER_REGEN_ENABLED()
    Addon:DropToast("Aspects:missing")
    if self.aspect == "pack" and PartyFights() then return end
    self:StopWatch()
    self.toldDaze = nil
    Addon:DropToast("Aspects:daze")
end

---Someone in the party starts or stops fighting, which matters in the Pack: often before the
---hunter does.
---@param _ string the event
---@param unit string
function M:UNIT_FLAGS(_, unit)
    if self.aspect ~= "pack" or not tContains(PARTY, unit) then return end
    if PartyFights() then
        self:Watch()
    elseif not InCombatLockdown() then
        self:PLAYER_REGEN_ENABLED()
    end
end

---@param _ string the event
---@param unit string
function M:UNIT_AURA(_, unit)
    if unit ~= "player" then return end
    self:Read()
    self:Settle()
end

---An aspect the hunter cast is the one that is on.
---@param _ string the event
---@param unit string
---@param castGUID GameValue
---@param spellID GameValue
function M:UNIT_SPELLCAST_SUCCEEDED(_, unit, castGUID, spellID)
    if unit ~= "player" or not Addon.Readable(spellID) then return end
    local aspect = byID[spellID]
    if not aspect then return end
    self.aspect = aspect
    self:Settle()
end

---A text with the aspect to fight in and the one to run in; nil when the client does not have them.
---@param text string
---@return string?
local function WithAspects(text)
    local fight, run = Name(ToFightIn() or "hawk"), Name("cheetah")
    if fight and run then return text:format(fight, run) end
end

-- Made from the page only, and the player's from then on. "!" keeps a second press from switching
-- the aspect off again.
Addon:NewMacro(M, {
    name = "Aspect",
    head = "#showtooltip",
    Text = function()
        return WithAspects("/cast [combat] !%s; !%s")
    end,
    desc = function()
        return WithAspects(L.ASPECTS_MACRO)
    end,
})

function M:OnEnable()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("UNIT_FLAGS")
    self:RegisterEvent("UNIT_AURA")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    -- An item answers for its reach only once the client has loaded it.
    C_Item.RequestLoadItemDataByID(ITEM_15_YARDS)
    self:Read()
end

-- AceEvent drops the events by itself.
function M:OnDisable()
    self:StopWatch()
    Addon:DropToasts("Aspects:")
    self.aspect, self.toldDaze = nil, nil
end
