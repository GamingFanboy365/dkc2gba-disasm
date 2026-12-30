# DKC2's levels: tiles, maps, ground (docs/levels.md)
# World by world: levels, then their bonus, warp and other rooms
LEVELS_ROOMS := 1 2 3 4 5 6 65 66 67 68 69 70 71 72 73 74 75 76 77 78 79 80 \
	7 8 9 10 11 12 81 82 83 84 85 86 87 88 89 90 91 92 93 94 95 167 211 \
	13 14 15 16 17 18 19 96 97 98 99 100 101 102 103 104 105 106 107 108 168 \
	20 21 22 23 24 25 26 110 109 111 113 112 114 115 117 116 118 119 169 170 166 \
	27 28 29 30 31 32 120 121 123 124 122 125 126 127 128 130 131 172 129 173 \
	33 34 35 36 37 38 39 133 132 134 135 137 136 138 139 140 141 157 \
	40 41 42 43 44 45 46 146 158 159 160 161 162 163 47 48 49 50
LEVELS_STAMP := build/gen/levels/.stamp
DKC2_STAMPS += $(LEVELS_STAMP)

# A ROM of 8 MiB, with the rooms from world 2 on in the upper half (docs/levels.md, ROM); LEVELS_8MIB= makes one of 4 MiB
LEVELS_8MIB ?= 1
LEVELS_CONFIG := build/gen/levels_config.inc
DKC2_STAMPS += $(LEVELS_CONFIG)

# changes only when the setting does
.PHONY: levels-config
levels-config:
$(LEVELS_CONFIG): levels-config
	@mkdir -p $(@D)
	@echo '; made by dkc2/levels.mk' > $@.new
	@$(if $(LEVELS_8MIB),echo 'DEF LEVELS_8MIB EQU 1' >> $@.new,true)
	@cmp -s $@.new $@ && rm $@.new || mv $@.new $@

# What the levels are made with, by contents: a merge or a checkout that only gives files a new date converts nothing
LEVELS_MADE_WITH := build/gen/levels_made_with.sha1
.PHONY: levels-made-with
levels-made-with:
$(LEVELS_MADE_WITH): levels-made-with
	@mkdir -p $(@D)
	@{ cat dkc2/tools/levels_*.py tools/lzcomp.py tools/leveldata.py; echo $(LEVELS_ROOMS); } | sha1sum > $@.new
	@cmp -s $@.new $@ && rm $@.new || mv $@.new $@

# the stamp has the time of the start: what is edited while this runs is newer
$(LEVELS_STAMP): $(LEVELS_MADE_WITH) $(LEVELS_CONFIG) | $(GBA_ROM)
	@mkdir -p $(@D) && touch $@.new
	$(PYTHON) dkc2/tools/levels_convert.py $(@D) $(LEVELS_ROOMS) $(if $(LEVELS_8MIB),--8mib)
	@mv $@.new $@
