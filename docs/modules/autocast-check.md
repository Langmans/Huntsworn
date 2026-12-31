# Autocast Check

Growl or Cower on autocast, as fits what you are doing:

![On your own Growl is on and Cower off, in a dungeon group the other way round; a toast says what does not fit and which key sets it right](../images/modules/autocast-check.svg)

| When | Growl | Cower |
| --- | --- | --- |
| In a dungeon or raid group: the tank holds the mobs | off | on |
| Anywhere else: your pet holds the mobs | on | off |
| You pressed **HuntswornKite** (kiting: the mob is on you) | off | on |
| You pressed **HuntswornGrowl** (stop kiting, or your pet tanks the group) | on | off |

Your choice holds until you enter or leave a dungeon group. A toast shows when
something stops fitting (you zone into a dungeon with Growl on, summon a pet
with Cower on) and goes away by itself once it fits again. When combat starts,
whatever is still wrong toasts again. Growl and Cower are seen whether they are
on the pet bar or only in the pet's spellbook. It plays your pet's call (the
raid warning for a pet without one), or nothing.

The game lets only a macro or a button you press change autocast, so:

- **One key sets it right**: Esc > Options > Keybindings > AddOns > Huntsworn >
  "Autocast Check: set Growl and Cower as fits", or the **HuntswornAutocast**
  macro. The toast says which to press.
- **HuntswornKite** puts Cower on and Growl off, and casts Distracting Shot.
- **HuntswornGrowl** puts Growl on and Cower off.

Huntsworn makes the three macros for each hunter the first time (`/macro`).
Deleted ones stay gone. The module's page has a button for each, which puts the
macro on your mouse for your action bar and makes it again when it is gone;
**Macros for all characters** on Huntsworn's page makes them general ones. The page also has which of Growl and Cower are watched, the combat
reminder, the sound, and a button for an example toast. On other classes it
does nothing.

## Options

![The options of Huntsworn: Autocast Check: Watch Growl; Watch Cower; Cower on while learning it from your pet; Remind me when combat starts; At most every (minutes); Sound; Show a toast; HuntswornKite; HuntswornGrowl; HuntswornAutocast; Reset](../images/options/autocast-check.svg)
