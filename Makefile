PREFIX ?= /usr/local

nwm: nwm.nc config.nc
	nullc nwm.nc -o nwm -lX11

install: nwm
	install -Dm755 nwm $(DESTDIR)$(PREFIX)/bin/nwm
	install -Dm644 nwm.desktop $(DESTDIR)/usr/share/xsessions/nwm.desktop

uninstall:
	rm -rf $(DESTDIR)$(PREFIX)/bin/nwm
	rm -rf $(DESTDIR)/usr/share/xsessions/nwm.desktop

clean:
	rm -f nwm

.PHONY: install uninstall clean