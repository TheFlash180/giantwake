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
; waits until nobody has the game open. $R9 = 1: free, 0: still in use after $R8 quarter seconds
Function WaitFree
  StrCpy $R9 0
  wait:
    IfFileExists "$INSTDIR\Giantwake.exe" 0 free
    ClearErrors
    FileOpen $R7 "$INSTDIR\Giantwake.exe" a
    IfErrors busy
    FileClose $R7
    IfFileExists "$INSTDIR\Giantwake.pck" 0 free
    ClearErrors
    FileOpen $R7 "$INSTDIR\Giantwake.pck" a
    IfErrors busy
    FileClose $R7
  free:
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
Section "Giantwake"
  SetOutPath "$INSTDIR"
  StrCpy $R8 1
  StrCmp $Update 1 0 try
    SetAutoClose true
    StrCpy $R8 240      ; a minute for the game to close
  try:
  Call WaitFree
  StrCmp $R9 1 unpack
  StrCmp $Update 1 giveup
    StrCpy $R8 1
    MessageBox MB_RETRYCANCEL|MB_ICONINFORMATION "Giantwake is open. Close it, then choose Retry." /SD IDCANCEL IDRETRY try
  giveup:
    Delete "$INSTDIR\*.new"
    SetErrorLevel 3
    Abort "Giantwake is still open. Nothing was changed."
  unpack:
  ; the new files come in beside the old ones and take their places at the end, so a computer switched off halfway still has a game
  ClearErrors
  File "/oname=Giantwake.exe.new" "${SRC}\Giantwake.exe"
  File "/oname=Giantwake.pck.new" "${SRC}\Giantwake.pck"
  IfErrors giveup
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
