module cli;

import std.algorithm : canFind;
import std.array : join;
import std.getopt : config, defaultGetoptPrinter, getopt;
import std.stdio : stderr, writeln, writefln;
import std.string : strip, toLower;
import std.format : format;

immutable string APP_NAME      = "mdtopdf";
immutable string APP_VERSION   = strip(import("version.txt"));
immutable string APP_DESC      = "Convert markdown files to PDF using Pandoc.";
immutable string APP_COPYRIGHT = "Copyright (C) 2018-2026 Ricardo Maicle";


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
    string paperSize       = "";
    string fontSize        = "10";
    string markdownFile    = "markdownlist.txt";
    string imageFile       = "imagelist.txt";
    string templateFile    = "template_doc.tex";
    string pdfEngine       = "pdflatex";
    string tocDepth        = "";
    string secNumDepth     = "";
    string outputDir       = "";
    string outputFile      = "";
    string targetDocArg    = "";

    bool cleanCache        = false;
    bool debugMode         = false;
    bool draft             = false;
    bool helpWanted        = false;
    bool indent            = false;
    bool latexOnlyOutput   = false;
    bool latexOutput       = false;
    bool listTemplates     = false;
    bool manuscript        = false;
    bool noBackmatter      = false;
    bool noCopyright       = false;
    bool noFrontmatter     = false;
    bool noImages          = false;
    bool noIndent          = false;
    bool noLof             = false;
    bool noLot             = false;
    bool noToc             = false;
    bool outputInPlace     = false;
    bool repoEpoch         = false;
    bool reproducibleFinal = false;
    bool showFrame         = false;
    bool toc               = false;
    bool useLatest         = false;
    bool versionWanted     = false;
}

immutable string[] VALID_ENGINES    = ["pdflatex", "xelatex"];
immutable string[] VALID_PAPERS     = ["a4", "a5", "b5", "letter"];
immutable string[] VALID_FONT_SIZES = ["6", "7", "8", "9", "10", "11", "12"];

