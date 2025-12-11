#!/bin/bash
set -euo pipefail

# Claude Code Log Viewer Service Manager
# This script helps install, start, stop, and manage the log viewer as a macOS service

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PLIST_NAME="com.claudecode.logviewer"
PLIST_FILE="$SCRIPT_DIR/../config/$PLIST_NAME.plist"
LAUNCHD_DIR="$HOME/Library/LaunchAgents"
INSTALLED_PLIST="$LAUNCHD_DIR/$PLIST_NAME.plist"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${GREEN}✅${NC} $1"
}

print_error() {
    echo -e "${RED}❌${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠️${NC} $1"
}

check_status() {
    if launchctl list | grep -q "$PLIST_NAME"; then
        local PID=""
        PID=$(launchctl list | grep "$PLIST_NAME" | awk '{print $1}')
        if [[ "$PID" != "-" ]]; then
            print_status "Service is running (PID: $PID)"
            echo "Access the viewer at: http://localhost:8001"
            return 0
        else
            print_warning "Service is loaded but not running"
            return 1
        fi
    else
        print_error "Service is not installed"
        return 1
    fi
}

install_service() {
    echo "Installing Claude Code Log Viewer Service..."

    # Create logs directory
    mkdir -p "$SCRIPT_DIR/../logs"

    # Create LaunchAgents directory if it doesn't exist
    mkdir -p "$LAUNCHD_DIR"

    # Copy plist to LaunchAgents
    cp "$PLIST_FILE" "$INSTALLED_PLIST"

    # Load the service
    launchctl load "$INSTALLED_PLIST"

    print_status "Service installed and started!"
    echo "The Claude Code Log Viewer will now start automatically at login."
    echo "Access it at: http://localhost:8001"
}

uninstall_service() {
    echo "Uninstalling Claude Code Log Viewer Service..."
    
    if [[ -f "$INSTALLED_PLIST" ]]; then
        # Unload the service
        launchctl unload "$INSTALLED_PLIST" 2>/dev/null
        
        # Remove the plist file
        rm -f "$INSTALLED_PLIST"
        
        print_status "Service uninstalled"
    else
        print_warning "Service was not installed"
    fi
}

start_service() {
    if launchctl list | grep -q "$PLIST_NAME"; then
        print_warning "Service is already loaded"
    else
        if [[ -f "$INSTALLED_PLIST" ]]; then
            launchctl load "$INSTALLED_PLIST"
            print_status "Service started"
        else
            print_error "Service is not installed. Run: $0 install"
            exit 1
        fi
    fi
}

stop_service() {
    if launchctl list | grep -q "$PLIST_NAME"; then
        launchctl unload "$INSTALLED_PLIST"
        print_status "Service stopped"
    else
        print_warning "Service was not running"
    fi
}

restart_service() {
    echo "Restarting service..."
    stop_service
    sleep 2
    start_service
}

view_logs() {
    echo "=== Recent Service Logs ==="
    if [[ -f "$SCRIPT_DIR/../logs/stderr.log" ]]; then
        tail -n 50 "$SCRIPT_DIR/../logs/stderr.log"
    else
        print_warning "No log file found"
    fi
}

open_viewer() {
    if check_status > /dev/null 2>&1; then
        open "http://localhost:8001"
    else
        print_error "Service is not running. Start it first with: $0 start"
    fi
}

# Main menu
case "$1" in
    install)
        install_service
        ;;
    uninstall)
        uninstall_service
        ;;
    start)
        start_service
        ;;
    stop)
        stop_service
        ;;
    restart)
        restart_service
        ;;
    status)
        check_status
        ;;
    logs)
        view_logs
        ;;
    open)
        open_viewer
        ;;
    *)
        echo "Claude Code Log Viewer Service Manager"
        echo ""
        echo "Usage: $0 {install|uninstall|start|stop|restart|status|logs|open}"
        echo ""
        echo "Commands:"
        echo "  install    - Install and start the service (runs at login)"
        echo "  uninstall  - Stop and remove the service"
        echo "  start      - Start the service"
        echo "  stop       - Stop the service"
        echo "  restart    - Restart the service"
        echo "  status     - Check if service is running"
        echo "  logs       - View recent server logs"
        echo "  open       - Open the viewer in browser"
        echo ""
        echo "Current status:"
        check_status
        ;;
esac