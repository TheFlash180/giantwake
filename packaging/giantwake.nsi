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
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"
Section "Giantwake"
  SetOutPath "$INSTDIR"
  File "${SRC}\Giantwake.exe"
  File "${SRC}\Giantwake.pck"
  File "${SRC}\LICENCES.txt"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Giantwake.lnk" "$INSTDIR\Giantwake.exe"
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
