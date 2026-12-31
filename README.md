# Huntsworn

[![CI](https://github.com/Langmans/Huntsworn/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Huntsworn/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Langmans/Huntsworn?include_prereleases)](https://github.com/Langmans/Huntsworn/releases)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
![Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20%2811509%29-c79c6e)
![Ace3](https://img.shields.io/badge/Ace3-yes-blue)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](https://github.com/Langmans/Huntsworn/blob/main/LICENSE)

What a hunter keeps an eye on, in one addon: your pet's health, food and
abilities, the beasts that teach new ones, your ammo, your aspect, and the
moment of your next shot. Each part is a module that can be turned on or off on
its own, in the game's settings window under **AddOns → Huntsworn**.

> [!NOTE]
> **Inspiration:** hunter addons I wrote one at a time, now in one. The feeding emotes are there
> because I missed the funny ones from Fizzwidget's Feed-O-Matic, back in 2006. The pet ability
> toast came from not wanting to watch chat to see whether my pet had learned Claw rank 2.

![Huntsworn's eleven modules, each switched on or off on its own: Autocast Check, Care Button, Ability Learned, Feed Emotes, Feeding, Ammo, Data Broker, Pet Journal, Beast Map, Aspect Check and Aim Mark, and which clients run them](docs/images/modules.svg)

## Clients

| Client | What runs |
|---|---|
| WoW: Forever, Classic Era (Season of Discovery, Hardcore), Burning Crusade Classic | every module, with beast, trainer, ammo vendor and (Classic Era, Burning Crusade) food data of its own |
| Mists of Pandaria Classic, retail, and any other | Care Button, Autocast Check, Pet Journal, Data Broker: the game has no pet happiness, training points or ammo any more |

The releases are for WoW: Forever and Classic Era. The other clients have a `.toc` in this
repository, but Huntsworn has not been tried in the game there.

A module whose part of the game the client lacks stays off and is left off the
settings page. The beasts that teach pet abilities, and on Classic Era and Burning Crusade
what a pet eats, come from
[LibTameable-1.0](https://github.com/Langmans/LibTameable-1.0) (GPL-3.0; for
those two clients from the CMaNGOS databases).

## Use

- `/huntsworn` opens or closes Huntsworn's window: Pets and Stable (the Pet
  Journal), Abilities, Beasts and Families (Beast Map). Also from the data broker,
  its minimap button, or a key binding (Esc > Options > Keybindings > AddOns
  > Huntsworn). It takes the look of your button skin (Huntsworn's own, ElvUI or
  EllesmereUI); drag it to move it.
- With [OAP Debug](https://www.curseforge.com/wow/addons/oap-debug)
  installed, Huntsworn sends it what it does: its messages with their details,
  its chat lines, counts and timings, and its Lua errors under its own name.
  How much is the "OAP Debug" setting on Huntsworn's page.
- `/huntsworn config` opens the settings page: a switch per module, and the
  toast's settings. Each module with settings has a page of its own below it.
- `/huntsworn help` lists the commands the modules offer. Commands exist for what
  a macro needs; everything else is in the window or on the settings page.
- **Profiles** (a page under Huntsworn): every character uses the `Default`
  profile until you pick another. The module switches are part of the
  profile, so a profile can, for instance, turn a module off on one character
  only.
- **The toast**: modules tell you things with a toast. Drag it to move it,
  right-click to close it, hover over it to keep it up. On Huntsworn's page you
  choose how long it stays, how big it is, and its look: a small **card** near
  the top, or a large **splash** in the middle. Every kind of toast (such as
  Autocast Check's) can have a look of its own; other addons can add looks.
  With EllesmereUI or ElvUI loaded, both also come in that UI's look (its
  font, border and theme colour; with Eltruism's or WindTools' shadows on, that shadow too).
  Or as the game's raid warning: one line of
  big text in the middle of the screen.

## Modules

Each has a page of its own:

| Module | What it does |
|---|---|
| [Autocast Check](docs/modules/autocast-check.md) | Growl or Cower on autocast, as fits where you are; a key sets it right |
| [Care Button](docs/modules/care-button.md) | one key that mends, revives or calls your pet |
| [Ability Learned](docs/modules/ability-learned.md) | a toast when you learn a pet ability, with its history; training points and loyalty |
| [Feed Emotes](docs/modules/feed-emotes.md) | a random emote when you feed your pet; off until you switch it on |
| [Feeding](docs/modules/feeding.md) | a button that feeds the best food from your bags |
| [Ammo](docs/modules/ammo.md) | your ammo count, how long it lasts, and buying more |
| [Aspect Check](docs/modules/aspect-check.md) | a warning before a mob dazes you in Cheetah or Pack |
| [Aim Mark](docs/modules/aim-mark.md) | when to stand still for your Auto Shot, on the game's own swing timer; Forever |
| [Data Broker](docs/modules/data-broker.md) | your pet in Titan Panel, ElvUI's datatexts and on the minimap |
| [Pet Journal](docs/modules/pet-journal.md) | a page for every pet you had |
| [Beast Map](docs/modules/beast-map.md) | which beast teaches what, on the map and in a list, and the hunt for it |

## For developers

How Huntsworn is built, how to add to it, and how other addons can hook into it:

1. [Layout](https://github.com/Langmans/Huntsworn/blob/main/docs/01-layout.md):
   what each file and folder is.
2. [Modules](https://github.com/Langmans/Huntsworn/blob/main/docs/02-modules.md):
   writing a module, and the rules the core relies on.
3. [What the core offers modules](https://github.com/Langmans/Huntsworn/blob/main/docs/03-core-for-modules.md):
   toast, macros, pet helpers, chat, combat, key bindings, the beast data.
4. [Hooking into Huntsworn](https://github.com/Langmans/Huntsworn/blob/main/docs/04-hooking.md):
   the messages other addons (and Huntsworn's own modules) listen to through
   `Huntsworn:Listen`, a flowchart of who sends what, an example addon
   and [their types](https://github.com/Langmans/Huntsworn/blob/main/docs/AddonMessages.lua)
   for a language server.
5. [Renaming](https://github.com/Langmans/Huntsworn/blob/main/docs/05-renaming.md):
   what follows the folder's name, and what to change by hand.
6. [Libraries](https://github.com/Langmans/Huntsworn/blob/main/docs/06-libraries.md):
   Ace3, LibSink, LibCheers, LibGoThere and the rest, pinned through `.pkgmeta`.
7. [Development](https://github.com/Langmans/Huntsworn/blob/main/docs/07-development.md):
   tests, lint, coverage, and screenshots while testing in game.
8. [CI and releases](https://github.com/Langmans/Huntsworn/blob/main/docs/08-ci-and-releases.md):
   the workflows, the packager, and playing the repository's copy.
9. [Button skins](https://github.com/Langmans/Huntsworn/blob/main/docs/09-button-skins.md):
   Huntsworn's buttons and lists in your own look; Masque, ElvUI, EllesmereUI.

## License

GPL-3.0-or-later, see [LICENSE](https://github.com/Langmans/Huntsworn/blob/main/LICENSE), as the pet data of LibTameable-1.0 is. The libraries it
brings keep [their own](https://github.com/Langmans/Huntsworn/blob/main/Licenses/README.md),
and the feeding emotes from Feed-O-Matic remain the work of
[their authors](https://github.com/Langmans/Huntsworn/blob/main/Licenses/README.md#not-a-library).
