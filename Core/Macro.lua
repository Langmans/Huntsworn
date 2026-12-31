local _, ns = ...

-- Macros a module makes for the player, through LibMacroManage: that makes them, keeps the module's
-- own lines in them up to date and says what they do in the tooltip of their action button. A
-- macro of the same name that is there already is left as it is.
--
-- A module offers its macros once per character (OfferMacros, from its OnEnable): the first time
-- the macros are loaded outside combat, the missing ones are made, and
-- db.char.macrosMade[module] remembers it, so a macro the player deletes afterwards is not made
-- again. The module's options have a button per macro (GetMacroButtons).

---@type Addon
local Addon = ns
local L = Addon.L
local MacroManage = LibStub("LibMacroManage-1.0") --[[@as LibMacroManage]]

---A macro of a module's, on its list; nothing is made yet. `options` are LibMacroManage's, the
---name without the addon's. Its description shows only while the module is on.
---@param module AddonMacroModule
---@param options LibMacroManageOptions
---@return LibMacroManageMacro
function Addon:NewMacro(module, options)
    local desc = options.desc
    options.name = self.Global(options.name)
    options.general = function()
        return self.db.profile.generalMacros --[[@as boolean]]
    end
    options.desc = function()
        if not module:IsEnabled() then return nil end
        if type(desc) == "function" then
            return desc() --[[@as string?]]
        end
        return desc --[[@as string?]]
    end
    local macro = MacroManage:NewMacro(options)
    module.macros = module.macros or {}
    module.macros[#module.macros + 1] = macro
    return macro
end

-- What came of making a macro, and the line in chat that says it.
---@type { result: LibMacroManageMade, text: string }[]
local SAYS = {
    { result = "made", text = L.MACROS_MADE },
    { result = "account", text = L.MACROS_MADE_ACCOUNT },
    { result = "full", text = L.MACROS_FULL },
}

---Makes a module's macros that are not there yet, and says in chat what it made and what found no
---room. Counts as made for this character.
---@param module AddonMacroModule
local function MakeMacros(module)
    ---@type table<LibMacroManageMade, string[]>
    local names = {}
    for _, macro in ipairs(module.macros) do
        local result = macro:Make()
        names[result] = names[result] or {}
        table.insert(names[result], macro.options.name)
    end
    Addon.db.char.macrosMade[module.moduleName] = true
    for _, say in ipairs(SAYS) do
        if names[say.result] then Addon:Print(say.text:format(table.concat(names[say.result], ", "))) end
    end
end

-- Modules whose macros wait to be made the one time, by name.
---@type table<string, AddonMacroModule>
local offered = {}

-- Whether SPELLS_CHANGED is watched, for a hunter who does not know Call Pet yet.
local waitingForPet = false

---Makes the waiting modules' macros, now or once combat ends; every macro offered is for a pet,
---so a hunter without Call Pet gets them once it learns it.
function Addon:MakeOfferedMacros()
    if not self.KnowsSpell(self.CALL_PET) then
        if not waitingForPet then self:RegisterEvent("SPELLS_CHANGED", "MakeOfferedMacros") end
        waitingForPet = true
        return
    end
    if waitingForPet then self:UnregisterEvent("SPELLS_CHANGED") end
    waitingForPet = false
    self:OutOfCombat("macros", function()
        for name, module in pairs(offered) do
            offered[name] = nil
            MakeMacros(module)
        end
    end)
end

local function MakeOffered()
    Addon:MakeOfferedMacros()
end

---Makes a module's macros the first time for this character: now when the game has loaded the
---macros (a module switched on later), else once it has.
---@param module AddonMacroModule
function Addon:OfferMacros(module)
    if self.db.char.macrosMade[module.moduleName] then return end
    offered[module.moduleName] = module
    MacroManage:WhenLoaded(MakeOffered)
end

---@param text string
local function Say(text)
    Addon:Print(text)
end

---A box for a module's options with a button per macro, which makes the macro when it is not there
---and puts it on the mouse. The box has the text LibMacroManage gives its buttons, as the text of
---its switch names that; each button has the name of its macro.
---@param module AddonMacroModule
---@param order number
---@return table
function Addon:GetMacroButtons(module, order)
    ---@type table<string, table>
    local args = {}
    local box = { type = "group", inline = true, order = order, args = args }
    -- A button's own answer stands in for that of the page, which greys out while the module is off.
    local function Disabled()
        return not module:IsEnabled() or InCombatLockdown()
    end
    for i, macro in ipairs(module.macros) do
        local name, does = macro.options.name, macro.options.desc() --[[@as string?]]
        local button = macro:Option({ order = i, print = Say })
        box.name, button.name, button.disabled = button.name, name, Disabled
        if does then button.desc = does .. "\n\n" .. button.desc end
        args[name] = button
    end
    return box
end

---The switch between macros for all characters and for this one: LibMacroManage's own, texts included.
---@return table
function Addon:GetMacroOption()
    local option = MacroManage:GeneralOption(116)
    option.get = function()
        return self.db.profile.generalMacros --[[@as boolean]]
    end
    ---@param _ table AceConfig's info about the option
    ---@param general boolean
    option.set = function(_, general)
        self.db.profile.generalMacros = general
    end
    return option
end
