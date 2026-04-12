## redis-plus-plus

### Windows

redis-plus-plus windows build instructions can be found [here](https://github.com/sewenew/redis-plus-plus?tab=readme-ov-file#build-with-visual-studio)

#### Prerequisites

- Git
- Visual Studio 2026
- CMake

#### Running

Build, install and create zip by running:

`./build-windows.ps1 -Version 1.3.15 -InstallRootDir ../.install -PackageRootDir ../.package`

### Linux

redis-plus-plus linux build instructions can be found [here](https://github.com/sewenew/redis-plus-plus?tab=readme-ov-file#install-redis-plus-plus)

#### Running

Build, install and create librdkafka tarball package by running:

`./build-linux.sh -v 1.3.15 -b ../.build -i ../.install -p ../.package`
