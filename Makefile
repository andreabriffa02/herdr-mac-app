SHELL := /bin/bash

.PHONY: build install clean uninstall

build:
	./scripts/build.sh

install:
	./scripts/install.sh

clean:
	rm -rf dist

uninstall:
	rm -rf "$$HOME/Applications/Herdr.app"
	@echo "Removed ~/Applications/Herdr.app"
