; Installer for Giantwake. Needs no administrator: it installs for the person who runs it.
Unicode true
!include "MUI2.nsh"
!include "FileFunc.nsh"
!ifndef VERSION
!define VERSION "1.0.0"
!endif
Name "Giantwake"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\Giantwake"
InstallDirRegKey HKCU "Software\Giantwake" "Dir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "Giantwake ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "Giantwake"
VIAddVersionKey "FileDescription" "Giantwake installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "TheFlash180"
!define MUI_ICON "giantwake.ico"
!define MUI_UNICON "giantwake.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "head.bmp"
!define MUI_WELCOMEPAGE_TEXT "This puts Giantwake on your computer.$\r$\n$\r$\nA controller is welcome. A keyboard and mouse work too.$\r$\n$\r$\nClick Next to go on."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Giantwake.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Play now"
; /UPDATE: the game itself started this, to replace itself. No questions, only the bar (or nothing at all with /S). /RUN: open the game again.
Var Update
Var Run
!define MUI_PAGE_CUSTOMFUNCTION_PRE NotInUpdate
!insertmacro MUI_PAGE_WELCOME
!define MUI_PAGE_CUSTOMFUNCTION_PRE NotInUpdate
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_PAGE_CUSTOMFUNCTION_PRE NotInUpdate
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
Function .onInit
  StrCpy $Update 0
  StrCpy $Run 0
  ${GetParameters} $R0
  ClearErrors
  ${GetOptions} $R0 "/UPDATE" $R1
  IfErrors +2
    StrCpy $Update 1
  ClearErrors
  ${GetOptions} $R0 "/RUN" $R1
  IfErrors +2
    StrCpy $Run 1
FunctionEnd
Function NotInUpdate
  StrCmp $Update 1 0 +2
    Abort
FunctionEnd
; can this file be replaced? $R6: what Windows answers (0: yes, 32: somebody has it open, 5: not allowed)
!macro Free NAME
  !define L "skip_${__LINE__}"
  IfFileExists "$INSTDIR\${NAME}" 0 ${L}
    System::Call 'kernel32::CreateFile(t "$INSTDIR\${NAME}", i 0xC0000000, i 1, p 0, i 3, i 0, p 0) i .R7 ?e'
    Pop $R6
    StrCmp $R7 -1 busy
    System::Call 'kernel32::CloseHandle(i R7)'
  ${L}:
  !undef L
!macroend
; waits until nobody has the game open. $R9 = 1: free, 0: still in use after $R8 quarter seconds
Function WaitFree
  StrCpy $R9 0
  wait:
    !insertmacro Free "Giantwake.exe"
    !insertmacro Free "Giantwake.pck"
    StrCpy $R9 1
    Return
  busy:
    IntOp $R8 $R8 - 1
    IntCmp $R8 0 0 0 again
    Return
  again:
    Sleep 250
    Goto wait
FunctionEnd
; the copy without a window that fetches an update after the game is closed stops within a second or two when it is asked to
!define STOP "$APPDATA\Godot\app_userdata\Giantwake\update\stop"
Function AskToStop
  IfFileExists "$APPDATA\Godot\app_userdata\Giantwake\update\alive" 0 none
    ClearErrors
    FileOpen $R7 "${STOP}" w
    IfErrors none
    FileClose $R7
  none:
FunctionEnd
; whatever is left of the game, seen or unseen, is ended
Function EndGame
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM Giantwake.exe'
  Pop $R7
FunctionEnd
Section "Giantwake"
  SetOutPath "$INSTDIR"
  StrCpy $R8 24         ; six seconds
  StrCmp $Update 1 0 +3
    SetAutoClose true
    StrCpy $R8 120      ; the game started this and is closing
  Call AskToStop
  Call WaitFree
  StrCmp $R9 1 unpack
  ; still there. The game saves as it goes, so ending it loses nothing, but whoever may be playing is asked first
  StrCmp $Update 1 end
    MessageBox MB_OKCANCEL|MB_ICONINFORMATION "Giantwake is still running, perhaps without a window.$\r$\n$\r$\nChoose OK to close it and go on." /SD IDOK IDOK end
    Goto giveup
  end:
  DetailPrint "Closing Giantwake"
  Call EndGame
  StrCpy $R8 40
  Call WaitFree
  StrCmp $R9 1 unpack
  StrCmp $Update 1 giveup
    MessageBox MB_RETRYCANCEL|MB_ICONINFORMATION "Something still holds the game's files (Windows says $R6).$\r$\n$\r$\nRestart the computer and run this again, or choose Retry." /SD IDCANCEL IDRETRY end
  giveup:
    Delete "$INSTDIR\*.new"
    SetErrorLevel 3
    Abort "Something still holds the game's files (Windows says $R6). Nothing was changed. Restart the computer and run this again."
  full:
    Delete "$INSTDIR\*.new"
    SetErrorLevel 4
    Abort "The new files could not be written. Is the disk full? Nothing was changed."
  unpack:
  ; the new files come in beside the old ones and take their places at the end, so a computer switched off halfway still has a game
  Delete "${STOP}"
  ClearErrors
  File "/oname=Giantwake.exe.new" "${SRC}\Giantwake.exe"
  File "/oname=Giantwake.pck.new" "${SRC}\Giantwake.pck"
  IfErrors full
  StrCpy $R8 20
  Call WaitFree
  StrCmp $R9 1 0 giveup
  Delete "$INSTDIR\Giantwake.pck"
  Delete "$INSTDIR\Giantwake.exe"
  Rename "$INSTDIR\Giantwake.pck.new" "$INSTDIR\Giantwake.pck"
  Rename "$INSTDIR\Giantwake.exe.new" "$INSTDIR\Giantwake.exe"
  File "${SRC}\LICENCES.txt"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Giantwake.lnk" "$INSTDIR\Giantwake.exe"
  StrCmp $Update 1 +2      ; an icon the player threw away stays away
  CreateShortcut "$DESKTOP\Giantwake.lnk" "$INSTDIR\Giantwake.exe"
  WriteRegStr HKCU "Software\Giantwake" "Dir" "$INSTDIR"
  !define U "Software\Microsoft\Windows\CurrentVersion\Uninstall\Giantwake"
  WriteRegStr HKCU "${U}" "DisplayName" "Giantwake"
  WriteRegStr HKCU "${U}" "DisplayIcon" "$INSTDIR\Giantwake.exe"
  WriteRegStr HKCU "${U}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${U}" "Publisher" "TheFlash180"
  WriteRegStr HKCU "${U}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKCU "${U}" "NoModify" 1
  WriteRegDWORD HKCU "${U}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${U}" "EstimatedSize" "$0"
SectionEnd
; after an update the game opens again, also when it could not go in: the player asked to go on playing
Function OpenAgain
  StrCmp $Run 1 0 +2
    Exec '"$INSTDIR\Giantwake.exe"'
FunctionEnd
Function .onInstSuccess
  Call OpenAgain
FunctionEnd
Function .onInstFailed
  Call OpenAgain
FunctionEnd
; saved journeys live in %APPDATA% and are left alone
Section "Uninstall"
  nsExec::Exec '"$SYSDIR\taskkill.exe" /F /IM Giantwake.exe'
  Pop $R7
  Sleep 1000
  Delete "$INSTDIR\Giantwake.exe"
  Delete "$INSTDIR\Giantwake.pck"
  Delete "$INSTDIR\LICENCES.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\Giantwake.lnk"
  Delete "$DESKTOP\Giantwake.lnk"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Giantwake"
  DeleteRegKey HKCU "Software\Giantwake"
SectionEnd
