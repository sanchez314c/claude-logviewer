# Claude Code Log Viewer

**Modern web-based viewer for Claude Code conversation logs**

<p align="center">
  <img src="resources/screenshots/Screenshot 2025-10-11 at 2.44.15 AM.png" alt="Claude Code Log Viewer" width="700">
</p>

## Quick Start

### Platform Selection

| Platform | Installer | Service Type | Auto-start |
|----------|-----------|--------------|------------|
| **macOS** | `./install.sh` | LaunchAgent | ✅ |
| **Linux** | `./install-linux.sh` | systemd user service | ✅ |
| **Windows** | `./install-windows.ps1` | Windows Service (NSSM) | ✅ |

### Installation Commands

**macOS:**
```bash
./install.sh
```

**Linux:**
```bash
./install-linux.sh
```

**Windows (PowerShell):**
```powershell
.\install-windows.ps1
```

### Access the Viewer
**URL**: http://localhost:8001

The service runs in the background on all platforms and starts automatically with your system.

### Uninstall Commands

**macOS:**
```bash
./scripts/uninstall.sh
```

**Linux:**
```bash
./uninstall-linux.sh
```

**Windows (PowerShell):**
```powershell
.\uninstall-windows.ps1
```

---

## 📋 Service Management

### macOS Commands

```bash
# Check service status
bash src/shared/service_manager.sh status

# View logs
bash src/shared/service_manager.sh logs

# Start/Stop/Restart
bash src/shared/service_manager.sh start
bash src/shared/service_manager.sh stop
bash src/shared/service_manager.sh restart
```

### Linux Commands

```bash
# Check service status
bash src/shared/linux_service_manager.sh status

# View logs
bash src/shared/linux_service_manager.sh logs

# Start/Stop/Restart
bash src/shared/linux_service_manager.sh start
bash src/shared/linux_service_manager.sh stop
bash src/shared/linux_service_manager.sh restart
```

### Windows Commands (PowerShell)

```powershell
# Check service status
.\src\shared\windows_service_manager.ps1 status

# View logs
.\src\shared\windows_service_manager.ps1 logs

# Start/Stop/Restart
.\src\shared\windows_service_manager.ps1 start
.\src\shared\windows_service_manager.ps1 stop
.\src\shared\windows_service_manager.ps1 restart
```

### Manual Service Control (Advanced)

**macOS (LaunchAgent):**
```bash
launchctl start com.claudecode.logviewer
launchctl stop com.claudecode.logviewer
launchctl list | grep claudecode
```

**Linux (systemd):**
```bash
systemctl --user start cc-logviewer
systemctl --user stop cc-logviewer
systemctl --user status cc-logviewer
journalctl --user -u cc-logviewer -f  # View logs
```

**Windows (PowerShell):**
```powershell
Start-Service ClaudeLogViewer
Stop-Service ClaudeLogViewer
Get-Service ClaudeLogViewer
Get-Content ~/.claude/cc-logviewer/logs/stderr.log  # View logs
```

---

## 🎨 Features

### 🤖 AI-Powered Conversation Summaries (NEW!)

**Generate Summary** button creates comprehensive conversation analyses using Claude Sonnet 4.5:

- ✅ **Smart Analysis**: Automatically identifies main topics, decisions, and action items
- ✅ **Timeline View**: Chronological breakdown of conversation progress
- ✅ **Technical Details**: Highlights code changes, file operations, and problem-solving
- ✅ **Error Detection**: Points out issues encountered and solutions found
- ✅ **Copy to Clipboard**: 📋 One-click copy of entire summary with visual feedback
- ✅ **Professional Formatting**: Well-structured markdown output with headers and lists

**Perfect for**:
- Quick project reviews and status updates
- Documentation generation
- Meeting preparation and follow-ups
- Knowledge transfer and handoffs

**Requirements**: Anthropic API key (configurable in settings)

### Compact View

**Toggle Compact View** button hides technical details for clean dialogue reading:

- ✅ **Full View**: Shows everything (messages + tool calls + reasoning + JSON)
- ✅ **Compact View**: Clean dialogue only (hides tool calls and reasoning blocks)

**Perfect for**:
- Reading conversations without technical clutter
- Sharing dialogue with non-technical users
- Focusing on the actual conversation flow

### Export Options

