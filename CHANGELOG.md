# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [3.5.0] - 2026-03-13

### Security (Forensic Audit Remediation)

**Backend (server-daemon.py):**
- C1: Fixed path traversal bypass via string prefix check. Now uses `relative_to()` for path containment validation
- M2: Strip query string from URL path before file resolution (prevents log injection)
- H1: XSS fix in PDF export. Role values now whitelisted to `{user, assistant, system, unknown}` before CSS class injection
- H2: Content-Length header now validated (type, range, 10MB max) in all three POST handlers
- L3: Removed dead POST body read in `handle_refresh_data`
- L4: Consolidated duplicate path computation to use `EXTRACT_SCRIPT` constant

**Frontend (app.js):**
- C3: Replaced `document.write()` in PDF export with Blob URL approach (prevents XSS in child window)
- H4: Added path traversal validation in `loadConversation` (rejects `..` and non-alphanumeric paths)
- H5: Fixed document click listener leak (old handler now removed before adding new one)
- M10: Fixed null title crash in `exportToPlainText`
- M11: Added 200ms debounce to search input (prevents DOM thrashing)
- M16: Added `response.ok` check before `response.json()` in `handleRefresh`

**Shell Scripts:**
- H10/H11: Upgraded all 9 shell scripts from `set -e` to `set -euo pipefail`
- H14: Added `launchctl bootout` before `bootstrap` in `scripts/reset_service.sh`
- H15: Added path guard in `uninstall-linux.sh` to refuse `rm -rf` on dangerous paths
- C4: Replaced hardcoded username in plist template with `__INSTALL_DIR__` placeholder
- L22: Fixed `--force` flag in `uninstall-linux.sh` to actually skip confirmation

### Fixed
- Initialized unbound variables in uninstall scripts for `set -u` compatibility
- Added `|| true` guards on grep-based port lookups for `set -o pipefail` compatibility

## [3.4.0] - 2026-03-13

### Added
- CODE_OF_CONDUCT.md (Contributor Covenant v2.1)
- SECURITY.md (vulnerability reporting policy and security boundaries)
- docs/API.md (full REST API reference with request/response formats)
- docs/DEPLOYMENT.md (local deployment and release process)
- docs/LEARNINGS.md (development gotchas and lessons learned)
- docs/PRD.md (product requirements document)
- docs/TODO.md (known issues, planned features, technical debt)

### Changed
- AGENTS.md rewritten to differentiate from CLAUDE.md (agent interaction guide vs AI context)
- VERSION_MAP.md updated with correct active version (3.4.0) and full history
- docs/README.md rebuilt as master documentation index linking all 17 docs files
- docs/TECHNICAL.md updated stale SETUP.md references to point to correct files
- docs/INSTALLATION.md updated stale SETUP.md reference

### Moved
- AUDIT_REPORT.md moved to archive/ (historical artifact)
- docs/DOCUMENTATION_INDEX.md merged into docs/README.md, archived
- docs/SETUP.md merged into docs/INSTALLATION.md and docs/PLATFORM-GUIDE.md, archived

## [3.3.0-shell-hardening] - 2026-03-13 16:45 CST

### Fixed
- **CRITICAL**: scripts/reset_service.sh - replaced hardcoded /Users/user/ path with $HOME, added set -e
- **CRITICAL**: uninstall-macos.sh - fixed unquoted command substitution in kill -9 $(lsof) to safely capture PIDs first
- **CRITICAL**: config/com.claudecode.logviewer.plist - added comment documenting that hardcoded paths are installer template placeholders
- **HIGH**: install-macos.sh - fixed broken paths src/server-daemon.py -> src/backend/server-daemon.py and src/extract_logs.py -> src/backend/extract_logs.py
- **HIGH**: install-macos.sh - fixed hardcoded /Users/user/ in sed command, removed dead INSTALL_DIR_ESCAPED variable
- **HIGH**: uninstall-macos.sh and uninstall-linux.sh - initialized FORCE and KEEP_ALIASES defaults, fixed argument parsing to loop through all args
- **HIGH**: uninstall-macos.sh and uninstall-linux.sh - replaced ((issues++)) with issues=$((issues + 1)) for set -e safety
- **HIGH**: uninstall-macos.sh and uninstall-linux.sh - narrowed overly broad pkill pattern from "claude.*log.*viewer" to "cc-logviewer"
- **HIGH**: src/backend/extract_logs.py - replaced bare except: clauses with except Exception:

## [3.2.0-security] - 2026-03-13 00:56 CST

