; win64.inc - Windows x64 definitions for RAHexEd
; Only the subset actually used by this project.

option casemap:none

; ---- Basic types ----
TRUE            equ 1
FALSE           equ 0
NULL            equ 0

HINSTANCE       typedef QWORD
HWND            typedef QWORD
HDC             typedef QWORD
HANDLE          typedef QWORD
HBRUSH          typedef QWORD
HFONT           typedef QWORD
HPEN            typedef QWORD
HBITMAP         typedef QWORD
HCURSOR         typedef QWORD
HICON           typedef QWORD
HIMAGELIST      typedef QWORD
HRGN            typedef QWORD
HMENU           typedef QWORD
HGLOBAL         typedef QWORD
LPSTR           typedef QWORD
LPCSTR          typedef QWORD
LPVOID          typedef QWORD
UINT            typedef DWORD
BOOL            typedef DWORD
COLORREF        typedef DWORD
WPARAM          typedef QWORD
LPARAM          typedef QWORD
LRESULT         typedef QWORD

; ---- Structures ----
POINT struct
    x           dd ?
    y           dd ?
POINT ends

RECT struct
    left        dd ?
    top         dd ?
    right       dd ?
    bottom      dd ?
RECT ends

WNDCLASSEX struct
    cbSize      dd ?
    style       dd ?
    lpfnWndProc dq ?
    cbClsExtra  dd ?
    cbWndExtra  dd ?
    hInstance   dq ?
    hIcon       dq ?
    hCursor     dq ?
    hbrBackground dq ?
    lpszMenuName  dq ?
    lpszClassName dq ?
    hIconSm     dq ?
WNDCLASSEX ends

WNDCLASSEXA     typedef WNDCLASSEX

PAINTSTRUCT struct
    hdc         dq ?
    fErase      dd ?
    rcPaint     RECT <>
    fRestore    dd ?
    fIncUpdate  dd ?
    rgbReserved db 32 dup(?)
PAINTSTRUCT ends

SCROLLINFO struct
    cbSize      dd ?
    fMask       dd ?
    nMin        dd ?
    nMax        dd ?
    nPage       dd ?
    nPos        dd ?
    nTrackPos   dd ?
SCROLLINFO ends

NMHDR struct
    hwndFrom    dq ?
    idFrom      dq ?
    _code       dd ?
                dd ?            ; padding
NMHDR ends

CHARRANGE struct
    cpMin       dd ?
    cpMax       dd ?
CHARRANGE ends

EDITSTREAM struct
    dwCookie    dq ?            ; offset 0,  size 8
    dwError     dd ?            ; offset 8,  size 4
                dd ?            ; offset 12, padding
    pfnCallback dq ?            ; offset 16, size 8
EDITSTREAM ends                 ; total 24 bytes

FINDTEXTEX struct
    chrg        CHARRANGE <>
    lpstrText   dq ?
    chrgText    CHARRANGE <>
FINDTEXTEX ends

TEXTMETRIC struct
    tmHeight            dd ?
    tmAscent            dd ?
    tmDescent           dd ?
    tmInternalLeading   dd ?
    tmExternalLeading   dd ?
    tmAveCharWidth      dd ?
    tmMaxCharWidth      dd ?
    tmWeight            dd ?
    tmOverhang          dd ?
    tmDigitizedAspectX  dd ?
    tmDigitizedAspectY  dd ?
    tmFirstChar         db ?
    tmLastChar          db ?
    tmDefaultChar       db ?
    tmBreakChar         db ?
    tmItalic            db ?
    tmUnderlined        db ?
    tmStruckOut         db ?
    tmPitchAndFamily    db ?
    tmCharSet           db ?
                        db 3 dup(?)     ; padding
TEXTMETRIC ends

TOOLINFO struct
    cbSize      dd ?
    uFlags      dd ?
    hWnd        dq ?
    uId         dq ?
    rect_       RECT <>
    hInst       dq ?
    lpszText    dq ?
    lParam      dq ?
    lpReserved  dq ?
TOOLINFO ends

DRAWTEXTPARAMS struct
    cbSize      dd ?
    iTabLength  dd ?
    iLeftMargin dd ?
    iRightMargin dd ?
    uiLengthDrawn dd ?
