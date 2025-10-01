# Architecture

## System Overview

Claude Code Log Viewer follows a client-server architecture with a Python HTTP backend serving a vanilla JavaScript frontend.

```
Browser (localhost:8001)
    |
    v
Python HTTP Server (server-daemon.py)
    |
    +-- Static file serving (src/frontend/)
    +-- REST API endpoints
    +-- Log extraction (extract_logs.py)
    +-- Claude API proxy (summaries)
    |
    v
File System (data/YYYY-MM-DD/)
```

## Components

### Backend (`src/backend/`)
- **server-daemon.py** - HTTP server with REST endpoints, runs as a system daemon
- **extract_logs.py** - Reads Claude Code JSONL logs, converts to structured JSON

### Frontend (`src/frontend/`)
- **index.html** - Single-page application shell
- **app.js** - Application logic, API calls, DOM manipulation
- **styles.css** - Dark theme styling

### Service Layer (`src/shared/`)
- Platform-specific service managers for macOS (LaunchAgent), Linux (systemd), and Windows (Windows Service)

### REST Endpoints
| Method | Path | Description |
|--------|------|-------------|
| GET | `/refresh` | Trigger log extraction |
| GET | `/data/*` | Serve conversation JSON files |
| POST | `/export-pdf` | Generate PDF export HTML |
| POST | `/generate-summary` | Claude API summary generation |
| POST | `/refresh-data` | Trigger log extraction (POST) |

## Data Flow

1. User opens browser to `http://localhost:8001`
2. Server serves `index.html` and static assets from `src/frontend/`
3. Frontend JS fetches `data/index.json` for conversation listing
4. User selects a conversation, frontend fetches `data/YYYY-MM-DD/conversation.json`
5. Refresh button triggers `/refresh` which runs `extract_logs.py`
6. Summary button sends conversation text to `/generate-summary` which proxies to Claude API

## Data Storage

Conversations are stored in date-organized directories:
```
data/
  index.json          # Master conversation index
  2025-10-04/
    conversation1.json
    conversation2.json
  2025-10-05/
    ...
```

For more technical details, see [TECHNICAL.md](TECHNICAL.md).

---

*Last Updated: 2026-03-13*
