# Claude Code Log Viewer - Windows Service Installation Script
# Uses NSSM (Non-Sucking Service Manager) to install Python script as Windows Service

param(
    [string]$InstallPath = "$env:USERPROFILE\.claude\cc-logviewer",
    [switch]$Force,
    [switch]$Help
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

function Show-Help {
    Write-Host "Claude Code Log Viewer - Windows Service Installer"
    Write-Host ""
    Write-Host "Usage: .\install-windows-service.ps1 [options]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -InstallPath PATH    Installation directory (default: $env:USERPROFILE\.claude\cc-logviewer)"
    Write-Host "  -Force              Skip confirmation prompts"
    Write-Host "  -Help               Show this help message"
    Write-Host ""
    Write-Host "This script will:"
    Write-Host "  • Check for NSSM (Non-Sucking Service Manager)"
    Write-Host "  • Install the Python script as a Windows Service"
    Write-Host "  • Configure the service to start automatically"
    Write-Host "  • Set up proper logging"
    exit 0
}

function Test-AdminPrivileges {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Find-Python {
    # Try to find Python in common locations
    $pythonPaths = @(
        "python.exe",
        "python3.exe",
        "$env:USERPROFILE\AppData\Local\Programs\Python\Python*\python.exe",
        "$env:LOCALAPPDATA\Programs\Python\Python*\python.exe",
        "$env:PROGRAMFILES\Python*\python.exe"
    )

    foreach ($path in $pythonPaths) {
        try {
            $resolved = Resolve-Path $path -ErrorAction SilentlyContinue
            if ($resolved) {
                $pythonVersion = & $resolved --version 2>$null
                if ($pythonVersion -match "Python 3\.") {
                    return $resolved.Path
                }
            }
        } catch {
            continue
        }
    }

    # Try in PATH
    try {
        $python = Get-Command python.exe -ErrorAction SilentlyContinue
        if ($python) {
            $version = & python.exe --version 2>$null
            if ($version -match "Python 3\.") {
                return $python.Path
            }
        }
    } catch {
        # Continue to next check
    }

    return $null
}

function Test-NSSM {
    # Check if NSSM is available
    try {
        $nssm = Get-Command nssm.exe -ErrorAction SilentlyContinue
        if ($nssm) {
            return $nssm.Path
        }
    } catch {
        # Check common installation paths
        $nssmPaths = @(
            "$env:PROGRAMFILES\NSSM\nssm.exe",
            "$env:PROGRAMFILES(X86)\NSSM\nssm.exe",
            "$env:USERPROFILE\AppData\Local\NSSM\nssm.exe"
        )

        foreach ($path in $nssmPaths) {
            if (Test-Path $path) {
                return $path
            }
        }
    }

    return $null
}

function Install-NSSM {
    Write-Info "NSSM (Non-Sucking Service Manager) is required but not found."
    Write-Info "NSSM is used to run Python scripts as Windows Services."
    Write-Info ""
    Write-Info "Please download and install NSSM from:"
    Write-Info "https://nssm.cc/download"
    Write-Info ""
    Write-Info "Or use Chocolatey (if available):"
    Write-Info "choco install nssm"
    Write-Info ""
    Write-Info "After installing NSSM, run this script again."
    return $false
}

function Install-WindowsService {
    param(
        [string]$PythonPath,
        [string]$InstallPath,
        [string]$NSSMPath
    )

    $serviceName = "ClaudeLogViewer"
    $displayName = "Claude Code Log Viewer"
    $description = "Web-based viewer for Claude Code conversation logs"

    Write-Info "Installing Windows Service: $serviceName"

    # Create directories
    $logDir = Join-Path $InstallPath "logs"
    $dataDir = Join-Path $InstallPath "data"
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    New-Item -ItemType Directory -Path $dataDir -Force | Out-Null

    # Paths for service
    $serverScript = Join-Path $InstallPath "src\backend\server-daemon.py"
    $stdoutLog = Join-Path $logDir "stdout.log"
    $stderrLog = Join-Path $logDir "stderr.log"

    # Check if server script exists
    if (-not (Test-Path $serverScript)) {
        Write-Error "Server script not found: $serverScript"
        Write-Info "Please run the main installer first to copy application files."
        return $false
    }

    try {
        # Remove existing service if it exists
        $existingService = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($existingService) {
            Write-Warning "Existing service found. Removing it first..."
            Stop-Service -Name $serviceName -Force -ErrorAction SilentlyContinue
            & $NSSMPath remove $serviceName confirm
            Start-Sleep -Seconds 2
        }

        # Install service with NSSM
        Write-Info "Creating service with NSSM..."
        & $NSSMPath install $serviceName $PythonPath $serverScript

        # Configure service
        Write-Info "Configuring service settings..."
        & $NSSMPath set $serviceName DisplayName $displayName
        & $NSSMPath set $serviceName Description $description
        & $NSSMPath set $serviceName Start SERVICE_AUTO_START
        & $NSSMPath set $serviceName AppStdout $stdoutLog
        & $NSSMPath set $serviceName AppStderr $stderrLog
        & $NSSMPath set $serviceName AppRotateFiles 1
        & $NSSMPath set $serviceName AppRotateOnline 1
        & $NSSMPath set $serviceName AppRotateBytes 1048576  # 1MB

        # Set working directory
        & $NSSMPath set $serviceName AppDirectory $InstallPath

        # Set environment variables
        & $NSSMPath set $serviceName AppEnvironmentExtra "PYTHONPATH=$($InstallPath);PATH=$($env:PATH)"

        Write-Success "Windows Service installed successfully"

        # Start the service
        Write-Info "Starting the service..."
        Start-Service -Name $serviceName

        # Wait and check status
        Start-Sleep -Seconds 3
        $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($service -and $service.Status -eq 'Running') {
            Write-Success "Service is running"
            Write-Info "Access the viewer at: http://localhost:8001"
        } else {
            Write-Warning "Service may not have started properly"
            Write-Info "Check the logs: $stderrLog"
        }

        return $true
    }
    catch {
        Write-Error "Failed to install service: $_"
        return $false
    }
}

function Test-ClaudeData {
    $claudePaths = @(
        "$env:USERPROFILE\.claude\projects",
        "$env:APPDATA\Claude\projects",
        "$env:LOCALAPPDATA\Claude\projects"
    )

    foreach ($path in $claudePaths) {
        if (Test-Path $path) {
            $jsonlFiles = Get-ChildItem -Path $path -Filter "*.jsonl" -Recurse -ErrorAction SilentlyContinue
            if ($jsonlFiles.Count -gt 0) {
                Write-Success "Found Claude Code data: $($jsonlFiles.Count) conversation files"
                return $true
            }
        }
    }

    Write-Warning "Claude Code data directory not found"
    Write-Info "Expected locations:"
    foreach ($path in $claudePaths) {
        Write-Info "  $path"
    }
    Write-Info "The viewer will work, but won't show any conversations until you have some."
    return $false
}

# Main execution
if ($Help) {
    Show-Help
}

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "Claude Code Log Viewer - Windows Service Installer" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Info "Checking prerequisites..."

# Check Python
$pythonPath = Find-Python
if (-not $pythonPath) {
    Write-Error "Python 3 is required but not found"
    Write-Info "Please install Python 3 from https://python.org"
    Write-Info "Make sure to check 'Add Python to PATH' during installation"
    exit 1
}
Write-Success "Python 3 found: $pythonPath"

# Check NSSM
$nssmPath = Test-NSSM
if (-not $nssmPath) {
    if (-not (Install-NSSM)) {
        exit 1
    }
}
Write-Success "NSSM found: $nssmPath"

# Check Claude data
Test-ClaudeData

# Check if installation directory exists
if (-not (Test-Path $InstallPath)) {
    Write-Warning "Installation directory not found: $InstallPath"
    Write-Info "Please run the main installer first to copy application files."
    exit 1
}

# Confirm installation
if (-not $Force) {
    Write-Host ""
    Write-Warning "This will install Claude Code Log Viewer as a Windows Service."
    Write-Host "The service will:"
    Write-Host "  • Start automatically when Windows starts"
    Write-Host "  • Run in the background"
    Write-Host "  • Be accessible at http://localhost:8001"
    Write-Host ""
    $confirm = Read-Host "Do you want to continue? (y/N)"
    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
        Write-Info "Installation cancelled"
        exit 0
    }
}

# Install the service
Write-Host ""
if (Install-WindowsService -PythonPath $pythonPath -InstallPath $InstallPath -NSSMPath $nssmPath) {
    Write-Host ""
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "Installation Complete!" -ForegroundColor Green
    Write-Host "================================================" -ForegroundColor Green
    Write-Host ""
    Write-Success "Claude Code Log Viewer has been installed as a Windows Service"
    Write-Host ""
    Write-Host "Service Management:" -ForegroundColor Cyan
    Write-Host "  Start:   Start-Service ClaudeLogViewer"
    Write-Host "  Stop:    Stop-Service ClaudeLogViewer"
    Write-Host "  Status:  Get-Service ClaudeLogViewer"
    Write-Host "  Restart: Restart-Service ClaudeLogViewer"
    Write-Host ""
    Write-Host "View Logs:" -ForegroundColor Cyan
    Write-Host "  Get-Content $InstallPath\logs\stderr.log"
    Write-Host ""
    Write-Host "URL: http://localhost:8001" -ForegroundColor Green
    Write-Host ""
} else {
    Write-Error "Installation failed"
    exit 1
}