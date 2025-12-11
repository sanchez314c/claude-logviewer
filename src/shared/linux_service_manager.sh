#!/bin/bash

# Claude Code Log Viewer - Linux Service Manager
# Manages systemd user service for cc-logviewer

set -euo pipefail

# Color codes for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Configuration
SERVICE_NAME="cc-logviewer"
INSTALL_DIR="$HOME/.claude/cc-logviewer"
SERVICE_FILE="$INSTALL_DIR/config/cc-logviewer.service"

print_status() {
    echo -e "${BLUE}Claude Code Log Viewer - Linux Service Manager${NC}"
    echo "=================================================="
    echo ""
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Check if running on Linux
check_linux() {
    if [[ "$OSTYPE" != "linux-gnu"* ]]; then
        print_error "This script is for Linux systems only"
        print_info "Use the appropriate script for your platform:"
        print_info "  macOS: install.sh"
        print_info "  Windows: install.ps1 (when available)"
        exit 1
    fi
}

# Reload systemd user services
reload_systemd() {
    systemctl --user daemon-reload
}

# Install the service
install_service() {
    print_info "Installing Claude Code Log Viewer service..."

    if [[ ! -f "$SERVICE_FILE" ]]; then
        print_error "Service file not found: $SERVICE_FILE"
        print_error "Please run the main installer first: ./install.sh"
        exit 1
    fi

    # Create systemd user service directory if it doesn't exist
    mkdir -p "$HOME/.config/systemd/user"

    # Copy service file to systemd user directory
    cp "$SERVICE_FILE" "$HOME/.config/systemd/user/"

    # Reload systemd to recognize the new service
    reload_systemd

    # Enable the service (start on login)
    systemctl --user enable "$SERVICE_NAME"

    print_success "Service installed and enabled"
    print_info "The service will start automatically when you log in"
}

# Start the service
start_service() {
    print_info "Starting Claude Code Log Viewer service..."

    if systemctl --user start "$SERVICE_NAME"; then
        print_success "Service started"
        print_info "Access the viewer at: http://localhost:8001"
    else
        print_error "Failed to start service"
        print_info "Check logs with: $0 logs"
        exit 1
    fi
}

# Stop the service
stop_service() {
    print_info "Stopping Claude Code Log Viewer service..."

    if systemctl --user stop "$SERVICE_NAME"; then
        print_success "Service stopped"
    else
        print_error "Failed to stop service"
        exit 1
    fi
}

# Restart the service
restart_service() {
    print_info "Restarting Claude Code Log Viewer service..."

    if systemctl --user restart "$SERVICE_NAME"; then
        print_success "Service restarted"
        print_info "Access the viewer at: http://localhost:8001"
    else
        print_error "Failed to restart service"
        print_info "Check logs with: $0 logs"
        exit 1
    fi
}

# Get service status
status_service() {
    print_status

    echo "Service Status:"
    if systemctl --user is-active --quiet "$SERVICE_NAME"; then
        echo -e "  Status: ${GREEN}Running${NC}"
    else
        echo -e "  Status: ${RED}Stopped${NC}"
    fi

    if systemctl --user is-enabled --quiet "$SERVICE_NAME"; then
        echo -e "  Enabled: ${GREEN}Yes${NC} (starts on login)"
    else
        echo -e "  Enabled: ${RED}No${NC} (manual start only)"
    fi

    echo ""
    echo "Recent log entries:"
    journalctl --user -u "$SERVICE_NAME" --no-pager -n 10 || echo "No logs available"
}

# Show service logs
logs_service() {
    print_info "Showing Claude Code Log Viewer service logs..."
    echo ""
    echo "Press Ctrl+C to exit logs"
    echo ""

    journalctl --user -u "$SERVICE_NAME" -f
}

# Check if port is in use
check_port() {
    print_info "Checking if port 8001 is in use..."

    local PORT_INFO=""
    if command -v ss >/dev/null 2>&1; then
        PORT_INFO=$(ss -tlnp | grep ":8001 " || true)
    elif command -v netstat >/dev/null 2>&1; then
        PORT_INFO=$(netstat -tlnp 2>/dev/null | grep ":8001 " || true)
    else
        print_info "Cannot check port - ss and netstat not available"
        return
    fi

    if [[ -n "$PORT_INFO" ]]; then
        echo -e "${YELLOW}Port 8001 is in use:${NC}"
        echo "$PORT_INFO"
        print_info "If this is not the cc-logviewer service, you may need to kill the process"
    else
        print_success "Port 8001 is available"
    fi
}

# Show help
show_help() {
    echo "Claude Code Log Viewer - Linux Service Manager"
    echo ""
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  install     Install and enable the systemd user service"
    echo "  start       Start the service"
    echo "  stop        Stop the service"
    echo "  restart     Restart the service"
    echo "  status      Show service status and recent logs"
    echo "  logs        Show and follow service logs"
    echo "  enable      Enable service to start on login"
    echo "  disable     Disable service from starting on login"
    echo "  port        Check if port 8001 is in use"
    echo "  help        Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 install    # Install and enable service"
    echo "  $0 start      # Start the service"
    echo "  $0 status     # Check service status"
    echo "  $0 logs       # View live logs"
    echo ""
    echo "Service File Location: $HOME/.config/systemd/user/cc-logviewer.service"
    echo "Installation Directory: $INSTALL_DIR"
    echo "Service URL: http://localhost:8001"
}

# Enable service (start on login)
enable_service() {
    print_info "Enabling Claude Code Log Viewer service to start on login..."

    if systemctl --user enable "$SERVICE_NAME"; then
        print_success "Service enabled - will start automatically on login"
    else
        print_error "Failed to enable service"
        exit 1
    fi
}

# Disable service (don't start on login)
disable_service() {
    print_info "Disabling Claude Code Log Viewer service from starting on login..."

    if systemctl --user disable "$SERVICE_NAME"; then
        print_success "Service disabled - will not start automatically on login"
    else
        print_error "Failed to disable service"
        exit 1
    fi
}

# Main script logic
main() {
    check_linux

    case "${1:-}" in
        install)
            install_service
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
            status_service
            ;;
        logs)
            logs_service
            ;;
        enable)
            enable_service
            ;;
        disable)
            disable_service
            ;;
        port)
            check_port
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            echo "Error: Unknown command '${1:-}'"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"