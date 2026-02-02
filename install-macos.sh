#!/bin/bash

# Claude Code Log Viewer Installer
# This script installs Claude Code Log Viewer as a macOS system service

set -euo pipefail  # Exit on any error, unset variable, or pipe failure

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Installation paths
INSTALL_DIR="$HOME/.claude/cc-logviewer"
LAUNCH_AGENT_DIR="$HOME/Library/LaunchAgents"
LAUNCH_AGENT_FILE="com.claudecode.logviewer.plist"

# Functions
print_header() {
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================================${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "ℹ️  $1"
}

# Welcome message
print_header "Claude Code Log Viewer Installer"

echo ""
print_info "Claude Code Log Viewer is a modern web-based application for viewing"
print_info "your Claude Code conversation history with a clean, dark-themed interface."
echo ""
print_info "Features:"
echo "  • Clean, modern dark theme interface"
echo "  • Browse conversations by date"
echo "  • Search through your conversation history"
echo "  • Export conversations to Markdown"
echo "  • Compact view for clean dialogue reading"
echo "  • Runs as a system service (auto-starts on login)"
echo ""
print_info "The installer will:"
echo "  1. Install to: $INSTALL_DIR"
echo "  2. Set up system service (LaunchAgent)"
echo "  3. Start the service automatically"
echo "  4. Open the viewer in your browser"
echo ""

# Ask for confirmation
read -p "Do you want to continue with the installation? [y/N] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_info "Installation cancelled."
    exit 0
fi

# Check if we're in the right directory
if [ ! -f "src/backend/server-daemon.py" ]; then
    print_error "Please run this script from the cc-logviewer directory"
    print_info "The script should be in the same directory as the src/ folder"
    exit 1
fi

# Check Python installation
if ! command -v python3 &> /dev/null; then
    print_error "Python 3 is required but not installed"
    print_info "Please install Python 3 from python.org or using Homebrew"
    exit 1
fi

# Create installation directory
print_header "Creating Installation Directory"

if [ -d "$INSTALL_DIR" ]; then
    print_warning "Installation directory already exists"
    read -p "Do you want to overwrite it? [y/N] " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "Backing up existing installation..."
        BACKUP_DIR="${INSTALL_DIR}.backup.$(date +%Y%m%d_%H%M%S)"
        mv "$INSTALL_DIR" "$BACKUP_DIR"
        print_success "Existing installation backed up to: $BACKUP_DIR"
    else
        print_error "Installation cancelled"
        exit 1
    fi
fi

print_info "Creating installation directory: $INSTALL_DIR"
mkdir -p "$INSTALL_DIR"

# Copy files
print_header "Installing Files"

print_info "Copying application files..."
cp -R . "$INSTALL_DIR/"
print_success "Files copied to installation directory"

# Update plist with absolute paths
print_info "Configuring LaunchAgent..."
sed -i '' "s|__INSTALL_DIR__|$INSTALL_DIR|g" "$INSTALL_DIR/config/$LAUNCH_AGENT_FILE"

# Create logs directory
mkdir -p "$INSTALL_DIR/logs"

# Set permissions
print_info "Setting file permissions..."
chmod +x "$INSTALL_DIR/src/"*.py
chmod +x "$INSTALL_DIR/src/"*.sh
chmod +x "$INSTALL_DIR/install.sh"

# Install LaunchAgent
print_header "Installing System Service"

# Check if LaunchAgent is already installed
if [ -f "$LAUNCH_AGENT_DIR/$LAUNCH_AGENT_FILE" ]; then
    print_warning "LaunchAgent already exists"
    print_info "Unloading existing service..."
    launchctl unload "$LAUNCH_AGENT_DIR/$LAUNCH_AGENT_FILE" 2>/dev/null || true
    rm "$LAUNCH_AGENT_DIR/$LAUNCH_AGENT_FILE"
fi

# Copy LaunchAgent file
print_info "Installing LaunchAgent..."
cp "$INSTALL_DIR/config/$LAUNCH_AGENT_FILE" "$LAUNCH_AGENT_DIR/"

# Load and start the service
print_info "Loading LaunchAgent..."
launchctl load "$LAUNCH_AGENT_DIR/$LAUNCH_AGENT_FILE"

print_info "Starting service..."
launchctl start "$LAUNCH_AGENT_FILE"

# Wait for service to start
print_info "Waiting for service to start..."
sleep 3

# Check if service is running
if launchctl list | grep -q "$LAUNCH_AGENT_FILE"; then
    print_success "Service is running!"
else
    print_error "Failed to start service"
    print_info "Checking logs..."
    if [ -f "$INSTALL_DIR/logs/stderr.log" ]; then
        echo "--- Service Logs ---"
        tail -20 "$INSTALL_DIR/logs/stderr.log"
    fi
    exit 1
fi

# Extract initial data
print_header "Extracting Conversation Data"

print_info "Extracting your Claude Code conversation history..."
cd "$INSTALL_DIR"
python3 src/backend/extract_logs.py

if [ -f "data/index.json" ]; then
    print_success "Conversation data extracted successfully!"
else
    print_warning "No conversation data found"
    print_info "The viewer will check for data on first access"
fi

# Open browser
print_header "Launching Viewer"

print_info "Opening Claude Code Log Viewer in your browser..."
sleep 2
open "http://localhost:8001"

# Installation complete
print_header "Installation Complete!"

echo ""
print_success "Claude Code Log Viewer has been successfully installed!"
echo ""
print_info "Access the viewer at: http://localhost:8001"
print_info "The service will auto-start when you log in to your Mac"
echo ""
print_info "Service Management Commands:"
echo "  Check status:   bash $INSTALL_DIR/src/shared/service_manager.sh status"
echo "  View logs:     bash $INSTALL_DIR/src/shared/service_manager.sh logs"
echo "  Stop service:  bash $INSTALL_DIR/src/shared/service_manager.sh stop"
echo "  Start service: bash $INSTALL_DIR/src/shared/service_manager.sh start"
echo ""
print_info "Installation directory: $INSTALL_DIR"
print_info "Service logs: $INSTALL_DIR/logs/stderr.log"
echo ""
print_info "For troubleshooting, check the FAQ in README.md"
echo ""
print_success "Enjoy browsing your Claude Code conversations!"