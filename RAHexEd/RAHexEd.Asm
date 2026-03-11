IFDEF RAX64
  ; --- 64-bit build ---
  option casemap:none
  option proc:private
  OPTION FRAME:AUTO
  OPTION WIN64:2
  include win64.inc
  include compat.inc
  include ..\RAHexEd.inc
  include Data.inc
  include Caret.asm
  include Misc.asm
  include Edit.asm
  include Paint.asm
  include Find.asm
  include ClipBoard.asm
  include Undo.asm
  include Bookmark.asm
ELSE
  ; --- 32-bit build ---
  .386
  .model flat,stdcall
  option casemap:none
  option proc:private

  include windows.inc
  include Comctl32.inc
  include user32.inc
  include kernel32.inc
  include gdi32.inc

  includelib Comctl32.lib
  includelib user32.lib
  includelib kernel32.lib
  includelib gdi32.lib

  include compat.inc
  include ..\RAHexEd.inc
  include Data.inc
  include Caret.asm
  include Misc.asm
  include Edit.asm
  include Paint.asm
  include Find.asm
  include ClipBoard.asm
  include Undo.asm
  include Bookmark.asm
ENDIF

;Forward declarations for extracted procs (called before defined)
SetCurProc PROTO :PARG,:PARG
DoScrollProc PROTO :PARG,:DWORD
DoMoveProc PROTO :PARG,:DWORD,:DWORD,:DWORD,:DWORD
SetScrollProc PROTO :PARG
SetToolTipProc PROTO :PARG,:PARG,:PARG
SizeItProc PROTO :PARG
AllocMemProc PROTO

.code

TimerProc proc hWin:PARG,uMsg:DWORD,idEvent:PARG,dwTime:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		uMsg, edx
	mov		idEvent, r8
	mov		dwTime, r9d
ENDIF

	.if tmr1.hwnd
		invoke PostMessage,tmr1.hwnd,tmr1.umsg,tmr1.wparam,tmr1.lparam
	.endif
	.if tmr2.hwnd
		invoke PostMessage,tmr2.hwnd,tmr2.umsg,tmr2.wparam,tmr2.lparam
	.endif
	ret

TimerProc endp

RAHexEdInstall proc public hInst:HINSTANCE
	LOCAL	wc:WNDCLASSEX
	LOCAL	hBmp:DWORD
IFDEF RAX64
	mov		hInst, rcx
ENDIF

	;Create a windowclass for the user control
	mov		wc.cbSize,sizeof WNDCLASSEX
IFDEF DLL
	mov		wc.style,CS_GLOBALCLASS or CS_HREDRAW or CS_VREDRAW
ELSE
	mov		wc.style,CS_HREDRAW or CS_VREDRAW
ENDIF
	lea		pax,RAWndProc
	mov		wc.lpfnWndProc,pax
	mov		wc.cbClsExtra,NULL
	mov		wc.cbWndExtra,PTRSIZE	;Holds memory handle
	push	hInst
	pop		wc.hInstance
	mov		wc.hbrBackground,NULL
	mov		wc.lpszMenuName,NULL
	lea		pax,szRAHexEdClassName
	mov		wc.lpszClassName,pax
	mov		pax,NULL
	mov		wc.hIcon,pax
	mov		wc.hIconSm,pax
	invoke LoadCursor,NULL,IDC_ARROW
	mov		wc.hCursor,pax
	invoke RegisterClassEx,addr wc

	mov		wc.cbSize,sizeof WNDCLASSEX
	mov		wc.style,CS_DBLCLKS or CS_HREDRAW or CS_VREDRAW
	lea		pax,RAHexEdProc
	mov		wc.lpfnWndProc,pax
	mov		wc.cbClsExtra,NULL
	mov		wc.cbWndExtra,PTRSIZE	;Holds memory handle
	push	hInst
	pop		wc.hInstance
	mov		wc.hbrBackground,NULL
	mov		wc.lpszMenuName,NULL
	lea		pax,szHexChildClassName
	mov		wc.lpszClassName,pax
	mov		pax,NULL
	mov		wc.hIcon,pax
	mov		wc.hIconSm,pax
	invoke LoadCursor,NULL,IDC_IBEAM
	mov		wc.hCursor,pax
	invoke RegisterClassEx,addr wc
	invoke LoadCursor,hInst,IDC_HSPLITTCUR
	mov		hHSCur,pax
	invoke LoadCursor,hInst,IDC_SELECTCUR
	mov		hSelCur,pax
	invoke LoadBitmap,hInst,IDB_BOOKMARK
	mov		hBmp,eax
	invoke ImageList_Create,9,9,ILC_COLOR4,8,8
	mov		hIml,pax
	invoke ImageList_Add,hIml,hBmp,NULL
	invoke DeleteObject,hBmp
	invoke LoadBitmap,hInst,IDB_LINENUMBER
	mov		hBmpLnr,pax
	invoke SetTimer,NULL,0,50,offset TimerProc
	mov		TimerID,pax
	ret

RAHexEdInstall endp

RAHexEdUnInstall proc public

	invoke KillTimer,NULL,TimerID
	invoke ImageList_Destroy,hIml
	invoke DeleteObject,hBmpLnr
	invoke DestroyCursor,hHSCur
	invoke DestroyCursor,hSelCur
	ret

RAHexEdUnInstall endp

SplittBtnProc proc uses pbx psi pdi,hWin:HWND,uMsg:UINT,wParam:WPARAM,lParam:LPARAM
IFDEF RAX64
	mov		hWin, rcx
	mov		uMsg, edx
	mov		wParam, r8
	mov		lParam, r9
ENDIF

	mov		eax,uMsg
	.if eax==WM_MOUSEMOVE
		invoke SetCursor,hHSCur
	.elseif eax==WM_LBUTTONDOWN
		invoke GetParent,hWin
		invoke GetWindowLongAuto,pax,0
		mov		pbx,pax
		mov		[pbx].EDIT.fresize,1
		invoke SetCapture,[pbx].EDIT.hwnd
		invoke SetCursor,hHSCur
	.elseif eax==WM_LBUTTONDBLCLK
		invoke GetParent,hWin
		invoke GetWindowLongAuto,pax,0
		mov		pbx,pax
		.if [pbx].EDIT.fsplitt
			mov		[pbx].EDIT.fsplitt,0
		.else
			mov		[pbx].EDIT.fsplitt,512
		.endif
		invoke SendMessage,[pbx].EDIT.hwnd,WM_SIZE,0,0
	.endif
	invoke CallWindowProc,OldSplittBtnProc,hWin,uMsg,wParam,lParam
	ret

SplittBtnProc endp

StateProc proc uses pbx,hWin:HWND,uMsg:UINT,wParam:WPARAM,lParam:LPARAM
	LOCAL	ps:PAINTSTRUCT
	LOCAL	hBr:PARG
IFDEF RAX64
	mov		hWin, rcx
	mov		uMsg, edx
	mov		wParam, r8
	mov		lParam, r9
ENDIF

	.if uMsg==WM_PAINT
		invoke BeginPaint,hWin,addr ps
		invoke GetWindowLongAuto,hWin,GWL_USERDATA
		mov		pbx,pax
		test	[pbx].EDIT.fstyle,HEX_STYLE_READONLY
		.if !ZERO?
			invoke CreateSolidBrush,0FFh
			mov		hBr,pax
		.elseif [pbx].EDIT.fChanged
			invoke CreateSolidBrush,0B000h
			mov		hBr,pax
		.else
			mov		hBr,0
			mov		pax,[pbx].EDIT.br.hBrSelBar
		.endif
		invoke FillRect,ps.hdc,addr ps.rcPaint,pax
		.if hBr
			invoke DeleteObject,hBr
		.endif
		invoke EndPaint,hWin,addr ps
		xor		eax,eax
		ret
	.endif
	invoke CallWindowProc,OldStateProc,hWin,uMsg,wParam,lParam
	ret

StateProc endp

