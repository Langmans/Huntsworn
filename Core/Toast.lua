local _, ns = ...

-- The toast every module shows, through LibCheers-1.0: it queues, times and draws them, in the look
-- the player picks (docs\05-toast-skins.md). Huntsworn adds its saved settings, HUNTSWORN_TOAST and
-- the kinds of toast its modules have.

---@type Addon
local Addon = ns

local Cheers = LibStub("LibCheers-1.0") --[[@as LibCheers]]

---The toast's settings in the profile in use.
---@return AddonToastSettings
function Addon:ToastSettings()
    return self.db.profile.toast --[[@as AddonToastSettings]]
end

---Huntsworn's toaster: its door to LibCheers.
Addon.toasts = Cheers:NewToaster(Addon.NAME, function()
    return Addon:ToastSettings()
end)

---Shows a toast now, or after the one that is up. A key whose toast is up or waiting gets no
---second one. Sends HUNTSWORN_TOAST ({ module, toast }) first, so a listener may still change the
---toast (docs\04-hooking.md); the module is the part of the key before the colon.
---@param info AddonToastInfo
function Addon:ShowToast(info)
    if self.toasts:Has(info.key) then return end
    self:SendMessage(Addon.messages.toast, { module = info.key:match("^([^:]+):"), toast = info })
    self.toasts:Show(info --[[@as LibCheersToast]])
end

---Takes away the toast for `key`: it fades out if it is up, and is dropped if it is waiting.
---@param key string
function Addon:DropToast(key)
    self.toasts:Drop(key)
end

---Takes away every toast whose key starts with `prefix` (a module's name and a colon).
---@param prefix string
function Addon:DropToasts(prefix)
    self.toasts:DropAll(prefix)
end

---Adds a look, for an addon that has Huntsworn at hand and not LibCheers; it is LibCheers' own
---RegisterSkin, so every addon using the library gets the look.
---@param id string kept in the saved settings; a short lowercase word
---@param skin LibCheersSkin
function Addon:RegisterToastSkin(id, skin)
    Cheers:RegisterSkin(id, skin)
end

---The kinds of toast the modules show, as "<Module>:<type>" with their names, for the skin
---choice; from each module's toastTypes.
---@return table<string, string>
function Addon:ToastTypes()
    ---@type table<string, string>
    local kinds = {}
    for name, module in pairs(self.modules) do
        for kind, label in pairs(module.toastTypes or {}) do
            kinds[name .. ":" .. kind] = (module.title or name) .. ": " .. label
        end
    end
    return kinds
end
