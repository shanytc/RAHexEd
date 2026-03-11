# RAHexEd

A Win32/Win64 hex editor custom control written in x86/x64 assembly. Originally created by KetilO (2003-2005) as part of the [RadASM](https://www.assembly.com.br/projects/projects.html) IDE project, this fork adds a native x64 port using the UASM assembler.

## Overview

RAHexEd is a Windows custom control (DLL) that provides a full-featured hex editor widget. It registers the `RAHEXEDIT` window class and can be embedded in any Win32 application via `CreateWindowEx`. The control supports:

- Hex + ASCII side-by-side display with address column
- Selection, copy/cut/paste via clipboard
- Undo/redo
- Insert and overwrite modes
- Bookmarks
- Find (hex and ASCII)
- Split view
- Line numbers
- Customizable colors and fonts
- RichEdit-compatible `EM_STREAMIN`/`EM_STREAMOUT` for file I/O

## Project Structure

```
HexEd/
  RAHexEd/            - Hex editor custom control DLL (assembly source)
    RAHexEd.Asm       - Main file: window proc, message handling, control creation
    RAHexEdDll.Asm    - DLL entry point
    Paint.asm         - Hex display painting (HexPaint, HexLine, HexByte, etc.)
    Edit.asm          - Data operations (StreamIn/Out, InsertChars, DeleteChars)
    Caret.asm         - Caret positioning and scrolling
    Bookmark.asm      - Bookmark management
    ClipBoard.asm     - Clipboard operations
    Find.asm          - Search functionality
    Misc.asm          - Font setup, DwToAscii, selection change notifications
    Undo.asm          - Undo/redo system
    compat.inc        - Architecture abstraction (pax/pbx/psi/pdi, PDATA, PARG)
    win64.inc         - Win64 struct definitions and API prototypes
    Data.inc          - Data structures (EDIT, HEEDT, HEBRUSH, etc.)
    _build32.bat      - Build script for 32-bit DLL (MASM 6.14 / ml.exe)
    _build64.bat      - Build script for 64-bit DLL (UASM 2.57 / uasm64.exe)
    uasm/             - UASM 2.57 assembler (x64)
  RAHexEd.Inc         - Public include file (messages, styles, structures)
  HexEd/              - Sample host application (RadASM project, 32-bit)
  TestHost/           - Minimal x64 test host (C)
    test_host.c       - Creates main window, loads DLL, streams files
    build_test.bat    - Build script (MSVC cl.exe)
  Lib/                - Library output directory
```

## Building

### Prerequisites

- **32-bit DLL**: [MASM32 SDK](https://www.masm32.com/) installed to `C:\masm32`
- **64-bit DLL**: Visual Studio 2022 (for linker and Windows SDK), UASM 2.57 (included in `RAHexEd/uasm/`)
- **Test host**: Visual Studio 2022 (MSVC C compiler)

### Build the 32-bit DLL

```bat
cd RAHexEd
_build32.bat
```

Produces `RAHexEd.dll`.

### Build the 64-bit DLL

```bat
cd RAHexEd
_build64.bat
```

Produces `RAHexEd64.dll`.

### Build the test host

```bat
cd TestHost
build_test.bat
```

Compiles `test_host.c` and copies `RAHexEd64.dll` into the TestHost directory. Run `test_host.exe` and use File > Open to load a binary file.

## Usage

Load the DLL and create the control:

```c
/* Load the DLL (registers RAHEXEDIT class) */
HMODULE hDll = LoadLibrary("RAHexEd64.dll");  /* or RAHexEd.dll for 32-bit */

/* Create the hex editor control */
HWND hHexEd = CreateWindowEx(
    WS_EX_CLIENTEDGE, "RAHEXEDIT", NULL,
    WS_CHILD | WS_VISIBLE,
    0, 0, 800, 600,
    hParent, (HMENU)100, hInstance, NULL);

/* Set a monospace font */
HEFONT hf = { hFont, hLnrFont };
SendMessage(hHexEd, HEM_SETFONT, 0, (LPARAM)&hf);

/* Stream in a file */
EDITSTREAM es = { (DWORD_PTR)hFile, 0, 0, StreamInProc };
SendMessage(hHexEd, EM_STREAMIN, SF_TEXT, (LPARAM)&es);
```

### Window Styles

| Style                      | Effect                          |
|----------------------------|---------------------------------|
| `HEX_STYLE_NOSPLITT`      | No split button                 |
| `HEX_STYLE_NOLINENUMBER`  | No line number button           |
| `HEX_STYLE_NOHSCROLL`     | No horizontal scrollbar         |
| `HEX_STYLE_NOVSCROLL`     | No vertical scrollbar           |
| `HEX_STYLE_NOSIZEGRIP`    | No size grip                    |
| `HEX_STYLE_NOSTATE`       | No changed state indicator      |
| `HEX_STYLE_NOADDRESS`     | No address field                |
| `HEX_STYLE_NOASCII`       | No ASCII field                  |
| `HEX_STYLE_NOUPPERCASE`   | Lowercase hex letters           |
| `HEX_STYLE_READONLY`      | Read-only mode                  |

### Messages

The control responds to standard edit messages (`EM_STREAMIN`, `EM_STREAMOUT`, `EM_UNDO`, `EM_REDO`, `WM_COPY`, `WM_CUT`, `WM_PASTE`, etc.) and custom `HEM_*` messages for font, color, bookmark, and layout control. See `RAHexEd.Inc` and `RAHexEd.txt` for the full message reference.

## x64 Port Notes

The x64 port uses `compat.inc` to abstract pointer-width differences:

| Abstraction | x86 | x64 |
|---|---|---|
| `pax`, `pbx`, `psi`, `pdi` | `eax`, `ebx`, `esi`, `edi` | `rax`, `rbx`, `rsi`, `rdi` |
| `PDATA` | `dd` | `dq` |
| `PARG` | `DWORD` | `QWORD` |

Key porting considerations:
- UASM does not auto-save register parameters (RCX/RDX/R8/R9) to the shadow space. Every proc with parameters needs explicit `mov paramName, reg` saves inside `IFDEF RAX64` blocks.
- 32-bit register moves (`mov esi, val`) zero-extend and destroy the upper 32 bits. Pointer arithmetic must use pointer-width registers.
- Win64 struct padding follows C alignment rules. Members only need padding to satisfy their own alignment, not 8-byte alignment for everything.

## License

Original code by KetilO (2003-2005). See the [RadASM project page](https://www.assembly.com.br/projects/projects.html) for details.
