# Title, maps, shops and texts from the GBA ROM (docs/shell.md)
SHELL_OUT   := build/gen/shell
SHELL_STAMP := $(SHELL_OUT)/.done
DKC2_STAMPS += $(SHELL_STAMP)

$(SHELL_STAMP): $(wildcard dkc2/tools/shell_*.py) | $(GBA_ROM)
	@mkdir -p $(SHELL_OUT)
	$(PYTHON) dkc2/tools/shell_build.py $(GBA_ROM) $(BASEROM) $(SHELL_OUT)
	@touch $@

dkc2-previews: | $(GBA_ROM)
	$(PYTHON) dkc2/tools/shell_build.py $(GBA_ROM) $(BASEROM) $(SHELL_OUT) --preview build/preview/shell
.PHONY: dkc2-previews
