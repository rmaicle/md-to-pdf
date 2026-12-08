# Build mdtopdf:
#   make install
#   make install clean
#   make VERSION=0.2.0 install
#   make docs
#
# Fetch pandoc from GitHub:
#   make install-pandoc                     # Fetches and installs the latest Pandoc release as pandoc-latest
#   make PANDOC_VER=3.14 install-pandoc     # Installs a specific Pandoc version
#   make uninstall-pandoc                   # Removes pandoc-latest and its man page

DC       ?= dmd
DFLAGS   ?= -O -release -inline
PREFIX   ?= $(HOME)/.local
BINDIR   ?= $(PREFIX)/bin
SHAREDIR ?= $(PREFIX)/share
MANDIR   ?= $(SHAREDIR)/man/man1

TARGET    := mdtopdf
SRCDIR    := src
SRCS      := $(SRCDIR)/cli.d $(SRCDIR)/preprocess.d $(SRCDIR)/compile.d $(SRCDIR)/main.d
OBJDIR    := build/obj
BIN       := build/$(TARGET)
VERFILE   := build/version.txt
TPLDIR    := templates
TEMPLATES := $(wildcard $(TPLDIR)/*.tex)

VERSION   = $(shell [ -f .version ] && cat .version || git describe --tags --always --dirty 2>/dev/null || echo "0.1.0-dev")
DISTNAME  = $(TARGET)-$(strip $(VERSION))

.PHONY: all install uninstall clean install-pandoc uninstall-pandoc docs force-version dist

all: $(BIN)

$(VERFILE): force-version
	@mkdir -p build
	@printf '%s\n' "$(VERSION)" | cmp -s - $@ || printf '%s\n' "$(VERSION)" > $@

$(BIN): $(SRCS) $(VERFILE)
	@mkdir -p build $(OBJDIR)
	$(DC) $(DFLAGS) -I$(SRCDIR) -Jbuild -od=$(OBJDIR) $(SRCS) -of=$(BIN)

install: $(BIN)
	install -Dm755 $(BIN) $(BINDIR)/$(TARGET)
	@for tpl in $(TEMPLATES); do \
		install -Dm644 "$$tpl" "$(SHAREDIR)/$$(basename "$$tpl")"; \
	done

uninstall:
	rm -f $(BINDIR)/$(TARGET)
	@for tpl in $(TEMPLATES); do \
		rm -f "$(SHAREDIR)/$$(basename "$$tpl")"; \
	done

clean:
	rm -rf build

docs: $(BIN)
	./$(BIN) --template $(TPLDIR)/template_doc.tex --od build/doc docs/doc-guide

dist:
	@test -n "$(strip $(VERSION))" || { echo "Error: VERSION is empty" >&2; exit 1; }
	@mkdir -p build/$(DISTNAME)
	cp -r Makefile README.md src templates docs build/$(DISTNAME)/
	printf '%s\n' "$(strip $(VERSION))" > build/$(DISTNAME)/.version
	tar -czf build/$(DISTNAME).tar.gz -C build $(DISTNAME)
	rm -rf build/$(DISTNAME)
	@echo "Created build/$(DISTNAME).tar.gz"

install-pandoc:
	@set -e; \
	VER="$(PANDOC_VER)"; \
	if [ -z "$$VER" ]; then \
		VER=$$(curl -fsSL "$(PANDOC_API)" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'); \
	fi; \
	if [ -z "$$VER" ]; then \
		echo "Error: Could not determine Pandoc version." >&2; exit 1; \
	fi; \
	TMPDIR=$$(mktemp -d); \
	trap 'rm -rf "$$TMPDIR"' EXIT; \
	URL="$(PANDOC_REPO)/releases/download/$$VER/pandoc-$$VER-linux-amd64.tar.gz"; \
	echo "Downloading Pandoc $$VER from $$URL ..."; \
	curl -fsSL "$$URL" -o "$$TMPDIR/pandoc.tar.gz"; \
	tar -xzf "$$TMPDIR/pandoc.tar.gz" -C "$$TMPDIR"; \
	install -Dm755 "$$TMPDIR/pandoc-$$VER/bin/pandoc" "$(BINDIR)/pandoc-latest"; \
	install -Dm644 "$$TMPDIR/pandoc-$$VER/share/man/man1/pandoc.1.gz" "$(MANDIR)/pandoc.1.gz"; \
	echo "Installed $$($(BINDIR)/pandoc-latest --version | head -n 1) to $(BINDIR)/pandoc-latest"

uninstall-pandoc:
	rm -f $(BINDIR)/pandoc-latest
	rm -f $(MANDIR)/pandoc.1.gz
