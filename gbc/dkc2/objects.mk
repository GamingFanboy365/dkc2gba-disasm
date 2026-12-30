# Objects of the DKC2 levels, made from the GBA ROM's placements.
#   make dkc2 OBJECTS_TEST=1   every level gets the test arrangement in
#                              dkc2/objects_test.inc instead of its own objects
OBJECTS_GEN := build/gen/objects
# the levels part leaves out its empty lists, and starts in the star barrel
dkc2.gbc: RGBASM += -D DKC2_OBJECTS
# what the modules of the worlds from 4 on write, dkc2/tools/objects_world4.py and so on
OBJECTS_WORLDS := $(wildcard dkc2/tools/objects_world*.py)
OBJECTS_WORLD_FILES := $(OBJECTS_WORLDS:dkc2/tools/objects_world%.py=$(OBJECTS_GEN)/lists_%.inc) $(if $(wildcard dkc2/tools/objects_world5.py),$(OBJECTS_GEN)/wind.inc) \
	$(if $(wildcard dkc2/tools/objects_world6.py),$(addprefix $(OBJECTS_GEN)/,more_6.inc room_things.inc shuri_paths.inc))
OBJECTS_THORNS := $(addprefix $(OBJECTS_GEN)/,thorns.inc thorns_8d.inc thorns_e0.inc thorns_e4.inc)
DKC2_STAMPS += $(OBJECTS_GEN)/config.inc $(OBJECTS_GEN)/levels.inc $(OBJECTS_GEN)/lists.inc $(OBJECTS_GEN)/lists_3.inc $(OBJECTS_GEN)/more.inc $(OBJECTS_GEN)/ways.inc $(OBJECTS_GEN)/ways_back.inc $(OBJECTS_GEN)/splashes.inc $(OBJECTS_GEN)/scale.inc $(OBJECTS_GEN)/krow_paths.inc $(OBJECTS_GEN)/kleever_hooks.inc $(OBJECTS_THORNS) $(OBJECTS_GEN)/text.inc \
	$(OBJECTS_WORLD_FILES)

# after the levels part, whose files tell the scale
$(OBJECTS_GEN)/levels.inc: dkc2/tools/objects_convert.py dkc2/tools/objects_fair.py dkc2/tools/objects_thorns.py $(OBJECTS_WORLDS) ../symbols/us.sym build/gen/levels/.stamp | $(GBA_ROM)
	$(PYTHON) dkc2/tools/objects_convert.py $(GBA_ROM) $(@D)

$(OBJECTS_GEN)/lists.inc $(OBJECTS_GEN)/lists_3.inc $(OBJECTS_GEN)/more.inc $(OBJECTS_GEN)/ways.inc $(OBJECTS_GEN)/ways_back.inc $(OBJECTS_GEN)/splashes.inc $(OBJECTS_GEN)/scale.inc $(OBJECTS_GEN)/krow_paths.inc $(OBJECTS_GEN)/kleever_hooks.inc $(OBJECTS_THORNS) $(OBJECTS_WORLD_FILES): $(OBJECTS_GEN)/levels.inc ;

# Kerozene, who is part of his room's picture
ifneq ($(wildcard dkc2/objects_kerozene.asm),)
DKC2_STAMPS += $(OBJECTS_GEN)/kerozene.inc
endif
$(OBJECTS_GEN)/kerozene.inc: dkc2/tools/kerozene_convert.py dkc2/tools/levels_gba.py dkc2/tools/sprites_lib.py | $(GBA_ROM)
	@mkdir -p $(@D)
	$(PYTHON) dkc2/tools/kerozene_convert.py $(GBA_ROM) $(@D)

# the words and stars of the bonus rooms
$(OBJECTS_GEN)/text.inc: dkc2/tools/objects_text.py dkc2/tools/sprites_lib.py | $(GBA_ROM) $(BASEROM)
	@mkdir -p $(@D)
	$(PYTHON) dkc2/tools/objects_text.py $(BASEROM) $(@D)

# config.inc changes only when the setting does
.PHONY: objects-config
objects-config:
$(OBJECTS_GEN)/config.inc: objects-config
	@mkdir -p $(@D)
	@echo '; made by dkc2/objects.mk' > $@.new
	@$(if $(OBJECTS_TEST),echo 'DEF DKC2_OBJECTS_TEST EQU $(OBJECTS_TEST)' >> $@.new,true)
	@cmp -s $@.new $@ && rm $@.new || mv $@.new $@
