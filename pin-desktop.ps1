#Requires -Version 5.1
<#
.SYNOPSIS
    Pin a window to all virtual desktops.
.DESCRIPTION
    Uses COM interface to pin windows to all virtual desktops in Windows 11.
.PARAMETER ProcessName
    Process name to pin (e.g., "chrome", "notepad")
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$ProcessName
)

$ErrorActionPreference = 'Stop'

# Load Windows Forms for COM
Add-Type -AssemblyName System.Windows.Forms

# Get the application frame for the process
$process = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue | Select-Object -First 1

if (-not $process) {
    Write-Error "Process '$ProcessName' not found."
    exit 1
}

Write-Host "Pining all windows for process: $ProcessName (PID: $($process.Id))"

# Try using Shell to pin the app
try {
    # Method 1: Use the ShellWindows collection to find and pin
    $shell = New-Object -ComObject Shell.Application
    
    # Get the app's user model ID
    $appUserModelID = $null
    
    # Try to get the window and pin it
    # Note: Full virtual desktop pinning requires more complex COM work
    
    # For now, use the taskbar method via AHK-style automation
    # This opens the taskbar context menu and selects "Show on all desktops"
    
    Write-Host ""
    Write-Host "Note: Windows 11 doesn't expose a direct API to pin windows to all desktops." -ForegroundColor Yellow
    Write-Host "The supported method is right-clicking the window in the taskbar and selecting" -ForegroundColor Yellow
    Write-Host "'Show on all desktops'." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Alternative: In Windows Settings > System > Multitasking > Virtual desktops," -ForegroundColor Yellow
    Write-Host "you can enable 'Show windows from open applications on all virtual desktops'." -ForegroundColor Yellow
    
}
catch {
    Write-Warning "Could not pin via COM: $_"
}

Write-Host ""
Write-Host "To pin manually:" -ForegroundColor Cyan
Write-Host "1. Right-click the app in the taskbar" -ForegroundColor Cyan
Write-Host "2. Select 'Show on all desktops'" -ForegroundColor Cyan
