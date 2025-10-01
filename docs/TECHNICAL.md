# Claude Code Log Viewer - Technical Documentation

## System Architecture

### Overview
Claude Code Log Viewer is a cross-platform web-based application that displays conversation logs from Claude Code CLI. The system consists of:

1. **Data Extraction Layer** - Python scripts that process Claude's JSONL files
2. **Backend Server** - HTTP server serving the web interface and API endpoints
3. **Frontend Application** - Single-page application for browsing conversations
4. **System Service** - Platform-specific service for auto-start functionality
   - **macOS**: LaunchAgent
   - **Linux**: systemd user service
   - **Windows**: Windows Service (via NSSM)

### Data Flow

```
~/.claude/projects/**/*.jsonl
    ↓
extract_logs.py (processes JSONL files)
    ↓
data/index.json + data/YYYY-MM-DD/*.json
    ↓
server_daemon.py (serves on port 8001)
    ↓
Browser (app.js renders conversations)
```

### Components

#### Data Extraction Scripts

**extract_logs.py**
- Single script for all extraction needs
- Handles both incremental and full extraction
- Processes JSONL files from `~/.claude/projects/`
- Supports both plain and gzipped JSONL files
- Creates date-organized conversation files
- Maintains extraction state for incremental updates
- Use --full flag for complete rebuilds
- Processes complex JSON structures and repairs data
- Located in: `src/backend/extract_logs.py`

#### Backend Servers

**server_daemon.py**
- Production HTTP server running as daemon
- Serves static files and API endpoints
- Handles /refresh endpoint for data updates
- Configured for port 8001
- Located in: `src/server_daemon.py`

#### Frontend Application

**app.js**
- Single-page application logic
- Fetches conversation data via AJAX
- Renders conversation list and detail views
- Handles search, filtering, and export
- Located in: `src/app.js`

**index.html**
- Main HTML interface
- Modern dark theme with solid black background
- Compact/full view toggle
- Located in: `src/index.html`

**styles.css**
- CSS styling with dark theme
- Responsive design
- Compact view styles
- Located in: `src/styles.css`

### Platform-Specific Architecture

#### Service Management Comparison

| Aspect | macOS | Linux | Windows |
|--------|-------|-------|---------|
| **Service Type** | LaunchAgent | systemd user service | Windows Service |
| **Manager** | launchctl | systemctl | sc.exe / NSSM |
| **Config Format** | plist XML | ini file | Registry / NSSM |
| **Log Location** | stderr.log | journalctl | stderr.log |
| **Auto-start** | RunAtLoad key | WantedBy=default.target | Start=SERVICE_AUTO_START |
| **Restart Policy** | KeepAlive dict | Restart=always | Recovery actions |
| **User Scope** | Per-user | Per-user | Per-user (via NSSM) |

#### Path Handling

**Unix-like (macOS/Linux):**
- Home directory: `~/` or `$HOME`
- Path separator: `/`
- Python executable: `/usr/bin/python3`
- Configuration: `~/.claude/cc-logviewer/`

**Windows:**
- Home directory: `%USERPROFILE%`
- Path separator: `\`
- Python executable: `python.exe` (in PATH)
- Configuration: `%USERPROFILE%\.claude\cc-logviewer\`

#### Service Lifecycle

**macOS LaunchAgent:**
```xml
<key>RunAtLoad</key><true/>
<key>KeepAlive</key>
<dict>
    <key>SuccessfulExit</key><false/>
</dict>
```

**Linux systemd:**
```ini
[Service]
Restart=always
RestartSec=5
[Install]
WantedBy=default.target
```

**Windows (NSSM):**
```
start SERVICE_AUTO_START
recover Restart 60000
```

### Data Structures

#### Conversation File Format
```json
[
  {
    "id": "msg_uuid",
    "timestamp": "2025-01-01T12:00:00Z",
    "role": "user|assistant",
    "content": "Message text",
    "tool_calls": [
      {
        "id": "tool_uuid",
        "name": "tool_name",
        "input": {...}
      }
    ]
  }
]
```

#### Index File Format
```json
{
  "conversations": [
    {
      "file": "2025-01-01/conversation.json",
      "date": "2025-01-01",
      "size": 1234,
      "message_count": 10,
      "preview": "First 100 characters...",
      "modified": "2025-01-01T12:00:00Z"
    }
  ],
  "updated": "2025-01-01T12:00:00Z"
}
```

### Configuration

Key technical settings:

- **Port**: 8001 (fixed)
- **Host**: localhost (security)
- **Working Directory**: Project root

### API Endpoints

#### GET / (static files)
Serves the frontend application files from project root.

#### GET /refresh
Triggers incremental data extraction.
**Response:**
```json
{
  "success": true|false,
  "error": "Error message (if unsuccessful)"
}
```

#### POST /generate-summary
Generates AI-powered conversation summaries using Claude Sonnet 4.5.
**Request:**
```json
{
  "title": "Conversation Title",
  "conversation": "Full conversation text...",
  "file_path": "conversation.json",
  "api_key": "sk-ant-api03-..."
}
```
**Response:**
```json
{
  "summary": "# Conversation Summary\n\n## Main Topics\n...",
  "title": "Conversation Title",
  "file_path": "conversation.json"
}
```

#### POST /export-pdf
Generates HTML optimized for PDF printing.
**Request:**
```json
{
  "title": "Conversation Title",
  "messages": [...],
  "file_path": "conversation.json"
}
```
**Response:** HTML content with print-optimized styling

#### GET /data/{path}
Serves extracted conversation data files.
- **Path format**: `YYYY-MM-DD/conversation.json`
- **Response**: Raw JSON conversation data
- **Headers**: `Content-Type: application/json`, `Access-Control-Allow-Origin: *`

### State Management

#### Extraction State
- File: `data/extraction_state.json`
- Tracks processed files and modification times
- Enables incremental updates without full reprocessing

#### Service State
- PID file: `logs/server.pid`
- Logs: `logs/stderr.log`, `logs/stdout.log`
- LaunchAgent manages process lifecycle

### Error Handling

#### Extraction Errors
- Skips malformed JSON lines
- Logs errors to extraction log
- Continues processing remaining files
- Handles large files (>100MB) by skipping

#### Server Errors
- Graceful handling of missing data files
- Returns appropriate HTTP error codes
- Logs errors to stderr log

#### Frontend Errors
- Graceful degradation for missing data
- User-friendly error messages
- Fallback to sample data if no conversations found

### Security Considerations

- Serves only on localhost (no external access)
- No authentication required (local only)
- No user input stored or processed
- Read-only access to Claude data
- API keys stored in browser (session/local storage) - never on server
- Direct API calls to Anthropic - no intermediary storage

### AI Integration Architecture

#### Claude Sonnet 4.5 API Integration
- **Model**: claude-sonnet-4-5-20250929
- **Endpoint**: https://api.anthropic.com/v1/messages
- **Authentication**: x-api-key header
- **Timeout**: 300 seconds (configurable)
- **Temperature**: 0.3 (for consistent summaries)
- **Max Tokens**: 1000 (configurable)

#### Summary Generation Pipeline
```python
# 1. Format conversation for API
conversation_text = messages.map(msg => {
    role = msg.role || 'unknown'
    content = msg.content || ''
    return f"{role.toUpperCase()}: {content}"
}).join('\n\n')

