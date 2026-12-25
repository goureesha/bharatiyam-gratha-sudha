# One-time setup script to create a PERMANENT Android Release Keystore
# so your APK's SHA-1 / SHA-256 NEVER changes across builds (local or GitHub Actions).
# Run from repo root:
#   powershell -ExecutionPolicy Bypass -File .\scripts\setup_release_keystore.ps1

$ErrorActionPreference = "Stop"

$keytool = (Get-Command keytool -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
if (-not $keytool -and (Test-Path "C:\Program Files\Java\jdk-17\bin\keytool.exe")) {
    $keytool = "C:\Program Files\Java\jdk-17\bin\keytool.exe"
}
if (-not $keytool) {
    Write-Error "Java keytool.exe not found. Please install JDK 17 first."
    exit 1
}

$keystorePath = Join-Path (Get-Location) "android\app\upload-keystore.jks"
$keyPropsPath = Join-Path (Get-Location) "android\key.properties"
$alias = "upload"

if (Test-Path $keystorePath) {
    Write-Host "Keystore already exists at: $keystorePath" -ForegroundColor Yellow
    $overwrite = Read-Host "Reuse existing keystore to print SHA-1 & Base64? (Y/n)"
    if ($overwrite -eq "n" -or $overwrite -eq "N") { exit 0 }
    $storePass = Read-Host "Enter existing keystore password"
    $keyPass = $storePass
} else {
    Write-Host ""
    Write-Host "=== Creating Permanent Android Release Keystore ===" -ForegroundColor Cyan
    Write-Host "Choose a strong password (at least 6 characters) and SAVE IT safely!" -ForegroundColor Yellow
    $storePass = Read-Host "Enter NEW keystore password"
    if ($storePass.Length -lt 6) {
        Write-Error "Password must be at least 6 characters."
        exit 1
    }
    $keyPass = $storePass

    $ownerName = Read-Host "Your Name (e.g. Goureesha)"
    if ([string]::IsNullOrWhiteSpace($ownerName)) { $ownerName = "Bharatiyam Grantha Sudha" }

    & $keytool -genkey -v `
        -keystore $keystorePath `
        -storetype PKCS12 `
        -keyalg RSA `
        -keysize 2048 `
        -validity 10000 `
        -alias $alias `
        -storepass $storePass `
        -keypass $keyPass `
        -dname "CN=$ownerName, OU=Mobile, O=Bharatiyam Grantha Sudha, L=Bengaluru, S=Karnataka, C=IN"

    if ($LASTEXITCODE -ne 0) {
        Write-Error "keytool failed to create keystore."
        exit 1
    }

    # Write gitignored android/key.properties (UTF-8 without BOM for Java Properties)
    $propsLines = @(
        "storePassword=$storePass"
        "keyPassword=$keyPass"
        "keyAlias=$alias"
        "storeFile=upload-keystore.jks"
    )
    [IO.File]::WriteAllLines($keyPropsPath, $propsLines, [Text.UTF8Encoding]::new($false))

    Write-Host "✅ Created $keystorePath (gitignored)" -ForegroundColor Green
    Write-Host "✅ Created $keyPropsPath (gitignored)" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== 1. COPY THESE PERMANENT FINGERPRINTS INTO FIREBASE CONSOLE ===" -ForegroundColor Cyan
Write-Host "(Firebase Console -> Project Settings -> Android app -> Add fingerprint)" -ForegroundColor Gray
& $keytool -list -v -keystore $keystorePath -alias $alias -storepass $storePass | Select-String -Pattern "SHA1:|SHA256:"

$base64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($keystorePath))
try {
    Set-Clipboard -Value $base64
    $copiedMsg = "(ALREADY COPIED TO YOUR CLIPBOARD!)"
} catch {
    $copiedMsg = ""
}

Write-Host ""
Write-Host "=== 2. ADD THESE 4 SECRETS IN GITHUB REPO SETTINGS ===" -ForegroundColor Cyan
Write-Host "(GitHub Repo -> Settings -> Secrets and variables -> Actions -> New repository secret)" -ForegroundColor Gray
Write-Host "  1) ANDROID_KEYSTORE_BASE64   -> Base64 string of upload-keystore.jks $copiedMsg"
Write-Host "  2) ANDROID_KEYSTORE_PASSWORD -> (the password you just entered)"
Write-Host "  3) ANDROID_KEY_ALIAS         -> $alias"
Write-Host "  4) ANDROID_KEY_PASSWORD      -> (the same password you just entered)"
Write-Host ""
Write-Host "IMPORTANT: Back up android\app\upload-keystore.jks and its password safely (e.g., private Google Drive)." -ForegroundColor Yellow
Write-Host "Once added, EVERY future APK build will have the EXACT SAME SHA-1 forever!" -ForegroundColor Green