RAHexEdProc proc uses pbx psi pdi,hWin:HWND,uMsg:UINT,wParam:WPARAM,lParam:LPARAM
	LOCAL	sinf:SCROLLINFO
	LOCAL	rect:RECT
	LOCAL	pt:POINT
	LOCAL	fControl:DWORD
	LOCAL	fShift:DWORD
	LOCAL	cpMin:DWORD
	LOCAL	cpMax:DWORD
	LOCAL	fSel:DWORD
	LOCAL	nChar:DWORD
	LOCAL	fIns:DWORD
	LOCAL	savedEdx2:DWORD
	LOCAL	savedEcx2:DWORD
	LOCAL	svReg1:DWORD
	LOCAL	svReg2:DWORD
	LOCAL	svReg3:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		uMsg, edx
	mov		wParam, r8
	mov		lParam, r9
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	.if pax
		mov		pax,hWin
		.if pax==[pbx].EDIT.edta.hwnd
			lea		psi,[pbx].EDIT.edta
		.else
			lea		psi,[pbx].EDIT.edtb
		.endif
	.else
		.if uMsg!=WM_CREATE
			jmp		ExDef
		.endif
	.endif
	mov		eax,uMsg
	.if eax==WM_PAINT
		invoke SetScrollProc,hWin
		invoke HexPaint,hWin
	.elseif eax==WM_SIZE
		mov		fSize,TRUE
		mov		pax,[pbx].EDIT.edta.hwnd
		.if pax==hWin
			invoke GetClientRect,hWin,addr [pbx].EDIT.edta.rc
			mov		eax,[pbx].EDIT.fstyle
			and		eax,HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
			.if eax!=HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
				sub		[pbx].EDIT.edta.rc.right,SBWT
				invoke MoveWindow,[pbx].EDIT.edta.hvscroll,[pbx].EDIT.edta.rc.right,0,SBWT,[pbx].EDIT.edta.rc.bottom,TRUE
			.else
				invoke MoveWindow,[pbx].EDIT.edta.hvscroll,0,0,0,0,TRUE
			.endif
		.else
			invoke GetClientRect,hWin,addr [pbx].EDIT.edtb.rc
			mov		eax,[pbx].EDIT.fstyle
			and		eax,HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
			.if eax!=HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
				sub		[pbx].EDIT.edtb.rc.right,SBWT
				mov		ecx,[pbx].EDIT.edtb.rc.bottom
				xor		edx,edx
				.if ![pbx].EDIT.nsplitt
					test	[pbx].EDIT.fstyle,HEX_STYLE_NOSPLITT
					.if ZERO?
						mov		edx,BTNHT
						sub		ecx,edx
					.endif
				.endif
				mov		savedEdx2,edx
				mov		savedEcx2,ecx
				invoke MoveWindow,[pbx].EDIT.edtb.hvscroll,[pbx].EDIT.edtb.rc.right,savedEdx2,SBWT,savedEcx2,TRUE
			.else
				invoke MoveWindow,[pbx].EDIT.edtb.hvscroll,0,0,0,0,TRUE
			.endif
		.endif
		invoke SetCaret,hWin
	.elseif eax==WM_KEYDOWN
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		cpMin,eax
		mov		cpMax,ecx
		sub		ecx,eax
		mov		fSel,ecx
		mov		sinf.cbSize,sizeof sinf
		mov		sinf.fMask,SIF_ALL
		invoke GetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf
		invoke GetKeyState,VK_CONTROL
		and		eax,80h
		mov		fControl,eax
		invoke GetKeyState,VK_SHIFT
		and		eax,80h
		mov		fShift,eax
		mov		pdx,wParam
		mov		pax,lParam
		shr		eax,16
		and		eax,3FFh

		.if edx==28h && (eax==150h || eax==50h)
			.if fControl
				;Ctrl+Down
				mov		eax,SB_LINEDOWN
				invoke DoScrollProc,hWin,eax
			.else
				;Down
				mov		ecx,[pbx].EDIT.nbytes
				shr		ecx,4
				mov		eax,[pbx].EDIT.cpMin
				mov		edx,eax
				shr		edx,5
				.if edx<ecx
					add		eax,32
					mov		edx,eax
					shr		edx,1
					.if edx>[pbx].EDIT.nbytes
						mov		eax,[pbx].EDIT.nbytes
						shl		eax,1
					.endif
					mov		[pbx].EDIT.cpMin,eax
				.endif
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.elseif fSel
					mov		eax,cpMax
					mov		[pbx].EDIT.cpMin,eax
				.endif
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
			.endif
		.elseif edx==26h && (eax==148h || eax==48h)
			.if fControl
				;Ctrl+Up
				mov		eax,SB_LINEUP
				invoke DoScrollProc,hWin,eax
			.else
				;Up
				mov		eax,[pbx].EDIT.cpMin
				sub		eax,32
				jnb		@f
				add		eax,32
			  @@:
				mov		[pbx].EDIT.cpMin,eax
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.elseif fSel
					mov		eax,cpMin
					mov		[pbx].EDIT.cpMin,eax
				.endif
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
			.endif
		.elseif edx==27h && (eax==14Dh || eax==4Dh)
			.if fControl || fShift
				;Ctrl+Right
				mov		eax,[pbx].EDIT.cpMin
				and		eax,0FFFFFFFEh
				inc		eax
				inc		eax
				mov		edx,eax
				inc		edx
				shr		edx,1
				.if edx>[pbx].EDIT.nbytes
					dec		eax
				.endif
				mov		[pbx].EDIT.cpMin,eax
				and		[pbx].EDIT.cpMin,0FFFFFFFEh
			.else
				;Right
				mov		eax,[pbx].EDIT.cpMin
				inc		eax
				mov		edx,eax
				inc		edx
				shr		edx,1
				.if edx>[pbx].EDIT.nbytes
					dec		eax
				.endif
				mov		[pbx].EDIT.cpMin,eax
			.endif
			.if !fShift && fSel
				mov		eax,cpMax
				mov		[pbx].EDIT.cpMin,eax
			.endif
			invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
		.elseif edx==25h && (eax==14Bh || eax==4Bh)
			.if fControl || fShift
				;Ctrl+Left
				mov		eax,[pbx].EDIT.cpMin
				and		eax,0FFFFFFFEh
				.if eax
					dec		eax
					and		eax,0FFFFFFFEh
					mov		[pbx].EDIT.cpMin,eax
				.endif
				mov		[pbx].EDIT.cpMin,eax
				and		[pbx].EDIT.cpMin,0FFFFFFFEh
			.else
				;Left
				mov		eax,[pbx].EDIT.cpMin
				.if eax
					dec		eax
					mov		[pbx].EDIT.cpMin,eax
				.endif
			.endif
			.if !fShift && fSel
				mov		eax,cpMin
				mov		[pbx].EDIT.cpMin,eax
			.endif
			invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
		.elseif edx==22h && (eax==151h || eax==51h)
			.if fControl
				;Ctrl+PgDn
				mov		eax,SB_PAGEDOWN
				invoke DoScrollProc,hWin,eax
			.else
				;PgDn
				invoke SendMessage,hWin,WM_VSCROLL,SB_PAGEDOWN,0
				mov		ecx,[pbx].EDIT.nbytes
				shr		ecx,4
				mov		eax,sinf.nPage
				shl		eax,5
				add		eax,[pbx].EDIT.cpMin
				mov		edx,eax
				shr		edx,5
				.if edx>ecx
					mov		edx,ecx
					shl		edx,5
					and		eax,1Fh
					add		eax,edx
					mov		edx,eax
					shr		edx,1
					.if edx>[pbx].EDIT.nbytes
						mov		eax,[pbx].EDIT.nbytes
						shl		eax,1
					.endif
				.endif
				mov		edx,[pbx].EDIT.nbytes
				shl		edx,1
				.if eax>edx
					mov		eax,edx
				.endif
				mov		[pbx].EDIT.cpMin,eax
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
					invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
					invoke InvalidateRect,hWin,NULL,FALSE
				.else
					invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
				.endif
			.endif
		.elseif edx==21h && (eax==149h || eax==49h)
			.if fControl
				;Ctrl+PgUp
				mov		eax,SB_PAGEUP
				invoke DoScrollProc,hWin,eax
			.else
				;PgUp
				invoke SendMessage,hWin,WM_VSCROLL,SB_PAGEUP,0
				mov		edx,sinf.nPage
				shl		edx,5
				mov		eax,[pbx].EDIT.cpMin
				sub		eax,edx
				jnb		@f
				and		eax,1Fh
			  @@:
				mov		[pbx].EDIT.cpMin,eax
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
					invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
					invoke InvalidateRect,hWin,NULL,FALSE
				.else
					invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
				.endif
			.endif
		.elseif edx==23h && (eax==14Fh || eax==4Fh)
			.if fControl
				;Ctrl+End
				mov		eax,[pbx].EDIT.nbytes
				shl		eax,1
				mov		[pbx].EDIT.cpMin,eax
				.if !fShift
					mov		[pbx].EDIT.cpMax,eax
				.else
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.endif
				mov		eax,SB_BOTTOM
				invoke DoScrollProc,hWin,eax
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
				invoke InvalidateRect,hWin,NULL,FALSE
			.else
				;End
				mov		edx,[pbx].EDIT.nbytes
				shl		edx,1
				mov		eax,[pbx].EDIT.cpMin
				or		eax,1Fh
				.if fShift
					inc		eax
				.endif
				.if eax>edx
					mov		eax,edx
				.endif
				mov		[pbx].EDIT.cpMin,eax
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.endif
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
			.endif
		.elseif edx==24h && (eax==147h || eax==47h)
			.if fControl
				;Ctrl+Home
				xor		eax,eax
				mov		[pbx].EDIT.cpMin,eax
				.if !fShift
					mov		[pbx].EDIT.cpMax,eax
				.else
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.endif
				mov		eax,SB_TOP
				invoke DoScrollProc,hWin,eax
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
				invoke InvalidateRect,hWin,NULL,FALSE
			.else
				;Home
				mov		eax,[pbx].EDIT.cpMin
				and		eax,0FFFFFFE0h
				mov		[pbx].EDIT.cpMin,eax
				invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
				.if fShift
					and		[pbx].EDIT.cpMin,0FFFFFFFEh
					and		[pbx].EDIT.cpMax,0FFFFFFFEh
				.endif
			.endif
		.elseif edx==2Dh && (eax==152h || eax==52h)
			;Insert
			xor		[pbx].EDIT.fOvr,TRUE
			invoke SetCaret,hWin
		.elseif edx==2Eh && (eax==153h || eax==53h)
			;Delete
			.if fSel
				invoke DeleteSelection,pbx,cpMin,cpMax
			.else
				mov		eax,cpMin
				and		eax,0FFFFFFFEh
				mov		edx,eax
				add		edx,2
				mov		svReg1,edx
				invoke DeleteSelection,pbx,eax,svReg1
			.endif
		.elseif edx==43h && fControl && !fShift
			;Ctrl+C, Copy
			invoke EditCopy,pbx
		.elseif edx==58h && fControl && !fShift
			;Ctrl+X, Cut
			invoke EditCopy,pbx
			invoke SendMessage,[pbx].EDIT.hwnd,WM_CLEAR,0,0
		.elseif edx==56h && fControl && !fShift
			;Ctrl+V, Paste
			invoke EditPaste,pbx
		.elseif edx==41h && fControl && !fShift
			;Ctrl+A, Select all
			mov		eax,[pbx].EDIT.nbytes
			shl		eax,1
			mov		[pbx].EDIT.cpMin,0
			mov		[pbx].EDIT.cpMax,eax
			invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
			invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
			invoke SetCaret,hWin
			invoke SelChange,pbx,SEL_TEXT
		.elseif edx==5Ah && fControl && !fShift
			;Ctrl+Z, Undo
			invoke Undo,pbx,hWin
		.elseif edx==59h && fControl && !fShift
			;Ctrl+Y, Redo
			invoke Redo,pbx,hWin
		.endif
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_CHAR
		mov		fIns,FALSE
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		cpMin,eax
		mov		cpMax,ecx
		sub		ecx,eax
		mov		fSel,ecx
		invoke GetKeyState,VK_CONTROL
		and		eax,80h
		mov		fControl,eax
		invoke GetKeyState,VK_SHIFT
		and		eax,80h
		mov		fShift,eax
		mov		pax,wParam
		.if (eax>='0' && eax<='9') || (eax>='A' && eax<='F') || (eax>='a' && eax<='f')
			test	[pbx].EDIT.fstyle,HEX_STYLE_READONLY
			jne		ErrBeep
			.if fSel
				mov		svReg1,eax
				invoke DeleteSelection,pbx,cpMin,cpMax
				mov		eax,svReg1
			.endif
			.if ![pbx].EDIT.fOvr || ecx==[pbx].EDIT.nbytes
				mov		ecx,[pbx].EDIT.cpMin
				shr		ecx,1
				.if !CARRY?
					mov		svReg1,eax
					mov		svReg2,ecx
					invoke InsertChars,pbx,svReg2,1
					mov		fIns,TRUE
					mov		eax,svReg1
				.endif
			.endif
			.if eax>='a'
				and		eax,5Fh
			.endif
			.if eax>='A'
				sub		eax,'A'-10
			.else
				sub		eax,'0'
			.endif
			mov		edx,0F0h
			mov		ecx,[pbx].EDIT.cpMin
			shr		ecx,1
			.if !CARRY?
				shl		eax,4
				shr		edx,4
			.endif
			mov		svReg1,eax
			mov		svReg2,edx
			mov		svReg3,ecx
			invoke GetChar,pbx,svReg3
			mov		svReg3,eax
			.if !fIns
				invoke SaveUndo,pbx,UNDO_CHAROVERWRITE,[pbx].EDIT.cpMin,eax,1
			.endif
			mov		eax,svReg3
			mov		edx,svReg2
			mov		ecx,svReg1
			and		eax,edx
			or		eax,ecx
			mov		nChar,eax
			mov		ecx,[pbx].EDIT.cpMin
			shr		ecx,1
			mov		svReg1,ecx
			invoke PutChar,pbx,svReg1,addr nChar,1
			.if fIns
				invoke SaveUndo,pbx,UNDO_CHARINSERT,[pbx].EDIT.cpMin,nChar,1
			.endif
			mov		ecx,[pbx].EDIT.cpMin
			inc		ecx
			inc		ecx
			shr		ecx,1
			.if ecx>[pbx].EDIT.nbytes
				mov		[pbx].EDIT.nbytes,ecx
			.endif
			invoke InvalidateLine,[pbx].EDIT.edta.hwnd,[pbx].EDIT.cpMin
			invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,[pbx].EDIT.cpMin
			mov		ecx,[pbx].EDIT.cpMin
			inc		ecx
			mov		[pbx].EDIT.cpMin,ecx
			mov		[pbx].EDIT.cpMax,ecx
			add		ecx,32
			.if fIns
				mov		edx,ecx
				add		edx,4096
				mov		svReg1,ecx
				mov		svReg2,edx
				invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,svReg1,svReg2
				invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,svReg1,svReg2
			.else
				mov		svReg1,ecx
				invoke InvalidateLine,[pbx].EDIT.edta.hwnd,svReg1
				invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,svReg1
			.endif
			mov		[pbx].EDIT.fChanged,TRUE
			inc		[pbx].EDIT.nchange
			invoke InvalidateRect,[pbx].EDIT.hsta,NULL,TRUE
			invoke DoMoveProc,hWin,fShift,fSel,cpMin,cpMax
		.endif
	.elseif eax==WM_VSCROLL
		mov		sinf.cbSize,sizeof sinf
		mov		sinf.fMask,SIF_ALL
		invoke GetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf
		mov		eax,[psi].HEEDT.nline
		mov		pdx,wParam
		movzx	edx,dx
		.if edx==SB_THUMBTRACK || edx==SB_THUMBPOSITION
			mov		eax,sinf.nTrackPos
		.elseif edx==SB_LINEDOWN
			inc		eax
		.elseif edx==SB_LINEUP
			.if eax
				dec		eax
			.endif
		.elseif edx==SB_PAGEDOWN
			add		eax,sinf.nPage
		.elseif edx==SB_PAGEUP
			sub		eax,sinf.nPage
			jnb		@f
			xor		eax,eax
		  @@:
		.elseif edx==SB_BOTTOM
			mov		eax,sinf.nMax
		.elseif edx==SB_TOP
			xor		eax,eax
		.endif
		invoke Scroll,hWin,[pbx].EDIT.cpx,eax
	.elseif eax==WM_MOUSEWHEEL
		mov		eax,[psi].HEEDT.nline
		.if sdword ptr wParam>0
			sub		eax,3
			jnb		@f
			xor		eax,eax
		  @@:
		.else
			add		eax,3
		.endif
		invoke Scroll,hWin,[pbx].EDIT.cpx,eax
	.elseif eax==WM_LBUTTONDOWN
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		cpMin,eax
		mov		cpMax,ecx
		sub		ecx,eax
		mov		fSel,ecx
		invoke GetKeyState,VK_SHIFT
		and		eax,80h
		mov		fShift,eax
		.if fSel
			invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,cpMin,cpMax
			invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,cpMin,cpMax
		.else
			invoke InvalidateLine,[pbx].EDIT.edta.hwnd,cpMin
			invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,cpMin
		.endif
		invoke SetFocus,hWin
		invoke SetCapture,hWin
		mov		fSelState,1
		invoke SetCurProc,hWin,lParam
		mov		ecx,eax
		.if ecx
			mov		svReg1,edx
			invoke GetCharFromPos,hWin,0,svReg1
			.if !fShift
				mov		[pbx].EDIT.cpMin,eax
				mov		[pbx].EDIT.cpMax,eax
				mov		icp,eax
			.endif
			mov		fSelState,2
			invoke SendMessage,hWin,WM_MOUSEMOVE,wParam,lParam
			xor		eax,eax
			jmp		Ex
		.endif
		mov		svReg1,edx
		invoke GetCharFromPos,hWin,eax,svReg1
		mov		[pbx].EDIT.cpMin,eax
		mov		ecx,[pbx].EDIT.cpMax
		.if !fShift
			mov		[pbx].EDIT.cpMax,eax
			mov		svReg1,eax
			invoke InvalidateLine,[pbx].EDIT.edta.hwnd,svReg1
			invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,svReg1
		.elseif eax!=ecx
			inc		eax
			and		eax,0FFFFFFFEh
			and		ecx,0FFFFFFFEh
			mov		[pbx].EDIT.cpMin,eax
			mov		[pbx].EDIT.cpMax,ecx
			.if eax>ecx
				xchg	eax,ecx
			.endif
			mov		svReg1,eax
			mov		svReg2,ecx
			invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,svReg1,svReg2
			invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,svReg1,svReg2
		.endif
		invoke ScrollCaret,hWin
		invoke SelChange,pbx,SEL_TEXT
	.elseif eax==WM_LBUTTONUP
		invoke ReleaseCapture
		xor		eax,eax
		mov		fSelState,eax
		mov		tmr1.hwnd,pax
		mov		tmr2.hwnd,pax
		invoke SetCurProc,hWin,lParam
	.elseif eax==WM_LBUTTONDBLCLK
		invoke SetCurProc,hWin,lParam
		mov		eax,[pbx].EDIT.cpx
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		mul		ecx
		mov		ecx,eax
		mov		eax,[pbx].EDIT.linenrwt
		add		eax,[pbx].EDIT.selbarwt
		mov		edx,eax
		add		eax,[pbx].EDIT.dataxp
		sub		eax,ecx
		mov		ecx,eax
		mov		pax,lParam
		movsx	eax,ax
		.if eax<ecx && eax>edx
			mov		eax,[pbx].EDIT.cpMin
			shr		eax,1
			.if eax<[pbx].EDIT.nbytes
				shr		eax,4
				shl		eax,5
				mov		[pbx].EDIT.cpMin,eax
				add		eax,32
				shr		eax,1
				.if eax>[pbx].EDIT.nbytes
					mov		eax,[pbx].EDIT.nbytes
				.endif
				shl		eax,1
				mov		[pbx].EDIT.cpMax,eax
				invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
				invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
				invoke ScrollCaret,hWin
				invoke SelChange,pbx,SEL_TEXT
			.endif
		.elseif eax>edx
			mov		eax,[pbx].EDIT.cpMin
			shr		eax,1
			.if eax<[pbx].EDIT.nbytes
				shl		eax,1
				mov		[pbx].EDIT.cpMin,eax
				add		eax,2
				mov		[pbx].EDIT.cpMax,eax
				invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
				invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
				invoke ScrollCaret,hWin
				invoke SelChange,pbx,SEL_TEXT
			.endif
		.endif
	.elseif eax==WM_MOUSEMOVE
		invoke SendMessage,[pbx].EDIT.htt,TTM_ACTIVATE,FALSE,0
		invoke SendMessage,[pbx].EDIT.htt,TTM_ACTIVATE,TRUE,0
		;Get mouse position
		mov		pax,lParam
		shr		eax,16
		movsx	eax,ax
		mov		edx,eax
		mov		pax,lParam
		movsx	eax,ax
		.if fSelState
			;Is selection on selbar
			.if fSelState==2
				mov		svReg1,edx
				invoke GetCharFromPos,hWin,0,svReg1
				mov		edx,svReg1
				.if eax<icp
					mov		eax,icp
					add		eax,32
					mov		[pbx].EDIT.cpMax,eax
					xor		eax,eax
				.else
					mov		eax,icp
					mov		[pbx].EDIT.cpMax,eax
					mov		eax,[psi].HEEDT.rc.right
				.endif
			.endif
			mov		svReg1,eax
			mov		svReg2,edx
			.if sdword ptr edx>[psi].HEEDT.rc.bottom
				mov		pax,hWin
				mov		tmr1.hwnd,pax
				mov		tmr1.umsg,WM_VSCROLL
				mov		tmr1.wparam,SB_LINEDOWN
				mov		tmr1.lparam,0
				mov		tmr2.hwnd,pax
				mov		tmr2.umsg,WM_MOUSEMOVE
				mov		pax,wParam
				mov		tmr2.wparam,pax
				mov		pax,lParam
				mov		tmr2.lparam,pax
			.elseif sdword ptr edx<0
				mov		pax,hWin
				mov		tmr1.hwnd,pax
				mov		tmr1.umsg,WM_VSCROLL
				mov		tmr1.wparam,SB_LINEUP
				mov		tmr1.lparam,0
				mov		tmr2.hwnd,pax
				mov		tmr2.umsg,WM_MOUSEMOVE
				mov		pax,wParam
				mov		tmr2.wparam,pax
				mov		pax,lParam
				mov		tmr2.lparam,pax
			.elseif sdword ptr eax>[psi].HEEDT.rc.right
				mov		pax,[pbx].EDIT.hwnd
				mov		tmr1.hwnd,pax
				mov		tmr1.umsg,WM_HSCROLL
				mov		tmr1.wparam,SB_LINEDOWN
				mov		tmr1.lparam,0
				mov		pax,hWin
				mov		tmr2.hwnd,pax
				mov		tmr2.umsg,WM_MOUSEMOVE
				mov		pax,wParam
				mov		tmr2.wparam,pax
				mov		pax,lParam
				mov		tmr2.lparam,pax
			.elseif sdword ptr eax<0
				mov		pax,[pbx].EDIT.hwnd
				mov		tmr1.hwnd,pax
				mov		tmr1.umsg,WM_HSCROLL
				mov		tmr1.wparam,SB_LINEUP
				mov		tmr1.lparam,0
				mov		pax,hWin
				mov		tmr2.hwnd,pax
				mov		tmr2.umsg,WM_MOUSEMOVE
				mov		pax,wParam
				mov		tmr2.wparam,pax
				mov		pax,lParam
				mov		tmr2.lparam,pax
			.else
				xor		eax,eax
				mov		tmr1.hwnd,pax
				mov		tmr2.hwnd,pax
			.endif
			mov		edx,svReg2
			mov		eax,svReg1
			mov		svReg3,edx
			invoke GetCharFromPos,hWin,eax,svReg3
			inc		eax
			and		eax,0FFFFFFFEh
			mov		edx,[pbx].EDIT.cpMin
			mov		[pbx].EDIT.cpMin,eax
			.if eax!=edx
				mov		svReg1,eax
				mov		svReg2,edx
				invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,svReg2,svReg1
				invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,svReg2,svReg1
				invoke SetCaret,hWin
				invoke SelChange,pbx,SEL_TEXT
			.endif
		.else
			invoke SetCurProc,hWin,lParam
		.endif
	.elseif eax==WM_SETFOCUS
		mov		pax,hWin
		mov		[pbx].EDIT.focus,pax
		invoke SetFocus,hWin
		invoke SetScrollProc,hWin
		invoke SetCaret,hWin
		invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
		invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
		;Build MAKELONG(ID, EN_SETFOCUS) in ecx
		movzx	eax,word ptr [pbx].EDIT.ID
		mov		ecx,EN_SETFOCUS
		shl		ecx,16
		or		ecx,eax
		mov		svReg1,ecx
		invoke SendMessage,[pbx].EDIT.hpar,WM_COMMAND,svReg1,[pbx].EDIT.hwnd
		invoke SelChange,pbx,SEL_TEXT
	.elseif eax==WM_KILLFOCUS
		.if ![pbx].EDIT.fCaretHide
			mov		[pbx].EDIT.fCaretHide,TRUE
			invoke HideCaret,hWin
		.endif
		mov		[pbx].EDIT.focus,0
		invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
		invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,[pbx].EDIT.cpMin,[pbx].EDIT.cpMax
		;Build MAKELONG(ID, EN_KILLFOCUS) in ecx
		movzx	eax,word ptr [pbx].EDIT.ID
		mov		ecx,EN_KILLFOCUS
		shl		ecx,16
		or		ecx,eax
		mov		svReg1,ecx
		invoke SendMessage,[pbx].EDIT.hpar,WM_COMMAND,svReg1,[pbx].EDIT.hwnd
	.elseif eax==WM_CREATE
		invoke GetParent,hWin
		invoke GetWindowLongAuto,pax,0
		invoke SetWindowLongAuto,hWin,0,pax