DRAWTEXTPARAMS ends

; ---- Window Messages ----
WM_CREATE       equ 0001h
WM_DESTROY      equ 0002h
WM_SIZE         equ 0005h
WM_SETFOCUS     equ 0007h
WM_KILLFOCUS    equ 0008h
WM_PAINT        equ 000Fh
WM_CLOSE        equ 0010h
WM_COMMAND      equ 0111h
WM_HSCROLL      equ 0114h
WM_VSCROLL      equ 0115h
WM_MOUSEMOVE    equ 0200h
WM_LBUTTONDOWN  equ 0201h
WM_LBUTTONUP    equ 0202h
WM_LBUTTONDBLCLK equ 0203h
WM_MOUSEWHEEL   equ 020Ah
WM_KEYDOWN      equ 0100h
WM_CHAR         equ 0102h
WM_SETFONT      equ 0030h
WM_GETDLGCODE   equ 0087h
WM_STYLECHANGED equ 007Dh
WM_NOTIFY       equ 004Eh
WM_COPY         equ 0301h
WM_CUT          equ 0300h
WM_PASTE        equ 0302h
WM_CLEAR        equ 0303h
WM_USER         equ 0400h

; ---- Edit Messages ----
EM_STREAMIN         equ 0449h
EM_STREAMOUT        equ 044Ah
EM_GETMODIFY        equ 00B8h
EM_SETMODIFY        equ 00B9h
EM_EXGETSEL         equ 0434h
EM_EXSETSEL         equ 0437h
EM_GETSELTEXT       equ 043Eh
EM_SCROLLCARET      equ 00B7h
EM_REPLACESEL       equ 00C2h
EM_FINDTEXTEX       equ 044Fh
EM_CANPASTE         equ 0432h
EM_CANREDO          equ 0455h
EM_REDO             equ 0454h
EM_CANUNDO          equ 00C6h
EM_UNDO             equ 00C7h
EM_EMPTYUNDOBUFFER  equ 00CDh
EM_GETLINECOUNT     equ 00BAh
EM_LINEINDEX        equ 00BBh

; ---- Styles ----
WS_CHILD            equ 40000000h
WS_VISIBLE          equ 10000000h
WS_CLIPSIBLINGS     equ 04000000h
WS_MAXIMIZE         equ 01000000h
WS_EX_CLIENTEDGE    equ 00000200h
CS_GLOBALCLASS      equ 4000h
CS_HREDRAW          equ 0002h
CS_VREDRAW          equ 0001h
CS_DBLCLKS          equ 0008h
SS_NOTIFY           equ 0100h
SBS_VERT            equ 0001h
SBS_HORZ            equ 0000h
SBS_SIZEGRIP        equ 0010h
BS_BITMAP           equ 0080h
BS_PUSHLIKE         equ 1000h
BS_AUTOCHECKBOX     equ 0003h

; ---- Scroll bar ----
SB_CTL              equ 2
SB_LINEDOWN         equ 1
SB_LINEUP           equ 0
SB_PAGEDOWN         equ 3
SB_PAGEUP           equ 2
SB_THUMBTRACK       equ 5
SB_THUMBPOSITION    equ 4
SB_TOP              equ 6
SB_BOTTOM           equ 7
SB_LINELEFT         equ 0
SB_LINERIGHT        equ 1
SB_PAGELEFT         equ 2
SB_PAGERIGHT        equ 3
SIF_ALL             equ 17h
SIF_DISABLENOSCROLL equ 8h

; ---- Button Messages ----
BM_SETIMAGE         equ 00F7h
IMAGE_BITMAP        equ 0

; ---- Tooltip ----
TTS_ALWAYSTIP       equ 01h
TTM_ADDTOOL         equ 0404h
TTM_ACTIVATE        equ 0401h
TTF_IDISHWND        equ 01h
TTF_SUBCLASS        equ 10h

; ---- Show Window ----
SW_HIDE             equ 0
SW_SHOWNA           equ 8

; ---- SetWindowPos ----
HWND_TOP            equ 0
SWP_NOSIZE          equ 0001h
SWP_NOMOVE          equ 0002h

