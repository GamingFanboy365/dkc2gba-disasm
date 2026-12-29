# Sprites: frames, animation scripts, hitboxes and object palettes (docs/sprites.md)
SPRITES_GEN   := build/gen/sprites
SPRITES_TOOLS := $(addprefix dkc2/tools/,sprites_convert.py sprites_lib.py sprites_table.py shell_dkl2.py) $(wildcard dkc2/tools/sprites_world*.py)
SPRITES_DKL2  := $(wildcard baserom_dkl2.gb)
DKC2_STAMPS   += $(SPRITES_GEN)/.stamp

$(SPRITES_GEN)/.stamp: $(SPRITES_TOOLS) $(SPRITES_DKL2) | $(GBA_ROM)
	@mkdir -p $(@D)
	$(PYTHON) dkc2/tools/sprites_convert.py $(SPRITES_GEN) $(SPRITES_DKL2)
	@touch $@

# every script as an enlarged strip beside the GBA original: build/preview/sprites/*.png
.PHONY: dkc2-sprites-preview
dkc2-sprites-preview: $(SPRITES_GEN)/.stamp
	$(PYTHON) dkc2/tools/sprites_preview.py $(SPRITES_GEN) build/preview/sprites
