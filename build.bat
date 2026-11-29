@echo off
setlocal enableextensions

rem Build Mem Redux with MSBuild (Visual Studio 2022 or newer, C++ tools required).
rem Usage: build.bat [arm64]

set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" (
	echo Visual Studio Installer ^(vswhere.exe^) was not found.
	exit /b 1
)

for /f "usebackq tokens=*" %%i in (`"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSDIR=%%i"
if not defined VSDIR (
	echo Visual Studio with the C++ build tools was not found.
	exit /b 1
)

call "%VSDIR%\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 exit /b 1

msbuild memreduct.sln -property:Configuration=Release -property:Platform=x64 -verbosity:minimal
if errorlevel 1 exit /b 1

if exist "bin\memreduct.lng" copy /y "bin\memreduct.lng" "bin\64\memreduct.lng" >nul

if /I "%~1"=="arm64" (
	msbuild memreduct.sln -property:Configuration=Release -property:Platform=ARM64 -verbosity:minimal
	if errorlevel 1 exit /b 1

	if exist "bin\memreduct.lng" copy /y "bin\memreduct.lng" "bin\arm64\memreduct.lng" >nul
)

echo Build finished.
