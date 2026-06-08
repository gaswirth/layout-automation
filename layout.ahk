; ============================================================================
; Workspace Layout Automation - AutoHotkey v2
; ============================================================================
; Ctrl+Win+L         : Reset layout (reposition existing windows)
; Ctrl+Win+Shift+L   : Launch layout (start applications and position)
; ============================================================================

#Requires AutoHotkey v2.0+
#SingleInstance Force

; Script directory for relative paths
scriptDir := A_ScriptDir

; Path to PowerShell scripts
resetScript := scriptDir . "\reset-layout.ps1"
launchScript := scriptDir . "\launch-layout.ps1"

; ============================================================================
; HOTKEYS
; ============================================================================

; Ctrl+Win+L - Reset Layout (reposition only)
^#l:: {
    if (!FileExist(resetScript)) {
        MsgBox("reset-layout.ps1 not found!`n`nPath: " . resetScript, "Error", "Icon!")
        return
    }
    
    TrayTip("Running reset-layout.ps1", "Workspace Layout", 1)
    
    Run('powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "' . resetScript . '"', scriptDir)
}

; Ctrl+Win+P - Pin active window to all virtual desktops
^#p:: {
    ; Get the active window
    activeWin := WinGetID("A")
    if (!activeWin) {
        MsgBox("No active window found.", "Error", "Icon!")
        return
    }
    
    ; Get window title for identification
    title := WinGetTitle("ahk_id " . activeWin)
    processName := WinGetProcessName("ahk_id " . activeWin)
    
    TrayTip("Pinning to all desktops", title, 1)
    
    ; Bring window to front and get its position for taskbar
    WinActivate("ahk_id " . activeWin)
    Sleep(100)
    
    ; Get taskbar button for this window
    ; This uses UI automation to right-click the taskbar button
    
    ; Method: Right-click on the window in taskbar
    ; First, find the taskbar and then the button
    
    ; Get the process name to find its taskbar button
    ; Note: This is a best-effort automation - may not work for all apps
    
    ; Simplified approach: Send Alt+Space to open system menu, then try to find option
    ; Actually, the "Show on all desktops" is ONLY available via taskbar right-click
    
    ; Let's use a more direct approach: Get the HWND and try to access virtual desktop
    ; Unfortunately, there's no direct API, so we simulate the taskbar interaction
    
    ; Find taskbar
    taskbar := WinGetID("ah_class Shell_TrayWnd")
    if (!taskbar) {
        MsgBox("Could not find taskbar.", "Error", "Icon!")
        return
    }
    
    ; This is tricky - the taskbar doesn't give us easy access to the window's button
    ; Best approach: Use the window's title to search in the taskbar's windows list
    
    ; For now, show a message explaining manual steps
    MsgBox(
        "To pin '" . title . "' to all desktops:`n`n" .
        "1. Right-click the window in the taskbar`n" .
        "2. Select 'Show on all desktops'`n`n`n" .
        "Note: Windows 11 doesn't have a programmatic API for this.",
        "Pin to All Desktops",
        "Icon!"
    )
}

; Ctrl+Win+Shift+L - Launch Layout (start and position)
^#+l:: {
    if (!FileExist(launchScript)) {
        MsgBox("launch-layout.ps1 not found!`n`nPath: " . launchScript, "Error", "Icon!")
        return
    }
    
    TrayTip("Running launch-layout.ps1", "Workspace Layout", 1)
    
    Run('powershell.exe -ExecutionPolicy Bypass -WindowStyle Hidden -File "' . launchScript . '"', scriptDir)
}

; ============================================================================
; TRAY MENU
; ============================================================================

A_TrayMenu.Delete()
A_TrayMenu.Add("Reset Layout (Ctrl+Win+L)", (*) => Send("^#l"))
A_TrayMenu.Add("Launch Layout (Ctrl+Win+Shift+L)", (*) => Send("^#+l"))
A_TrayMenu.Add()
A_TrayMenu.Add("Edit reset-layout.ps1", EditReset)
A_TrayMenu.Add("Edit launch-layout.ps1", EditLaunch)
A_TrayMenu.Add()
A_TrayMenu.Add("Reload", (*) => Reload())
A_TrayMenu.Add("Exit", (*) => ExitApp())

EditReset(*) {
    if (FileExist(resetScript)) {
        Run('notepad.exe "' . resetScript . '"')
    }
}

EditLaunch(*) {
    if (FileExist(launchScript)) {
        Run('notepad.exe "' . launchScript . '"')
    }
}

; Startup notification
TrayTip("Workspace layout hotkeys active", "Ctrl+Win+L to reset, Ctrl+Win+Shift+L to launch", 3)
