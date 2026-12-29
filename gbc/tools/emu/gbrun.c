/* gbrun: run a Game Boy Color ROM without a window, driven by a script on stdin (uses libmgba).
 *
 *   cc -O2 -o gbrun gbrun.c -lmgba         (Ubuntu: apt-get install libmgba-dev)
 *   ./gbrun game.gbc [save.sav] < script   NAME.sym next to the ROM gives the labels
 *
 * ADDR is a number or a label, with an optional +offset: 0xC814, wPlayer+0x14, hGameState.
 *   run N [KEYS]        N frames holding KEYS (A B SELECT START RIGHT LEFT UP DOWN)
 *   shot FILE.ppm       save the screen
 *   peek ADDR N         N bytes in hex          peekw ADDR  little-endian word
 *   poke ADDR HEX       write bytes, 0A1B2C     vram BANK ADDR N   bytes of a VRAM bank
 *   wram BANK ADDR N    bytes of a WRAM bank    wpoke BANK ADDR HEX  write to a WRAM bank
 *   watch ADDR N [KEYS] run N frames, print the byte whenever it changes
 *   until ADDR VAL MAX [KEYS]  run until the byte equals VAL
 *   bp BANK:ADDR|LABEL MAX     step until the CPU gets there, print the registers
 *   regs                registers and ROM bank  echo TEXT
 *   save FILE / load FILE      save states
 */
#define M_CORE_GB
#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/serialize.h>
#include <mgba/internal/gb/gb.h>
#include <mgba/internal/sm83/sm83.h>
#include <mgba-util/vfs.h>
#include <fcntl.h>
#include <glob.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static struct mCore* core;
static color_t* video;
static unsigned vw, vh;
static long frame;
struct sym { char name[96]; int bank, addr; };
static struct sym* syms;
static int nsyms;

static void quiet(struct mLogger* l, int cat, enum mLogLevel lv, const char* f, va_list a) { (void) l; (void) cat; (void) lv; (void) f; (void) a; }
static struct mLogger L = { .log = quiet };

static void load_syms(const char* rom) {
	char p[512], line[256];
	snprintf(p, sizeof p, "%s", rom);
	char* dot = strrchr(p, '.');
	if (!dot) return;
	strcpy(dot, ".sym");
	FILE* f = fopen(p, "r");
	if (!f) return;
	int cap = 0;
	while (fgets(line, sizeof line, f)) {
		struct sym s;
		if (sscanf(line, "%x:%x %95s", &s.bank, &s.addr, s.name) != 3) continue;
		if (nsyms == cap) syms = realloc(syms, (cap = cap ? cap * 2 : 4096) * sizeof *syms);
		syms[nsyms++] = s;
	}
	fclose(f);
	/* RAM names are constants in include/ram*.inc, not labels: read "DEF name EQU $c800" too */
	char* slash = strrchr(p, '/');
	strcpy(slash ? slash + 1 : p, "include");
	const char* dirs[] = { p, "include", getenv("GBRUN_INCLUDE") };
	for (int d = 0; d < 3; ++d) {
		glob_t g;
		char pat[600];
		if (!dirs[d]) continue;
		snprintf(pat, sizeof pat, "%s/*.inc", dirs[d]);
		if (glob(pat, 0, NULL, &g)) continue;
		for (size_t i = 0; i < g.gl_pathc; ++i) {
			f = fopen(g.gl_pathv[i], "r");
			while (f && fgets(line, sizeof line, f)) {
				struct sym s = { .bank = -1 };
				char val[96] = "";
				if (sscanf(line, " DEF %95s EQU %95s", s.name, val) != 2) continue;
				if (val[0] == '$') s.addr = strtol(val + 1, NULL, 16);
				else {
					int k = nsyms;
					while (k-- > 0 && strcmp(syms[k].name, val)) {}
					if (k < 0) continue;
					s.addr = syms[k].addr;
				}
				if (nsyms == cap) syms = realloc(syms, (cap = cap ? cap * 2 : 4096) * sizeof *syms);
				syms[nsyms++] = s;
			}
			if (f) fclose(f);
		}
		globfree(&g);
	}
}

