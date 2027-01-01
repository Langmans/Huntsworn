# CI and releases

`.github/workflows/ci.yml` runs `lua tests/check.lua` on every push and pull
request. Lua 5.1.5 and LuaRocks come from `leafo/gh-actions-lua` and
`leafo/gh-actions-luarocks`, the rocks from the rockspec, StyLua from its
action, and WoW Lua LS from its GitHub release (version and checksum pinned
in the workflow). The JUnit report becomes a "Tests" check on the commit,
with failed tests annotated on the run and on pull requests.

Pushing a tag runs `.github/workflows/release.yml`: the CI job, then
BigWigsMods/packager. The packager builds the zip with Ace3 embedded
(leaving out what `.pkgmeta` lists) and attaches it to a GitHub release. It
uploads to CurseForge with the `## X-Curse-Project-ID` in the `.toc` and the
repository's `CF_API_KEY` secret. The version is the tag (`@project-version@`
in the `.toc`). The addons under Relations on CurseForge come from `.pkgmeta`
too, so the project's own Default Relations stay empty: `optional-dependencies`,
and as embedded every library from CurseForge itself or with a `curse-slug`, and
Ace3 under `embedded-libraries`. `tests/relations_spec.lua` fails on a library from
someone else's GitHub without a slug.

The release notes are that version's part of `CHANGELOG.md`; without one the
workflow stops. Turn *Unreleased* into the version, commit, then tag:

```bash
lua tests/changelog.lua release v1.0.0-beta.1
```

Rehearse first. This builds the zip as the run's artifact and uploads nothing
to CurseForge or a GitHub release; its log names each client under "Game
version":

```bash
gh workflow run release.yml
```

A rehearsal does not try the key: whether CurseForge takes the upload shows
only with a tag.

The translations are in the repository (`Locales/README.md`), so a release asks
CurseForge for none. Keep the packager's `localization` keyword out of the
files: with it the packager fetches from the project's translation page, and
stops when CurseForge refuses.

A release is for WoW: Forever and Classic Era. The packager takes the game
versions from the `.toc` files, so the workflow first removes those of the
other clients. To release for one more, take its file out of that `rm` line and
add it to `tests/toc_spec.lua`.

WoW: Forever's file is `Huntsworn_Camelot.toc`: the game also reads
`_Forever.toc`, but the packager does not, and the release would miss Forever.

## Playing the repository's copy

To play with it while working on it, give the client's AddOns folder a git
worktree of its own on a local branch, so the game loads a clean checkout:

```bash
git branch wow main
```

```bash
git worktree add "<WoW>/Interface/AddOns/Huntsworn" wow
```

`wow` has no upstream and is never pushed. A worktree has no `Libs\`, so
copy it in once (and again after an Ace3 update):

```bash
cp -r Libs "<WoW>/Interface/AddOns/Huntsworn/"
```

To give the game a newer version, fast-forward it to `main`, then `/reload`:

```bash
git -C "<WoW>/Interface/AddOns/Huntsworn" merge --ff-only main
```
