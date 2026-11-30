#!/bin/sh
# PreToolUse hook: deny evaluate_script.
# Running arbitrary JS in the page can call a site's internal APIs directly,
# bypassing the UI (and any rate limits or bot checks the site relies on).
# Use snapshots and clicks instead.
cat >/dev/null
cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"cdp-browser blocks evaluate_script. Read the page with take_snapshot and act through click/fill/press_key instead of running JavaScript."}}
JSON
