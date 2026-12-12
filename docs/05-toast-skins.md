# Toast skins

[LibCheers-1.0](https://github.com/Langmans/LibCheers-1.0) queues, times and
draws Huntsworn's toasts; it is embedded like Huntsworn's other libraries
([06-libraries.md](06-libraries.md)). `Core\Toast.lua` adds what is Huntsworn's:

- `Huntsworn.toasts`, its toaster, with the settings in `profile.toast`
  (`AddonToastSettings`);
- `Huntsworn:ShowToast(info)`, which sends `HUNTSWORN_TOAST` before the toast
  shows or waits, `DropToast(key)` and `DropToasts(prefix)`;
- the kinds of toast the modules have (`toastTypes`), each with a look of its
  own when the player picks one on Huntsworn's page.

The looks are the library's: the card, the splash, the raid warning, and those
for ElvUI, EllesmereUI, LibSink and LS: Toasts, which are offered while that addon
is loaded. Huntsworn starts on the card. A saved choice whose skin is gone gives
the library's default.

## A look of your own

Register it with LibCheers, and every addon that uses the library offers it. Its
[docs](https://github.com/Langmans/LibCheers-1.0/blob/main/docs/02-skins.md) say how
a skin draws, hands a toast on, or restyles the card and the splash:

```lua
local Cheers = LibStub("LibCheers-1.0", true)
if Cheers then
    local skin = Cheers:NewFrameSkin("My look")
    -- add skin:Show(info, settings, toaster) and skin:Update(intro, fade, left)
    Cheers:RegisterSkin("mylook", skin)
end
```

`Huntsworn:RegisterToastSkin(id, skin)` does the same, for an addon that already
has Huntsworn at hand.

To change a toast rather than draw it, listen to `HUNTSWORN_TOAST`
([04-hooking.md](04-hooking.md)).
