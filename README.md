# Windows 11 Workspace Layout Automation

Automate your daily workspace setup with PowerShell 5.1 and AutoHotkey v2, integrating seamlessly with PowerToys FancyZones.

## Features

- **Launch Layout**: Start applications and position them on startup
- **Reset Layout**: Force reposition existing windows mid-session
- **FancyZones Integration**: Respects and enhances FancyZones layouts
- **Multi-Monitor Support**: Per-monitor or all-monitors control
- **Hotkey Driven**: Ctrl+Win+L to reset, Ctrl+Win+Shift+L to launch
- **Idempotent**: Safe to run multiple times

## Files

| File | Purpose |
|------|---------|
| `launch-layout.ps1` | Start-of-day launcher (launches + positions apps) |
| `reset-layout.ps1` | Mid-session reset (repositions existing windows) |
| `layout.ahk` | AutoHotkey v2 hotkey bindings |
| `install.ps1` | One-time setup script |

## Quick Start

### Step 1: Scan Your Current Layout

First, arrange your windows in your ideal FancyZones layout. Then run this interactive script to capture the positions:

```powershell
# Create a scan script
Add-Type @"
  using System;
  using System.Runtime.InteropServices;
  public struct RECT { public int Left, Top, Right, Bottom; }
  public class WinAPI {
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  }
"@
Add-Type -AssemblyName System.Windows.Forms

$monitors = [System.Windows.Forms.Screen]::AllScreens | ForEach-Object -Begin { $i=0 } -Process {
    [PSCustomObject]@{ Index=$i++; Name=$_.DeviceName; Bounds=$_.Bounds }
}

Write-Host "Monitors:"
$monitors | ForEach-Object { Write-Host "  [$($_.Index)] $($_.Name) $($_.Bounds.Width)x$($_.Bounds.Height) at ($($_.Bounds.X),$($_.Bounds.Y))" }
Write-Host "  [A] All"
$choice = Read-Host "Select monitor"

$selected = if ($choice -match '^[Aa]$') { $monitors }
            else { $monitors | Where-Object { $_.Index -eq [int]$choice } }
if (-not $selected) { Write-Error "Invalid."; exit 1 }

Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne "" } | ForEach-Object {
    $r = New-Object RECT
    [WinAPI]::GetWindowRect($_.MainWindowHandle, [ref]$r) | Out-Null
    $mon = $selected | Where-Object {
        $r.Left -ge $_.Bounds.X -and $r.Left -lt ($_.Bounds.X + $_.Bounds.Width) -and
        $r.Top  -ge $_.Bounds.Y -and $r.Top  -lt ($_.Bounds.Y + $_.Bounds.Height)
    }
    if ($mon) {
        [PSCustomObject]@{ Monitor=$mon.Name; Process=$_.ProcessName; Exe=$_.Path; X=$r.Left; Y=$r.Top; W=$r.Right-$r.Left; H=$r.Bottom-$r.Top }
    }
} | Format-Table -AutoSize
```

### Step 2: Configure Your Layout

Copy the output from Step 1 into the `$LayoutConfig` array in both:
- `launch-layout.ps1`
- `reset-layout.ps1`

Example configuration:

```powershell
$LayoutConfig = @(
    # Monitor 0 - Primary Display
    @{ Monitor = '\\.\DISPLAY1'; Exe = 'C:\Program Files\Google\Chrome\Application\chrome.exe'; X = 0; Y = 0; W = 1280; H = 720 }
    @{ Monitor = '\\.\DISPLAY1'; Exe = 'C:\Windows\System32\notepad.exe'; X = 1280; Y = 0; W = 1280; H = 720 }
    
    # Monitor 1 - Secondary Display
    @{ Monitor = '\\.\DISPLAY2'; Exe = 'C:\Program Files\Slack\slack.exe'; X = 2560; Y = 0; W = 1920; H = 1080 }
)
```

### Step 3: Install

Run the installation script:

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

Optional: Add `-CreateShortcut` to create a Desktop shortcut.

The installer will:
- ✅ Copy `layout.ahk` to Startup folder (auto-launch on login)
- ✅ Check for AutoHotkey v2 installation
- ✅ Check for PowerToys running
- ✅ Start the hotkey script