Options parseCliOptions(ref string[] args) {
    Options opt;
    string paperAlias;

    auto helpInfo = getopt(
        args,
        config.bundling,
        "clean",           "Force rebuild of cached tex-images", &opt.cleanCache,
        "debug",           "Enable debug mode (retain temporary files)", &opt.debugMode,
        "draft",           "Compile as draft version", &opt.draft,
        "engine",          "PDF engine (pdflatex, xelatex); default: pdflatex", &opt.pdfEngine,
        "final",           "Compile reproducible release build using SOURCE_DATE_EPOCH", &opt.reproducibleFinal,
        "font-size",       "Base font size (6..12); default: 10", &opt.fontSize,
        "image",           "Image list file; default: imagelist.txt", &opt.imageFile,
        "indent",          "Enable paragraph indentation (overrides YAML)", &opt.indent,
        "latex",           "Output intermediate .tex file alongside PDF", &opt.latexOutput,
        "latex-only",      "Output .tex file only and skip PDF generation", &opt.latexOnlyOutput,
        "list-templates",  "List available LaTeX templates and exit", &opt.listTemplates,
        "markdown",        "Markdown list file; default: markdownlist.txt", &opt.markdownFile,
        "ms",              "Compile as manuscript version", &opt.manuscript,
        "no-backmatter",   "Exclude backmatter files", &opt.noBackmatter,
        "no-copyright",    "Exclude copyright block", &opt.noCopyright,
        "no-frontmatter",  "Exclude frontmatter files", &opt.noFrontmatter,
        "no-images",       "Skip LaTeX image generation", &opt.noImages,
        "no-indent",       "Disable paragraph indentation; use vertical spacing (overrides YAML)", &opt.noIndent,
        "no-lof",          "Exclude List of Figures", &opt.noLof,
        "no-lot",          "Exclude List of Tables", &opt.noLot,
        "no-toc",          "Disable table of contents (overrides YAML)", &opt.noToc,
        "od",              "Output directory; default: <project.root>/build/doc or current dir", &opt.outputDir,
        "of",              "Output filename (without extension)", &opt.outputFile,
        "output-in-place", "Output build files directly in the input directory", &opt.outputInPlace,
        "paper",           "Paper size alias", &paperAlias,
        "paper-size",      "Paper size (a4, a5, b5, letter); default: YAML or letter", &opt.paperSize,
        "repo-epoch",      "Use repo-wide HEAD commit timestamp instead of doc folder for --final", &opt.repoEpoch,
        "secnumdepth",     "Section numbering depth (0-5); default: YAML or 5", &opt.secNumDepth,
        "show-frame",      "Render page layout margin frames", &opt.showFrame,
        "template",        "LaTeX template file; default: template_doc.tex", &opt.templateFile,
        "toc",             "Include table of contents (overrides YAML)", &opt.toc,
        "toc-depth",       "Table of contents depth; default: YAML or 1", &opt.tocDepth,
        "use-latest",      "Use 'pandoc-latest' if available", &opt.useLatest,
        "version",         "Display version information and exit", &opt.versionWanted,
    );

    if (opt.versionWanted) {
        writefln("%s %s\n%s", APP_NAME, APP_VERSION, APP_COPYRIGHT);
        return opt;
    }

    if (helpInfo.helpWanted) {
        defaultGetoptPrinter(
            format("%s %s - %s\n%s\n\nUsage:\n  %s [doc-id | target_dir] [options...]\n\nOptions:",
                   APP_NAME, APP_VERSION, APP_DESC, APP_COPYRIGHT, APP_NAME),
            helpInfo.options
        );
        writefln(
            "\nExamples:\n" ~
            "  %1$s                                              Build document in current directory\n" ~
            "  %1$s dev-g                                        Match partial directory name (e.g., dev-guide)\n" ~
            "  %1$s --in-place dev-g                             Output build files directly in input directory\n" ~
            "  %1$s --draft dev-g                                Fast single-pass draft build\n" ~
            "  %1$s --latex-only                                 Generate standalone .tex file only\n" ~
            "  %1$s --clean dev-g                                Force rebuild of cached tex-images\n" ~
            "  %1$s --final dev-g                                Reproducible build (doc folder Git timestamp)\n" ~
            "  %1$s --final --repo-epoch dev-g                   Reproducible build (repo-wide HEAD timestamp)\n" ~
            "  SOURCE_DATE_EPOCH=1735689600 %1$s --final dev-g   Reproducible build with explicit Unix epoch\n" ~
            "Generating SOURCE_DATE_EPOCH:\n" ~
            "  date +%%s                                             Current time in Unix epoch seconds\n" ~
            "  date -u -d \"2025-01-01 00:00:00\" +%%s                 Specific UTC date/time\n" ~
            "  git log -1 --format=%%ct                              Latest Git commit timestamp\n" ~
            "  date -u -d @1735689600                               Convert an epoch value back to UTC date",
            APP_NAME
        );

        opt.helpWanted = true;
        return opt;
    }

    if (opt.draft && opt.reproducibleFinal) {
        throw new Exception("Cannot specify both --draft and --final.");
    }

    if (opt.toc && opt.noToc) {
        throw new Exception("Cannot specify both --toc and --no-toc.");
    }

    if (opt.secNumDepth.length > 0) {
        import std.conv : ConvException, to;
        try {
            int depth = opt.secNumDepth.to!int;
            if (depth < 0 || depth > 5) {
                throw new Exception("Section numbering depth must be between 0 and 5.");
            }
        } catch (ConvException) {
            throw new Exception("Invalid --secnumdepth value '" ~ opt.secNumDepth ~ "'. Expected an integer between 0 and 5.");
        }
    }

    if (opt.indent && opt.noIndent) {
        throw new Exception("Cannot specify both --indent and --no-indent.");
    }

    if (paperAlias.length > 0) opt.paperSize = paperAlias;

    opt.pdfEngine = opt.pdfEngine.toLower;
    if (!VALID_ENGINES.canFind(opt.pdfEngine)) {
        throw new Exception("Unrecognized PDF engine: " ~ opt.pdfEngine);
    }

    if (!VALID_FONT_SIZES.canFind(opt.fontSize)) {
        throw new Exception("Unrecognized font size: " ~ opt.fontSize);
    }

    if (opt.paperSize.length > 0) {
        opt.paperSize = opt.paperSize.toLower;
        if (opt.paperSize == "usletter") {
            opt.paperSize = "letter";
        }
        if (!VALID_PAPERS.canFind(opt.paperSize)) {
            throw new Exception("Unrecognized paper size: " ~ opt.paperSize);
        }
    }

    if (args.length == 2) {
        opt.targetDocArg = args[1];
    } else if (args.length > 2) {
        throw new Exception("Unrecognized argument(s): " ~ args[2 .. $].join(" "));
    }

    if (opt.outputInPlace && opt.outputDir.length > 0) {
        throw new Exception("Cannot specify both --in-place and --od.");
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
