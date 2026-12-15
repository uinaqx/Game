; Run by build.mjs from a fresh staging directory with makensis -NOCD.
Unicode true
Target amd64-unicode
RequestExecutionLevel user
Name "烬月 · 墨海绘卷"
Caption "Ashen Moon"
OutFile "AshenMoon.exe"
Icon "app.ico"
; Per-file deflate streams directly to the temporary game directory.
; Solid LZMA made a second temporary copy of the entire runtime on each launch.
SetCompressor zlib
CRCCheck force
SilentInstall silent
XPStyle on
ShowInstDetails nevershow
AutoCloseWindow true
AllowSkipFiles off
VIProductVersion "0.9.0.0"
VIAddVersionKey /LANG=2052 "FileVersion" "0.9.0"
VIAddVersionKey /LANG=2052 "ProductName" "烬月 · 墨海绘卷"
VIAddVersionKey /LANG=2052 "FileDescription" "烬月 · 万家灯火  |  便携版"
VIAddVersionKey /LANG=2052 "LegalCopyright" "See included engine and font notices."

!include WinMessages.nsh
Var poster
Var bar
Var coreSize
Var runtimeSize
Var totalSize
Var child
Var software
Var interval

Page instfiles "" ShowSplash Finish
; Error dialogs follow the OS language. The artwork is always in Chinese.
LoadLanguageFile "${NSISDIR}/Contrib/Language files/English.nlf"
LoadLanguageFile "${NSISDIR}/Contrib/Language files/SimpChinese.nlf"
LangString ^InstallingSubCaption ${LANG_ENGLISH} " - The Ink Sea"
LangString ^CompletedSubCaption ${LANG_ENGLISH} " - The Ink Sea"
LangString ^FileError_NoIgnore ${LANG_ENGLISH} "Cannot write temporary game file. Check free space and folder permissions.$\r$\n$0"
LangString ^ErrorDecompressing ${LANG_ENGLISH} "Game data is damaged. Please obtain a complete copy."
LangString ^ErrorWriting ${LANG_ENGLISH} "Check free space. Could not write temporary game file "
LangString StartFailed ${LANG_ENGLISH} "Could not start the game. Extract AshenMoon-Win64.zip and open AshenMoon.exe in the folder."
LangString ^InstallingSubCaption ${LANG_SIMPCHINESE} " · 墨海绘卷"
LangString ^CompletedSubCaption ${LANG_SIMPCHINESE} " · 墨海绘卷"
LangString ^FileError_NoIgnore ${LANG_SIMPCHINESE} "无法写入临时目录，请检查可用空间和写入权限。$\r$\n$0"
LangString ^ErrorDecompressing ${LANG_SIMPCHINESE} "游戏文件损坏，请重新获取完整的游戏包。"
LangString ^ErrorWriting ${LANG_SIMPCHINESE} "无法写入临时目录，请检查可用空间。$\r$\n"
LangString StartFailed ${LANG_SIMPCHINESE} "无法启动游戏，请完整解压 AshenMoon-Win64.zip 后打开文件夹里的 AshenMoon.exe。"

Function .onInit
 ; Keep the pre-UI CRC check quiet, then use the regular background worker.
 SetSilent normal
 InitPluginsDir
 File /oname=$PLUGINSDIR\loading.bmp "loading.bmp"
FunctionEnd

Section "" CORE
 SetDetailsPrint none
 SetOutPath "$PLUGINSDIR\AshenMoon"
 File "Windows/AshenMoon/AshenMoon.exe"
 ; Switch from the moving light to completed KiB as each group finishes.
 SendMessage $bar ${PBM_SETMARQUEE} 0 0
 System::Call 'user32::SetWindowLongW(p $bar, i -16, i 0x54000001)'
 SendMessage $bar ${PBM_SETRANGE32} 0 $totalSize
 SendMessage $bar ${PBM_SETPOS} $coreSize 0
SectionEnd

Section "" RUNTIME
 File /r /x AshenMoon.exe /x resources "Windows/AshenMoon/*"
 SendMessage $bar ${PBM_SETPOS} $runtimeSize 0
SectionEnd

Section "" GAME
 SetOutPath "$PLUGINSDIR\AshenMoon\resources"
 ; The game archive contains mostly pre-compressed scenes, recordings and art.
 SetCompress off
 File /r "Windows/AshenMoon/resources/*"
 SetCompress auto
 SendMessage $bar ${PBM_SETPOS} $totalSize 0
 SetOutPath "$PLUGINSDIR\AshenMoon"
 ; Keep a light in motion while Electron prepares its first frame.
 System::Call 'user32::SetWindowLongW(p $bar, i -16, i 0x54000008)'
 SendMessage $bar ${PBM_SETBKCOLOR} 0 0x40678C
 SendMessage $bar ${PBM_SETMARQUEE} 1 52
 StrCpy $interval 100
 Call Play
SectionEnd

