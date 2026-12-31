# Changelog

## Unreleased

The first release, for WoW: Forever and Classic Era (Season of Discovery and Hardcore too). Every part is a module with
a switch and a page of its own in the settings, and a Reset button that puts its settings back to how they were at
first.

The macros below have a button on their module's page that puts them on your mouse, for your action bar. You choose
whether they are for all characters or for this one, and lines you add to them stay.

### Your pet

**Care Button**

- One key, or the HuntswornCare macro, that casts Mend Pet, Revive Pet or Call Pet, whichever your pet needs. It
  remembers a dead pet, also once the body is gone.
- The button is on screen too, beside the pet's portrait, and shows what a click casts. Alt-click opens Beast Training
  while the pet has training points to spend.
- Toasts when your pet dies or runs low, and when a fight starts without it or with it on Passive.
- A low health marker beside the pet frame, which also works while the game hides the pet's health from addons.

**Feeding**

- A button beside the pet frame while your pet is not happy. A click feeds it the cheapest food that makes it happy; food
  that makes you Well Fed comes last. Right-click to pick another.
- Toasts when your pet becomes content or unhappy, and when the last food it eats is gone.
- At a vendor it buys food your pet eats, up to 20 in your bags. You set the number, or switch it off.

**Autocast Check**

- Cower on autocast in a dungeon group, Growl anywhere else. A toast says so when it does not fit, and one key or the
  HuntswornAutocast macro sets it right.
- The HuntswornKite macro puts Cower on and casts Distracting Shot, HuntswornGrowl puts Growl back.
- While your pet has a rank of Cower you still have to learn, it wants Cower on beside Growl.

**Feed Emotes** (off at first: others see the emotes)

- A random /emote each time you feed your pet, to suit its family, its food and whether it is male or female.
- Lines in English, German, Spanish, French, Korean and Russian. Add your own, with conditions if you like, and untick
  what you do not want said.

### What your pet can learn

**Ability Learned**

- A toast when you learn a pet ability from a tamed beast, with a history per character of what you learned and from
  which beast.
- When you summon a pet, a line in chat says what it can still teach you.
- Toasts when your pet gains training points, with the reason, and when its loyalty drops.

**Beast Map**

- With HandyNotes: a pin on the map for every beast you can tame now that teaches a rank you lack, with the ability's
  icon. Beasts in a dungeon have their pin at its entrance. Pet trainers and stable masters have pins too.
- A click on a pin shows you the way, with Shortest Path Forever, PathLab, Move Fast, TomTom, the game's own map pin or a
  link. You choose which.
- A toast at a level-up for the ranks that came in reach, and one when a rare beast that teaches you something is near.
- Hunt a beast: a key or a button on screen targets and marks it, and Shift casts Tame Beast. The hunt ends once you have
  tamed a beast that teaches the rank.
- The tooltip of a beast says which ranks it teaches, and the tooltip of a pet ability where to learn it. Beasts that do
  not attack at the usual speed of 2.0 have theirs beside their level.
- In Huntsworn's window: **Abilities**, every rank with the nearest beast that teaches it; **Beasts**, every teaching
  beast to filter and sort, each with a card, its model and a map; **Families**, by family or by role, with what they
  eat and learn.

**Pet Journal**

- A page for every pet you had: where and when you tamed it, its level and loyalty, what it eats, your time together, its
  deaths and its abilities.
- In Huntsworn's window: **Pets**, a card per pet with its model and what it could still teach you, and which abilities to
  train with its free points; **Stable**, your pets side by side.

### Your shots and your aspect

**Ammo**

- Your ammo count for Titan Panel, ElvUI's datatexts and the like, with a toast when it runs low. Both say how long it
  lasts at the pace of your fight.
- A click shows the way to the nearest vendor that sells your kind.
- At a vendor it buys the best ammo for your level until your quiver or ammo pouch is full. Never worse than what you
  shoot now, and never ammo that costs reputation or tokens.

**Aspect Check**

- A toast when a mob is about to hit you in Aspect of the Cheetah or the Pack. In the Pack it watches over your party too.
- A toast when a fight starts without an aspect.
- A macro for Aspect of the Hawk in combat and Aspect of the Cheetah out of it.

**Aim Mark** (Forever)

- The last half second before each Auto Shot, when you must stand still, marked on the game's own swing timer. Red while
  you move.

### Huntsworn itself

- `/huntsworn` or `/hs` opens the window, `/huntsworn config` the settings, `/huntsworn help` lists the commands. The
  window also opens with a key, from the minimap button, or from Titan Panel and ElvUI's datatexts, which show your
  pet's name, happiness and free training points.
- Toasts as a small card or a large splash, as the game's raid warning, or through LibSink to chat and other addons. Look,
  size and duration are up to you, and each kind of toast can have its own look.
- Native in ElvUI and EllesmereUI: the window, the buttons and the toasts take their look, no skin needed. Masque works for
  the buttons, and LS: Toasts can show the toasts.
- In English, German, French, Spanish, Russian and Korean. Better words for one of them are welcome on
  [GitHub](https://github.com/Langmans/Huntsworn/issues).
- Profiles, so that each character can have its own modules.
- For addon authors: messages to listen to, looks for toasts and skins for buttons. See
  [Hooking into Huntsworn](https://github.com/Langmans/Huntsworn/blob/main/docs/04-hooking.md).
