@echo off
setlocal
cd /d "%~dp0"

if not exist "supabase.local.json" (
  echo CREDIX Supabase settings are missing.
  echo Copy supabase.local.json.example to supabase.local.json,
  echo then add your project URL and publishable key.
  pause
  exit /b 1
)

where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter was not found on PATH. Install Flutter or open this project
  echo from a terminal where the flutter command is available.
  pause
  exit /b 1
)

flutter build apk --release --dart-define-from-file=supabase.local.json
set "CREDIX_EXIT_CODE=%ERRORLEVEL%"
if not "%CREDIX_EXIT_CODE%"=="0" (
  echo The APK build failed.
  pause
  exit /b %CREDIX_EXIT_CODE%
)

echo APK created at build\app\outputs\flutter-apk\app-release.apk
pause
exit /b 0
