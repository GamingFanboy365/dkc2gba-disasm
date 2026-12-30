# Slowdown and flicker

DKC2's rooms are fuller than those the first game's engine was made for. When all
worlds were in, both were measured in the whole game and reduced.

## How it was measured

Both Kongs are put beside every group of objects of all 143 rooms (4262 places), and
the steps of the game in 90 pictures are counted, once without a button and once
with RIGHT held. Places where the Kong dies at once are left out. Some are inside of
walls, where he cannot get to and the search for the ground takes long; they are
among the slowest and are still in the numbers.

| Places that run below | 99 % | 95 % | 90 % | 80 % | average |
|---|---|---|---|---|---|
| standing (3030), before | 647 | 311 | 175 | 91 | 97.8 % |
| standing, now | 247 | 95 | 47 | 29 | 99.1 % |
| running (2713), before | 1435 | 760 | 407 | 167 | 94.9 % |
| running, now | 667 | 255 | 114 | 43 | 98.1 % |

All of this comes from an emulator (mGBA's core, `tools/emu`). Nobody has tried it on
a real Game Boy Color yet.

## What was changed

**Waiting for the picture** (`Dkc2_WaitForStep`, `dkc2/objects_main.asm`). The first
game does `halt` before it looks whether a VBlank has come. A step that took one line
too long so waited for the VBlank after the next, and the game ran at half speed.
In a level the next step now begins at once, unless the next VBlank is nearer than 32
lines. Each half of the sprites' VRAM belongs to every other step, so the pictures
that are ready are shown first, in the middle of the screen if need be.
`WriteScrollEdges` was made for steps that begin late: new columns and rows of the map
wait for a VBlank. A fast fall, with new rows all the time, therefore stays the
slowest thing: two thirds of the speed in rooms 18, 30 and 107.

**Tiles of the sprites** (`Dkc2_SendToVRAM`, `dkc2/objects_send.inc`). The first game
sends one 8x8 tile after each line of the screen (HBlank DMA) and waits until all are
there. Now three go at once by general DMA, from the end of a line's drawing: that
takes 100 dots, and VRAM is free for at least 167. In about 44,000 of these copies
none began or ended while a line was being drawn.

**Looking for objects** (`SpawnObjectsOnScroll`). The area that is looked at is 352 by
272 pixels here, so it is in four rows and columns of cells at most, not five.

What the Kong does stays the same: in 65 rooms of worlds 1 to 3, with the same buttons
in each step, all of his steps are as before.

## Flicker

The hardware shows ten sprites on a line, and leaves out those that come later in the
OAM. So the engine turns the order in each of its three layers round every other
frame: what is too much is seen every other time. That is how the first game does it,
and it stays so for all the others. But the Kong, first in his layer, was last every other
frame: in the 748 fullest places something was missing where he stands in every fifth
picture.
`Dkc2_TrimSprites` now puts him first in both orders. In 41 of the 45 places that were
worst he does not flicker any more; in the other four many bananas, which are in the
layer before his, are on his line.

At about a sixth of all places more than ten sprites are on a line in a third of the
pictures. Hardly any of them are wasted: 0.4 % are beside the screen, 0.2 % empty.

## What is left

* `SpawnLevelObjects` takes 5 to 12 % of the time in tall rooms (30, 34, 37, 43),
  `Dkc2_FindRope` 10 % in room 37, the bananas of room 135 up to 17 %.
* Looking for objects only every other step would help, but then enemies appear a
  step later, and all that depends on their steps changes.
* Not tried: all Zingers of a room beating their wings in step, so that one picture
  does for all.
