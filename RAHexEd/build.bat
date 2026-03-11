@echo off
setlocal enabledelayedexpansion

:: RAHexEd build script - builds 32-bit and/or 64-bit DLL
:: Usage: build.bat x86   -> RAHexEd.dll
::        build.bat x64   -> RAHexEd64.dll
::        build.bat all   -> both

set "VCVARS=C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Auxiliary\Build\vcvarsall.bat"
set "WINSDK_LIB=C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0"
set "MASM32=C:\masm32"

if "%1"=="" (
    echo Usage: build.bat [x86^|x64^|all]
    exit /b 1
)

if /I "%1"=="all" (
    call :build_x86
    if errorlevel 1 exit /b 1
    call :build_x64
    exit /b %errorlevel%
)
if /I "%1"=="x86" (
    call :build_x86
    exit /b %errorlevel%
)
if /I "%1"=="x64" (
    call :build_x64
    exit /b %errorlevel%
)

echo Unknown target: %1
exit /b 1

:: ============================================================
:build_x86
:: ============================================================
echo.
echo ========== Building 32-bit RAHexEd.dll ==========
echo.

:: Assemble with MASM32 ml.exe
"%MASM32%\bin\ml.exe" /c /coff /DDLL /I"%MASM32%\include" /I.. RAHexEd.Asm
if errorlevel 1 (
    echo ERROR: 32-bit assembly failed
    exit /b 1
)

:: Assemble resource
rc.exe /fo RAHexEd.res RAHexEd.rc 2>nul
if not exist RAHexEd.res (
    "%MASM32%\bin\rc.exe" /fo RAHexEd.res RAHexEd.rc
)

:: Link
"%MASM32%\bin\link.exe" /SUBSYSTEM:WINDOWS /DLL /DEF:RAHexEd.def /OUT:RAHexEd.dll RAHexEd.obj RAHexEd.res /LIBPATH:"%MASM32%\lib" kernel32.lib user32.lib gdi32.lib comctl32.lib
if errorlevel 1 (
    echo ERROR: 32-bit link failed
    exit /b 1
)

echo.
echo SUCCESS: RAHexEd.dll (32-bit) built
exit /b 0

:: ============================================================
:build_x64
:: ============================================================
echo.
echo ========== Building 64-bit RAHexEd64.dll ==========
echo.

:: Set up VS2022 x64 environment
call "%VCVARS%" x64 >nul 2>&1

:: Assemble with ml64.exe
ml64.exe /c /DDLL /DRAX64 /I.. RAHexEd.Asm
if errorlevel 1 (
    echo ERROR: 64-bit assembly failed
    exit /b 1
)

:: Assemble resource
rc.exe /fo RAHexEd.res RAHexEd.rc

:: Link with Windows SDK x64 libs
link.exe /SUBSYSTEM:WINDOWS /DLL /LARGEADDRESSAWARE /DEF:RAHexEd.def /ENTRY:DllEntry /OUT:RAHexEd64.dll RAHexEd.obj RAHexEd.res /LIBPATH:"%WINSDK_LIB%\um\x64" /LIBPATH:"%WINSDK_LIB%\ucrt\x64" kernel32.lib user32.lib gdi32.lib comctl32.lib
if errorlevel 1 (
    echo ERROR: 64-bit link failed
    exit /b 1
)

echo.
echo SUCCESS: RAHexEd64.dll (64-bit) built
exit /b 0
