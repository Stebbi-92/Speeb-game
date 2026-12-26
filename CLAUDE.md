# Notes for Claude

## Always reference the bible

Brelm has a story, lore, art and gameplay bible. Read it before creating any content for the game: story, dialogue, barks, quests, characters, places, items, enemies, art or new systems. Keep what you make consistent with it.

- Repo copy: `docs/bible/` (start with `docs/bible/README.md` and `docs/bible/18-canon-and-index.md`).
- Living version: the Claude Doc at https://claude.ai/artifact/QY4jQifWfqW8Tn5PsZ8YT5. If you can read it, it is the most current.
- Shipped game code wins over the bible for what is already in the game. New canon needs Stefan's approval before other work builds on it.
- When you change the bible Doc, export the changed tab to `docs/bible/` in the same change.

## Test hooks live in world/wasteland_tests.gd

The `debug_*` functions that `tools/test.sh` calls (`call=debug_x`) are in `world/wasteland_tests.gd`
(`WastelandTests extends Wasteland`; `levels/wasteland.gd` extends it). Add new ones there, not in
`world/wasteland.gd`. If a branch from before the split added one to wasteland.gd, merge main, keep the hook,
then run `python3 tools/split_tests.py` to move it.

## Release notes are short

A release's notes on GitHub are the newest entry of `NEWS.txt` (`tools/release.sh` cuts it out). Keep each entry
to a title line and about six one-line bullets of what a player will notice, then "Your saves carry over." Detail
goes in `docs/wiki/Versions.md` and the PRs, not in NEWS.txt.

When cutting a release, after raising the version and committing, run `bash tools/release.sh fixture` and commit
the new `tools/fixtures/saves/v<version>/`: it is that version's save for `tools/oldsave_test.sh`.

