# mdtopdf

A fast, parallel Markdown-to-PDF documentation builder written in D, powered by Pandoc and LaTeX (`pdflatex` / `xelatex`).

## Quick Start

Run `mdtopdf` inside any document folder containing a `markdownlist.txt` file, or pass a full or partial document directory name:

```bash
mdtopdf                 # Build document in the current directory
mdtopdf dev-g           # Match partial directory name (e.g., dev-guide)
mdtopdf --draft dev-g   # Fast single-pass draft build
mdtopdf --latex-only    # Generate standalone .tex file only
mdtopdf --clean dev-g   # Force rebuild of cached tex-images
```

To view all available command-line flags, defaults, and paper/engine options, run:

```bash
mdtopdf --help
```

## Features

- **Parallel & Incremental Builds:** Renders standalone TeX vector diagrams across all CPU cores with timestamp caching (`tex-images/`), and converts frontmatter/backmatter fragments concurrently.
- **Persistent LaTeX Passes:** Runs `pdflatex` or `xelatex` directly in the output directory to preserve `.aux` and `.toc` files across runs—rerunning automatically only when cross-references change (single-pass in `--draft` mode).
- **Project Root Auto-Detection:** Walks upward for a `project.root` sentinel file to automatically route compiled artifacts to `<root>/build/doc`.
- **Smart Document Lookup:** Supports running inside a document folder directly or passing a full/partial folder name (e.g., `mdtopdf dev-g` → `dev-guide`).

## Prerequisites

- **D Compiler:** `dmd` (or `ldc2`) and `make`
- **Pandoc:** `pandoc` (and optionally `pandoc-latest`)
- **TeX Live:** `pdflatex` or `xelatex` with standard LaTeX packages (`memoir`, `tcolorbox`, `fontawesome5`, `listingsutf8`, `microtype`, `standalone`, `tikz`)
- *(Optional)* `panda.lua` filter in `/usr/local/bin/panda.lua`

## Build & Install

### User Installation (Default)
Installs the `mdtopdf` binary to `~/.local/bin` and `template_doc.tex` to `~/.local/share` (no `sudo` required):

```bash
make install
```

*(Ensure `~/.local/bin` is in your `PATH`.)*

### Clean After

Delete the temporary build directory (`build`) after installation:

```bash
make install clean
```

### System-Wide Installation
Installs to `/usr/local/bin` and `/usr/local/share`:

```bash
sudo make PREFIX=/usr/local install
```

### Uninstall & Clean
```bash
make uninstall                          # Remove user installation
sudo make PREFIX=/usr/local uninstall   # Remove system-wide installation
make clean                              # Remove local build artifacts
```

## Directory & File Conventions

Document directories use a standardized `nn-nn-` hyphen-separated naming convention so folders and files sort naturally in Table of Contents order:

```text
dev-guide/
├── markdownlist.txt                  # Ordered list of Markdown files to compile
├── imagelist.txt                     # (Optional) List of standalone .tex vector image sources
├── 00-00-metadata/
│   └── 00-development-guide.md       # YAML frontmatter & document metadata
├── 00-01-frontmatter/
│   └── 01-preface.md                 # Frontmatter chapters (or flat nn-nn-fm-preface.md)
├── 01-00-introduction/
│   ├── 01-01-physical-machine.md
│   └── 01-02-initial-setup.md
├── 99-00-appendix/
│   └── 99-01-bm-terminal-output.md   # Backmatter / appendix chapters
├── listings/                         # (Optional) External source code files included in listings
├── tex-images/                       # Standalone TikZ/LaTeX .tex diagram sources & cached renders
└── template_doc.tex                  # (Optional) Document-specific LaTeX template override
```

- **`markdownlist.txt`**:
  - Lists relative paths to Markdown files in build order.
  - **Frontmatter**: Any path inside a `*-frontmatter/` directory or containing an `fm-` tag (e.g., `00-01-fm-preface.md`) is compiled before the main body.
  - **Backmatter**: Any path inside a `*-backmatter/` or `*-appendix/` directory, or containing a `bm-` tag (e.g., `99-01-bm-appendix.md`), is compiled after the main body.
  - **Comments / Skips**: Lines prefixed with `x ` (or blank lines) are ignored.
