/**
 * Loads secrets from files into pi's environment at startup, so extensions that read env vars
 * (e.g. pi-web-tools) get them however pi was launched.
 *
 * Config: ~/.pi/agent/secrets-env.json, mapping env var name -> secret file path ("~/" allowed):
 *   { "PI_WEB_TOOLS_EXA_API_KEY": "~/.secrets/EXA_API_KEY" }
 *
 * A variable already set in the environment wins. A missing config or secret file is skipped
 * silently; any other problem is shown as an error on session start and never breaks startup.
 */
import { readFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const CONFIG = join(homedir(), ".pi", "agent", "secrets-env.json");
const expand = (p: string) => (p.startsWith("~/") ? join(homedir(), p.slice(2)) : p);
const isMissing = (err: unknown) => (err as NodeJS.ErrnoException).code === "ENOENT";

/** Exports the configured secrets and returns the problems found. */
function load(): string[] {
  let map: unknown;
  try {
    map = JSON.parse(readFileSync(CONFIG, "utf8"));
  } catch (err) {
    return isMissing(err) ? [] : [`${CONFIG}: ${(err as Error).message}`];
  }
  if (!map || typeof map !== "object" || Array.isArray(map)) return [`${CONFIG}: expected {"NAME": "path"}`];

  const problems: string[] = [];
  for (const [name, file] of Object.entries(map)) {
    if (typeof file !== "string") {
      problems.push(`${name}: path must be a string`);
      continue;
    }
    if (process.env[name]) continue;
    try {
      const value = readFileSync(expand(file), "utf8").trim();
      if (value) process.env[name] = value;
    } catch (err) {
      // Node's fs error messages name the path, never the file contents.
      if (!isMissing(err)) problems.push(`${name}: ${(err as Error).message}`);
    }
  }
  return problems;
}

export default function (pi: ExtensionAPI) {
  const problems = load();
  if (problems.length) {
    pi.on("session_start", (_e, ctx) => ctx.ui.notify(`secrets-env: ${problems.join("; ")}`, "error"));
  }
}
