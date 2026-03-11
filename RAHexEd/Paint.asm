
.code

HexAddr:
	push	pcx
	mov		ecx,8
  @@:
	call	Nybble
	mov		[pdi],dl
	inc		pdi
	dec		ecx
	jne		@b
	mov		[pdi],cl
	pop		pcx
	retn

HexByte:
	mov		al,[psi+pbx]
	shl		eax,24
	call	Nybble
	mov		[pdi],dl
	inc		pdi
	call	Nybble
	mov		[pdi],dl
	inc		pdi
	inc		ecx
	inc		ebx
	.if ecx==8
		mov		word ptr [pdi],'-'
	.else
		mov		word ptr [pdi],' '
	.endif
	inc		pdi
	retn

Nybble:
	rol		eax,4
	push	pax
	and		eax,0Fh
	.if eax<=9
		add		eax,'0'
	.else
		add		eax,hex
	.endif
	mov		edx,eax
	pop		pax
	retn

Ascii:
	.if ecx<16
		push	pcx
		sub		ecx,16
		neg		ecx
		mov		eax,ecx
		shl		ecx,1
		add		ecx,eax
		mov		al,' '
		rep stosb
		pop		pcx
	.endif
	sub		ebx,ecx
	push	pcx
	.while ecx
		mov		al,[psi+pbx]
		.if al<20h || al>7Eh
			mov		al,'.'
		.endif
		mov		[pdi],al
		inc		pdi
		inc		ebx
		dec		ecx
	.endw
	pop		pcx
	sub		ecx,16
	neg		ecx
	mov		al,' '
	rep stosb
	retn

HexLine proc uses pbx psi pdi,lpMem:PARG,nBytes:DWORD,nLine:DWORD,lpString:PARG
IFDEF RAX64
	mov		lpMem, rcx
	mov		nBytes, edx
	mov		nLine, r8d
	mov		lpString, r9
ENDIF

	mov		psi,lpMem
	mov		pdi,lpString
	mov		byte ptr [pdi],0
	mov		ebx,nLine
	shl		ebx,4
	.if ebx<=nBytes
		mov		eax,ebx
		call	HexAddr
		xor		ecx,ecx
		.while ebx<nBytes && ecx<16
			call	HexByte
		.endw
		call	Ascii
		xor		eax,eax
		inc		eax
	.else
		xor		eax,eax
	.endif
	ret

HexLine endp

