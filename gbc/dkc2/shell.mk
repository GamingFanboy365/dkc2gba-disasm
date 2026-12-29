# Title, maps, shops and texts from the GBA ROM (docs/shell.md)
SHELL_OUT   := build/gen/shell
SHELL_STAMP := $(SHELL_OUT)/.done
DKC2_STAMPS += $(SHELL_STAMP)
# Optional: with your own Donkey Kong Land 2 its world maps, coloured, instead of the GBA's
DKL2_ROM    := $(wildcard baserom_dkl2.gb)
SHELL_BUILD := dkc2/tools/shell_build.py $(GBA_ROM) $(BASEROM) $(SHELL_OUT) $(if $(DKL2_ROM),--dkl2 $(DKL2_ROM))

$(SHELL_STAMP): $(wildcard dkc2/tools/shell_*.py) $(DKL2_ROM) | $(GBA_ROM)
	@mkdir -p $(SHELL_OUT)
	$(PYTHON) $(SHELL_BUILD)
	@touch $@

dkc2-previews: | $(GBA_ROM)
	$(PYTHON) $(SHELL_BUILD) --preview build/preview/shell
.PHONY: dkc2-previews
