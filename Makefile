PREFIX ?= $(HOME)/.local

.PHONY: install uninstall test lint app dist

install:
	install -d "$(PREFIX)/bin"
	install -m 755 bin/claude-profiles "$(PREFIX)/bin/claude-profiles"

uninstall:
	rm -f "$(PREFIX)/bin/claude-profiles"

test:
	./tests/run.sh

lint:
	shellcheck --severity=warning bin/claude-profiles tests/run.sh

app:
	./app/build.sh

# Zip the app for sharing: build/Claude-Profiles-<version>.zip
dist: app
	ditto -c -k --keepParent "build/Claude Profiles.app" "build/Claude-Profiles-$$(sed -n 's/^VERSION="\(.*\)"/\1/p' bin/claude-profiles).zip"
