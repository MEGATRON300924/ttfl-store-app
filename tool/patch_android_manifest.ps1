$ErrorActionPreference = 'Stop'
$manifestPath = 'android/app/src/main/AndroidManifest.xml'
if (-not (Test-Path $manifestPath)) {
  throw 'AndroidManifest.xml was not generated. Run flutter create first.'
}
$xml = Get-Content $manifestPath -Raw
$xml = $xml -replace 'android:label="app"', 'android:label="TTFL Store"'
Set-Content -Path $manifestPath -Value $xml -Encoding UTF8
