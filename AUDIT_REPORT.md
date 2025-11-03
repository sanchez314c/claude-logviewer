# FORENSIC AUDIT REPORT -- Claude Code Log Viewer

**Audit Date:** 2026-03-13
**Auditor:** Master Control (Claude Code)
**Framework Location:** /home/user/RAID/Development/Projects/portfolio/claude-logviewer
**Total Files Analyzed:** 75
**Total Lines of Code:** 5,366

## EXECUTIVE SUMMARY

Claude Code Log Viewer is a well-structured local tool with a clean architecture (Python stdlib backend + vanilla JS frontend). The previous audit (v3.2.0) addressed several XSS vulnerabilities and the codebase has improved since then. However, this forensic deep-dive uncovered significant findings across all layers.

The most pressing issues are: (1) API key transport over plain HTTP between browser and server, (2) path traversal vectors in both backend and frontend, (3) overly broad process killing via `pkill -f` in shell scripts, (4) CI pipeline that silently swallows all test and security scan failures, and (5) missing shell safety flags (`set -euo pipefail`) across all scripts.

Total findings: 100 (8 CRITICAL, 17 HIGH, 28 MEDIUM, 23 LOW, 24 INFO)

## SEVERITY CLASSIFICATION

- **CRITICAL**: Security vulnerabilities, data loss risks, breaking bugs
- **HIGH**: Significant bugs, reliability issues, major gaps
- **MEDIUM**: Code quality issues, minor bugs, missing error handling
- **LOW**: Style issues, minor improvements, nice-to-haves
- **INFO**: Observations, architectural notes, suggestions

---

## FILE INVENTORY

| File | Category | Lines |
|------|----------|-------|
| src/backend/server-daemon.py | Backend server | 636 |
| src/backend/extract_logs.py | Log extraction | 302 |
| src/frontend/app.js | Frontend logic | 1,080 |
| src/frontend/index.html | App shell | 95 |
| src/frontend/styles.css | Styles | 1,363 |
| src/shared/service_manager.sh | macOS service mgr | ~120 |
| src/shared/linux_service_manager.sh | Linux service mgr | ~170 |
| src/shared/windows_service_manager.ps1 | Windows service mgr | ~250 |
| install-linux.sh | Linux installer | ~200 |
| install-macos.sh | macOS installer | ~180 |
| install-windows.ps1 | Windows installer | ~250 |
| uninstall-linux.sh | Linux uninstaller | ~420 |
| uninstall-macos.sh | macOS uninstaller | ~250 |
| uninstall-windows.ps1 | Windows uninstaller | ~200 |
| scripts/reset_service.sh | macOS service reset | ~35 |
| run-source-linux.sh | Linux dev runner | ~25 |
| run-source-mac.sh | macOS dev runner | ~20 |
| run-source-windows.bat | Windows dev runner | ~20 |
| config/cc-logviewer.service | systemd unit | ~30 |
| config/com.claudecode.logviewer.plist | launchd plist | ~46 |
| config/install-windows-service.ps1 | Windows service cfg | ~250 |
| .github/workflows/ci.yml | CI pipeline | ~170 |

---

## FINDINGS BY SEVERITY

### CRITICAL FINDINGS

**C1 -- Path Traversal: String Prefix Check Bypass (Backend)**
- File: `server-daemon.py:187-194`
- The `startswith()` check for path containment can be bypassed with sibling directories whose names begin with `data`. E.g., `/data/../data_evil/secret` resolves to pass the prefix check.
- Fix: Use `full_path.relative_to(data_dir)` instead of string prefix matching.

**C2 -- API Key Transmitted Over Plain HTTP**
- Files: `server-daemon.py:282-291`, `app.js:912`
- The Anthropic API key is sent from browser to local server via unencrypted HTTP POST body. Any local process monitoring loopback traffic can intercept it.
- Fix: Store the API key server-side in an environment variable. Remove from client-server protocol.

**C3 -- XSS via `document.write()` in PDF Export Window**
- File: `app.js:659`
- Server-returned HTML is written directly into a new browser window with no sanitization.
- Fix: Use Blob URL instead of `document.write()`.

**C4 -- Hardcoded Username in Committed Plist Template**
- File: `config/com.claudecode.logviewer.plist:14,18,32,35`
- Real system username `user` exposed in committed file. Template should use placeholder tokens.
- Fix: Replace hardcoded paths with `__INSTALL_DIR__` tokens.

**C5 -- Unquoted `$pids` Passed to `kill` (Shell)**
- File: `uninstall-macos.sh:131`
- Word splitting on unquoted variable passed to `kill -9`. Use array-based approach.

**C6 -- Overly Broad `pkill -f` Pattern (Shell)**
- Files: `uninstall-linux.sh:102,161`, `uninstall-macos.sh:68,123`, `scripts/reset_service.sh:11-12`
- `pkill -f "server-daemon.py"` matches any process with that string in its arguments. Can kill unrelated processes.
- Fix: Use PID-file-based process management.

