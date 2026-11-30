---
name: cdp-browser
description: Use when a task needs a real, logged-in web browser from the CLI — reading pages that need a login, checking what a site shows, or clicking through a web UI — using a dedicated Chrome/Edge profile exposed on a local remote debugging port and the Chrome DevTools MCP tools (mcp__*chrome-devtools*__*). Covers launching the debug browser, checking the port, human-only login, reading pages with snapshots, pacing, and shutting the port down afterwards.
---

# CDP browser (separate profile + remote debugging port)

A dedicated Chrome or Edge instance runs with `--remote-debugging-port` and its own
`--user-data-dir`. Chrome DevTools MCP attaches to `http://127.0.0.1:<port>` and
drives it. The everyday browser profile is never exposed; only the debug profile is.

The port defaults to 9222. Set `CDP_PORT` before starting Claude Code to change it
(the MCP server reads it at startup).

## 1. Make sure the browser is up

```sh
lsof -nP -iTCP:9222 -sTCP:LISTEN          # no output = not running
curl -s http://127.0.0.1:9222/json/version
```

If it is not running, launch it with the bundled script (macOS and Linux):

```sh
sh "<this skill's directory>/scripts/launch-browser.sh" chrome   # or: edge
```

The script refuses to start a second instance if the port is already in use and
prints the browser version when ready. It opens the `Default` profile directly so
the profile picker does not block the window. Profiles live in `~/.chrome-debug-profile`
or `~/.edge-debug-profile` (override with `CDP_PROFILE_DIR`). Never put a profile
directory inside a repository: it holds login cookies.

If the MCP tools report they cannot connect, the browser was probably started after
the MCP server gave up. Start the browser, then reconnect the server with `/mcp`.

## 2. Login is done by the human

- The first time a profile is used, ask the user to log in to the site in the
  debug browser window themselves. Do not type passwords, 2FA codes, or answer
  CAPTCHAs. You may open the login page for them (`navigate_page`).
- Ask them to turn on the site's "keep me signed in" option. Without it many
  sites use session cookies, and the login is gone after the browser quits even
  though the profile directory remains.
- Whenever a login page, CAPTCHA, or "unusual activity" page appears mid-task,
  stop and ask the user to deal with it. Resume only after they say so.

## 3. Read first

1. `list_pages` to see existing tabs; reuse one with `navigate_page` rather than
   opening many tabs.
2. `take_snapshot` to read the page as an accessibility tree. Prefer it over
   screenshots: it is text, it includes content inside iframes, and every
   interactive element gets a `uid` you can act on.
3. Use `take_screenshot` only when layout or images matter.
4. `wait_for` a known text before reading pages that load content late.

Notes:

- Snapshot and screenshot `filePath` must be inside the current workspace;
  paths such as `/tmp` are rejected. Omit `filePath` to get the result inline.
- Console errors reported after navigation (e.g. a stray 500 on a sub-resource)
  are often harmless; check whether the content you need actually rendered.
- If the site offers a public API or export for the data, prefer that for bulk
  reading and use the browser to spot-check or for things only the UI can do.

## 4. Acting on the page

- Act only through the UI tools: `click`, `fill`, `fill_form`, `press_key`,
  `hover`, `select_page`, `handle_dialog`. Always take a fresh snapshot first and
  use the `uid` from it.
- `evaluate_script` is blocked by this plugin's hook. Running JavaScript in the page
  can call a site's internal endpoints directly, bypassing the UI and whatever
  rate limits or bot checks the site relies on. Do not try to work around the block.
- Before any change that other people can see or that is hard to undo (posting,
  saving, deleting, editing shared content), show the user the exact targets and
  count, and get confirmation.
- Pace actions like a person would: several seconds between page loads or writes,
  slower for bulk work. Stop immediately on HTTP 429, CAPTCHA, or repeated errors,
  and report what happened instead of retrying.
- After a batch of changes, re-read the page to verify the result.

## 5. Finish

Ask the user to quit the debug browser (Cmd+Q / close all its windows) when the
work is done. The port closes with it; the profile directory keeps a persistent
login ("keep me signed in") for next time. Confirm with `lsof -nP -iTCP:9222 -sTCP:LISTEN` (no output).

## Troubleshooting

- **`list_pages` returns nothing**: the window may be stuck on the profile picker
  (`chrome://profile-picker` in `curl -s http://127.0.0.1:9222/json/list`). Ask the
  user to pick the profile, or relaunch with `--profile-directory=Default`.
- **Logged out after a restart**: the login used session cookies. Log in again
  with "keep me signed in" turned on.
- **Port flag ignored / port never opens**: Chrome 136+ ignores
  `--remote-debugging-port` on the default data directory. Always pass a separate
  `--user-data-dir` (the script does).
- **Managed machine**: the `RemoteDebuggingAllowed` policy can disable remote
  debugging. Check `chrome://policy` or `edge://policy`.
- **`npx` fails**: the MCP server is fetched from the npm registry
  (`chrome-devtools-mcp`); the machine needs registry access.
