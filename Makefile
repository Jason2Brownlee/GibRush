# Gib Rush. GNU make 3.81+ (including Apple's /usr/bin/make).
VERSION   = 0.8.2
QUAKE_DIR ?= $(HOME)/Games/Quake
QUAKE     ?=
QCC       ?=
MAP       ?= e1m1
SKILL     ?= 2
PACK      ?= 6
PLAY_RES  ?= 1920x1080
PLAY_MODE ?= fullscreen
REPO_URL  ?=
PYTHON    ?= python3

-include local.mk

export QUAKE_DIR QUAKE QCC MAP SKILL PACK PLAY_RES PLAY_MODE REPO_URL VERSION

.PHONY: build compiler run play release dist snapshot test clean
build:
	@$(PYTHON) scripts/project.py build

compiler:
	@sh scripts/compiler.sh

run: build
	@$(PYTHON) scripts/project.py run

play: build
	@$(PYTHON) scripts/project.py play

release: build
	@$(PYTHON) scripts/project.py release

dist: release

snapshot:
	@$(PYTHON) scripts/project.py snapshot

test:
	@$(PYTHON) scripts/project.py test

clean:
	rm -rf build dist
