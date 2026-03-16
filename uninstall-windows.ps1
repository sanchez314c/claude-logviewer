# Claude Code Log Viewer - Windows Uninstall Script
# Removes the Windows Service and all application files

param(
    [string]$InstallPath = "$env:USERPROFILE\.claude\cc-logviewer",
    [switch]$Force,
    [switch]$KeepAliases,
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
    Write-Host "Claude Code Log Viewer - Windows Uninstall Script"
    Write-Host ""
    Write-Host "Usage: .\uninstall-windows.ps1 [options]"
    Write-Host ""
    Write-Host "Options:"
    Write-Host "  -InstallPath PATH    Installation directory (default: $env:USERPROFILE\.claude\cc-logviewer)"
    Write-Host "  -Force              Skip confirmation prompts"
    Write-Host "  -KeepAliases        Keep PowerShell aliases"
    Write-Host "  -Help               Show this help message"
    Write-Host ""
    Write-Host "This script will remove:"
    Write-Host "  • The Windows Service"
    Write-Host "  • All application files"
    Write-Host "  • Configuration files"
    Write-Host "  • Log files and temporary data"
    Write-Host "  • PowerShell aliases (unless -KeepAliases is specified)"
    Write-Host ""
    exit 0
}

function Get-ScriptDirectory {
    return Split-Path -Parent $MyInvocation.MyCommand.Path
}

function Test-Installation {
    if (-not (Test-Path $InstallPath)) {
        Write-Warning "Claude Code Log Viewer installation not found"
        Write-Info "Expected location: $InstallPath"
        Write-Info "Installation may have already been removed"
        return $false
    }

    # Check if this looks like a cc-logviewer installation
    $indicatorFiles = @(
        "src\backend\server-daemon.py",
        "src\frontend\index.html",
        "src\shared\windows_service_manager.ps1"
    )

    $found = $false
    foreach ($file in $indicatorFiles) {
        if (Test-Path (Join-Path $InstallPath $file)) {
            $found = $true
            break
        }
    }

    if (-not $found) {
        Write-Warning "Installation directory exists but doesn't contain cc-logviewer files"
        Write-Info "Path: $InstallPath"
        return $false
    }

    return $true
}

function Stop-CCService {
    param([string]$ServiceName = "ClaudeLogViewer")

    Write-Info "Stopping Claude Code Log Viewer service..."

    try {
        $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        if ($service) {
            if ($service.Status -eq "Running") {
                Stop-Service -Name $ServiceName -Force
                Write-Success "Service stopped"

                # Wait for service to fully stop
                $timeout = 10
                $timer = 0
                while ($timer -lt $timeout) {
                    Start-Sleep -Seconds 1
                    $currentStatus = (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue).Status
                    if ($currentStatus -eq "Stopped") {
                        break
                    }
                    $timer++
                }
            } else {
                Write-Info "Service was not running"
            }
        } else {
            Write-Warning "Service not found"
        }
    } catch {
        Write-Warning "Failed to stop service: $_"
    }
}

function Remove-CCService {
    param([string]$ServiceName = "ClaudeLogViewer")

    Write-Info "Removing Claude Code Log Viewer service..."

    # Try NSSM first
    $nssmPath = Get-Command nssm.exe -ErrorAction SilentlyContinue
    if ($nssmPath) {
        try {
            Write-Info "Removing service with NSSM..."
            & $nssmPath remove $ServiceName confirm
            Write-Success "Service removed with NSSM"
        } catch {
            Write-Warning "NSSM removal failed: $_"
        }
    }

    # Fallback to sc.exe
    try {
        Write-Info "Removing service with sc.exe..."
        & sc.exe delete $ServiceName 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Service removed with sc.exe"
        }
    } catch {
        Write-Warning "sc.exe removal failed: $_"
    }

    # Verify removal
    Start-Sleep -Seconds 2
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($service) {
        Write-Error "Failed to remove service - manual removal required"
        Write-Info "Try running in PowerShell as Administrator:"
        Write-Info "  Remove-Service -Name $ServiceName"
        Write-Info "  Or: sc.exe delete $ServiceName"
    } else {
        Write-Success "Service successfully removed"
    }
}