- **`imagelist.txt` & `tex-images/`**:
  - Lists standalone `.tex` files (such as `\documentclass[convert={density=600,outext=.png}]{standalone}` TikZ diagrams) to be compiled into `tex-images/`.
  - Paths resolve relative to the document root first and automatically fall back to `tex-images/`.
- **`listings/`**:
  - Dedicated directory for external source code files referenced in code blocks.
- **`template_doc.tex`**:
  - Resolved in priority order from `./`, `~/.local/share/`, then `/usr/local/share/`.

## Vector Graphics (`tex-images/` & `imagelist.txt`)

Standalone TikZ diagrams placed in `tex-images/` and listed in `imagelist.txt` are compiled in parallel using `\documentclass{standalone}` and cached automatically based on file timestamps.

### 1. Simple Block Flowchart (`tex-images/simple-flow.tex`)

Use this minimal structure for straightforward left-to-right or top-to-bottom diagrams:

```latex
\documentclass[border=4pt]{standalone}
\usepackage{tikz}
\usetikzlibrary{arrows.meta, positioning}

\begin{document}
\begin{tikzpicture}[
    node distance=1.8cm,
    box/.style={rectangle, draw, rounded corners, fill=blue!10, minimum width=2.4cm, minimum height=0.9cm, align=center},
    arrow/.style={-{Stealth[scale=1.2]}, semithick}
]
    \node[box] (md)  {Markdown\\Sources};
    \node[box, right=of md]  (pd)  {Pandoc};
    \node[box, right=of pd]  (tex) {LaTeX\\Engine};
    \node[box, right=of tex, fill=green!10] (pdf) {PDF Output};

    \draw[arrow] (md)  -- (pd);
    \draw[arrow] (pd)  -- (tex);
    \draw[arrow] (tex) -- (pdf);
\end{tikzpicture}
\end{document}
```

### 2. Layered Pipeline Diagram (`tex-images/build-pipeline.tex`)

Use `pgfdeclarelayer` and `\begin{pgfonlayer}{background}` when grouping nodes inside shaded containers with curved or dashed routing paths (and optional `convert={density=600,outext=.png}` for raster output):

```latex
\documentclass[convert={density=600,outext=.png}]{standalone}
\usepackage{tikz}
\usetikzlibrary{shapes, arrows}

\begin{document}

\pgfdeclarelayer{background}
\pgfdeclarelayer{foreground}
\pgfsetlayers{background,main,foreground}

\tikzstyle{block} = [rectangle, draw, fill=blue!10, text width=7.5em,
    text centered, rounded corners, minimum height=2em]
\tikzstyle{file}  = [rectangle, draw, text width=7em,
    text centered, minimum height=1.5em]
\tikzstyle{line}  = [draw, semithick, color=black, -latex']

\begin{tikzpicture}[scale=2, node distance=2cm, auto]
    % Process and file nodes
    \node [block] (pdflatex) {pdflatex};
    \node [file, right of=pdflatex, node distance=4.5cm, yshift=0.4cm]  (texfiles)   {tex};
    \node [file, right of=pdflatex, node distance=4.5cm, yshift=-0.4cm] (imagefiles) {image};
    \node [block, below of=pdflatex, node distance=2cm] (pandoc) {pandoc};
    \node [file, right of=pandoc, node distance=4.5cm] (templatefile) {template};
    \node [file, below of=pandoc, node distance=2cm]   (pdffile)      {pdf file};

    % Edges
    \path [line] (pdflatex) -- (pandoc);
    \path (texfiles)     edge[bend right=8, ->, dashed, semithick, -latex'] (pdflatex);
    \path (pdflatex)     edge[bend right=8, ->, dashed, semithick, -latex'] (imagefiles);
    \path (templatefile) edge[bend left=8,  ->, dashed, semithick, -latex'] (pandoc);
    \path [line, dashed] (pandoc) -- node [right, yshift=-0.3cm] {output} (pdffile);

    \path (pdflatex.north)+(0.0,0.3) node {mdtopdf};

    % Shaded background container
    \begin{pgfonlayer}{background}
        \path (pdflatex.north west)+(-0.3,0.5) node (a) {};
        \path (pandoc.south east)+(0.3,-0.3)  node (b) {};
        \path[fill=yellow!20, rounded corners, draw=black!50, dashed]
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

Then reference the compiled PDF/PNG output in your Markdown chapters (Pandoc resolves `tex-images/` automatically via `--resource-path`):

```markdown
![Build Pipeline Architecture](build-pipeline.pdf){width=80%}
```

## YAML Frontmatter Variables

Include a YAML metadata block at the top of your primary Markdown file to populate the title page, copyright page, and PDF document properties:

```yaml
---
title: "Development Guide"
shorttitle: "Dev Guide"
subtitle: "System & Toolchain Setup"
client: "Codespheare"
doctype: "Technical Manual"
version: "0.1.0"
date: "2019 -- 2026"
author_heading: "Prepared by"
author:
  - name: "Ricardo Maicle"
    title: "Principal Engineer"
    company: "Codespheare"
    email: "rmaicle@gmail.com"
