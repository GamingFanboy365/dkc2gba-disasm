# How the first game looks and moves

What *Donkey Kong Country* for Game Boy Color does with three colours a sprite, measured in the ROM, and how the DKC2 version keeps
to it. It is the measure for everything that is drawn from the GBA's pictures, above all for the edition that is built from two
ROMs only (without `baserom_dkl2.gb`), where no Game Boy artist has drawn DKC2's cast before.

**Where this comes from.** Every number is measured: `python3 dkc2/tools/style.py baserom.gbc` prints the table below, and with
`build/gen/sprites/frames.json` behind it the same for the DKC2 version. No interview or article about how the Game Boy
Color version was drawn was found (searched for in December 2026), so nothing here says why its artists did something, only what
is in the cartridge. "Probably" marks a guess. For the hardware see the [Pan Docs](https://gbdev.io/pandocs/).

## What the hardware gives

A sprite is 8 x 16 pixels in three colours out of 32,768 (5 bits each for red, green, blue) and one that is not drawn. There are
8 object palettes, 40 sprites on the screen, and 10 on one line; the eleventh is not shown. A background tile has four colours, and
there are 8 background palettes. Colours are written here as they are on a PC (`F8` in 5 bits is shown as `FF`); L is the
brightness as the eye sees it, 0 to 100.

## The figures

Rim: how much of the figure's edge has the dark colour. Dark: how much of the whole figure. Specks: pixels that touch none of their
own colour. L: brightness of the colours. Then each colour and how much of the figure it covers.

| Figure | Largest picture | Sprites | Walk: pictures x frames | Rim | Dark | Specks | L | Colours |
|---|---|---|---|---|---|---|---|---|
| Diddy | 31 x 30 | 6.0 | 8 x 5 | 56% | 43% | 12% | 4/27/63 | 210800:43% 7B1818:34% FF6363:23% |
| Donkey Kong | 42 x 31 | 7.3 | 7 x 5 | 47% | 33% | 11% | 4/29/63 | 210800:33% 842100:39% FF6363:29% |
| Gnawty | 26 x 22 | 6.0 | 8 x 3 | 49% | 32% | 13% | 17/38/69 | 292929:32% 5A5A5A:48% ADAD00:20% |
| Kritter | 29 x 37 | 7.2 | 4 x 6 | 42% | 34% | 16% | 14/44/66 | 002921:34% 007373:48% EF8400:18% |
| Klump | 38 x 52 | 11.7 | 8 x 3 | 64% | 39% | 11% | 18/44/94 | 213100:39% 736B00:42% F7F700:18% |
| Krusha | 57 x 44 | 10.4 | 10 x 5 | 53% | 43% | 12% | 17/18/38/44/66/94 | 292929:6% 213100:38% 5A5A5A:6% 736B00:37% FF7B00:2% F7F700:13% |
| Army | 32 x 16 | 4.7 | 4 x 4 | 71% | 41% | 15% | 11/47/97 | 391000:41% 9C6300:40% FFFF00:19% |
| Zinger | 31 x 35 | 7.5 | 6 x 4 | 42% | 44% | 11% | 0/34/97 | 000000:44% 9C2100:16% FFFF00:40% |
| Klaptrap | 32 x 14 | 4.0 | 2 x 5 | 48% | 47% | 19% | 14/44/66 | 002921:47% 007373:38% EF8400:15% |
| Manky Kong | 39 x 34 | 7.4 | 1 x 5 | 57% | 37% | 14% | 4/29/63 | 210800:37% 842100:36% FF6363:26% |
| Mini-Necky | 24 x 22 | 4.8 | 6 x 5 | 38% | 40% | 19% | 4/34/63 | 210800:40% 7B4200:30% FF6363:30% |
| Chomps | 39 x 25 | 6.8 | 8 x 4 | 0% | 0% | 9% | 27/51/71 | 004A29:43% 008C42:40% ADADAD:16% |
| Bitesize | 21 x 13 | 2.5 | 7 x 4 | 0% | 0% | 6% | 27/51/59 | 004A29:53% 008C42:26% FF4A4A:21% |
| Squidge | 23 x 24 | 4.2 | 9 x 3 | 69% | 67% | 19% | 13/39/71 | 420042:67% A500A5:12% ADADAD:21% |
| Croctopus | 38 x 41 | 12.4 | 7 x 2 | 35% | 35% | 15% | 13/39/97 | 420042:35% A500A5:48% FFFF00:16% |

(Krusha has two palettes in this list because he comes in two colours. Chomps, Bitesize: their dark is L 27, just above what is
counted as dark. Klaptrap: only two of his pictures are in the script that was read.)

## Six rules

1. **One figure, one palette.** Three colours do for everybody but bosses and the shopkeepers, who are put together from pieces with
   different palettes.
2. **Dark, middle, light, far apart.** Of the 57 palettes with three different colours the darkest is at L 4 to 21, the middle at
   34 to 50, the light at 66 to 97 (the middle half of each). The steps are large, probably because
   the screen had no light behind it.
3. **The dark is a colour, too.** `210800` under brown fur, `002921` under teal scales, `213100` under olive, `420042` under violet.
   Pure black is in nine palettes only, the Zinger's among them, whose stripes are black.
4. **The light is another colour, not a paler one.** Teal with orange (`007373`, `EF8400`), olive with yellow (`736B00`, `F7F700`), grey with
   mustard (`5A5A5A`, `ADAD00`), brown with salmon (`842100`, `FF6363`), violet with yellow. The same few lights come back everywhere: yellow,
   `FFC600`, orange, salmon, white, light grey. A pastel of the figure's own colour is rare.
5. **The dark makes the shape, not an outline.** It covers a third to nearly half of a figure and about half of its edge (42 to 71
   percent for those that walk): the belly side, the far leg, the back. On the lit side the middle or the light colour goes right to the edge.
   The far wing of a Zinger is black, the near one yellow.
6. **Grain is wanted.** 11 to 19 percent of the pixels stand alone, and runs are 1.8 to 2.2 pixels long. That is what is left of
   rendered pictures; it reads as fur and scales. Flat areas appear on smooth things only: Chomps, Bitesize.

About shares: dark 32 to 47, middle 33 to 48, light 15 to 26 percent.

## Pace

* A picture stays for 5 frames most often, then 4, 8, 3 and 2. Walks have 7 to 10 pictures: a Gnawty's takes 24 frames, a
  Klump's 24, Donkey Kong's 35. Wings beat at 4 or 5 frames a picture; what stays only 2 is a jump, a spin or a blow.
* A pose that waits stands still for up to 120 frames and then moves.
* Enemies are slower than the Kong: the speeds in the code are 0.44 to 0.56 pixels a frame for Krusha, 0.56 to 2.0 for the Kritters, 0.75 to 1.27 for a Klaptrap. Walking the
  Kong makes 1.2, running 2.0 (`docs/kongs.md`), so nobody runs away from him.
* The screen is 160 x 144. With the Kong in the middle an enemy that comes into view is 80 pixels away: 40 frames at a run.

## Backgrounds

The 55 sets of 8 palettes use 17 to 21 different colours each (9 to 26 at the ends), not the 32 there could be: the sets repeat a few
materials, and most have only two or three different colours as their number 0, probably so that tiles of different palettes meet without a seam. The darkest
colour of a palette is black in most, the lightest stays at L 43 to 83: the background is darker and has less contrast than what moves in front of it.

## How the DKC2 version keeps to it

| Rule | Here |
|---|---|
| sizes, camera, pace | as the first game; sprites are the GBA's size, which is the same (`docs/sprites.md`) |
| one palette | most; Dixie, Kutlass, Krow and the bosses have more, and what they carry |
| the shape by the dark | `scales` in `sprites_table.py` sets the shares for those with one skin (Neek, Klomp, Kaboing, Flitter) |
| outline | those with `outline` have the dark all round, more than the first game: smooth skins without it were lost in front of the levels |
| lights | the greens and oranges of the two-ROM edition, see below; blue, violet and teal keep pale lights, a yellow Kruncha was no Kruncha |

**The two editions.** With `baserom_dkl2.gb` Donkey Kong Land 2's drawings are used where they exist, and the colours are the ones
chosen for them. Without it:

* The greens and oranges are nearer to the first game: `TWO_ROMS` in `sprites_table.py`. Klomp, Klobber, Kloak and the Krockheads have the
  yellow light of a Klump (`F7F700`), Kaboing, Klinger, Spiny, Shuri and Lockjaw the `FFC600` of its other palettes.
* The Zinger is the GBA's in the first game's three colours. The GBA's dark reds had become brown and half his stripes with them: 18
  percent black, where the first game's has 44. Sorted by the first game's shares he has 43 percent, and one black and one yellow wing. King Zing and
  the red Zinger are done the same way.
* The overview and the maps of K. Rool's Keep and the Flying Krock have a blue sky and sea. The GBA game paints them green
  (`74FF21` and the like, on the screen of the GBA game itself, too); nothing else in either game has that colour.

## Checking a new figure

1. `python3 dkc2/tools/style.py baserom.gbc build/gen/sprites/frames.json` and look at its line.
2. Dark below 25 percent and rim below 35: it will look flat beside a Kritter. Give it `scales`, or put more of the GBA's shades on the
   dark letter. Dark above 55: it is a blot; the other way round.
3. Specks below 5 percent on fur or scales: too smooth. On barrels, coins and shells that is right.
4. Look at it in front of its level, on a real screen's size, before anything else.
