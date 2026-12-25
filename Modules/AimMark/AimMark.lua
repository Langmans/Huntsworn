local _, ns = ...

-- A mark on the game's own swing timer for the ranged weapon (WoW: Forever's, from Edit Mode): the
-- last half second before an Auto Shot, in which the hunter must stand still. Orange, red while
-- the hunter moves. It is part of the game's bar, so it shows, moves and fades with it, and nothing
-- runs between the events.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonAimMark
local M = Addon:NewModule("AimMark")
M.title = L.AIMMARK_TITLE
M.description = L.AIMMARK_DESC
M.requires = { "swingTimer" }

local AIM = 0.5 -- seconds Auto Shot aims before it fires

---The mark, made the first time.
---@return Texture
local function Mark()
    if M.mark then return M.mark end
    local mark = SwingTimerRangedFrame.StatusBar:CreateTexture(nil, "ARTWORK", nil, 1)
    mark:SetPoint("TOPRIGHT")
    mark:SetPoint("BOTTOMRIGHT")
    M.mark = mark
    return mark
end

---Gives the mark its share of a bar that takes `duration` seconds.
---@param duration number
local function Size(duration)
    if duration <= 0 then return end
    Mark():SetWidth(SwingTimerRangedFrame.StatusBar:GetWidth() * math.min(1, AIM / duration))
end

function M:PLAYER_STARTED_MOVING()
    Mark():SetColorTexture(1, 0.1, 0.1, 0.6)
end

function M:PLAYER_STOPPED_MOVING()
    Mark():SetColorTexture(1, 0.6, 0.1, 0.45)
end

---A shot: the next one takes `duration` seconds, by the haste of now.
---@param _ string the event
---@param duration number
---@param swingType number
function M:PLAYER_SWING(_, duration, swingType)
    if swingType == Enum.PlayerSwingType.Ranged then Size(duration) end
end

function M:OnEnable()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    self:RegisterEvent("PLAYER_SWING")
    self:RegisterEvent("PLAYER_STARTED_MOVING")
    self:RegisterEvent("PLAYER_STOPPED_MOVING")
    self:PLAYER_STOPPED_MOVING()
    Size((UnitRangedDamage("player")))
    Mark():Show()
end

-- AceEvent drops the events by itself.
function M:OnDisable()
    if self.mark then self.mark:Hide() end
end