static int resolve(const char* t, int* bank) {
	char n[128];
	snprintf(n, sizeof n, "%s", t);
	long off = 0;
	char* plus = strchr(n, '+');
	if (plus) { off = strtol(plus + 1, NULL, 0); *plus = 0; }
	if (bank) *bank = -1;
	char* colon = strchr(n, ':');
	if (colon) { if (bank) *bank = strtol(n, NULL, 16); return strtol(colon + 1, NULL, 16) + off; }
	if (n[0] >= '0' && n[0] <= '9') return strtol(n, NULL, 0) + off;
	for (int i = 0; i < nsyms; ++i) if (!strcmp(syms[i].name, n)) { if (bank) *bank = syms[i].bank; return syms[i].addr + off; }
	fprintf(stderr, "unknown label %s\n", n);
	return -1;
}

static uint32_t keys(const char* s) {
	static const char* K[] = { "A", "B", "SELECT", "START", "RIGHT", "LEFT", "UP", "DOWN" };
	uint32_t m = 0;
	char w[16];
	int n;
	while (sscanf(s, "%15s%n", w, &n) == 1) {
		for (int i = 0; i < 8; ++i) if (!strcmp(w, K[i])) m |= 1u << i;
		s += n;
	}
	return m;
}

static void regs(void) {
	struct SM83Core* c = core->cpu;
	struct GB* gb = core->board;
	printf("frame %ld bank %02X pc %04X sp %04X af %02X%02X bc %04X de %04X hl %04X\n", frame, gb->memory.currentBank, c->pc, c->sp, c->a, c->f.packed, c->bc, c->de, c->hl);
}

static void shot(const char* path) {
	FILE* f = fopen(path, "wb");
	fprintf(f, "P6\n160 144\n255\n");
	for (int y = 0; y < 144; ++y) for (int x = 0; x < 160; ++x) {
		uint32_t c = video[y * vw + x];
		unsigned char b[3] = { c, c >> 8, c >> 16 };
		if (sizeof(color_t) == 2) { b[0] = (c & 31) << 3; b[1] = (c >> 5 & 31) << 3; b[2] = (c >> 10 & 31) << 3; }
		fwrite(b, 1, 3, f);
	}
	fclose(f);
}

static void hexout(int v, long i) { printf("%s%02X", i % 16 ? " " : i ? "\n" : "", v); }

