# Claude Code Log Viewer - Windows Installation Script
# Installs the viewer as a Windows Service using NSSM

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
    Write-Host "Claude Code Log Viewer - Windows Installer"
    Write-Host ""
    Write-Host "Usage: .\install-windows.ps1 [options]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -InstallPath PATH    Installation directory (default: $env:USERPROFILE\.claude\cc-logviewer)"
    Write-Host "  -Force              Skip confirmation prompts"
    Write-Host "  -Help               Show this help message"
    Write-Host ""
    Write-Host "This installer will:"
    Write-Host "  • Check system requirements"
    Write-Host "  • Copy application files"
    Write-Host "  • Install Windows Service using NSSM"
    Write-Host "  • Start the service"
    Write-Host "  • Configure auto-start with Windows"
    exit 0
}

function Test-WindowsVersion {
    $version = [System.Environment]::OSVersion.Version
    if ($version.Major -lt 10) {
        Write-Warning "Windows 10 or later is recommended"
        Write-Info "This may work on Windows 8/Server 2012+, but not tested"
        $confirm = Read-Host "Continue anyway? (y/N)"
        if ($confirm -ne 'y' -and $confirm -ne 'Y') {
            exit 1
        }
    }
    Write-Success "Windows version: $($version.Major).$($version.Minor)"
}

function Test-PowerShellVersion {
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        Write-Error "PowerShell 5.0 or later is required"
        Write-Info "Current version: $($PSVersionTable.PSVersion)"
        Write-Info "Please upgrade PowerShell or install Windows Management Framework 5.0"
        exit 1
    }
    Write-Success "PowerShell version: $($PSVersionTable.PSVersion)"
}

function Test-ExecutionPolicy {
    $policy = Get-ExecutionPolicy -Scope CurrentUser
    if ($policy -eq "Restricted") {
        Write-Warning "PowerShell execution policy is restricted"
        Write-Info "Setting execution policy to RemoteSigned for current user..."
        try {
            Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
            Write-Success "Execution policy updated"
        } catch {
            Write-Error "Failed to set execution policy"
            Write-Info "Please run PowerShell as Administrator and execute:"
            Write-Info "Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force"
            exit 1
        }
    } else {
        Write-Success "Execution policy: $policy"
    }
}

function Find-Python {
    Write-Info "Checking for Python 3..."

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
            $resolved = Get-ChildItem $path -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
            if ($resolved) {
                $version = & $resolved.FullName --version 2>$null
                if ($version -match "Python 3\.") {
                    Write-Success "Python found: $($version) at $($resolved.FullName)"
                    return $resolved.FullName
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
                Write-Success "Python found in PATH: $($version) at $($python.Path)"
                return $python.Path
            }
        }
    } catch {
        # Continue to next check
    }

    Write-Error "Python 3 is required but not found"
    Write-Info "Please install Python 3 from https://python.org"
    Write-Info "Make sure to check 'Add Python to PATH' during installation"
    exit 1
}

function Test-NSSM {
    Write-Info "Checking for NSSM (Non-Sucking Service Manager)..."

    try {
        $nssm = Get-Command nssm.exe -ErrorAction SilentlyContinue
        if ($nssm) {
            Write-Success "NSSM found: $($nssm.Path)"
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
                Write-Success "NSSM found: $path"
                return $path
            }
        }
    }

    Write-Error "NSSM is required but not found"
    Write-Info "NSSM (Non-Sucking Service Manager) is used to run Python scripts as Windows Services"
    Write-Info ""
    Write-Info "Installation options:"
    Write-Info "1. Download from: https://nssm.cc/download"
    Write-Info "2. Use Chocolatey (if installed): choco install nssm"
    Write-Info "3. Use Scoop (if installed): scoop install nssm"
    Write-Info ""
    exit 1
}

function Test-ClaudeData {
    Write-Info "Checking for Claude Code data..."

    $claudePaths = @(
        "$env:USERPROFILE\.claude\projects",
        "$env:APPDATA\Claude\projects",
        "$env:LOCALAPPDATA\Claude\projects"
    )

    $found = $false
    foreach ($path in $claudePaths) {
        if (Test-Path $path) {
            $jsonlFiles = Get-ChildItem -Path $path -Filter "*.jsonl" -Recurse -ErrorAction SilentlyContinue
            if ($jsonlFiles.Count -gt 0) {
                Write-Success "Found Claude Code data: $($jsonlFiles.Count) conversation files in $path"
                $found = $true
                break
            }
        }
    }

    if (-not $found) {
        Write-Warning "Claude Code data directory not found"
        Write-Info "Expected locations:"
        foreach ($path in $claudePaths) {
            Write-Info "  $path"
        }
        Write-Info "The viewer will be installed, but won't show any conversations until you have some."
    }
}