HexPaint proc uses pbx psi pdi,hWin:HWND
	LOCAL	ps:PAINTSTRUCT
	LOCAL	rect:RECT
	LOCAL	lpMem:PARG
	LOCAL	buffer[256]:BYTE
	LOCAL	cpx:DWORD
	LOCAL	hRgn:PARG
	LOCAL	nSt:DWORD
	LOCAL	nEn:DWORD
	LOCAL	nLeft:DWORD
	LOCAL	nHilite:DWORD
	LOCAL	nRight:DWORD
	LOCAL	selbr:PARG
	LOCAL	save_left:DWORD
	LOCAL	save_right:DWORD
	LOCAL	save_bottom:DWORD
	LOCAL	lpBuf:PARG
	LOCAL	tmpDw:DWORD
	LOCAL	svOldFont:PARG
	LOCAL	svOldPen:PARG
	LOCAL	svLoopY:DWORD
	LOCAL	svPdi:PARG
	LOCAL	svDx:DWORD
	LOCAL	svAx:DWORD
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
	mov		pdx,[pbx].EDIT.br.hBrLfSelBck
	mov		pax,hWin
	.if pax==[pbx].EDIT.focus
		mov		pdx,[pbx].EDIT.br.hBrSelBck
	.endif
	mov		selbr,pdx
	mov		eax,[pbx].EDIT.linenrwt
	add		eax,[pbx].EDIT.selbarwt
	mov		edx,SW_SHOWNA
	.if !eax
		mov		edx,SW_HIDE
	.endif
	invoke ShowWindow,[pbx].EDIT.hsta,edx
	test	[pbx].EDIT.fstyle,HEX_STYLE_NOUPPERCASE
	.if ZERO?
		mov		hex,'A'-10
	.else
		mov		hex,'a'-10
	.endif
	mov		eax,[pbx].EDIT.cpMin
	mov		ecx,[pbx].EDIT.cpMax
	shr		eax,1
	shr		ecx,1
	.if eax>ecx
		xchg	eax,ecx
	.endif
	mov		nSt,eax
	mov		nEn,ecx
	mov		eax,[pbx].EDIT.cpx
	mov		ecx,[pbx].EDIT.fntinfo.fntwt
	mul		ecx
	mov		cpx,eax
	invoke GetClientRect,hWin,addr rect
	invoke BeginPaint,hWin,addr ps
	invoke SelectObject,ps.hdc,[pbx].EDIT.fnt.hFont
	mov		svOldFont,pax
	invoke SelectObject,ps.hdc,[pbx].EDIT.br.hPenSelbar
	mov		svOldPen,pax
	invoke SetBkMode,ps.hdc,TRANSPARENT
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		lpMem,pax
	mov		eax,[pbx].EDIT.linenrwt
	add		eax,[pbx].EDIT.selbarwt
	.if !eax
		dec		eax
	.endif
	add		eax,SPCWT
	mov		rect.left,eax
	mov		eax,[pbx].EDIT.fstyle
	and		eax,HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
	.if eax!=HEX_STYLE_NOSPLITT or HEX_STYLE_NOVSCROLL
		sub		rect.right,SBWT
	.endif
	invoke CreateRectRgn,rect.left,rect.top,rect.right,rect.bottom
	mov		hRgn,pax
	sub		rect.left,SPCWT-1
	xor		edx,edx
	mov		edi,[psi].HEEDT.nline
	.while edx<rect.bottom
		mov		svLoopY,edx
		mov		eax,rect.top
		.if eax<ps.rcPaint.bottom
			add		eax,[pbx].EDIT.fntinfo.fntht
			.if eax>ps.rcPaint.top
				mov		ecx,rect.bottom
				mov		save_bottom,ecx
				mov		rect.bottom,eax
				invoke FillRect,ps.hdc,addr rect,[pbx].EDIT.br.hBrBck
				invoke SelectClipRgn,ps.hdc,hRgn
				mov		svPdi,pdi
				test	[pbx].EDIT.fstyle,HEX_STYLE_NOADDRESS
				.if ZERO?
					mov		edi,[pbx].EDIT.dataxp
					add		edi,[pbx].EDIT.linenrwt
					add		edi,[pbx].EDIT.selbarwt
					sub		edi,cpx
					sub		edi,SPCWT+1
					invoke MoveToEx,ps.hdc,edi,0,NULL
					invoke LineTo,ps.hdc,edi,rect.bottom
				.endif
				test	[pbx].EDIT.fstyle,HEX_STYLE_NOASCII
				.if ZERO?
					mov		edi,[pbx].EDIT.asciixp
					add		edi,[pbx].EDIT.linenrwt
					add		edi,[pbx].EDIT.selbarwt
					sub		edi,cpx
					sub		edi,SPCWT+1
					invoke MoveToEx,ps.hdc,edi,0,NULL
					invoke LineTo,ps.hdc,edi,rect.bottom
				.endif
				mov		pdi,svPdi
				invoke HexLine,lpMem,[pbx].EDIT.nbytes,edi,addr buffer
				mov		esi,eax
				.if eax
					call	DrawSelBack
					invoke SelectObject,ps.hdc,[pbx].EDIT.fnt.hFont
					test	[pbx].EDIT.fstyle,HEX_STYLE_NOADDRESS
					.if ZERO?
						invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.adrtxtcol
						mov		edx,[pbx].EDIT.addrxp
						add		edx,[pbx].EDIT.linenrwt
						add		edx,[pbx].EDIT.selbarwt
						sub		edx,cpx
						invoke TextOut,ps.hdc,edx,rect.top,addr buffer,8
					.endif
					mov		edx,[pbx].EDIT.dataxp
					add		edx,[pbx].EDIT.linenrwt
					add		edx,[pbx].EDIT.selbarwt
					sub		edx,cpx
					.if nHilite
						.if nLeft
							mov		svDx,edx
							invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.dtatxtcol
							mov		edx,svDx
							mov		eax,nLeft
							shl		eax,1
							add		eax,nLeft
							mov		svAx,eax
							mov		svDx,edx
							invoke TextOut,ps.hdc,edx,rect.top,addr buffer[8],eax
							mov		ecx,svDx
							mov		eax,svAx
							mov		edx,[pbx].EDIT.fntinfo.fntwt
							mul		edx
							mov		edx,ecx
							add		edx,eax
						.endif
						mov		svDx,edx
						invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.seltxtcol
						mov		edx,svDx
						mov		eax,nHilite
						shl		eax,1
						add		eax,nHilite
						mov		ecx,nLeft
						shl		ecx,1
						add		ecx,nLeft
						lea		pcx,buffer[pcx+8]
						mov		lpBuf,pcx
						mov		svAx,eax
						mov		svDx,edx
						invoke TextOut,ps.hdc,edx,rect.top,lpBuf,eax
						mov		ecx,svDx
						mov		eax,svAx
						dec		eax
						mov		edx,[pbx].EDIT.fntinfo.fntwt
						mul		edx
						mov		edx,ecx
						add		edx,eax
						.if nRight
							mov		svDx,edx
							invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.dtatxtcol
							mov		edx,svDx
							mov		eax,nRight
							shl		eax,1
							add		eax,nRight
							mov		ecx,nLeft
							add		ecx,nHilite
							shl		ecx,1
							add		ecx,nLeft
							add		ecx,nHilite
							dec		ecx
							inc		eax
							lea		pcx,buffer[pcx+8]
							mov		lpBuf,pcx
							invoke TextOut,ps.hdc,edx,rect.top,lpBuf,eax
						.endif
					.else
						mov		svDx,edx
						invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.dtatxtcol
						mov		edx,svDx
						invoke TextOut,ps.hdc,edx,rect.top,addr buffer[8],47
					.endif
					test	[pbx].EDIT.fstyle,HEX_STYLE_NOASCII
					.if ZERO?
						call	DrawSelAsciiBack
						invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.asctxtcol
						mov		edx,[pbx].EDIT.asciixp
						add		edx,[pbx].EDIT.linenrwt
						add		edx,[pbx].EDIT.selbarwt
						sub		edx,cpx
						invoke TextOut,ps.hdc,edx,rect.top,addr buffer[8+47+1],16
					.endif
				.endif
				invoke SelectClipRgn,ps.hdc,NULL
				mov		eax,rect.left
				mov		save_left,eax
				mov		eax,rect.right
				mov		save_right,eax
				mov		rect.left,0
				mov		eax,[pbx].EDIT.linenrwt
				add		eax,[pbx].EDIT.selbarwt
				.if eax
					mov		rect.right,eax
					invoke FillRect,ps.hdc,addr rect,[pbx].EDIT.br.hBrSelBar
					invoke MoveToEx,ps.hdc,rect.right,0,NULL
					invoke LineTo,ps.hdc,rect.right,rect.bottom
					.if esi
						invoke FindBookmark,[pbx].EDIT.hwnd,edi
						.if eax!=-1
							mov		eax,[pbx].EDIT.selbarwt
							add		eax,[pbx].EDIT.linenrwt
							sub		eax,12
							mov		edx,[pbx].EDIT.fntinfo.fntht
							sub		edx,7
							shr		edx,1
							add		edx,rect.top
							mov		tmpDw,edx
							invoke ImageList_Draw,hIml,2,ps.hdc,eax,tmpDw,ILD_NORMAL
						.endif
					.endif
					mov		eax,[pbx].EDIT.linenrwt
					.if eax && esi
						mov		rect.right,eax
						dec		rect.bottom
						invoke SelectObject,ps.hdc,[pbx].EDIT.fnt.hLnrFont
						mov		edx,edi
						inc		edx
						invoke DwToAscii,edx,addr buffer
						invoke SetTextColor,ps.hdc,[pbx].EDIT.clr.lnrcol
						invoke DrawText,ps.hdc,addr buffer,-1,addr rect,DT_RIGHT or DT_SINGLELINE or DT_BOTTOM
					.endif
				.endif
				mov		eax,save_right
				mov		rect.right,eax
				mov		eax,save_left
				mov		rect.left,eax
				mov		eax,save_bottom
				mov		rect.bottom,eax
			.endif
		.endif
		mov		edx,svLoopY
		inc		edi
		add		edx,[pbx].EDIT.fntinfo.fntht
		mov		rect.top,edx
	.endw
	invoke GlobalUnlock,[pbx].EDIT.hmem
	;Restore pen
	invoke SelectObject,ps.hdc,svOldPen
	;Restore font
	invoke SelectObject,ps.hdc,svOldFont
	invoke DeleteObject,hRgn
	invoke EndPaint,hWin,addr ps
	ret

