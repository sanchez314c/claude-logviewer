# Project: Claude Code Log Viewer

## Overview
Web-based viewer for Claude Code conversation logs. Python backend serves a vanilla JavaScript frontend. Cross-platform service support (macOS LaunchAgent, Linux systemd, Windows Service).

## Tech Stack
- Backend: Python 3.8+ (http.server standard library)
- Frontend: Vanilla JavaScript (ES6+), HTML5, CSS3
- Service: Cross-platform (LaunchAgent / systemd / Windows Service)
- Port: 8001 (localhost)

## Development Commands
- Run server: `python3 src/backend/server-daemon.py`
- Extract logs: `python3 src/backend/extract_logs.py`
- Full rebuild: `python3 src/backend/extract_logs.py --full`

## Key Files
- Entry: `src/backend/server-daemon.py`
- Frontend: `src/frontend/index.html`, `src/frontend/app.js`
- Extraction: `src/backend/extract_logs.py`
- Styles: `src/frontend/styles.css`

## Architecture
- Client-server: Python HTTP server serves static frontend
- RESTful endpoints: /refresh, /data/*, /export-pdf, /generate-summary
- Date-organized conversation storage in data/YYYY-MM-DD/
- Service managers in src/shared/ for each platform

## Notes
- No npm/node dependencies - pure Python + vanilla JS
- Claude API integration for conversation summaries (requires API key)
- Data directory created after first extraction
- Logs directory used by service managers