**Enhanced Export** dropdown with multiple format support:

- ✅ **📝 Markdown**: Professional documentation format with syntax highlighting
- ✅ **📄 PDF**: Print-optimized HTML with browser-native PDF generation
- ✅ **📋 JSON**: Complete conversation data with metadata
- ✅ **📃 Plain Text**: Clean text format for easy sharing

### Additional Features

- **Advanced Search**: Filter conversations by title or content
- **Date Filtering**: View conversations from specific dates
- **Auto-refresh**: Update data from Claude Code logs
- **Responsive Design**: Works perfectly on desktop and mobile devices
- **Modern Dark Theme**: Easy on the eyes with Claude.ai brand colors

---

## 📁 Directory Structure

```
cc-logviewer/                  # Project root
├── install.sh                 # Main installer script
├── uninstall.sh               # Complete uninstall script
├── README.md                  # This file
├── src/                       # Technology-organized source
│   ├── backend/              # Python server components
│   │   ├── server-daemon.py  # Production daemon server (port 8001)
│   │   └── extract_logs.py    # Log extraction script
│   ├── frontend/             # Web interface components
│   │   ├── index.html        # Main viewer page
│   │   ├── app.js            # Frontend JavaScript
│   │   └── styles.css        # Modern dark theme
│   └── shared/               # Shared utilities
│       ├── service_manager.sh # macOS service management
│       ├── linux_service_manager.sh # Linux service management
│       └── windows_service_manager.ps1 # Windows service management
├── scripts/                   # Utility scripts
│   ├── install.sh           # macOS installation script
│   ├── uninstall.sh         # macOS uninstallation script
├── install-linux.sh          # Linux installation script
├── uninstall-linux.sh        # Linux uninstallation script
├── install-windows.ps1       # Windows installation script
├── uninstall-windows.ps1     # Windows uninstallation script
├── docs/                      # Comprehensive documentation
│   ├── README.md             # Documentation index
│   ├── SETUP.md              # Installation and usage guide
│   ├── TECHNICAL.md          # Technical architecture
│   └── EXTRACTION-GUIDE.md   # Data extraction details
├── data/                      # Extracted conversation data (created after install)
│   ├── index.json             # Conversation index
│   └── YYYY-MM-DD/            # Date-organized conversations
├── logs/                      # Service logs (created after install)
│   ├── stderr.log             # Service error/info logs
│   ├── stdout.log             # Service output logs
│   └── server.pid             # Current server PID
├── config/                    # Configuration files
│   ├── com.claudecode.logviewer.plist  # macOS LaunchAgent
│   ├── cc-logviewer.service    # Linux systemd service
│   └── install-windows-service.ps1   # Windows service installer
├── resources/                 # Media and resources
│   ├── icons/                # Application icons
│   ├── front-end/            # Frontend assets
│   └── screenshots/          # Application screenshots
├── tests/                     # Test files
├── archive/                   # Timestamped backups
├── .github/                   # GitHub integration
│   ├── workflows/            # CI/CD pipelines
│   └── ISSUE_TEMPLATE/       # Issue templates
├── LICENSE                    # MIT License
├── CHANGELOG.md               # Version history
├── CONTRIBUTING.md            # Contribution guidelines
├── TECH-STACK.md             # Technology documentation
└── TODO.md                    # Project roadmap

# After installation, files are copied to:
~/.claude/cc-logviewer/        # Installation directory
```

---

## ⚙️ Configuration

### API Key Setup for AI Summaries

To use the conversation summary feature, you'll need an Anthropic API key:

1. **Open Settings**: Click the ⚙️ settings button in the header
2. **Enter API Key**: Add your Anthropic API key (starts with `sk-ant-api03-`)
3. **Choose Storage**:
   - **Session Only** (recommended): Key clears when browser closes
   - **Local Storage**: Key persists across browser sessions
4. **Save Settings**: Click "Save Settings" to apply

**Getting an API Key**:
- Visit https://console.anthropic.com/
- Sign up or log in to your Anthropic account
- Navigate to API Keys section
- Create a new key and copy it
- Add the key to the viewer settings

**Usage Notes**:
- API calls are made directly to Anthropic's secure servers
- Conversation content is processed temporarily and not stored
- Summary generation requires active internet connection
- Standard API rates apply based on your Anthropic plan

---

## 🔧 Configuration Files

