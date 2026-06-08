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
