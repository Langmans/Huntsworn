# Locales

Huntsworn uses AceLocale-3.0 with one locale, `"Huntsworn"`, shared by the core and
every module. English is the source; German, Spanish (Spain and Mexico), French,
Korean and Russian are here too. Any other client shows the English strings.

The feed emotes' lines are apart from this, in `Modules/FeedEmotes/Lines/`.

## English: the source

- The core's strings are in `Locales/enUS.lua`. A module's strings are in its
  own `Locale.lua`, loaded with the module, adding to the same locale:

  ```lua
  local L = LibStub("AceLocale-3.0"):NewLocale("Huntsworn", "enUS", true)
  ```

- Keys start with the module's prefix (`AUTOCAST_...`), so two modules never
  share a key in the one runtime table.
- **One string per line, however long.** The strings sit between
  `-- stylua: ignore start` and `-- stylua: ignore end`, so StyLua does not
  wrap a long one onto the next line. A wrapped assignment is reported by Lua
  on its second line and by luacov as missed on its first, which would break
  the 100% line coverage; one line per string is also easier to read.
- **Every string gets a comment** right above it saying where it appears
  (chat, toast, settings page, tooltip), what the player is doing at that
  moment, and what each `%s`/`%d` holds. Words that must stay as they are
  (slash commands, typed arguments) are named. The other languages have no
  comments of their own; these are what tells a translator that `%s is off` is
  about a module and not a pet.

## The other languages

Each has one file with all strings, the core's and every module's, in the
order of the English files: `deDE.lua`, `esES.lua` (also for `esMX`),
`frFR.lua`, `koKR.lua` and `ruRU.lua`. They load before the modules, and
AceLocale lets English fill only what a language left open.

`tests/locale_spec.lua` checks for each language:

- every English string is there, and nothing else;
- the placeholders are the same and in the same order. Turn the sentence
  around them when the grammar asks for another order;
- names stay as they are: macros such as `HuntswornKite`, and `/huntsworn`;
- plurals have the forms the language needs (below);
- every tab of the window opens with it.

So a new English string needs one in all five files in the same commit.

Spells, pet families, happiness and parts of the game's own interface are named
as the game does in that language.

**Plurals:** AceLocale has none, but WoW draws `|4singular:plural;` after a
number in the right form ("%d training |4point:points;"). Russian has three
forms (`|4one:few:many;`), Korean none, so its strings leave it out.

## Adding a language

Copy one of the five files, change the code in `NewLocale`, translate the
strings, and add the file to `Locales.xml` and to the languages in
`tests/locale_spec.lua`.