**C7 -- `innerHTML` with Inline `onclick` Handlers (Frontend)**
- File: `app.js:807-860,946-974`
- Multiple `innerHTML` assignments contain `onclick="..."` attribute handlers. Blocks CSP adoption, creates global function exposure.
- Fix: Use `createElement` + `addEventListener`.

**C8 -- `sed -i` Cross-Platform Issue with Silent Failure**
- File: `uninstall-linux.sh:195-200`
- `sed -i.bak` combined with `|| true` means failures are silently swallowed. Backup file immediately deleted, destroying safety net.

### HIGH FINDINGS

**H1 -- XSS via `role` in CSS Class Attribute (Backend PDF)**
- File: `server-daemon.py:528-529`
- `role` value injected into class attribute without whitelisting. Fix: whitelist to known roles only.

**H2 -- Content-Length Not Validated Before int() Conversion**
- File: `server-daemon.py:117,230,272`
- Malformed Content-Length can crash handler or cause memory exhaustion via `rfile.read(-1)`.

**H3 -- Subprocess Not Killed on Timeout**
- File: `server-daemon.py:78-84,138-144`
- `TimeoutExpired` leaves child process running. Orphan accumulation on repeated refreshes.

**H4 -- Path Traversal via Unvalidated `filePath` in Frontend**
- File: `app.js:267`
- `fetch('data/' + filePath)` with no validation. Tampered `index.json` could request arbitrary server files.

**H5 -- Document Click Listener Leak**
- File: `app.js:448-452`
- New click listener added to `document` on every conversation load. Never removed. Memory leak.

**H6 -- CI Security Scan Non-Blocking**
- File: `.github/workflows/ci.yml:157-158`
- `bandit` and `safety` failures swallowed by `|| echo`. Security issues merge undetected.

**H7 -- CI Test Failures Masked**
- File: `.github/workflows/ci.yml:69`
- `pytest ... || echo "No tests found"` masks both missing tests AND failing tests.

**H8 -- CI Security Job Excluded from Deploy Gate**
- File: `.github/workflows/ci.yml:163`
- `deploy-docs` does not depend on `security-scan` job.

**H9 -- Windows Service PATH Injection**
- File: `config/install-windows-service.ps1:194`
- User's `$env:PATH` passed into service environment. Local privilege escalation vector.

**H10 -- Missing `set -o pipefail` in All Shell Scripts**
- All `.sh` files lack `set -o pipefail`. Pipeline failures silently ignored.

**H11 -- Missing `set -u` in All Shell Scripts**
- No script uses `set -u`. Unbound variables silently expand to empty string.

**H12 -- Hardcoded Developer Path in macOS Installer**
- File: `install-macos.sh:117`
- `sed` substitution searches for `/Users/user/.claude/cc-logviewer` literally.

**H13 -- macOS Installer Copies Entire Directory**
- File: `install-macos.sh:112`
- `cp -R .` copies `.git/`, `.env`, developer artifacts into install location.

**H14 -- `launchctl bootstrap` Without Prior `bootout`**
- File: `scripts/reset_service.sh:28`
- Repeated runs fail silently because service is already registered.

**H15 -- No Guard Against `rm -rf` on Dangerous Paths**
- File: `uninstall-linux.sh:142-149`
- No validation that `$PROJECT_DIR` is not `/`, `$HOME`, or empty before `rm -rf`.

**H16 -- `innerHTML` with `escapeHTML` -- Fragile XSS Pattern**
- File: `app.js:365-369`
- Pattern is currently safe but one missed `escapeHTML` call creates immediate XSS.

**H17 -- Download Filename Insufficient Sanitization**
- File: `app.js:624,682,723`
- Only slashes sanitized. Unicode direction overrides, null bytes not handled.

### MEDIUM FINDINGS

**M1** -- Duplicate endpoint logic: `handle_refresh` vs `handle_refresh_data` (server-daemon.py:66-182)
**M2** -- Query string included in `data_path` + log injection (server-daemon.py:187)
**M3** -- Log injection via unsanitized user input in logger calls (server-daemon.py:196,218,241)
**M4** -- Relative paths in extract_logs.py -- CWD dependent (extract_logs.py:29,157)
**M5** -- No rate limiting on any endpoint (server-daemon.py)
**M6** -- Unbounded messages list in PDF export (server-daemon.py:238)
**M7** -- Full JSON files loaded just for 100-char preview (extract_logs.py:251-257)
**M8** -- 300-second API timeout blocks handler threads (server-daemon.py:383)
**M9** -- DOM queries before DOMContentLoaded (app.js:20-32)
**M10** -- Crash on `exportToPlainText` when title is null (app.js:688)
**M11** -- Unthrottled search input -- DOM thrashing every keystroke (app.js:55)
**M12** -- `window.currentSummaryData` global state -- session bleeding (app.js:868)
**M13** -- Production `console.log` statements (25+) leak internal state (app.js)
**M14** -- Missing `aria-label` on icon-only buttons (index.html:15-23)
**M15** -- Modal missing focus trap and Escape key handler (app.js:80-103)
**M16** -- Refresh response not validated before `.json()` parse (app.js:185)
**M17** -- Python 3.8 (EOL) pinned in all CI jobs (ci.yml:18,60,148)
**M18** -- CSS lint and markdown lint failures silently swallowed (ci.yml:100,116)
**M19** -- `ProtectHome=read-only` conflicts with `ReadWritePaths` (cc-logviewer.service:21-22)
**M20** -- Admin privilege check defined but never called (install-windows-service.ps1:49-53)
**M21** -- `$REPLY` not quoted in regex comparisons (multiple shell scripts)
**M22** -- Race condition: fixed sleep before port check (uninstall scripts)
**M23** -- `service_manager.sh` missing all safety flags (service_manager.sh:1)
**M24** -- `chmod +x` on `.py` files unnecessary (install-linux.sh:181)
**M25** -- Python version output not validated (install-linux.sh:75)
**M26** -- Unanchored `grep` on `launchctl list` (service_manager.sh:31,84,98)
**M27** -- Brittle `awk` parsing of `launchctl list` (service_manager.sh:32-33)
**M28** -- `PORT_INFO` uninitialized before reference (linux_service_manager.sh:156-163)