;	.elseif eax==WM_DESTROY
	.elseif eax==WM_GETDLGCODE
 		mov		eax,DLGC_WANTARROWS or DLGC_WANTCHARS
		jmp		Ex
	.endif
  ExDef:
	invoke DefWindowProc,hWin,uMsg,wParam,lParam
  Ex:
	ret

ErrBeep:
	invoke MessageBeep,MB_ICONHAND
	xor		eax,eax
	jmp		Ex

RAHexEdProc endp

; Extracted inline subroutines as proper procs for x64 stack alignment

SetCurProc proc uses pdi,hWin:PARG,lParam_:LPARAM
	LOCAL	svX:DWORD
	LOCAL	svY:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		lParam_, rdx
ENDIF

	;Get mouse position
	mov		pax,lParam_
	shr		eax,16
	movsx	eax,ax
	mov		edx,eax
	mov		pax,lParam_
	movsx	eax,ax
	mov		svY,edx
	mov		svX,eax
	mov		eax,[pbx].EDIT.cpx
	mov		ecx,[pbx].EDIT.fntinfo.fntwt
	mul		ecx
	shr		ecx,1
	add		eax,ecx
	neg		eax
	mov		edx,eax
	mov		eax,svX
	mov		ecx,[pbx].EDIT.linenrwt
	add		ecx,[pbx].EDIT.selbarwt
	add		edx,ecx
	add		edx,[pbx].EDIT.dataxp
	mov		pdi,pdx
	mov		eax,[pbx].EDIT.datawt
	add		pdi,pax
	mov		eax,[pbx].EDIT.fntinfo.fntwt
	add		pdi,pax
	mov		eax,svX
	.if sdword ptr eax<ecx
		invoke SetCursor,hSelCur
		mov		eax,[psi].HEEDT.rc.right
		xor		ecx,ecx
		inc		ecx
	.elseif sdword ptr eax<edx
		invoke LoadCursor,0,IDC_ARROW
		invoke SetCursor,pax
		xor		eax,eax
		xor		ecx,ecx
	.elseif  sdword ptr eax>edi
		invoke LoadCursor,0,IDC_ARROW
		invoke SetCursor,pax
		mov		eax,edi
		xor		ecx,ecx
	.else
		xor		ecx,ecx
	.endif
	mov		edx,svY
	; Returns: eax=x (or adjusted), ecx=flag, edx=y
	ret

