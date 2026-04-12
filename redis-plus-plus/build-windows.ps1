# This script builds both Debug and Release configurations of redis-plus-plus
# (and its dependency, hiredis) and assembles them into a single package.

# --- Script Parameters ---
param(
    [Parameter(Mandatory,
    HelpMessage="Version of redis-plus-plus to build, e.g., '1.3.15'")]
    [string]$Version,

    [Parameter(Mandatory,
    HelpMessage="Root directory for the install output")]
    [string]$InstallRootDir,

    [Parameter(Mandatory,
    HelpMessage="Root directory for the Zipped package output")]
    [string]$PackageRootDir,
    
    [string]$HiredisVersion = "v1.3.0",
    [string]$PlatformToolset = "v143"
)

# Stop the script if any command fails
$ErrorActionPreference = "Stop"

# --- Configuration ---
$baseName = "redis-plus-plus-$Version-windows-x64"
$installDir = "$InstallRootDir/$baseName"
$packagePath = "$PackageRootDir/$baseName.zip"
$cmakeModule = "redis-plus-plus.cmake"

$hiredisDir = "hiredis"
$redisppDir = "redis-plus-plus"
$hiredisInstallPrefix = "$PWD\$hiredisDir\local_install"

# --- Clone Repositories ---
if (Test-Path $hiredisDir) {
    Write-Host "--- Skipping git clone, using existing hiredis directory ---" -ForegroundColor Yellow
} else {
    Write-Host "--- Cloning hiredis repository ($HiredisVersion) ---" -ForegroundColor Yellow
    git clone -b $HiredisVersion https://github.com/redis/hiredis.git
}

if (Test-Path $redisppDir) {
    Write-Host "--- Skipping git clone, using existing redis-plus-plus directory ---" -ForegroundColor Yellow
} else {
    Write-Host "--- Cloning redis-plus-plus repository ($Version) ---" -ForegroundColor Yellow
    git clone -b $Version https://github.com/sewenew/redis-plus-plus.git
}

# --- Build Hiredis (Dependency) ---
Write-Host "`n--- Configuring hiredis ---" -ForegroundColor Yellow
New-Item -ItemType Directory -Path "$hiredisDir\build" -Force | Out-Null
cd "$hiredisDir\build"

# We build hiredis as a static library so it can be baked into your ARQ DLL
cmake .. -G "Visual Studio 18 2026" -A x64 -T $PlatformToolset `
    -DCMAKE_INSTALL_PREFIX="$hiredisInstallPrefix" `
    -DBUILD_SHARED_LIBS=OFF

Write-Host "--- Building hiredis (Debug & Release)... ---" -ForegroundColor Yellow
cmake --build . --config Debug
cmake --build . --config Release

Write-Host "--- Installing hiredis locally for redis-plus-plus to find... ---" -ForegroundColor Yellow
cmake --install . --config Debug
cmake --install . --config Release
cd ..\..

$redisppInstallPrefix = "$PWD\$redisppDir\local_install"

# --- Build Redis-plus-plus ---
Write-Host "`n--- Configuring redis-plus-plus ---" -ForegroundColor Yellow
New-Item -ItemType Directory -Path "$redisppDir\build" -Force | Out-Null
cd "$redisppDir\build"

cmake .. -G "Visual Studio 18 2026" -A x64 -T $PlatformToolset `
    -DCMAKE_PREFIX_PATH="$hiredisInstallPrefix" `
    -DCMAKE_INSTALL_PREFIX="$redisppInstallPrefix" `
    -DREDIS_PLUS_PLUS_BUILD_SHARED=OFF `
    -DREDIS_PLUS_PLUS_BUILD_TEST=OFF `
    -DREDIS_PLUS_PLUS_CXX_STANDARD=23

Write-Host "--- Building redis-plus-plus (Debug)... ---" -ForegroundColor Yellow
cmake --build . --config Debug

Write-Host "--- Building redis-plus-plus (Release)... ---" -ForegroundColor Yellow
cmake --build . --config Release

# Add the install step! CMake will correctly flatten the cxx_utils.h files here.
Write-Host "--- Installing redis-plus-plus locally... ---" -ForegroundColor Yellow
cmake --install . --config Release
cd ..\..

# --- Install Steps (Assembling Unified Package) ---
if (-Not (Test-Path -Path $InstallRootDir)) {
    Write-Host "`n--- Creating InstallRootDir: $InstallRootDir ---" -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $InstallRootDir | Out-Null
}

Write-Host "`n--- Assembling unified package: $installDir ---" -ForegroundColor Yellow
if (Test-Path $installDir) {
    Write-Host "--- Cleaning existing install directory: $installDir ---" -ForegroundColor Yellow
    Remove-Item -Recurse -Force $installDir
}

# Create the unified directory structure (No bin/ needed for static libs)
New-Item -ItemType Directory -Path "$installDir\include" | Out-Null
New-Item -ItemType Directory -Path "$installDir\cmake" | Out-Null
New-Item -ItemType Directory -Path "$installDir\debug\lib" | Out-Null
New-Item -ItemType Directory -Path "$installDir\release\lib" | Out-Null

# --- Copy Debug Files ---
Write-Host "--- Copying Debug files... ---" -ForegroundColor Yellow
# hiredis outputs 'hiredisd.lib' for debug
Copy-Item -Path "$hiredisDir\build\Debug\hiredisd.lib" -Destination "$installDir\debug\lib\hiredisd.lib" -Force
# redis++ outputs 'redis++_static.lib' (or redis++.lib depending on version, copying *.lib to be safe)
Copy-Item -Path "$redisppDir\build\Debug\*.lib" -Destination "$installDir\debug\lib\" -Force

# --- Copy Release Files ---
Write-Host "--- Copying Release files... ---" -ForegroundColor Yellow
Copy-Item -Path "$hiredisDir\build\Release\hiredis.lib" -Destination "$installDir\release\lib\hiredis.lib" -Force
Copy-Item -Path "$redisppDir\build\Release\*.lib" -Destination "$installDir\release\lib\" -Force

# --- Copy Include and CMake Files ---
Write-Host "--- Copying include headers... ---" -ForegroundColor Yellow
# Copy hiredis headers
Copy-Item -Path "$hiredisInstallPrefix\include\hiredis" -Destination "$installDir\include\hiredis" -Recurse -Force
# Copy redis-plus-plus headers
Copy-Item -Path "$redisppInstallPrefix\include\sw" -Destination "$installDir\include\sw" -Recurse -Force

$cmakeModulePath = (Resolve-Path $cmakeModule).Path
if (-Not (Test-Path $cmakeModulePath)) {
    Write-Error "Could not find '$cmakeModule'. Make sure it's in the same directory as this script."
    exit 1
}
Copy-Item -Path $cmakeModulePath -Destination "$installDir\cmake\redis-plus-plus.cmake" -Force

# --- Packaging Step ---
if (-Not (Test-Path -Path $PackageRootDir)) {
    Write-Host "`n--- Creating PackageRootDir: $PackageRootDir ---" -ForegroundColor Yellow
    New-Item -ItemType Directory -Path $PackageRootDir | Out-Null
}

Write-Host "`n--- Creating the distributable package... ---" -ForegroundColor Yellow
Compress-Archive -Path $installDir -DestinationPath $packagePath -Force

Write-Host "`n--- redis-plus-plus Build Complete! ---" -ForegroundColor Green
Write-Host "Package ready for upload: $packagePath" -ForegroundColor Green