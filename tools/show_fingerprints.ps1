# Prints the SHA-1 / SHA-256 fingerprints of the debug key and the release
# upload key. Firebase needs them for Google sign-in on Android.
# Run:  powershell -ExecutionPolicy Bypass -File tools\show_fingerprints.ps1
# Output is also saved to release\logs\fingerprints.txt (fingerprints only,
# no passwords).

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "release\logs\fingerprints.txt"
New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null

$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
if (-not (Test-Path $keytool)) { throw "keytool not found at $keytool" }

$lines = @()
$debugKey = Join-Path $env:USERPROFILE ".android\debug.keystore"
if (Test-Path $debugKey) {
    $lines += "DEBUG KEY (flutter run / debug builds)"
    $lines += & $keytool -list -v -keystore $debugKey -alias androiddebugkey -storepass android -keypass android |
        Select-String "SHA1:|SHA256:" | ForEach-Object { $_.Line.Trim() }
}

$props = Join-Path $root "android\key.properties"
if (Test-Path $props) {
    $p = @{}
    Get-Content $props | ForEach-Object { if ($_ -match '^\s*([^=]+)=(.*)$') { $p[$matches[1].Trim()] = $matches[2].Trim() } }
    $lines += ""
    $lines += "UPLOAD KEY (release APK / AAB)"
    $lines += & $keytool -list -v -keystore $p["storeFile"] -alias $p["keyAlias"] -storepass $p["storePassword"] |
        Select-String "SHA1:|SHA256:" | ForEach-Object { $_.Line.Trim() }
}

$lines | Set-Content -Path $out -Encoding ASCII
$lines | ForEach-Object { Write-Host $_ }
Write-Host ""
Write-Host "Saved to release\logs\fingerprints.txt" -ForegroundColor Green
