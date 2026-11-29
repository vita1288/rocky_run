# Rocky Run - one-click release build.
# Run from the project folder:
#   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1
# Add -Deploy to also publish the website to Vercel:
#   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -Deploy
# Website only (skip APK / AAB):
#   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 -WebOnly -Deploy
#
# Steps: pub get -> analyze -> tests -> APK -> Play Store bundle (AAB) -> website.
# Stops at the first failure. Results go to release\, logs to release\logs\.

param([switch]$Deploy, [switch]$WebOnly)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$version = (Select-String -Path "pubspec.yaml" -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$name = ($version -split '\+')[0]
$out = Join-Path $root "release"
$logs = Join-Path $out "logs"
New-Item -ItemType Directory -Force -Path $logs | Out-Null

function Step([string]$title, [string]$log, [scriptblock]$cmd) {
    Write-Host ""
    Write-Host "==> $title" -ForegroundColor Cyan
    $logFile = Join-Path $logs $log
    # Flutter prints progress on stderr; don't treat that as a failure.
    $ErrorActionPreference = "Continue"
    & $cmd 2>&1 | Tee-Object -FilePath $logFile
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "FAILED: $title  (see release\logs\$log)" -ForegroundColor Red
        exit 1
    }
}

Write-Host "Rocky Run $version" -ForegroundColor Yellow

if (-not $WebOnly -and -not (Test-Path "android\key.properties")) {
    Write-Host "WARNING: android\key.properties not found. The APK/AAB will use the debug key;" -ForegroundColor Yellow
    Write-Host "         Google Play rejects that. Run tools\create_upload_key.ps1 first." -ForegroundColor Yellow
}

Step "Get packages"      "1_pub_get.txt"  { flutter pub get }
Step "Analyze code"      "2_analyze.txt"  { flutter analyze --no-fatal-infos --no-fatal-warnings }
Step "Run tests"         "3_test.txt"     { flutter test }
if (-not $WebOnly) {
    Step "Build APK"         "4_apk.txt"      { flutter build apk --release }
    Step "Build AAB (Play)"  "5_aab.txt"      { flutter build appbundle --release }
}
Step "Build website"     "6_web.txt"      { flutter build web --release }

$apk = Join-Path $out "RockyRun-$name.apk"
$aab = Join-Path $out "RockyRun-$name.aab"
if (-not $WebOnly) {
    Copy-Item "build\app\outputs\flutter-apk\app-release.apk" $apk -Force
    Copy-Item "build\app\outputs\bundle\release\app-release.aab" $aab -Force
}

# Put the APK on the website (rockyrunwafel.vercel.app/rocky-run.apk) for the
# "Get the app" button and the /download page.
$apkSource = "build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $apkSource) {
    Copy-Item $apkSource "build\web\rocky-run.apk" -Force
    if ($WebOnly) {
        Write-Host "Note: website uses the APK from the last full build ($((Get-Item $apkSource).LastWriteTime))." -ForegroundColor Yellow
    }
} else {
    Write-Host "Note: no APK built yet - the website's 'Download APK' link won't work until a full build." -ForegroundColor Yellow
}

if ($Deploy) {
    # Always deploy to the same Vercel project (rockyrunwafel.vercel.app):
    # `flutter build web` can wipe build\web\.vercel, so restore the link first.
    New-Item -ItemType Directory -Force -Path "build\web\.vercel" | Out-Null
    Copy-Item "tools\vercel_project.json" "build\web\.vercel\project.json" -Force
    Step "Deploy website to Vercel" "7_vercel.txt" { npx --yes vercel deploy "build\web" --prod --yes }
}

Write-Host ""
Write-Host "DONE - Rocky Run $version" -ForegroundColor Green
if (-not $WebOnly) {
    Write-Host "  APK (install on phones):   $apk"
    Write-Host "  AAB (upload to Play):      $aab"
}
Write-Host "  Website files:             $root\build\web"
if ($Deploy) {
    Write-Host "  Website (live):            https://rockyrunwafel.vercel.app" -ForegroundColor Green
    Write-Host "  (Vercel also prints a one-off snapshot link for this deploy; ignore it - share the address above.)"
} else {
    Write-Host "  Publish website:           run again with -Deploy"
}
