# TODO

**Project**: Claude Code Log Viewer
**Version**: 3.3.0
**Last Updated**: 2026-03-13

---

## Known Issues (fix these)

**TECHNICAL.md has stale CORS info**
The doc still describes the wildcard `Access-Control-Allow-Origin: *` header, but the code was already updated to restrict this to localhost-only. The doc needs to catch up.

**Wrong installer filename in some docs**
Several places reference `./install.sh`, which doesn't exist. The correct files are `./install-macos.sh` and `./install-linux.sh`. Any doc referencing the old name should be updated.

**TROUBLESHOOTING.md has broken systemd commands**
The systemd commands in that doc are missing the `--user` flag and use the wrong service name (`claude-logviewer` instead of `cc-logviewer`). Someone following those steps will get errors.

**README project structure tree is stale**
The tree doesn't reflect the current file layout. It's missing several files that exist and listing some that don't.

**Version footer says 3.0.0 in multiple docs**
Several docs in the `docs/` folder still have a 3.0.0 version footer. They should say 3.3.0.

---

## Planned Features

**Windows service installer script**
`install-windows.bat` doesn't exist yet. The PowerShell script (`install-windows.ps1`) covers basic setup but a `.bat` version would help users who can't or won't run PowerShell.

**Session tagging and favorites**
Let users tag sessions with custom labels and mark sessions as favorites. Would need a small local JSON store to persist tags since the source JSONL files shouldn't be modified.

**Conversation statistics dashboard**
A simple stats view: total sessions, messages per session, most active dates, estimated token usage over time. All derived from existing data, no new tracking needed.

**Dark/light theme toggle**
The UI currently has one fixed theme. Adding a toggle with localStorage persistence is straightforward and a common user request.

**Configurable log source directories**
Right now the tool looks for Claude Code logs in their default location. Users who've moved things around can't point it at a custom path without editing source. A settings UI for this would help.

**Session export to HTML**
Export a session as a standalone HTML file with embedded styles, so it looks right when opened in a browser without any additional tooling.

---

## Technical Debt

**app.js is 1080 lines in a single file**
It works, but it's getting hard to navigate. At minimum it could be split by concern: API calls, UI rendering, event handlers, utilities. No framework needed, just better organization.

**No test files yet**
The `tests/` directory exists but there are no actual test files in it. The infrastructure is there, but nothing runs yet.

**Keyboard shortcuts are macOS-biased**
The current shortcuts use `Cmd+F` and similar. On Linux/Windows these should be `Ctrl+F`. Need to detect the OS at runtime and show the right hint, or just use neutral keys that work everywhere.

**Shell scripts have inconsistent error handling**
Some scripts use `set -e`, some don't. Some check for errors after commands, others assume success. Should standardize across all install/uninstall scripts.

**SETUP.md and INSTALLATION.md have overlapping content**
These two docs cover a lot of the same ground. Worth merging or clearly splitting their scope so users know which one to read.

---

## Future Work

**pytest test suite**
Write unit tests for `extract_logs.py` (parsing edge cases, malformed JSONL, empty files) and `server-daemon.py` (routing, response codes, error handling).

**Browser E2E tests**
Use Playwright or similar to test the full UI flow: load sessions, search, export, navigate.

**GitHub Actions CI**
The current CI only runs on Linux. Add macOS and Windows runners to catch platform-specific regressions before they ship.

**WebSocket for live log tailing**
The current auto-refresh works by polling. A WebSocket connection would be more efficient and would allow true real-time updates when new sessions appear.
