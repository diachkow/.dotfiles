/**
 * Loads secrets from files, and plain settings, into pi's environment at startup, so extensions that read env vars
 * (e.g. pi-web-tools) get them however pi was launched.
 *
 * Config: ~/.pi/agent/secrets-env.json, mapping env var name -> secret file path ("~/" allowed),
 * or -> { "value": "..." } for non-secret literals:
 *   {
 *     "PI_WEB_TOOLS_EXA_API_KEY": "~/.secrets/EXA_API_KEY",
 *     "PI_WEB_TOOLS_EXA_ENDPOINT": { "value": "https://mcp.exa.ai/mcp" }
 *   }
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

/** Returns the text of a `{ "value": "..." }` entry, or undefined for any other shape. */
function literal(entry: unknown): string | undefined {
  const value = (entry as { value?: unknown } | null)?.value;
  return typeof value === "string" ? value : undefined;
}

/** Exports the configured variables and returns the problems found. */
function load(): string[] {
  let map: unknown;
  try {
    map = JSON.parse(readFileSync(CONFIG, "utf8"));
  } catch (err) {
    return isMissing(err) ? [] : [`${CONFIG}: ${(err as Error).message}`];
  }
  if (!map || typeof map !== "object" || Array.isArray(map)) return [`${CONFIG}: expected {"NAME": "path" or {"value": "..."}}`];

  const problems: string[] = [];
  for (const [name, entry] of Object.entries(map)) {
    const text = literal(entry);
    if (typeof entry !== "string" && text === undefined) {
      problems.push(`${name}: expected a file path or {"value": "..."}`);
      continue;
    }
    if (process.env[name]) continue;
    try {
      const value = (text ?? readFileSync(expand(entry as string), "utf8")).trim();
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
