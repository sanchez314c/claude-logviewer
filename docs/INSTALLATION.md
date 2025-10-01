# Installation

## Quick Install

### Linux
```bash
./install-linux.sh
```
This installs the log viewer as a systemd service that starts automatically on login.

### macOS
```bash
./install-macos.sh
```
This installs the log viewer as a LaunchAgent that starts automatically on login.

### Windows
```powershell
.\install-windows.ps1
```
This installs the log viewer as a Windows Service.

## Manual Setup

If you prefer not to install as a service, just run from source:
```bash
python3 src/backend/extract_logs.py
python3 src/backend/server-daemon.py
```

## Uninstalling

Each platform has an uninstall script:
- Linux: `./uninstall-linux.sh`
- macOS: `./uninstall-macos.sh`
- Windows: `.\uninstall-windows.ps1`

## Requirements

- Python 3.8+
- `requests` package (optional, for AI summaries)
- A web browser

For detailed platform-specific instructions, see [PLATFORM-GUIDE.md](PLATFORM-GUIDE.md).

---

*Last Updated: 2026-03-13*