### LOW FINDINGS

**L1** -- PID file write not atomic (server-daemon.py:609-611)
**L2** -- `safe_filename` not fully sanitized for Content-Disposition (server-daemon.py:247)
**L3** -- POST body read but never used in `handle_refresh_data` (server-daemon.py:117-122)
**L4** -- `EXTRACT_SCRIPT` constant unused; paths recomputed inline (server-daemon.py:42,70,124)
**L5** -- Log FileHandler uses relative path (extract_logs.py:22)
**L6** -- `get_file_mtime` returns 0 on error causing infinite reprocessing (extract_logs.py:51-56)
**L7** -- `create_index` date filter too loose (extract_logs.py:244)
**L8** -- `escapeHTML` returns empty string for `0` and `false` (app.js:5-10)
**L9** -- Deprecated `execCommand('copy')` in clipboard fallback (app.js:1032)
**L10** -- `logo-link` element absent from HTML -- dead handler (app.js:24)
**L11** -- `message_count` rendered without type validation (app.js:238)
**L12** -- `timestamp` variable shadowed in inner scope (app.js:343,473)
**L13** -- JSON export filename double-extension bug (app.js:682)
**L14** -- Global `*` transition CSS rule is performance-hostile (styles.css:1040-1044)
**L15** -- No log rotation for Linux service (cc-logviewer.service:13-14)
**L16** -- macOS plist missing `ProcessType=Background` (com.claudecode.logviewer.plist)
**L17** -- Non-deterministic Python version resolution in Windows installer (install-windows-service.ps1:65-77)
**L18** -- CI doc link check is a no-op (ci.yml:109-110)
**L19** -- `.serena/project.yml` committed to repository (should be gitignored)
**L20** -- No minimum Python version (3.8+) check in install/run scripts
**L21** -- Backup files from alias removal accumulate indefinitely
**L22** -- `--force` flag does not actually skip confirmation (uninstall-linux.sh:414-419)
**L23** -- Windows batch script has no error check after first Python call

### INFO FINDINGS

I1 -- `requests` is an undeclared third-party dependency
I2 -- `daemon_threads=True` causes truncated responses on shutdown
I3 -- Hardcoded model ID (`claude-sonnet-4-5-20250929`) will silently fail on deprecation
I4 -- Error strings embed Markdown/emoji -- couples data to presentation
I5 -- State file read/write not process-safe (no file locking)
I6 -- Dead CSS for `#logo-link` element
I7 -- Multiple CSS classes with no active consumers
I8 -- Version strings out of sync (3.2.0 vs 3.1.0 in different files)
I9 -- `#current-date` span never populated by JS
I10 -- `export-container` missing `flex: 1`
I11 -- Missing meta description and favicon
I12 -- `pre code` CSS rule duplicated
I13 -- macOS plist missing `AbandonProcessGroup`
I14 -- No dependency version pinning in CI
I15 -- EditorConfig does not cover PowerShell files
I16 -- No `RequiresMountsFor` in systemd unit
I17 -- Deprecated `launchctl load/unload` API in service_manager.sh
I18 -- Dead code checking for always-present POSIX utilities
I19 -- Inconsistent `systemctl` error handling
I20 -- PowerShell `Write-Error` function shadows built-in cmdlet
I21 -- Module-scope `Get-Command` runs at parse time
I22 -- `install-macos.sh` changes `cd` without subshell
I23 -- `wc -l` whitespace handling fragile
I24 -- No pre-flight check for required Python scripts in run scripts

---

## REMEDIATION PRIORITY

1. **CRITICAL** (fix immediately): C1-C8
2. **HIGH** (fix before any deployment): H1-H17
3. **MEDIUM** (fix in next development cycle): M1-M28
4. **LOW** (fix when touching related code): L1-L23

---

*Report generated by Master Control. END OF LINE.*
