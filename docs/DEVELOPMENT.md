# Development Guide

## Project Structure

```
claude-logviewer/
  src/
    backend/
      server-daemon.py    # HTTP server
      extract_logs.py     # Log extraction
    frontend/
      index.html          # SPA shell
      app.js              # Frontend logic
      styles.css          # Styling
    shared/               # Platform service managers
  config/                 # Service config templates
  resources/              # Icons, screenshots, front-end assets
  docs/                   # Documentation
  tests/                  # Test files
  data/                   # Generated conversation data (gitignored)
  logs/                   # Runtime logs (gitignored)
```

## Getting Started

1. Clone the repository
2. Make sure Python 3.8+ is installed
3. Install the `requests` package: `pip install requests`
4. Run: `./run-source-linux.sh` (or mac/windows equivalent)
5. Open `http://localhost:8001` in your browser

## Code Style

- **Python**: snake_case for files and functions, PEP 8
- **JavaScript**: camelCase for variables and functions, ES6+
- **HTML/CSS**: Kebab-case for classes, 4-space indentation

## Adding Features

### Backend
- Add new endpoints in `LogViewerHandler` class in `server-daemon.py`
- Add GET handlers in `do_GET()`, POST handlers in `do_POST()`

### Frontend
- All frontend code is in `src/frontend/`
- No build tools needed, just edit and refresh the browser
- The server serves files directly from the `src/frontend/` directory

## Testing

Run tests from the project root:
```bash
python3 -m pytest tests/
```

---

*Last Updated: 2026-03-13*
