# Claude Code Log Viewer - Windows Service Manager
# Manages the Windows Service for cc-logviewer

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("start", "stop", "restart", "status", "logs", "install", "uninstall", "enable", "disable", "port", "help")]
    [string]$Command = "status"
)

# Color output functions
function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "⚠️  $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ️  $Message" -ForegroundColor Cyan
}

# Configuration
$serviceName = "ClaudeLogViewer"
$displayName = "Claude Code Log Viewer"
$installPath = "$env:USERPROFILE\.claude\cc-logviewer"
$nssmPath = Get-Command nssm.exe -ErrorAction SilentlyContinue

function Test-Windows {
    if ($PSVersionTable.Platform -and $PSVersionTable.Platform -ne "Win32NT") {
        Write-Error "This script is for Windows systems only"
        Write-Info "Use the appropriate script for your platform:"
        Write-Info "  macOS: install.sh"
        Write-Info "  Linux: install-linux.sh"
        exit 1
    }
}

function Test-NSSM {
    if (-not $nssmPath) {
        # Check common installation paths
        $paths = @(
            "$env:PROGRAMFILES\NSSM\nssm.exe",
            "$env:PROGRAMFILES(X86)\NSSM\nssm.exe",
            "$env:USERPROFILE\AppData\Local\NSSM\nssm.exe"
        )

        foreach ($path in $paths) {
            if (Test-Path $path) {
                $script:nssmPath = $path
                return $true
            }
        }

        Write-Error "NSSM (Non-Sucking Service Manager) not found"
        Write-Info "Please install NSSM to manage Windows Services"
        Write-Info "Download from: https://nssm.cc/download"
        return $false
    }
    return $true
}

function Test-Installation {
    if (-not (Test-Path $installPath)) {
        Write-Error "Claude Code Log Viewer installation not found"
        Write-Info "Expected location: $installPath"
        Write-Info "Please run the installer first"
        return $false
    }
    return $true
}

function Get-ServiceStatus {
    try {
        $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($service) {
            return @{
                Exists = $true
                Status = $service.Status
                StartType = $service.StartType
                DisplayName = $service.DisplayName
            }
        } else {
            return @{
                Exists = $false
                Status = "NotFound"
                StartType = "Unknown"
                DisplayName = "Unknown"
            }
        }
    } catch {
        return @{
            Exists = $false
            Status = "Error"
            StartType = "Unknown"
            DisplayName = "Unknown"
        }
    }
}

function Show-ServiceStatus {
    Write-Host "Claude Code Log Viewer - Windows Service Manager" -ForegroundColor Cyan
    Write-Host "================================================" -ForegroundColor Cyan
    Write-Host ""

    $status = Get-ServiceStatus

    Write-Host "Service Information:" -ForegroundColor Yellow
    Write-Host "  Name: $serviceName"
    Write-Host "  Display: $($status.DisplayName)"
    Write-Host "  Status: "

    switch ($status.Status) {
        "Running" { Write-Success "Running" }
        "Stopped" { Write-Error "Stopped" }
        "Paused" { Write-Warning "Paused" }
        "NotFound" { Write-Warning "Not Installed" }
        default { Write-Warning $status.Status }
    }

    Write-Host "  Start Type: "
    switch ($status.StartType) {
        "Automatic" { Write-Success "Automatic (starts with Windows)" }
        "Manual" { Write-Warning "Manual" }
        "Disabled" { Write-Error "Disabled" }
        default { Write-Warning $status.StartType }
    }

    Write-Host ""

    if ($status.Exists -and $status.Status -eq "Running") {
        Write-Success "Service is running and accessible at: http://localhost:8001"

        # Test if port is responding
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:8001" -TimeoutSec 5 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                Write-Success "Web interface is responding"
            }
        } catch {
            Write-Warning "Web interface not yet accessible (may still be starting)"
        }
    }

    Write-Host ""
    Write-Host "Recent log entries:" -ForegroundColor Yellow
    $logFile = Join-Path $installPath "logs\stderr.log"
    if (Test-Path $logFile) {
        Get-Content $logFile -Tail 10 | ForEach-Object {
            if ($_.Trim()) { Write-Host "  $_" -ForegroundColor Gray }
        }
    } else {
        Write-Warning "No log file found at: $logFile"
    }
}

function Start-CCService {
    Write-Info "Starting Claude Code Log Viewer service..."

    try {
        Start-Service -Name $serviceName
        Write-Success "Service started"
        Write-Info "Access the viewer at: http://localhost:8001"
    } catch {
        Write-Error "Failed to start service: $_"
        Write-Info "Check the service status and logs for details"
    }
}

function Stop-CCService {
    Write-Info "Stopping Claude Code Log Viewer service..."

    try {
        Stop-Service -Name $serviceName -Force
        Write-Success "Service stopped"
    } catch {
        Write-Error "Failed to stop service: $_"
    }
}

function Restart-CCService {
    Write-Info "Restarting Claude Code Log Viewer service..."

    try {
        Restart-Service -Name $serviceName -Force
        Write-Success "Service restarted"
        Write-Info "Access the viewer at: http://localhost:8001"
    } catch {
        Write-Error "Failed to restart service: $_"
        Write-Info "Check the service status and logs for details"
    }
}

function Enable-CCService {
    Write-Info "Enabling Claude Code Log Viewer service to start with Windows..."

    try {
        Set-Service -Name $serviceName -StartupType Automatic
        Write-Success "Service enabled - will start automatically with Windows"
    } catch {
        Write-Error "Failed to enable service: $_"
    }
}