function Get-ScriptDirectory {
    return Split-Path -Parent $MyInvocation.MyCommand.Path
}

function Copy-ApplicationFiles {
    param([string]$SourceDir, [string]$TargetDir)

    Write-Info "Copying application files to $TargetDir..."

    # Remove existing installation if present
    if (Test-Path $TargetDir) {
        if (-not $Force) {
            Write-Warning "Installation directory already exists: $TargetDir"
            $confirm = Read-Host "Remove it and reinstall? (y/N)"
            if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                Write-Error "Installation cancelled"
                exit 1
            }
        }

        try {
            Remove-Item -Path $TargetDir -Recurse -Force
            Write-Info "Removed existing installation"
        } catch {
            Write-Error "Failed to remove existing installation: $_"
            exit 1
        }
    }

    # Create target directory
    New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null

    # Copy directories
    $dirsToCopy = @("src", "config", "docs")
    foreach ($dir in $dirsToCopy) {
        $source = Join-Path $SourceDir $dir
        if (Test-Path $source) {
            $target = Join-Path $TargetDir $dir
            Copy-Item -Path $source -Destination $target -Recurse
            Write-Info "Copied $dir directory"
        }
    }

    # Copy scripts directory if exists
    $scriptsDir = Join-Path $SourceDir "scripts"
    if (Test-Path $scriptsDir) {
        $target = Join-Path $TargetDir "scripts"
        Copy-Item -Path $scriptsDir -Destination $target -Recurse
        Write-Info "Copied scripts directory"
    }

    # Copy documentation files
    $docFiles = @("README.md", "LICENSE", "CHANGELOG.md", "CONTRIBUTING.md", "TECH-STACK.md", "TODO.md")
    foreach ($file in $docFiles) {
        $source = Join-Path $SourceDir $file
        if (Test-Path $source) {
            $target = Join-Path $TargetDir $file
            Copy-Item -Path $source -Destination $target
        }
    }

  
    # Create required directories
    $dataDir = Join-Path $TargetDir "data"
    $logsDir = Join-Path $TargetDir "logs"
    New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
    New-Item -ItemType Directory -Path $logsDir -Force | Out-Null

    Write-Success "Application files copied successfully"
}

function Set-FilePermissions {
    param([string]$InstallPath)

    Write-Info "Setting file permissions..."

    # Set execute permissions on PowerShell scripts
    $ps1Files = Get-ChildItem -Path $InstallPath -Filter "*.ps1" -Recurse
    foreach ($file in $ps1Files) {
        try {
            Unblock-File -Path $file.FullName
        } catch {
            # Ignore if file is already unblocked
        }
    }

    Write-Success "File permissions set"
}

function Install-WindowsService {
    param([string]$InstallPath, [string]$PythonPath, [string]$NSSMPath)

    Write-Info "Installing Windows Service..."

    $serviceInstallScript = Join-Path $InstallPath "config\install-windows-service.ps1"
    if (Test-Path $serviceInstallScript) {
        try {
            & $serviceInstallScript -InstallPath $InstallPath -Force:$Force
            return $true
        } catch {
            Write-Error "Service installation failed: $_"
            return $false
        }
    } else {
        Write-Error "Service installation script not found: $serviceInstallScript"
        return $false
    }
}

