# Krostdi Island

*"You find yourself on Krostdi Island with no inventory and no objective. Your only controls are the arrow keys. Good luck."*

A game by TheGrumpyGameDev, first released on [Game Jolt](https://gamejolt.com/games/krostdi-island/33933) in 2014. This repo holds a port to Odin and WebAssembly (December 2026, written by Claude Code at the author's direction) and the original JavaScript, in `original/`.

- Build: `tools/build.sh`, then `python3 -m http.server -d build/web 8000`
- Test: `tools/test.sh` (needs node; also plays the port against the original, frame by frame)
- What the port keeps on purpose, and the few things it changes: [QUIRKS.md](QUIRKS.md)
