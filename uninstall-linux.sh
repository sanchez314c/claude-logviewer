#!/bin/bash

# Claude Code Log Viewer - Linux Uninstall Script
# Removes all components of the application from Linux systems

set -euo pipefail  # Exit on any error, unset variable, or pipe failure

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="$HOME/.claude/cc-logviewer"
SERVICE_NAME="cc-logviewer"
SYSTEMD_SERVICE="$HOME/.config/systemd/user/$SERVICE_NAME.service"

# Initialize variables that may be used before assignment
FORCE="${FORCE:-false}"
UNINSTALL_MODE=""
PROJECT_DIR=""
REMOVE_ALIASES=false

print_header() {
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE}  Claude Code Log Viewer - Linux Uninstall Script${NC}"
    echo -e "${BLUE}================================================${NC}"
    echo ""
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Function to detect platform
detect_platform() {
    if [[ "$OSTYPE" != "linux-gnu"* ]]; then
        print_error "This uninstall script is for Linux systems only"
        print_info "Use the appropriate uninstall script for your platform:"
        print_info "  macOS: ./scripts/uninstall.sh"
        print_info "  Windows: ./uninstall.ps1 (when available)"
        exit 1
    fi

    if ! command -v systemctl >/dev/null 2>&1; then
        print_error "systemd not found - cannot manage services"
        exit 1
    fi
}

# Function to check if running from project directory or installed location
check_location() {
    # Check if we're in the project directory (development/uninstall from source)
    if [[ -f "$SCRIPT_DIR/src/backend/server-daemon.py" ]]; then
        UNINSTALL_MODE="source"
        PROJECT_DIR="$SCRIPT_DIR"
        print_info "Running from project directory (source uninstall)"
    # Check if we're in the installed directory
    elif [[ "$SCRIPT_DIR" == "$INSTALL_DIR" ]]; then
        UNINSTALL_MODE="installed"
        PROJECT_DIR="$SCRIPT_DIR"
        print_info "Running from installed directory"
    # Check if installation exists
    elif [[ -d "$INSTALL_DIR" ]]; then
        UNINSTALL_MODE="installed"
        PROJECT_DIR="$INSTALL_DIR"
        print_info "Uninstalling from: $INSTALL_DIR"
    else
        print_error "Claude Code Log Viewer installation not found"
        print_info "Expected location: $INSTALL_DIR"
        print_info "Or run this script from the project directory"
        exit 1
    fi
}

# Function to stop the service
stop_service() {
    print_info "Stopping Claude Code Log Viewer service..."

    # Stop the systemd service if it's active
    if systemctl --user is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
        if systemctl --user stop "$SERVICE_NAME"; then
            print_success "Systemd service stopped"
        else
            print_warning "Failed to stop systemd service (may not be running)"
        fi
    else
        print_warning "Service was not running"
    fi

    # Stop any remaining server processes
    if pgrep -f "server-daemon.py" > /dev/null 2>&1; then
        pkill -f "server-daemon.py" 2>/dev/null || true
        print_success "Stopped any remaining server processes"
    fi

    # Wait a moment for processes to stop
    sleep 2
}

# Function to disable and remove systemd service
disable_systemd_service() {
    print_info "Disabling and removing systemd service..."

    # Disable the service (don't start on login)
    if systemctl --user is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
        if systemctl --user disable "$SERVICE_NAME"; then
            print_success "Service disabled (won't start on login)"
        else
            print_warning "Failed to disable service"
        fi
    else
        print_warning "Service was not enabled"
    fi

    # Remove the service file
    if [[ -f "$SYSTEMD_SERVICE" ]]; then
        rm "$SYSTEMD_SERVICE"
        print_success "Removed systemd service file: $SYSTEMD_SERVICE"

        # Reload systemd to recognize the removal
        systemctl --user daemon-reload
        print_success "Reloaded systemd daemon"
    else
        print_warning "Systemd service file not found"
    fi
}

