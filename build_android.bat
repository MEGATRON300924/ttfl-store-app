@echo off
setlocal
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK was not found. Install Flutter and add flutter\bin to PATH.
  if not "%CI%"=="true" pause
  exit /b 1
)
if not exist android\app\src\main\AndroidManifest.xml (
  echo Preparing the Android project...
  call flutter create --platforms=android --org ng.name.ttflstore --project-name app --no-pub .
  if errorlevel 1 goto failed
)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\patch_android_manifest.ps1
if errorlevel 1 goto failed
echo Resolving Flutter packages...
call flutter pub get
if errorlevel 1 goto failed
echo Generating the TTFL Store launcher icon...
call dart run flutter_launcher_icons
if errorlevel 1 goto failed
echo Running static analysis...
call flutter analyze
if errorlevel 1 goto failed
echo Running tests...
call flutter test
if errorlevel 1 goto failed
echo Building release APK...
call flutter build apk --release
if errorlevel 1 goto failed
echo.
echo Build complete: build\app\outputs\flutter-apk\app-release.apk
if not "%CI%"=="true" pause
exit /b 0
:failed
echo.
echo Build failed. Read the error above and share it for diagnosis.
if not "%CI%"=="true" pause
exit /b 1
