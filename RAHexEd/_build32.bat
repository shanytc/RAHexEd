@echo off
cd /d C:\Users\shany\Projects\HexEd\RAHexEd
echo --- Assembling 32-bit ---
C:\masm32\bin\ml.exe /c /coff /DDLL /IC:\masm32\include /I.. RAHexEd.Asm
if errorlevel 1 (
    echo ASSEMBLY FAILED
    exit /b 1
)
echo --- Assembly OK, compiling resource ---
C:\masm32\bin\rc.exe /fo RAHexEd.res RAHexEd.rc
echo --- Linking ---
C:\masm32\bin\link.exe /SUBSYSTEM:WINDOWS /DLL /DEF:RAHexEd.def /OUT:RAHexEd.dll RAHexEd.obj RAHexEd.res /LIBPATH:C:\masm32\lib kernel32.lib user32.lib gdi32.lib comctl32.lib
if errorlevel 1 (
    echo LINK FAILED
    exit /b 1
)
echo --- BUILD SUCCESS: RAHexEd.dll ---
