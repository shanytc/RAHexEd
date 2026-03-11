
.code

SetCaret proc uses pbx psi,hWin:HWND
	LOCAL	xp:DWORD
	LOCAL	yp:DWORD
	LOCAL	caretWt:DWORD
	LOCAL	buffer[32]:BYTE
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	.if hWin
		invoke GetWindowLongAuto,hWin,0
		mov		pbx,pax
		mov		pax,hWin
		.if pax==[pbx].EDIT.edta.hwnd
			lea		psi,[pbx].EDIT.edta
		.else
			lea		psi,[pbx].EDIT.edtb
		.endif
		invoke GetFocus
		.if pax==hWin
			.if [pbx].EDIT.fOvr
				mov		edx,[pbx].EDIT.fntinfo.fntwt
			.else
				mov		edx,2
			.endif
			mov		caretWt,edx
			invoke CreateCaret,hWin,NULL,caretWt,[pbx].EDIT.fntinfo.fntht
			mov		eax,[pbx].EDIT.cpMin
			mov		ecx,eax
			shr		eax,1
			and		eax,0Fh
			mov		edx,3
			mul		edx
			sub		eax,[pbx].EDIT.cpx
			mov		edx,[pbx].EDIT.fntinfo.fntwt
			mul		edx
			add		eax,[pbx].EDIT.linenrwt
			add		eax,[pbx].EDIT.selbarwt
			add		eax,[pbx].EDIT.dataxp
			test	ecx,1
			.if !ZERO?
				add		eax,[pbx].EDIT.fntinfo.fntwt
			.endif
			mov		xp,eax
			mov		eax,ecx
			shr		eax,5
			sub		eax,[psi].HEEDT.nline
			mov		edx,[pbx].EDIT.fntinfo.fntht
			mul		edx
			mov		yp,eax
			invoke SetCaretPos,xp,yp
			mov		eax,[pbx].EDIT.linenrwt
			add		eax,[pbx].EDIT.selbarwt
			mov		edx,[psi].HEEDT.rc.right
			sub		edx,[pbx].EDIT.fntinfo.fntwt
			.if sdword ptr eax>xp || sdword ptr edx<xp
				.if ![pbx].EDIT.fCaretHide
					invoke HideCaret,hWin
					mov		[pbx].EDIT.fCaretHide,TRUE
				.endif
			.else
				mov		eax,[pbx].EDIT.cpMin
				.if eax!=[pbx].EDIT.cpMax
					.if ![pbx].EDIT.fCaretHide
						invoke HideCaret,hWin
						mov		[pbx].EDIT.fCaretHide,TRUE
					.endif
				.else
					invoke ShowCaret,hWin
					mov		[pbx].EDIT.fCaretHide,FALSE
				.endif
			.endif
		.endif
	.endif
	ret

SetCaret endp

TestScrollX proc uses pbx psi,hWin:HWND
	LOCAL	xp:DWORD
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	mov		eax,[pbx].EDIT.cpMin
	mov		ecx,eax
	shr		eax,1
	and		eax,0Fh
	mov		edx,3
	mul		edx
	sub		eax,[pbx].EDIT.cpx
	mov		edx,[pbx].EDIT.fntinfo.fntwt
	mul		edx
	add		eax,[pbx].EDIT.linenrwt
	add		eax,[pbx].EDIT.selbarwt
	add		eax,[pbx].EDIT.dataxp
	test	ecx,1
	.if !ZERO?
		add		eax,[pbx].EDIT.fntinfo.fntwt
	.endif
	mov		xp,eax
	mov		eax,[pbx].EDIT.linenrwt
	add		eax,[pbx].EDIT.selbarwt
	.if sdword ptr eax>xp
		sub		eax,xp
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		xor		edx,edx
		div		ecx
		sub		eax,[pbx].EDIT.cpx
		neg		eax
		sub		eax,4
	.else
		mov		eax,[psi].HEEDT.rc.right
		sub		eax,[pbx].EDIT.fntinfo.fntwt
		.if sdword ptr eax<xp
			sub		eax,xp
			neg		eax
			mov		ecx,[pbx].EDIT.fntinfo.fntwt
			xor		edx,edx
			div		ecx
			add		eax,[pbx].EDIT.cpx
			add		eax,4
		.else
			mov		eax,[pbx].EDIT.cpx
		.endif
	.endif
	ret

