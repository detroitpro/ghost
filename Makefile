SHELL := bash
.ONESHELL:
.SHELLFLAGS := -euo pipefail -c
.PHONY: help check test lint try try-gnome package version release nightly-install nightly-remove nightly-status

help: ## what there is
	@grep -hE '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | expand -t 18

check: lint test ## all that needs no desktop, before you push
	blood/apps/linux/test.sh

lint: ## Blood's checks, and the ones for Python
	cd blood && blood check && blood lint
	cd .. && uv run ruff check . && uv run ruff format --check . && python3 tools/version.py check

test: ## the unit tests
	(cd blood && blood test)
	uv run pytest -q

try: ## Ghost on your own desktop, next to an installed one
	blood/apps/linux/try.sh

try-gnome: ## dictates in a GNOME session nobody sees
	blood/apps/linux/gnome/test.sh

package: ## the .deb and the .AppImage, in dist/
	blood/apps/linux/package.sh "$$(python3 -c 'import tomllib; print(tomllib.load(open("pyproject.toml","rb"))["project"]["version"])')" dist

version: ## show the version, or write it with V=YYYY.M.N or V=next
	if [[ -z "$(V)" ]]; then python3 tools/version.py; exit; fi
	if [[ "$(V)" == next ]]; then git fetch --quiet --tags origin || echo "couldn't fetch tags; counting the local ones"; fi
	python3 tools/version.py set "$(V)"

release: ## on main, once the version's pull request is merged: make the tag. Pushes nothing
	python3 tools/version.py release

NIGHTLY := $(HOME)/.local/share/ghost-nightly
UNITS := $(HOME)/.config/systemd/user
nightly-install: ## a release every night in which something was merged
	install -D -m 755 scripts/nightly-release.sh $(NIGHTLY)/nightly-release.sh
	mkdir -p $(UNITS)
	install -m 644 infra/systemd/ghost-nightly-release.service infra/systemd/ghost-nightly-release.timer $(UNITS)/
	systemctl --user daemon-reload
	systemctl --user enable --now ghost-nightly-release.timer
	systemctl --user list-timers ghost-nightly-release.timer --no-pager

nightly-remove: ## no more of that
	systemctl --user disable --now ghost-nightly-release.timer || true
	rm -f $(UNITS)/ghost-nightly-release.service $(UNITS)/ghost-nightly-release.timer
	rm -rf $(NIGHTLY)
	systemctl --user daemon-reload

nightly-status: ## when the next one is, and how the last one went
	systemctl --user list-timers ghost-nightly-release.timer --no-pager
	journalctl --user -u ghost-nightly-release.service -n 20 --no-pager
