SHELL := bash
.DEFAULT_GOAL := help
ROCKS := $(HOME)/.luarocks/bin
KINDLE_MOUNT ?= /Volumes/Kindle

.PHONY: help lint test check bench simulate package deploy deploy-usb

help: ## List targets
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  %-12s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

lint: ## Static checks
	$(ROCKS)/luacheck poker.koplugin spec $(wildcard tools/*.lua tools/academy)

test: ## Unit, property and architecture tests
	$(ROCKS)/busted $(BUSTED_FLAGS)

check: lint test ## Everything that must pass before a merge

bench: ## Evaluator, equity and bot speed on this machine
	luajit tools/bench.lua

simulate: ## Bot-versus-bot hands without UI
	luajit tools/simulate.lua $(HANDS)

package: ## Zip the plugin, with its license, for a release
	rm -rf dist && mkdir dist
	cp -R poker.koplugin LICENSE dist/
	mv dist/LICENSE dist/poker.koplugin/
	cd dist && zip -qr poker.koplugin.zip poker.koplugin -x '*/._*' '*/.DS_Store'

deploy: ## Copy the plugin to the Kindle over KOReader SSH
	tools/deploy.sh

deploy-usb: ## Copy the plugin to a Kindle mounted over USB
	rsync -a --delete --exclude '._*' poker.koplugin/ $(KINDLE_MOUNT)/koreader/plugins/poker.koplugin/
	dot_clean -m $(KINDLE_MOUNT)/koreader/plugins/poker.koplugin