SetCurProc endp

DoScrollProc proc hWin:PARG,nCmd:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		nCmd, edx
ENDIF
	invoke SendMessage,hWin,WM_VSCROLL,nCmd,0
	ret
DoScrollProc endp

DoMoveProc proc hWin:PARG,fShift:DWORD,fSel:DWORD,cpMin_:DWORD,cpMax_:DWORD
	LOCAL	svReg1:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		fShift, edx
	mov		fSel, r8d
	mov		cpMin_, r9d
ENDIF

	.if !fShift
		mov		eax,[pbx].EDIT.cpMin
		mov		[pbx].EDIT.cpMax,eax
	.endif
	invoke ScrollCaret,hWin
	mov		eax,[pbx].EDIT.cpMin
	.if eax==[pbx].EDIT.cpMax
		.if fSel
			mov		svReg1,eax
			invoke InvalidateSelection,[pbx].EDIT.edta.hwnd,cpMin_,cpMax_
			invoke InvalidateSelection,[pbx].EDIT.edtb.hwnd,cpMin_,cpMax_
			mov		eax,svReg1
		.else
			mov		svReg1,eax
			invoke InvalidateLine,[pbx].EDIT.edta.hwnd,cpMin_
			invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,cpMin_
			mov		eax,svReg1
		.endif
		mov		svReg1,eax
		invoke InvalidateLine,[pbx].EDIT.edta.hwnd,eax
		mov		eax,svReg1
		invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,eax
	.else
		mov		svReg1,eax
		invoke InvalidateLine,[pbx].EDIT.edta.hwnd,eax
		mov		eax,svReg1
		invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,eax
		invoke InvalidateLine,[pbx].EDIT.edta.hwnd,cpMin_
		invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,cpMin_
		invoke InvalidateLine,[pbx].EDIT.edta.hwnd,cpMax_
		invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,cpMax_
	.endif
	invoke SelChange,pbx,SEL_TEXT
	ret
