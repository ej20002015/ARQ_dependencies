#!/bin/bash
#
# This script builds both Debug and Release configurations of redis-plus-plus
# (and its dependency hiredis) from source and assembles them into a single package.

# --- Error Handling ---
# Exit immediately if a command exits with a non-zero status.
set -e
# Treat unset variables as an error
set -u
# Fail if any command in a pipe fails
set -o pipefail

# --- ANSI Color Codes ---
YELLOW='\033[1;33m'
GREEN='\033[1;32m'
RED='\033[0;31m'
RESET='\033[0m'

# --- Usage Function ---
usage() {
    echo "Usage: $0 -v <version> -b <build_root> -i <install_root> -p <package_root>"
    echo
    echo "  -v    Version of redis-plus-plus, e.g., '1.3.15'"
    echo "  -b    Root directory for build outputs (compiling, temp installs)"
    echo "  -i    Root directory for the final package structure"
    echo "  -p    Root directory for the final .tar.gz package"
    exit 1
}

# --- Parse Script Parameters ---
while getopts "v:b:i:p:" opt; do
  case $opt in
    v) Version="$OPTARG" ;;
    b) BuildRootDir="$OPTARG" ;;
    i) InstallRootDir="$OPTARG" ;;
    p) PackageRootDir="$OPTARG" ;;
    *) usage ;;
  esac
done

# Check if all mandatory parameters are set
if [ -z "${Version-}" ] || [ -z "${BuildRootDir-}" ] || [ -z "${InstallRootDir-}" ] || [ -z "${PackageRootDir-}" ]; then
    echo -e "${RED}Error: All parameters (-v, -b, -i, -p) are mandatory.${RESET}"
    usage
fi

# --- Check for Dependencies ---
# Note: Added 'cmake' and 'g++' as they are required for this build
for cmd in git wget tar cmake make gcc g++; do
    if ! command -v $cmd &> /dev/null; then
        echo -e "${RED}Error: Required command '$cmd' is not found. Please install it.${RESET}"
        exit 1
    fi
done

# --- Configuration ---
scriptDir=$(dirname "$(realpath "$0")")
hiredisVersion="v1.3.0"
baseName="redis-plus-plus-$Version-linux-x64"
cmakeModule="redis-plus-plus.cmake" # Assumes this file is in the script's directory

# Absolute paths for safety
buildDirAbs=$(realpath "$BuildRootDir")
installDirAbs=$(realpath "$InstallRootDir")
packageDirAbs=$(realpath "$PackageRootDir")

# Path for the final, clean package structure
installDir="$installDirAbs/$baseName"
packagePath="$packageDirAbs/$baseName.tar.gz"

# Temporary install directories
tempInstallRelease="$buildDirAbs/temp-install-release"
tempInstallDebug="$buildDirAbs/temp-install-debug"

hiredisSourceDir="$buildDirAbs/hiredis"
redisppSourceDir="$buildDirAbs/redis-plus-plus"

# Create build directory if it doesn't exist
mkdir -p "$buildDirAbs"

# --- Clone Source Code ---
cd "$buildDirAbs"

if [ -d "$hiredisSourceDir" ]; then
    echo -e "${YELLOW}--- Skipping git clone, using existing hiredis directory ---${RESET}"
else
    echo -e "${YELLOW}--- Cloning hiredis repository ($hiredisVersion) ---${RESET}"
    git clone -b "$hiredisVersion" https://github.com/redis/hiredis.git "$hiredisSourceDir"
fi

if [ -d "$redisppSourceDir" ]; then
    echo -e "${YELLOW}--- Skipping git clone, using existing redis-plus-plus directory ---${RESET}"
else
    echo -e "${YELLOW}--- Cloning redis-plus-plus repository ($Version) ---${RESET}"
    git clone -b "$Version" https://github.com/sewenew/redis-plus-plus.git "$redisppSourceDir"
fi

# --- Build Steps ---
MAKE_JOBS=$(nproc 2>/dev/null || echo 4) # Automatically use available CPU cores

mkdir -p "$tempInstallRelease"
mkdir -p "$tempInstallDebug"

# ==========================================
# 1. Build Hiredis (Dependency)
# ==========================================
echo -e "${YELLOW}--- Building hiredis (Debug)... ---${RESET}"
mkdir -p "$buildDirAbs/hiredis_build_debug" && cd "$buildDirAbs/hiredis_build_debug"
# -DCMAKE_INSTALL_LIBDIR=lib forces installation to /lib instead of /lib64 to make copying predictable
cmake "$hiredisSourceDir" \
    -DCMAKE_INSTALL_PREFIX="$tempInstallDebug" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCMAKE_BUILD_TYPE=Debug