DrawSelBack:
	xor		eax,eax
	mov		nLeft,eax
	mov		nHilite,eax
	mov		nRight,eax
	mov		eax,nSt
	mov		ecx,nEn
	mov		edx,edi
	shl		edx,4
	.if eax>=edx && eax!=ecx
		sub		eax,edx
		.if eax<16
			mov		nLeft,eax
			add		edx,16
			.if ecx<=edx
				sub		edx,ecx
				mov		nRight,edx
				sub		ecx,eax

				mov		edx,edi
				shl		edx,4
				sub		ecx,edx
				mov		nHilite,ecx
			.else
				.if edx>16
					mov		edx,16
				.endif
				sub		edx,eax
				mov		nHilite,edx
			.endif
		.endif
	.elseif ecx>edx && eax!=ecx
		sub		ecx,edx
		.if ecx>16
			mov		ecx,16
		.endif
		mov		nHilite,ecx
		mov		eax,16
		sub		eax,ecx
		mov		nRight,eax
	.endif
	.if nHilite
		mov		eax,rect.left
		mov		save_left,eax
		mov		eax,rect.right
		mov		save_right,eax
		mov		eax,[pbx].EDIT.cpx
		mov		edx,[pbx].EDIT.fntinfo.fntwt
		mul		edx
		mov		edx,eax
		mov		eax,[pbx].EDIT.dataxp
		add		eax,[pbx].EDIT.linenrwt
		add		eax,[pbx].EDIT.selbarwt
		sub		eax,edx
		mov		rect.left,eax
		add		eax,[pbx].EDIT.datawt
		mov		rect.right,eax
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		mov		eax,nLeft
		mul		ecx
		mov		edx,3
		mul		edx
		add		rect.left,eax
		mov		eax,nRight
		mul		ecx
		mov		edx,3
		mul		edx
		sub		rect.right,eax
		invoke FillRect,ps.hdc,addr rect,selbr
		mov		eax,save_right
		mov		rect.right,eax
		mov		eax,save_left
		mov		rect.left,eax
	.endif
	retn

