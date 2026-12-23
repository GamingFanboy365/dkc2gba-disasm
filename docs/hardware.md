# Real hardware

How the fixed ROMs (`make fixed`, `patches/`) hold up against what a real GBA with a flash cart needs. The game itself ran
on retail cartridges; the risk is in what the fixes change and in what a flash cart does differently.

**Nothing here was run on a real GBA.** Everything was checked in the code and in mGBA, without a BIOS file and without
VBA-M. `make patches` runs `tools/check_hardware.py` on the finished ROMs each time.

| Area | State |
|---|---|
| Header | byte-identical to the original: logo, title, game code, 0x96, complement check |
| Start-up state | **was a problem, fixed**, see below |
| Cartridge speed | **was a risk, fixed**, see below |
| Saves | one marker, `EEPROM_V124`, 4-byte aligned, for the 8 KB EEPROM the game uses. The save code and format are unchanged; its library sets 8 wait states for the EEPROM by itself |
| Memory | the fixes use no RAM of their own. The start-up test borrows about 100 bytes of the stack before the game's memory is set up |
| Interrupts | handler at `0x03007FFC`, `IrqDispatcher` acknowledges through IF. The game never uses the BIOS's waiting calls, so it does not need the flags at `0x03007FF8` |
| Video and DMA | the fixes write no video memory; the registers cleared at start-up are written 16 bits at a time |
| Code generation | the fixes are aligned Thumb code in ROM, with aligned constants and no calls between ROM and IWRAM, except the start-up test, which does not depend on its address |

## Start-up (`fixes/hardware_start.s`)

`crt0_Start` `0x080000C0` sets the stacks and the interrupt handler with interrupts allowed, and nothing before
`InitInterrupts` turns off what may still be running. Its handler table in IWRAM is not filled yet at that point. With an
interrupt source left on, as a flash cart's menu may do, the original stays on a white screen (reproduced).

Now both mode changes in `crt0_Start` keep interrupts off, and `GameMain` `0x08000240` first calls a new function that
turns off IME and IE, acknowledges IF, stops DMA 0-3, the timers and the sound, blanks the display and resets the
background, window, mosaic and blending registers. `ClearWorkRam` and `ClearVideoMemory` then clear the memory, as before.

## Cartridge speed (`fixes/hardware_start.s`)

The first thing `GameMain` did was to set WAITCNT to `0x4014` (3/1 wait states, prefetch). A cart that is too slow for that
returns wrong instructions and hangs at once. The new function tests it:

1. set `0x0003` (4/2 wait states, no prefetch) and copy the test to the stack, so that it does not run from the cartridge;
2. sum the first 256 KB of the ROM, set `0x4014`, and sum them three more times;
3. if any sum differs, go back to `0x0003`.

**Holding only Select at power-on** skips the test and keeps the slow setting, for a cart that passes but still misbehaves.
At that setting rooms with little going on run at full speed, but busy ones such as Lockjaw's Locker drop to about half.

## Tests

In mGBA, always from a fresh start. A cart that fails the test was simulated by changing one byte, so that the sums differ.

| Test | USA | Europe | Japan |
|---|---|---|---|
| Boots to the title | ok | ok | ok |
| RAM, palette and video registers full of garbage | ok | ok | ok |
| Timers running | ok | ok | ok |
| Interrupts left on (the original USA game hangs) | ok | ok | ok |
| Failed cart test: slow setting, boots into the first level | ok | ok | ok |
| Select held: slow setting, boots | ok | ok | ok |
| Save, switch off, load | ok | ok | ok |
| Save made with the original game | ok | not run | not run |

Not done: real hardware, a real BIOS, VBA-M. If it fails on a real GBA, useful to know: the GBA model, the flash cart and its
firmware, whether its extras (real-time save, cheats, in-game menu) were on, whether the screen was white or it stopped
later, and whether holding Select at power-on helps.
