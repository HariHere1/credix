@echo off
setlocal
cd /d "%~dp0"

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_admin.ps1"
if errorlevel 1 (
  echo The admin app could not be started.
  pause
  exit /b 1
)
exit /b 0
