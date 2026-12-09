# mdtopdf

A fast, parallel Markdown-to-PDF documentation builder written in D,
powered by Pandoc and LaTeX (`pdflatex` / `xelatex`).

## Quick Start

Run `mdtopdf` inside any document folder containing a `markdownlist.txt`
file, or pass a full or partial document directory name:

```bash
mdtopdf                 # Build document in the current directory
mdtopdf dev-g           # Match partial directory name (e.g., dev-guide)
mdtopdf --draft dev-g   # Fast single-pass draft build
mdtopdf --latex-only    # Generate standalone .tex file only
mdtopdf --clean dev-g   # Force rebuild of cached tex-images
```

To view all available command-line flags, defaults, and paper/engine
options, run:

```bash
mdtopdf --help
```

## Reproducible Builds

By default, non-draft `mdtopdf` runs compile with the LaTeX `final` class option using your current system clock for PDF metadata and `\DTMnow` colophon timestamps. To produce byte-for-byte identical release PDFs across machines and rebuilds, pass `--final`:

```bash
# Reproducible build using the latest Git commit touching the document folder (default)
mdtopdf --final dev-g

# Reproducible build using the latest Git commit across the entire repository (HEAD)
mdtopdf --final --repo-epoch dev-g

# Reproducible build pinned to an explicit Unix timestamp
SOURCE_DATE_EPOCH=1735689600 mdtopdf --final dev-g
```

### How `SOURCE_DATE_EPOCH` Is Resolved

When `--final` is enabled, `mdtopdf` sets `FORCE_SOURCE_DATE=1` and resolves `SOURCE_DATE_EPOCH` in the following priority order:

1. **Environment Variable:** Uses `SOURCE_DATE_EPOCH` from the shell environment if already set.
2. **Git Commit Timestamp:**
   - **Folder-scoped (default):** Queries `git log -1 --format=%ct -- .` inside the document directory so unrelated commits elsewhere in the repository do not alter the PDF hash.
   - **Repo-wide (`--repo-epoch`):** Queries `git log -1 --format=%ct` at `HEAD` for synchronized monorepo releases.
3. **Fallback:** Defaults to `0` (`1970-01-01 00:00:00 UTC`) when building outside a Git repository.

### Generating `SOURCE_DATE_EPOCH` Values

```bash
date +%s                                # Current time in Unix epoch seconds
date -u -d "2025-01-01 00:00:00" +%s    # Specific UTC date and time (1735689600)
date -d "2026-12-03 22:30:00 +0800" +%s # Specific local date and time
git log -1 --format=%ct                 # Latest Git commit timestamp
git log -1 --format=%ct v1.0.0          # Timestamp of a specific Git tag
date -u -d @1735689600                  # Convert an epoch value back to UTC date
```

*(Note: `--draft` and `--final` are mutually exclusive.)*


## Features

- **Parallel & Incremental Builds:** Renders standalone TeX vector diagrams
  across all CPU cores with timestamp caching (`tex-images/`), and converts
  frontmatter/backmatter fragments concurrently.
- **Clean Multi-Pass LaTeX Builds:** Runs `pdflatex` or `xelatex` directly in
  the output directory—rerunning automatically only when cross-references
  change (single-pass in `--draft` mode) and cleaning up `.aux`, `.log`, and
  `.toc` artifacts afterward (retained when `--debug` is passed).
- **Project Root Auto-Detection:** Walks upward for a `project.root` sentinel
  file to automatically route compiled artifacts to `<root>/build/doc`.
- **Smart Document Lookup:** Supports running inside a document folder
  directly or passing a full/partial folder name (e.g., `mdtopdf dev-g`
  → `dev-guide`).

## Prerequisites

- **D Compiler:** `dmd` (or `ldc2`) and `make`
- **Pandoc:** `pandoc` (and optionally `pandoc-latest`)
- **TeX Live:** `pdflatex` or `xelatex` with standard LaTeX packages
  (`memoir`, `tcolorbox`, `fontawesome5`, `listingsutf8`, `microtype`,
  `standalone`, `tikz`)