copyright: "Copyright 2019--2026 Ricardo Maicle"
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

When authoring mixed Markdown/LaTeX files, the following custom callout environments, inline helpers, and listing styles are available:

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
`pdflatex` only supports standard 8-bit text encodings and cannot natively render color emojis (such as `🔴`) or extended Unicode symbols.
- **Fix 1:** Switch to XeLaTeX with `--engine xelatex`.
- **Fix 2:** If using `pdflatex`, map the character in `template_doc.tex` using `newunicodechar`:
  ```latex
  \(\usepackage{newunicodechar} \newunicodechar{🔴}{\textcolor{red}{\ensuremath{\bullet}}} \%\%\)MAGIT_PARSER_PROTECT%%  ```

### Section Numbers Start with `0.1`, `0.2`, etc.
This occurs when top-level Markdown headings are written as `##` instead of `#`, or when Pandoc's `--top-level-division=chapter` and `--number-sections` flags are omitted while using a chapter-based class (`memoir` / `book`).
- **Fix:** Start each main chapter file with a single `# Chapter Title` heading (`mdtopdf` automatically passes `--top-level-division=chapter` and `--number-sections`). Use `# Preface {-}` for unnumbered frontmatter chapters.

### Raw `\#\# Heading` Appears Inline in Text
Pandoc requires a blank line before ATX headings (`#`, `##`, `###`) when `+blank_before_header` is active.
- **Fix:** Add an empty line before the Markdown heading so it isn't parsed as literal characters inside the preceding paragraph.

### `LaTeX Warning: Hyper reference '...' undefined`
An internal Markdown link (e.g., `[Section](#section-id)`) points to an anchor ID that does not exist in any included Markdown file, which also forces `pdflatex` to run all 3 passes on every non-draft build.
- **Fix:** Ensure the target heading defines `{#section-id}` (or matches Pandoc's auto-generated heading slug), or replace it with an external URL.

### `LaTeX Warning: Unused global option(s): [10,letter,titlepage]`
`memoir` expects unit suffixes (`10pt`, `letterpaper`) rather than bare values (`10`, `letter`), and ignores `titlepage`.
- **Fix:** Ensure `template_doc.tex` formats Pandoc variables as `$fontsize$pt` and `$papersize$paper`.

### Cached `tex-images` Not Updating After Editing a `.tex` Diagram
`mdtopdf` skips re-rendering `.tex` diagrams whose cached `.pdf` in `tex-images/` is newer than the `.tex` source file.
- **Fix:** Run `mdtopdf --clean <doc-id>` to clear the `tex-images/` cache and force a fresh render of all standalone vector diagrams.
