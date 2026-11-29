; Mem Redux installer (NSIS 3.x)
;
; The in-app updater (routine's _r_update_install) launches the downloaded
; installer as:  "<setup>.exe" /u /S /D=<install dir>
; /S (silent) and /D= (install dir) are native NSIS switches; /u is ignored.
;
; Build:  makensis /DAPP_VERSION=1.0.0 packaging\memredux.nsi

Unicode true

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "FileFunc.nsh"

!ifndef APP_VERSION
  !define APP_VERSION "0.0.0"
!endif

!define APP_NAME "Mem Redux"
!define APP_EXE "memredux.exe"
!define APP_PUBLISHER "Mem Redux"
!define APP_URL "https://github.com/Miku0139oao/memredux"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Mem Redux"

Name "${APP_NAME}"
OutFile "..\dist\memredux-${APP_VERSION}-setup.exe"
InstallDir "$PROGRAMFILES64\${APP_NAME}"
InstallDirRegKey HKLM "Software\Mem Redux" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma
BrandingText "${APP_NAME} ${APP_VERSION}"

VIProductVersion "${APP_VERSION}.0"
VIAddVersionKey /LANG=1033 "ProductName" "${APP_NAME}"
VIAddVersionKey /LANG=1033 "FileDescription" "${APP_NAME} Setup"
VIAddVersionKey /LANG=1033 "FileVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=1033 "ProductVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=1033 "LegalCopyright" "(c) 2011-2026 Henry++ and Mem Redux contributors"
VIAddVersionKey /LANG=1033 "Publisher" "${APP_PUBLISHER}"

!define MUI_ABORTWARNING
!define MUI_ICON "..\src\res\100.ico"
!define MUI_UNICON "..\src\res\100.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Run ${APP_NAME}"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "..\bin\License.txt"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Section "Install"
  SetShellVarContext all
  SetRegView 64
  SetOverwrite on

  ; install the binary that matches the native architecture
  ; (IMAGE_FILE_MACHINE_ARM64 = 0xAA64; older systems cannot be ARM64)
  StrCpy $R9 "0"
  System::Call 'kernel32::GetModuleHandle(p "kernel32.dll") p .r0'
  System::Call 'kernel32::GetProcAddress(p r0, p "IsWow64Process2") p .r3'
  StrCmp $3 "0" arch_done
  StrCmp $3 "" arch_done
  System::Call 'kernel32::GetCurrentProcess() p .r0'
  System::Call 'kernel32::IsWow64Process2(p r0, *i .r1, *i .r2) i .r4'
  StrCmp $4 "0" arch_done
  StrCmp $2 "43620" arch_done
  StrCpy $R9 "1"
arch_done:

  CreateDirectory "$INSTDIR"
  SetOutPath "$INSTDIR"

  ; allow in-place replacement while the old build is still running
  Delete "$INSTDIR\${APP_EXE}.old"
  ${If} ${FileExists} "$INSTDIR\${APP_EXE}"
    Rename "$INSTDIR\${APP_EXE}" "$INSTDIR\${APP_EXE}.old"
  ${EndIf}

  ${If} $R9 == "1"
    File /oname=${APP_EXE} "..\bin\arm64\memredux.exe"
  ${Else}
    File /oname=${APP_EXE} "..\bin\64\memredux.exe"
  ${EndIf}

  Delete /REBOOTOK "$INSTDIR\${APP_EXE}.old"

  File "..\bin\memredux.lng"
  File "..\bin\License.txt"
  File "..\bin\Readme.txt"

  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateDirectory "$SMPROGRAMS\${APP_NAME}"
  CreateShortcut "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}"
  CreateShortcut "$SMPROGRAMS\${APP_NAME}\Uninstall ${APP_NAME}.lnk" "$INSTDIR\uninstall.exe"

  WriteRegStr HKLM "Software\Mem Redux" "InstallDir" "$INSTDIR"

  WriteRegStr HKLM "${UNINST_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKLM "${UNINST_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKLM "${UNINST_KEY}" "URLInfoAbout" "${APP_URL}"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\${APP_EXE}"
  WriteRegStr HKLM "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoRepair" 1

  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKLM "${UNINST_KEY}" "EstimatedSize" "$0"
SectionEnd

Section /o "Desktop shortcut"
  SetShellVarContext all
  CreateShortcut "$DESKTOP\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}"
SectionEnd

Section "Uninstall"
  SetShellVarContext all
  SetRegView 64

  Delete "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\Uninstall ${APP_NAME}.lnk"
  RMDir "$SMPROGRAMS\${APP_NAME}"

  Delete "$DESKTOP\${APP_NAME}.lnk"

  Delete "$INSTDIR\${APP_EXE}"
  Delete "$INSTDIR\${APP_EXE}.old"
  Delete "$INSTDIR\memredux.lng"
  Delete "$INSTDIR\License.txt"
  Delete "$INSTDIR\Readme.txt"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"

  DeleteRegKey HKLM "${UNINST_KEY}"
  DeleteRegKey HKLM "Software\Mem Redux"
SectionEnd
