#Requires -Version 5.1
<#
.SYNOPSIS
    Reset workspace layout by repositioning existing windows.
.DESCRIPTION
    Repositions currently running applications according to saved layout.
    Does not launch applications. For mid-session layout correction.
.PARAMETER Monitor
    Target monitor: 0, 1, or All (default: All)
#>
[CmdletBinding()]
param(
    [ValidateSet('0', '1', 'All')]
    [string]$Monitor = 'All'
)

$ErrorActionPreference = 'Stop'

# ============================================================================
# CONFIGURATION - Must match launch-layout.ps1
# ============================================================================
# Scanned monitors: [List your monitors here]
# Example: \\.\DISPLAY1 (2560x1440), \\.\DISPLAY2 (1920x1080)

$LayoutConfig = @(
    # Monitor 0 - Primary Display
    @{ Monitor = '\\.\DISPLAY1'; Exe = 'C:\Program Files\Google\Chrome\Application\chrome.exe'; X = 0; Y = 0; W = 1280; H = 720 }
    @{ Monitor = '\\.\DISPLAY1'; Exe = 'C:\Windows\System32\notepad.exe'; X = 1280; Y = 0; W = 1280; H = 720 }
    
    # Monitor 1 - Secondary Display
    # @{ Monitor = '\\.\DISPLAY2'; Exe = 'C:\Program Files\...\app.exe'; X = 2560; Y = 0; W = 1920; H = 1080 }
    
    # Add your layout entries here from Step 1 output
)

# ============================================================================
# P/INVOKE DEFINITIONS
# ============================================================================

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    
    public struct RECT {
        public int Left, Top, Right, Bottom;
    }
    
    public class WinAPI {
        [DllImport("user32.dll")]
        public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
        
        [DllImport("user32.dll")]
        public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
        
        [DllImport("user32.dll")]
        public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
        
        [DllImport("user32.dll")]
        public static extern bool SetForegroundWindow(IntPtr hWnd);
    }
"@

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format 'HH:mm:ss.fff'
    Write-Host "[$timestamp] $Message"
}

function Get-MonitorIndex {
    param([string]$MonitorName)
    
    Add-Type -AssemblyName System.Windows.Forms
    $monitors = [System.Windows.Forms.Screen]::AllScreens
    for ($i = 0; $i -lt $monitors.Count; $i++) {
        if ($monitors[$i].DeviceName -eq $MonitorName) {
            return $i
        }
    }
    return -1
}

# ============================================================================
# MAIN LOGIC
# ============================================================================

Write-Log "=== Reset Layout Script Started ==="
Write-Log "Monitor filter: $Monitor"
Write-Log ""

# Filter config based on monitor parameter
$filteredConfig = $LayoutConfig | Where-Object {
    if ($Monitor -eq 'All') {
        return $true
    }
    $monitorIndex = Get-MonitorIndex -MonitorName $_.Monitor
    return ($monitorIndex -eq [int]$Monitor)
}

if ($filteredConfig.Count -eq 0) {
    Write-Warning "No layout entries matched monitor filter: $Monitor"
    exit 0
}

Write-Log "Processing $($filteredConfig.Count) layout entries"
Write-Log ""

$movedCount = 0
$skippedCount = 0

foreach ($entry in $filteredConfig) {
    $exeName = [System.IO.Path]::GetFileNameWithoutExtension($entry.Exe)
    
    # Find running process with main window
    $process = Get-Process -Name $exeName -ErrorAction SilentlyContinue | 
        Where-Object { $_.MainWindowHandle -ne 0 } | 
        Select-Object -First 1
    
    if (-not $process) {
        Write-Log "Not running: $exeName"
        $skippedCount++
        continue
    }
    
    $handle = $process.MainWindowHandle
    Write-Log "Repositioning: $exeName (PID $($process.Id))"
    Write-Log "  Target: X=$($entry.X), Y=$($entry.Y), W=$($entry.W), H=$($entry.H)"
    
    # Restore window if minimized
    [WinAPI]::ShowWindow($handle, 9) | Out-Null
    Start-Sleep -Milliseconds 50
    
    # Bring to foreground
    [WinAPI]::SetForegroundWindow($handle) | Out-Null
    Start-Sleep -Milliseconds 50
    
    # Move window
    $result = [WinAPI]::MoveWindow($handle, $entry.X, $entry.Y, $entry.W, $entry.H, $true)
    
    if ($result) {
        Write-Log "  Success"
        $movedCount++
    }
    else {
        Write-Warning "  Failed to move window"
        $skippedCount++
    }
    
    Start-Sleep -Milliseconds 50
}

Write-Log ""
Write-Log "=== Summary ==="
Write-Log "Moved: $movedCount"
Write-Log "Skipped: $skippedCount"
Write-Log "=== Reset Layout Script Completed ==="