### LaunchAgent Service

**Location**: `~/Library/LaunchAgents/com.claudecode.logviewer.plist`

**Configuration**:
- **Port**: 8001
- **Auto-start**: Enabled (runs on login)
- **Keep-Alive**: Enabled (auto-restart on crash)
- **Working Directory**: `~/.claude/cc-logviewer`
- **Server Script**: `~/.claude/cc-logviewer/src/backend/server-daemon.py`

### Logs Location

The application produces exactly 3 files in the logs directory:

- **`stderr.log`**: All application logs (errors, info, startup messages)
- **`stdout.log`**: Standard output from the LaunchAgent service
- **`server.pid`**: Process ID of the running server (for service management)

**Note**: The application uses macOS LaunchAgent for logging, which captures all output and routes it to these files. No other log files are created by the production application.

---

## 🎯 Recent Updates (October 10, 2025)

### ✅ Complete Reorganization
- **Moved**: All source files to `src/` directory
- **Updated**: Branding from OpenCode to Claude Code
- **Consolidated**: Documentation into `TECHNICAL.md` and `SETUP.md`
- **Fixed**: Server configuration paths
- **Cleaned**: Removed internal debug tools

### ✅ Production Naming
- **Renamed**: Removed `-fixed` suffixes from production files
- **Standardized**: Python imports use snake_case
- **Professional**: Clean, maintainable codebase

### ✅ Improved Documentation
- **Technical Guide**: Complete architecture documentation
- **Setup Guide**: Step-by-step installation instructions
- **Extraction Guide**: Detailed Claude Code storage format reference

---

## 🛠️ Troubleshooting

### Service Not Responding

```bash
# Check if service is running
bash src/shared/service_manager.sh status

# View error logs
tail -50 logs/stderr.log

# Restart service
bash src/shared/service_manager.sh restart
```

### Port Already in Use

If port 8001 is already in use:

```bash
# Find process using port 8001
lsof -i :8001

# Kill the process (if needed)
kill -9 [PID]

# Restart service
bash src/shared/service_manager.sh restart
```

### Data Not Showing

```bash
# Refresh data manually (visit in browser)
http://localhost:8001/refresh

# Or run extraction script directly
cd ~/.claude/cc-logviewer
python3 src/backend/extract_logs.py
```

### CSS/JS Changes Not Appearing

Hard refresh in browser:
- **Chrome/Safari**: `Cmd + Shift + R`
- **Firefox**: `Cmd + F5`

Or clear browser cache and reload.

---

## 📊 Service Status

**Current Configuration**:
- **Service Name**: com.claudecode.logviewer
- **Status**: Running
- **URL**: http://localhost:8001
- **Working Directory**: ~/.claude/cc-logviewer
- **Server Type**: Python3 HTTP Server (daemon mode)
- **Auto-start**: Enabled
- **Keep-Alive**: Enabled

**Service Logs**:
```bash
# View real-time logs
tail -f logs/stderr.log

# View last 50 lines
tail -50 logs/stderr.log
```

---

## 🔐 Backup Management

### Automatic Backups

All file modifications create timestamped backups:
- **Format**: `filename.ext.backup.YYYYMMDD_HHMMSS`
- **Location**: Same directory as original file
- **Retention**: Maximum 5 backups per file
- **Pruning**: Oldest backup deleted when 6th backup is created

### Manual Restore

```bash
# List available backups
ls -lt *.backup.*

# Restore from backup
cp styles.css.backup.20251010_025020 styles.css

# Restart service after restore
bash src/shared/service_manager.sh restart
```

---

## 💡 Tips & Tricks

### Quick Access

Add an alias to your `~/.zshrc`:

```bash
alias cc-viewer='open http://localhost:8001'
alias cc-logs='tail -f ~/.claude/cc-logviewer/logs/stderr.log'
alias cc-status='bash ~/.claude/cc-logviewer/src/shared/service_manager.sh status'
```

Then use:
```bash
cc-viewer    # Opens viewer in browser
cc-logs      # View live logs
cc-status    # Check service status
```

### Export Conversations

1. Open a conversation
2. Click "Export to Markdown"
3. File downloads automatically with date stamp

### Keyboard Shortcuts (Browser)

- `Cmd + F`: Search within current conversation
- `Cmd + R`: Refresh page
- `Cmd + Shift + R`: Hard refresh (clears cache)

