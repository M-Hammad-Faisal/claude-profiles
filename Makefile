PREFIX ?= $(HOME)/.local

.PHONY: install uninstall test lint app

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
