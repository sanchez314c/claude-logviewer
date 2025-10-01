# Technology Stack

## Core Technologies

### Backend
- **Language**: Python 3.8+
- **Server**: `http.server` (Python standard library)
- **Service Management**: macOS LaunchAgents, Linux systemd, Windows Service
- **Data Processing**: JSON parsing and file system operations
- **Logging**: Python `logging` module with stdout/stderr handling

### Frontend
- **Language**: Vanilla JavaScript (ES6+)
- **Markup**: HTML5
- **Styling**: CSS3 with modern dark theme
- **Data Format**: JSON for conversation data and API responses
- **No Frameworks**: Lightweight, no external dependencies

### System Integration
- **Platform**: Cross-platform (macOS, Linux, Windows)
- **Service**: LaunchAgent / systemd / Windows Service with auto-start and keep-alive
- **Process Management**: PID file management and signal handling
- **File System**: Date-organized conversation storage (YYYY-MM-DD)

## Architecture

### Pattern
- **Client-Server Architecture**: Web-based viewer with Python backend
- **RESTful API**: Endpoints for refresh, data access, PDF export, AI summaries
- **Static File Serving**: Direct file serving for HTML/CSS/JS
- **Service Daemon**: Background process with graceful shutdown

### Deployment
- **System Service**: Installed as platform-native service
- **Auto-start**: Runs on user login
- **Port**: Fixed at 8001 (localhost only)

## Key Dependencies

### Python Standard Library
- `http.server` - Web server functionality
- `socketserver` - TCP server with address reuse
- `subprocess` - External script execution
- `json` - Data serialization
- `pathlib` - Modern file path handling
- `logging` - Structured logging
- `signal` - Graceful shutdown handling
- `datetime` - Timestamp processing

### External (Optional)
- `requests` - Claude API calls for AI summaries

### System Integration
- **LaunchAgent**: macOS service management
- **systemd**: Linux service management
- **Windows Service**: Windows service management
- **Shell Scripts**: Service management utilities

## Development Tools

### Code Quality
- **Naming Conventions**:
  - Python: `snake_case` for files and functions
  - JavaScript: `camelCase` for variables and functions
  - Files: `kebab-case` for documentation
- **Documentation**: Full docs suite in `docs/`
- **Error Handling**: Error handling with user feedback

### Testing Strategy
- **Manual Testing**: Browser-based interface testing
- **Service Testing**: Service lifecycle verification
- **Integration Testing**: End-to-end conversation viewing

## Project Classification

### Type
- **Application**: Web-based log viewer tool
- **Scale**: Personal/Single-user system
- **Platform**: Desktop with web interface
- **Purpose**: Claude Code conversation log management and viewing

### Performance Characteristics
- **Memory**: Lightweight (minimal Python process)
- **CPU**: Low usage (event-driven web server)
- **Storage**: Efficient JSON storage with date organization
- **Network**: Localhost only (no external exposure)

## Security Considerations

### Network Security
- **Localhost Only**: Binds to 127.0.0.1, not exposed externally
- **No Authentication**: Relies on local system security
- **Port Fixed**: Uses non-privileged port (8001)

### Data Security
- **Local Storage**: All data remains on local system
- **No External Calls**: No network requests to external services (except optional AI summaries)
- **File Access**: Limited to Claude Code conversation directory

---

**Technology Philosophy**: Simple, reliable, and minimal dependencies. Uses standard library components wherever possible for maximum stability and maintainability.

*Last Updated: 2026-03-13*