# 2. Create structured prompt
prompt = f"""You are analyzing a Claude Code conversation log...
**Conversation Content**:
{conversation_text}
Please provide a clear, well-structured summary..."""

# 3. Call Claude API
response = requests.post(
    'https://api.anthropic.com/v1/messages',
    headers={
        'x-api-key': api_key,
        'content-type': 'application/json',
        'anthropic-version': '2023-06-01'
    },
    json={
        'model': 'claude-sonnet-4-5-20250929',
        'max_tokens': 1000,
        'temperature': 0.3,
        'messages': [{'role': 'user', 'content': prompt}]
    },
    timeout=300
)
```

#### API Key Management
- **Storage**: Browser localStorage or sessionStorage
- **Scope**: Per-origin (localhost:8001 only)
- **Transmission**: HTTPS encrypted to Anthropic servers
- **Validation**: Client-side format validation
- **Fallback**: Graceful error handling if key invalid

#### Error Handling
- **Network Timeout**: 300-second timeout with user notification
- **Invalid API Key**: Clear error message with setup instructions
- **Rate Limiting**: Pass through Anthropic's rate limit responses
- **Model Unavailable**: Fallback error message
- **Malformed Response**: Graceful degradation with error display

### Performance Optimizations

- Incremental extraction processes only new/modified files
- Lazy loading of conversation data
- Efficient JSON parsing
- Gzipped file support for storage efficiency

### Maintenance

#### Log Rotation
- macOS automatically rotates LaunchAgent logs
- Extraction logs are overwritten on each run
- PID file cleaned up on server shutdown

#### Backup System
- Timestamped backups created before file modifications
- Maximum 5 backups retained per file
- Format: `filename.ext.backup.YYYYMMDD_HHMMSS`

## Code Conventions

### Python
- snake_case naming: `extract_logs.py`, `service_manager.sh`
- pathlib.Path for file operations
- subprocess for shell commands
- logging module for structured logging

### JavaScript
- camelCase naming: `loadConversationData()`, `renderConversationList()`
- ES6+ features (const/let, arrow functions, async/await)
- console logging for debugging
- Event-driven architecture

### HTML/CSS
- Semantic HTML5 elements
- CSS custom properties (variables) for theming
- kebab-case for CSS classes: `.conversation-item`, `.message-content`
- Responsive design with flexbox/grid

## Development Workflow

### Modifying the UI
1. Edit files in `src/` directory
2. Hard refresh browser: `Cmd + Shift + R`
3. Check browser console for errors (F12 → Console)
4. Service restart NOT required for frontend changes

### Modifying the Server
1. Edit `src/server_daemon.py`
2. Restart service: `bash src/shared/service_manager.sh restart`
3. Check logs: `tail -f logs/stderr.log`
4. Verify PID: `cat logs/server.pid`

### Modifying Log Extraction
1. Edit `src/backend/extract_logs.py`
2. Test manually: `python3 src/backend/extract_logs.py`
3. Check output: `ls -la data/` and `cat data/index.json`
4. Check extraction.log for errors

## Data Extraction Details

### Claude Code Storage Format
- Base directory: `~/.claude/projects/`
- File format: JSONL (one JSON object per line)
- File extensions: `.jsonl` and `.jsonl.gz` (compressed)
- Content types: messages, tool calls, reasoning blocks

### Extraction Process
1. Scan `~/.claude/projects/` for JSONL files
2. Check modification times against state file
3. Process only new/modified files
4. Parse each JSON line, extract message data
5. Organize conversations by date
6. Generate index file for quick lookup

### Message Structure
- **Role**: user, assistant, system
- **Content**: Text content and structured data
- **Tool Calls**: Function calls with inputs/outputs
- **Timestamps**: ISO 8601 format
- **Session IDs**: Track conversation groups

## Developer Resources

For troubleshooting and user support, see **[Troubleshooting Guide](TROUBLESHOOTING.md)**.