#Requires -Version 5.1
<#
.SYNOPSIS
    Install workspace layout automation system.
.DESCRIPTION
    - Copies layout.ahk to Windows Startup folder
    - Checks for AutoHotkey v2 installation
    - Checks for PowerToys running
    - Optionally creates Desktop shortcut
.PARAMETER CreateShortcut
    Create a Desktop shortcut to launch-layout.ps1
#>
[CmdletBinding()]
param(
    [switch]$CreateShortcut
)

$ErrorActionPreference = 'Stop'

function Write-Section {
    param([string]$Title)
    Write-Host "`n=== $Title ===" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

# ============================================================================
# VALIDATION
# ============================================================================

Write-Host "Workspace Layout Automation - Installation" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

$scriptRoot = $PSScriptRoot
$ahkScript = Join-Path $scriptRoot "layout.ahk"
$launchScript = Join-Path $scriptRoot "launch-layout.ps1"
$resetScript = Join-Path $scriptRoot "reset-layout.ps1"

Write-Section "Checking Files"

$allFilesExist = $true

foreach ($file in @("layout.ahk", "launch-layout.ps1", "reset-layout.ps1")) {
    $path = Join-Path $scriptRoot $file
    if (Test-Path $path) {
        Write-Success "$file found"
    }
    else {
        Write-Fail "$file not found"
        $allFilesExist = $false
    }
}

if (-not $allFilesExist) {
    Write-Host "`nInstallation cannot proceed - missing required files." -ForegroundColor Red
    exit 1
}

# ============================================================================
# AUTOHOTKEY CHECK
# ============================================================================

Write-Section "Checking AutoHotkey v2"

$ahkPaths = @(
    "${env:ProgramFiles}\AutoHotkey\v2\AutoHotkey64.exe",
    "${env:ProgramFiles}\AutoHotkey\AutoHotkey64.exe",
    "${env:ProgramFiles(x86)}\AutoHotkey\v2\AutoHotkey64.exe",
    "${env:ProgramFiles(x86)}\AutoHotkey\AutoHotkey64.exe"
)

$ahkFound = $false
foreach ($path in $ahkPaths) {
    if (Test-Path $path) {
        Write-Success "AutoHotkey v2 found: $path"
        $ahkFound = $true
        break
    }
}

if (-not $ahkFound) {
    Write-Fail "AutoHotkey v2 not found"
    Write-Info "Download from: https://www.autohotkey.com/download/ahk-v2.exe"
    Write-Host "`nInstallation will continue, but AutoHotkey must be installed separately." -ForegroundColor Yellow
}

# ============================================================================
# POWERTOYS CHECK
# ============================================================================

Write-Section "Checking PowerToys"

$powertoysProcess = Get-Process -Name "PowerToys*" -ErrorAction SilentlyContinue | Select-Object -First 1

if ($powertoysProcess) {
    Write-Success "PowerToys is running (PID: $($powertoysProcess.Id))"
}
else {
    Write-Fail "PowerToys is not running"
    Write-Info "Install PowerToys from: https://github.com/microsoft/PowerToys/releases"
    Write-Info "Or via winget: winget install Microsoft.PowerToys"
}

# ============================================================================
# STARTUP FOLDER INSTALLATION
# ============================================================================

Write-Section "Installing to Startup"

$startupFolder = [Environment]::GetFolderPath('Startup')
$startupAhk = Join-Path $startupFolder "layout.ahk"

Write-Host "Startup folder: $startupFolder"

if (Test-Path $startupAhk) {
    Write-Info "layout.ahk already exists in Startup folder"
    $overwrite = Read-Host "Overwrite? (y/n)"
    
    if ($overwrite -notmatch '^[Yy]') {
        Write-Info "Skipping Startup installation"
    }
    else {
        Copy-Item -Path $ahkScript -Destination $startupAhk -Force
        Write-Success "Overwritten layout.ahk in Startup folder"
    }
}
else {
    Copy-Item -Path $ahkScript -Destination $startupAhk
    Write-Success "Copied layout.ahk to Startup folder"
}

# ============================================================================
# DESKTOP SHORTCUT (OPTIONAL)
# ============================================================================

if ($CreateShortcut) {
    Write-Section "Creating Desktop Shortcut"
    
    $desktop = [Environment]::GetFolderPath('Desktop')
    $shortcutPath = Join-Path $desktop "Launch Workspace Layout.lnk"
    
    $WshShell = New-Object -ComObject WScript.Shell
    $shortcut = $WshShell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = "powershell.exe"
    $shortcut.Arguments = "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$launchScript`""
    $shortcut.WorkingDirectory = $scriptRoot
    $shortcut.Description = "Launch workspace layout automation"
    $shortcut.IconLocation = "powershell.exe,0"
    $shortcut.Save()
    
    Write-Success "Created Desktop shortcut: $shortcutPath"
}

# ============================================================================
# CONFIGURATION REMINDER
# ============================================================================

Write-Section "Configuration Required"

Write-Host @"

Before using the layout automation:

1. Arrange your windows in your ideal FancyZones layout
2. Run the Step 1 scan script to capture window positions:
   
   powershell -ExecutionPolicy Bypass -File scan-layout.ps1
   
3. Copy the output into the configuration blocks in:
   - launch-layout.ps1
   - reset-layout.ps1

4. Start layout.ahk manually or reboot to enable hotkeys:
   - Ctrl+Win+L         : Reset layout (reposition)
   - Ctrl+Win+Shift+L   : Launch layout (start apps)

"@ -ForegroundColor Yellow

# ============================================================================
# LAUNCH AHK SCRIPT
# ============================================================================

Write-Section "Starting AutoHotkey Script"

if ($ahkFound) {
    $running = Get-Process -Name "AutoHotkey*" -ErrorAction SilentlyContinue | 
        Where-Object { $_.MainWindowTitle -match "layout.ahk" }
    
    if ($running) {
        Write-Info "layout.ahk is already running (PID: $($running.Id))"
    }
    else {
        try {
            Start-Process -FilePath $ahkScript
            Write-Success "Started layout.ahk"
        }
        catch {
            Write-Fail "Could not start layout.ahk: $_"
        }
    }
}
else {
    Write-Info "Skipping AutoHotkey launch (not installed)"
}

Write-Host "`n=== Installation Complete ===" -ForegroundColor Green
Write-Host ""
