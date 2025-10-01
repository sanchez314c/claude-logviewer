# Troubleshooting

## Common Issues

### Server won't start - "Port 8001 is already in use"

Another instance is likely running. Find and stop it:

```bash
# Linux/macOS
lsof -i :8001
kill <PID>

# Or restart the service
sudo systemctl restart claude-logviewer  # Linux
launchctl stop com.claudecode.logviewer   # macOS
```

### No conversations showing up

1. Make sure you've run log extraction first:
   ```bash
   python3 src/backend/extract_logs.py
   ```
2. Check that `data/index.json` exists and has content
3. Check the browser console for JavaScript errors

### Extraction script fails

- Verify Claude Code is installed and has conversation history
- Check that `~/.claude/` directory exists with JSONL log files
- Run with verbose output: check `extraction.log` in the logs directory

### AI Summary not working

- Make sure you've set your Anthropic API key in Settings
- Verify the `requests` Python package is installed: `pip install requests`
- Check that your API key is valid and has available credits

### Service won't start (Linux systemd)

```bash
# Check service status
sudo systemctl status claude-logviewer

# View logs
journalctl -u claude-logviewer -f

# Restart
sudo systemctl restart claude-logviewer
```

### Service won't start (macOS LaunchAgent)

```bash
# Check if loaded
launchctl list | grep logviewer

# View logs
cat ~/Library/Logs/claude-logviewer/stdout.log
cat ~/Library/Logs/claude-logviewer/stderr.log

# Reload
launchctl unload ~/Library/LaunchAgents/com.claudecode.logviewer.plist
launchctl load ~/Library/LaunchAgents/com.claudecode.logviewer.plist
```

### Browser shows blank page

- Make sure `src/frontend/index.html` exists
- Check that the server is actually running (try `curl http://localhost:8001`)
- Clear browser cache and reload

---

*Last Updated: 2026-03-13*
