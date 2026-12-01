module cli;

import std.algorithm : canFind;
import std.array : join;
import std.getopt : config, defaultGetoptPrinter, getopt;
import std.stdio : stderr, writeln, writefln;
import std.string : toLower;
import std.format : format;

enum Color : string {
    off     = "\033[0m",
    white   = "\033[38;5;15m",
    cyan    = "\033[38;5;14m",
    igreen  = "\033[38;5;34m",
    iorange = "\033[38;5;172m",
    ired    = "\033[38;5;196m",
    iyellow = "\033[38;5;227m"
}

void echoInfo(string msg)    { writefln("%s%s%s", cast(string)Color.white, msg, cast(string)Color.off); }
void echoSuccess(string msg) { writefln("%sSuccess: %s%s", cast(string)Color.igreen, msg, cast(string)Color.off); }
void echoWarn(string msg)    { writefln("%sWarning: %s%s", cast(string)Color.iyellow, msg, cast(string)Color.off); }
void echoError(string msg)   { stderr.writefln("%sError: %s%s", cast(string)Color.ired, msg, cast(string)Color.off); }
void echoDebug(bool enabled, string label, string info = "") {
    if (enabled) {
        writefln("%s%s%s%s", cast(string)Color.iorange, label, cast(string)Color.off, info.length ? " " ~ info : "");
    }
}

struct Options {
    string paperSize      = "a4";
    string fontSize       = "10";
    string markdownFile   = "markdownlist.txt";
    string imageFile      = "imagelist.txt";
    string templateFile   = "template_doc.tex";
    string pdfEngine      = "pdflatex";
    string tocDepth       = "2";
    string outputDir      = "";
    string outputFile     = "";
    string targetDocArg   = "";

    bool debugMode        = false;
    bool draft            = false;
    bool manuscript       = false;
    bool showFrame        = false;
    bool latexOutput      = false;
    bool latexOnlyOutput  = false;
    bool noImages         = false;
    bool noBackmatter     = false;
    bool noFrontmatter    = false;
    bool noCopyright      = false;
    bool noToc            = false;
    bool noLof            = false;
    bool noLot            = false;
    bool useLatest        = false;
    bool cleanCache       = false;
    bool helpWanted       = false;
}

immutable string[] VALID_ENGINES    = ["pdflatex", "xelatex"];
immutable string[] VALID_PAPERS     = ["a4", "a5", "b5", "letter"];
immutable string[] VALID_FONT_SIZES = ["6", "7", "8", "9", "10", "11", "12"];

Options parseCliOptions(ref string[] args) {
    Options opt;
    string paperAlias;
    bool noImageSingular = false;

    auto helpInfo = getopt(
        args,
        config.bundling,
        "debug",          "Enable debug mode (retain temporary files)", &opt.debugMode,
        "draft",          "Compile as draft version", &opt.draft,
        "ms",             "Compile as manuscript version", &opt.manuscript,
        "engine",         "PDF engine (pdflatex, xelatex); default: pdflatex", &opt.pdfEngine,
        "font-size",      "Base font size (6..12); default: 10", &opt.fontSize,
        "image",          "Image list file; default: imagelist.txt", &opt.imageFile,
        "markdown",       "Markdown list file; default: markdownlist.txt", &opt.markdownFile,
        "latex",          "Output intermediate .tex file alongside PDF", &opt.latexOutput,
        "latex-only",     "Output .tex file only and skip PDF generation", &opt.latexOnlyOutput,
        "no-backmatter",  "Exclude backmatter files", &opt.noBackmatter,
        "no-copyright",   "Exclude copyright block", &opt.noCopyright,
        "no-frontmatter", "Exclude frontmatter files", &opt.noFrontmatter,
        "no-images",      "Skip LaTeX image generation", &opt.noImages,
        "no-image",       "Skip LaTeX image generation", &noImageSingular,
        "no-lof",         "Exclude List of Figures", &opt.noLof,
        "no-lot",         "Exclude List of Tables", &opt.noLot,
        "no-toc",         "Exclude Table of Contents", &opt.noToc,
        "od",             "Output directory; default: <project.root>/build/doc or current dir", &opt.outputDir,
        "of",             "Output filename (without extension)", &opt.outputFile,
        "paper-size",     "Paper size (a4, a5, b5, letter); default: a4", &opt.paperSize,
        "paper",          "Paper size alias", &paperAlias,
        "show-frame",     "Render page layout margin frames", &opt.showFrame,
        "template",       "LaTeX template file; default: template_doc.tex", &opt.templateFile,
        "toc-depth",      "Table of contents depth; default: 2", &opt.tocDepth,
        "use-latest",     "Use 'pandoc-latest' if available", &opt.useLatest,
        "clean",          "Force rebuild of cached tex-images", &opt.cleanCache
    );

    if (helpInfo.helpWanted) {
        defaultGetoptPrinter(
            "Convert markdown files to PDF using Pandoc.\n" ~
            "Copyright (C) 2019-2026 Ricardo Maicle\n\n" ~
            "Usage:\n  mdtopdf [doc-id | target_dir] [options...]\n\nOptions:",
            helpInfo.options
        );
        opt.helpWanted = true;
        return opt;
    }

    if (noImageSingular) opt.noImages = true;
    if (paperAlias.length > 0) opt.paperSize = paperAlias;

    opt.pdfEngine = opt.pdfEngine.toLower;
    if (!VALID_ENGINES.canFind(opt.pdfEngine)) {
        throw new Exception("Unrecognized PDF engine: " ~ opt.pdfEngine);
    }

    if (!VALID_FONT_SIZES.canFind(opt.fontSize)) {
        throw new Exception("Unrecognized font size: " ~ opt.fontSize);
    }

    opt.paperSize = opt.paperSize.toLower;
    if (opt.paperSize == "usletter") opt.paperSize = "letter";
    if (!VALID_PAPERS.canFind(opt.paperSize)) {
        throw new Exception("Unrecognized paper size: " ~ opt.paperSize);
    }

    if (args.length == 2) {
        opt.targetDocArg = args[1];
    } else if (args.length > 2) {
        throw new Exception("Unrecognized argument(s): " ~ args[2 .. $].join(" "));
    }

    return opt;
}



string formatDuration(double elapsedSeconds) {
    long mins = cast(long)(elapsedSeconds) / 60;
    double secs = elapsedSeconds - (mins * 60);
    if (mins > 0) {
        return format("%dm %.2fs", mins, secs);
    }
    return format("%.2fs", secs);
}
