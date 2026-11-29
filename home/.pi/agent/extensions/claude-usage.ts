/**
 * Claude subscription usage in the pi footer, e.g. `Claude · 󰅐 5h 3% 󰦛 2h44m · 󰅐 7d 16% 󰦛 3d`.
 * Icons need a Nerd Font.
 *
 * Usage comes from two sources:
 *  1. Anthropic's usage endpoint (the one behind Claude Code's `/usage`), called with the Claude Code
 *     login stored in the macOS Keychain. Called on session start and after agent runs, throttled.
 *  2. `anthropic-ratelimit-unified-*` response headers, which pi-claude-bridge rebuilds from Claude
 *     Code's rate-limit events. Free and immediate, but only sent when a usage window changes.
 *
 * Whichever source reported last wins. A one-minute timer re-renders the footer so the reset
 * countdown stays current between updates.
 */
import type {
  AfterProviderResponseEvent,
  ExecResult,
  ExtensionAPI,
  ExtensionContext,
  Theme,
  ThemeColor,
} from "@earendil-works/pi-coding-agent";

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

/** The usage windows shown in the footer, in display order. */
const WINDOW_IDS = ["5h", "7d"] as const;
type WindowId = (typeof WINDOW_IDS)[number];

interface UsageWindow {
  /** Share of the window already used, 0-100. */
  percentUsed: number;
  /** When the window resets, as epoch milliseconds. */
  resetsAtMs?: number;
}

/** Latest known state of each window. A window is missing until a source reports it. */
type Usage = Partial<Record<WindowId, UsageWindow>>;

/** The part of the usage endpoint's response we read. The endpoint is undocumented. */
interface UsageEndpointResponse {
  five_hour?: UsageEndpointWindow | null;
  seven_day?: UsageEndpointWindow | null;
}

interface UsageEndpointWindow {
  /** Percentage, 0-100. */
  utilization: number | null;
  /** ISO 8601 timestamp. */
  resets_at: string | null;
}

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

const STATUS_KEY = "claude-usage";

const USAGE_ENDPOINT_URL = "https://api.anthropic.com/api/oauth/usage";
const USAGE_ENDPOINT_BETA = "oauth-2025-04-20";
/** Field of the usage endpoint's response that holds each window. */
const ENDPOINT_FIELD_BY_WINDOW: Record<WindowId, keyof UsageEndpointResponse> = {
  "5h": "five_hour",
  "7d": "seven_day",
};

/** Keychain item where Claude Code stores its OAuth login. */
const KEYCHAIN_SERVICE = "Claude Code-credentials";

/** Headers look like `anthropic-ratelimit-unified-5h-utilization`. */
const RATE_LIMIT_HEADER_PREFIX = "anthropic-ratelimit-unified-";

/** Minimum time between endpoint calls; the endpoint answers 429 when polled too often. */
const ENDPOINT_MIN_INTERVAL_MS = 5 * 60_000;
const RENDER_INTERVAL_MS = 60_000;
const KEYCHAIN_TIMEOUT_MS = 5_000;
const ENDPOINT_TIMEOUT_MS = 10_000;

/** Nerd Font icons (Material Design set): nf-md-clock_outline, nf-md-restore. */
const WINDOW_ICON = "\u{F0150}";
const RESET_ICON = "\u{F099B}";
const SEPARATOR = " · ";

/** Percent-used thresholds where the number turns yellow, then red. */
const WARNING_PERCENT = 50;
const CRITICAL_PERCENT = 80;

const MS_PER_MINUTE = 60_000;
const MINUTES_PER_HOUR = 60;
const MINUTES_PER_DAY = 24 * MINUTES_PER_HOUR;

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

/** Coarse countdown: `42m`, `2h44m`, or `3d`. */
function formatTimeUntil(targetMs: number, nowMs: number): string {
  const minutes: number = Math.max(0, Math.round((targetMs - nowMs) / MS_PER_MINUTE));
  if (minutes >= MINUTES_PER_DAY) return `${Math.round(minutes / MINUTES_PER_DAY)}d`;
  if (minutes >= MINUTES_PER_HOUR) return `${Math.floor(minutes / MINUTES_PER_HOUR)}h${minutes % MINUTES_PER_HOUR}m`;
  return `${minutes}m`;
}

function percentColor(percentUsed: number): ThemeColor {
  if (percentUsed >= CRITICAL_PERCENT) return "error";
  if (percentUsed >= WARNING_PERCENT) return "warning";
  return "success";
}

/** One window, e.g. `󰅐 5h 3% 󰦛 2h44m`: label and icons dim, percent colored by how close to the limit. */
function formatWindow(id: WindowId, window: UsageWindow, nowMs: number, theme: Theme): string {
  const percent: number = Math.round(window.percentUsed);
  let text: string = `${theme.fg("dim", `${WINDOW_ICON} ${id}`)} ${theme.fg(percentColor(percent), `${percent}%`)}`;
  if (window.resetsAtMs !== undefined) {
    text += ` ${theme.fg("dim", `${RESET_ICON} ${formatTimeUntil(window.resetsAtMs, nowMs)}`)}`;
  }
  return text;
}

