# Build mdtopdf:
#   make install
#   make install clean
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

TARGET   := mdtopdf
SRCDIR   := src
SRCS     := $(SRCDIR)/cli.d $(SRCDIR)/preprocess.d $(SRCDIR)/compile.d $(SRCDIR)/main.d
OBJDIR   := build/obj
BIN      := build/$(TARGET)
TEMPLATE := template_doc.tex

PANDOC_REPO := https://github.com
PANDOC_API  := https://github.com

.PHONY: all install uninstall clean install-pandoc uninstall-pandoc docs

all: $(BIN)

$(BIN): $(SRCS)
	@mkdir -p build $(OBJDIR)
	$(DC) $(DFLAGS) -I$(SRCDIR) -od=$(OBJDIR) $(SRCS) -of=$(BIN)

install: $(BIN)
	install -Dm755 $(BIN) $(BINDIR)/$(TARGET)
	install -Dm644 $(TEMPLATE) $(SHAREDIR)/$(TEMPLATE)

uninstall:
	rm -f $(BINDIR)/$(TARGET)
	rm -f $(SHAREDIR)/$(TEMPLATE)

clean:
	rm -rf build

docs: $(BIN)
	./$(BIN) --od build/doc docs/doc-guide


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