DrawSelAsciiBack:
	xor		eax,eax
	mov		nLeft,eax
	mov		nHilite,eax
	mov		nRight,eax
	mov		eax,nSt
	mov		ecx,nEn
	.if eax==ecx
		inc		ecx
	.endif
	mov		edx,edi
	shl		edx,4
	.if eax>=edx && eax!=ecx
		sub		eax,edx
		.if eax<16
			mov		nLeft,eax
			add		edx,16
			.if ecx<=edx
				sub		edx,ecx
				mov		nRight,edx
				sub		ecx,eax

				mov		edx,edi
				shl		edx,4
				sub		ecx,edx
				mov		nHilite,ecx
			.else
				.if edx>16
					mov		edx,16
				.endif
				sub		edx,eax
				mov		nHilite,edx
			.endif
		.endif
	.elseif ecx>edx && eax!=ecx
		sub		ecx,edx
		.if ecx>16
			mov		ecx,16
		.endif
		mov		nHilite,ecx
		mov		eax,16
		sub		eax,ecx
		mov		nRight,eax
	.endif
	.if nHilite
		mov		eax,rect.left
		mov		save_left,eax
		mov		eax,rect.right
		mov		save_right,eax
		mov		eax,[pbx].EDIT.cpx
		mov		edx,[pbx].EDIT.fntinfo.fntwt
		mul		edx
		mov		edx,eax
		mov		eax,[pbx].EDIT.asciixp
		add		eax,[pbx].EDIT.linenrwt
		add		eax,[pbx].EDIT.selbarwt
		sub		eax,edx
		mov		rect.left,eax
		add		eax,[pbx].EDIT.asciiwt
		mov		rect.right,eax
		mov		ecx,[pbx].EDIT.fntinfo.fntwt
		mov		eax,nLeft
		mul		ecx
		add		rect.left,eax
		mov		eax,nRight
		mul		ecx
		sub		rect.right,eax
		invoke FillRect,ps.hdc,addr rect,[pbx].EDIT.br.hBrAscSelBck
		mov		eax,save_right
		mov		rect.right,eax
		mov		eax,save_left
		mov		rect.left,eax
	.endif
	retn

