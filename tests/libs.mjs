// Fetches the libraries the .pkgmeta lists under `externals:` into Libs/, at the pinned commit,
// the way the packager does for a release: LibStub and LibGoThere-1.0. Each library is cloned
// once into .cache/ and copied into Libs/; Libs/<name>/.commit says which commit is there, so a
// library already at its commit is left alone. tests/run.mjs and tests/lint.mjs call fetchLibs()
// first.
import { execFileSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

/**
 * The externals block of the .pkgmeta: per target folder its url, commit and the path inside the
 * repository to copy (the whole repository without one).
 * @returns {{ target: string, url: string, commit: string, path?: string }[]}
 */
export function externals() {
    const lines = readFileSync(join(root, ".pkgmeta"), "utf8").split(/\r?\n/);
    const list = [];
    let inBlock = false;
    let current = null;
    for (const line of lines) {
        if (/^externals:/.test(line)) {
            inBlock = true;
            continue;
        }
        if (!inBlock) continue;
        if (/^\S/.test(line)) break;
        const target = line.match(/^ {2}(\S[^:]*):\s*$/);
        const field = line.match(/^ {4}(url|commit|path):\s*(\S+)/);
        if (target) {
            current = { target: target[1] };
            list.push(current);
        } else if (field && current) {
            current[field[1]] = field[2];
        }
    }
    return list;
}

function git(args, cwd) {
    execFileSync("git", args, { cwd, stdio: "ignore" });
}

/**
 * What a library's own .pkgmeta leaves out of its package (its tests, its tooling), as the
 * packager does; those paths stay out of Libs/ too.
 * @param {string} repo the library's checkout
 * @returns {string[]} top-level names
 */
function ignored(repo) {
    const file = join(repo, ".pkgmeta");
    if (!existsSync(file)) return [];
    const names = [];
    let inBlock = false;
    for (const line of readFileSync(file, "utf8").split(/\r?\n/)) {
        if (/^ignore:/.test(line)) {
            inBlock = true;
            continue;
        }
        if (inBlock && /^\S/.test(line)) break;
        const entry = inBlock && line.match(/^\s+-\s*(\S+)/);
        if (entry) names.push(entry[1]);
    }
    return names;
}

/** Brings every external to its pinned commit; returns whether any had to be fetched. */
export function fetchLibs() {
    let fetched = false;
    for (const lib of externals()) {
        const target = join(root, lib.target);
        const stamp = join(target, ".commit");
        if (existsSync(stamp) && readFileSync(stamp, "utf8").trim() === lib.commit) continue;
        const cache = join(root, ".cache", lib.url.replace(/^.*\/([^/]+?)(\.git)?$/, "$1"));
        if (!existsSync(cache)) {
            mkdirSync(cache, { recursive: true });
            git(["init", "-q"], cache);
            git(["remote", "add", "origin", lib.url], cache);
        }
        git(["fetch", "-q", "--depth", "1", "origin", lib.commit], cache);
        git(["checkout", "-q", "--force", lib.commit], cache);
        rmSync(target, { recursive: true, force: true });
        const from = lib.path ? join(cache, lib.path) : cache;
        // A library's annotations stay, for WoW Lua LS: Libs/ is local, the package leaves them out.
        const skip = lib.path ? [] : ignored(cache).filter((name) => name !== "annotations");
        cpSync(from, target, {
            recursive: true,
            filter: (source) => {
                const top = relative(from, source).split(/[\\/]/)[0];
                return !top.startsWith(".") && !skip.includes(top);
            },
        });
        writeFileSync(stamp, `${lib.commit}\n`);
        fetched = true;
    }
    return fetched;
}

/**
 * A .toc entry as the files it loads: an .xml file's Script and Include entries, in order and
 * relative to it; any other entry as it is.
 * @param {string} entry repo-relative, with forward slashes
 * @returns {string[]}
 */
export function expand(entry) {
    if (!entry.endsWith(".xml")) return [entry];
    const dir = dirname(entry);
    const xml = readFileSync(join(root, entry), "utf8").replace(/<!--[\s\S]*?-->/g, "");
    const files = [];
    for (const [, kind, file] of xml.matchAll(/<(Script|Include)\s+file="([^"]+)"/g)) {
        const path = `${dir}/${file.replace(/\\/g, "/")}`;
        files.push(...(kind === "Include" ? expand(path) : [path]));
    }
    return files;
}
