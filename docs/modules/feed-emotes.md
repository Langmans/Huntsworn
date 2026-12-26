# Feed Emotes

A random `/emote` every time you feed your pet, the way Feed-O-Matic did in
2008: "Langmans feeds Fluffy some Mystery Meat. Tastes like well-aged gnome."
**Off until you switch it on**: others in range see the emotes.

![Chat with two emotes: Aldric feeds Fluffy some Mystery Meat, with a line about it](../images/modules/feed-emotes.svg)

- It works with any way of feeding (Feed Pet: Forever's button, a macro, the
  spellbook and a click on food, dragging food onto the pet) and names the
  food as a clickable item link.
- Lines fit the pet and the food: some for every pet, for males or females,
  for the kind of food and for each of the 17 tameable families; in English
  and German the opening sentence varies too, and now and then the whole
  emote is a small scene. English, German, Spanish, French, Korean and
  Russian lines; other languages get the English ones.
- The emote goes out on your next key press or click, as WoW: Forever only
  lets an addon send chat then; with the MessageQueue addon, any input counts.
- WoW: Forever does not tell a hunter pet's sex: pick it on the module's page
  (kept per pet, through renames and stable swaps), or tick "Always use the
  pet's name".
- Your own lines, on the module's page: placeholders `{pet}`, `{food}` and the
  language's own (`{he}`, `{boy}`, `{his}` in English), conditions in front
  (`[cat,fish] Good hunter!`, or the boxes above the new line), a chance of an
  own line, a fallback when none fits, and one list shared by all characters
  if you want. A tick switches a line off without losing it.
- The built-in lines have a tick per kind (every pet, males or females, the
  food, the family, small scenes, varied first sentences): untick what you do
  not want said, or all of them to use only your own.
- An example button prints an emote only to you.

## Options

![The options of Huntsworn: Feed Emotes: Always use the pet's name; Sex of Fluffy; Show an example; Built-in lines; Chance of an own line (0: even); Use a built-in line when none of mine fits; Share my lines with all characters; Only for; Only with; Only for these families; New line; Reset](../images/options/feed-emotes.svg)
