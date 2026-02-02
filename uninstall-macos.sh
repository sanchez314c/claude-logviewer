#!/bin/bash

# Claude Code Log Viewer - Complete Uninstall Script
# Removes all components of the application

set -euo pipefail  # Exit on any error, unset variable, or pipe failure

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
SERVICE_NAME="com.claudecode.logviewer"
LAUNCH_AGENT_PLIST="$HOME/Library/LaunchAgents/$SERVICE_NAME.plist"

# Initialize variables that may be used before assignment
FORCE="${FORCE:-false}"
REMOVE_ALIASES=false

print_header() {
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE}  Claude Code Log Viewer - Uninstall Script${NC}"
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

# Function to check if running from installation directory
check_installation_directory() {
    if [[ ! -f "$PROJECT_DIR/src/backend/server-daemon.py" ]]; then
        print_error "This script must be run from the Claude Code Log Viewer installation directory"
        print_error "Expected to find: $PROJECT_DIR/src/backend/server-daemon.py"
        print_info "Current directory: $PROJECT_DIR"
        exit 1
    fi
}

# Function to stop the service
stop_service() {
    print_info "Stopping Claude Code Log Viewer service..."

    # Stop the LaunchAgent if it's loaded
    if launchctl list | grep -q "$SERVICE_NAME"; then
        launchctl stop "$SERVICE_NAME" 2>/dev/null || true
        print_success "LaunchAgent stopped"
    else
        print_warning "LaunchAgent was not running"
    fi

    # Stop any remaining server processes
    if pgrep -f "server-daemon.py" > /dev/null; then
        pkill -f "server-daemon.py" 2>/dev/null || true
        print_success "Stopped any remaining server processes"
    fi

    # Wait a moment for processes to stop
    sleep 2
}

# Function to unload LaunchAgent
unload_launch_agent() {
    print_info "Unloading LaunchAgent..."

    if [[ -f "$LAUNCH_AGENT_PLIST" ]]; then
        launchctl unload "$LAUNCH_AGENT_PLIST" 2>/dev/null || true
        print_success "LaunchAgent unloaded"
    else
        print_warning "LaunchAgent plist not found"
    fi
}

# Function to remove LaunchAgent plist
remove_launch_agent() {
    print_info "Removing LaunchAgent plist file..."

    if [[ -f "$LAUNCH_AGENT_PLIST" ]]; then
        rm "$LAUNCH_AGENT_PLIST"
        print_success "Removed LaunchAgent plist: $LAUNCH_AGENT_PLIST"
    else
        print_warning "LaunchAgent plist not found"
    fi
}

# Function to remove installation directory
remove_installation_directory() {
    print_info "Removing installation directory..."

    if [[ -d "$PROJECT_DIR" ]]; then
        # First, remove any temporary files and caches
        rm -rf "$PROJECT_DIR/__pycache__"
        rm -rf "$PROJECT_DIR/.serena"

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
    if pgrep -f "cc-logviewer" > /dev/null; then
        pkill -f "cc-logviewer" 2>/dev/null || true
        print_success "Stopped remaining viewer processes"
    fi

    # Kill processes using port 8001
    local pids
    pids=$(lsof -ti:8001 2>/dev/null) || true
    if [ -n "$pids" ]; then
        kill -9 $pids 2>/dev/null || true
        print_success "Stopped processes using port 8001"
    fi
}

# Function to remove shell aliases
remove_shell_aliases() {
    print_info "Removing shell aliases (optional)..."

    local shell_configs=(
        "$HOME/.zshrc"
        "$HOME/.bash_profile"
        "$HOME/.bashrc"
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

    print_warning "Shell aliases removed. You may need to restart your terminal."
}

# Function to verify uninstallation
verify_uninstallation() {
    print_info "Verifying uninstallation..."

    local issues=0

    # Check if service is still loaded
    if launchctl list | grep -q "$SERVICE_NAME"; then
        print_error "LaunchAgent still loaded"
        issues=$((issues + 1))
    fi

    # Check if processes are still running
    if pgrep -f "server-daemon.py" > /dev/null; then
        print_error "Server processes still running"
        issues=$((issues + 1))
    fi

    # Check if port is still in use
    if lsof -ti:8001 > /dev/null 2>&1; then
        print_error "Port 8001 still in use"
        issues=$((issues + 1))
    fi

    # Check if installation directory still exists
    if [[ -d "$PROJECT_DIR" ]]; then
        print_error "Installation directory still exists"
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
    echo "1. Stop the service manually:"
    echo "   launchctl stop com.claudecode.logviewer"
    echo ""
    echo "2. Remove LaunchAgent plist:"
    echo "   rm ~/Library/LaunchAgents/com.claudecode.logviewer.plist"
    echo ""
    echo "3. Kill remaining processes:"
    echo "   pkill -f server-daemon.py"
    echo "   kill -9 \$(lsof -ti:8001)"
    echo ""
    echo "4. Remove installation directory:"
    echo "   rm -rf ~/.claude/cc-logviewer"
    echo ""
    echo "5. Remove shell aliases from:"
    echo "   ~/.zshrc"
    echo "   ~/.bash_profile"
    echo "   ~/.bashrc"
    echo ""
}

# Function to ask for confirmation
confirm_uninstall() {
    echo -e "${YELLOW}WARNING: This will completely remove Claude Code Log Viewer!${NC}"
    echo ""
    echo "This will uninstall:"
    echo "  • The LaunchAgent service"
    echo "  • All application files"
    echo "  • Configuration files"
    echo "  • Log files"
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

    # Check if running from correct directory
    check_installation_directory

    # Get user confirmation
    confirm_uninstall

    print_info "Starting uninstall process..."
    echo ""

    # Execute uninstall steps
    stop_service
    unload_launch_agent
    remove_launch_agent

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
        echo "  • LaunchAgent service and configuration"
        echo "  • Application files and dependencies"
        echo "  • Log files and temporary data"
        if [[ "$REMOVE_ALIASES" == "true" ]]; then
            echo "  • Shell aliases (cc-viewer, cc-logs, cc-status)"
        fi
        echo ""
        print_info "Note: Your conversation data in ~/.claude/conversations/ has NOT been removed."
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
            echo "Claude Code Log Viewer - Uninstall Script"
            echo ""
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --help, -h     Show this help message"
            echo "  --force        Skip confirmation prompts"
            echo "  --keep-aliases Keep shell aliases"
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