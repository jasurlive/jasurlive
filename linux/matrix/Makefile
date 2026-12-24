CFLAGS ?= -O2 -Wall -Wextra
PREFIX ?= $(HOME)/.local

matrix: matrix.c

install: matrix
	install -Dm755 matrix "$(DESTDIR)$(PREFIX)/bin/matrix"

uninstall:
	rm -f "$(DESTDIR)$(PREFIX)/bin/matrix"

clean:
	rm -f matrix

.PHONY: install uninstall clean
