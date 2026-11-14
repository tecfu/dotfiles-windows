#Requires AutoHotkey v2.0
#SingleInstance Force
SetWorkingDir A_ScriptDir  ; Ensures a consistent starting directory.
SetKeyDelay 30, 30 ; Add a small delay, might help with reliability

; Switch virtual desktops without moving the focused window.
^!Left::Send "^#{Left}"
^!Right::Send "^#{Right}"

; Move the focused window and follow it to the adjacent virtual desktop.
^+Left::MoveActiveWindowToDesktop(3)
^+Right::MoveActiveWindowToDesktop(4)

MoveActiveWindowToDesktop(direction) {
    Critical
    if !hwnd := WinExist("A")
        return
    ; Dialogs/popups have no view of their own; move their top-level owner instead.
    if root := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 3, "Ptr") ; GA_ROOTOWNER
        hwnd := root

    ; After sleep or long uptime the shell's view cache can go stale and the move
    ; fails, so refresh it and retry before giving up.
    Loop 3 {
        result := TryMoveWindowToAdjacentDesktop(hwnd, direction, A_Index > 1)
        if result = 0
            break
        if result = 0x80028CA1 ; No adjacent desktop at this edge (TYPE_E_OUTOFBOUNDS).
            return
        Sleep 100
    }
    if result != 0
        throw OSError(result, , "MoveViewToDesktop")
    WinActivate hwnd
    WinWaitActive hwnd, , 2
}

TryMoveWindowToAdjacentDesktop(hwnd, direction, refresh) {
    ; Windows 11 24H2+ shell interfaces: move the application view, not its styles.
    shell := ComObject("{C2F03A33-21F5-47FA-B4BB-156362A2F239}",
        "{6D5140C1-7436-11CE-8034-00AA006009FA}")
    desktops := ComObjQuery(shell, "{C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B}",
        "{53F5CA0B-158F-4124-900C-057158060B27}")
    views := ComObjQuery(shell, "{1841C6D7-4F9D-42C0-AF41-8747538F10E5}",
        "{1841C6D7-4F9D-42C0-AF41-8747538F10E5}")

    current := target := view := 0
    try {
        if refresh
            ComCall(11, views, "UInt") ; RefreshCollection
        if result := ComCall(6, desktops, "Ptr*", &current, "UInt") ; GetCurrentDesktop
            return result
        if result := ComCall(8, desktops, "Ptr", current, "Int", direction, "Ptr*", &target, "UInt") ; GetAdjacentDesktop
            return result
        if result := ComCall(6, views, "Ptr", hwnd, "Ptr*", &view, "UInt") ; GetViewForHwnd
            return result
        if result := ComCall(4, desktops, "Ptr", view, "Ptr", target, "UInt") ; MoveViewToDesktop
            return result
        return ComCall(9, desktops, "Ptr", target, "UInt") ; SwitchDesktop
    } finally {
        for pointer in [view, target, current] {
            if pointer
                ObjRelease(pointer)
        }
    }
}
