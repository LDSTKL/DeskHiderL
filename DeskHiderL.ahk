
#SingleInstance, Force
#Persistent
SetWinDelay, -1

; ==============================
; 系统托盘菜单
; ==============================
Menu, Tray, NoStandard
Menu, Tray, Add, Exit, QuitScript
Menu, Tray, Tip, DeskHider

; 初始化状态
DesktopIconsIsShow := 1
TaskbarIsShow := 1

; ==============================
; 双击桌面检测
; ==============================
#If IsDesktopUnderMouse()

~LButton::
    LButton_presses++

    if (LButton_presses = 2)
    {
        if (!IsObject(GetDesktopIconUnderMouse()) or DesktopIconsIsShow = 0)
        {
            ; 同步切换桌面图标和任务栏
            DesktopIconsIsShow := HideOrShowDesktopIcons()
            TaskbarIsShow := HideOrShowTaskbar()
        }
    }

    SetTimer, KeyLButton, -300
return

KeyLButton:
    LButton_presses := 0
return

; 判断鼠标是否位于桌面
IsDesktopUnderMouse()
{
    MouseGetPos, , , OutputVarWin
    WinGetClass, OutputVarClass, % "ahk_id" OutputVarWin

    if (OutputVarClass = "WorkerW" or OutputVarClass = "Progman")
        return 1
    else
        return 0
}

; ==============================
; 隐藏或恢复桌面图标
; ==============================
HideOrShowDesktopIcons()
{
    ControlGet, OutputVarHwnd, Hwnd,, SysListView321, ahk_class WorkerW

    if (OutputVarHwnd = "")
        ControlGet, OutputVarHwnd, Hwnd,, SysListView321, ahk_class Progman

    if (!OutputVarHwnd)
        return 1

    if (DllCall("IsWindowVisible", "Ptr", OutputVarHwnd))
    {
        DllCall("ShowWindow", "Ptr", OutputVarHwnd, "Int", 0)
        return 0
    }
    else
    {
        DllCall("ShowWindow", "Ptr", OutputVarHwnd, "Int", 5)
        return 1
    }
}

; ==============================
; 隐藏或恢复 Windows 任务栏
; ==============================
HideOrShowTaskbar()
{
    hTaskbar := DllCall("FindWindow", "Str", "Shell_TrayWnd", "Ptr", 0, "Ptr")

    if (!hTaskbar)
        return 1

    if (DllCall("IsWindowVisible", "Ptr", hTaskbar))
    {
        DllCall("ShowWindow", "Ptr", hTaskbar, "Int", 0)
        return 0
    }
    else
    {
        DllCall("ShowWindow", "Ptr", hTaskbar, "Int", 5)
        return 1
    }
}

#If

; ==============================
; 获取鼠标下的桌面图标
; ==============================
GetDesktopIconUnderMouse()
{
    static MEM_COMMIT := 0x1000, MEM_RELEASE := 0x8000, PAGE_ReadWRITE := 0x04
        , PROCESS_VM_OPERATION := 0x0008, PROCESS_VM_READ := 0x0010
        , LVM_GETITEMCOUNT := 0x1004, LVM_GETITEMRECT := 0x100E

    Icon := ""

    MouseGetPos, x, y, hwnd

    if not (hwnd = WinExist("ahk_class Progman") || hwnd = WinExist("ahk_class WorkerW"))
        return

    ControlGet, hwnd, HWND,, SysListView321

    if not WinExist("ahk_id" hwnd)
        return

    WinGet, pid, PID

    if (hProcess := DllCall("OpenProcess", "UInt", PROCESS_VM_OPERATION|PROCESS_VM_READ, "Int", false, "UInt", pid))
    {
        VarSetCapacity(iCoord, 16)

        SendMessage, %LVM_GETITEMCOUNT%, 0, 0

        loop, %ErrorLevel%
        {
            pItemCoord := DllCall("VirtualAllocEx", "Ptr", hProcess, "Ptr", 0, "UInt", 16, "UInt", MEM_COMMIT, "UInt", PAGE_ReadWRITE)

            SendMessage, %LVM_GETITEMRECT%, % A_Index-1, %pItemCoord%

            DllCall("ReadProcessMemory", "Ptr", hProcess, "Ptr", pItemCoord, "Ptr", &iCoord, "UInt", 16, "UInt", 0)

            DllCall("VirtualFreeEx", "Ptr", hProcess, "Ptr", pItemCoord, "UInt", 0, "UInt", MEM_RELEASE)

            left   := NumGet(iCoord, 0, "Int")
            top    := NumGet(iCoord, 4, "Int")
            Right  := NumGet(iCoord, 8, "Int")
            bottom := NumGet(iCoord, 12, "Int")

            if (left < x and x < Right and top < y and y < bottom)
            {
                ControlGet, list, List

                RegExMatch(StrSplit(list, "`n")[A_Index], "O)(.*)\t(.*)\t(.*)\t(.*)", Match)

                Icon := {left:left, top:top, Right:Right, bottom:bottom
                    , name:Match[1], size:Match[2], type:Match[3]
                    , date:RegExReplace(Match[4], A_IsUnicode ? "[\x{200E}-\x{200F}]" : "\?")}

                break
            }
        }

        DllCall("CloseHandle", "Ptr", hProcess)
    }

    return Icon
}

; ==============================
; 退出程序时恢复界面
; ==============================
QuitScript:

    if (DesktopIconsIsShow = 0)
        HideOrShowDesktopIcons()

    if (TaskbarIsShow = 0)
        HideOrShowTaskbar()

    ExitApp

return
