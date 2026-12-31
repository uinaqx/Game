Unicode true
Target amd64-unicode
RequestExecutionLevel user
!include "MUI2.nsh"
!include "LogicLib.nsh"
!define APP "零点二秒"
!define VERSION "2.0.0"
!define EXE "ZeroPointTwo.exe"
!define REG "Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeroPointTwo"
Name "${APP}"
Caption "安装《${APP}》"
OutFile "${BUILD}\Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\ZeroPointTwo"
InstallDirRegKey HKCU "${REG}" "InstallLocation"
SetCompressor zlib
SetDateSave on
ShowInstDetails nevershow
ShowUninstDetails nevershow
BrandingText "ZERO POINT TWO     /     Windows x64"
VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductName" "${APP}"
VIAddVersionKey /LANG=2052 "FileDescription" "${APP} · 安装程序"
VIAddVersionKey /LANG=2052 "FileVersion" "${VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "LegalCopyright" "${APP} 2026"
!define MUI_ICON "app.ico"
!define MUI_UNICON "app.ico"
!define MUI_ABORTWARNING
!define MUI_DIRECTORYPAGE_TEXT_TOP "《零点二秒》将安装到以下文件夹，并在开始菜单创建快捷方式。此安装只对当前 Windows 用户生效。"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "《零点二秒》安装完成"
!define MUI_FINISHPAGE_TEXT "默认开启省电画质，游戏帧率上限为 30 FPS。可在设置中独立调整画质和帧率。$\r$\n$\r$\n按 F11 切换全屏。进度自动保存在本机，卸载时保留。"
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "启动《零点二秒》"
!define MUI_FINISHPAGE_SHOWREADME
!define MUI_FINISHPAGE_SHOWREADME_TEXT "创建桌面快捷方式"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopLink
!define MUI_FINISHPAGE_SHOWREADME_NOTCHECKED
!insertmacro MUI_PAGE_FINISH
!define MUI_UNCONFIRMPAGE_TEXT_TOP "将卸载《零点二秒》及其快捷方式。本机的游戏进度、训练纪录与设置会保留。"
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"

Function DesktopLink
    SetOutPath "$INSTDIR"
    CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\${EXE}"
    WriteRegDWORD HKCU "${REG}" "DesktopShortcut" 1
FunctionEnd

Section "安装"
    SetShellVarContext current
    SetOutPath "$INSTDIR"
    SetOverwrite on
    File "${BUILD}\${EXE}"
    File /oname=ZeroPointTwo-Notices.txt "${BUILD}\Notices.txt"
    WriteUninstaller "$INSTDIR\Uninstall-ZeroPointTwo.exe"
    CreateShortcut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\${EXE}"
    WriteRegStr HKCU "${REG}" "DisplayName" "${APP}"
    WriteRegStr HKCU "${REG}" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "${REG}" "DisplayIcon" "$INSTDIR\${EXE}"
    WriteRegStr HKCU "${REG}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${REG}" "UninstallString" '"$INSTDIR\Uninstall-ZeroPointTwo.exe"'
    WriteRegDWORD HKCU "${REG}" "NoModify" 1
    WriteRegDWORD HKCU "${REG}" "NoRepair" 1
    SectionGetSize 0 $0
    IntOp $0 $0 + 275
    WriteRegDWORD HKCU "${REG}" "EstimatedSize" $0
SectionEnd

Section "Uninstall"
    SetShellVarContext current
    ClearErrors
    Delete "$INSTDIR\${EXE}"
    ${If} ${Errors}
        MessageBox MB_OK|MB_ICONEXCLAMATION "请退出《零点二秒》后再卸载。" /SD IDOK
        Abort
    ${EndIf}
    Delete "$INSTDIR\ZeroPointTwo-Notices.txt"
    Delete "$INSTDIR\Uninstall-ZeroPointTwo.exe"
    Delete "$SMPROGRAMS\${APP}.lnk"
    ReadRegDWORD $0 HKCU "${REG}" "DesktopShortcut"
    ${If} $0 == 1
        Delete "$DESKTOP\${APP}.lnk"
    ${EndIf}
    DeleteRegKey HKCU "${REG}"
    RMDir "$INSTDIR"
SectionEnd
