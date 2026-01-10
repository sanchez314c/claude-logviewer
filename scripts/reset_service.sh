#!/bin/bash
set -euo pipefail

# ClaudeCode Logviewer Service Reset Script
# This script kills any running processes and restarts the service

echo "Resetting ClaudeCode Logviewer Service..."

# Kill any running processes
echo "Killing any running cc-logviewer processes..."
pkill -f "server-daemon.py" 2>/dev/null || true
pkill -f "cc-logviewer" 2>/dev/null || true

# Wait for processes to fully terminate
echo "Waiting 3 seconds for processes to terminate..."
sleep 3

# Verify ports are clear
echo "Checking if port 8001 is clear..."
if lsof -i :8001 >/dev/null 2>&1; then
    echo "Port 8001 still in use, forcing termination..."
    lsof -ti :8001 | xargs kill -9 2>/dev/null || true
    sleep 1
fi

# Bootstrap the service using modern launchctl
echo "Starting ClaudeCode Logviewer service..."
launchctl bootout "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.claudecode.logviewer.plist" 2>/dev/null || true
sleep 1
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.claudecode.logviewer.plist"

if [ $? -eq 0 ]; then
    echo "ClaudeCode Logviewer service started successfully!"
    echo "Access it at: http://localhost:8001"
else
    echo "Failed to start ClaudeCode Logviewer service"
    echo "You may need to run this with sudo or check the service file"
fi

echo "Service reset complete!"
