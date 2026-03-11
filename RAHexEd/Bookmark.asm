
.data?

iBookmark			dd ?
Bookmark			HEBMK 32 dup(<?>)

.code

SetBookmark proc uses pdi,hWin:PARG,nLine:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		nLine, edx
ENDIF

	mov		pdi,offset Bookmark
	xor		ecx,ecx
	.while ecx<sizeof Bookmark/sizeof HEBMK
		.if ![pdi].HEBMK.hWin
			mov		pax,hWin
			mov		[pdi].HEBMK.hWin,pax
			mov		eax,nLine
			mov		[pdi].HEBMK.nLine,eax
			jmp		Ex
		.endif
		add		pdi,sizeof HEBMK
		inc		ecx
	.endw
	xor		ecx,ecx
	dec		ecx
  Ex:
	mov		eax,ecx
	ret

SetBookmark endp

ClrBookmark proc uses psi pdi,nInx:DWORD
IFDEF RAX64
	mov		nInx, ecx
ENDIF

	mov		pdi,offset Bookmark
	mov		ecx,nInx
	; Advance pdi to Bookmark[nInx]
	imul	eax,ecx,sizeof HEBMK
	add		pdi,pax
	; psi = source = Bookmark[nInx+1]
	lea		psi,[pdi+sizeof HEBMK]
	mov		edx,ecx
	inc		edx
	.while edx<sizeof Bookmark/sizeof HEBMK
		mov		pax,[psi].HEBMK.hWin
		mov		[pdi].HEBMK.hWin,pax
		mov		eax,[psi].HEBMK.nLine
		mov		[pdi].HEBMK.nLine,eax
		add		pdi,sizeof HEBMK
		add		psi,sizeof HEBMK
		inc		edx
	.endw
	; Clear the last slot (pdi now points to it)
	xor		eax,eax
	mov		[pdi].HEBMK.hWin,pax
	mov		[pdi].HEBMK.nLine,eax
	ret

ClrBookmark endp

FindBookmark proc uses pdi,hWin:PARG,nLine:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		nLine, edx
ENDIF

	mov		pdi,offset Bookmark
	mov		pax,hWin
	mov		edx,nLine
	xor		ecx,ecx
	.while ecx<sizeof Bookmark/sizeof HEBMK
		cmp		pax,[pdi].HEBMK.hWin
		jne		@f
		cmp		edx,[pdi].HEBMK.nLine
		je		Ex
	  @@:
		add		pdi,sizeof HEBMK
		inc		ecx
	.endw
	xor		ecx,ecx
	dec		ecx
  Ex:
	mov		eax,ecx
	ret

FindBookmark endp

ToggleBookmark proc hWin:PARG,nLine:DWORD
IFDEF RAX64
	mov		hWin, rcx
	mov		nLine, edx
ENDIF

	invoke FindBookmark,hWin,nLine
	.if eax==-1
		invoke SetBookmark,hWin,nLine
		.if eax!=-1
			mov		iBookmark,eax
		.endif
	.else
		invoke ClrBookmark,eax
	.endif
	ret

ToggleBookmark endp

NxtBookmark proc uses pdi,lpHEBMK:PARG
IFDEF RAX64
	mov		lpHEBMK, rcx
ENDIF

	mov		pdi,offset Bookmark
	mov		ecx,iBookmark
	inc		ecx
	.if ecx>=sizeof Bookmark/sizeof HEBMK
		xor		ecx,ecx
	.endif
	; Compute byte offset for element ecx
	imul	eax,ecx,sizeof HEBMK
	add		pdi,pax
	.if ![pdi].HEBMK.hWin
		xor		ecx,ecx
		mov		pdi,offset Bookmark
	.endif
	mov		iBookmark,ecx
	mov		pdx,lpHEBMK
	mov		eax,[pdi].HEBMK.nLine
	mov		[pdx].HEBMK.nLine,eax
	mov		pax,[pdi].HEBMK.hWin
	mov		[pdx].HEBMK.hWin,pax
	.if pax
		xor		eax,eax
		inc		eax
	.endif
	ret

NxtBookmark endp

PrvBookmark proc uses pdi,lpHEBMK:PARG
IFDEF RAX64
	mov		lpHEBMK, rcx
ENDIF

	mov		pdi,offset Bookmark
	mov		ecx,iBookmark
	dec		ecx
	jns		@f
	mov		ecx,sizeof Bookmark/sizeof HEBMK-1
  @@:
	; Compute byte offset for element ecx
	imul	eax,ecx,sizeof HEBMK
	add		pdi,pax
	.while ecx
		.break .if [pdi].HEBMK.hWin
		sub		pdi,sizeof HEBMK
		dec		ecx
	.endw
	mov		iBookmark,ecx
	mov		pdx,lpHEBMK
	mov		eax,[pdi].HEBMK.nLine
	mov		[pdx].HEBMK.nLine,eax
	mov		pax,[pdi].HEBMK.hWin
	mov		[pdx].HEBMK.hWin,pax
	.if pax
		xor		eax,eax
		inc		eax
	.endif
	ret

PrvBookmark endp

ClearBookmarks proc uses pbx psi pdi
	LOCAL	savedEcx:DWORD

	mov		pdi,offset Bookmark
	xor		ecx,ecx
	.while ecx<sizeof Bookmark/sizeof HEBMK
		mov		pax,[pdi].HEBMK.hWin
		.if pax
			mov		esi,[pdi].HEBMK.nLine
			mov		savedEcx,ecx
			invoke GetWindowLongAuto,pax,0
			mov		pbx,pax
			shl		esi,5
			invoke InvalidateLine,[pbx].EDIT.edta.hwnd,esi
			invoke InvalidateLine,[pbx].EDIT.edtb.hwnd,esi
			mov		ecx,savedEcx
			xor		eax,eax
			mov		[pdi].HEBMK.hWin,pax
			mov		[pdi].HEBMK.nLine,eax
		.endif
		add		pdi,sizeof HEBMK
		inc		ecx
	.endw
	ret

ClearBookmarks endp

ClearWinBookmarks proc uses pdi,hWin:PARG
	LOCAL	savedEcx:DWORD
IFDEF RAX64
	mov		hWin, rcx
ENDIF

	mov		pdi,offset Bookmark
	xor		ecx,ecx
	.while ecx<sizeof Bookmark/sizeof HEBMK
		mov		pax,[pdi].HEBMK.hWin
		.if pax==hWin
			mov		savedEcx,ecx
			invoke ClrBookmark,ecx
			mov		ecx,savedEcx
		.endif
		add		pdi,sizeof HEBMK
		inc		ecx
	.endw
	ret

ClearWinBookmarks endp
