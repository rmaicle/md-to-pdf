DC       ?= dmd
DFLAGS   ?= -O -release -inline
PREFIX   ?= $(HOME)/.local
BINDIR   ?= $(PREFIX)/bin
SHAREDIR ?= $(PREFIX)/share

TARGET   := mdtopdf
SRCS     := cli.d preprocess.d compile.d main.d
OBJDIR   := build/obj
BIN      := build/$(TARGET)
TEMPLATE := template_doc.tex

.PHONY: all install uninstall clean

all: $(BIN)

$(BIN): $(SRCS)
	@mkdir -p build $(OBJDIR)
	$(DC) $(DFLAGS) -od=$(OBJDIR) $(SRCS) -of=$(BIN)

install: $(BIN)
	install -Dm755 $(BIN) $(BINDIR)/$(TARGET)
	install -Dm644 $(TEMPLATE) $(SHAREDIR)/$(TEMPLATE)

uninstall:
	rm -f $(BINDIR)/$(TARGET)
	rm -f $(SHAREDIR)/$(TEMPLATE)

clean:
	rm -rf build
