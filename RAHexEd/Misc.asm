.code

SetFont proc uses pbx pdi,hMem:PARG,lpRafont:PARG
	LOCAL	hDC:HDC
	LOCAL	dtp:DRAWTEXTPARAMS
	LOCAL	rect:RECT
	LOCAL	pt:POINT
	LOCAL	tm:TEXTMETRIC
	LOCAL	buffer[4]:BYTE
	LOCAL	fFixed:DWORD
	LOCAL	svOldFont:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		lpRafont, rdx
ENDIF

	mov		pbx,hMem
	mov		pdx,lpRafont
	mov		pax,[pdx].HEFONT.hFont
	mov		[pbx].EDIT.fnt.hFont,pax
	mov		pax,[pdx].HEFONT.hLnrFont
	mov		[pbx].EDIT.fnt.hLnrFont,pax
	invoke GetDC,[pbx].EDIT.hwnd
	mov		hDC,pax
	invoke SelectObject,hDC,[pbx].EDIT.fnt.hFont
	mov		svOldFont,pax
	mov		dword ptr buffer,'iiii'
	invoke GetTextExtentPoint32,hDC,addr buffer,4,addr pt
	mov		eax,pt.x
	mov		fFixed,eax
	mov		dword ptr buffer,'WWWW'
	invoke GetTextExtentPoint32,hDC,addr buffer,4,addr pt
	sub		fFixed,eax
	;Get height & width
	invoke GetTextExtentPoint32,hDC,addr szX,16,addr pt
	mov		eax,pt.x
	shr		eax,4
	mov		pt.x,eax
	mov		[pbx].EDIT.fntinfo.fntwt,eax
	mov		eax,pt.y
	add		eax,[pbx].EDIT.fntinfo.linespace
	mov		[pbx].EDIT.fntinfo.fntht,eax
	invoke SelectObject,hDC,svOldFont
	invoke ReleaseDC,0,hDC
	test	[pbx].EDIT.fstyle,HEX_STYLE_NOADDRESS
	.if ZERO?
		mov		[pbx].EDIT.addrxp,SPCWT
		mov		eax,pt.x
		shl		eax,3
		mov		[pbx].EDIT.addrwt,eax
		add		eax,SPCWT*2+1
		add		eax,[pbx].EDIT.addrxp
	.else
		mov		[pbx].EDIT.addrxp,0
		mov		[pbx].EDIT.addrwt,0
		mov		eax,SPCWT
	.endif
	mov		[pbx].EDIT.dataxp,eax
	mov		eax,pt.x
	shl		eax,4
	mov		ecx,eax
	shl		eax,1
	add		eax,ecx
	sub		eax,pt.x
	mov		[pbx].EDIT.datawt,eax
	test	[pbx].EDIT.fstyle,HEX_STYLE_NOASCII
	.if ZERO?
		add		eax,SPCWT*2+1
		add		eax,[pbx].EDIT.dataxp
		mov		[pbx].EDIT.asciixp,eax
		mov		eax,pt.x
		shl		eax,4
		mov		[pbx].EDIT.asciiwt,eax
	.else
		mov		eax,[pbx].EDIT.dataxp
		add		eax,[pbx].EDIT.datawt
		mov		[pbx].EDIT.asciixp,eax
		mov		[pbx].EDIT.asciiwt,0
	.endif
	mov		eax,fFixed
	ret

SetFont endp

DestroyBrushes proc uses pbx,hMem:PARG
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	mov		pax,[pbx].EDIT.br.hBrBck
	.if pax
		invoke DeleteObject,pax
	.endif
	mov		pax,[pbx].EDIT.br.hBrSelBck
	.if pax
		invoke DeleteObject,pax
	.endif
	mov		pax,[pbx].EDIT.br.hBrLfSelBck
	.if pax
		invoke DeleteObject,pax
	.endif
	mov		pax,[pbx].EDIT.br.hBrAscSelBck
	.if pax
		invoke DeleteObject,pax
	.endif
	mov		pax,[pbx].EDIT.br.hBrSelBar
	.if pax
		invoke DeleteObject,pax
	.endif
	mov		pax,[pbx].EDIT.br.hPenSelbar
	.if pax
		invoke DeleteObject,pax
	.endif
	ret

DestroyBrushes endp

