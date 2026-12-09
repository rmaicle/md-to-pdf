module preprocess;

import std.algorithm : map, startsWith;
import std.array : array, join;
import std.file : copy, dirEntries, exists, isDir, mkdirRecurse, remove,
                  rmdirRecurse, SpanMode, timeLastModified;
import std.parallelism : parallel;
import std.path : absolutePath, baseName, buildNormalizedPath, buildPath,
                  dirName, expandTilde, pathSplitter, stripExtension;
import std.process : Config, environment, execute;

import std.stdio : File, writefln;
import std.string : indexOf, strip;

import cli : echoDebug, echoWarn;

string findExecutable(string name) {
    import std.file : isFile;
    import std.string : split;

    string[] searchDirs;
    string pathEnv = environment.get("PATH", "");
    if (pathEnv.length > 0) {
        searchDirs ~= pathEnv.split(":");
    }
    searchDirs ~= [expandTilde("~/.local/bin"), "/usr/local/bin"];

    foreach (dir; searchDirs) {
        if (dir.length == 0) continue;
        string candidate = buildPath(dir, name);
        if (exists(candidate) && isFile(candidate)) {
            return candidate.absolutePath.buildNormalizedPath;
        }
    }
    return "";
}

string findProjectRoot(string startDir) {
    string dir = startDir.absolutePath.buildNormalizedPath;
    while (dir.length > 1 && dir != "/") {
        if (exists(buildPath(dir, "project.root"))) {
            return dir;
        }
        string parent = dirName(dir);
        if (parent == dir) break;
        dir = parent;
    }
    return "";
}

string resolveTargetDirectory(string targetInput, string currentDir) {
    if (targetInput.length == 0) return currentDir;
    if (exists(targetInput) && isDir(targetInput)) {
        return targetInput.absolutePath.buildNormalizedPath;
    }
    string relPath = buildPath(currentDir, targetInput);
    if (exists(relPath) && isDir(relPath)) {
        return relPath.absolutePath.buildNormalizedPath;
    }

    string[] matches;
    foreach (entry; dirEntries(currentDir, SpanMode.shallow)) {
        if (entry.isDir && baseName(entry.name).startsWith(targetInput)) {
            matches ~= entry.name.absolutePath.buildNormalizedPath;
        }
    }

    if (matches.length == 1) {
        writefln("Matched partial document ID '%s' -> '%s'", targetInput, baseName(matches[0]));
        return matches[0];
    } else if (matches.length > 1) {
        string[] names = matches.map!(m => baseName(m)).array;
        throw new Exception("Ambiguous document ID '" ~ targetInput ~ "'. Matches: " ~ names.join(", "));
    }

    throw new Exception("Document directory '" ~ targetInput ~ "' not found.");
}

string[] readListEntries(string listFilePath) {
    string[] entries;
    foreach (line; File(listFilePath, "r").byLineCopy) {
        // Strip full-line or inline '#' comments before trimming whitespace
        auto commentIdx = line.indexOf('#');
        string cleaned = commentIdx >= 0 ? line[0 .. commentIdx] : line;
        string trimmed = cleaned.strip;

        if (trimmed.length == 0 || trimmed == "x" ||
            trimmed.startsWith("x ") || trimmed.startsWith("x\t")) {
            continue;
        }
        entries ~= trimmed;
    }
    return entries;
}

void preprocessTexImages(string inputDir, string imageListPath, bool debugMode, bool cleanCache) {
    string texImgDir = buildPath(inputDir, "tex-images");
    if (cleanCache && exists(texImgDir)) {
        rmdirRecurse(texImgDir);
    }
    if (!exists(texImgDir)) {
        mkdirRecurse(texImgDir);
    }

    string[] validTexFiles;
    foreach (rel; readListEntries(imageListPath)) {
        string fullPath = buildNormalizedPath(buildPath(inputDir, rel));
        if (!exists(fullPath)) {
            string inTexImgDir = buildNormalizedPath(buildPath(texImgDir, rel));
            if (exists(inTexImgDir)) {
                fullPath = inTexImgDir;
            } else {
                echoWarn("Image TeX file not found, skipping: " ~ rel);
                continue;
            }
        }
        validTexFiles ~= fullPath;
    }

    foreach (texPath; validTexFiles.parallel) {
        string bname      = stripExtension(baseName(texPath));
        string cachedPdf  = buildPath(texImgDir, bname ~ ".pdf");
        string texWorkDir = dirName(texPath);

        if (!debugMode && exists(cachedPdf) &&
            timeLastModified(cachedPdf) >= timeLastModified(texPath)) {
            echoDebug(debugMode, "Cached image up-to-date:", bname ~ ".tex");
            continue;
        }

        writefln("Rendering Vector Graphics Asset [%s.tex]...", bname);
        auto res = execute(
            ["pdflatex", "-interaction=nonstopmode", "-shell-escape", baseName(texPath)],
            null, Config.none, size_t.max, texWorkDir
        );

        if (res.status != 0) {
            echoWarn("pdflatex reported issues rendering " ~ baseName(texPath));
        }

        if (texWorkDir != texImgDir) {
            foreach (ext; [".aux", ".log", ".pdf", ".png"]) {
                string artifact = buildPath(texWorkDir, bname ~ ext);
                if (exists(artifact)) {
                    string dest = buildPath(texImgDir, bname ~ ext);
                    if (exists(dest)) remove(dest);
                    copy(artifact, dest);
                    remove(artifact);
                }
            }
        }
    }
}

void printAvailableTemplates(string inputDir, string globalTplDir) {
    import std.algorithm : sort;
    import std.stdio : writeln;
    import cli : Color;

    struct SearchLoc {
        string label;
        string path;
    }

    SearchLoc[] locations = [
        SearchLoc("Document", inputDir),
        SearchLoc("User",     expandTilde("~/.local/share")),
        SearchLoc("Global",   globalTplDir)
    ];

    bool[string] visitedDirs;
    bool[string] seen;
    bool foundAny = false;

    foreach (loc; locations) {
        if (!exists(loc.path) || !isDir(loc.path)) continue;

        string normPath = loc.path.absolutePath.buildNormalizedPath;
        if (normPath in visitedDirs) continue;
        visitedDirs[normPath] = true;

        string[] matches;
        foreach (entry; dirEntries(normPath, "*.tex", SpanMode.shallow)) {
            if (!entry.isDir) {
                matches ~= baseName(entry.name);
            }
        }

        if (matches.length > 0) {
            matches.sort();
            foundAny = true;
            writefln("%s (%s):", loc.label, normPath);
            foreach (m; matches) {
                if (m !in seen) {
                    seen[m] = true;
                    writefln("  %s %s[active]%s", m, cast(string)Color.igreen, cast(string)Color.off);
                } else {
                    writefln("  %s %s(overridden)%s", m, cast(string)Color.iorange, cast(string)Color.off);
                }
            }
        }
    }

    if (!foundAny) {
        writeln("No .tex templates found.");
    }
}
