# Beast Map

With [HandyNotes](https://www.curseforge.com/wow/addons/handynotes): a pin on
the world map and the minimap for every beast that can teach your hunter a pet
ability rank, with that ability's icon. Hover a pin for the beast's level
(rare, elite) and the ranks it teaches, green for the ones you lack; click it
to go there, through the route or waypoint addon you have (Shortest Path
Forever, PathLab, Move Fast, TomTom, the game's own map pin, or a map pin link
in chat). "Route addon" on Huntsworn's page is which one.

- By default only beasts you can tame now (at most your level) that teach a
  rank above the highest you know. What you know comes from Ability Learned:
  the learns it saw and the Beast Training window, so open that once.
- Switches on the module's page, also under HandyNotes' plugins: a missing
  lower rank too (Claw 2 when you know Claw 1, 3 and 4: it suits a young pet
  and costs fewer points), every beast in reach whatever it teaches, beasts
  above your level. Until you know Tame Beast no beast gets a pin (a switch
  too); trainers and stable masters do.
- **The tame key** (Esc > Options > Keybindings > AddOns > Huntsworn > "Beast
  Map: target and mark the beast to tame"; on a bar: a macro with
  `/click HuntswornTameButton`) targets the beast the rare alarm named, or whose
  pin you clicked, and puts a skull on it; with Shift it casts Tame Beast.
- **The hunt**: pick the beast you mean to tame for a rank, with a rank's
  button in the Abilities tab or a click on the beast's pin. Huntsworn shows the
  way there, gives it to the tame key, and marks the areas it lives in on the
  world map and the minimap. The hunt ends once you know the rank, or
  already when you tame a beast that teaches it (the hunted one or another;
  a switch, on by default), or with the button again, a right-click on the
  tame button or `/huntsworn hunt stop`.
- **Pet trainers and stable masters** of your faction get a pin too (Beast
  Training's and Call Pet's icons), each kind with its own switch.
- **In Huntsworn's window**, also without HandyNotes: the Abilities tab lists
  every ability beasts teach and how many ranks you know; per rank the
  nearest beast that teaches it (in a straight line, across zone borders; the
  five nearest by travel time with a route addon), a button that starts the
  hunt for it, and every teacher in its tooltip; a click on the rank unfolds
  it to every beast that teaches it, each with its own hunt button (scroll
  with the mouse wheel). The Beasts tab lists every beast that teaches a
  rank, by level, with its family, levels, the ranks it teaches (green new,
  yellow skipped, grey known), its attack speed when not 2.0 and a button
  that shows the way there; filter by name, ability, family, diet, zone (or
  the one you are in), what you have already or not yet, in reach and rares.
  Click a column head to sort by it (Beast, Family, Level, Distance in a
  straight line, attack Speed), again for the other way round. The filters
  and the order stay as
  you left them. Click a beast for its card: its model,
  what it teaches, and the map of its zone with a dot where it spawns (click
  a dot to go there), plus a Hunt button. The Families tab shows
  per family its specialization, diet, what it can learn and where to tame
  one. Its list goes by family or by role (on Classic the damage families
  first by their damage bonus, the tanks by armor and health), with a Rares
  item per group when "Rares" is ticked: that group's rare beasts, nearest
  first. On Classic the roles are named Offense, Defense and General, or
  Ferocity, Tenacity and Cunning with that switch on the Beast Map page.

  ![The Abilities tab: per pet ability how many ranks you know, whether a beast at your level teaches the next one now, the pet level it needs, its nearest teacher and how far that is](../images/abilities-tab.svg)
- **Rare alarm**, also without HandyNotes: a toast with the raid warning
  sound when a rare beast that teaches a rank you lack comes in sight (on the
  minimap, as a nameplate, your target or under the mouse), once per spawn.
- **On a beast's tooltip**, also without HandyNotes: a line per rank it
  teaches, green when you lack it, yellow for a lower rank you never
  learned, grey when you know it. On Classic Era any tameable beast's
  attack speed where it is not the usual 2.0 ("Attack speed 1.7"): a tamed
  beast keeps it.
- **On a pet ability's tooltip** (the pet's spellbook, the pet bar, Beast
  Training): the pet level it needs, its training points once Beast Training
  showed them, the families that learn it, and whether you know the rank; if
  not, the three nearest beasts that teach it and how many more do.
- **A round button** in the world map's top-right corner, in one row with
  the map buttons of other addons, shows or hides the pins (greyed while
  they are off). The button itself can be switched off on
  the page.
- **At a level-up**, also without HandyNotes: a toast when the new level
  brings a beast in reach that teaches a rank you lack and no lower beast
  taught ("Now in reach: Charge (Rank 1)", "Cave Boar in Wailing Caverns
  teaches it"), several ranks in one toast. It has its own switch, and one
  to say it in chat too.
- The ranks and the beasts that teach them come from LibTameable-1.0: on WoW:
  Forever 106 ranks and 409 beasts, on Classic Era 59 and 302, on Burning
  Crusade 97 and 357. Beast names come from
  your game, in its language, once it knows the beast; English before that.
  Beasts in a dungeon share one pin at its entrance; hover it for which
  beasts are inside.

## Options

![The options of Huntsworn: Beast Map: Show the pins; Button on the world map; Only beasts that teach a rank I lack; Also a missing lower rank; Also beasts above my level; No beasts before I can tame; Pet trainers; Stable masters; Toast at a level-up; Also in chat; Say on a beast's tooltip what it teaches; Say on a pet ability's tooltip where to learn it; and more](../images/options/beast-map.svg)
