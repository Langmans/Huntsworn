# Care Button

One key for your pet: **Mend Pet** while it lives, **Revive Pet** when it is
dead, **Call Pet** when it is not out. The usual macro for this,
`/cast [mod:shift][@pet,dead] Revive Pet; [@pet,nodead] Mend Pet; Call Pet`,
has one hole: once a dead pet's body is gone, the game no longer sees a dead
pet and the macro picks Call Pet. The button remembers that the pet died, in
combat too and across a relog, and casts Revive Pet until the pet lives again.
Shift still forces Revive Pet and Ctrl Call Pet.

![One key: Mend Pet while your pet lives, Revive Pet when it is dead, Call Pet when it is not out; and a toast when your pet dies](../images/modules/care-button.svg)

- Press it with the key binding (Esc > Options > Keybindings > AddOns >
  Huntsworn > "Care Button: mend, revive or call pet"), with the **HuntswornCare**
  macro Huntsworn makes for each hunter the first time, or click it **on
  screen**: below your pet's portrait, showing what a click casts now (green
  Mend Pet, red Revive Pet, yellow Call Pet), in your button skin's look.
  Shift-drag to move it; the page hides it or puts it back. The macro's cast line
  follows the button (outside combat); lines you add to it stay, and so does what you put behind `#showtooltip`.
- It also learns from failed casts: Call Pet failing (or "Your pet is dead")
  means the pet is dead; Revive Pet failing at once means there is none to
  revive. In combat the button cannot switch: the toast says to hold Shift,
  and it switches when combat ends.
- Toasts when your pet **dies** (and again at the pull while it is still
  dead), when **combat starts without a pet** or **with your pet on Passive**
  (it will not attack; the toast goes once you change its stance), and when
  its **health drops** to a set line (40% by default, 0 for never). Each kind can have a look of
  its own on Huntsworn's page; each goes away once solved. They play your pet's
  own death sound, wound cry or attack call, the raid warning, or nothing.
- **Low health marker**: Mend Pet's icon lights up left of your pet's
  portrait while its health is below that line. WoW: Forever may hide your
  pet's health from addons in combat, so the toast cannot tell then; the
  marker lets the game itself decide, and still shows it.
- The module's page has those switches, the sound, buttons to tell the button
  your pet is dead or alive when it guessed wrong, an example toast and one that
  puts the macro on your mouse. Switched off, the key and the macro do nothing.

## Options

![The options of Huntsworn: Care Button: Show the button on screen; Put the button back below the pet; Toast when my pet dies; Toast when combat starts without a pet; Toast when combat starts with my pet on Passive; Toast at this pet health (0: never); Mark low health beside the pet frame; Sound; My pet is dead; My pet is alive; Show a toast; HuntswornCare; Reset](../images/options/care-button.svg)
