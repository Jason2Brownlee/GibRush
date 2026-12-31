VERSION   = 0.9.13
QUAKE_DIR ?= $(HOME)/Games/Quake
ifeq ($(shell uname),Darwin)
QUAKE     ?= $(QUAKE_DIR)/QuakeSpasm-SDL2.app
else
QUAKE     ?= quakespasm
endif
QCC       ?= $(shell command -v fteqcc)
MAP       ?= e1m1
SKILL     ?= 2
PACK      ?= 6
PLAY_RES  ?= 1920x1080
PLAY_MODE ?= fullscreen

-include local.mk

# Only precache optional voice lines supplied with this build.
QUIP_FLAGS = $(if $(wildcard sound/rush/holycrap.wav),-DGR_HOLYCRAP=1) \
             $(if $(wildcard sound/rush/ludicrous.wav),-DGR_LUDICROUS=1) \
             $(if $(wildcard sound/rush/overflow.wav),-DGR_OVERFLOW=1) \
             $(if $(wildcard sound/rush/capitalg.wav),-DGR_CAPITALG=1)

.PHONY: build compiler install run play stage release dist snapshot clean

build:
	mkdir -p build/sound/rush
	cp sound/rush/*.wav build/sound/rush/
	rm -f build/progs.dat
	cd src && "$(QCC)" $(QUIP_FLAGS) -o ../build/progs.dat
	test -s build/progs.dat

# Build FTEQCC locally if it isn't on PATH and QCC wasn't set.
ifeq ($(QCC),)
QCC = $(CURDIR)/.tools/fteqcc
build: compiler
endif

compiler: .tools/fteqcc
.tools/fteqcc:
	mkdir -p .tools
	curl -fL https://deb.debian.org/debian/pool/main/f/fteqcc/fteqcc_20251105.orig.tar.gz -o .tools/fteqcc.tar.gz
	echo "9a2fdbd732ea251ee744a734aec546512fc13b98f83640d2d4f64760d40809f6  .tools/fteqcc.tar.gz" | shasum -a 256 -c -
	tar -xzf .tools/fteqcc.tar.gz -C .tools
	$(MAKE) -C .tools/fteqcc-20251105 qcc BASE_LDFLAGS=-lz
	cp .tools/fteqcc-20251105/fteqcc.bin $@

GAME = $(QUAKE_DIR)/gibrush-dev

install: build
	mkdir -p "$(GAME)/sound/rush"
	cp build/progs.dat "$(GAME)/"
	cp build/sound/rush/*.wav "$(GAME)/sound/rush/"

ifneq ($(filter %.app,$(QUAKE)),)
ENGINE = $(QUAKE)/Contents/MacOS/$(shell /usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$(QUAKE)/Contents/Info.plist")
else
ENGINE = $(QUAKE)
endif

# The macOS launcher parses its arguments twice.
ifneq ($(findstring .app,$(QUAKE)),)
BASEDIR = '"$(QUAKE_DIR)"'
else
BASEDIR = "$(QUAKE_DIR)"
endif

LAUNCH = "$(ENGINE)" -nolauncher -basedir $(BASEDIR) -game gibrush-dev -protocol 666
START = +deathmatch 0 +coop 0 +skill $(SKILL) +temp1 $(PACK) +map $(MAP)
SIZE = -width $(word 1,$(subst x, ,$(PLAY_RES))) -height $(word 2,$(subst x, ,$(PLAY_RES)))
ifeq ($(PLAY_MODE),fullscreen)
MODE = -fullscreen -refreshrate 60 +vid_desktopfullscreen 0
else
MODE = -window
endif

run: install
	$(LAUNCH) -window -width 1280 -height 720 $(START)

play: install
	$(LAUNCH) $(SIZE) $(MODE) +host_maxfps 144 $(START)

# Both ZIPs unpack into gibrush/ regardless of the checkout's name.
stage:
	rm -rf build/gibrush
	mkdir -p build/gibrush/src build/gibrush/sound/rush dist
	cp src/*.qc src/progs.src build/gibrush/src/
	cp sound/rush/*.wav build/gibrush/sound/rush/
	sed '1s/.*/GIB RUSH  $(VERSION)/' readme.txt > build/gibrush/readme.txt

COMMON = gibrush/src gibrush/sound gibrush/readme.txt

release: dist
dist: build stage
	cp build/progs.dat build/gibrush/
	cd build && zip -qr - $(COMMON) gibrush/progs.dat > ../dist/gibrush-$(VERSION).zip

snapshot: stage
	mkdir -p build/gibrush/images
	cp images/* build/gibrush/images/
	cp Makefile local.mk.example .gitignore README.md build/gibrush/
	cd build && zip -qr - $(COMMON) gibrush/images gibrush/Makefile \
		gibrush/local.mk.example gibrush/.gitignore gibrush/README.md > ../dist/gibrush-project-$(VERSION).zip

clean:
	rm -rf build dist