int main(int argc, char** argv) {
	if (argc < 2) { fprintf(stderr, "usage: gbrun game.gbc [save.sav] < script\n"); return 1; }
	setvbuf(stdout, NULL, _IOLBF, 0);
	mLogSetDefaultLogger(&L);
	core = mCoreFind(argv[1]);
	if (!core || !core->init(core)) return 1;
	mCoreInitConfig(core, NULL);
	mCoreConfigSetValue(&core->config, "gb.model", "CGB");
	mCoreConfigSetValue(&core->config, "cgb.model", "CGB");
	core->desiredVideoDimensions(core, &vw, &vh);
	if (vw < 256) vw = 256;
	if (vh < 224) vh = 224;
	video = calloc(vw * vh, sizeof(color_t));
	core->setVideoBuffer(core, video, vw);
	if (!mCoreLoadFile(core, argv[1])) return 1;
	struct VFile* sv = argc > 2 ? VFileOpen(argv[2], O_CREAT | O_RDWR) : VFileMemChunk(NULL, 0x8000);
	core->loadSave(core, sv);
	load_syms(argv[1]);
	core->reset(core);
	struct GB* gb = core->board;
	char line[4096];
	while (fgets(line, sizeof line, stdin)) {
		char cmd[32], a[256] = "", b[256] = "", c[4000] = "";
		if (line[0] == '#' || sscanf(line, "%31s %255s %255s %3999s", cmd, a, b, c) < 1) continue;
		char* rest = strstr(line, cmd) + strlen(cmd);
		if (!strcmp(cmd, "run")) {
			char* p;
			long n = strtol(rest, &p, 0);
			core->setKeys(core, keys(p));
			while (n-- > 0) { core->runFrame(core); ++frame; }
			core->setKeys(core, 0);
		} else if (!strcmp(cmd, "shot")) shot(a);
		else if (!strcmp(cmd, "regs")) regs();
		else if (!strcmp(cmd, "echo")) printf("%s", rest + 1);
		else if (!strcmp(cmd, "peek")) {
			int ad = resolve(a, NULL); long n = b[0] ? strtol(b, NULL, 0) : 1;
			for (long i = 0; i < n; ++i) hexout(core->busRead8(core, ad + i), i);
			printf("\n");
		} else if (!strcmp(cmd, "peekw")) {
			int ad = resolve(a, NULL);
			printf("%s = %d\n", a, (int16_t) (core->busRead8(core, ad) | core->busRead8(core, ad + 1) << 8));
		} else if (!strcmp(cmd, "poke")) {
			int ad = resolve(a, NULL);
			for (char* p = b; p[0] && p[1]; p += 2) { char h[3] = { p[0], p[1], 0 }; core->busWrite8(core, ad++, strtol(h, NULL, 16)); }
		} else if (!strcmp(cmd, "vram") || !strcmp(cmd, "wram")) {
			int bk = strtol(a, NULL, 0), ad = resolve(b, NULL); long n = strtol(c, NULL, 0);
			uint8_t* m = cmd[0] == 'v' ? gb->video.vram + bk * 0x2000 + (ad & 0x1FFF) : gb->memory.wram + bk * 0x1000 + (ad & 0xFFF);
			for (long i = 0; i < n; ++i) hexout(m[i], i);
			printf("\n");
		} else if (!strcmp(cmd, "wpoke")) {
			int bk = strtol(a, NULL, 0), ad = resolve(b, NULL);
			uint8_t* m = gb->memory.wram + bk * 0x1000 + (ad & 0xFFF);
			for (char* p = c; p[0] && p[1]; p += 2) { char h[3] = { p[0], p[1], 0 }; *m++ = strtol(h, NULL, 16); }
		} else if (!strcmp(cmd, "watch")) {
			int ad = resolve(a, NULL); long n = strtol(b, NULL, 0);
			char* p = strstr(rest, b) + strlen(b);
			int last = core->busRead8(core, ad);
			printf("%s = %02X at frame %ld\n", a, last, frame);
			core->setKeys(core, keys(p));
			while (n-- > 0) {
				core->runFrame(core); ++frame;
				int v = core->busRead8(core, ad);
				if (v != last) { printf("frame %ld: %02X\n", frame, v); last = v; }
			}
			core->setKeys(core, 0);
		} else if (!strcmp(cmd, "until")) {
			int ad = resolve(a, NULL); int want = strtol(b, NULL, 0); char* p; long n = strtol(c, &p, 0);
			char* q = strstr(rest, c); q = q ? q + strlen(c) : "";
			core->setKeys(core, keys(q));
			long i = 0;
			while (i < n && core->busRead8(core, ad) != want) { core->runFrame(core); ++frame; ++i; }
			core->setKeys(core, 0);
			printf("until %s=%02X: %s after %ld frames\n", a, want, i < n ? "yes" : "NO", i);
		} else if (!strcmp(cmd, "bp")) {
			int bk, ad = resolve(a, &bk); long n = b[0] ? strtol(b, NULL, 0) : 10000000, i;
			struct SM83Core* cpu = core->cpu;
			for (i = 0; i < n; ++i) {
				core->step(core);
				if (cpu->pc == ad && (ad < 0x4000 || ad >= 0x8000 || bk < 0 || gb->memory.currentBank == bk)) break;
			}
			printf("bp %s %s: ", a, i < n ? "hit" : "NOT HIT"); regs();
		} else if (!strcmp(cmd, "save") || !strcmp(cmd, "load")) {
			struct VFile* vf = VFileOpen(a, cmd[0] == 's' ? O_CREAT | O_TRUNC | O_RDWR : O_RDONLY);
			bool ok = vf && (cmd[0] == 's' ? mCoreSaveStateNamed(core, vf, SAVESTATE_SAVEDATA) : mCoreLoadStateNamed(core, vf, SAVESTATE_SAVEDATA));
			if (vf) vf->close(vf);
			if (!ok) printf("%s %s failed\n", cmd, a);
		} else printf("unknown command %s\n", cmd);
	}
	return 0;
}
