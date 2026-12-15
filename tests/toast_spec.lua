-- Huntsworn's toasts: what the core adds to LibCheers-1.0, which queues, times and draws them and has
-- specs of its own for that.

---A logged-in client without a pet, so no module toasts by itself.
---@param opts TestClientOptions?
local function quiet(opts)
    opts = opts or {}
    opts.noPet = true
    return NewClient(opts):login()
end

describe("the toast", function()
    local client, Addon

    before_each(function()
        client = quiet()
        Addon = client.Addon
    end)

    it("shows through LibCheers, with Huntsworn's saved settings", function()
        Addon.db.profile.toast.scale = 1.5
        Addon:ShowToast({ key = "M:a", title = "Title", text = "Text" })
        assert.are.equal("Title", client:toastTitle())
        assert.are.equal("Text", client:toast().Text.text)
        assert.are.equal(1.5, client:toast().scale)
        assert.are.same({ 1, 0.62, 0.18, 1 }, client:toast().Accent.color, "Huntsworn's amber")
    end)

    it("follows a change of profile", function()
        Addon.db:SetProfile("Other")
        Addon.db.profile.toast.skin = "splash"
        Addon:ShowToast({ key = "M:a", source = "Module", title = "Title" })
        assert.are.equal("Module", client:toast().Source.text)
    end)

    it("is told as HUNTSWORN_TOAST before it shows, so a listener can change it", function()
        local module
        Addon:Listen({}, "HUNTSWORN_TOAST", function(_, event)
            module = event.module
            event.toast.title = "Changed"
        end)
        Addon:ShowToast({ key = "M:a", title = "Title" })
        assert.are.equal("M", module)
        assert.are.equal("Changed", client:toastTitle())
    end)

    it("shows one key only once, and tells of it once", function()
        local told = 0
        Addon:Listen({}, "HUNTSWORN_TOAST", function()
            told = told + 1
        end)
        for _, key in ipairs({ "M:a", "M:b", "M:a", "M:b" }) do
            Addon:ShowToast({ key = key, title = key })
        end
        assert.are.equal(2, told)
        client:animate(8)
        assert.are.equal("M:b", client:toastTitle())
        client:animate(8)
        assert.is_nil(client:toastTitle(), "no second a or b")
    end)

    it("goes away once solved, and all of a module's with the module", function()
        for _, key in ipairs({ "M:a", "M:b", "Other:c", "M:d" }) do
            Addon:ShowToast({ key = key, title = key })
        end
        Addon:DropToast("M:a")
        client:animate(0.5)
        assert.are.equal("M:b", client:toastTitle())
        Addon:DropToasts("M:")
        client:animate(0.5)
        assert.are.equal("Other:c", client:toastTitle())
        client:animate(8)
        assert.is_nil(client:toastTitle(), "M:d never came")
    end)

    it("takes a look another addon registers on Huntsworn", function()
        local shown
        local addon = LibStub("AceAddon-3.0"):GetAddon("Huntsworn")
        addon:RegisterToastSkin("mine", {
            name = "Mine",
            instant = true,
            Show = function(_, info)
                shown = info.title
            end,
        })
        Addon.db.profile.toast.skin = "mine"
        Addon:ShowToast({ key = "M:a", title = "Title" })
        assert.are.equal("Title", shown)
        assert.are.equal("Mine", Addon:GetToastOptions().args.skin.values.mine)
    end)
end)

describe("the toast settings", function()
    local client, Addon, args

    before_each(function()
        client = quiet()
        Addon = client.Addon
        args = Addon:GetOptionsTable().args.modules.args.toast.args
    end)

    it("set how long it stays and its size", function()
        args.duration.set({}, 9)
        args.scale.set({}, 1.25)
        assert.are.equal(9, args.duration.get())
        assert.are.equal(1.25, args.scale.get())
        assert.are.equal(9, Addon.db.profile.toast.duration)
        assert.are.equal(1.25, Addon.db.profile.toast.scale)
    end)

    it("reset its spot and show an example", function()
        Addon.db.profile.toast.pos = { "TOP", "TOP", 0, 0 }
        args.reset.func()
        assert.is_nil(Addon.db.profile.toast.pos)
        args.test.func()
        assert.are.equal("This is a toast", client:toastTitle())
    end)
end)

