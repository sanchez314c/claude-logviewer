#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=== Running Claude Code Log Viewer from source (Linux) ==="

# Check Python3
if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python3 is not installed!"
    exit 1
fi
echo "Python3: $(python3 --version)"

# Extract logs first
echo "Extracting conversation logs..."
python3 src/backend/extract_logs.py

# Start the server
echo "Starting server on http://localhost:8001"
python3 src/backend/server-daemon.py
