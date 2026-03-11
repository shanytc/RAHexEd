@echo off
cd /d "%~dp0"
call "C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Auxiliary\Build\vcvarsall.bat" x64 >nul 2>&1
echo === EXPORTS ===
dumpbin /exports ..\RAHexEd\RAHexEd64.dll
echo === ENTRY POINT (from headers) ===
dumpbin /headers ..\RAHexEd\RAHexEd64.dll | findstr /i "entry point"
echo === DISASM of DllEntry ===
dumpbin /disasm ..\RAHexEd\RAHexEd64.dll > disasm_out.txt
echo Disasm written to disasm_out.txt
