# Rocky Run - one-time Firebase setup for "Sign in with Google", cloud save
# and the leaderboard.
# Run from the project folder:
#   powershell -ExecutionPolicy Bypass -File tools\setup_firebase.ps1
#
# Needs: Node.js (for the Firebase CLI) and Flutter. A free Firebase (Spark)
# plan is enough. Until this has run, the game works without sign-in.

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Ok($msg)   { Write-Host "  OK  $msg" -ForegroundColor Green }
function Todo($msg) { Write-Host "  ->  $msg" -ForegroundColor Yellow }

Write-Host "1/5  Firebase CLI" -ForegroundColor Cyan
if (-not (Get-Command firebase -ErrorAction SilentlyContinue)) {
    npm install -g firebase-tools
}
firebase login
Ok "Firebase CLI ready"

Write-Host "2/5  FlutterFire CLI" -ForegroundColor Cyan
dart pub global activate flutterfire_cli
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
Ok "FlutterFire CLI ready"

Write-Host "3/5  Connect the app (pick or create a project, e.g. 'rockyrunwafel')" -ForegroundColor Cyan
flutterfire configure --platforms=android,web --android-package-name=com.jovita.rockyrun --out=lib/firebase_options.dart
if ($LASTEXITCODE -ne 0) { Write-Host "flutterfire configure failed." -ForegroundColor Red; exit 1 }
Ok "lib/firebase_options.dart written"

$projectId = (Select-String -Path "lib\firebase_options.dart" -Pattern "projectId:\s*'([^']+)'").Matches[0].Groups[1].Value
Write-Host "     Project: $projectId"

Write-Host "4/5  Firestore database + security rules" -ForegroundColor Cyan
# Jakarta region; ignore the error if the database already exists.
firebase firestore:databases:create "(default)" --location=asia-southeast2 --project $projectId
firebase deploy --only firestore:rules --config firestore.firebase.json --project $projectId
if ($LASTEXITCODE -eq 0) { Ok "Rules deployed (firestore.rules)" } else { Todo "Deploy failed: paste firestore.rules into Console > Firestore > Rules" }

Write-Host "5/5  App signing fingerprints (Android sign-in needs these)" -ForegroundColor Cyan
$keytool = "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
$debugKey = Join-Path $env:USERPROFILE ".android\debug.keystore"
if ((Test-Path $keytool) -and (Test-Path $debugKey)) {
    Write-Host "  Debug key (for testing with flutter run):"
    & $keytool -list -v -keystore $debugKey -alias androiddebugkey -storepass android -keypass android |
        Select-String "SHA1:|SHA256:"
}
$uploadKey = Join-Path $env:USERPROFILE "rocky-run-upload.jks"
if ((Test-Path $keytool) -and (Test-Path $uploadKey)) {
    Write-Host "  Upload key (release APK) - enter its password:"
    & $keytool -list -v -keystore $uploadKey -alias upload | Select-String "SHA1:|SHA256:"
}

Write-Host ""
Write-Host "Finish these in the Firebase Console (https://console.firebase.google.com/project/$projectId):" -ForegroundColor Cyan
Todo "Authentication > Sign-in method > Google > Enable (set your support email) > Save"
Todo "Authentication > Settings > Authorized domains > Add: rockyrunwafel.vercel.app"
Todo "Project settings > Your apps > Android app > Add fingerprint: paste every SHA1 and SHA256 above"
Todo "After the first Play upload: Play Console > Test and release > App integrity > copy the"
Todo "  'App signing key certificate' SHA-1 and SHA-256 and add them to Firebase too"
Write-Host ""
Write-Host "Then rebuild:  powershell -ExecutionPolicy Bypass -File tools\build_release.ps1" -ForegroundColor Green
