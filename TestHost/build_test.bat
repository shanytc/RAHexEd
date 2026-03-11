@echo off
cd /d "%~dp0"
echo --- Setting up x64 environment ---
call "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Auxiliary\Build\vcvarsall.bat" x64 >nul 2>&1
echo --- Compiling test_host.c ---
cl.exe /W3 /Zi test_host.c /link /SUBSYSTEM:WINDOWS user32.lib kernel32.lib gdi32.lib comdlg32.lib
if errorlevel 1 (
    echo COMPILE FAILED
    exit /b 1
)
echo --- Copying RAHexEd64.dll ---
copy /Y ..\RAHexEd\RAHexEd64.dll . >nul
echo --- BUILD SUCCESS: test_host.exe ---
