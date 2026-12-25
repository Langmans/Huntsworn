-- Aim Mark: on the game's swing timer for the ranged weapon, the last half second before an Auto
-- Shot, orange, red while the hunter moves. The simulated bar is 200 wide.

local BOW = 2504

---A logged-in hunter with a bow of `speed` seconds a shot, and the mark.
---@param speed number
---@param opts TestClientOptions?
---@return table client
---@return table? mark
local function hunter(speed, opts)
    opts = opts or {}
    opts.ranged = BOW
    local client = NewClient(opts)
    client.rangedSpeed = speed
    client:login()
    return client, client.Addon:GetModule("AimMark").mark
end

describe("Aim Mark", function()
    it("marks the last half second of the ranged swing timer, by the speed of each shot", function()
        local client, mark = hunter(2.5)
        assert.are.equal(40, mark.width)
        client:fire("PLAYER_SWING", 2, Enum.PlayerSwingType.Ranged)
        assert.are.equal(50, mark.width)
        client:fire("PLAYER_SWING", 1, Enum.PlayerSwingType.MainHand)
        assert.are.equal(50, mark.width, "a melee swing is not a shot")
        client:fire("PLAYER_SWING", 0.4, Enum.PlayerSwingType.Ranged)
        assert.are.equal(200, mark.width, "never more than the bar")
    end)

    it("turns red while the hunter moves", function()
        local client, mark = hunter(2.5)
        local still = mark.color
        client:fire("PLAYER_STARTED_MOVING")
        assert.are.same({ 1, 0.1, 0.1, 0.6 }, mark.color)
        client:fire("PLAYER_STOPPED_MOVING")
        assert.are.same(still, mark.color)
    end)

    it("waits for a shot without a ranged weapon at login", function()
        local client, mark = hunter(0)
        assert.is_nil(mark.width)
        client:fire("PLAYER_SWING", 2, Enum.PlayerSwingType.Ranged)
        assert.are.equal(50, mark.width)
    end)

    it("goes while the module is off, and is not there for another class", function()
        local client, mark = hunter(2.5)
        client.Addon:SetModuleOn("AimMark", false)
        assert.is_false(mark:IsShown())
        client.Addon:SetModuleOn("AimMark", true)
        assert.is_true(mark:IsShown())
        client, mark = hunter(2.5, { class = "MAGE" })
        client.Addon:SetModuleOn("AimMark", false)
        assert.is_nil(mark)
    end)

    it("is not there on a client without the game's swing timer", function()
        local client = hunter(2.5, { era = true })
        assert.is_false(client.Addon:GetModule("AimMark"):IsEnabled())
    end)
end)
