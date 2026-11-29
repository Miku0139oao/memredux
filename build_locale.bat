@echo off
setlocal

rem Compile bin/i18n/*.ini into bin/memreduct.lng (see tools/build_locale.py).

where python3 >nul 2>nul
if not errorlevel 1 (
	python3 "%~dp0tools\build_locale.py" %*
) else (
	python "%~dp0tools\build_locale.py" %*
)

if errorlevel 1 pause
