$ErrorActionPreference = 'Stop'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw 'Flutter SDK was not found. Install Flutter and add flutter\bin to PATH.'
}
if (-not (Test-Path 'android/app/src/main/AndroidManifest.xml')) {
  flutter create --platforms=android --org ng.name.ttflstore --project-name app --no-pub .
  if ($LASTEXITCODE -ne 0) { throw 'Flutter could not generate the Android project.' }
}
& powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\patch_android_manifest.ps1
if ($LASTEXITCODE -ne 0) { throw 'Could not set the Android app display name.' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
dart run flutter_launcher_icons
if ($LASTEXITCODE -ne 0) { throw 'Launcher icon generation failed.' }
flutter analyze
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed.' }
flutter test
if ($LASTEXITCODE -ne 0) { throw 'flutter test failed.' }
flutter build apk --release
if ($LASTEXITCODE -ne 0) { throw 'Release APK build failed.' }
Write-Host 'APK: build\app\outputs\flutter-apk\app-release.apk' -ForegroundColor Green