# Function to remove installation directory
remove_installation_directory() {
    print_info "Removing installation directory..."

    if [[ -z "$PROJECT_DIR" ]] || [[ "$PROJECT_DIR" == "/" ]] || [[ "$PROJECT_DIR" == "$HOME" ]]; then
        print_error "Refusing to remove dangerous path: $PROJECT_DIR"
        return 1
    fi

    if [[ -d "$PROJECT_DIR" ]]; then
        # First, remove any temporary files and caches
        rm -rf "$PROJECT_DIR/__pycache__"
        rm -rf "$PROJECT_DIR/.serena" 2>/dev/null || true

        # Remove the entire directory
        rm -rf "$PROJECT_DIR"
        print_success "Removed installation directory: $PROJECT_DIR"
    else
        print_warning "Installation directory not found: $PROJECT_DIR"
    fi
}

# Function to clean up remaining processes
cleanup_processes() {
    print_info "Cleaning up any remaining processes..."

    # Kill any remaining Python processes related to the viewer
    if pgrep -f "cc-logviewer" > /dev/null 2>&1; then
        pkill -f "cc-logviewer" 2>/dev/null || true
        print_success "Stopped remaining viewer processes"
    fi

    # Kill processes using port 8001
    local PID=""
    if command -v ss >/dev/null 2>&1; then
        PID=$(ss -tlnp | grep ":8001 " | grep -o pid=[0-9]* | cut -d= -f2 | head -1 || true)
    elif command -v netstat >/dev/null 2>&1; then
        PID=$(netstat -tlnp 2>/dev/null | grep ":8001 " | grep -o "[0-9]*/python" | cut -d/ -f1 | head -1 || true)
    fi

    if [[ -n "$PID" ]]; then
        kill -9 "$PID" 2>/dev/null || true
        print_success "Stopped process using port 8001 (PID: $PID)"
    fi
}

# Function to remove shell aliases
remove_shell_aliases() {
    print_info "Removing shell aliases (optional)..."

    local shell_configs=(
        "$HOME/.zshrc"
        "$HOME/.bash_profile"
        "$HOME/.bashrc"
        "$HOME/.profile"
    )

    for config_file in "${shell_configs[@]}"; do
        if [[ -f "$config_file" ]]; then
            # Create backup
            cp "$config_file" "$config_file.backup.$(date +%Y%m%d_%H%M%S)"

            # Remove aliases
            sed -i.bak '/alias cc-viewer=/d' "$config_file" 2>/dev/null || true
            sed -i.bak '/alias cc-logs=/d' "$config_file" 2>/dev/null || true
            sed -i.bak '/alias cc-status=/d' "$config_file" 2>/dev/null || true

            # Remove backup files created by sed
            rm -f "$config_file.bak"

            print_success "Removed aliases from $config_file"
        fi
    done

    print_warning "Shell aliases removed. You may need to restart your terminal or source your shell config."
}

# Function to verify uninstallation
verify_uninstallation() {
    print_info "Verifying uninstallation..."

    local issues=0

    # Check if service is still enabled
    if systemctl --user is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
        print_error "Systemd service still enabled"
        issues=$((issues + 1))
    fi

    # Check if service is still active
    if systemctl --user is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
        print_error "Systemd service still active"
        issues=$((issues + 1))
    fi

    # Check if processes are still running
    if pgrep -f "server-daemon.py" > /dev/null 2>&1; then
        print_error "Server processes still running"
        issues=$((issues + 1))
    fi

    # Check if port is still in use
    if command -v ss >/dev/null 2>&1; then
        if ss -tlnp | grep -q ":8001 "; then
            print_error "Port 8001 still in use"
            issues=$((issues + 1))
        fi
    elif command -v netstat >/dev/null 2>&1; then
        if netstat -tlnp 2>/dev/null | grep -q ":8001 "; then
            print_error "Port 8001 still in use"
            issues=$((issues + 1))
        fi
    fi

    # Check if installation directory still exists
    if [[ "$UNINSTALL_MODE" == "installed" ]] && [[ -d "$INSTALL_DIR" ]]; then
        print_error "Installation directory still exists: $INSTALL_DIR"
        issues=$((issues + 1))
    fi

    if [[ $issues -eq 0 ]]; then
        print_success "Uninstall verification passed"
        return 0
    else
        print_error "Uninstall verification failed ($issues issues)"
        return 1
    fi
}