; ---- Virtual Keys ----
VK_CONTROL          equ 11h
VK_SHIFT            equ 10h

; ---- DrawText ----
DT_RIGHT            equ 02h
DT_SINGLELINE       equ 20h
DT_BOTTOM           equ 08h
DT_VCENTER          equ 04h

; ---- Clipboard ----
CF_TEXT             equ 1

; ---- Cursor ----
IDC_ARROW           equ 32512
IDC_IBEAM           equ 32513
IDC_WAIT            equ 32514

; ---- Window Long offsets ----
GWL_STYLE           equ -16
GWL_ID              equ -12
GWL_WNDPROC         equ -4
GWL_USERDATA        equ -21
GWLP_WNDPROC        equ -4
GWLP_USERDATA        equ -21

; ---- Memory ----
GMEM_MOVEABLE       equ 0002h
GMEM_ZEROINIT       equ 0040h
GMEM_FIXED          equ 0000h
GMEM_DDESHARE       equ 2000h
GHND                equ 0042h
HEAP_GENERATE_EXCEPTIONS equ 04h
HEAP_NO_SERIALIZE   equ 01h
HEAP_ZERO_MEMORY    equ 08h

; ---- GDI ----
TRANSPARENT         equ 1
PS_SOLID            equ 0
SYSTEM_FIXED_FONT   equ 16

; ---- Notification codes ----
EN_SETFOCUS         equ 0100h
EN_KILLFOCUS        equ 0200h
EN_SELCHANGE        equ 0702h
SEL_TEXT            equ 1
SEL_OBJECT          equ 2

; ---- Dialog codes ----
DLGC_WANTARROWS     equ 0001h
DLGC_WANTCHARS      equ 0080h

; ---- DLL ----
DLL_PROCESS_ATTACH  equ 1
DLL_PROCESS_DETACH  equ 0

; ---- Misc ----
CW_USEDEFAULT       equ 80000000h
MB_OK               equ 0
MB_ICONHAND         equ 10h
SF_TEXT             equ 1
ILC_COLOR4          equ 4
ILD_NORMAL          equ 0

; ---- Stream format ----
; (SF_TEXT already defined above)

; ---- API Prototypes (kernel32) ----
GetProcessHeap PROTO
HeapAlloc PROTO :QWORD,:DWORD,:QWORD
HeapFree PROTO :QWORD,:DWORD,:QWORD
HeapReAlloc PROTO :QWORD,:DWORD,:QWORD,:QWORD
GlobalAlloc PROTO :DWORD,:QWORD
GlobalFree PROTO :QWORD
GlobalLock PROTO :QWORD
GlobalUnlock PROTO :QWORD
GlobalReAlloc PROTO :QWORD,:QWORD,:DWORD
RtlMoveMemory PROTO :QWORD,:QWORD,:QWORD
lstrlenA PROTO :QWORD
lstrlen equ <lstrlenA>

