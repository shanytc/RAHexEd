/*
 * test_host.c - Minimal test host for RAHexEd64.dll
 *
 * Loads the hex editor DLL, creates a main window with a RAHEXEDIT control,
 * and supports File > Open to stream binary files into the editor.
 *
 * Build: build_test.bat
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <commdlg.h>
#include <stdio.h>

/* --- Hex editor messages (from RAHexEd.Inc) --- */
#define HEM_BASE        (WM_USER + 1000)
#define HEM_SETFONT     (HEM_BASE + 1)
#define HEM_SETCOLOR    (HEM_BASE + 3)
#define HEM_SELBARWIDTH (HEM_BASE + 12)

/* RichEdit-compatible stream messages */
#define EM_STREAMIN     0x0449
#define EM_STREAMOUT    0x044A
#define SF_TEXT         1

/* Menu IDs */
#define IDM_OPEN        1001
#define IDM_EXIT        1002

/* --- EDITSTREAM for EM_STREAMIN (matches RAHexEd DLL win64.inc layout) --- */
typedef struct {
    DWORD_PTR dwCookie;
    DWORD     dwError;
    DWORD     pad;
    DWORD (CALLBACK *pfnCallback)(DWORD_PTR, LPBYTE, LONG, LONG*);
} HEXEDITSTREAM;

/* --- HEFONT for HEM_SETFONT (matches RAHexEd.Inc) --- */
typedef struct {
    void *hFont;
    void *hLnrFont;
} HEFONT;

/* --- Globals --- */
static HWND   g_hHexEd;
static HMENU  g_hMenu;
static HMODULE g_hDll;
static HFONT  g_hFont;
static HFONT  g_hLnrFont;

static const char CLASS_NAME[]   = "TestHostWnd";
static const char HEXED_CLASS[]  = "RAHEXEDIT";

/* --- StreamInProc: callback for EM_STREAMIN (mirrors FileIO.asm) --- */
static DWORD CALLBACK StreamInProc(DWORD_PTR dwCookie, LPBYTE pbBuff, LONG cb, LONG *pcb)
{
    BOOL ok = ReadFile((HANDLE)dwCookie, pbBuff, (DWORD)cb, (LPDWORD)pcb, NULL);
    return !ok;  /* 0 = success, non-zero = error */
}

