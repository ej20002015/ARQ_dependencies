# This script downloads the buf CLI release binary and packages it

# --- Script Parameters ---
param(
    [Parameter(Mandatory,
    HelpMessage="Version of buf, e.g., '1.76.0'")]
    [string]$Version,

    [Parameter(Mandatory,
    HelpMessage="Root directory for the build output")]
    [string]$BuildRootDir,

    [Parameter(Mandatory,
    HelpMessage="Root directory for the install output")]
    [string]$InstallRootDir,

    [Parameter(Mandatory,
    HelpMessage="Root directory for the Zipped package output")]
    [string]$PackageRootDir
)

# Stop the script if any command fails
$ErrorActionPreference = "Stop"

# --- Configuration ---
$Version = $Version.TrimStart('v')
$baseName = "buf-$Version-windows-x64"
$buildDir = "$BuildRootDir/$baseName"
$installDir = "$InstallRootDir/$baseName"
$packagePath = "$PackageRootDir/$baseName.zip"
$assetName = "buf-Windows-x86_64.exe"
$releaseUrl = "https://github.com/bufbuild/buf/releases/download/v$Version"

# --- Download buf for windows ---

New-Item -ItemType Directory -Path $buildDir -Force | Out-Null

$exeDownloadPath = "$buildDir\$assetName"
if (Test-Path $exeDownloadPath) {
    Write-Host "--- Skipping buf download, using existing binary ---" -ForegroundColor Yellow
} else {
    Write-Host "--- Downloading buf $Version ---" -ForegroundColor Yellow
    Invoke-WebRequest -Uri "$releaseUrl/$assetName" -OutFile $exeDownloadPath
}

# --- Verify checksum ---

$checksumsPath = "$buildDir\sha256.txt"
Invoke-WebRequest -Uri "$releaseUrl/sha256.txt" -OutFile $checksumsPath
$expected = (Get-Content $checksumsPath | Where-Object { $_ -match "\s+$([regex]::Escape($assetName))$" }) -split '\s+' | Select-Object -First 1
$actual = (Get-FileHash -Algorithm SHA256 $exeDownloadPath).Hash.ToLower()
if (-Not $expected -or $actual -ne $expected.ToLower()) {
    Write-Host "Error: checksum of $assetName ($actual) does not match sha256.txt ($expected) - exiting" -ForegroundColor Red
    exit 1
}

# --- Assemble package structure ---

if (Test-Path $installDir) {
    Write-Host "--- Cleaning existing install directory: $installDir ---" -ForegroundColor Yellow
    Remove-Item -Recurse -Force $installDir
}
New-Item -ItemType Directory -Path "$installDir\buf" | Out-Null
Copy-Item -Path $exeDownloadPath -Destination "$installDir\buf\buf.exe"

& "$installDir\buf\buf.exe" --version | Out-Null
if ($LastExitCode -ne 0) {
    Write-Host "Error: '$installDir\buf\buf.exe --version' command failed - buf wasn't downloaded correctly - exiting" -ForegroundColor Red
    exit 1
}

# Add cmake file
New-Item -ItemType Directory -Path "$installDir\cmake" | Out-Null
Copy-Item -Path "$PSScriptRoot\buf.cmake" -Destination "$installDir\cmake\buf.cmake" -Force

# --- Packaging Step ---

New-Item -ItemType Directory -Path $PackageRootDir -Force | Out-Null

Write-Host "`n--- Creating the buf distributable package... ---" -ForegroundColor Yellow
Compress-Archive -Path $installDir -DestinationPath $packagePath -Force

Write-Host "`n--- buf Download Complete! ---" -ForegroundColor Green
Write-Host "Package ready for upload: $packagePath" -ForegroundColor Green
