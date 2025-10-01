# Claude Code Log Viewer - Platform Guide

## 🎯 Choose Your Platform

Claude Code Log Viewer supports three major platforms. Select your platform below for specific instructions.

| Platform | Installer | Service Type | Requirements | Tested On |
|----------|-----------|--------------|-------------|------------|
| **[macOS](#macos)** | `install.sh` | LaunchAgent | macOS 10.14+, Python 3 | macOS 14+ |
| **[Linux](#linux)** | `install-linux.sh` | systemd user service | systemd, Python 3 | Ubuntu 22.04, Fedora 39 |
| **[Windows](#windows)** | `install-windows.ps1` | Windows Service (NSSM) | Windows 10+, PowerShell 5+, Python 3, NSSM | Windows 10/11 |

---

## macOS

### System Requirements
- **macOS**: 10.14 (Mojave) or later
- **Python**: 3.6 or later (usually pre-installed)
- **Permissions**: Standard user account (no admin required)

### Installation
```bash
./install.sh
```

### What Gets Installed
- **Location**: `~/.claude/cc-logviewer/`
- **Service**: LaunchAgent (`com.claudecode.logviewer`)
- **Auto-start**: ✅ Enabled (runs on login)
- **Port**: 8001 (localhost only)

### Service Management
```bash
# Check status
bash src/shared/service_manager.sh status

# Start/Stop/Restart
bash src/shared/service_manager.sh start
bash src/shared/service_manager.sh stop
bash src/shared/service_manager.sh restart

# View logs
bash src/shared/service_manager.sh logs
```

### Uninstall
```bash
./scripts/uninstall.sh
```

---

## Linux

### System Requirements
- **Distribution**: Any systemd-based Linux distribution
- **systemd**: Required for user services
- **Python**: 3.6 or later
- **Permissions**: Standard user account (no root required)

### Installation
```bash
./install-linux.sh
```

### What Gets Installed
- **Location**: `~/.claude/cc-logviewer/`
- **Service**: systemd user service (`cc-logviewer.service`)
- **Auto-start**: ✅ Enabled (runs on login)
- **Port**: 8001 (localhost only)

### Service Management
```bash
# Check status
bash src/shared/linux_service_manager.sh status

# Start/Stop/Restart
bash src/shared/linux_service_manager.sh start
bash src/shared/linux_service_manager.sh stop
bash src/shared/linux_service_manager.sh restart

# View logs
bash src/shared/linux_service_manager.sh logs

# Native systemd commands
systemctl --user status cc-logviewer
journalctl --user -u cc-logviewer -f
```

### Uninstall
```bash
./uninstall-linux.sh
```

---

## Windows

### System Requirements
- **Windows**: 10 or 11 (Windows 8/Server 2012+ may work but untested)
- **PowerShell**: 5.0 or later (built-in to Windows 10+)
- **Python**: 3.7 or later
- **NSSM**: Non-Sucking Service Manager (required for Windows Service)
- **Permissions**: Standard user account for installation, admin for NSSM if needed

### Prerequisites

#### 1. Install Python 3
1. Download from [python.org](https://python.org)
2. Run installer
3. ✅ **Important**: Check "Add Python to PATH"
4. Verify installation: `python --version`

#### 2. Install NSSM
Choose ONE option:

**Option A: Download from website**
1. Visit [nssm.cc](https://nssm.cc/download)
2. Download and extract
3. Add to PATH or place in standard location

**Option B: Use Chocolatey** (if installed)
```powershell
choco install nssm
```

**Option C: Use Scoop** (if installed)
```powershell
scoop install nssm
```

### Installation
```powershell
.\install-windows.ps1
```

### What Gets Installed
- **Location**: `%USERPROFILE%\.claude\cc-logviewer\`
- **Service**: Windows Service (`ClaudeLogViewer`)
- **Auto-start**: ✅ Enabled (starts with Windows)
- **Port**: 8001 (localhost only)

### Service Management
```powershell
# Check status
.\src\shared\windows_service_manager.ps1 status

# Start/Stop/Restart
.\src\shared\windows_service_manager.ps1 start
.\src\shared\windows_service_manager.ps1 stop
.\src\shared\windows_service_manager.ps1 restart

# View logs
.\src\shared\windows_service_manager.ps1 logs

# Native PowerShell commands
Get-Service ClaudeLogViewer
Start-Service ClaudeLogViewer
Stop-Service ClaudeLogViewer
```

### Uninstall
```powershell
.\uninstall-windows.ps1
```

---

## 🔧 Troubleshooting by Platform

### macOS Issues

**Service not starting:**
```bash
# Check LaunchAgent status
launchctl list | grep claudecode

# View logs
tail -50 ~/.claude/cc-logviewer/logs/stderr.log

# Restart service
launchctl stop com.claudecode.logviewer
launchctl start com.claudecode.logviewer
```

**Port already in use:**
```bash
lsof -i :8001
kill -9 [PID]
```

### Linux Issues

**systemd not available:**
```bash
# Check if systemd is running
systemctl --version

# For non-systemd systems, manual startup required:
python3 ~/.claude/cc-logviewer/src/backend/server-daemon.py
```

**Service fails to start:**
```bash
# Check service status
systemctl --user status cc-logviewer

# View logs
journalctl --user -u cc-logviewer -n 50

# Check file permissions
ls -la ~/.claude/cc-logviewer/src/backend/server-daemon.py
```

### Windows Issues

**PowerShell execution policy:**
```powershell
# Check current policy
Get-ExecutionPolicy

# Set to RemoteSigned for current user
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
```

**NSSM not found:**
```powershell
# Check if NSSM is in PATH
Get-Command nssm.exe

# If not found, install NSSM or add to PATH
```

**Service installation fails:**
1. Run PowerShell as Administrator
2. Check Event Viewer for service errors
3. Verify Python and NSSM are accessible

**Python not found:**
```powershell
# Check Python installation
python --version
python3 --version

# Check PATH
echo $env:PATH

# Reinstall Python if necessary, ensuring "Add to PATH" is checked
```

---

## 📁 Data Locations

All platforms store conversation data in the same location within the `.claude` directory:

| Platform | Claude Data | Installation |
|----------|--------------|--------------|
| macOS | `~/.claude/projects/` | `~/.claude/cc-logviewer/` |
| Linux | `~/.claude/projects/` | `~/.claude/cc-logviewer/` |
| Windows | `%USERPROFILE%\.claude\projects\` | `%USERPROFILE%\.claude\cc-logviewer\` |

---

## 🚀 Quick Comparison

| Feature | macOS | Linux | Windows |
|---------|-------|-------|---------|
| **Installation Type** | Shell script | Shell script | PowerShell script |
| **Service Manager** | launchctl | systemctl | sc.exe / NSSM |
| **Config Format** | plist XML | ini file | Registry / NSSM |
| **Log Location** | stderr.log | journalctl | stderr.log |
| **Auto-start** | RunAtLoad | Enabled | Automatic |
| **Admin Required** | ❌ No | ❌ No | ⚠️ For NSSM only |
| **Dependencies** | Python 3 | Python 3, systemd | Python 3, PowerShell, NSSM |
| **Debug Difficulty** | Easy | Easy | Medium |

---

## 🤝 Contributing

Platform-specific contributions are welcome! See [CONTRIBUTING.md](../CONTRIBUTING.md) for details.

When submitting platform-specific changes:
1. Clearly indicate which platform(s) are affected
2. Test on the target platform
3. Update this guide if adding new platform features
4. Consider backward compatibility

---

**Last Updated**: October 11, 2025
**Supported Platforms**: macOS, Linux, Windows
**Next Release**: Container/Docker support planned