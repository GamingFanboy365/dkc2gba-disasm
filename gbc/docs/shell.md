# Title, menus, world maps and shops of the DKC2 build

Files: `dkc2/shell_*.asm`, `dkc2/tools/shell_*.py`, `dkc2/shell.mk`; generated data in `build/gen/shell/`.

## From power-on to the first level

For `tools/emu/gbrun` (keys held for 5 frames; waits measured with an empty save):

| Frames to wait first | Key | Then on screen |
|---|---|---|
| 120 | START | file menu |
| 120 | A | file 1 opens; overview map |
| 150 | A | map of World 1, on Pirate Panic |
| 200 | A | the level |

There are no logos or language question before the title.
