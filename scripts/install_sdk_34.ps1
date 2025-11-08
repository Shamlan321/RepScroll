Param(
    [string]$SdkRoot = "C:\Android\sdk",
    [string]$JdkRoot = "C:\Android\jdk-17",
    [string]$JdkZipUrl = "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.12%2B7/OpenJDK17U-jdk_x64_windows_hotspot_17.0.12_7.zip"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

Write-Host "Android SDK root: $SdkRoot"
New-Item -ItemType Directory -Force -Path $SdkRoot | Out-Null

# Ensure cmdline-tools present
$sdkManager = Join-Path $SdkRoot "cmdline-tools\latest\bin\sdkmanager.bat"
if (!(Test-Path $sdkManager)) {
    $setupScript = Join-Path (Get-Location) "scripts\setup_android_sdk.ps1"
    if (Test-Path $setupScript) {
        Write-Host "Cmdline-tools not found; invoking setup script $setupScript"
        & $setupScript -SdkRoot $SdkRoot
    } else {
        throw "cmdline-tools missing and setup script not found at $setupScript"
    }
}

if (!(Test-Path $sdkManager)) { throw "sdkmanager still not found at $sdkManager" }

# Ensure JDK 17 present
if (!(Test-Path $JdkRoot)) {
    Write-Host "Provisioning portable JDK 17 at $JdkRoot"
    $zipPath = Join-Path $env:TEMP "temurin17.zip"
    Invoke-WebRequest -Uri $JdkZipUrl -OutFile $zipPath

    $extractDir = Join-Path $env:TEMP "temurin17_extracted"
    if (Test-Path $extractDir) { Remove-Item -Recurse -Force $extractDir }
    Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force

    $inner = Get-ChildItem -Directory $extractDir | Select-Object -First 1
    if (-not $inner) { throw "Failed to find extracted JDK folder" }
    New-Item -ItemType Directory -Force -Path $JdkRoot | Out-Null
    Copy-Item -Recurse -Force (Join-Path $inner.FullName "*") $JdkRoot
}

# Set JAVA_HOME for this process
$env:JAVA_HOME = $JdkRoot
$env:PATH = (Join-Path $JdkRoot "bin") + ";" + $env:PATH
Write-Host "JAVA_HOME set to $env:JAVA_HOME"

# Install Platform 34 and Build-Tools 34.0.0 and platform-tools
& $sdkManager --sdk_root=$SdkRoot "platforms;android-34" "build-tools;34.0.0" "platform-tools"

# Accept licenses
"y" | & $sdkManager --sdk_root=$SdkRoot --licenses

# Show installed platforms for verification
Write-Host "Installed platforms:"
Get-ChildItem -Directory (Join-Path $SdkRoot "platforms") -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name