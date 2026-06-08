#Requires -Version 5.1
<#
.SYNOPSIS
    Launch and position workspace applications on startup.
.DESCRIPTION
    Launches configured applications (if not running) and positions them according to
    saved layout. Waits for FancyZones auto-restore before applying final positioning.
.PARAMETER Monitor
    Target monitor: 0, 1, or All (default: All)
.PARAMETER Force
    Force repositioning even if process is already running
#>
[CmdletBinding()]
param(
    [ValidateSet('0', '1', 'All')]
    [string]$Monitor = 'All',
    
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

# ============================================================================
# CONFIGURATION - Populate this with output from Step 1 scan script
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

function Test-WindowInPosition {
    param(
        [IntPtr]$WindowHandle,
        [int]$TargetX,
        [int]$TargetY,
        [int]$TargetW,
        [int]$TargetH,
        [int]$Tolerance = 20
    )
    
    $rect = New-Object RECT
    [WinAPI]::GetWindowRect($WindowHandle, [ref]$rect) | Out-Null
    
    $actualX = $rect.Left
    $actualY = $rect.Top
    $actualW = $rect.Right - $rect.Left
    $actualH = $rect.Bottom - $rect.Top
    
    $xMatch = [Math]::Abs($actualX - $TargetX) -le $Tolerance
    $yMatch = [Math]::Abs($actualY - $TargetY) -le $Tolerance
    $wMatch = [Math]::Abs($actualW - $TargetW) -le $Tolerance
    $hMatch = [Math]::Abs($actualH - $TargetH) -le $Tolerance
    
    return ($xMatch -and $yMatch -and $wMatch -and $hMatch)
}

function Wait-ProcessWindow {
    param(
        [System.Diagnostics.Process]$Process,
        [int]$TimeoutSeconds = 10
    )
    
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    while ($stopwatch.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
        $Process.Refresh()
        if ($Process.MainWindowHandle -ne 0) {
            Write-Log "  Window handle acquired: $($Process.MainWindowHandle)"
            return $Process.MainWindowHandle
        }
        Start-Sleep -Milliseconds 200
    }
    
    Write-Warning "  Timeout waiting for window handle after $TimeoutSeconds seconds"
    return [IntPtr]::Zero
}

# ============================================================================
# MAIN LOGIC
# ============================================================================

Write-Log "=== Launch Layout Script Started ==="
Write-Log "Monitor filter: $Monitor"
Write-Log "Force reposition: $Force"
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

# Track launched and existing processes
$processHandles = @{}

# Phase 1: Launch processes
foreach ($entry in $filteredConfig) {
    $exeName = [System.IO.Path]::GetFileNameWithoutExtension($entry.Exe)
    $existingProcess = Get-Process -Name $exeName -ErrorAction SilentlyContinue | 
        Where-Object { $_.MainWindowHandle -ne 0 } | 
        Select-Object -First 1
    
    if ($existingProcess -and -not $Force) {
        Write-Log "Process already running: $exeName (PID $($existingProcess.Id))"
        $processHandles[$entry.Exe] = $existingProcess.MainWindowHandle
    }
    else {
        if ($existingProcess) {
            Write-Log "Process running but Force specified: $exeName"
            $processHandles[$entry.Exe] = $existingProcess.MainWindowHandle
        }
        else {
            Write-Log "Launching: $($entry.Exe)"
            
            if (-not (Test-Path $entry.Exe)) {
                Write-Warning "  Executable not found: $($entry.Exe)"
                continue
            }
            
            try {
                $process = Start-Process -FilePath $entry.Exe -PassThru
                Write-Log "  Started PID $($process.Id)"
                
                $handle = Wait-ProcessWindow -Process $process -TimeoutSeconds 10
                if ($handle -ne [IntPtr]::Zero) {
                    $processHandles[$entry.Exe] = $handle
                }
                else {
                    Write-Warning "  Could not obtain window handle for $exeName"
                }
            }
            catch {
                Write-Warning "  Failed to launch: $_"
            }
        }
    }
}

Write-Log ""
Write-Log "Waiting 2 seconds for FancyZones auto-restore..."
Start-Sleep -Seconds 2

# Phase 2: Position windows
Write-Log ""
Write-Log "=== Positioning Windows ==="
$movedCount = 0
$skippedCount = 0

foreach ($entry in $filteredConfig) {
    $exeName = [System.IO.Path]::GetFileNameWithoutExtension($entry.Exe)
    
    if (-not $processHandles.ContainsKey($entry.Exe)) {
        Write-Log "Skip: $exeName (no handle)"
        $skippedCount++
        continue
    }
    
    $handle = $processHandles[$entry.Exe]
    
    # Check if already in position
    if (Test-WindowInPosition -WindowHandle $handle -TargetX $entry.X -TargetY $entry.Y -TargetW $entry.W -TargetH $entry.H) {
        Write-Log "Already positioned: $exeName"
        $skippedCount++
        continue
    }
    
    Write-Log "Positioning: $exeName"
    Write-Log "  Target: X=$($entry.X), Y=$($entry.Y), W=$($entry.W), H=$($entry.H)"
    
    # Restore window if minimized
    [WinAPI]::ShowWindow($handle, 9) | Out-Null
    Start-Sleep -Milliseconds 100
    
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
}

Write-Log ""
Write-Log "=== Summary ==="
Write-Log "Moved: $movedCount"
Write-Log "Skipped/Failed: $skippedCount"
Write-Log "=== Launch Layout Script Completed ==="
