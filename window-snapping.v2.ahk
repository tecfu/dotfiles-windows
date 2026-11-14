#Requires AutoHotkey v2.0
; AutoHotkey v2 Script for Window Tiling and Maximize
#Warn  ; Enable warnings for potential issues

; Snap window to the top left quarter of the screen
^!u::SnapActiveWindow(0, 0, 1/2, 1/2)

; Snap window to the bottom left quarter of the screen
^!n::SnapActiveWindow(0, 1/2, 1/2, 1/2)

; Snap window to the left half of the screen
^!j::SnapActiveWindow(0, 0, 1/2, 1)

; Snap window to the top right quarter of the screen
^!o::SnapActiveWindow(1/2, 0, 1/2, 1/2)

; Snap window to the bottom right quarter of the screen
^!.::SnapActiveWindow(1/2, 1/2, 1/2, 1/2)

; Snap window to the right half of the screen
^!l::SnapActiveWindow(1/2, 0, 1/2, 1)

; Maximize the currently focused window with CTRL+ALT+M
^!m::
{
  if hwnd := GetTargetWindow()
    WinMaximize(hwnd)
}

; Move/resize the target window to a fraction of the work area.
SnapActiveWindow(x, y, w, h)
{
  if !hwnd := GetTargetWindow()
    return
  WinRestore(hwnd)  ; Restore window if maximized/minimized before moving
  MonitorWorkArea := GetMonitorWorkArea()
  WorkWidth := MonitorWorkArea.Right - MonitorWorkArea.Left
  WorkHeight := MonitorWorkArea.Bottom - MonitorWorkArea.Top
  WinMove(MonitorWorkArea.Left + WorkWidth * x, MonitorWorkArea.Top + WorkHeight * y,
    WorkWidth * w, WorkHeight * h, hwnd)
}

; The active window, or, when nothing is focused (common right after switching
; virtual desktops), the topmost visible app window on the current desktop.
GetTargetWindow()
{
  if (hwnd := WinExist("A")) && IsAppWindow(hwnd)
    return hwnd
  for hwnd in WinGetList()
  {
    if IsAppWindow(hwnd)
    {
      WinActivate(hwnd)
      return hwnd
    }
  }
  return 0
}

IsAppWindow(hwnd)
{
  static WS_CAPTION := 0xC00000, WS_EX_TOOLWINDOW := 0x80, DWMWA_CLOAKED := 14
  try
  {
    if WinGetClass(hwnd) ~= "^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd)$"
      return false
    if !(WinGetStyle(hwnd) & WS_CAPTION) || (WinGetExStyle(hwnd) & WS_EX_TOOLWINDOW)
      return false
    if WinGetMinMax(hwnd) = -1
      return false
  }
  catch
    return false
  ; Windows on other virtual desktops are cloaked.
  cloaked := 0
  DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", DWMWA_CLOAKED, "UInt*", &cloaked, "UInt", 4)
  return !cloaked
}
; Helper function to get monitor work area
GetMonitorWorkArea()
{
  MonitorWorkArea := {}
  MonitorGet(MonitorGetPrimary(), &Left, &Top, &Right, &Bottom)
  MonitorGetWorkArea(MonitorGetPrimary(), &WorkLeft, &WorkTop, &WorkRight, &WorkBottom)
  MonitorWorkArea.Left := WorkLeft
  MonitorWorkArea.Top := WorkTop
  MonitorWorkArea.Right := WorkRight  
  MonitorWorkArea.Bottom := WorkBottom
  Return MonitorWorkArea
}

; === Explanation ===
; ^ = Ctrl key modifier
; ! = Alt key modifier
; # = Win key modifier
; A = Active Window identifier
; WinRestore("A") = Restores the active window if it's maximized or minimized
; GetMonitorWorkArea() = Helper function that returns usable screen dimensions
; WorkWidth/WorkHeight = Calculated usable width/height
; WinMove(X, Y, Width, Height, WinTitle) = Moves/Resizes a window
; WinMaximize(WinTitle) = Maximizes a window (respects work area)
; / = Division (v2 uses real division, not integer division)