/* --- Open a file and stream it into the hex editor --- */
static void DoFileOpen(HWND hWnd)
{
    char szFile[MAX_PATH] = {0};
    OPENFILENAMEA ofn = {0};
    HANDLE hFile;
    HEXEDITSTREAM es = {0};

    ofn.lStructSize = sizeof(ofn);
    ofn.hwndOwner   = hWnd;
    ofn.lpstrFilter = "All Files (*.*)\0*.*\0";
    ofn.lpstrFile   = szFile;
    ofn.nMaxFile    = MAX_PATH;
    ofn.Flags       = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;

    if (!GetOpenFileNameA(&ofn))
        return;

    hFile = CreateFileA(szFile, GENERIC_READ, FILE_SHARE_READ, NULL,
                        OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (hFile == INVALID_HANDLE_VALUE) {
        MessageBoxA(hWnd, "Failed to open file.", "Error", MB_ICONERROR);
        return;
    }

    es.dwCookie    = (DWORD_PTR)hFile;
    es.pfnCallback = StreamInProc;

    SendMessage(g_hHexEd, EM_STREAMIN, SF_TEXT, (LPARAM)&es);
    CloseHandle(hFile);

    /* Show filename in title bar */
    {
        char title[MAX_PATH + 32];
        _snprintf(title, sizeof(title), "HexEd Test - %s", szFile);
        SetWindowTextA(hWnd, title);
    }
}

/* --- Build a simple menu bar --- */
static HMENU CreateMainMenu(void)
{
    HMENU hMenuBar  = CreateMenu();
    HMENU hFileMenu = CreatePopupMenu();

    AppendMenuA(hFileMenu, MF_STRING, IDM_OPEN, "&Open...\tCtrl+O");
    AppendMenuA(hFileMenu, MF_SEPARATOR, 0, NULL);
    AppendMenuA(hFileMenu, MF_STRING, IDM_EXIT, "E&xit");
    AppendMenuA(hMenuBar, MF_POPUP, (UINT_PTR)hFileMenu, "&File");

    return hMenuBar;
}

/* --- Main window procedure --- */
static LRESULT CALLBACK WndProc(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam)
{
    switch (msg) {
    case WM_CREATE:
        g_hHexEd = CreateWindowExA(
            WS_EX_CLIENTEDGE,
            HEXED_CLASS,
            NULL,
            WS_CHILD | WS_VISIBLE,
            0, 0, 100, 100,
            hWnd,
            (HMENU)100,
            GetModuleHandle(NULL),
            NULL);
        if (!g_hHexEd) {
            char buf[256];
            _snprintf(buf, sizeof(buf),
                "CreateWindowEx(\"%s\") failed.\nGetLastError() = %lu",
                HEXED_CLASS, GetLastError());
            MessageBoxA(hWnd, buf, "Error", MB_ICONERROR);
        } else {
            /* Create monospace fonts and send HEM_SETFONT */
            HEFONT hf;
            g_hFont = CreateFontA(-14, 0, 0, 0, FW_NORMAL, 0, 0, 0,
                DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                DEFAULT_QUALITY, FIXED_PITCH | FF_MODERN, "Courier New");
            g_hLnrFont = CreateFontA(-12, 0, 0, 0, FW_NORMAL, 0, 0, 0,
                DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                DEFAULT_QUALITY, FIXED_PITCH | FF_MODERN, "Courier New");
            hf.hFont    = g_hFont;
            hf.hLnrFont = g_hLnrFont;
            SendMessage(g_hHexEd, HEM_SETFONT, 0, (LPARAM)&hf);
        }
        return 0;

    case WM_SIZE:
        if (g_hHexEd)
            MoveWindow(g_hHexEd, 0, 0, LOWORD(lParam), HIWORD(lParam), TRUE);
        return 0;

    case WM_COMMAND:
        switch (LOWORD(wParam)) {
        case IDM_OPEN:
            DoFileOpen(hWnd);
            return 0;
        case IDM_EXIT:
            DestroyWindow(hWnd);
            return 0;
        }
        break;

    case WM_DESTROY:
        if (g_hFont)    DeleteObject(g_hFont);
        if (g_hLnrFont) DeleteObject(g_hLnrFont);
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcA(hWnd, msg, wParam, lParam);
}

/* --- Entry point --- */
int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrev, LPSTR lpCmd, int nShow)
{
    WNDCLASSEXA wc = {0};
    HWND hWnd;
    MSG msg;
    char dbg[512];

    (void)hPrev;
    (void)lpCmd;

    /* Load the hex editor DLL */
    g_hDll = LoadLibraryA("RAHexEd64.dll");
    if (!g_hDll) {
        _snprintf(dbg, sizeof(dbg),
            "LoadLibrary(\"RAHexEd64.dll\") failed.\nGetLastError() = %lu\n\n"
            "Make sure RAHexEd64.dll is in the same directory as this exe.",
            GetLastError());
        MessageBoxA(NULL, dbg, "Fatal Error", MB_ICONERROR);
        return 1;
    }

    /* Debug: verify RAHEXEDIT class was registered */
    {
        WNDCLASSEXA probe = {0};
        probe.cbSize = sizeof(probe);
        if (!GetClassInfoExA(g_hDll, HEXED_CLASS, &probe)) {
            _snprintf(dbg, sizeof(dbg),
                "DLL loaded OK at %p, but \"%s\" class NOT registered.\n"
                "GetLastError() = %lu",
                (void*)g_hDll, HEXED_CLASS, GetLastError());
            MessageBoxA(NULL, dbg, "Warning", MB_ICONWARNING);
        } else {
            _snprintf(dbg, sizeof(dbg),
                "DLL loaded at %p\n\"%s\" class registered OK.\n"
                "WndProc = %p, hInstance = %p",
                (void*)g_hDll, HEXED_CLASS,
                (void*)probe.lpfnWndProc, (void*)probe.hInstance);
            OutputDebugStringA(dbg);
        }
    }

    /* Register our main window class */
    wc.cbSize        = sizeof(wc);
    wc.style         = CS_HREDRAW | CS_VREDRAW;
    wc.lpfnWndProc   = WndProc;
    wc.hInstance      = hInstance;
    wc.hCursor       = LoadCursor(NULL, IDC_ARROW);
    wc.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1);
    wc.lpszClassName  = CLASS_NAME;
    RegisterClassExA(&wc);

    /* Create main window */
    g_hMenu = CreateMainMenu();
    hWnd = CreateWindowExA(
        0, CLASS_NAME, "HexEd Test Host",
        WS_OVERLAPPEDWINDOW,
        CW_USEDEFAULT, CW_USEDEFAULT, 900, 600,
        NULL, g_hMenu, hInstance, NULL);

    if (!hWnd) {
        MessageBoxA(NULL, "Failed to create main window.", "Fatal", MB_ICONERROR);
        return 1;
    }

    ShowWindow(hWnd, nShow);
    UpdateWindow(hWnd);

    /* Message loop */
    while (GetMessage(&msg, NULL, 0, 0) > 0) {
        TranslateMessage(&msg);
        DispatchMessage(&msg);
    }

    FreeLibrary(g_hDll);
    return (int)msg.wParam;
}
