# Objects of the DKC2 levels, made from the GBA ROM's placements.
#   make dkc2 OBJECTS_TEST=1   every level gets the test arrangement in
#                              dkc2/objects_test.inc instead of its own objects
OBJECTS_GEN := build/gen/objects
# the levels part leaves out its empty lists, and starts in the star barrel
dkc2.gbc: RGBASM += -D DKC2_OBJECTS
DKC2_STAMPS += $(OBJECTS_GEN)/config.inc $(OBJECTS_GEN)/levels.inc $(OBJECTS_GEN)/ways.inc $(OBJECTS_GEN)/ways_back.inc $(OBJECTS_GEN)/banana.2bpp

$(OBJECTS_GEN)/levels.inc: dkc2/tools/objects_convert.py ../symbols/us.sym | $(GBA_ROM)
	$(PYTHON) dkc2/tools/objects_convert.py $(GBA_ROM) $(@D)

$(OBJECTS_GEN)/ways.inc $(OBJECTS_GEN)/ways_back.inc: $(OBJECTS_GEN)/levels.inc ;

$(OBJECTS_GEN)/banana.2bpp: dkc2/tools/objects_tiles.py build/gen/sprites/.stamp
	@mkdir -p $(@D)
	$(PYTHON) dkc2/tools/objects_tiles.py build/gen/sprites/frames.json $@

# config.inc changes only when the setting does
.PHONY: objects-config
objects-config:
$(OBJECTS_GEN)/config.inc: objects-config
	@mkdir -p $(@D)
	@echo '; made by dkc2/objects.mk' > $@.new
	@$(if $(OBJECTS_TEST),echo 'DEF DKC2_OBJECTS_TEST EQU $(OBJECTS_TEST)' >> $@.new,true)
	@cmp -s $@.new $@ && rm $@.new || mv $@.new $@
