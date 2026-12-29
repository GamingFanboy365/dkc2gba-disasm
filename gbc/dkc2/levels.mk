# DKC2's levels: tiles, maps, ground (docs/levels.md)
LEVELS_ROOMS := 1 2 3 4 5 6
LEVELS_STAMP := build/gen/levels/.stamp
DKC2_STAMPS += $(LEVELS_STAMP)

$(LEVELS_STAMP): $(wildcard dkc2/tools/levels_*.py) dkc2/levels.mk tools/lzcomp.py tools/leveldata.py | $(GBA_ROM)
	$(PYTHON) dkc2/tools/levels_convert.py $(@D) $(LEVELS_ROOMS)
	@touch $@