function Kill-Processes {
    Write-Info "Checking for remaining processes..."

    # Kill Python processes related to the viewer
    try {
        $pythonProcesses = Get-Process python -ErrorAction SilentlyContinue | Where-Object {
            $_.ProcessName -eq "python" -and $_.MainWindowTitle -like "*claude*log*viewer*" -or
            $_.CommandLine -like "*server-daemon.py*"
        }

        if ($pythonProcesses) {
            foreach ($proc in $pythonProcesses) {
                try {
                    $proc.Kill()
                    Write-Success "Stopped process: $($proc.ProcessName) (PID: $($proc.Id))"
                } catch {
                    Write-Warning "Failed to stop process $($proc.Id): $_"
                }
            }
        }
    } catch {
        Write-Warning "Error checking Python processes: $_"
    }

    # Check for processes using port 8001
    try {
        $connections = Get-NetTCPConnection -LocalPort 8001 -ErrorAction SilentlyContinue
        if ($connections) {
            foreach ($conn in $connections) {
                if ($conn.State -eq "Listen") {
                    try {
                        $process = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
                        if ($process) {
                            $process.Kill()
                            Write-Success "Stopped process using port 8001: $($process.ProcessName) (PID: $($conn.OwningProcess))"
                        }
                    } catch {
                        Write-Warning "Failed to stop process using port 8001 (PID: $($conn.OwningProcess))"
                    }
                }
            }
        }
    } catch {
        Write-Warning "Error checking port 8001: $_"
    }
}

function Remove-InstallationFiles {
    Write-Info "Removing installation directory..."

    if (Test-Path $InstallPath) {
        try {
            # Remove read-only attribute if set
            Get-ChildItem -Path $InstallPath -Recurse | ForEach-Object {
                if ($_.Attributes -band [System.IO.FileAttributes]::ReadOnly) {
                    $_.Attributes = $_.Attributes -bxor [System.IO.FileAttributes]::ReadOnly
                }
            }

            # Remove the directory
            Remove-Item -Path $InstallPath -Recurse -Force
            Write-Success "Installation directory removed: $InstallPath"
        } catch {
            Write-Error "Failed to remove installation directory: $_"
            Write-Info "Some files may be in use. Try stopping the service and running again."
            Write-Info "You may need to manually remove: $InstallPath"
        }
    } else {
        Write-Warning "Installation directory not found: $InstallPath"
    }
}

function Remove-PowerShellAliases {
    Write-Info "Removing PowerShell aliases (optional)..."

    $profiles = @(
        "$env:USERPROFILE\Documents\PowerShell\Microsoft.PowerShell_profile.ps1",
        "$env:USERPROFILE\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1",
        "$env:USERPROFILE\Documents\PowerShell\Profile.ps1",
        "$env:USERPROFILE\.profile"
    )

    $aliasesToRemove = @("cc-viewer", "cc-logs", "cc-status")
    $removedAny = $false

    foreach ($profile in $profiles) {
        if (Test-Path $profile) {
            Write-Info "Processing profile: $profile"

            # Create backup
            $backupPath = "$profile.backup.$(Get-Date -Format 'yyyyMMdd_HHmmss')"
            Copy-Item -Path $profile -Destination $backupPath

            # Read content
            $content = Get-Content -Path $profile -Raw
            $originalContent = $content

            # Remove aliases
            foreach ($alias in $aliasesToRemove) {
                $pattern = "Set-Alias\s+$alias\s+.*"
                $content = $content -replace "(?m)^.*$pattern.*`r?`n", ""
                $content = $content -replace "(?m)^.*Set-Alias\s+$alias\s+.*$", ""
            }

            # Clean up extra blank lines
            $content = $content -replace "`r`n`r`n`r`n", "`r`n`r`n"

            # Write back if changed
            if ($content -ne $originalContent) {
                Set-Content -Path $profile -Value $content -NoNewline
                Write-Success "Removed aliases from $profile"
                $removedAny = $true
            }
        }
    }

    if ($removedAny) {
        Write-Info "PowerShell aliases removed. Restart PowerShell to see changes."
    } else {
        Write-Info "No aliases found in PowerShell profiles."
    }
}

function Remove-TaskSchedulerEntries {
    Write-Info "Checking for Task Scheduler entries..."

    $taskName = "ClaudeLogViewer"
    try {
        $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
        if ($task) {
            Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
            Write-Success "Removed Task Scheduler entry: $taskName"
        } else {
            Write-Info "No Task Scheduler entries found"
        }
    } catch {
        Write-Info "Task Scheduler not available or no entries found"
    }
}

function Verify-Uninstallation {
    Write-Info "Verifying uninstallation..."

    $issues = 0

    # Check if service still exists
    $service = Get-Service -Name "ClaudeLogViewer" -ErrorAction SilentlyContinue
    if ($service) {
        Write-Error "Windows Service still exists"
        $issues++
    }

    # Check if processes are still running
    try {
        $processes = Get-Process python -ErrorAction SilentlyContinue | Where-Object {
            $_.CommandLine -like "*server-daemon.py*" -or $_.MainWindowTitle -like "*claude*log*viewer*"
        }
        if ($processes) {
            Write-Error "Related processes still running"
            $issues++
        }
    } catch {
        # Ignore errors in process checking
    }

    # Check if port is still in use
    try {
        $connections = Get-NetTCPConnection -LocalPort 8001 -ErrorAction SilentlyContinue
        if ($connections -and $connections.State -contains "Listen") {
            Write-Error "Port 8001 still in use"
            $issues++
        }
    } catch {
        # Ignore errors in port checking
    }

    # Check if installation directory still exists
    if (Test-Path $InstallPath) {
        Write-Error "Installation directory still exists: $InstallPath"
        $issues++
    }

    if ($issues -eq 0) {
        Write-Success "Uninstall verification passed"
        return $true
    } else {
        Write-Error "Uninstall verification failed ($issues issues)"
        return $false
    }
}