DoMoveProc endp

SetScrollProc proc uses pdi,hWin:PARG
	LOCAL	rect:RECT
	LOCAL	sinf:SCROLLINFO
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	invoke GetClientRect,hWin,addr rect
	mov		sinf.cbSize,sizeof sinf
	mov		sinf.fMask,SIF_ALL or SIF_DISABLENOSCROLL
	mov		sinf.nMin,0
	mov		eax,[pbx].EDIT.nbytes
	shr		eax,4
	inc		eax
	mov		ecx,[pbx].EDIT.fntinfo.fntht
	mul		ecx
	.if eax<rect.bottom
		mov		eax,rect.bottom
	.endif
	xor		edx,edx
	div		ecx
	dec		eax
	mov		sinf.nMax,eax
	mov		eax,rect.bottom
	xor		edx,edx
	div		ecx
	mov		sinf.nPage,eax
	mov		eax,[psi].HEEDT.nline
	mov		sinf.nPos,eax
	invoke SetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf,TRUE
	mov		sinf.cbSize,sizeof sinf
	mov		sinf.fMask,SIF_ALL or SIF_DISABLENOSCROLL
	mov		sinf.nMin,0
	mov		eax,rect.right
	sub		eax,SBWT
	sub		eax,[pbx].EDIT.selbarwt
	sub		eax,[pbx].EDIT.linenrwt
	mov		ecx,[pbx].EDIT.fntinfo.fntwt
	xor		edx,edx
	div		ecx
	mov		sinf.nPage,eax
	mov		eax,[pbx].EDIT.fntinfo.fntwt
	shl		eax,4
	add		eax,[pbx].EDIT.asciixp
	mov		ecx,[pbx].EDIT.fntinfo.fntwt

	mov		eax,[pbx].EDIT.asciixp
	add		eax,[pbx].EDIT.asciiwt

	xor		edx,edx
	div		ecx
	mov		sinf.nMax,eax
	mov		eax,[pbx].EDIT.cpx
	mov		sinf.nPos,eax
	invoke SetScrollInfo,[pbx].EDIT.hhscroll,SB_CTL,addr sinf,TRUE
	ret
SetScrollProc endp

SetToolTipProc proc htt:PARG,uId_:PARG,lpszText_:PARG
	LOCAL	ti:TOOLINFO
IFDEF RAX64
	mov		htt, rcx
	mov		uId_, rdx
	mov		lpszText_, r8
ENDIF

	mov		ti.cbSize,sizeof TOOLINFO
	mov		ti.uFlags,TTF_IDISHWND or TTF_SUBCLASS
	mov		ti.hWnd,0
	mov		pax,uId_
	mov		ti.uId,pax
	mov		ti.hInst,0
	mov		pax,lpszText_
	mov		ti.lpszText,pax
	invoke SendMessage,htt,TTM_ADDTOOL,NULL,addr ti
	ret
SetToolTipProc endp

SizeItProc proc hWin:PARG
	LOCAL	svHeight:DWORD
	LOCAL	svYoff:DWORD
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	mov		eax,[pbx].EDIT.fsplitt
	.if eax
		mov		ecx,eax
		mov		eax,[pbx].EDIT.rc.bottom
		mul		ecx
		shr		eax,10
	.endif
	mov		[pbx].EDIT.nsplitt,eax
	.if [pbx].EDIT.nsplitt
		invoke MoveWindow,[pbx].EDIT.edta.hwnd,0,0,[pbx].EDIT.rc.right,[pbx].EDIT.nsplitt,TRUE
		mov		ecx,[pbx].EDIT.nsplitt
		add		ecx,BTNHT
		mov		eax,[pbx].EDIT.rc.bottom
		sub		eax,ecx
		mov		svHeight,eax
		mov		svYoff,ecx
		invoke MoveWindow,[pbx].EDIT.edtb.hwnd,0,svYoff,[pbx].EDIT.rc.right,svHeight,TRUE
		invoke MoveWindow,[pbx].EDIT.hsbtn,0,[pbx].EDIT.nsplitt,[pbx].EDIT.rc.right,BTNHT,TRUE
	.else
		invoke MoveWindow,[pbx].EDIT.edta.hwnd,0,0,0,0,TRUE
		mov		ecx,[pbx].EDIT.rc.right
		.if sdword ptr ecx<0
			xor		ecx,ecx
		.endif
		mov		edx,[pbx].EDIT.rc.bottom
		.if sdword ptr edx<0
			xor		edx,edx
		.endif
		mov		svYoff,ecx
		mov		svHeight,edx
		invoke MoveWindow,[pbx].EDIT.edtb.hwnd,0,0,svYoff,svHeight,TRUE
		mov		eax,[pbx].EDIT.rc.right
		sub		eax,SBWT
		test	[pbx].EDIT.fstyle,HEX_STYLE_NOSPLITT
		.if ZERO?
			invoke MoveWindow,[pbx].EDIT.hsbtn,eax,0,SBWT,BTNHT,TRUE
		.else
			invoke MoveWindow,[pbx].EDIT.hsbtn,0,0,0,0,TRUE
		.endif
		test	[pbx].EDIT.fstyle,HEX_STYLE_NOSTATE
		.if ZERO?
			invoke MoveWindow,[pbx].EDIT.hsta,0,0,4,4,TRUE
		.else
			invoke MoveWindow,[pbx].EDIT.hsta,0,0,0,0,TRUE
		.endif
	.endif
	ret
SizeItProc endp

AllocMemProc proc
	invoke GetProcessHeap
	invoke HeapAlloc,pax,HEAP_GENERATE_EXCEPTIONS or HEAP_NO_SERIALIZE or HEAP_ZERO_MEMORY,MAXUNDOMEM
	mov		[pbx].EDIT.hundo,pax
	mov		[pbx].EDIT.rpundo,0
	mov		[pbx].EDIT.cbundo,MAXUNDOMEM
	invoke GlobalAlloc,GMEM_MOVEABLE or GMEM_ZEROINIT,MAXCHARMEM
	mov		[pbx].EDIT.hmem,pax
	mov		[pbx].EDIT.nbytes,0
	mov		[pbx].EDIT.nsize,MAXCHARMEM
	mov		[pbx].EDIT.edta.nline,0
	mov		[pbx].EDIT.edtb.nline,0
	mov		[pbx].EDIT.cpx,0
	mov		[pbx].EDIT.cpMin,0
	mov		[pbx].EDIT.cpMax,0
	mov		[pbx].EDIT.fChanged,FALSE
	mov		[pbx].EDIT.fOvr,TRUE
	ret
AllocMemProc endp

;The hex edit controls callback (WndProc).
RAWndProc proc uses pbx psi pdi,hWin:HWND,uMsg:UINT,wParam:WPARAM,lParam:LPARAM
	LOCAL	rect:RECT
	LOCAL	pt:POINT
	LOCAL	sinf:SCROLLINFO
	LOCAL	chrg:CHARRANGE
	LOCAL	ti:TOOLINFO
	LOCAL	cpMin:DWORD
	LOCAL	cpMax:DWORD
	LOCAL	fSel:DWORD
	LOCAL	svReg1:DWORD
	LOCAL	svReg2:DWORD
	LOCAL	svPtr:PARG
IFDEF RAX64
	mov		hWin, rcx
	mov		uMsg, edx
	mov		wParam, r8
	mov		lParam, r9