describe("the look choice", function()
    local client, Addon, args

    before_each(function()
        client = quiet()
        Addon = client.Addon
        args = Addon:GetOptionsTable().args.modules.args.toast.args
    end)

    it("offers every look that can draw, the card chosen at first", function()
        assert.are.same({
            card = "Card: small, near the top",
            splash = "Splash: large, in the middle",
            libsink = "Floating text and more (LibSink)",
            raidwarning = "Raid warning: big text in the middle",
        }, args.skin.values)
        assert.are.equal("card", args.skin.get())
        args.skin.set({}, "splash")
        assert.are.equal("splash", Addon.db.profile.toast.skin)
    end)

    it("names the looks as LibCheers does, in the client's language", function()
        local Cheers = LibStub("LibCheers-1.0")
        for id, name in pairs(args.skin.values) do
            assert.are.equal(Cheers.skins[id].name, name)
        end
    end)

    it("offers another addon's look while that addon is loaded, the card staying the choice", function()
        for opt, names in pairs({
            elvui = { elvui = "ElvUI", elvuisplash = "ElvUI (splash)" },
            ellesmere = { ellesmere = "EllesmereUI", ellesmeresplash = "EllesmereUI (splash)" },
        }) do
            local skin = quiet({ [opt] = true }).Addon:GetToastOptions().args.skin
            for id, name in pairs(names) do
                assert.are.equal(name, skin.values[id])
            end
            assert.are.equal("card", skin.get())
        end
    end)

    it("has a choice per kind of toast, the same as every toast by default", function()
        local kind = args["skin:AutocastCheck:problem"]
        assert.are.equal("Autocast Check: autocast does not fit", kind.name)
        assert.are.equal("Same as all toasts", kind.values.same)
        assert.are.equal("same", kind.get())
        kind.set({}, "splash")
        assert.are.equal("splash", Addon.db.profile.toast.skins["AutocastCheck:problem"])
        assert.are.equal("splash", kind.get())
        kind.set({}, "same")
        assert.are.equal("same", kind.get())
        assert.are.equal("card", Addon.toasts:SkinFor("AutocastCheck:problem"))
    end)

    it("starts a kind on the look its module gives it, which the player can set back to all", function()
        local function modules(K)
            local m = K:NewModule("Aardvark")
            m.toastTypes = { big = "big news", small = "small news" }
            m.toastSkins = { big = "splash" }
        end
        local client2 = quiet({ modules = modules })
        local K = client2.Addon
        local all = K:GetOptionsTable().args.modules.args.toast.args
        assert.are.equal("splash", K.toasts:SkinFor("Aardvark:big"))
        assert.are.equal("splash", all["skin:Aardvark:big"].get())
        assert.are.equal("card", K.toasts:SkinFor("Aardvark:small"))
        all["skin:Aardvark:big"].set({}, "same")
        assert.are.equal("card", K.toasts:SkinFor("Aardvark:big"))
        client2:logout()
        local relogged = quiet({ saved = Saved(), modules = modules })
        assert.are.equal("card", relogged.Addon.toasts:SkinFor("Aardvark:big"), "the choice is kept")
    end)

    it("lists the kinds of every module in order", function()
        local client2 = quiet({
            modules = function(K)
                local m = K:NewModule("Aardvark")
                m.toastTypes = { b = "second", a = "first" }
            end,
        })
        local all = client2.Addon:GetOptionsTable().args.modules.args.toast.args
        assert.are.equal("Aardvark: first", all["skin:Aardvark:a"].name)
        assert.is_true(all["skin:Aardvark:a"].order < all["skin:Aardvark:b"].order)
        assert.is_true(all["skin:Aardvark:b"].order < all["skin:AutocastCheck:problem"].order)
    end)

    it("draws AutocastCheck's toasts with the splash when chosen", function()
        local hunter = NewClient():login()
        hunter.Addon.db.profile.toast.skins["AutocastCheck:problem"] = "splash"
        hunter:autocast(GROWL, false)
        assert.are.equal("Autocast Check", hunter:toast().Source.text)
        assert.are.equal("Growl is not on autocast", hunter:toastTitle())
    end)

    it("has LibSink's output choice, kept in the profile", function()
        Addon.db.profile.toast.skin = "libsink"
        local output = args.libsink
        assert.are.equal("group", output.type)
        output.set({ "libsink", "ChatFrame" }, true)
        assert.are.equal("ChatFrame", Addon.db.profile.toast.sink.sink20OutputSink)
        Addon:ShowToast({ key = "a", title = "To chat" })
        assert.is_true(client:printedContains("To chat"))
        assert.are.equal(0, #client.combatText)
    end)
end)