; ---- API Prototypes (user32) ----
RegisterClassExA PROTO :QWORD
RegisterClassEx equ <RegisterClassExA>
DefWindowProcA PROTO :QWORD,:DWORD,:QWORD,:QWORD
DefWindowProc equ <DefWindowProcA>
CreateWindowExA PROTO :DWORD,:QWORD,:QWORD,:DWORD,:DWORD,:DWORD,:DWORD,:DWORD,:QWORD,:QWORD,:QWORD,:QWORD
CreateWindowEx equ <CreateWindowExA>
DestroyWindow PROTO :QWORD
ShowWindow PROTO :QWORD,:DWORD
UpdateWindow PROTO :QWORD
MoveWindow PROTO :QWORD,:DWORD,:DWORD,:DWORD,:DWORD,:DWORD
SetWindowPos PROTO :QWORD,:QWORD,:DWORD,:DWORD,:DWORD,:DWORD,:DWORD
GetWindowLongPtrA PROTO :QWORD,:DWORD
SetWindowLongPtrA PROTO :QWORD,:DWORD,:QWORD
GetParent PROTO :QWORD
GetClientRect PROTO :QWORD,:QWORD
InvalidateRect PROTO :QWORD,:QWORD,:DWORD
ScrollWindow PROTO :QWORD,:DWORD,:DWORD,:QWORD,:QWORD
SetFocus PROTO :QWORD
GetFocus PROTO
SetCapture PROTO :QWORD
ReleaseCapture PROTO
GetKeyState PROTO :DWORD
SendMessageA PROTO :QWORD,:DWORD,:QWORD,:QWORD
SendMessage equ <SendMessageA>
PostMessageA PROTO :QWORD,:DWORD,:QWORD,:QWORD
PostMessage equ <PostMessageA>
CallWindowProcA PROTO :QWORD,:QWORD,:DWORD,:QWORD,:QWORD
CallWindowProc equ <CallWindowProcA>
LoadCursorA PROTO :QWORD,:QWORD
LoadCursor equ <LoadCursorA>
SetCursor PROTO :QWORD
GetCursor PROTO
DestroyCursor PROTO :QWORD
CreateCaret PROTO :QWORD,:QWORD,:DWORD,:DWORD
SetCaretPos PROTO :DWORD,:DWORD
ShowCaret PROTO :QWORD
HideCaret PROTO :QWORD
BeginPaint PROTO :QWORD,:QWORD
EndPaint PROTO :QWORD,:QWORD
GetDC PROTO :QWORD
ReleaseDC PROTO :QWORD,:QWORD
FillRect PROTO :QWORD,:QWORD,:QWORD
CopyRect PROTO :QWORD,:QWORD
ClientToScreen PROTO :QWORD,:QWORD
SetTimer PROTO :QWORD,:QWORD,:DWORD,:QWORD
KillTimer PROTO :QWORD,:QWORD
MessageBeep PROTO :DWORD
MessageBoxA PROTO :QWORD,:QWORD,:QWORD,:DWORD
MessageBox equ <MessageBoxA>
OpenClipboard PROTO :QWORD
CloseClipboard PROTO
EmptyClipboard PROTO
SetClipboardData PROTO :DWORD,:QWORD
GetClipboardData PROTO :DWORD
IsClipboardFormatAvailable PROTO :DWORD
GetScrollInfo PROTO :QWORD,:DWORD,:QWORD
SetScrollInfo PROTO :QWORD,:DWORD,:QWORD,:DWORD
DrawTextA PROTO :QWORD,:QWORD,:DWORD,:QWORD,:DWORD
DrawText equ <DrawTextA>
GetDlgCode PROTO :QWORD

; ---- API Prototypes (gdi32) ----
SelectObject PROTO :QWORD,:QWORD
DeleteObject PROTO :QWORD
CreateSolidBrush PROTO :DWORD
CreatePen PROTO :DWORD,:DWORD,:DWORD
SetBkMode PROTO :QWORD,:DWORD
SetTextColor PROTO :QWORD,:DWORD
TextOutA PROTO :QWORD,:DWORD,:DWORD,:QWORD,:DWORD
TextOut equ <TextOutA>
MoveToEx PROTO :QWORD,:DWORD,:DWORD,:QWORD
LineTo PROTO :QWORD,:DWORD,:DWORD
GetTextExtentPoint32A PROTO :QWORD,:QWORD,:DWORD,:QWORD
GetTextExtentPoint32 equ <GetTextExtentPoint32A>
CreateRectRgn PROTO :DWORD,:DWORD,:DWORD,:DWORD
SelectClipRgn PROTO :QWORD,:QWORD
GetStockObject PROTO :DWORD
LoadBitmapA PROTO :QWORD,:QWORD
LoadBitmap equ <LoadBitmapA>
GetTextMetricsA PROTO :QWORD,:QWORD
GetTextMetrics equ <GetTextMetricsA>
CreateFontIndirectA PROTO :QWORD
CreateFontIndirect equ <CreateFontIndirectA>

; ---- API Prototypes (comctl32) ----
ImageList_Create PROTO :DWORD,:DWORD,:DWORD,:DWORD,:DWORD
ImageList_Add PROTO :QWORD,:QWORD,:QWORD
ImageList_Draw PROTO :QWORD,:DWORD,:QWORD,:DWORD,:DWORD,:DWORD
ImageList_Destroy PROTO :QWORD
InitCommonControlsEx PROTO :QWORD
