module compile;

import std.algorithm : canFind;
import std.datetime.stopwatch : AutoStart, StopWatch;
import std.exception : enforce;
import std.file : exists, readText, remove;
import std.parallelism : parallel;
import std.path : baseName, buildNormalizedPath, buildPath, dirName, setExtension;
import std.process : Config, environment, execute, spawnProcess, wait;
import std.regex : matchFirst, regex;
import std.stdio : stderr, stdin, stdout, writefln, writeln;
import std.string : strip;

import cli : Options, formatDuration;
import preprocess : readListEntries;

immutable string PANDA_LUA = "/usr/local/bin/panda.lua";

immutable string[] MD_EXTENSIONS = [
    "-f", "markdown+alerts",
    "-f", "markdown+blank_before_blockquote",
    "-f", "markdown+blank_before_header",
    "-f", "markdown+escaped_line_breaks",
    "-f", "markdown+fancy_lists",
    "-f", "markdown+fenced_code_blocks",
    "-f", "markdown+footnotes",
    "-f", "markdown+grid_tables",
    "-f", "markdown+header_attributes",
    "-f", "markdown+implicit_figures",
    "-f", "markdown+inline_code_attributes",
    "-f", "markdown+multiline_tables",
    "-f", "markdown+line_blocks",
    "-f", "markdown+link_attributes",
    "-f", "markdown+pipe_tables",
    "-f", "markdown+raw_attribute",
    "-f", "markdown+raw_tex",
    "-f", "markdown+space_in_atx_header",
    "-f", "markdown+table_captions"
];

bool needsLatexRerun(string logPath) {
    if (!exists(logPath)) return false;
    string logContent = readText(logPath);
    return logContent.canFind("Rerun to get cross-references right") ||
           logContent.canFind("Label(s) may have changed") ||
           logContent.canFind("Rerun to get outlines right");
}

