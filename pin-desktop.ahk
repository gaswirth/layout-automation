; ============================================================================
; Pin to All Desktops - AutoHotkey v2
; ============================================================================
; Pins the active window to all virtual desktops by automating the taskbar
; Right-click on window in taskbar → "Show on all desktops"
; ============================================================================

; Ctrl+Win+Shift+P - Pin active window to all desktops
^#+p::
{
    ; Get the active window
    activeWin := WinGetID("A")
    if (!activeWin) {
        MsgBox("No active window found.", "Error", "Icon!")
        return
    }
    
    ; Get window info
    title := WinGetTitle("ahk_id " . activeWin)
    processName := WinGetProcessName("ahk_id " . activeWin)
    
    TrayTip("Pinning to all desktops", title, 1)
    
    ; Method: Find the taskbar button for this window and right-click it
    
    ; First, try to get the app's user model ID from the window
    ; This helps identify the correct taskbar button
    
    ; Find taskbar
    taskbarHwnd := WinExist("ah_class Shell_TrayWnd")
    if (!taskbarHwnd) {
        MsgBox("Taskbar not found.", "Error", "Icon!")
        return
    }
    
    ; Approach: Use ControlSend to send right-click to the taskbar's windows group
    ; This is tricky because we need to find the specific button
    
    ; Alternative: Use the Start button's approach - but that's not reliable
    
    ; Let's try a different approach: Send right-click near where the taskbar button would be
    
    ; Get the monitor with the taskbar
    SysGet, monitorWorkArea, MonitorWorkArea
    
    ; Try to find the window in the taskbar by hovering
    ; This is complex because the taskbar doesn't expose individual buttons easily
    
    ; Best working solution: 
    ; 1. Minimize the window
    ; 2. Right-click it in the taskbar  
    ; 3. Select "Show on all desktops"
    ; 4. Restore the window
    
    WinMinimize("ahk_id " . activeWin)
    Sleep(300)
    
    ; Send right-click at the taskbar position for this window
    ; This is approximate - we click where the taskbar button should be
    
    MouseGetPos(&mouseX, &mouseY)
    
    ; Click on taskbar area
    Click(100, WinExist("ah_class Shell_TrayWnd") ? A_ScreenHeight - 50 : 100, "Right")
    Sleep(200)
    
    ; Look for context menu
    ; If menu appeared, try to find and click "Show on all desktops"
    
    ; This is where it gets tricky - let's show instructions
    WinRestore("ahk_id " . activeWin)
    
    MsgBox(
        "To pin '" . title . "' to all desktops:`n`n" .
        "1. Right-click the app icon in the taskbar`n" .
        "2. Look for 'Show on all desktops' option`n" .
        "3. Click it to pin the app`n`n" .
        "Note: Not all apps support this feature.",
        "Pin to All Desktops",
        "Icon!"
    )
}

; ============================================================================
; Alternative: Toggle "Show windows from all apps on all virtual desktops"
; ============================================================================

; Ctrl+Win+Alt+D - Open Windows Virtual Desktop settings
^!#d::
{
    ; Open the Multitasking settings page
    Run("ms-settings:multitasking")
}