### Step 4: Test

**Reset existing windows:**
```powershell
powershell -ExecutionPolicy Bypass -File reset-layout.ps1
```

Or press: **Ctrl+Win+L**

**Launch and position all apps:**
```powershell
powershell -ExecutionPolicy Bypass -File launch-layout.ps1
```

Or press: **Ctrl+Win+Shift+L**

## Usage

### Hotkeys (when layout.ahk is running)

| Hotkey | Action |
|--------|--------|
| **Ctrl+Win+L** | Reset layout (reposition existing windows) |
| **Ctrl+Win+Shift+L** | Launch layout (start apps and position) |

### Command Line Options

**launch-layout.ps1:**
```powershell
# All monitors (default)
.\launch-layout.ps1

# Primary monitor only
.\launch-layout.ps1 -Monitor 0

# Force reposition even if apps are running
.\launch-layout.ps1 -Force
```

**reset-layout.ps1:**
```powershell
# All monitors (default)
.\reset-layout.ps1

# Secondary monitor only
.\reset-layout.ps1 -Monitor 1
```

## How It Works

### Launch Layout (launch-layout.ps1)

1. **Check Running**: For each configured app, check if already running
2. **Launch**: Start any missing applications
3. **Wait for Handles**: Poll for window handles (10s timeout)
4. **FancyZones Wait**: Wait 2 seconds for FancyZones auto-restore
5. **Smart Reposition**: Only move windows that aren't already in position (±20px tolerance)
6. **Position**: ShowWindow(RESTORE) → MoveWindow

### Reset Layout (reset-layout.ps1)

1. **Find Running**: Locate running processes with windows
2. **Force Reposition**: ShowWindow(RESTORE) → SetForegroundWindow → MoveWindow
3. **Skip Missing**: Logs but doesn't error on missing processes

### Integration with FancyZones

- Scripts work **with** FancyZones, not against it
- Waits for FancyZones auto-restore before positioning
- Uses tolerance checks to avoid fighting FancyZones
- Perfect for apps FancyZones can't remember (UWP apps, etc.)

## Requirements

- ✅ Windows 11 (or Windows 10 with FancyZones)
- ✅ PowerShell 5.1 (built into Windows)
- ✅ [AutoHotkey v2](https://www.autohotkey.com/download/ahk-v2.exe)
- ✅ [PowerToys](https://github.com/microsoft/PowerToys/releases) with FancyZones enabled

## Troubleshooting

### AutoHotkey script won't start
- Verify AutoHotkey v2 is installed: `C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe`
- Right-click `layout.ahk` → Run Script

### Windows aren't positioning correctly
- Check monitor names match in config (run Step 1 scan again)
- Verify executable paths are correct
- Ensure FancyZones is running (part of PowerToys)
- Try increasing the wait time in launch-layout.ps1

### App launches but no window appears
- Some apps take longer to show windows (increase `Wait-ProcessWindow` timeout)
- UWP apps may require different launch methods
- Check Windows Task Manager to confirm process is running

### Hotkeys don't work
- Ensure layout.ahk is running (check system tray)
- Check for hotkey conflicts with other software
- Run layout.ahk manually: right-click → Run Script

## Advanced Configuration

### Per-Monitor Control

Launch or reset specific monitors:

```powershell
# Primary monitor only
.\launch-layout.ps1 -Monitor 0
.\reset-layout.ps1 -Monitor 0

# Secondary monitor only
.\launch-layout.ps1 -Monitor 1
```

### Custom Hotkeys

Edit `layout.ahk` to change hotkeys:

```autohotkey
; Example: Change to Ctrl+Alt+L
^!l:: {
    Run('powershell.exe -ExecutionPolicy Bypass -File "' . resetScript . '"')
}
```

### Startup Options

Modify the Startup folder shortcut to add parameters:

```
Target: "C:\Path\To\AutoHotkey64.exe" "C:\Path\To\layout.ahk"
```

## License

Public domain. Use freely for personal or commercial projects.

## Credits

Built for Windows 11 workspace automation. Integrates with Microsoft PowerToys FancyZones.
