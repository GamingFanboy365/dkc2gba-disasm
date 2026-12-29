# Objects of the DKC2 levels, made from the GBA ROM's placements.
#   make dkc2 OBJECTS_TEST=1   every level gets the test arrangement in
#                              dkc2/objects_test.inc instead of its own objects
OBJECTS_GEN := build/gen/objects
DKC2_STAMPS += $(OBJECTS_GEN)/config.inc

# config.inc changes only when the setting does
.PHONY: objects-config
objects-config:
$(OBJECTS_GEN)/config.inc: objects-config
	@mkdir -p $(@D)
	@echo '; made by dkc2/objects.mk' > $@.new
	@$(if $(OBJECTS_TEST),echo 'DEF DKC2_OBJECTS_TEST EQU $(OBJECTS_TEST)' >> $@.new,true)
	@cmp -s $@.new $@ && rm $@.new || mv $@.new $@
