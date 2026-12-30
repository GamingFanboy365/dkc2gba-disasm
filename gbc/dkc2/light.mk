# The light of rooms whose colours would hide the Kongs (dkc2/tools/room_light.py)
ROOM_PALETTES := build/gen/room_palettes.inc
DKC2_STAMPS += $(ROOM_PALETTES)

$(ROOM_PALETTES): dkc2/tools/room_light.py $(LEVELS_STAMP)
	$(PYTHON) dkc2/tools/room_light.py $(dir $(LEVELS_STAMP))levels_palettes.inc $@
