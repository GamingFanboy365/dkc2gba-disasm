# Donkey Kong Country (GBC) disassembly
#
#   make          build dkc.gbc and compare it with the original ROM
#   make bugfix   build dkc_bugfix.gbc: the same game with eight bugs fixed (tools/bugfixes.py)
#   make dkc2     build dkc2.gbc: Donkey Kong Country 2 on this engine. Also needs ../baserom_us.gba (docs/port.md)
#   make check    re-assemble with tools/check_asm.py (no RGBDS needed)
#   make generate regenerate src/ from baserom.gbc with tools/emit.py
#   make extract  write missing PNGs (gfx/) and level data (data/) from baserom.gbc

ROM     := dkc.gbc
BASEROM := baserom.gbc
BUGFIX_ROM := dkc_bugfix.gbc

RGBDS   ?=
RGBASM  ?= $(RGBDS)rgbasm
RGBLINK ?= $(RGBDS)rgblink
RGBFIX  ?= $(RGBDS)rgbfix
RGBGFX  ?= $(RGBDS)rgbgfx
PYTHON  ?= python3

.DEFAULT_GOAL := all
include layout.mk

INCS := $(wildcard include/*.inc)

.PHONY: dkc2 all compare bugfix check generate extract clean

# Never delete intermediate files (extracted or hand-edited PNGs in particular).
.SECONDARY:

all: compare

compare: $(ROM)
	sha1sum -c rom.sha1

$(ROM): $(OBJS)
	$(RGBLINK) -n $(ROM:.gbc=.sym) -m $(ROM:.gbc=.map) -o $@ $(OBJS)
	$(RGBFIX) -v $@

%.o: %.asm $(INCS) $(BASEROM)
	$(RGBASM) -o $@ $<

# The optional build with the bugs fixed. Only the banks that hold a fix are
# assembled again, with BUGFIX defined; the rest is shared with the normal build.
BUGFIX_OBJS := $(BUGFIX_BANKS:.o=.bugfix.o)

bugfix: $(BUGFIX_ROM)

$(BUGFIX_ROM): $(filter-out $(BUGFIX_BANKS),$(OBJS)) $(BUGFIX_OBJS)
	$(RGBLINK) -n $(@:.gbc=.sym) -m $(@:.gbc=.map) -o $@ $^
	$(RGBFIX) -v $@

%.bugfix.o: %.asm %.o
	$(RGBASM) -D BUGFIX -o $@ $<

# Graphics: gfx/frames/BB/AAAA.png holds a sprite frame's tiles as 8x16
# sprites side by side; gfx/bgtiles/BB/AAAA.png holds BG tiles 16 to a row
# (see tools/gfx.py). Missing PNGs are extracted from the base ROM (the
# stamp file covers both); existing ones are never overwritten.
gfx/frames/%.2bpp: gfx/frames/%.png
	$(RGBGFX) -c dmg -Z -o $@ $<

# BG tiles (level tilesets, full screens): plain 8x8 tiles, row by row
gfx/bgtiles/%.2bpp: gfx/bgtiles/%.png
	$(RGBGFX) -c dmg -o $@ $<

# Level map layers: data/maps/*.bin hold them decompressed; the build packs
# them with the game's own compression (tools/lzcomp.py).
data/maps/%.lz: data/maps/%.bin
	$(PYTHON) tools/lzcomp.py $< $@

# Level block and terrain banks: data/blocks/*.bin and data/terrain/*.bin hold
# them in natural order (one block or terrain type after another); the build
# converts them to the ROM's interleaved layout (tools/leveldata.py).
data/blocks/%.planar: data/blocks/%.bin
	$(PYTHON) tools/leveldata.py blocks $< $@

data/terrain/%.planar: data/terrain/%.bin
	$(PYTHON) tools/leveldata.py terrain $< $@

# Funky's Fishing samples: 8-bit WAV files at 4300 Hz (tools/samples.py)
data/samples/%.pcm: data/samples/%.wav
	$(PYTHON) tools/samples.py wav $< $@

data/samples/%.wav: | gfx/frames/.extracted ;
data/maps/%.bin: | gfx/frames/.extracted ;
data/blocks/%.bin: | gfx/frames/.extracted ;
data/terrain/%.bin: | gfx/frames/.extracted ;
gfx/frames/%.png: | gfx/frames/.extracted ;
gfx/bgtiles/%.png: | gfx/frames/.extracted ;

gfx/frames/.extracted: | $(BASEROM)
	$(PYTHON) tools/gfx.py extract $(BASEROM)
	@touch $@

extract: $(BASEROM)
	$(PYTHON) tools/gfx.py extract $(BASEROM)
	@touch gfx/frames/.extracted

$(BASEROM):
	$(error $(BASEROM) is missing: copy your own dump of the game here (see README.md))

check: $(BASEROM) | gfx/frames/.extracted
	$(PYTHON) tools/check_asm.py $(BASEROM)

generate: $(BASEROM)
	$(PYTHON) tools/emit.py $(BASEROM)

clean:
	rm -f $(ROM) $(ROM:.gbc=.sym) $(ROM:.gbc=.map) $(OBJS) $(GFX)
	rm -f $(BUGFIX_ROM) $(BUGFIX_ROM:.gbc=.sym) $(BUGFIX_ROM:.gbc=.map) $(BUGFIX_OBJS)
	rm -rf build dkc2.gbc dkc2.sym dkc2.map

# ---------------------------------------------------------------------------
# Donkey Kong Country 2. Every source of the base game is assembled again with
# DKC2 defined, together with the new sources in dkc2/. What the converters in
# dkc2/tools/ write from the GBA ROM goes to build/gen/ and is never committed.
GBA_ROM   := ../baserom_us.gba
DKC2_BASE := $(patsubst src/%.asm,build/base/%.o,$(wildcard src/*.asm))
DKC2_NEW  := $(patsubst dkc2/%.asm,build/dkc2/%.o,$(wildcard dkc2/*.asm))
DKC2_INCS := $(wildcard dkc2/*.inc)
DKC2_STAMPS :=
include $(wildcard dkc2/*.mk)

dkc2: dkc2.gbc

dkc2.gbc: $(DKC2_BASE) $(DKC2_NEW)
	$(RGBLINK) -p 0 -n dkc2.sym -m dkc2.map -o $@ $^
	$(RGBFIX) -v -p 0 -t DKCOUNTRY2 $@

build/base/%.o: src/%.asm src/%.o $(INCS) $(DKC2_INCS) $(DKC2_STAMPS)
	@mkdir -p $(@D)
	$(RGBASM) -D DKC2 -o $@ $<

build/dkc2/%.o: dkc2/%.asm $(INCS) $(DKC2_INCS) $(DKC2_STAMPS)
	@mkdir -p $(@D)
	$(RGBASM) -D DKC2 -M $(@:.o=.d) -MG -o $@ $<

-include $(DKC2_NEW:.o=.d)

$(GBA_ROM):
	$(error $(GBA_ROM) is missing: copy your own dump of Donkey Kong Country 2 (USA) there)
