local _, ns = ...

-- Huntsworn's buttons and lists in EllesmereUI's look: its global font, outline and shadow, and its
-- 1-pixel border, drawn by EllesmereUI so it stays pixel-perfect at any UI scale, on a dark panel.
-- The toast in its look is LibCheers'. Only when EllesmereUI is loaded, with its border helper; it
-- is in Huntsworn's OptionalDeps, so it loads first, and this file loads before the modules, so its
-- button skins are there when they style their buttons.

local EUI = EllesmereUI --[[@as EllesmereUIApi]]
if type(EUI) ~= "table" or not EUI.MakeBorder then return end
local MakeBorder = EUI.MakeBorder --[[@as fun(parent: Frame, r: number, g: number, b: number, a: number): EllesmereUIBorder]]

---@type Addon
local Addon = ns

---Its global font (no module key), outline and shadow.
---@param text FontString
---@param size number
local function Font(text, size)
    text:SetFont(EUI.GetFontPath(), size, EUI.GetFontOutlineFlag())
    if EUI.PrimeFontShadow then EUI.PrimeFontShadow(text, EUI.GetFontUseShadow()) end
end

---Trims an icon's edges, as EllesmereUI's action buttons do.
---@param icon Texture
local function CropIcon(icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

---A button: its 1-pixel border, to colour, and a trimmed icon.
---@param button Button
---@param parts AddonButtonParts
---@return fun(r: number, g: number, b: number)
local function StyleButton(button, parts)
    Addon:CropIcon(parts.icon, CropIcon)
    local border = MakeBorder(button, 0, 0, 0, 1)
    ---@param r number
    ---@param g number
    ---@param b number
    local function SetColor(r, g, b)
        border:SetColor(r, g, b, 1)
    end
    return SetColor
end

---A list of buttons: the dark panel with the border.
---@param frame Frame
local function StyleHolder(frame)
    local panel = frame:CreateTexture(nil, "BACKGROUND")
    panel:SetAllPoints()
    panel:SetColorTexture(0.06, 0.06, 0.08, 0.85)
    MakeBorder(frame, 0, 0, 0, 1)
end

-- Between ElvUI (20) and Huntsworn's own (0): a player with both chose ElvUI's buttons on purpose.
Addon:RegisterButtonSkin("ellesmere", { name = "EllesmereUI", priority = 10, Style = StyleButton })
Addon:RegisterButtonHolderSkin(
    "ellesmere",
    { name = "EllesmereUI", priority = 10, Style = StyleHolder, Font = Font, CropIcon = CropIcon }
)