CreateBrushes proc uses pbx,hMem:PARG
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	invoke DestroyBrushes,pbx
	invoke CreateSolidBrush,[pbx].EDIT.clr.bckcol
	mov		[pbx].EDIT.br.hBrBck,pax
	invoke CreateSolidBrush,[pbx].EDIT.clr.selbckcol
	mov		[pbx].EDIT.br.hBrSelBck,pax
	invoke CreateSolidBrush,[pbx].EDIT.clr.sellfbckcol
	mov		[pbx].EDIT.br.hBrLfSelBck,pax
	invoke CreateSolidBrush,[pbx].EDIT.clr.selascbckcol
	mov		[pbx].EDIT.br.hBrAscSelBck,pax
	invoke CreateSolidBrush,[pbx].EDIT.clr.selbarbck
	mov		[pbx].EDIT.br.hBrSelBar,pax
	invoke CreatePen,PS_SOLID,1,[pbx].EDIT.clr.selbarpen
	mov		[pbx].EDIT.br.hPenSelbar,pax
	ret

CreateBrushes endp

DwToAscii proc uses pbx psi pdi,dwVal:DWORD,lpAscii:PARG
IFDEF RAX64
	mov		dwVal, ecx
	mov		lpAscii, rdx
ENDIF

	mov		eax,dwVal
	mov		pdi,lpAscii
	or		eax,eax
	jns		pos
	mov		byte ptr [pdi],'-'
	neg		eax
	inc		pdi
  pos:
	mov		ecx,429496730
	mov		psi,pdi
  @@:
	mov		ebx,eax
	mul		ecx
	mov		eax,edx
	lea		edx,[edx*4+edx]
	add		edx,edx
	sub		ebx,edx
	add		bl,'0'
	mov		[pdi],bl
	inc		pdi
	or		eax,eax
	jne		@b
	mov		byte ptr [pdi],al
	.while psi<pdi
		dec		pdi
		mov		al,[psi]
		mov		ah,[pdi]
		mov		[pdi],al
		mov		[psi],ah
		inc		psi
	.endw
	ret

DwToAscii endp

ConvertHexString proc uses psi pdi,lpStr:PARG
IFDEF RAX64
	mov		lpStr, rcx
ENDIF

	mov		psi,lpStr
	mov		pdi,offset charbuff
  NxtByte:
	mov		al,[psi]
	.if al
		inc		psi
		.if (al>='0' && al<='9') || (al>='A' && al<='F') || (al>='a' && al<='f')
			.if al>='a'
				and		al,5Fh
			.endif
			.if al>='A'
				sub		al,'A'-10
			.else
				sub		al,'0'
			.endif
			shl		al,4
			mov		ah,al
		.else
			jmp		NxtByte
		.endif
	  NxtNybble:
		mov		al,[psi]
		.if al
			inc		psi
			.if (al>='0' && al<='9') || (al>='A' && al<='F') || (al>='a' && al<='f')
				.if al>='a'
					and		al,5Fh
				.endif
				.if al>='A'
					sub		al,'A'-10
				.else
					sub		al,'0'
				.endif
				or		ah,al
			.else
				jmp		NxtNybble
			.endif
		.endif
		mov		[pdi],ah
		inc		pdi
		lea		pax,charbuff+sizeof charbuff
		cmp		pdi,pax
		jne		NxtByte
	.endif
	mov		pax,pdi
	lea		pcx,charbuff
	sub		pax,pcx
	mov		pdx,psi
	sub		pdx,lpStr
	ret

ConvertHexString endp

SelChange proc uses pbx,hMem:PARG,nSelTyp:DWORD
	LOCAL	hesel:HESELCHANGE
IFDEF RAX64
	mov		hMem, rcx
	mov		nSelTyp, edx
ENDIF

	mov		pbx,hMem
	mov		pax,[pbx].EDIT.hwnd
	mov		hesel.nmhdr.hwndFrom,pax
	mov		eax,[pbx].EDIT.ID
	mov		hesel.nmhdr.idFrom,pax
IFDEF RAX64
	mov		hesel.nmhdr._code,EN_SELCHANGE
ELSE
	mov		hesel.nmhdr.code,EN_SELCHANGE
ENDIF

	mov		eax,[pbx].EDIT.cpMin
	mov		hesel.chrg.cpMin,eax
	mov		eax,[pbx].EDIT.cpMax
	mov		hesel.chrg.cpMax,eax

	mov		eax,nSelTyp
	mov		hesel.seltyp,ax
	mov		eax,[pbx].EDIT.cpMin
	shr		eax,5
	mov		hesel.line,eax
	mov		eax,[pbx].EDIT.nbytes
	shr		eax,4
	mov		hesel.nlines,eax

	mov		eax,[pbx].EDIT.fChanged
	mov		hesel.fchanged,eax
	invoke SendMessage,[pbx].EDIT.hpar,WM_NOTIFY,[pbx].EDIT.ID,addr hesel
	ret

SelChange endp