- *(Optional)* `panda.lua` filter in `/usr/local/bin/panda.lua`

## Installation

### Option 1: Precompiled Linux Binary (GitHub Releases)

1. Download the latest `mdtopdf-<version>-linux-amd64.tar.gz` archive from the [Releases](../../releases) page.
2. Extract the archive and copy the binary and templates to your local prefix:

   ```bash
   tar -xzf mdtopdf-*-linux-amd64.tar.gz
   cd mdtopdf-*-linux-amd64
   install -Dm755 bin/mdtopdf ~/.local/bin/mdtopdf
   install -Dm644 share/*.tex ~/.local/share/
   ```

   *(Ensure `~/.local/bin` is in your `PATH`.)*

### Option 2: Build from Source

Clone the repository (or extract the `mdtopdf-<version>.tar.gz` source archive) and run `make install`:

```bash
make install
```

By default, this installs:
* Binary to `~/.local/bin/mdtopdf`
* LaTeX templates (`templates/*.tex`) to `~/.local/share/`

To install system-wide instead, override `PREFIX`:

```bash
sudo make PREFIX=/usr/local install
```

To remove installed files:

```bash
make uninstall
```

### Optional: Installing Latest Pandoc Locally

If your distribution's Pandoc package is outdated, `mdtopdf` includes a helper target to fetch the latest Pandoc binary into `~/.local/bin/pandoc-latest`:

```bash
make install-pandoc
```

You can then invoke it via `mdtopdf --use-latest`.

### TeX Live Packages (Debian / Ubuntu / Arch)

If you install a minimal TeX Live distribution instead of `texlive-full`, ensure the following package groups are installed so `template_doc.tex` and `doc-guide` compile without missing `.sty` or font errors:

* **Debian / Ubuntu:**
  ```bash
  sudo apt-get install -y \
    lmodern \
    texlive-latex-base \
    texlive-latex-recommended \
    texlive-latex-extra \
    texlive-fonts-recommended \
    texlive-fonts-extra \
    texlive-plain-generic \
    texlive-xetex
  ```
* **Arch / Manjaro:**
  ```bash
  sudo pacman -S --needed \
    texlive-basic \
    texlive-latex \
    texlive-latexrecommended \
    texlive-latexextra \
    texlive-fontsrecommended \
    texlive-fontsextra \
    texlive-plaingeneric \
    texlive-xetex
  ```

| Package Group | Provides (Required By) |
| :--- | :--- |
| `lmodern` | Latin Modern TFM fonts (`ec-lmtt10`) |
| `texlive-fonts-extra` | Bera Mono (`beramono.sty`) and extended font sets |
| `texlive-plain-generic` | `listofitems.sty` and generic macro helpers |
| `texlive-latex-extra` & `texlive-latex-recommended` | Page layout, tables, code listings, and graphics packages |
| `texlive-xetex` | Optional `xelatex` engine (`--engine xelatex`) |

## Usage

Run `mdtopdf` inside a document directory containing `markdownlist.txt`:

```bash
mdtopdf
```

Or run from a parent directory using an exact folder name or partial `doc-id` prefix:

```bash
mdtopdf dev-g
```

### Common Options

| Flag | Description |
| :--- | :--- |
| `--output-in-place` | Write output PDF/LaTeX directly into the input directory (ignoring `project.root`) |
| `--od <dir>` | Write output files to a specific directory |
| `--of <name>` | Set output filename (without extension) |
| `--draft` | Fast single-pass draft build |
| `--final` | Reproducible release build using `SOURCE_DATE_EPOCH` |
| `--latex` / `--latex-only` | Keep intermediate `.tex` file or skip PDF compilation |
| `--template <file>` | Select a custom LaTeX template (default: `template_doc.tex`) |
| `--list-templates` | List available templates across Document, User, and Global paths |
| `--engine <name>` | Choose `pdflatex` (default) or `xelatex` |
| `--clean` | Force rebuild of cached `tex-images` |
| `--help` | Display full usage details and examples |