function Verify-Installation {
    param([string]$InstallPath)

    Write-Info "Verifying installation..."

    # Check installation directory
    if (-not (Test-Path $InstallPath)) {
        Write-Error "Installation directory not found: $InstallPath"
        return $false
    }

    # Check key files
    $keyFiles = @(
        "src\backend\server-daemon.py",
        "src\backend\extract_logs.py",
        "src\frontend\index.html",
        "src\frontend\app.js",
        "src\frontend\styles.css",
        "src\shared\windows_service_manager.ps1",
        "config\install-windows-service.ps1"
    )

    $missingFiles = @()
    foreach ($file in $keyFiles) {
        $path = Join-Path $InstallPath $file
        if (-not (Test-Path $path)) {
            $missingFiles += $file
        }
    }

    if ($missingFiles.Count -gt 0) {
        Write-Error "Missing key files:"
        foreach ($file in $missingFiles) {
            Write-Error "  $file"
        }
        return $false
    }

    # Check service
    $serviceName = "ClaudeLogViewer"
    try {
        $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
        if ($service) {
            Write-Success "Service found: $($service.DisplayName)"
            Write-Info "  Status: $($service.Status)"
            Write-Info "  Start Type: $($service.StartType)"

            if ($service.Status -eq "Running") {
                # Test web interface
                try {
                    $response = Invoke-WebRequest -Uri "http://localhost:8001" -TimeoutSec 5 -ErrorAction SilentlyContinue
                    if ($response.StatusCode -eq 200) {
                        Write-Success "Web interface is accessible"
                    }
                } catch {
                    Write-Warning "Web interface not yet accessible (may still be starting)"
                }
            }
        } else {
            Write-Warning "Service not found - installation may have failed"
            return $false
        }
    } catch {
        Write-Warning "Cannot check service status: $_"
    }

    Write-Success "Installation verification completed"
    return $true
}

function Show-Completion {
    param([string]$InstallPath)

    Write-Host ""
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "Installation Complete!" -ForegroundColor Green
    Write-Host "================================================" -ForegroundColor Green
    Write-Host ""
    Write-Success "Claude Code Log Viewer has been installed successfully"
    Write-Host ""
    Write-Host "Access Information:" -ForegroundColor Cyan
    Write-Host "  URL: http://localhost:8001"
    Write-Host "  Installation: $InstallPath"
    Write-Host ""
    Write-Host "Service Management:" -ForegroundColor Cyan
    Write-Host "  PowerShell: .\src\shared\windows_service_manager.ps1 [command]"
    Write-Host "  Commands: start, stop, restart, status, logs, enable, disable"
    Write-Host ""
    Write-Host "Quick Commands:" -ForegroundColor Cyan
    Write-Host "  Check status: .\src\shared\windows_service_manager.ps1 status"
    Write-Host "  View logs:   .\src\shared\windows_service_manager.ps1 logs"
    Write-Host "  Restart:     .\src\shared\windows_service_manager.ps1 restart"
    Write-Host ""
    Write-Host "Alternative Commands (PowerShell):" -ForegroundColor Gray
    Write-Host "  Start Service:   Start-Service ClaudeLogViewer"
    Write-Host "  Stop Service:    Stop-Service ClaudeLogViewer"
    Write-Host "  Check Status:    Get-Service ClaudeLogViewer"
    Write-Host "  View Logs:       Get-Content $InstallPath\logs\stderr.log"
    Write-Host ""
    Write-Warning "Note: The service will start automatically when Windows starts"
    Write-Host ""
}

# Main execution
if ($Help) {
    Show-Help
}

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "Claude Code Log Viewer - Windows Installer" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

# System checks
Write-Info "Checking system requirements..."
Write-Host ""

Test-WindowsVersion
Test-PowerShellVersion
Test-ExecutionPolicy

# Get script directory
$scriptDir = Get-ScriptDirectory

# Check dependencies
$pythonPath = Find-Python
$nssmPath = Test-NSSM
Test-ClaudeData

# Confirmation
if (-not $Force) {
    Write-Host ""
    Write-Warning "This will install Claude Code Log Viewer as a Windows Service"
    Write-Host "The service will:"
    Write-Host "  • Install to: $InstallPath"
    Write-Host "  • Start automatically with Windows"
    Write-Host "  • Run in the background"
    Write-Host "  • Be accessible at http://localhost:8001"
    Write-Host ""
    $confirm = Read-Host "Do you want to continue? (y/N)"
    if ($confirm -ne 'y' -and $confirm -ne 'Y') {
        Write-Info "Installation cancelled"
        exit 0
    }
}

# Installation steps
Write-Host ""
Write-Info "Starting installation..."
Write-Host ""

try {
    Copy-ApplicationFiles -SourceDir $scriptDir -TargetDir $InstallPath
    Set-FilePermissions -InstallPath $InstallPath

    if (Install-WindowsService -InstallPath $InstallPath -PythonPath $pythonPath -NSSMPath $nssmPath) {
        if (Verify-Installation -InstallPath $InstallPath) {
            Show-Completion -InstallPath $InstallPath
        } else {
            Write-Error "Installation verification failed"
            exit 1
        }
    } else {
        Write-Error "Service installation failed"
        exit 1
    }
} catch {
    Write-Error "Installation failed: $_"
    Write-Info "Please check the error message above and try again"
    exit 1
}