# Title, maps, shops and texts from the GBA ROM (docs/shell.md)
SHELL_OUT   := build/gen/shell
SHELL_STAMP := $(SHELL_OUT)/.done
DKC2_STAMPS += $(SHELL_STAMP)
# Optional: with your own Donkey Kong Land 2 its world maps, coloured, instead of the GBA's
DKL2_ROM    := $(wildcard baserom_dkl2.gb)
SHELL_BUILD := dkc2/tools/shell_build.py $(GBA_ROM) $(BASEROM) $(SHELL_OUT) $(if $(DKL2_ROM),--dkl2 $(DKL2_ROM)) \
	$(if $(filter all,$(SHELL_OPEN)),--open-all)

# SHELL_OPEN=all lets the player into every level, made or not (dkc2/tools/shell_open.py)
SHELL_OPEN  ?=

# written anew only when that ROM comes or goes, whatever its date, or when SHELL_OPEN changes
SHELL_CONFIG := build/gen/shell_config
.PHONY: shell-config
shell-config:
$(SHELL_CONFIG): shell-config
	@mkdir -p $(@D)
	@echo '$(DKL2_ROM) $(SHELL_OPEN)' | cmp -s - $@ || echo '$(DKL2_ROM) $(SHELL_OPEN)' > $@

$(SHELL_STAMP): $(wildcard dkc2/tools/shell_*.py) $(SHELL_CONFIG) | $(GBA_ROM)
	@mkdir -p $(SHELL_OUT)
	$(PYTHON) $(SHELL_BUILD)
	@touch $@

dkc2-previews: | $(GBA_ROM)
	$(PYTHON) $(SHELL_BUILD) --preview build/preview/shell
.PHONY: dkc2-previews
