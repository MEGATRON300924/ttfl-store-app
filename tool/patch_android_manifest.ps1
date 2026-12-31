$ErrorActionPreference = 'Stop'
$manifestPath = 'android/app/src/main/AndroidManifest.xml'
if (-not (Test-Path $manifestPath)) {
  throw 'AndroidManifest.xml was not generated. Run flutter create first.'
}
$xml = Get-Content $manifestPath -Raw
$xml = $xml -replace 'android:label="app"', 'android:label="TTFL Store"'
if (-not $xml.Contains('android:host="ttflstore.name.ng"')) {
  $filters = @'
        <intent-filter android:autoVerify="true">
            <action android:name="android.intent.action.VIEW" />
            <category android:name="android.intent.category.DEFAULT" />
            <category android:name="android.intent.category.BROWSABLE" />
            <data android:scheme="https" android:host="ttflstore.name.ng" android:pathPrefix="/" />
        </intent-filter>
        <intent-filter>
            <action android:name="android.intent.action.VIEW" />
            <category android:name="android.intent.category.DEFAULT" />
            <category android:name="android.intent.category.BROWSABLE" />
            <data android:scheme="ttflstore" />
        </intent-filter>
'@
  $xml = $xml.Replace('</activity>', $filters + [Environment]::NewLine + '    </activity>')
}
Set-Content -Path $manifestPath -Value $xml -Encoding UTF8