### Fixed
- **C1 (CRITICAL)**: XSS in showSummary() - summary content now escaped via escapeHTML()
- **C2 (CRITICAL)**: XSS in showSummaryError() - error message now escaped via escapeHTML()
- **C3 (CRITICAL)**: XSS in displayConversation() info box - filePath and sessionId now escaped
- **H3 (HIGH)**: XSS in error display paths - all innerHTML error injections (result.error, error.message) now escaped
- **H5 (HIGH)**: Null check added for popup window in exportToPDF() to handle blocked popups
- **M5 (MEDIUM)**: displayTime now uses conversation's first message timestamp instead of current time

### Added
- escapeHTML() sanitization helper function at top of app.js

### Removed
- Moved stale files to AI-Pre-Trash: index.html.new (duplicate), app.js.summary-fix.backup.20251105_191552 (stale backup)

## [1.0.0-compliance] - 2026-03-13 00:43 CST

### Added
- CLAUDE.md and AGENTS.md project context files
- .gitignore for Python + JS project
- .editorconfig for consistent formatting
- .python-version (3.11)
- VERSION_MAP.md with version history
- run-source-linux.sh, run-source-mac.sh, run-source-windows.bat
- Full docs suite: DOCUMENTATION_INDEX, ARCHITECTURE, BUILD_COMPILE, DEVELOPMENT, INSTALLATION, QUICK_START, TECHSTACK, TROUBLESHOOTING, FAQ, WORKFLOW
- archive/, tests/, legacy/, resources/ directories with .gitkeep

### Changed
- Consolidated assets/ directory into resources/
- Updated README.md directory tree to reference resources/ instead of assets/
- Fixed LICENSE copyright to "Jason 'Heathen' Adams"
- Made all .sh files executable

### Removed
- OS junk files (.DS_Store, ._ files) cleaned from entire project
- Moved stray root files to AI-Pre-Trash: TECH-STACK.md, extraction.log, com.claudecode.logviewer.plist
- Removed __pycache__ from root
- Removed empty directories

## [Unreleased-prior]

### Added
- Universal project structure implementation
- Enhanced documentation organization
- Technology stack documentation
- Professional standards compliance

### Changed
- Moved install script to scripts/ directory
- Reorganized documentation into logical hierarchy
- Added comprehensive documentation navigation
- Improved project structure for maintainability

### Fixed
- Removed .DS_Store files throughout project
- Enhanced file organization according to standards

## [3.0.0] - 2025-10-10

### Added
- Complete project standardization to professional framework
- Universal folder structure with GitHub integration
- Comprehensive documentation hierarchy
- Technology stack documentation
- Contributing guidelines and code of conduct
- Environment configuration template
- Project roadmap and TODO tracking

### Changed
- **BREAKING**: Moved install.sh from root to scripts/install.sh
- **BREAKING**: Reorganized documentation structure
- Enhanced README with improved navigation
- Updated documentation to follow universal standards
- Improved project organization for collaboration

### Fixed
- Resolved file organization inconsistencies
- Enhanced project maintainability
- Improved documentation accessibility

### Security
- Added .env.example for secure configuration management
- Enhanced documentation for security considerations

## [2.0.0] - 2025-10-05

### Added
- Compact view functionality for clean dialogue reading
- Solid black background theme implementation
- Proper HTML structure for tool calls and reasoning display
- Timestamped backup system for file modifications
- System message toggle functionality
- Enhanced conversation export capabilities

### Changed
- Improved CSS styling for better readability
- Enhanced error handling for malformed data
- Optimized conversation loading performance
- Improved user interface responsiveness

### Fixed
- Fixed compact view toggle functionality
- Resolved styling issues with tool call display
- Enhanced JSON parsing for complex conversation structures
- Improved browser compatibility

## [1.0.0] - 2025-10-04

### Added
- Initial release of Claude Code Log Viewer
- LaunchAgent service setup for macOS
- Dark theme user interface
- Conversation browsing and filtering
- Date-based conversation organization
- Search functionality within conversations
- Export conversations to Markdown format
- Service management scripts
- Complete installation automation

### Features
- Web-based conversation viewer
- Real-time conversation data refresh
- Search and filter capabilities
- Export functionality
- System service integration
- Professional documentation

## [0.9.0] - 2025-10-03 (Beta)

### Added
- Beta version for initial testing
- Basic conversation viewing
- Service management functionality
- Installation script prototype

---

**Current Version**: 3.5.0
**Last Updated**: 2026-03-13