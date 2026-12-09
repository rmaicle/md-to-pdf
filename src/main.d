module main;

// make install
// make install clean


import std.datetime.stopwatch : AutoStart, StopWatch;
import std.file : exists, getcwd, mkdirRecurse;
import std.path : absolutePath, baseName, buildNormalizedPath, buildPath,
                  dirName, expandTilde, setExtension, stripExtension;

import std.process : execute;
import std.regex : matchFirst, regex;
import std.stdio : writefln, writeln;
import std.string : split;

import cli : APP_NAME, APP_VERSION, echoError, echoWarn, formatDuration,
             parseCliOptions;

import compile : runBuildPipeline;
import preprocess : findExecutable, findProjectRoot, preprocessTexImages,
                    printAvailableTemplates, resolveTargetDirectory;

immutable string DEFAULT_TPL_DIR = "/usr/local/share";

int main(string[] args) {
    auto sw = StopWatch(AutoStart.yes);

    try {
        auto opt = parseCliOptions(args);
        if (opt.helpWanted || opt.versionWanted) {
            return 0;
        }

        writefln("%s %s", APP_NAME, APP_VERSION);

        string startDir = getcwd();
        string inputDir = resolveTargetDirectory(opt.targetDocArg, startDir);

        if (opt.listTemplates) {
            printAvailableTemplates(inputDir, DEFAULT_TPL_DIR);
            return 0;
        }

        // Pandoc verification block
        string program = "pandoc";
        string programPath = "";
        if (opt.useLatest) {
            programPath = findExecutable("pandoc-latest");
            if (programPath.length > 0) program = "pandoc-latest";
        }
        if (programPath.length == 0) {
            programPath = findExecutable("pandoc");
        }
        if (programPath.length == 0) {
            echoError("Pandoc not found. Download program from pandoc.org");
            return 1;
        }
        string pandocVer = "";
        auto verRes = execute([programPath, "--version"]);
        if (verRes.status == 0) {
            auto lines = verRes.output.split("\n");
            auto tokens = lines.length > 0 ? lines[0].split(" ") : [];
            if (tokens.length >= 2) {
                pandocVer = tokens[1];
                writefln("Using %s %s (%s)", program, pandocVer, programPath);
                if (pandocVer.matchFirst(regex(`^3\.2\.[1-9]`)) ||
                    pandocVer.matchFirst(regex(`^3\.[3-9]`))) {
                    writeln(`Note: Ensure \pandocbounded macro is safely configured in your custom template layouts.`);
                }
            }
        }


        string mdListPath = buildNormalizedPath(buildPath(inputDir, opt.markdownFile));
        if (dirName(opt.markdownFile) != ".") {
            mdListPath = opt.markdownFile.absolutePath.buildNormalizedPath;
            inputDir   = dirName(mdListPath);
        }
        if (!exists(mdListPath)) {
            echoError("Validation Failed: Could not locate markdown list (" ~ mdListPath ~ ")!");
            return 1;
        }

        string imgListPath = buildNormalizedPath(buildPath(inputDir, baseName(opt.imageFile)));
        if (!exists(imgListPath)) {
            opt.noImages = true;
        }

        string tplPath = opt.templateFile;
        if (dirName(tplPath) == ".") {
            string localTpl  = buildPath(inputDir, tplPath);
            string userTpl   = buildPath(expandTilde("~/.local/share"), tplPath);
            string globalTpl = buildPath(DEFAULT_TPL_DIR, tplPath);

            if (exists(localTpl)) {
                tplPath = localTpl;
            } else if (exists(userTpl)) {
                tplPath = userTpl;
            } else if (exists(globalTpl)) {
                tplPath = globalTpl;
            } else {
                echoError("Validation Failed: Template '" ~ tplPath ~ "' could not be resolved.");
                return 1;
            }
        } else if (!exists(tplPath)) {
            echoError("Validation Failed: Template file '" ~ tplPath ~ "' not found.");
            return 1;
        }
        tplPath = tplPath.absolutePath.buildNormalizedPath;
        writefln("Using template: %s", tplPath);

        if (opt.outputInPlace) {
            opt.outputDir = inputDir;
        } else if (opt.outputDir.length == 0) {
            string projRoot = findProjectRoot(inputDir);
            if (projRoot.length > 0) {
                writefln("Found project root: %s", projRoot);
                opt.outputDir = buildPath(projRoot, "build", "doc");
            } else {
                opt.outputDir = inputDir;
            }
        }

        if (!exists(opt.outputDir)) mkdirRecurse(opt.outputDir);
        opt.outputDir = opt.outputDir.absolutePath.buildNormalizedPath;

        if (opt.outputFile.length == 0) {
            opt.outputFile = baseName(inputDir);
        }

        string outTexPath = buildPath(opt.outputDir, opt.outputFile ~ ".tex");
        string outPdfPath = buildPath(opt.outputDir, opt.outputFile ~ ".pdf");

        if (exists(outTexPath) && (opt.latexOutput || opt.latexOnlyOutput)) {
            echoWarn("Overwriting existing LaTeX file: " ~ baseName(outTexPath));
        }
        if (exists(outPdfPath) && !opt.latexOnlyOutput) {
            echoWarn("Overwriting existing PDF file: " ~ baseName(outPdfPath));
        }

        double imgTime = 0.0;
        if (!opt.noImages) {
            auto swImg = StopWatch(AutoStart.yes);
            preprocessTexImages(inputDir, imgListPath, opt.debugMode, opt.cleanCache);
            swImg.stop();
            imgTime = swImg.peek.total!"msecs" / 1000.0;
        }

        runBuildPipeline(program, pandocVer, inputDir, mdListPath, tplPath, outTexPath, outPdfPath, opt);

        if (opt.latexOutput) {
            writefln("Generated LaTeX: %s", outTexPath);
            writefln("Generated PDF:   %s", outPdfPath);
        } else if (opt.latexOnlyOutput) {
            writefln("Generated LaTeX: %s", outTexPath);
        } else {
            writefln("Generated PDF: %s", outPdfPath);
        }

        writeln("Clean conversion pipeline complete. Enjoy your document!");

        sw.stop();
        double totalElapsed = sw.peek.total!"msecs" / 1000.0;

        if (!opt.noImages) {
            writefln("  [Step] TeX Images:       %s", formatDuration(imgTime));
        }
        writefln("Total build time: %s", formatDuration(totalElapsed));

        return 0;
    } catch (Exception e) {
        echoError(e.msg);
        return 1;
    }
}