void runBuildPipeline(
    string program,
    string pandocVer,
    string inputDir,
    string mdListPath,
    string tplPath,
    string outTexPath,
    string outPdfPath,
    const ref Options opt
) {
    string[] sourceFiles, fmFiles, bmFiles;

    // Matches hyphen-standardized tags (e.g., 00-01-fm-preface.md, 00-01-frontmatter/01-preface.md)
    // as well as legacy underscore tags (e.g., 00_1_fm_a_preface.md, bm_c_output.md)
    auto fmRegex = regex(`((^|[-_/])fm[-_]|frontmatter/)`);
    auto bmRegex = regex(`((^|[-_/])bm[-_]|backmatter/|appendix/)`);

    foreach (rel; readListEntries(mdListPath)) {
        string absMd = buildNormalizedPath(buildPath(inputDir, rel));
        enforce(exists(absMd), "Markdown source file not found: " ~ absMd);

        if (rel.matchFirst(fmRegex)) {
            if (!opt.noFrontmatter) fmFiles ~= absMd;
        } else if (rel.matchFirst(bmRegex)) {
            if (!opt.noBackmatter) bmFiles ~= absMd;
        } else {
            sourceFiles ~= absMd;
        }
    }

    enforce(sourceFiles.length > 0 || fmFiles.length > 0 || bmFiles.length > 0,
            "No active markdown files found in " ~ mdListPath);

    string[] pOpts = [
        "--top-level-division=chapter",
        "--number-sections",
        "--metadata=fontsize:" ~ opt.fontSize,
        "--variable=graphics-path:" ~ inputDir,
        supportsSyntaxHighlighting(pandocVer)
            ? "--syntax-highlighting=idiomatic"
            : "--highlight-style=pygments"
    ];
    if (exists(PANDA_LUA))      pOpts ~= "--lua-filter=" ~ PANDA_LUA;
    if (opt.paperSize.length) {
        pOpts ~= "--metadata=papersize:" ~ opt.paperSize;
    }
    if (opt.noToc) {
        pOpts ~= "--metadata=toc:false";
    } else if (opt.toc) {
        pOpts ~= "--toc";
    }
    if (opt.tocDepth.length > 0) {
        pOpts ~= "--metadata=toc-depth:" ~ opt.tocDepth;
    }
    if (opt.secNumDepth.length > 0) {
        pOpts ~= "--metadata=secnumdepth:" ~ opt.secNumDepth;
    }
    if (opt.noIndent) {
        pOpts ~= "--metadata=indent:false";
    } else if (opt.indent) {
        pOpts ~= "--metadata=indent:true";
    }
    if (opt.draft)              pOpts ~= "--metadata=is_draft=true";
    if (opt.manuscript)         pOpts ~= "--metadata=is_ms=true";
    if (opt.showFrame)          pOpts ~= "--metadata=show_frame=true";
    if (!opt.noCopyright)       pOpts ~= "--metadata=with_copyright:true";
    if (!opt.noLof)             pOpts ~= "--metadata=with_lof:true";
    if (!opt.noLot)             pOpts ~= "--metadata=with_lot:true";

    // 1. Render frontmatter and backmatter Markdown files in parallel
    auto swMatter = StopWatch(AutoStart.yes);
    string[] matterFiles = fmFiles ~ bmFiles;
    foreach (f; matterFiles.parallel) {
        string texf = setExtension(f, ".tex");
        string[] cmd = [program, f] ~ pOpts ~ MD_EXTENSIONS ~ ["--to=latex", "--output=" ~ texf];
        auto res = execute(cmd, null, Config.none, size_t.max, inputDir);
        enforce(res.status == 0, "Pandoc failed rendering matter file: " ~ f ~ "\n" ~ res.output);
    }
    swMatter.stop();
    double matterTime = swMatter.peek.total!"msecs" / 1000.0;

    string[] tempTexFiles;
    string[] optionalBuildArgs;
    foreach (f; fmFiles) {
        string texf = setExtension(f, ".tex");
        tempTexFiles ~= texf;
        optionalBuildArgs ~= "--include-before-body=" ~ texf;
    }
    foreach (f; bmFiles) {
        string texf = setExtension(f, ".tex");
        tempTexFiles ~= texf;
        optionalBuildArgs ~= "--include-after-body=" ~ texf;
    }

    string imagesDir    = buildPath(inputDir, "images");
    string texImagesDir = buildPath(inputDir, "tex-images");
    string listingsDir  = buildPath(inputDir, "listings");
    string resourcePath = inputDir ~ ":" ~ imagesDir ~ ":" ~ texImagesDir;

    // 2. Generate standalone .tex via Pandoc
    auto swLatex = StopWatch(AutoStart.yes);
    writeln("Generating LaTeX source via Pandoc...");
    string[] pandocCmd = [program] ~ sourceFiles ~ optionalBuildArgs ~ [
        "--resource-path=" ~ resourcePath,
        "--template=" ~ tplPath
    ] ~ pOpts ~ MD_EXTENSIONS ~ [
        "--standalone", "--to=latex", "--output=" ~ outTexPath
    ];
    auto pid = spawnProcess(pandocCmd, stdin, stdout, stderr, null, Config.none, inputDir);
    enforce(wait(pid) == 0, "Pandoc failed generating LaTeX output.");
    swLatex.stop();
    double latexTime = swLatex.peek.total!"msecs" / 1000.0;

    // 3. Direct LaTeX engine compilation inside outputDir
    double pdfTime = 0.0;
    int passesRun = 0;
    if (!opt.latexOnlyOutput) {
        auto swPdf = StopWatch(AutoStart.yes);
        string outDir    = dirName(outTexPath);
        string texBase   = baseName(outTexPath);
        string logPath   = setExtension(outTexPath, ".log");

        string existingTexInputs = environment.get("TEXINPUTS", "");
        string listingsPath = buildPath(inputDir, "listings");
        string[string] texEnv = [
            "TEXINPUTS": ".:" ~ resourcePath ~ ":" ~ listingsPath ~ ":" ~ existingTexInputs
        ];

        if (opt.reproducibleFinal) {
            string epoch = resolveSourceDateEpoch(inputDir, opt.repoEpoch);
            texEnv["SOURCE_DATE_EPOCH"] = epoch;
            texEnv["FORCE_SOURCE_DATE"] = "1";
            writefln("Reproducible build enabled (%s, SOURCE_DATE_EPOCH=%s)",
                     opt.repoEpoch ? "repo-wide" : "folder-scoped", epoch);
        }

        int maxPasses = opt.draft ? 1 : 3;
        for (int pass = 1; pass <= maxPasses; pass++) {
            passesRun = pass;
            writefln("Compiling PDF Asset (%s pass %d)...", opt.pdfEngine, pass);
            string[] engineCmd = [
                opt.pdfEngine,
                "-interaction=nonstopmode",
                "-halt-on-error",
                texBase
            ];
            auto res = execute(engineCmd, texEnv, Config.none, size_t.max, outDir);
            if (res.status != 0) {
                stderr.writeln(res.output);
                throw new Exception(opt.pdfEngine ~ " failed on pass " ~ pass.stringof);
            }
            if (!needsLatexRerun(logPath)) {
                break;
            }
        }
        swPdf.stop();
        pdfTime = swPdf.peek.total!"msecs" / 1000.0;
    }

    if (!opt.debugMode) {
        foreach (tf; tempTexFiles) {
            if (exists(tf)) remove(tf);
        }
        if (!opt.latexOutput && !opt.latexOnlyOutput && exists(outTexPath)) {
            remove(outTexPath);
        }
        foreach (ext; [".aux", ".log", ".out", ".toc", ".lof", ".lot", ".nav", ".snm", ".vrb"]) {
            string auxFile = setExtension(outTexPath, ext);
            if (exists(auxFile)) {
                remove(auxFile);
            }
        }
    }

    writefln("  [Step] Front/Backmatter: %s", formatDuration(matterTime));
    writefln("  [Step] Pandoc -> LaTeX:  %s", formatDuration(latexTime));
    if (!opt.latexOnlyOutput) {
        writefln("  [Step] %s (%d pass): %s", opt.pdfEngine, passesRun, formatDuration(pdfTime));
    }
}

string resolveSourceDateEpoch(string inputDir, bool repoWide) {
    string envEpoch = environment.get("SOURCE_DATE_EPOCH", "");
    if (envEpoch.length > 0) {
        return envEpoch;
    }

    string[] gitCmd = repoWide
        ? ["git", "log", "-1", "--format=%ct"]
        : ["git", "log", "-1", "--format=%ct", "--", "."];

    auto gitRes = execute(gitCmd, null, Config.none, size_t.max, inputDir);
    if (gitRes.status == 0 && gitRes.output.strip.length > 0) {
        return gitRes.output.strip;
    }
    return "0";
}

bool supportsSyntaxHighlighting(string ver) {
    import std.conv : to;
    import std.string : split;

    auto parts = ver.split(".");
    if (parts.length < 2) return false;
    try {
        int major = parts[0].to!int;
        int minor = parts[1].to!int;
        return major > 3 || (major == 3 && minor >= 8);
    } catch (Exception) {
        return false;
    }
}
