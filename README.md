# Krostdi Island

*"You find yourself on Krostdi Island with no inventory and no objective. Your only controls are the arrow keys. Good luck."*

A game by TheGrumpyGameDev, first released on [Game Jolt](https://gamejolt.com/games/krostdi-island/33933) in 2014. This repo holds a port to Odin and WebAssembly (December 2026, written by Claude Code at the author's direction) and the original JavaScript, in `original/`. All the artwork is by TheGrumpyGameDev, drawn in 2014.

**Play:** https://playdeezgames.github.io/KrostdiIsland/

- Build: `tools/build.sh`, then `python3 -m http.server -d build/web 8000`
- Test: `tools/test.sh` (needs node; also checks that the island and walking still match the original, frame by frame)
- Update the live page: `tools/pages.sh`, then commit `docs/` and push
- itch.io (not released yet): `ITCH_DESCRIPTION.md`, `tools/make_cover.py`, `tools/make_shots.sh`; `./shippit.sh` tests and zips, and uploads only with `--push`
- What the port keeps on purpose, and what it changes: [QUIRKS.md](QUIRKS.md)
- Why: the play test in [QA.md](QA.md) and the author's answers in [DECISIONS.md](DECISIONS.md)
- The exact 2014 game in the port: the tag `faithful-2014`