make -j$MAKE_JOBS
make install

echo -e "${YELLOW}--- Building hiredis (Release)... ---${RESET}"
mkdir -p "$buildDirAbs/hiredis_build_release" && cd "$buildDirAbs/hiredis_build_release"
cmake "$hiredisSourceDir" \
    -DCMAKE_INSTALL_PREFIX="$tempInstallRelease" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DBUILD_SHARED_LIBS=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCMAKE_BUILD_TYPE=Release
make -j$MAKE_JOBS
make install


# ==========================================
# 2. Build Redis-plus-plus
# ==========================================
echo -e "${YELLOW}--- Building redis-plus-plus (Debug)... ---${RESET}"
mkdir -p "$buildDirAbs/redispp_build_debug" && cd "$buildDirAbs/redispp_build_debug"
cmake "$redisppSourceDir" \
    -DCMAKE_INSTALL_PREFIX="$tempInstallDebug" \
    -DCMAKE_PREFIX_PATH="$tempInstallDebug" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DREDIS_PLUS_PLUS_BUILD_SHARED=OFF \
    -DREDIS_PLUS_PLUS_BUILD_TEST=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DREDIS_PLUS_PLUS_CXX_STANDARD=23 \
    -DCMAKE_BUILD_TYPE=Debug
make -j$MAKE_JOBS
make install

echo -e "${YELLOW}--- Building redis-plus-plus (Release)... ---${RESET}"
mkdir -p "$buildDirAbs/redispp_build_release" && cd "$buildDirAbs/redispp_build_release"
cmake "$redisppSourceDir" \
    -DCMAKE_INSTALL_PREFIX="$tempInstallRelease" \
    -DCMAKE_PREFIX_PATH="$tempInstallRelease" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DREDIS_PLUS_PLUS_BUILD_SHARED=OFF \
    -DREDIS_PLUS_PLUS_BUILD_TEST=OFF \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DREDIS_PLUS_PLUS_CXX_STANDARD=23 \
    -DCMAKE_BUILD_TYPE=Release
make -j$MAKE_JOBS
make install

cd "$scriptDir" # Go back to original directory

# --- Install Steps ---

echo -e "${YELLOW}--- Creating InstallRootDir: $installDirAbs ---${RESET}"
mkdir -p "$installDirAbs"

echo -e "${YELLOW}\n--- Assembling unified package: $installDir ---${RESET}"
if [ -d "$installDir" ]; then
    echo "--- Cleaning existing install directory: $installDir ---"
    rm -rf "$installDir"
fi

# Create the unified directory structure
echo "--- Creating package structure ---"
mkdir -p "$installDir/include"
mkdir -p "$installDir/cmake"
mkdir -p "$installDir/debug/lib"
mkdir -p "$installDir/release/lib"

# --- Copy Debug Files ---
echo "--- Copying Debug files... ---"
# Copy all static .a libraries
cp "$tempInstallDebug"/lib/*.a "$installDir/debug/lib/"

# --- Copy Release Files ---
echo "--- Copying Release files... ---"
cp "$tempInstallRelease"/lib/*.a "$installDir/release/lib/"

# --- Copy Include and CMake Files ---
echo "--- Copying include headers... ---"
cp -r "$tempInstallRelease"/include/* "$installDir/include/"

cmakeModulePath="$scriptDir/$cmakeModule"
if [ ! -f "$cmakeModulePath" ]; then
    echo -e "${YELLOW}Warning: Could not find '$cmakeModule'. Skipping. Make sure it's in the same directory as this script if needed.${RESET}"
else
    cp "$cmakeModulePath" "$installDir/cmake/$cmakeModule"
fi

# --- Packaging Step ---
echo -e "${YELLOW}--- Creating PackageRootDir: $packageDirAbs ---${RESET}"
mkdir -p "$packageDirAbs"

echo -e "${YELLOW}\n--- Creating the redis-plus-plus distributable package... ---${RESET}"
# -C changes directory *before* tarring, so the tarball has $baseName as the root
tar -czf "$packagePath" -C "$installDirAbs" "$baseName"

# --- Final Cleanup ---
echo -e "${YELLOW}\n--- Cleaning up temporary build directories ---${RESET}"
rm -rf "$tempInstallRelease"
rm -rf "$tempInstallDebug"
rm -rf "$buildDirAbs/hiredis_build_debug"
rm -rf "$buildDirAbs/hiredis_build_release"
rm -rf "$buildDirAbs/redispp_build_debug"
rm -rf "$buildDirAbs/redispp_build_release"

echo -e "${GREEN}\n--- redis-plus-plus Build Complete! ---${RESET}"
echo -e "${GREEN}Package ready for upload: $packagePath${RESET}"
