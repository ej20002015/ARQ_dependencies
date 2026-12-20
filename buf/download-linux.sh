#!/bin/bash
#
# This script downloads the buf CLI release binary and packages it into a
# distributable tar.gz file with a specific, clean directory structure for CMake.

# --- Error Handling ---
set -e
set -u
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
    echo "  -v    Version of buf, e.g., '1.76.0'"
    echo "  -b    Root directory for build outputs (downloading)"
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

if [ -z "${Version-}" ] || [ -z "${BuildRootDir-}" ] || [ -z "${InstallRootDir-}" ] || [ -z "${PackageRootDir-}" ]; then
    echo -e "${RED}Error: All parameters (-v, -b, -i, -p) are mandatory.${RESET}"
    usage
fi

# --- Check for Dependencies ---
for cmd in wget tar sha256sum; do
    if ! command -v $cmd &> /dev/null; then
        echo -e "${RED}Error: Required command '$cmd' is not found. Please install it.${RESET}"
        exit 1
    fi
done

# --- Configuration ---
versionNumber="${Version#v}"
baseName="buf-$versionNumber-linux-x64"
assetName="buf-Linux-x86_64"
releaseUrl="https://github.com/bufbuild/buf/releases/download/v$versionNumber"
scriptDir=$(dirname "$(realpath "$0")")

mkdir -p "$BuildRootDir" "$InstallRootDir" "$PackageRootDir"
buildDir="$(realpath "$BuildRootDir")/$baseName"
installDirAbs=$(realpath "$InstallRootDir")
installDir="$installDirAbs/$baseName"
packagePath="$(realpath "$PackageRootDir")/$baseName.tar.gz"

# --- 1. Download buf ---
mkdir -p "$buildDir"
if [ -f "$buildDir/$assetName" ]; then
    echo -e "${YELLOW}--- Skipping buf download, using existing binary ---${RESET}"
else
    echo -e "${YELLOW}--- Downloading buf $versionNumber ---${RESET}"
    wget -O "$buildDir/$assetName" "$releaseUrl/$assetName"
fi

# --- 2. Verify checksum ---
wget -q -O "$buildDir/sha256.txt" "$releaseUrl/sha256.txt"
(cd "$buildDir" && grep "  $assetName\$" sha256.txt | sha256sum -c -) || {
    echo -e "${RED}Error: checksum of $assetName does not match sha256.txt.${RESET}"
    exit 1
}

# --- 3. Assemble package structure ---
echo -e "${YELLOW}--- Assembling final package structure at: $installDir ---${RESET}"
rm -rf "$installDir"
mkdir -p "$installDir/buf" "$installDir/cmake"
cp "$buildDir/$assetName" "$installDir/buf/buf"
chmod +x "$installDir/buf/buf"

"$installDir/buf/buf" --version > /dev/null || {
    echo -e "${RED}Error: '$installDir/buf/buf --version' command failed - package was not assembled correctly.${RESET}"
    exit 1
}

cp "$scriptDir/buf.cmake" "$installDir/cmake/buf.cmake"

# --- 4. Packaging Step ---
echo -e "${YELLOW}--- Creating the buf distributable package... ---${RESET}"
tar -czf "$packagePath" -C "$installDirAbs" "$baseName"

echo -e "${GREEN}\n--- buf Download Complete! ---${RESET}"
echo -e "${GREEN}Package ready for upload: $packagePath${RESET}"
