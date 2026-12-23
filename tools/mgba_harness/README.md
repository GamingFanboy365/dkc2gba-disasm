# mGBA harness

Headless dynamic-analysis harness built on libmgba. Ubuntu: `apt-get install libmgba-dev`.

```bash
cc -O2 -o tools/mgba_harness/harness tools/mgba_harness/harness.c -lmgba
```

`harness <rom> [save]` reads commands on stdin: `run N [KEYS]`, `hold KEYS`, `shot FILE.ppm`, `regs`,
`peek ADDR N`, `poke8 ADDR VAL`, `setreg R VAL`, `step N`, `trace N`, `bp ADDR N`, `save FILE` / `load FILE`
(save states). See the header of `harness.c`. PCs are reported as the *executing* address (mGBA's r15 is the
prefetch address). It stops on invalid jumps, undefined instructions and fatal errors, and counts benign noise
(null-pointer BIOS reads/writes, unused I/O, DMA from BIOS) without printing it.

`play.py <name> "<cmd>; <cmd>; shot; ..."` is a wrapper that turns every `shot` into a PNG contact sheet.

