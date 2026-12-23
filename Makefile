# Rebuild every version from asm/ and check it is byte-identical to the original.
# Needs: binutils-arm-none-eabi, and baserom_<ver>.gba in the repo root (asm/ .incbin's data from it).
VERSIONS := us eu jp
AS      := arm-none-eabi-as
LD      := arm-none-eabi-ld
OBJCOPY := arm-none-eabi-objcopy

all: $(VERSIONS:%=build/%.gba)
	@sha1sum -c checksums.sha1

build/%.gba: asm/%/rom.s asm/%/*.s asm/macros.inc
	@mkdir -p build
	$(AS) -mcpu=arm7tdmi -I . -o build/$*.o asm/$*/rom.s
	$(LD) -Ttext=0x08000000 -e 0x08000000 -o build/$*.elf build/$*.o
	$(OBJCOPY) -O binary build/$*.elf $@

# ROMs with the bug fixes in fixes/: build/<ver>_fixed.gba
fixed: $(VERSIONS:%=fixed-%)

fixed-%: build/%.gba
	python3 tools/apply_fixes.py $*

# The same fixes as IPS patches for an original ROM: patches/dkc2_<ver>_fixes.ips
patches: fixed
	@mkdir -p patches
	python3 tools/check_hardware.py $(VERSIONS:%=build/%_fixed.gba)
	python3 tools/make_ips.py $(VERSIONS)

# Regenerate asm/ from the baseroms + symbols/, refresh the provisional labels, update the progress table
regen: $(VERSIONS:%=regen-%)
	python3 tools/symbols.py progress --write

regen-%:
	python3 tools/gen_asm.py $* --no-fields
	python3 tools/auto_names.py $*
	python3 tools/gen_asm.py $*

progress:
	python3 tools/symbols.py progress --write

check:
	python3 tools/symbols.py check
	python3 tools/fields.py check
	python3 tools/wiki_check.py

clean:
	rm -rf build

.PHONY: all fixed patches regen progress check clean
.PRECIOUS: build/%.gba
