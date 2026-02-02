#!/bin/bash

# Claude Code Log Viewer - Linux Installation Script
# Installs the viewer as a systemd user service

set -euo pipefail  # Exit on any error, unset variable, or pipe failure

# Color codes for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="cc-logviewer"
INSTALL_DIR="$HOME/.claude/cc-logviewer"
SERVICE_FILE="$INSTALL_DIR/config/cc-logviewer.service"

print_header() {
    echo -e "${BLUE}================================================${NC}"
    echo -e "${BLUE}  Claude Code Log Viewer - Linux Installer${NC}"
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

# Check if running on Linux
check_system() {
    if [[ "$OSTYPE" != "linux-gnu"* ]]; then
        print_error "This installer is for Linux systems only"
        print_info "Use the appropriate installer for your platform:"
        print_info "  macOS: ./install.sh"
        print_info "  Windows: ./install.ps1 (when available)"
        exit 1
    fi

    # Check for systemd
    if ! command -v systemctl >/dev/null 2>&1; then
        print_error "systemd is required but not installed"
        print_info "This installer requires systemd for service management"
        exit 1
    fi

    # Check if running as user (not root)
    if [[ $EUID -eq 0 ]]; then
        print_error "Please run this installer as a regular user, not as root"
        print_info "The service will be installed for your user account only"
        exit 1
    fi
}

# Check dependencies
check_dependencies() {
    print_info "Checking dependencies..."

    # Check for Python 3
    if command -v python3 >/dev/null 2>&1; then
        PYTHON_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
        print_success "Python 3 found (version $PYTHON_VERSION)"
    else
        print_error "Python 3 is required but not installed"
        print_info "Install Python 3 using your package manager:"
        print_info "  Ubuntu/Debian: sudo apt install python3"
        print_info "  Fedora: sudo dnf install python3"
        print_info "  Arch: sudo pacman -S python"
        exit 1
    fi

    # Check for basic utilities
    local missing_utils=()

    for util in mkdir cp chmod; do
        if ! command -v "$util" >/dev/null 2>&1; then
            missing_utils+=("$util")
        fi
    done

    if [[ ${#missing_utils[@]} -gt 0 ]]; then
        print_error "Missing required utilities: ${missing_utils[*]}"
        exit 1
    fi

    print_success "All dependencies satisfied"
}

# Check if Claude Code data exists
check_claude_data() {
    print_info "Checking for Claude Code data..."

    if [[ -d "$HOME/.claude/projects" ]]; then
        PROJECT_COUNT=$(find "$HOME/.claude/projects" -name "*.jsonl" 2>/dev/null | wc -l)
        if [[ $PROJECT_COUNT -gt 0 ]]; then
            print_success "Found Claude Code data ($PROJECT_COUNT conversation files)"
        else
            print_warning "Claude Code directory exists but no conversation files found"
            print_info "The viewer will work, but you'll need to have some conversations first"
        fi
    else
        print_warning "Claude Code data directory not found"
        print_info "Expected: $HOME/.claude/projects/"
        print_info "The viewer will be installed, but won't show any conversations until you:"
        print_info "  1. Install Claude Code CLI"
        print_info "  2. Have some conversations"
    fi
}

# Create installation directory
create_install_dir() {
    print_info "Creating installation directory..."

    if [[ -d "$INSTALL_DIR" ]]; then
        print_warning "Installation directory already exists: $INSTALL_DIR"
        read -p "Do you want to remove it and reinstall? (y/N): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf "$INSTALL_DIR"
            print_success "Removed existing installation"
        else
            print_error "Installation cancelled"
            exit 1
        fi
    fi

    mkdir -p "$INSTALL_DIR"
    mkdir -p "$INSTALL_DIR/logs"
    mkdir -p "$INSTALL_DIR/data"

    print_success "Installation directory created: $INSTALL_DIR"
}

# Copy files to installation directory
copy_files() {
    print_info "Copying application files..."

    # Copy source files
    cp -r "$SCRIPT_DIR/src" "$INSTALL_DIR/"
    cp -r "$SCRIPT_DIR/config" "$INSTALL_DIR/"
    cp -r "$SCRIPT_DIR/docs" "$INSTALL_DIR/"

    # Copy scripts
    if [[ -d "$SCRIPT_DIR/scripts" ]]; then
        cp -r "$SCRIPT_DIR/scripts" "$INSTALL_DIR/"
    fi

    # Copy documentation
    for doc_file in README.md LICENSE CHANGELOG.md CONTRIBUTING.md TECH-STACK.md TODO.md; do
        if [[ -f "$SCRIPT_DIR/$doc_file" ]]; then
            cp "$SCRIPT_DIR/$doc_file" "$INSTALL_DIR/"
        fi
    done

    
    print_success "Application files copied"
}

# Set file permissions
set_permissions() {
    print_info "Setting file permissions..."

    # Make scripts executable
    find "$INSTALL_DIR" -name "*.sh" -exec chmod +x {} \;

    # Make Python scripts executable
    find "$INSTALL_DIR" -name "*.py" -exec chmod +x {} \;

    # Set directory permissions
    chmod 755 "$INSTALL_DIR"
    chmod 755 "$INSTALL_DIR/src"
    chmod 755 "$INSTALL_DIR/config"
    chmod 755 "$INSTALL_DIR/scripts" 2>/dev/null || true

    print_success "File permissions set"
}

# Update paths in service file for this user
update_service_file() {
    print_info "Configuring systemd service file..."

    # The service file uses %h which systemd expands to the user's home directory
    # No path substitution needed, but let's verify the file exists
    if [[ ! -f "$SERVICE_FILE" ]]; then
        print_error "Service file not found: $SERVICE_FILE"
        exit 1
    fi

    print_success "Service file configured"
}

# Install and enable systemd service
install_service() {
    print_info "Installing systemd user service..."

    # Create systemd user directory if it doesn't exist
    mkdir -p "$HOME/.config/systemd/user"

    # Copy service file to systemd user directory
    cp "$SERVICE_FILE" "$HOME/.config/systemd/user/cc-logviewer.service"

    # Reload systemd to recognize the new service
    systemctl --user daemon-reload

    # Enable the service (start on login)
    systemctl --user enable cc-logviewer

    print_success "Systemd service installed and enabled"
}

# Start the service
start_service() {
    print_info "Starting Claude Code Log Viewer service..."

    if systemctl --user start cc-logviewer; then
        print_success "Service started successfully"

        # Wait a moment for service to start
        sleep 2

        # Check if service is running
        if systemctl --user is-active --quiet cc-logviewer; then
            print_success "Service is running"
            print_info "Access the viewer at: http://localhost:8001"
        else
            print_error "Service failed to start"
            print_info "Check logs with: journalctl --user -u cc-logviewer"
            exit 1
        fi
    else
        print_error "Failed to start service"
        exit 1
    fi
}

# Verify installation
verify_installation() {
    print_info "Verifying installation..."

    # Check if service is enabled
    if systemctl --user is-enabled --quiet cc-logviewer; then
        print_success "Service is enabled (will start on login)"
    else
        print_warning "Service is not enabled"
    fi

    # Check if service is running
    if systemctl --user is-active --quiet cc-logviewer; then
        print_success "Service is running"

        # Check if port is accessible
        if command -v curl >/dev/null 2>&1; then
            if curl -s http://localhost:8001 >/dev/null 2>&1; then
                print_success "Web interface is accessible"
            else
                print_warning "Web interface not yet accessible (may still be starting)"
            fi
        fi
    else
        print_warning "Service is not running"
    fi

    # Check installation directory
    if [[ -d "$INSTALL_DIR" ]]; then
        print_success "Installation directory exists: $INSTALL_DIR"

        # Check key files
        local key_files=(
            "src/backend/server-daemon.py"
            "src/backend/extract_logs.py"
            "src/frontend/index.html"
            "src/frontend/app.js"
            "src/frontend/styles.css"
        )

        for file in "${key_files[@]}"; do
            if [[ -f "$INSTALL_DIR/$file" ]]; then
                print_success "Key file exists: $file"
            else
                print_error "Key file missing: $file"
            fi
        done
    fi
}

# Show completion message
show_completion() {
    echo ""
    echo -e "${GREEN}================================================${NC}"
    echo -e "${GREEN}  Installation Complete!${NC}"
    echo -e "${GREEN}================================================${NC}"
    echo ""
    print_success "Claude Code Log Viewer has been installed successfully"
    echo ""
    echo -e "${BLUE}Access Information:${NC}"
    echo "  URL: http://localhost:8001"
    echo "  Installation: $INSTALL_DIR"
    echo ""
    echo -e "${BLUE}Service Management:${NC}"
    echo "  Start: systemctl --user start cc-logviewer"
    echo "  Stop: systemctl --user stop cc-logviewer"
    echo "  Restart: systemctl --user restart cc-logviewer"
    echo "  Status: systemctl --user status cc-logviewer"
    echo "  Logs: journalctl --user -u cc-logviewer -f"
    echo ""
    echo -e "${BLUE}Quick Commands:${NC}"
    echo "  Check status: bash $INSTALL_DIR/src/shared/linux_service_manager.sh status"
    echo "  View logs: bash $INSTALL_DIR/src/shared/linux_service_manager.sh logs"
    echo ""
    echo -e "${YELLOW}Note:${NC} The service will start automatically when you log in"
    echo ""
    echo -e "${BLUE}Troubleshooting:${NC}"
    echo "  If the web interface doesn't load, check:"
    echo "  1. Service status: systemctl --user status cc-logviewer"
    echo "  2. Service logs: journalctl --user -u cc-logviewer"
    echo "  3. Port availability: bash $INSTALL_DIR/src/shared/linux_service_manager.sh port"
    echo ""
}

# Main installation function
main() {
    print_header

    print_info "Starting Claude Code Log Viewer installation for Linux..."
    echo ""

    # Run installation steps
    check_system
    check_dependencies
    check_claude_data
    create_install_dir
    copy_files
    set_permissions
    update_service_file
    install_service
    start_service
    verify_installation
    show_completion
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Claude Code Log Viewer - Linux Installer"
        echo ""
        echo "Usage: $0 [options]"
        echo ""
        echo "Options:"
        echo "  --help, -h     Show this help message"
        echo ""
        echo "This installer will:"
        echo "  • Install the viewer to $INSTALL_DIR"
        echo "  • Install a systemd user service"
        echo "  • Enable the service to start on login"
        echo "  • Start the service immediately"
        echo ""
        exit 0
        ;;
    "")
        # No arguments - run main installation
        main
        ;;
    *)
        print_error "Unknown option: $1"
        echo "Use --help for usage information"
        exit 1
        ;;
esac