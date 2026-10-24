// Static checks: StyLua formatting, then WoW Lua LS diagnostics.
//
// WoW Lua LS is the binary WOWLUA_LS names (CI installs it there), else the one
// inside its newest installed VS Code extension. Without either that check is
// skipped with a warning, so `npm run lint` still works on a machine without
// VS Code; under CI a missing binary fails instead.
import { spawnSync } from "node:child_process";
import { existsSync, readdirSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { color } from "./coverage.mjs";
import { fetchLibs } from "./libs.mjs";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
let failed = false;
// WoW Lua LS reads the libraries' types (LibStub, LibGoThere-1.0) from Libs/.
if (fetchLibs()) console.log("Libs/ fetched from the .pkgmeta externals");

function run(label, command, args) {
    console.log(color.bold(`# ${label}`));
    // No shell: the repo path may contain spaces ("My Games").
    const result = spawnSync(command, args, { cwd: root, stdio: "inherit" });
    if (result.status === 0) {
        console.log(color.green(`ok - ${label}`));
    } else {
        console.log(color.red(`not ok - ${label}`));
        failed = true;
    }
}

// The npm package's entry point is a Node script that downloads and runs the binary.
const stylua = join(root, "node_modules", "@johnnymorganz", "stylua-bin", "run.js");
run("StyLua", process.execPath, [stylua, "--check", "."]);

const extensions = join(homedir(), ".vscode", "extensions");
const versions = existsSync(extensions)
    ? readdirSync(extensions)
          .filter((name) => name.startsWith("tradeskillmaster.wowlua-ls-"))
          .sort((a, b) => a.localeCompare(b, undefined, { numeric: true }))
    : [];
const platform = { win32: "win32-x64", darwin: "darwin-x64", linux: "linux-x64" }[process.platform];
const binary =
    process.env.WOWLUA_LS ||
    (versions.length
        ? join(extensions, versions.at(-1), "server", platform, process.platform === "win32" ? "wowlua_ls.exe" : "wowlua_ls")
        : null);

if (binary && existsSync(binary)) {
    const label = `WoW Lua LS (${process.env.WOWLUA_LS ? "WOWLUA_LS" : versions.at(-1)})`;
    console.log(color.bold(`# ${label}`));
    // Captured rather than inherited, to read the type coverage from its summary.
    const result = spawnSync(binary, ["check", "."], { cwd: root, encoding: "utf8" });
    const output = `${result.stdout || ""}${result.stderr || ""}`;
    process.stdout.write(output);
    if (result.status === 0) {
        console.log(color.green(`ok - ${label}`));
    } else {
        console.log(color.red(`not ok - ${label}`));
        failed = true;
    }
    // Every symbol must resolve to a type. README > Development says how to find one that does not.
    const typeCoverage = Number((output.match(/Type coverage:\s*([\d.]+)%/) || [])[1]);
    if (typeCoverage === 100) {
        console.log(color.green("ok - type coverage 100%"));
    } else {
        console.log(color.red(`not ok - type coverage is ${typeCoverage}%, must be 100%`));
        failed = true;
    }
} else if (process.env.CI) {
    console.log(color.red("not ok - WoW Lua LS: no binary (WOWLUA_LS unset)"));
    failed = true;
} else {
    console.log(color.yellow("skip - WoW Lua LS: VS Code extension tradeskillmaster.wowlua-ls not found"));
}

process.exitCode = failed ? 1 : 0;