function Show-ManualCleanup {
    Write-Info "Manual Cleanup Instructions:"
    Write-Host ""
    Write-Host "If any components remain, you can manually remove them:"
    Write-Host ""
    Write-Host "1. Stop and remove the Windows Service:"
    Write-Host "   Stop-Service ClaudeLogViewer"
    Write-Host "   Remove-Service ClaudeLogViewer"
    Write-Host "   # Or use NSSM: nssm remove ClaudeLogViewer confirm"
    Write-Host "   # Or use sc.exe: sc.exe delete ClaudeLogViewer"
    Write-Host ""
    Write-Host "2. Kill remaining processes:"
    Write-Host "   Get-Process python | Where-Object {\$_.CommandLine -like '*server-daemon.py*'} | Stop-Process -Force"
    Write-Host ""
    Write-Host "3. Remove installation directory:"
    Write-Host "   Remove-Item -Path '$InstallPath' -Recurse -Force"
    Write-Host ""
    Write-Host "4. Remove PowerShell aliases from profiles:"
    Write-Host "   # Edit: ~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
    Write-Host "   # Remove lines starting with: Set-Alias cc-"
    Write-Host ""
}

function Confirm-Uninstall {
    Write-Warning "WARNING: This will completely remove Claude Code Log Viewer!"
    Write-Host ""
    Write-Host "This will uninstall:"
    Write-Host "  • The Windows Service"
    Write-Host "  • All application files"
    Write-Host "  • Configuration files"
    Write-Host "  • Log files and temporary data"
    if (-not $KeepAliases) {
        Write-Host "  • PowerShell aliases"
    }
    Write-Host ""
    Write-Host "Installation directory: $InstallPath"
    Write-Host ""

    if (-not $Force) {
        $confirm = Read-Host "Are you sure you want to continue? (y/N)"
        if ($confirm -ne 'y' -and $confirm -ne 'Y') {
            Write-Info "Uninstall cancelled by user"
            exit 0
        }
    }
}

# Main execution
if ($Help) {
    Show-Help
}

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "Claude Code Log Viewer - Windows Uninstall Script" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

# Check if running from project directory
$scriptDir = Get-ScriptDirectory
$projectIndicator = Join-Path $scriptDir "src\backend\server-daemon.py"
if (Test-Path $projectIndicator) {
    Write-Info "Running from project directory"
    $uninstallMode = "source"
    $projectDir = $scriptDir
} else {
    Write-Info "Running uninstallation"
    $uninstallMode = "installed"
    $projectDir = $InstallPath
}

# Check installation exists
if (-not (Test-Installation)) {
    if ($uninstallMode -eq "source") {
        Write-Info "No installation found to remove, but project files will be cleaned up"
        $projectDir = $scriptDir
    } else {
        exit 1
    }
}

# Get user confirmation
Confirm-Uninstall

Write-Info "Starting uninstall process..."
Write-Host ""

# Execute uninstall steps
Stop-CCService
Remove-CCService
Kill-Processes

if (-not $KeepAliases) {
    Remove-PowerShellAliases
}

Remove-TaskSchedulerEntries

if ($uninstallMode -eq "installed") {
    Remove-InstallationFiles
} else {
    # Remove installation directory if it exists
    if (Test-Path $InstallPath) {
        Remove-InstallationFiles
    }
}

Write-Host ""

# Verify uninstallation
if (Verify-Uninstallation) {
    Write-Host ""
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "Uninstall Complete!" -ForegroundColor Green
    Write-Host "================================================" -ForegroundColor Green
    Write-Host ""
    Write-Success "Claude Code Log Viewer has been successfully uninstalled!"
    Write-Host ""
    Write-Host "What was removed:" -ForegroundColor Cyan
    Write-Host "  • Windows Service and configuration"
    Write-Host "  • Application files and dependencies"
    Write-Host "  • Log files and temporary data"
    if (-not $KeepAliases) {
        Write-Host "  • PowerShell aliases (cc-viewer, cc-logs, cc-status)"
    }
    Write-Host ""
    Write-Host "What was preserved:" -ForegroundColor Cyan
    Write-Host "  • Your Claude Code conversations in ~/.claude/projects/"
    if ($uninstallMode -eq "source") {
        Write-Host "  • Project source files (this directory)"
    }
    Write-Host ""
} else {
    Write-Host ""
    Write-Error "Uninstall completed with issues"
    Write-Host ""
    Show-ManualCleanup
    exit 1
}