---

## 🗑️ Uninstallation

### Complete Removal

**macOS:**
```bash
./scripts/uninstall.sh
```

**Linux:**
```bash
./uninstall-linux.sh
```

**Windows (PowerShell):**
```powershell
.\uninstall-windows.ps1
```

### What Gets Removed

All uninstall scripts remove:

- ✅ **System Service**: LaunchAgent (macOS), systemd service (Linux), or Windows Service
- ✅ **Application Files**: All source code and dependencies
- ✅ **Log Files**: Service logs and temporary data
- ✅ **Configuration**: Service configuration files
- ✅ **Shell Aliases**: Optional removal of cc-viewer, cc-logs, cc-status

### What Gets Preserved

- ✅ **Conversation Data**: Your Claude Code conversations in `~/.claude/projects/`
- ✅ **Project Source**: The original project files you downloaded

### Uninstall Options

```bash
# Standard uninstall (with confirmation)
./scripts/uninstall.sh          # macOS
./uninstall-linux.sh           # Linux

# Windows
.\uninstall-windows.ps1        # Standard
.\uninstall-windows.ps1 -Force # Skip confirmation
```

### Manual Cleanup

**macOS:**
```bash
launchctl stop com.claudecode.logviewer
launchctl unload ~/Library/LaunchAgents/com.claudecode.logviewer.plist
rm -rf ~/Library/LaunchAgents/com.claudecode.logviewer.plist
rm -rf ~/.claude/cc-logviewer
```

**Linux:**
```bash
systemctl --user stop cc-logviewer
systemctl --user disable cc-logviewer
rm ~/.config/systemd/user/cc-logviewer.service
systemctl --user daemon-reload
rm -rf ~/.claude/cc-logviewer
```

**Windows (PowerShell as Administrator):**
```powershell
Stop-Service ClaudeLogViewer
Remove-Service ClaudeLogViewer
# Or: sc.exe delete ClaudeLogViewer
Remove-Item -Path $env:USERPROFILE\.claude\cc-logviewer -Recurse -Force
```

---

## 📞 Support

For issues or questions:

1. Check service logs: `tail -50 logs/stderr.log`
2. Verify service status: `bash src/shared/service_manager.sh status`
3. Try restarting: `bash src/shared/service_manager.sh restart`

---

## 📝 Version History

### v3.2 (October 11, 2025)
- ✅ **NEW: AI-Powered Conversation Summaries!**
- ✅ Added Claude Sonnet 4.5 API integration for intelligent conversation analysis
- ✅ One-click copy-to-clipboard functionality with visual feedback
- ✅ Professional summary formatting with timeline and technical details
- ✅ Enhanced export system with multiple format support (Markdown, PDF, JSON, Text)
- ✅ Improved header typography with graduated font weights
- ✅ Settings modal for API key configuration with storage options
- ✅ Extended API timeout for processing long conversations
- ✅ Error detection and problem-solving identification in summaries

### v3.1 (October 11, 2025)
- ✅ **NEW: Cross-platform support!**
- ✅ Added Linux systemd service support
- ✅ Added Windows Service support with NSSM
- ✅ Platform-specific installation scripts
- ✅ Unified service management across platforms
- ✅ Updated documentation for tri-platform support

### v3.0 (October 10, 2025)
- ✅ Complete reorganization to professional standards
- ✅ Updated branding to Claude Code
- ✅ Moved source files to src/ directory
- ✅ Consolidated documentation
- ✅ Removed internal debug tools
- ✅ Fixed all naming conventions
- ✅ Added comprehensive uninstall script
- ✅ Technology-specific source organization (backend/frontend/shared)
- ✅ GitHub integration with CI/CD and templates
- ✅ Quality validation script
- ✅ Professional documentation hierarchy

### v2.0 (October 5, 2025)
- ✅ Fixed compact view functionality
- ✅ Solid black background theme
- ✅ Proper HTML structure for tool calls/reasoning
- ✅ Timestamped backup system

### v1.0 (October 4, 2025)
- Initial release
- LaunchAgent service setup
- Dark theme UI
- Conversation browsing and export

---

**Last Updated**: October 10, 2025
**Maintained By**: Claude Code Community
**Service Port**: 8001
**Service URL**: http://localhost:8001