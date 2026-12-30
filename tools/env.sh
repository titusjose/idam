# Source this in Git Bash before running blood. Tools, caches, temporary files and build output are all on D:.
export PATH="/d/Tools/Blood/bin:/d/Tools/LLVM/bin:$PATH"
export BLOOD_CC='D:\Tools\LLVM\bin\clang.exe' BLOOD_DB='D:\Tools\blood-db-disk'
export BLOOD_CACHE_DIR='D:\Tools\blood-cache' BLOOD_PKG_CACHE='D:\Tools\blood-pkgs'
export TEMP='D:\Tools\tmp' TMP='D:\Tools\tmp' TMPDIR=/d/Tools/tmp
# Visual Studio 2019 on D:, as its x64 Native Tools prompt sets it (needed for C sources, such as those of pkg/ui)
export INCLUDE='D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\ATLMFC\include;D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\include;C:\Program Files (x86)\Windows Kits\NETFXSDK\4.8\include\um;D:\Windows Kits\10\include\10.0.19041.0\ucrt;D:\Windows Kits\10\include\10.0.19041.0\shared;D:\Windows Kits\10\include\10.0.19041.0\um;D:\Windows Kits\10\include\10.0.19041.0\winrt;D:\Windows Kits\10\include\10.0.19041.0\cppwinrt'
export LIB='D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\ATLMFC\lib\x64;D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\lib\x64;C:\Program Files (x86)\Windows Kits\NETFXSDK\4.8\lib\um\x64;D:\Windows Kits\10\lib\10.0.19041.0\ucrt\x64;D:\Windows Kits\10\lib\10.0.19041.0\um\x64'
export LIBPATH='D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\ATLMFC\lib\x64;D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\lib\x64;D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\lib\x86\store\references;D:\Windows Kits\10\UnionMetadata\10.0.19041.0;D:\Windows Kits\10\References\10.0.19041.0;C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
export UCRTVersion='10.0.19041.0'
export UniversalCRTSdkDir='D:\Windows Kits\10\'
export VCINSTALLDIR='D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\'
export VCToolsInstallDir='D:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Tools\MSVC\14.28.29333\'
export VCToolsVersion='14.28.29333'
export VSCMD_ARG_TGT_ARCH='x64'
export WindowsSdkDir='D:\Windows Kits\10\'
export WindowsSDKVersion='10.0.19041.0\'
# OUT holds the app and nothing else; DEV what is only for building and testing it
export BLOOD_JOBS=2 OUT='D:\Tools\blood-out\disk-space' DEV='D:\Tools\blood-out\disk-space-dev'
mkdir -p /d/Tools/blood-out/disk-space /d/Tools/blood-out/disk-space-dev
