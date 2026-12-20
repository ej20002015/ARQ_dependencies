## buf

Create zipped packages for the buf CLI (Protobuf breaking-change detection), from the official release binaries. The download is checked against the release's `sha256.txt`.

### Windows

`./download-windows.ps1 -Version 1.76.0 -BuildRootDir ../.build -InstallRootDir ../.install -PackageRootDir ../.package`

### Linux

`./download-linux.sh -v 1.76.0 -b ../.build -i ../.install -p ../.package`