## Template Resolution Order

When `--template <filename>` is passed without a directory path, `mdtopdf` searches in priority order:

1. **Document directory:** `<inputDir>/<filename>`
2. **User directory:** `~/.local/share/<filename>`
3. **Global directory:** `/usr/local/share/<filename>`

Run `mdtopdf --list-templates` to inspect all discovered templates and see which file is currently active.

## Building Documentation

To compile the included user guide (`docs/doc-guide`) into `build/doc/doc-guide.pdf`:

```bash
make docs
```

## Directory & File Conventions

Document directories use a standardized `nn-nn-` hyphen-separated naming convention so folders and files sort naturally in Table of Contents order:

```text
dev-guide/
├── markdownlist.txt                  # Ordered list of Markdown files to compile
├── imagelist.txt                     # (Optional) List of standalone .tex vector image sources
├── 00-00-metadata/
│   └── 00-01-development-guide.md    # YAML frontmatter & document metadata
├── 00-01-frontmatter/
│   └── 00-01-preface.md              # Frontmatter chapters (or flat nn-nn-fm-preface.md)
├── 01-00-introduction/
│   ├── 01-00-introduction.md
│   └── 01-03-initial-configuration.md
├── 99-00-appendix/
│   └── 99-01-bm-terminal-output.md   # Backmatter / appendix chapters
├── images/                           # Static images (.jpeg, .png, .eps) & standalone TikZ .tex sources
├── tex-images/                       # Auto-generated build cache for compiled .tex vector graphics
├── listings/                         # (Optional) External source code files included in listings
└── template_doc.tex                  # (Optional) Document-specific LaTeX template override
```

- **`markdownlist.txt`**:
  - Lists relative paths to Markdown files in build order.
  - **Frontmatter**: Any path inside a `*-frontmatter/` directory or containing an `fm-` tag (e.g., `00-01-fm-preface.md`) is compiled before the main body.
  - **Backmatter**: Any path inside a `*-backmatter/` or `*-appendix/` directory, or containing a `bm-` tag (e.g., `99-01-bm-appendix.md`), is compiled after the main body.
  - **Comments & Skips**: Blank lines, `#` comments (full-line or inline), and lines prefixed with `x ` are ignored.
- **`images/`, `imagelist.txt` & `tex-images/`**:
  - Place both static images (`.jpeg`, `.png`, `.eps`) and standalone TikZ/LaTeX `.tex` diagram sources inside `images/`.
  - Reference static images in Markdown as `![Caption](images/example.jpeg)` (omit any leading `./` so `\graphicspath` and `TEXINPUTS` resolve them cleanly when building into `<project.root>/build/doc`).
  - List standalone `.tex` diagram files in `imagelist.txt` (e.g., `images/build-pipeline.tex`); `mdtopdf` compiles them in parallel and caches the resulting `.pdf`/`.png` assets in `tex-images/`.