ENDIF

	;Get memory pointer
	invoke GetWindowLongAuto,hWin,0
	.if pax
		mov		pbx,pax
		mov		pax,[pbx].EDIT.focus
		.if pax==[pbx].EDIT.edta.hwnd
			lea		psi,[pbx].EDIT.edta
		.else
			lea		psi,[pbx].EDIT.edtb
		.endif
	.else
		.if uMsg!=WM_CREATE
			jmp		ExDef
		.endif
	.endif
	mov		eax,uMsg
	.if eax==WM_CREATE
		;Allocate memory for the hex edit control
		invoke GetProcessHeap
		invoke HeapAlloc,pax,HEAP_ZERO_MEMORY,sizeof EDIT
		mov		pbx,pax
		;Save the pointer
		invoke SetWindowLongAuto,hWin,0,pbx
		mov		pax,hWin
		mov		[pbx].EDIT.hwnd,pax
		invoke GetParent,pax
		mov		[pbx].EDIT.hpar,pax
		invoke GetWindowLongAuto,[pbx].EDIT.hwnd,GWL_ID
		mov		[pbx].EDIT.ID,eax
		invoke AllocMemProc
		mov		[pbx].EDIT.nlinenrwt,LNRWT
		mov		[pbx].EDIT.selbarwt,SELWT
		mov		[pbx].EDIT.fntinfo.fntwt,7
		mov		[pbx].EDIT.fntinfo.fntht,10
		mov		[pbx].EDIT.clr.bckcol,DEFBCKCOLOR
		mov		[pbx].EDIT.clr.adrtxtcol,DEFADRTXTCOLOR
		mov		[pbx].EDIT.clr.dtatxtcol,DEFDTATXTCOLOR
		mov		[pbx].EDIT.clr.asctxtcol,DEFASCTXTCOLOR
		mov		[pbx].EDIT.clr.selbckcol,DEFSELBCKCOLOR
		mov		[pbx].EDIT.clr.sellfbckcol,DEFSELBCKCOLOR
		mov		[pbx].EDIT.clr.seltxtcol,DEFSELTXTCOLOR
		mov		[pbx].EDIT.clr.selascbckcol,DEFSELASCCOLOR
		mov		[pbx].EDIT.clr.selbarbck,DEFSELBARCOLOR
		mov		[pbx].EDIT.clr.selbarpen,DEFSELBARPEN
		mov		[pbx].EDIT.clr.lnrcol,DEFLNRCOLOR
		invoke CreateBrushes,pbx

		invoke CreateWindowEx,NULL,addr szToolTips,NULL,TTS_ALWAYSTIP,CW_USEDEFAULT,CW_USEDEFAULT,CW_USEDEFAULT,CW_USEDEFAULT,NULL,NULL,hInstance,NULL
		mov		[pbx].EDIT.htt,pax

		invoke CreateWindowEx,1,addr szStatic,NULL,SS_NOTIFY or WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,-1,hInstance,0
		mov		[pbx].EDIT.hsbtn,pax
		invoke SetToolTipProc,[pbx].EDIT.htt,pax,offset szSplitterBar
		invoke SetWindowLongAuto,[pbx].EDIT.hsbtn,GWL_WNDPROC,addr SplittBtnProc
		mov		OldSplittBtnProc,pax

		invoke CreateWindowEx,NULL,addr szHexChildClassName,NULL,WS_CLIPSIBLINGS or WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.edta.hwnd,pax
		invoke CreateWindowEx,NULL,addr szScrollBar,NULL,WS_CHILD or WS_VISIBLE or SBS_VERT,0,0,0,0,[pbx].EDIT.edta.hwnd,NULL,hInstance,0
		mov		[pbx].EDIT.edta.hvscroll,pax

		invoke CreateWindowEx,NULL,addr szHexChildClassName,NULL,WS_CLIPSIBLINGS or WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.edtb.hwnd,pax
		invoke CreateWindowEx,NULL,addr szScrollBar,NULL,WS_CHILD or WS_VISIBLE or SBS_VERT,0,0,0,0,[pbx].EDIT.edtb.hwnd,NULL,hInstance,0
		mov		[pbx].EDIT.edtb.hvscroll,pax

		invoke CreateWindowEx,NULL,addr szScrollBar,NULL,WS_CHILD or WS_VISIBLE or SBS_HORZ,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.hhscroll,pax
		invoke CreateWindowEx,NULL,addr szScrollBar,NULL,WS_CHILD or WS_VISIBLE or SBS_SIZEGRIP,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.hgrip,pax

		invoke CreateWindowEx,NULL,addr szStatic,NULL,WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.hnogrip,pax

		invoke CreateWindowEx,NULL,addr szStatic,NULL,SS_NOTIFY or WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,NULL,hInstance,0
		mov		[pbx].EDIT.hsta,pax
		invoke SetToolTipProc,[pbx].EDIT.htt,pax,offset szChanged
		invoke SetWindowLongAuto,[pbx].EDIT.hsta,GWL_USERDATA,pbx
		invoke SetWindowLongAuto,[pbx].EDIT.hsta,GWL_WNDPROC,addr StateProc
		mov		OldStateProc,pax

		invoke CreateWindowEx,NULL,addr szButton,NULL,BS_BITMAP or BS_PUSHLIKE or BS_AUTOCHECKBOX or WS_CHILD or WS_VISIBLE,0,0,0,0,hWin,-2,hInstance,0
		mov		[pbx].EDIT.hlin,pax
		invoke SetToolTipProc,[pbx].EDIT.htt,pax,offset szLineNumber
		invoke SendMessage,[pbx].EDIT.hlin,BM_SETIMAGE,IMAGE_BITMAP,hBmpLnr

		invoke SetWindowPos,[pbx].EDIT.hsta,HWND_TOP,0,0,0,0,SWP_NOSIZE or SWP_NOSIZE
		invoke SetWindowPos,[pbx].EDIT.hsbtn,HWND_TOP,0,0,0,0,SWP_NOSIZE or SWP_NOSIZE
	.elseif eax==WM_COMMAND
		mov		pax,wParam
		movsx	eax,ax
		.if eax==-2
			.if [pbx].EDIT.linenrwt
				mov		[pbx].EDIT.linenrwt,0
			.else
				mov		eax,[pbx].EDIT.nlinenrwt
				mov		[pbx].EDIT.linenrwt,eax
			.endif
			invoke SetFocus,hWin
			invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
			invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		.endif
	.elseif eax==HEM_SETFONT
		;wParam=nLineSpacing
		;lParam=lpRAFONT
		mov		pax,wParam
		mov		[pbx].EDIT.fntinfo.linespace,eax
		invoke SetFont,pbx,lParam
		invoke GetFocus
		.if pax==[pbx].EDIT.focus && pax
			invoke SetFocus,[pbx].EDIT.focus
			invoke ScrollCaret,[pbx].EDIT.focus
		.endif
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_GETFONT
		;wParam=0
		;lParam=lpRAFONT
		mov		pdx,lParam
		mov		pax,[pbx].EDIT.fnt.hFont
		mov		[pdx].HEFONT.hFont,pax
		mov		pax,[pbx].EDIT.fnt.hLnrFont
		mov		[pdx].HEFONT.hLnrFont,pax
		mov		eax,[pbx].EDIT.fntinfo.linespace
		jmp		Ex
	.elseif eax==HEM_SETCOLOR
		;wParam=0
		;lParam=lpRACOLOR
		mov		pdx,lParam
		mov		eax,[pdx].HECOLOR.bckcol
		mov		[pbx].EDIT.clr.bckcol,eax
		mov		eax,[pdx].HECOLOR.adrtxtcol
		mov		[pbx].EDIT.clr.adrtxtcol,eax
		mov		eax,[pdx].HECOLOR.dtatxtcol
		mov		[pbx].EDIT.clr.dtatxtcol,eax
		mov		eax,[pdx].HECOLOR.asctxtcol
		mov		[pbx].EDIT.clr.asctxtcol,eax
		mov		eax,[pdx].HECOLOR.selbckcol
		mov		[pbx].EDIT.clr.selbckcol,eax
		mov		eax,[pdx].HECOLOR.sellfbckcol
		mov		[pbx].EDIT.clr.sellfbckcol,eax
		mov		eax,[pdx].HECOLOR.seltxtcol
		mov		[pbx].EDIT.clr.seltxtcol,eax
		mov		eax,[pdx].HECOLOR.selascbckcol
		mov		[pbx].EDIT.clr.selascbckcol,eax
		mov		eax,[pdx].HECOLOR.selbarbck
		mov		[pbx].EDIT.clr.selbarbck,eax
		mov		eax,[pdx].HECOLOR.selbarpen
		mov		[pbx].EDIT.clr.selbarpen,eax
		mov		eax,[pdx].HECOLOR.lnrcol
		mov		[pbx].EDIT.clr.lnrcol,eax
		invoke CreateBrushes,pbx
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.hsta,NULL,FALSE
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_GETCOLOR
		;wParam=0
		;lParam=lpRACOLOR
		mov		pdx,lParam
		mov		eax,[pbx].EDIT.clr.bckcol
		mov		[pdx].HECOLOR.bckcol,eax
		mov		eax,[pbx].EDIT.clr.adrtxtcol
		mov		[pdx].HECOLOR.adrtxtcol,eax
		mov		eax,[pbx].EDIT.clr.dtatxtcol
		mov		[pdx].HECOLOR.dtatxtcol,eax
		mov		eax,[pbx].EDIT.clr.asctxtcol
		mov		[pdx].HECOLOR.asctxtcol,eax
		mov		eax,[pbx].EDIT.clr.selbckcol
		mov		[pdx].HECOLOR.selbckcol,eax
		mov		eax,[pbx].EDIT.clr.sellfbckcol
		mov		[pdx].HECOLOR.sellfbckcol,eax
		mov		eax,[pbx].EDIT.clr.seltxtcol
		mov		[pdx].HECOLOR.seltxtcol,eax
		mov		eax,[pbx].EDIT.clr.selascbckcol
		mov		[pdx].HECOLOR.selascbckcol,eax
		mov		eax,[pbx].EDIT.clr.selbarbck
		mov		[pdx].HECOLOR.selbarbck,eax
		mov		eax,[pbx].EDIT.clr.selbarpen
		mov		[pdx].HECOLOR.selbarpen,eax
		mov		eax,[pbx].EDIT.clr.lnrcol
		mov		[pdx].HECOLOR.lnrcol,eax
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_VCENTER
		;wParam=0
		;lParam=0
		mov		eax,[psi].HEEDT.rc.bottom
		mov		ecx,[pbx].EDIT.fntinfo.fntht
		xor		edx,edx
		div		ecx
		shr		eax,1
		mov		ecx,[pbx].EDIT.cpMin
		shr		ecx,5
		sub		ecx,eax
		jnb		@f
		xor		ecx,ecx
	  @@:
		mov		edx,ecx
		add		edx,eax
		add		edx,eax
		shl		edx,4
		.if edx>[pbx].EDIT.nbytes
			mov		edx,[pbx].EDIT.nbytes
			shr		edx,4
			inc		edx
			shl		eax,1
			sub		edx,eax
			jnb		@f
			xor		edx,edx
		  @@:
			mov		ecx,edx
		.endif
		mov		[psi].HEEDT.nline,ecx
		invoke InvalidateRect,[psi].HEEDT.hwnd,NULL,FALSE
		invoke SetCaret,[psi].HEEDT.hwnd
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_REPAINT
		;wParam=0
		;lParam=0
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		invoke SetCaret,[psi].HEEDT.hwnd
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_ANYBOOKMARKS
		;wParam=0
		;lParam=0
		mov		pax,Bookmark.hWin
		.if pax
			mov		eax,TRUE
		.endif
		jmp		Ex
	.elseif eax==HEM_TOGGLEBOOKMARK
		;wParam=nLine
		;lParam=0
		mov		pdi,wParam
		invoke ToggleBookmark,hWin,edi
		shl		edi,5
		invoke InvalidateLine,[pbx].EDIT.edta.hwnd,edi
		invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,edi
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_CLEARBOOKMARKS
		;wParam=0
		;lParam=0
		invoke ClearBookmarks
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_NEXTBOOKMARK
		;wParam=0
		;lParam=lpHEBMK
		invoke NxtBookmark,lParam
		jmp		Ex
	.elseif eax==HEM_PREVIOUSBOOKMARK
		;wParam=0
		;lParam=lpHEBMK
		invoke PrvBookmark,lParam
		jmp		Ex
	.elseif eax==HEM_SELBARWIDTH
		;wParam=nWidth
		;lParam=0
		mov		pax,wParam
		mov		[pbx].EDIT.selbarwt,eax
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		invoke SetCaret,[pbx].EDIT.focus
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_LINENUMBERWIDTH
		;wParam=nWidth
		;lParam=0
		mov		pax,wParam
		mov		[pbx].EDIT.nlinenrwt,eax
		.if [pbx].EDIT.linenrwt
			mov		[pbx].EDIT.linenrwt,eax
			invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
			invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
			invoke SetCaret,[pbx].EDIT.focus
		.endif
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_SETSPLIT
		;wParam=nSplitt
		;lParam=0
		mov		pax,wParam
		mov		[pbx].EDIT.fsplitt,eax
		invoke SizeItProc,hWin
		xor		eax,eax
		jmp		Ex
	.elseif eax==HEM_GETSPLIT
		;wParam=0
		;lParam=0
		mov		eax,[pbx].EDIT.fsplitt
		jmp		Ex
	.elseif eax==HEM_GETBYTE
		;wParam=cp
		;lParam=0
		mov		pax,wParam
		shr		eax,1
		.if eax>=[pbx].EDIT.nbytes
			xor		eax,eax
			dec		eax
		.else
			mov		svReg1,eax
			invoke GlobalLock,[pbx].EDIT.hmem
			mov		edx,svReg1
			add		pdx,pax
			movzx	eax,byte ptr [pdx]
			mov		svReg1,eax
			invoke GlobalUnlock,[pbx].EDIT.hmem
			mov		eax,svReg1
		.endif
		jmp		Ex
	.elseif eax==HEM_SETBYTE
		;wParam=cp
		;lParam=ByteVal
		mov		pax,wParam
		shr		eax,1
		.if eax>=[pbx].EDIT.nbytes
			xor		eax,eax
			dec		eax
		.else
			mov		svReg1,eax
			invoke GlobalLock,[pbx].EDIT.hmem
			mov		edx,svReg1
			add		pdx,pax
			mov		pax,lParam
			mov		byte ptr [pdx],al
			invoke GlobalUnlock,[pbx].EDIT.hmem
			xor		eax,eax
		.endif
		jmp		Ex
	.elseif eax==EM_STREAMIN
		;wParam=SF_TEXT
		;lParam=lpStream
		invoke GetCursor
		mov		svPtr,pax
		invoke LoadCursor,0,IDC_WAIT
		invoke SetCursor,pax
		invoke StreamIn,pbx,lParam
		xor		eax,eax
		mov		[pbx].EDIT.edta.nline,eax
		mov		[pbx].EDIT.edtb.nline,eax
		mov		[pbx].EDIT.cpMin,eax
		mov		[pbx].EDIT.cpMax,eax
		mov		[pbx].EDIT.cpx,eax
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		invoke SetCursor,svPtr
		invoke SelChange,pbx,SEL_TEXT
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_STREAMOUT
		;wParam=SF_TEXT
		;lParam=lpStream
		invoke GetCursor
		mov		svPtr,pax
		invoke LoadCursor,0,IDC_WAIT
		invoke SetCursor,pax
		invoke StreamOut,pbx,lParam
		invoke SetCursor,svPtr
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_GETMODIFY
		;wParam=0
		;lParam=0
		mov		eax,[pbx].EDIT.fChanged
		jmp		Ex
	.elseif eax==EM_SETMODIFY
		;wParam=TRUE/FALSE
		;lParam=0
		mov		pax,wParam
		mov		[pbx].EDIT.fChanged,eax
		invoke InvalidateRect,[pbx].EDIT.hsta,NULL,TRUE
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_EXGETSEL
		;wParam=0
		;lParam=lpCHARRANGE
		mov		pdx,lParam
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		[pdx].CHARRANGE.cpMin,eax
		mov		[pdx].CHARRANGE.cpMax,ecx
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_EXSETSEL
		;wParam=0
		;lParam=lpCHARRANGE
		mov		pdx,lParam
		mov		eax,[pdx].CHARRANGE.cpMin
		mov		ecx,[pdx].CHARRANGE.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		edx,[pbx].EDIT.nbytes
		shl		edx,1
		.if eax>edx
			mov		eax,edx
		.endif
		.if ecx>edx
			mov		ecx,edx
		.endif
		mov		[pbx].EDIT.cpMin,eax
		mov		[pbx].EDIT.cpMax,ecx
		invoke SetCaret,[pbx].EDIT.focus
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		invoke SelChange,pbx,SEL_TEXT
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_GETSELTEXT
		;wParam=0
		;lParam=lpBuff
		invoke EditGetSelText,pbx,lParam
		jmp		Ex
	.elseif eax==EM_SCROLLCARET
		;wParam=0
		;lParam=0
		invoke ScrollCaret,[pbx].EDIT.focus
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_REPLACESEL
		;wParam=fCanUndo
		;lParam=lpHexStr
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		cpMin,eax
		mov		cpMax,ecx
		sub		ecx,eax
		mov		fSel,ecx
		.if fSel
			test	[pbx].EDIT.fstyle,HEX_STYLE_READONLY
			jne		ErrBeep
			invoke DeleteSelection,pbx,cpMin,cpMax
		.endif
		mov		pdx,lParam
		.if pdx
			test	[pbx].EDIT.fstyle,HEX_STYLE_READONLY
			jne		ErrBeep
			mov		svPtr,pdx
			mov		eax,cpMin
			shr		eax,1
			test	wParam,FR_HEX
			.if ZERO?
				invoke InsertAsciiString,pbx,eax,svPtr
			.else
				invoke InsertHexString,pbx,eax,svPtr
			.endif
			mov		[pbx].EDIT.fChanged,TRUE
			inc		[pbx].EDIT.nchange
		.endif
		invoke InvalidateRect,[pbx].EDIT.hsta,NULL,TRUE
		xor		eax,eax
		jmp		Ex
	.elseif eax==EM_FINDTEXTEX
		;wParam=fuFlags
		;lParam=lpFINDTEXTEX
		mov		pax,wParam
		invoke FindTextEx,pbx,eax,lParam
		jmp		Ex
	.elseif eax==EM_CANPASTE
		;wParam=CF_TEXT
		;lParam=0
		mov		pax,wParam
		invoke IsClipboardFormatAvailable,eax
		jmp		Ex
	.elseif eax==EM_CANREDO
		;wParam=0
		;lParam=0
		mov		pdx,[pbx].EDIT.hundo
		add		edx,[pbx].EDIT.rpundo
		mov		eax,[pdx].HEUNDO.cb
		.if eax
			mov		eax,TRUE
		.endif
		jmp		Ex
	.elseif eax==EM_REDO
		;wParam=0
		;lParam=0
		invoke Redo,pbx,[psi].HEEDT.hwnd
		jmp		Ex
	.elseif eax==EM_CANUNDO
		;wParam=0
		;lParam=0
		mov		eax,[pbx].EDIT.rpundo
		.if eax
			mov		eax,TRUE
		.endif
		jmp		Ex
	.elseif eax==EM_UNDO
		;wParam=0
		;lParam=0
		invoke Undo,pbx,[psi].HEEDT.hwnd
		jmp		Ex
	.elseif eax==EM_EMPTYUNDOBUFFER
		;wParam=0
		;lParam=0
		mov		pdi,[pbx].EDIT.hundo
		mov		ecx,[pbx].EDIT.cbundo
		xor		eax,eax
		mov		[pbx].EDIT.rpundo,eax
		rep stosb
		jmp		Ex
	.elseif eax==EM_GETLINECOUNT
		;wParam=0
		;lParam=0
		mov		eax,[pbx].EDIT.nbytes
		shr		eax,4
		inc		eax
		jmp		Ex
	.elseif eax==EM_LINEINDEX
		;wParam=0
		;lParam=0
		mov		pax,wParam
		shl		eax,5
		jmp		Ex
	.elseif eax==WM_CLEAR
		;wParam=0
		;lParam=0
		mov		eax,[pbx].EDIT.cpMin
		mov		ecx,[pbx].EDIT.cpMax
		.if eax>ecx
			xchg	eax,ecx
		.endif
		mov		cpMin,eax
		mov		cpMax,ecx
		sub		ecx,eax
		mov		fSel,ecx
		.if fSel
			test	[pbx].EDIT.fstyle,HEX_STYLE_READONLY
			jne		ErrBeep
			invoke DeleteSelection,pbx,cpMin,cpMax
		.endif
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_CUT
		;wParam=0
		;lParam=0
		invoke SendMessage,hWin,WM_COPY,0,0
		invoke SendMessage,hWin,WM_CLEAR,0,0
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_COPY
		;wParam=0
		;lParam=0
		invoke EditCopy,pbx
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_PASTE
		;wParam=0
		;lParam=0
		invoke EditPaste,pbx
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_MOUSEMOVE
		;Get mouse position
		mov		pax,lParam
		mov		edx,eax
		and		eax,0FFFFh
		shr		edx,16
		.if [pbx].EDIT.fresize==1
			mov		[pbx].EDIT.fresize,2
		.elseif [pbx].EDIT.fresize==2
			mov		pax,lParam
			shr		eax,16
			movsx	eax,ax
			sub		eax,2
			mov		edx,[pbx].EDIT.rc.bottom
			sub		edx,30
			.if sdword ptr eax<0
				xor		eax,eax
			.elseif sdword ptr eax>edx
				mov		eax,edx
			.endif
			.if eax
				shl		eax,10
				mov		ecx,[pbx].EDIT.rc.bottom
				xor		edx,edx
				div		ecx
			.endif
			mov		[pbx].EDIT.fsplitt,eax
			invoke SizeItProc,hWin
			invoke UpdateWindow,[pbx].EDIT.hsbtn
			invoke UpdateWindow,[pbx].EDIT.edta.hwnd
			invoke UpdateWindow,[pbx].EDIT.edtb.hwnd
		.endif
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_LBUTTONUP
		.if [pbx].EDIT.fresize
			mov		[pbx].EDIT.fresize,0
			invoke ReleaseCapture
			invoke SizeItProc,hWin
		.endif
		xor		eax,eax
		jmp		Ex
	.elseif eax==WM_SIZE
		mov		svPtr,pdi
		invoke GetWindowLongAuto,hWin,GWL_STYLE
		mov		[pbx].EDIT.fstyle,eax
		invoke GetClientRect,hWin,addr [pbx].EDIT.rc
		mov		eax,[pbx].EDIT.fstyle
		and		eax,HEX_STYLE_NOLINENUMBER or HEX_STYLE_NOHSCROLL
		.if eax!=HEX_STYLE_NOLINENUMBER or HEX_STYLE_NOHSCROLL
			sub		[pbx].EDIT.rc.bottom,SBWT
		.endif
		invoke SizeItProc,hWin
		xor		edi,edi
		test	[pbx].EDIT.fstyle,HEX_STYLE_NOLINENUMBER
		.if ZERO?
			invoke MoveWindow,[pbx].EDIT.hlin,0,[pbx].EDIT.rc.bottom,BTNWT,SBWT,TRUE
			add		edi,BTNWT
		.else
			invoke MoveWindow,[pbx].EDIT.hlin,0,0,0,0,TRUE
		.endif
		mov		eax,[pbx].EDIT.fstyle
		and		eax,HEX_STYLE_NOLINENUMBER or HEX_STYLE_NOHSCROLL
		.if eax!=HEX_STYLE_NOLINENUMBER or HEX_STYLE_NOHSCROLL
			mov		ecx,[pbx].EDIT.rc.right
			sub		ecx,edi
			mov		eax,[pbx].EDIT.fstyle
			and		eax,HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
			.if eax!=HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
				sub		ecx,SBWT
				mov		svReg1,ecx
				invoke MoveWindow,[pbx].EDIT.hhscroll,edi,[pbx].EDIT.rc.bottom,svReg1,SBWT,TRUE
				test	[pbx].EDIT.fstyle,HEX_STYLE_NOSIZEGRIP
				jne		@f
				invoke GetWindowLongAuto,[pbx].EDIT.hpar,GWL_STYLE
				test	eax,WS_MAXIMIZE
				jne		@f
				invoke GetClientRect,[pbx].EDIT.hpar,addr rect
				invoke ClientToScreen,[pbx].EDIT.hpar,addr rect.right
				mov		eax,[pbx].EDIT.rc.bottom
				add		eax,SBWT
				mov		rect.top,eax
				invoke ClientToScreen,hWin,addr rect
				mov		eax,rect.bottom
				sub		eax,rect.top
				.if eax<5
					mov		eax,[pbx].EDIT.rc.right
					sub		eax,SBWT
					invoke MoveWindow,[pbx].EDIT.hgrip,eax,[pbx].EDIT.rc.bottom,SBWT,SBWT,TRUE
					invoke MoveWindow,[pbx].EDIT.hnogrip,0,0,0,0,TRUE
				.else
				  @@:
					mov		eax,[pbx].EDIT.rc.right
					sub		eax,SBWT
					invoke MoveWindow,[pbx].EDIT.hnogrip,eax,[pbx].EDIT.rc.bottom,SBWT,SBWT,TRUE
					invoke MoveWindow,[pbx].EDIT.hgrip,0,0,0,0,TRUE
				.endif
			.else
				mov		svReg1,ecx
				invoke MoveWindow,[pbx].EDIT.hhscroll,edi,[pbx].EDIT.rc.bottom,svReg1,SBWT,TRUE
				invoke MoveWindow,[pbx].EDIT.hnogrip,0,0,0,0,TRUE
				invoke MoveWindow,[pbx].EDIT.hgrip,0,0,0,0,TRUE
			.endif
		.else
			invoke MoveWindow,[pbx].EDIT.hhscroll,0,0,0,0,TRUE
			invoke MoveWindow,[pbx].EDIT.hgrip,0,0,0,0,TRUE
			invoke MoveWindow,[pbx].EDIT.hnogrip,0,0,0,0,TRUE
		.endif
		mov		pdi,svPtr
	.elseif eax==WM_HSCROLL
		mov		sinf.cbSize,sizeof sinf
		mov		sinf.fMask,SIF_ALL
		invoke GetScrollInfo,lParam,SB_CTL,addr sinf
		mov		edi,[pbx].EDIT.cpx
		mov		pax,wParam
		movzx	eax,ax
		.if eax==SB_THUMBTRACK || eax==SB_THUMBPOSITION
			mov		edi,sinf.nTrackPos
		.elseif eax==SB_LINELEFT
			dec		edi
			jns		@f
			xor		edi,edi
		  @@:
		.elseif eax==SB_LINERIGHT
			add		edi,1
		.elseif eax==SB_PAGELEFT
			sub		edi,sinf.nPage
			jnb		@f
			xor		edi,edi
		  @@:
		.elseif eax==SB_PAGERIGHT
			add		edi,sinf.nPage
		.endif
		invoke Scroll,[pbx].EDIT.edtb.hwnd,edi,[pbx].EDIT.edtb.nline
	.elseif eax==WM_SETFOCUS
		mov		pax,[pbx].EDIT.focus
		.if pax==[pbx].EDIT.edta.hwnd
			invoke SetFocus,pax
		.else
			invoke SetFocus,[pbx].EDIT.edtb.hwnd
		.endif
		invoke SelChange,pbx,SEL_TEXT
	.elseif eax==WM_DESTROY
		invoke ClearWinBookmarks,hWin
		invoke DestroyWindow,[pbx].EDIT.htt
		invoke DestroyWindow,[pbx].EDIT.hsbtn
		invoke DestroyWindow,[pbx].EDIT.edta.hvscroll
		invoke DestroyWindow,[pbx].EDIT.edtb.hvscroll
		invoke DestroyWindow,[pbx].EDIT.hhscroll
		invoke DestroyWindow,[pbx].EDIT.hgrip
		invoke DestroyWindow,[pbx].EDIT.hnogrip
		invoke DestroyWindow,[pbx].EDIT.hlin
		invoke SetWindowLongAuto,[pbx].EDIT.edta.hwnd,0,0
		invoke DestroyWindow,[pbx].EDIT.edta.hwnd
		invoke SetWindowLongAuto,[pbx].EDIT.edtb.hwnd,0,0
		invoke DestroyWindow,[pbx].EDIT.edtb.hwnd
		invoke DestroyBrushes,pbx
		;Free memory
		invoke GlobalFree,[pbx].EDIT.hmem
		invoke GetProcessHeap
		mov		pdi,pax
		invoke HeapFree,pdi,NULL,[pbx].EDIT.hundo
		invoke HeapFree,pdi,NULL,pbx
		invoke SetWindowLongAuto,hWin,0,0
	.elseif eax==WM_SETFONT
		mov		pax,wParam
		mov		[pbx].EDIT.fnt.hFont,pax
		mov		[pbx].EDIT.fnt.hLnrFont,pax
		invoke SetFont,pbx,addr [pbx].EDIT.fnt
		.if eax
			invoke GetStockObject,SYSTEM_FIXED_FONT
			mov		[pbx].EDIT.fnt.hFont,pax
;			mov		[pbx].EDIT.fnt.hLnrFont,pax
			invoke SetFont,pbx,addr [pbx].EDIT.fnt
		.endif
	.elseif eax==WM_STYLECHANGED
		invoke GetWindowLongAuto,hWin,GWL_STYLE
		mov		[pbx].EDIT.fstyle,eax
		invoke SetFont,pbx,addr [pbx].EDIT.fnt
	.elseif eax==HEM_RAINIT
		;WM_USER+9999 (=REM_RAINIT) is sendt to a custom control by RadASM (1.2.0.5)
		;to let the custom control fill in default design time values.
		invoke PutChar,pbx,0,offset szToolTip,16
		mov		[pbx].EDIT.nbytes,16
		xor		eax,eax
		jmp		Ex
	.endif
  ExDef:
	invoke DefWindowProc,hWin,uMsg,wParam,lParam
  Ex:
	ret

ErrBeep:
	invoke MessageBeep,MB_ICONHAND
	xor		eax,eax
	jmp		Ex

RAWndProc endp

IFDEF DLL
	include RAHexEdDll.asm
ENDIF

IFDEF RAX64
end
ELSE
end
ENDIF
