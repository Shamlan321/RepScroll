Param(
    [string]$SdkRoot = "C:\Android\sdk"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

Write-Host "Setting up Android SDK cmdline-tools at $SdkRoot"

# Ensure SDK root exists
New-Item -ItemType Directory -Force -Path $SdkRoot | Out-Null

# Download Android cmdline-tools
$zipUrl = "https://dl.google.com/android/repository/commandlinetools-win-9477386_latest.zip"
$tempZip = Join-Path $env:TEMP "cmdline-tools.zip"
Invoke-WebRequest -Uri $zipUrl -OutFile $tempZip

# Extract to cmdline-tools
$ctRoot = Join-Path $SdkRoot "cmdline-tools"
Expand-Archive -Path $tempZip -DestinationPath $ctRoot -Force

# Normalize folder structure to cmdline-tools\latest
$latest = Join-Path $ctRoot "latest"
if (!(Test-Path $latest)) { New-Item -ItemType Directory -Force -Path $latest | Out-Null }

# The zip typically creates cmdline-tools\cmdline-tools\bin
$extracted = Join-Path $ctRoot "cmdline-tools"
if (Test-Path (Join-Path $extracted "bin")) {
    Copy-Item -Recurse -Force (Join-Path $extracted "*") $latest
} elseif (Test-Path (Join-Path $ctRoot "bin")) {
    Copy-Item -Recurse -Force (Join-Path $ctRoot "*") $latest
}

# Verify sdkmanager exists
$sdkmanager = Join-Path $latest "bin\sdkmanager.bat"
if (!(Test-Path $sdkmanager)) {
    throw "sdkmanager.bat not found at $sdkmanager"
}

Write-Host "Cmdline-tools prepared at $latest"
Write-Host "Next run:"
Write-Host "  echo y | $sdkmanager --sdk_root=$SdkRoot 'platforms;android-34' 'build-tools;34.0.0' 'platform-tools'"
Write-Host "Then accept licenses:"
Write-Host "  echo y | $sdkmanager --sdk_root=$SdkRoot --licenses"