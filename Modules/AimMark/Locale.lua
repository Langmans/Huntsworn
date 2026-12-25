-- Aim Mark's English strings: the "AimMark" namespace on the CurseForge translation page (see
-- Locales\README.md). Auto Shot is the hunter spell; Edit Mode and Swing Timer are the game's own
-- names: translate them as the game does in your language.
local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

-- One string per line, however long: see Locales\README.md.
-- stylua: ignore start

-- Settings window: the module's switch, and its tooltip.
L.AIMMARK_TITLE = "Aim Mark"
L.AIMMARK_DESC = "On the game's own swing timer for your ranged weapon (switch that on in Edit Mode, Swing Timer): marks the last half second before each Auto Shot, when you must stand still. Orange, and red while you move."

-- stylua: ignore end