; ExecWait would block until the player quits. Keep the child handle so the
; splash can close on the first game window, then finish waiting in .onGUIEnd.
Function Play
 StrCmp $child "" launch wait
 launch:
  StrCpy $0 "$OUTDIR\AshenMoon.exe"
  StrCpy $1 '"$0" --ink-portable$software'
  ; Zeroed STARTUPINFOW and PROCESS_INFORMATION for the amd64 target.
  System::Alloc 104
  Pop $2
  System::Call '*$2(i 104)'
  System::Call '*(p,p,i,i) p.r3'
  System::Call 'kernel32::CreateProcessW(w r0, w r1, p 0, p 0, i 0, i 0, p 0, p 0, p r2, p r3) i.r4'
  System::Free $2
  System::Call '*$3(p .r5, p .r6, i .r7)'
  System::Free $3
  StrCmp $4 0 failed
  StrCpy $child $5
  System::Call 'kernel32::CloseHandle(p r6)'
  StrCpy $8 150
 wait:
  System::Call 'kernel32::WaitForSingleObject(p $child, i $interval) i.r4'
  StrCmp $4 258 starting
  System::Call 'kernel32::GetExitCodeProcess(p $child, *i .r0) i.r5'
  System::Call 'kernel32::CloseHandle(p $child)'
  StrCpy $child ""
  StrCmp $5 0 failed
  StrCmp $0 79 0 done
  StrCmp $software "" 0 done
  StrCpy $software " --ink-software"
  Goto launch
 starting:
  System::Call 'user32::GetForegroundWindow() p.r5'
  System::Call 'user32::GetWindowThreadProcessId(p r5, *i .r6)'
  StrCmp $6 $7 ready
  ; If another application has focus, close only the splash after 15 seconds.
  IntOp $8 $8 - 1
  StrCmp $8 0 ready wait
 ready:
  Return
 failed:
  MessageBox MB_ICONEXCLAMATION "$(StartFailed)"
  StrCpy $0 1
 done:
  SetErrorLevel $0
FunctionEnd

Function ShowSplash
 SectionGetSize ${CORE} $coreSize
 SectionGetSize ${RUNTIME} $runtimeSize
 SectionGetSize ${GAME} $totalSize
 IntOp $runtimeSize $runtimeSize + $coreSize
 IntOp $totalSize $totalSize + $runtimeSize

 ; Keep the NSIS message loop but replace its dialog controls before first paint.
 System::Call 'user32::GetWindow(p $HWNDPARENT, i 5) p.r0'
 hideControls:
  ShowWindow $0 ${SW_HIDE}
  System::Call 'user32::GetWindow(p r0, i 2) p.r0'
  StrCmp $0 0 +2
  Goto hideControls
 FindWindow $0 "#32770" "" $HWNDPARENT
 System::Call 'user32::MoveWindow(p r0, i 0, i 0, i 0, i 0, i 0)'

 ; Borderless, centered, with Windows handling DPI scaling.
 System::Call 'user32::SetWindowLongW(p $HWNDPARENT, i -16, i 0x82000000)'
 System::Call 'user32::SetWindowLongW(p $HWNDPARENT, i -20, i 0)'
 System::Call 'user32::GetSystemMetrics(i 0) i.r0'
 System::Call 'user32::GetSystemMetrics(i 1) i.r1'
 IntOp $0 $0 - 720
 IntOp $0 $0 / 2
 IntOp $1 $1 - 405
 IntOp $1 $1 / 2
 System::Call 'user32::SetWindowPos(p $HWNDPARENT, p 0, i r0, i r1, i 720, i 405, i 0x24)'
 System::Call 'user32::LoadImageW(p 0, w "$PLUGINSDIR\loading.bmp", i 0, i 0, i 0, i 0x10) p.s'
 Pop $poster
 System::Call 'user32::CreateWindowExW(i 0, w "Static", w "", i 0x5400000e, i 0, i 0, i 720, i 405, p $HWNDPARENT, p 0, p 0, p 0) p.r0'
 SendMessage $0 ${STM_SETIMAGE} 0 $poster

 ; Clip a standard marquee to a 4px line, keeping full-size animated highlights.
 System::Call 'user32::CreateWindowExW(i 0, w "msctls_progress32", w "", i 0x54000008, i 48, i 359, i 624, i 32, p $HWNDPARENT, p 0, p 0, p 0) p.s'
 Pop $bar
 System::Call 'uxtheme::SetWindowTheme(p $bar, w " ", w " ")'
 System::Call 'user32::SetWindowLongW(p $bar, i -20, i 0)'
 System::Call 'user32::SetWindowPos(p $bar, p 0, i 0, i 0, i 0, i 0, i 0x33)'
 System::Call 'gdi32::CreateRectRgn(i 0, i 14, i 624, i 18) p.r1'
 System::Call 'user32::SetWindowRgn(p $bar, p r1, i 0)'
 SendMessage $bar ${PBM_SETBKCOLOR} 0 0x39342E
 SendMessage $bar ${PBM_SETBARCOLOR} 0 0x8ACFFD
 SendMessage $bar ${PBM_SETMARQUEE} 1 52
FunctionEnd

Function Finish
 ; An extraction error already showed a dialog. Do not wait on hidden buttons.
 IfAbort 0 done
 SetOutPath "$TEMP"
 SetErrorLevel 1
 Quit
 done:
FunctionEnd

Function .onGUIEnd
 System::Call 'gdi32::DeleteObject(p $poster)'
 StrCmp $child "" done
 StrCpy $interval -1
 Call Play
 done:
 SetOutPath "$TEMP"
FunctionEnd
