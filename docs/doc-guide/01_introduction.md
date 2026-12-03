# Introduction

This document is a guide in the preparation and generation of _PDF_
documents from _Markdown_ source files.
This chapter provides a brief introduction to the technologies involved
in the production process.



## Document Processing

The following diagram illustrates a simplified process flow of
generating a PDF document. It shows the softwares involved, input
files and where in the process they are used, and the output files
produced by each process.

![Simplified Process Flow](tex-images/fig_01_1_process.pdf)

The program converts a structured folder of Markdown chapters and LaTeX
diagrams into a single typeset PDF through a 4-stage pipeline:

1. *Discovery & Setup*: Resolves the target document directory (matching
   full or partial names), locates `template_doc.tex` (`./` → `~/.local/share/` →
   `/usr/local/share/`), and walks upward for a `project.root` sentinel file
   to route outputs to `<root>/build/doc.`

2. *Parallel Vector Graphics (`tex-images/`)*: Reads `imagelist.txt` and
   compiles any modified standalone TikZ `.tex` diagrams into `tex-images/`
   across all CPU cores using timestamp caching.

3. *Pandoc Conversion*: Splits `markdownlist.txt` into frontmatter
   (`fm- / *-frontmatter/`), main chapters, and backmatter
   (`bm- / *-appendix/`), converts front/backmatter fragments concurrently,
   and merges everything with your YAML metadata and `template_doc.tex`
   into a standalone `.tex` file.

4. *LaTeX PDF Compilation*: Runs `pdflatex` or `xelatex` directly inside the
   output directory (1 pass in `--draft` mode, or up to 3 passes until
   cross-references settle—enforcing `SOURCE_DATE_EPOCH` when `--final`
   is used) and cleans up temporary `.tex` fragments.