# Function to show manual cleanup instructions
show_manual_cleanup() {
    print_info "Manual Cleanup Instructions:"
    echo ""
    echo "If any components remain, you can manually remove them:"
    echo ""
    echo "1. Stop and disable the systemd service:"
    echo "   systemctl --user stop cc-logviewer"
    echo "   systemctl --user disable cc-logviewer"
    echo ""
    echo "2. Remove systemd service file:"
    echo "   rm ~/.config/systemd/user/cc-logviewer.service"
    echo "   systemctl --user daemon-reload"
    echo ""
    echo "3. Kill remaining processes:"
    echo "   pkill -f server-daemon.py"
    echo "   # Kill process using port 8001 (check with 'ss -tlnp | grep :8001')"
    echo ""
    echo "4. Remove installation directory:"
    echo "   rm -rf ~/.claude/cc-logviewer"
    echo ""
    echo "5. Remove shell aliases from:"
    echo "   ~/.bashrc ~/.bash_profile ~/.zshrc ~/.profile"
    echo ""
}

# Function to ask for confirmation
confirm_uninstall() {
    if [[ "${FORCE:-false}" == "true" ]]; then
        return 0
    fi

    echo -e "${YELLOW}WARNING: This will completely remove Claude Code Log Viewer!${NC}"
    echo ""
    echo "This will uninstall:"
    echo "  • The systemd user service"
    echo "  • All application files"
    echo "  • Configuration files"
    echo "  • Log files and temporary data"
    if [[ "$UNINSTALL_MODE" == "installed" ]]; then
        echo "  • Installation directory: $INSTALL_DIR"
    else
        echo "  • Project directory: $PROJECT_DIR"
    fi
    echo "  • Shell aliases (optional)"
    echo ""
    read -p "Are you sure you want to continue? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Uninstall cancelled by user"
        exit 0
    fi

    echo ""
    read -p "Remove shell aliases too? (y/N): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        REMOVE_ALIASES=true
    else
        REMOVE_ALIASES=false
    fi
}

# Main uninstall function
main() {
    print_header

    detect_platform
    check_location

    # Get user confirmation
    confirm_uninstall

    print_info "Starting uninstall process..."
    echo ""

    # Execute uninstall steps
    stop_service
    disable_systemd_service

    if [[ "$REMOVE_ALIASES" == "true" ]]; then
        remove_shell_aliases
    fi

    cleanup_processes
    remove_installation_directory

    echo ""

    # Verify uninstallation
    if verify_uninstallation; then
        echo ""
        print_success "Claude Code Log Viewer has been successfully uninstalled!"
        echo ""
        print_info "What was removed:"
        echo "  • Systemd user service and configuration"
        echo "  • Application files and dependencies"
        echo "  • Log files and temporary data"
        if [[ "$UNINSTALL_MODE" == "installed" ]]; then
            echo "  • Installation directory: $INSTALL_DIR"
        else
            echo "  • Project directory: $PROJECT_DIR"
        fi
        if [[ "$REMOVE_ALIASES" == "true" ]]; then
            echo "  • Shell aliases (cc-viewer, cc-logs, cc-status)"
        fi
        echo ""
        print_info "Note: Your conversation data in ~/.claude/projects/ has NOT been removed."
        echo ""
    else
        echo ""
        print_error "Uninstall completed with issues"
        echo ""
        show_manual_cleanup
        exit 1
    fi
}

# Initialize defaults
FORCE="false"
KEEP_ALIASES="false"

# Handle script arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --help|-h)
            echo "Claude Code Log Viewer - Linux Uninstall Script"
            echo ""
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --help, -h     Show this help message"
            echo "  --force        Skip confirmation prompts"
            echo "  --keep-aliases Keep shell aliases"
            echo ""
            echo "This script will remove the systemd user service and all files."
            echo "Run it from either:"
            echo "  1. The project directory (to uninstall development copy)"
            echo "  2. Any directory (to uninstall from ~/.claude/cc-logviewer)"
            echo ""
            exit 0
            ;;
        --force)
            FORCE="true"
            ;;
        --keep-aliases)
            KEEP_ALIASES="true"
            REMOVE_ALIASES=false
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
    shift
done

if [[ "$FORCE" == "true" ]]; then
    print_warning "Force mode enabled - skipping confirmation prompts"
    REMOVE_ALIASES=${REMOVE_ALIASES:-false}
    main
else
    main
fi