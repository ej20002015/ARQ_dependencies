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

librdkafka linux build instructions can be found [here](https://github.com/confluentinc/librdkafka/blob/master/README.md)

#### Running

Build, install and create librdkafka tarball package by running:

`./build-linux.sh -v v2.12.0 -b ../.build -i ../.install -p ../.package`