PREFIX ?= /usr/local

.PHONY: check install uninstall

check:
	./check-oscrypto

install: check
	install -D -m 0755 seal-to-pcr $(DESTDIR)$(PREFIX)/bin/seal-to-pcr

uninstall:
	rm -f $(DESTDIR)$(PREFIX)/bin/seal-to-pcr