TestScrollX endp

TestScrollY proc uses pbx psi,hWin:HWND
	LOCAL	sinf:SCROLLINFO
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	mov		sinf.cbSize,sizeof sinf
	mov		sinf.fMask,SIF_ALL
	invoke GetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf
	mov		eax,[pbx].EDIT.cpMin
	mov		edx,[psi].HEEDT.nline
	mov		ecx,edx
	add		ecx,sinf.nPage
	dec		ecx
	shr		eax,5
	.if eax<edx
		sub		eax,edx
	.elseif eax>ecx
		sub		eax,ecx
	.else
		xor		eax,eax
	.endif
	add		eax,[psi].HEEDT.nline
	ret

TestScrollY endp

Scroll proc uses pbx psi pdi,hWin:HWND,x:DWORD,y:DWORD
	LOCAL	sinf:SCROLLINFO
	LOCAL	rect:RECT
	LOCAL	scrollAmt:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		x, edx
	mov		y, r8d
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	mov		sinf.cbSize,sizeof sinf
	mov		sinf.fMask,SIF_ALL or SIF_DISABLENOSCROLL
	invoke GetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf
	mov		eax,y
	.if eax!=sinf.nPos
		mov		sinf.nPos,eax
		mov		sinf.nMin,0
		mov		eax,[pbx].EDIT.nbytes
		shr		eax,4
		inc		eax
		mov		ecx,[pbx].EDIT.fntinfo.fntht
		mul		ecx
		.if eax<[psi].HEEDT.rc.bottom
			mov		eax,[psi].HEEDT.rc.bottom
		.endif
		xor		edx,edx
		div		ecx
		dec		eax
		mov		sinf.nMax,eax
		mov		eax,[psi].HEEDT.rc.bottom
		xor		edx,edx
		div		ecx
		mov		sinf.nPage,eax
		invoke SetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf,TRUE
		invoke GetScrollInfo,[psi].HEEDT.hvscroll,SB_CTL,addr sinf
		mov		eax,sinf.nPos
		mov		ecx,[psi].HEEDT.nline
		.if eax!=ecx
			mov		[psi].HEEDT.nline,eax
			sub		eax,ecx
			neg		eax
			mov		ecx,[pbx].EDIT.fntinfo.fntht
			mul		ecx
			mov		scrollAmt,eax
			invoke ScrollWindow,hWin,0,scrollAmt,addr [psi].HEEDT.rc,NULL
			invoke UpdateWindow,hWin
			invoke SetCaret,hWin
		.endif
	.endif
	mov		sinf.cbSize,sizeof sinf
	mov		sinf.fMask,SIF_ALL or SIF_DISABLENOSCROLL
	invoke GetScrollInfo,[pbx].EDIT.hhscroll,SB_CTL,addr sinf
	mov		eax,x
	.if eax!=sinf.nPos
		mov		sinf.nPos,eax
		mov		sinf.nMin,0
		mov		eax,[psi].HEEDT.rc.right
		sub		eax,[pbx].EDIT.selbarwt
		sub		eax,[pbx].EDIT.linenrwt
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		xor		edx,edx
		div		ecx
		mov		sinf.nPage,eax
		mov		eax,[pbx].EDIT.asciixp
		add		eax,[pbx].EDIT.asciiwt
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		xor		edx,edx
		div		ecx
		mov		sinf.nMax,eax
		invoke SetScrollInfo,[pbx].EDIT.hhscroll,SB_CTL,addr sinf,TRUE
		invoke GetScrollInfo,[pbx].EDIT.hhscroll,SB_CTL,addr sinf
		mov		eax,sinf.nPos
		mov		ecx,[pbx].EDIT.cpx
		.if eax!=ecx
			mov		[pbx].EDIT.cpx,eax
			sub		eax,ecx
			neg		eax
			mov		ecx,[pbx].EDIT.fntinfo.fntwt
			mul		ecx
			mov		edi,eax
			invoke CopyRect,addr rect,addr [pbx].EDIT.edta.rc
			mov		eax,[pbx].EDIT.linenrwt
			add		eax,[pbx].EDIT.selbarwt
			add		eax,SPCWT
			mov		rect.left,eax
			invoke ScrollWindow,[pbx].EDIT.edta.hwnd,edi,0,addr rect,addr rect
			invoke CopyRect,addr rect,addr [pbx].EDIT.edtb.rc
			mov		eax,[pbx].EDIT.linenrwt
			add		eax,[pbx].EDIT.selbarwt
			add		eax,SPCWT
			mov		rect.left,eax
			invoke ScrollWindow,[pbx].EDIT.edtb.hwnd,edi,0,addr rect,addr rect
			invoke UpdateWindow,hWin
			invoke SetCaret,hWin
		.endif
	.endif
	ret

