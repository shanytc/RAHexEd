@echo off
cd /d C:\Users\shany\Projects\HexEd\RAHexEd
echo --- Setting up x64 environment ---
call "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Auxiliary\Build\vcvarsall.bat" x64 >nul 2>&1
echo --- Assembling 64-bit with UASM ---
uasm\uasm64.exe /c /win64 /DDLL /DRAX64 /I.. RAHexEd.Asm
if errorlevel 1 (
    echo ASSEMBLY FAILED
    exit /b 1
)
echo --- Assembly OK, compiling resource ---
rc.exe /fo RAHexEd.res RAHexEd.rc
echo --- Linking ---
set WINSDK_LIB=C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0
link.exe /SUBSYSTEM:WINDOWS /DLL /LARGEADDRESSAWARE /DEF:RAHexEd.def /ENTRY:DllEntry /OUT:RAHexEd64.dll RAHexEd.obj RAHexEd.res /LIBPATH:"%WINSDK_LIB%\um\x64" /LIBPATH:"%WINSDK_LIB%\ucrt\x64" kernel32.lib user32.lib gdi32.lib comctl32.lib
if errorlevel 1 (
    echo LINK FAILED
    exit /b 1
)
echo --- BUILD SUCCESS: RAHexEd64.dll ---
