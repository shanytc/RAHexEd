
.code

SetClipData proc lpData:LPSTR,dwSize:dword
	LOCAL	hMem:HANDLE
	LOCAL	pMem:PARG
IFDEF RAX64
	mov		lpData, rcx
	mov		dwSize, edx
ENDIF

	mov		eax,dwSize
	inc		eax
	invoke GlobalAlloc,GHND or GMEM_DDESHARE,eax
	test	pax,pax
	je		@exit2
	mov		hMem,pax
	invoke GlobalLock,pax	;hGlob
	test	pax,pax
	je		@exit1
	mov		pMem,pax
	invoke RtlMoveMemory,pax,lpData,dwSize
	mov		pax,pMem
	mov		ecx,dwSize
	add		pax,pcx
	mov		byte ptr [pax],0
	invoke GlobalUnlock,hMem
	invoke OpenClipboard,NULL
	.if eax
		invoke EmptyClipboard
		invoke SetClipboardData,CF_TEXT,hMem
		invoke CloseClipboard
		xor		eax,eax		;0 - Ok
		jmp		@exit3
	.endif
  @exit1:
	invoke  GlobalFree,hMem
	xor     eax,eax
  @exit2:
	dec     eax          ; -1 - error
  @exit3:
	ret

SetClipData endp

EditGetSelText proc uses pbx psi pdi,hMem:PARG,lpBuff:PARG
	LOCAL	cpMin:DWORD
	LOCAL	cpMax:DWORD
	LOCAL	savedEdx:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		lpBuff, rdx
ENDIF

	mov		pbx,hMem
	mov		pdi,lpBuff
	mov		eax,[pbx].EDIT.cpMin
	mov		edx,[pbx].EDIT.cpMax
	shr		eax,1
	shr		edx,1
	.if eax!=edx
		.if eax>edx
			xchg	eax,edx
		.endif
		mov		cpMin,eax
		mov		cpMax,edx
		invoke GlobalLock,[pbx].EDIT.hmem
		mov		psi,pax
		xor		ecx,ecx
		mov		edx,cpMin
		.while edx<cpMax
			mov		savedEdx,edx
			mov		al,[psi+pdx]
			shl		eax,24
			call	Nybble
			mov		[pdi],dl
			inc		pdi
			call	Nybble
			mov		[pdi],dl
			inc		pdi
			inc		ecx
			.if ecx==16
				mov		byte ptr [pdi],0Dh
				inc		pdi
				mov		byte ptr [pdi],0Ah
				inc		pdi
				xor		ecx,ecx
			.endif
			mov		edx,savedEdx
			inc		edx
		.endw
		.if ecx
			mov		byte ptr [pdi],0Dh
			inc		pdi
			mov		byte ptr [pdi],0Ah
			inc		pdi
		.endif
		mov		byte ptr [pdi],0
		invoke GlobalUnlock,[pbx].EDIT.hmem
	.endif
	sub		pdi,lpBuff
	mov		eax,edi
	ret

EditGetSelText endp

EditCopy proc uses pbx psi pdi,hMem:PARG
	LOCAL	hCMem:PARG
	LOCAL	lpCMem:PARG
	LOCAL	cpMin:DWORD
	LOCAL	cpMax:DWORD
	LOCAL	savedEdx:DWORD
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	mov		eax,[pbx].EDIT.cpMin
	mov		edx,[pbx].EDIT.cpMax
	shr		eax,1
	shr		edx,1
	.if eax!=edx
		.if eax>edx
			xchg	eax,edx
		.endif
		mov		cpMin,eax
		mov		cpMax,edx
		sub		edx,eax
		mov		eax,edx
		shr		edx,4
		add		eax,edx
		shl		eax,1
		add		eax,3
		invoke GlobalAlloc,GMEM_ZEROINIT,eax
		mov     hCMem,pax
		invoke GlobalLock,hCMem
		mov		lpCMem,pax
		mov		pdi,lpCMem
		invoke GlobalLock,[pbx].EDIT.hmem
		mov		psi,pax
		xor		ecx,ecx
		mov		edx,cpMin
		.while edx<cpMax
			mov		savedEdx,edx
			mov		al,[psi+pdx]
			shl		eax,24
			call	Nybble
			mov		[pdi],dl
			inc		pdi
			call	Nybble
			mov		[pdi],dl
			inc		pdi
			inc		ecx
			.if ecx==16
				mov		byte ptr [pdi],0Dh
				inc		pdi
				mov		byte ptr [pdi],0Ah
				inc		pdi
				xor		ecx,ecx
			.endif
			mov		edx,savedEdx
			inc		edx
		.endw
		.if ecx
			mov		byte ptr [pdi],0Dh
			inc		pdi
			mov		byte ptr [pdi],0Ah
			inc		pdi
		.endif
		invoke GlobalUnlock,[pbx].EDIT.hmem
		sub		pdi,lpCMem
		invoke SetClipData,lpCMem,edi
		invoke GlobalUnlock,hCMem
		invoke GlobalFree,hCMem
	.endif
	ret

EditCopy endp

EditPaste proc uses pbx,hMem:PARG
	LOCAL	saveClip:PARG
	LOCAL	saveLock:PARG
	LOCAL	savedEdx:DWORD
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	invoke OpenClipboard,[pbx].EDIT.hwnd
	.if eax
		invoke GetClipboardData,CF_TEXT
		.if pax
			mov		saveClip,pax
			invoke GlobalLock,pax
			mov		saveLock,pax
			invoke SendMessage,[pbx].EDIT.hwnd,WM_CLEAR,0,0
			mov		pax,saveLock
			mov		edx,[pbx].EDIT.cpMin
			.if edx>[pbx].EDIT.cpMax
				mov		edx,[pbx].EDIT.cpMax
			.endif
			shr		edx,1
			shl		edx,1
			mov		savedEdx,edx
			shr		edx,1
			invoke InsertHexString,pbx,edx,pax
			shl		eax,1
			mov		edx,savedEdx
			add		eax,edx
			mov		[pbx].EDIT.cpMin,eax
			mov		[pbx].EDIT.cpMax,eax
			mov		pax,saveClip
			invoke GlobalUnlock,pax
			invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
			invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
			mov		[pbx].EDIT.fChanged,TRUE
			inc		[pbx].EDIT.nchange
			invoke InvalidateRect,[pbx].EDIT.hsta,NULL,FALSE
			invoke ScrollCaret,[pbx].EDIT.focus
			invoke SelChange,pbx,SEL_TEXT
		.endif
		invoke CloseClipboard
	.endif
	ret

EditPaste endp
