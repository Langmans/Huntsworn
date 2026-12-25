-- Aspect Check's English strings: the "Aspects" namespace on the CurseForge translation page (see
-- Locales\README.md). Aspect of the Hawk and the others are the hunter spells; their names come
-- from the client.
local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

-- One string per line, however long: see Locales\README.md.
-- stylua: ignore start

-- Settings window: the module's switch and page title, and its tooltip.
L.ASPECTS_TITLE = "Aspect Check"
L.ASPECTS_DESC = "A toast when combat starts while Aspect of the Cheetah or the Pack is on, where every hit dazes you, or without any aspect. A macro switches between the hawk in combat and the cheetah out of it."

-- Settings window, Huntsworn's page: the kind of toast, for choosing its look. Shown after "Aspect Check: ".
L.ASPECTS_TOASTTYPE_DAZE = "a running aspect in combat"
L.ASPECTS_TOASTTYPE_MISSING = "no aspect"

-- Toast titles and texts. %s: the aspect that is on, as the game names it.
L.ASPECTS_TOAST_DAZE = "%s is on"
L.ASPECTS_REASON_DAZE = "Every hit you take dazes you."
L.ASPECTS_TOAST_MISSING = "No aspect on"
L.ASPECTS_REASON_MISSING = "You go into this fight without one."
-- Toast hint. %s: the aspect to switch to.
L.ASPECTS_HINT = "Switch to %s."

-- Tooltip of an action button with the HuntswornAspect macro. %s: the two aspects.
L.ASPECTS_MACRO = "Huntsworn: %s in combat, %s out of it."

-- The module's page.
L.ASPECTS_OPTION_DAZE = "Toast when combat starts with Aspect of the Cheetah or the Pack on"
L.ASPECTS_OPTION_MISSING = "Toast when combat starts without an aspect"
L.ASPECTS_OPTION_MISSING_DESC = "At most once every 5 minutes."
L.ASPECTS_OPTION_MACRO = "Make the macro"
L.ASPECTS_OPTION_MACRO_DESC = "Makes the HuntswornAspect macro for an action bar: Aspect of the Hawk in combat (or the best you know), Aspect of the Cheetah out of it."

-- stylua: ignore end
