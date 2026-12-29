# Songs: arranged from the GBA ROM for the sound driver
DKC2_STAMPS += build/gen/sound/.stamp

build/gen/sound/.stamp: dkc2/tools/sound_convert.py dkc2/tools/sound_arrange.py ../tools/extract_audio.py $(GBA_ROM)
	$(PYTHON) dkc2/tools/sound_convert.py $(GBA_ROM) build/gen/sound
	@touch $@
