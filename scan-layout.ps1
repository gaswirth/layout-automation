#Requires -Version 5.1
<#
.SYNOPSIS
    Scan current window layout and output configuration.
.DESCRIPTION
    Captures current window positions for use in launch-layout.ps1 and reset-layout.ps1.
    Run this AFTER arranging your ideal FancyZones layout.
#>
[CmdletBinding()]
param()

Add-Type @"
    using System;
    using System.Runtime.InteropServices;
    public struct RECT { public int Left, Top, Right, Bottom; }
    public class WinAPI {
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
    }
"@

Add-Type -AssemblyName System.Windows.Forms

$monitors = [System.Windows.Forms.Screen]::AllScreens | ForEach-Object -Begin { $i = 0 } -Process {
    [PSCustomObject]@{ Index = $i++; Name = $_.DeviceName; Bounds = $_.Bounds }
}

Write-Host "=== MONITORS ===" -ForegroundColor Cyan
$monitors | ForEach-Object { 
    Write-Host "  [$($_.Index)] $($_.Name) $($_.Bounds.Width)x$($_.Bounds.Height) at ($($_.Bounds.X),$($_.Bounds.Y))" 
}
Write-Host "  [A] All"
Write-Host ""

$choice = Read-Host "Select monitor (or A for all)"

$selected = if ($choice -match '^[Aa]$') { $monitors }
            else { $monitors | Where-Object { $_.Index -eq [int]$choice } }

if (-not $selected) { 
    Write-Error "Invalid selection." 
    exit 1 
}

Write-Host ""
Write-Host "=== SCANNING WINDOWS ===" -ForegroundColor Cyan
Write-Host ""

$windows = Get-Process | Where-Object { 
    $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" 
} | ForEach-Object {
    $r = New-Object RECT
    [WinAPI]::GetWindowRect($_.MainWindowHandle, [ref]$r) | Out-Null
    
    $w = $r.Right - $r.Left
    $h = $r.Bottom - $r.Top
    $centerX = $r.Left + ($w / 2)
    $centerY = $r.Top + ($h / 2)
    
    # Find monitor based on window center point (catches multi-zone windows)
    $mon = $selected | Where-Object {
        $centerX -ge $_.Bounds.X -and $centerX -lt ($_.Bounds.X + $_.Bounds.Width) -and
        $centerY -ge $_.Bounds.Y -and $centerY -lt ($_.Bounds.Y + $_.Bounds.Height)
    }
    
    # Fallback: check if window intersects with any monitor
    if (-not $mon) {
        $mon = $selected | Where-Object {
            $r.Left -lt ($_.Bounds.X + $_.Bounds.Width) -and
            $r.Right -gt $_.Bounds.X -and
            $r.Top -lt ($_.Bounds.Y + $_.Bounds.Height) -and
            $r.Bottom -gt $_.Bounds.Y
        } | Select-Object -First 1
    }
    
    if ($mon) {
        [PSCustomObject]@{
            Monitor = $mon.Name
            Process = $_.ProcessName
            Exe = $_.Path
            X = $r.Left
            Y = $r.Top
            W = $w
            H = $h
        }
    }
}

# Display as table
$windows | Format-Table -AutoSize

# Output config block
Write-Host ""
Write-Host "=== CONFIG BLOCK (copy to launch-layout.ps1 and reset-layout.ps1) ===" -ForegroundColor Cyan
Write-Host ""

Write-Host '$LayoutConfig = @('

foreach ($w in $windows) {
    $exeEscaped = $w.Exe -replace "'", "''"
    Write-Host "    @{ Monitor = '$($w.Monitor)'; Exe = '$exeEscaped'; X = $($w.X); Y = $($w.Y); W = $($w.W); H = $($w.H) }"
}

Write-Host ')'

Write-Host ""
Write-Host "Scan complete!" -ForegroundColor Green