HexPaint endp

InvalidateLine proc uses pbx psi,hWin:HWND,cp:DWORD
	LOCAL	rect:RECT
IFDEF RAX64
	mov		hWin, rcx
	mov		cp, edx
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	invoke CopyRect,addr rect,addr [psi].HEEDT.rc
	mov		eax,cp
	shr		eax,5
	sub		eax,[psi].HEEDT.nline
	.if !CARRY?
		mov		ecx,[pbx].EDIT.fntinfo.fntht
		mul		ecx
		.if eax<rect.bottom
			mov		rect.top,eax
			add		eax,ecx
			mov		rect.bottom,eax
			invoke InvalidateRect,hWin,addr rect,TRUE
		.endif
	.endif
	ret

InvalidateLine endp

InvalidateSelection proc uses pbx psi,hWin:HWND,cpMin:DWORD,cpMax:DWORD
	LOCAL	rect:RECT
	LOCAL	svLoopA:DWORD
	LOCAL	svLoopC:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		cpMin, edx
	mov		cpMax, r8d
ENDIF

	invoke GetWindowLongAuto,hWin,0
	mov		pbx,pax
	mov		pax,hWin
	.if pax==[pbx].EDIT.edta.hwnd
		lea		psi,[pbx].EDIT.edta
	.else
		lea		psi,[pbx].EDIT.edtb
	.endif
	mov		eax,cpMin
	mov		ecx,cpMax
	shr		eax,5
	shr		ecx,5
	.if eax>ecx
		xchg	eax,ecx
	.endif
	.if eax<[psi].HEEDT.nline
		mov		eax,[psi].HEEDT.nline
	.endif
	.while eax<=ecx
		mov		svLoopA,eax
		mov		svLoopC,ecx
		invoke CopyRect,addr rect,addr [psi].HEEDT.rc
		mov		eax,svLoopA
		sub		eax,[psi].HEEDT.nline
		mov		ecx,[pbx].EDIT.fntinfo.fntht
		mul		ecx
		.if eax<rect.bottom
			mov		rect.top,eax
			add		eax,ecx
			mov		rect.bottom,eax
			invoke InvalidateRect,hWin,addr rect,TRUE
		.else
			.break
		.endif
		mov		ecx,svLoopC
		mov		eax,svLoopA
		inc		eax
	.endw
	ret

InvalidateSelection endp