/** Full footer text, or undefined when no window is known yet. */
function formatUsage(usage: Usage, nowMs: number, theme: Theme): string | undefined {
  const windows: string[] = [];
  for (const id of WINDOW_IDS) {
    const window: UsageWindow | undefined = usage[id];
    if (window) windows.push(formatWindow(id, window, nowMs, theme));
  }
  if (windows.length === 0) return undefined;

  const separator: string = theme.fg("dim", SEPARATOR);
  return [theme.fg("accent", "Claude"), ...windows].join(separator);
}

// ---------------------------------------------------------------------------
// Parsing the two sources
// ---------------------------------------------------------------------------

/** Reads the windows present in pi-claude-bridge's rate-limit headers. */
function parseRateLimitHeaders(headers: Record<string, string>): Usage {
  const usage: Usage = {};
  for (const id of WINDOW_IDS) {
    // Utilization is a fraction (0-1); reset is epoch seconds.
    const utilization: string | undefined = headers[`${RATE_LIMIT_HEADER_PREFIX}${id}-utilization`];
    if (utilization === undefined) continue;

    const resetSeconds: string | undefined = headers[`${RATE_LIMIT_HEADER_PREFIX}${id}-reset`];
    usage[id] = {
      percentUsed: Number(utilization) * 100,
      resetsAtMs: resetSeconds === undefined ? undefined : Number(resetSeconds) * 1000,
    };
  }
  return usage;
}

/** Reads the windows present in the usage endpoint's response. */
function parseEndpointResponse(body: UsageEndpointResponse): Usage {
  const usage: Usage = {};
  for (const id of WINDOW_IDS) {
    const window: UsageEndpointWindow | null | undefined = body[ENDPOINT_FIELD_BY_WINDOW[id]];
    if (window?.utilization == null) continue;

    usage[id] = {
      percentUsed: window.utilization,
      resetsAtMs: window.resets_at ? Date.parse(window.resets_at) : undefined,
    };
  }
  return usage;
}

// ---------------------------------------------------------------------------
// Extension
// ---------------------------------------------------------------------------

export default function claudeUsage(pi: ExtensionAPI): void {
  const usage: Usage = {};
  /** Epoch ms of the last endpoint call attempt, successful or not. 0 means "never". */
  let lastEndpointCallMs = 0;
  let renderTimer: ReturnType<typeof setInterval> | undefined;

  function render(ctx: ExtensionContext): void {
    const text: string | undefined = formatUsage(usage, Date.now(), ctx.ui.theme);
    if (text !== undefined) ctx.ui.setStatus(STATUS_KEY, text);
  }

  function applyUpdate(update: Usage, ctx: ExtensionContext): void {
    // Merge per window: a source may report only some windows.
    Object.assign(usage, update);
    render(ctx);
  }

  /** Claude Code's OAuth access token, or undefined when Claude Code is not logged in. */
  async function readClaudeCodeAccessToken(): Promise<string | undefined> {
    const result: ExecResult = await pi.exec("security", ["find-generic-password", "-s", KEYCHAIN_SERVICE, "-w"], {
      timeout: KEYCHAIN_TIMEOUT_MS,
    });
    if (result.code !== 0) return undefined;

    const credentials: { claudeAiOauth?: { accessToken?: string } } = JSON.parse(result.stdout);
    return credentials.claudeAiOauth?.accessToken;
  }

  /** Calls the usage endpoint unless it was called within the last ENDPOINT_MIN_INTERVAL_MS. */
  async function refreshFromEndpoint(ctx: ExtensionContext): Promise<void> {
    if (Date.now() - lastEndpointCallMs < ENDPOINT_MIN_INTERVAL_MS) return;
    // Set before the call so concurrent triggers don't call twice, and failures are throttled too.
    lastEndpointCallMs = Date.now();

    try {
      const token: string | undefined = await readClaudeCodeAccessToken();
      if (!token) return;

      // shortcut: an expired token just fails (no refresh); Claude Code refreshes it on its next run.
      const response: Response = await fetch(USAGE_ENDPOINT_URL, {
        headers: { Authorization: `Bearer ${token}`, "anthropic-beta": USAGE_ENDPOINT_BETA },
        signal: AbortSignal.timeout(ENDPOINT_TIMEOUT_MS),
      });
      if (!response.ok) return;

      const body = (await response.json()) as UsageEndpointResponse;
      applyUpdate(parseEndpointResponse(body), ctx);
    } catch {
      // Best-effort display: a failed call leaves the last known usage on screen.
    }
  }

  pi.on("session_start", async (_event, ctx: ExtensionContext): Promise<void> => {
    // A new session (or /reload) should show fresh numbers right away, regardless of the throttle.
    lastEndpointCallMs = 0;
    clearInterval(renderTimer);
    renderTimer = setInterval(() => render(ctx), RENDER_INTERVAL_MS);
    await refreshFromEndpoint(ctx);
  });

  pi.on("session_shutdown", (): void => {
    clearInterval(renderTimer);
  });

  // agent_settled fires once a run is fully finished (after retries), so idle sessions never poll.
  pi.on("agent_settled", (_event, ctx: ExtensionContext): void => {
    void refreshFromEndpoint(ctx);
  });

  pi.on("after_provider_response", (event: AfterProviderResponseEvent, ctx: ExtensionContext): void => {
    const update: Usage = parseRateLimitHeaders(event.headers);
    if (Object.keys(update).length > 0) applyUpdate(update, ctx);
  });
}