function Disable-CCService {
    Write-Info "Disabling Claude Code Log Viewer service from starting with Windows..."

    try {
        Set-Service -Name $serviceName -StartupType Manual
        Write-Success "Service disabled - will not start automatically with Windows"
    } catch {
        Write-Error "Failed to disable service: $_"
    }
}

function Show-Logs {
    Write-Info "Showing Claude Code Log Viewer service logs..."
    Write-Info "Press Ctrl+C to stop following logs"
    Write-Host ""

    $logFile = Join-Path $installPath "logs\stderr.log"
    if (Test-Path $logFile) {
        try {
            Get-Content $logFile -Wait -Tail 0
        } catch {
            Write-Warning "Cannot follow log file. Showing last 50 lines:"
            Get-Content $logFile -Tail 50
        }
    } else {
        Write-Error "Log file not found: $logFile"
        Write-Info "The service may not be installed or running"
    }
}

function Test-Port {
    Write-Info "Checking if port 8001 is in use..."

    try {
        $connections = Get-NetTCPConnection -LocalPort 8001 -ErrorAction SilentlyContinue
        if ($connections) {
            Write-Warning "Port 8001 is in use:"
            foreach ($conn in $connections) {
                $process = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
                Write-Host "  Process: $($process.ProcessName) (PID: $($conn.OwningProcess))"
                Write-Host "  State: $($conn.State)"
                Write-Host "  Address: $($conn.LocalAddress):$($conn.LocalPort)"
                Write-Host ""
            }

            if ($connections.State -contains "Listen") {
                $ccService = Get-ServiceStatus
                if ($ccService.Exists -and $ccService.Status -eq "Running") {
                    Write-Success "This is the Claude Code Log Viewer service"
                } else {
                    Write-Warning "Another application is using port 8001"
                    Write-Info "You may need to stop that application or change the port"
                }
            }
        } else {
            Write-Success "Port 8001 is available"
        }
    } catch {
        Write-Warning "Cannot check port status"
        Write-Info "You can manually check with: netstat -an | findstr :8001"
    }
}

function Install-CCService {
    Write-Info "Installing Claude Code Log Viewer Windows Service..."

    # Check prerequisites
    if (-not (Test-Installation)) { return }
    if (-not (Test-NSSM)) { return }

    # Run the installation script
    $installScript = Join-Path $installPath "config\install-windows-service.ps1"
    if (Test-Path $installScript) {
        try {
            & $installScript
        } catch {
            Write-Error "Installation failed: $_"
        }
    } else {
        Write-Error "Installation script not found: $installScript"
        Write-Info "Please run the main installer first"
    }
}

function Uninstall-CCService {
    Write-Info "Uninstalling Claude Code Log Viewer Windows Service..."

    if (-not (Test-NSSM)) {
        Write-Error "NSSM not found - cannot manage service"
        return
    }

    try {
        # Stop service if running
        $serviceStatus = Get-ServiceStatus
        if ($serviceStatus.Exists -and $serviceStatus.Status -eq "Running") {
            Write-Info "Stopping service..."
            Stop-Service -Name $serviceName -Force
        }

        # Remove service with NSSM
        Write-Info "Removing service..."
        & $nssmPath remove $serviceName confirm

        Write-Success "Service uninstalled successfully"
    } catch {
        Write-Error "Failed to uninstall service: $_"
        Write-Info "You may need to remove the service manually:"
        Write-Info "  sc delete $serviceName"
    }
}

function Show-Help {
    Write-Host "Claude Code Log Viewer - Windows Service Manager" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Usage: .\windows_service_manager.ps1 [command]" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Commands:" -ForegroundColor Yellow
    Write-Host "  start     Start the service"
    Write-Host "  stop      Stop the service"
    Write-Host "  restart   Restart the service"
    Write-Host "  status    Show service status and recent logs"
    Write-Host "  logs      Show and follow service logs"
    Write-Host "  enable    Enable service to start with Windows"
    Write-Host "  disable   Disable service from starting with Windows"
    Write-Host "  install   Install the service (if not already installed)"
    Write-Host "  uninstall Uninstall the service"
    Write-Host "  port      Check if port 8001 is in use"
    Write-Host "  help      Show this help message"
    Write-Host ""
    Write-Host "Examples:" -ForegroundColor Gray
    Write-Host "  .\windows_service_manager.ps1 start"
    Write-Host "  .\windows_service_manager.ps1 status"
    Write-Host "  .\windows_service_manager.ps1 logs"
    Write-Host ""
    Write-Host "Service Information:" -ForegroundColor Gray
    Write-Host "  Name: $serviceName"
    Write-Host "  Display: $displayName"
    Write-Host "  Install Path: $installPath"
    Write-Host "  URL: http://localhost:8001"
}

# Main execution
Test-Windows

switch ($Command.ToLower()) {
    "start" {
        if (Test-Installation) { Start-CCService }
    }
    "stop" {
        Stop-CCService
    }
    "restart" {
        Restart-CCService
    }
    "status" {
        Show-ServiceStatus
    }
    "logs" {
        Show-Logs
    }
    "enable" {
        Enable-CCService
    }
    "disable" {
        Disable-CCService
    }
    "port" {
        Test-Port
    }
    "install" {
        Install-CCService
    }
    "uninstall" {
        Uninstall-CCService
    }
    "help" {
        Show-Help
    }
    default {
        Write-Error "Unknown command: $Command"
        Write-Host ""
        Show-Help
        exit 1
    }
}