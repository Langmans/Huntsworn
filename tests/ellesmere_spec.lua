-- EllesmereUI's look on Huntsworn's buttons and lists, only when EllesmereUI is loaded. Its look on a
-- toast is LibCheers-1.0's.

---The borders EllesmereUI made around `frame`, as { frame, r, g, b, a }.
---@param client table
---@param frame table
---@return table[]
local function bordersOf(client, frame)
    local found = {}
    for _, border in ipairs(client.eui.borders) do
        if border[1] == frame then found[#found + 1] = border end
    end
    return found
end

describe("with EllesmereUI, Feeding's button and food list", function()
    it("have its border, the button's coloured by happiness, beside its pet frame", function()
        local client = NewClient({ ellesmere = true }):login():stock(12037, 2):setHappiness(2)
        local button = _G.HuntswornFeedButton
        assert.are.same({ { button, 1, 1, 0, 1 } }, bordersOf(client, button), "content: yellow")
        assert.are.equal(EllesmereUIUnitFrames_Pet, select(2, button:GetPoint()))
        rawget(button, "foodlist")(button)
        assert.are.equal(1, #bordersOf(client, _G.HuntswornFeedList))
        assert.are.equal("Fonts\\Expressway.ttf", _G.HuntswornFeedChoice1.label.font[1])
    end)

    it("keep Huntsworn's own look without its border helper", function()
        local client = NewClient({ ellesmere = { MakeBorder = false } }):login():setHappiness(2)
        assert.are.same({}, client.eui.borders)
        assert.is_true(_G.HuntswornFeedButton:IsShown())
    end)
end)