- **`listings/`**:
  - Dedicated directory for external source code files referenced in `\lstinputlisting`.
  - Reference files as `{listings/example.cpp}` or `{example.cpp}` **without** a leading `./` (TeX's `kpathsea` treats `./` as relative to the `build/doc/` output directory and bypasses `TEXINPUTS`).
- **`template_doc.tex`**:
  - Resolved in priority order from `<inputDir>/`, `~/.local/share/`, then `/usr/local/share/`.


### Sample `markdownlist.txt`

```text
# Document YAML metadata and title page configuration
00-00-metadata/00-01-development-guide.md

# Frontmatter (compiled before main body)
00-01-frontmatter/00-01-preface.md          # Unnumbered preface chapter

# Main chapters
01-00-introduction/01-00-introduction.md
01-00-introduction/01-03-initial-configuration.md
02-00-release/02-00-release.md
x 02-00-release/02-01-deprecated-notes.md   # Skipped draft or deprecated file

# Backmatter & appendices (compiled after \appendix)
99-00-appendix/99-01-bm-terminal-output.md
x 99-00-appendix/99-02-bm-draft-notes.md
```

### How `mdtopdf` Parses This List

| Line / Pattern | Parser Behavior | Resulting Role |
| :--- | :--- | :--- |
| Blank lines & `# ...` comments | Stripped/ignored by `readListEntries()` | Visual grouping & inline documentation |
| `x 02-00-release/...` | Ignored (`trimmed.startsWith("x ")`) | Skipped draft or deprecated file |
| `00-01-frontmatter/00-01-preface.md` | Matched by `frontmatter/` (or `fm-` tag) | Compiled in parallel, injected via `--include-before-body` (omitted when `--no-frontmatter` is used) |
| `00-00-metadata/...` through `02-00-release/...` | Standard content path (no frontmatter/backmatter match) | Passed in exact listed order as main body inputs to Pandoc |
| `99-00-appendix/99-01-bm-terminal-output.md` | Matched by `appendix/` and `bm-` tag | Compiled in parallel, injected via `--include-after-body` after `\appendix` (omitted when `--no-backmatter` is used) |

## Vector Graphics (`tex-images/` & `imagelist.txt`)

Standalone TikZ diagrams placed in `tex-images/` and listed in `imagelist.txt`
are compiled in parallel using `\documentclass{standalone}` and cached
automatically based on file timestamps.

### 1. Simple Block Flowchart (`tex-images/simple-flow.tex`)

Use this minimal structure for straightforward left-to-right or top-to-bottom
diagrams:

```latex
\documentclass[border=4pt]{standalone}
\usepackage{tikz}
\usetikzlibrary{arrows.meta, positioning}

\begin{document}
\begin{tikzpicture}[
    node distance = 1.8cm,
    box/.style = {
        rectangle,
        draw,
        rounded corners,
        fill=blue!10,
        minimum width=2.4cm,
        minimum height=0.9cm,
        align=center
    },
    arrow/.style = {
        -{Stealth[scale=1.2]},
        semithick
    }
]
    \node[box]                  (md)  {Markdown\\Sources};
    \node[box, right=of md]     (pd)  {Pandoc};
    \node[box, right=of pd]     (tex) {LaTeX\\Engine};
    \node[box, right=of tex, fill=green!10] (pdf) {PDF Output};

    \draw[arrow] (md)  -- (pd);
    \draw[arrow] (pd)  -- (tex);
    \draw[arrow] (tex) -- (pdf);
\end{tikzpicture}
\end{document}
```

### 2. Layered Pipeline Diagram (`tex-images/build-pipeline.tex`)

Use `pgfdeclarelayer` and `\begin{pgfonlayer}{background}` when grouping
nodes inside shaded containers with curved or dashed routing paths (and
optional `convert={density=600,outext=.png}` for raster output):

```latex
\documentclass[border=4pt]{standalone}
\usepackage{tikz}
\usetikzlibrary{shapes,arrows,arrows.meta}
\usepackage[T1]{fontenc}\usepackage{helvet}\renewcommand{\familydefault}{\sfdefault}

% http://www.texample.net/tikz/examples/inertial-navigation-system/

\begin{document}

% We need layers to draw the block diagram
\pgfdeclarelayer{background}
\pgfdeclarelayer{foreground}
\pgfsetlayers{background,main,foreground}

\tikzstyle{block} = [rectangle, draw, fill=blue!10, text width=7.5em,
    text centered, rounded corners, minimum height=2em]
\tikzstyle{file} = [rectangle, draw, text width=7em,
    text centered, minimum height=1.5em]
\tikzstyle{line} = [draw, semithick, color=black, -latex']
\tikzstyle{cloud} = [draw, ellipse,fill=red!20, node distance=2.5cm,
    minimum height=2em]

\begin{tikzpicture}[scale=2, node distance=2cm, auto, font=\small]
    % Place nodes
    \node [block] (pandoc) {pandoc};
    \node [file, right of=pandoc, node distance=4.5cm, yshift=0.0cm] (markdown) {markdown};
    \node [file, left of=pandoc, node distance=4.5cm, yshift=0.0cm] (template) {template};
    \node [block, below of=markdown, node distance=1.5cm] (pp) {preprocessor};
    \node [file, below of=template, node distance=1.5cm, yshift=0.0cm] (tex) {tex};
    \node [file, below of=tex, node distance=1.5cm, yshift=0.0cm] (tex-image) {tex-image};
    \node [block, below of=pandoc, node distance=3cm] (latex) {latex};
    \node [file, right of=latex, node distance=4.5cm, yshift=-0.0cm] (image) {image};
    \node [file, below of=latex, node distance=2cm] (pdf) {pdf};

    % Draw edges
    \path (pandoc) edge[-{Latex}, dashed, semithick] (latex);
    \path (tex-image) edge[bend right=0, -{Latex}, solid, semithick] node {} (latex);
    \path (template) edge[bend right=0, -{Latex}, solid, semithick] node {} (pandoc);
    \path (markdown) edge[bend left=0, -{Latex}, solid, semithick] node {} (pandoc);
    \path (pp) edge[bend left=15, {Latex}-{Latex}, semithick] node {} (pandoc);
    \path (pandoc) edge[bend left=15, -{Latex}, dashed, semithick] node {} (tex);
    \path (tex) edge[bend left=15, -{Latex}, dashed, semithick] node {} (latex);
    \path (image) edge[bend left=0, -{Latex}, solid, semithick] node {} (latex);
    \path (latex) edge[bend right=30, -{Latex}, dashed, semithick] node {} (image);
    \path (latex) edge[-{Latex}, solid, semithick] (pdf);

    % Draw boundary box
    \path (pandoc.north)+(0.0,0.3) node (buildscript) {build script};

    % Now it's time to draw the colored IMU and INS rectangles.
    % To draw them behind the blocks we use pgf layers. This way we
    % can use the above block coordinates to place the backgrounds
    \begin{pgfonlayer}{background}
        \path (pandoc.north west)+(-0.3,0.5) node (a) {};
        \path (latex.south east)+(0.3,-0.3) node (b) {};
        \path[fill=yellow!20,rounded corners, draw=black!50, dashed]
            (a) rectangle (b);
    \end{pgfonlayer}
\end{tikzpicture}
\end{document}
```

### Including Compiled Diagrams in Markdown

Add the `.tex` paths to `imagelist.txt`:

```text
tex-images/simple-flow.tex
tex-images/build-pipeline.tex
```

Then reference the compiled PDF/PNG output in your Markdown chapters
(Pandoc resolves `tex-images/` automatically via `--resource-path`):

```markdown
![Build Pipeline Architecture](build-pipeline.pdf){width=80%}
```

## YAML Frontmatter Variables

Include a YAML metadata block at the top of your primary Markdown file
to populate the title page, copyright page, and PDF document properties:

```yaml
---
title: "Development Guide"
shorttitle: "Dev Guide"
subtitle: "System & Toolchain Setup"
client: "Codespheare"
doctype: "Technical Manual"
version: "0.1.0"
date: "2019-2026"
author_heading: "Prepared by"
author:
  - name: "John Doe"
    title: "Principal Engineer"
    company: "Codespheare"
    email: "johndoe@gmail.com"
copyright: "Copyright 2019-2026 John Doe"
cc_license_image: true
license_text: "Licensed under Creative Commons Attribution-NonCommercial-ShareAlike 4.0."
license_attribution: "You must give appropriate credit."
license_translations: "Translations must retain the original notice."
license_adaptations: "Adaptations must be shared under the same license."
source: "Generated from project Markdown sources."
distribution: |
  Distribution limited only for internal use.
  No copies or reproduction in whole or in part may be shared outside the company.
---
```

### Supported YAML Keys

| Key | Description |
| :--- | :--- |
| `title` / `shorttitle` | Document title on the cover page, running header, copyright page, and PDF bookmark (`shorttitle` overrides bookmark text). |
| `subtitle` | Optional subtitle rendered below the main title and on the copyright page. |
| `client` | Organization or client name displayed on the cover page. |
| `doctype` | Document classification label rendered below the title rule. |
| `version` | Document version string (automatically prefixed with `Draft` when `--draft` is passed). |
| `date` | Publication year or date range displayed on the cover page. |
| `author` / `author_heading` | List of author objects (`name`, `title`, `company`, `email`) and optional section heading. |
| `copyright` / `source` | Copyright statement and optional source origin note on the copyright page. |
| `cc_license_image` | Boolean flag to include the Creative Commons license graphic (`cc_by_nc_sa_40.eps`). |
| `license_text` | General license description on the copyright page. |
| `license_attribution` / `license_translations` / `license_adaptations` | Specific Creative Commons license clauses (`Attribution`, `Translations`, `Adaptations`). |
| `distribution` | Confidentiality or distribution notice anchored to the bottom of the cover page. |
| `title-meta` / `author-meta` / `keywords` | PDF hyperref metadata properties (`pdftitle`, `pdfauthor`, `pdfkeywords`). |

*(Note: Layout and build toggles such as `fontsize`, `papersize`, `is_draft`, `is_ms`, `show_frame`, `with_copyright`, `with_lof`, and `with_lot` are injected automatically by `mdtopdf` from your CLI flags.)*

## Custom LaTeX Macros & Environments (`template_doc.tex`)

When authoring mixed Markdown/LaTeX files, the following custom callout
environments, inline helpers, and listing styles are available:

### Callout Side Boxes (`tcolorbox` + `fontawesome5`)
All icon callout environments accept an optional title (`\begin{inote}[Title] ... \end{inote}`):

| Environment | Icon | Accent Color | Purpose |
| :--- | :--- | :--- | :--- |
| `\begin{iside}` | *(None)* | Cyan | Plain tinted sidebar callout without icon or title bar |
| `\begin{inote}[Title]` | `\faInfoCircle` | Blue | General informational note |
| `\begin{itip}[Title]` | `\faLightbulb` | Yellow | Helpful tip or best practice |
| `\begin{itodo}[Title]` | `\faClipboardCheck` | Cyan | Pending task or action item |
| `\begin{iimportant}[Title]` | `\faExclamationCircle` | Green | Important requirement or highlight |
| `\begin{iwarning}[Title]` | `\faExclamationTriangle` | Orange | Warning or non-blocking hazard |
| `\begin{icaution}[Title]` | `\faSkullCrossbones` | Red (dark) | Critical caution |
| `\begin{ipitfall}[Title]` | `\faTimesCircle` | Red | Common pitfall or error to avoid |

### Inline & Code Listing Helpers
Inside `lstlisting` blocks (which use `@` as the escape character, e.g., `@\Note{...}@`), the following macros and styles are defined:

- **`\Note{text}`**: Renders an inline callout arrow (`➤`) followed by `text` (formatted in typewriter font under XeTeX).
- **Command & Terminal Styling**:
  - `\CMDb` / `\OUTb`: Bold terminal command or output text.
  - `\CMDi` / `\OUTi`: Italicized terminal command or output text.
  - `\CMDe` / `\OUTe`: Bold-italicized terminal command or output text.
- **Source Listing Styling**:
  - `\LSTb`, `\LSTi`, `\LSTe`: Bold, italic, and bold-italic styles scaled for source code blocks.
- **Heading Inline Code Sizing**:
  - `\codesecone{...}` through `\codesecfive{...}`: Relative-scaled monospace formatting for section and subsection titles.
- **Code Block Styles (`\begin{lstlisting}[style=...]`)**:
  - `terminal`: Default shell/console styling (`zlmtt` / monospace, indented `14pt`).
  - `listing` / `syntax`: Source code styling with syntax coloring (`NavyBlue` keywords, `Brown` strings, `Green` comments).
  - `listingcap`: Framed code block with rounded corners and shaded caption header (`ListingCaptionColor`).
  - `plain`: Unindented terminal block (`xleftmargin=0ex`).
- **Definition List Code Environments**:
  - `\begin{latexlisting}` and `\begin{latexlistingnum}`: Margin-aligned verbatim code environments for embedding code blocks inside definition lists.

## Troubleshooting

### `Unicode character ... not set up for use with LaTeX`

`pdflatex` only supports standard 8-bit text encodings and cannot natively
render color emojis (such as `🔴`) or extended Unicode symbols.
- **Fix 1:** Switch to XeLaTeX with `--engine xelatex`.
- **Fix 2:** If using `pdflatex`, map the character in `template_doc.tex`
  using `newunicodechar`:

  ```latex
  \usepackage{newunicodechar}
  \newunicodechar{🔴}{\textcolor{red}{\ensuremath{\bullet}}}
  ```

### Section Numbers Start with `0.1`, `0.2`, etc.

This occurs when top-level Markdown headings are written as `##` instead of `#`, or when Pandoc's `--top-level-division=chapter` and `--number-sections` flags are omitted while using a chapter-based class (`memoir` / `book`).
- **Fix:** Start each main chapter file with a single `# Chapter Title`
    heading (`mdtopdf` automatically passes `--top-level-division=chapter`
    and `--number-sections`). Use `# Preface {-}` for unnumbered frontmatter
    chapters.

### Raw `\#\# Heading` Appears Inline in Text

Pandoc requires a blank line before ATX headings (`#`, `##`, `###`) when
`+blank_before_header` is active.
- **Fix:** Add an empty line before the Markdown heading so it isn't
  parsed as literal characters inside the preceding paragraph.

### `LaTeX Warning: Hyper reference '...' undefined`

An internal Markdown link (e.g., `[Section](#section-id)`) points to an
anchor ID that does not exist in any included Markdown file, which also
forces `pdflatex` to run all 3 passes on every non-draft build.
- **Fix:** Ensure the target heading defines `{#section-id}` (or matches
  Pandoc's auto-generated heading slug), or replace it with an external
  URL.

### `LaTeX Warning: Unused global option(s): [10,letter,titlepage]`

`memoir` expects unit suffixes (`10pt`, `letterpaper`) rather than bare values (`10`, `letter`), and ignores `titlepage`.
- **Fix:** Ensure `template_doc.tex` formats Pandoc variables as `$fontsize$pt` and `$papersize$paper`.

### Cached `tex-images` Not Updating After Editing a `.tex` Diagram

`mdtopdf` skips re-rendering `.tex` diagrams whose cached `.pdf` in `tex-images/` is newer than the `.tex` source file.
- **Fix:** Run `mdtopdf --clean <doc-id>` to clear the `tex-images/` cache and force a fresh render of all standalone vector diagrams.

### `Package Listings Error: File './listings/...' not found`

When outputting to `<project.root>/build/doc`, `pdflatex` runs inside `build/doc/`. TeX's `kpathsea` path resolver treats any path prefixed with `./` as strictly relative to the working directory (`build/doc/`) and skips searching `TEXINPUTS`.
- **Fix:** Omit the leading `./` and write `\lstinputlisting{listings/example.cpp}` or `\lstinputlisting{example.cpp}` so LaTeX resolves it from your document's `listings/` directory via `TEXINPUTS`.
