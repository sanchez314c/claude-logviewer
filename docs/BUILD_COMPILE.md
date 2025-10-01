# Build and Run

## Prerequisites

- Python 3.8 or higher
- `requests` Python package (for AI summary feature)

## Running from Source

### Linux
```bash
./run-source-linux.sh
```

### macOS
```bash
./run-source-mac.sh
```

### Windows
```batch
run-source-windows.bat
```

## Manual Run

```bash
# Extract conversation logs first
python3 src/backend/extract_logs.py

# Start the server
python3 src/backend/server-daemon.py
```

The server starts on `http://localhost:8001`.

## Installing as a Service

See [INSTALLATION.md](INSTALLATION.md) and [PLATFORM-GUIDE.md](PLATFORM-GUIDE.md) for service installation on each platform.

## No Build Step Required

This project uses Python standard library and vanilla JavaScript. There is no compilation or build step. Just run the Python server directly.

---

*Last Updated: 2026-03-13*