Scroll endp

GetCharFromPos proc uses pbx psi,hWin:HWND,x:DWORD,y:DWORD
	LOCAL	cp:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		x, edx
	mov		y, r8d
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	mov		eax,y
	.if sdword ptr eax<0
		xor		eax,eax
	.elseif eax>[psi].HEEDT.rc.bottom
		mov		eax,[psi].HEEDT.rc.bottom
	.endif
	mov		ecx,[pbx].EDIT.fntinfo.fntht
	xor		edx,edx
	div		ecx
	add		eax,[psi].HEEDT.nline
	shl		eax,4
	.if eax>[pbx].EDIT.nbytes
		mov		eax,[pbx].EDIT.nbytes
		and		eax,0FFFFFFF0h
	.endif
	shl		eax,1
	mov		cp,eax
	mov		eax,[pbx].EDIT.cpx
	mov		ecx,[pbx].EDIT.fntinfo.fntwt
	mul		ecx
	mov		edx,eax
	mov		eax,x
	sub		eax,[pbx].EDIT.dataxp
	sub		eax,[pbx].EDIT.linenrwt
	sub		eax,[pbx].EDIT.selbarwt
	add		eax,edx
	.if sdword ptr eax<0
		xor		eax,eax
	.endif
	mov		ecx,[pbx].EDIT.fntinfo.fntwt
	mov		edx,ecx
	add		ecx,ecx
	add		ecx,edx
	shl		eax,1
	add		eax,edx
	xor		edx,edx
	div		ecx
	.if eax>31
		mov		eax,31
	.endif
	add		eax,cp
	mov		ecx,[pbx].EDIT.nbytes
	shl		ecx,1
	.if eax>ecx
		mov		eax,ecx
	.endif
	ret

GetCharFromPos endp

ScrollCaret proc uses pbx psi,hWin:HWND
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	.if hWin
		invoke GetWindowLongAuto,hWin,0
		mov		pbx,pax
		mov		pax,hWin
		.if pax==[pbx].EDIT.edta.hwnd
			lea		psi,[pbx].EDIT.edta
		.else
			lea		psi,[pbx].EDIT.edtb
		.endif
		invoke TestScrollY,hWin
		.if eax!=[psi].HEEDT.nline
			invoke Scroll,hWin,[pbx].EDIT.cpx,eax
		.endif
		invoke TestScrollX,hWin
		.if eax!=[pbx].EDIT.cpx
			invoke Scroll,hWin,eax,[psi].HEEDT.nline
		.endif
		invoke SetCaret,hWin
	.endif
	ret

ScrollCaret endp
