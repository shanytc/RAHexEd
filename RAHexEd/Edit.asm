
.code

GetChar proc uses pbx pdi,hMem:PARG,ncp:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
ENDIF

	mov		pbx,hMem
	xor		eax,eax
	mov		edi,ncp
	.if edi<[pbx].EDIT.nbytes
		invoke GlobalLock,[pbx].EDIT.hmem
		movzx	edi,byte ptr [pdi+pax]
		invoke GlobalUnlock,[pbx].EDIT.hmem
		mov		eax,edi
	.endif
	ret

GetChar endp

PutChar proc uses pbx psi pdi,hMem:PARG,ncp:DWORD,lpChar:PARG,nChars:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		lpChar, r8
	mov		nChars, r9d
ENDIF

	mov		pbx,hMem
	mov		edi,ncp
	mov		eax,[pbx].EDIT.nbytes
	add		eax,nChars
	.if eax>=[pbx].EDIT.nsize
		and		eax,-1 xor (MAXCHARMEM-1)
		add		eax,MAXCHARMEM
		mov		[pbx].EDIT.nsize,eax
		invoke GlobalReAlloc,[pbx].EDIT.hmem,eax,GMEM_MOVEABLE or GMEM_ZEROINIT
		.if !pax
			invoke MessageBox,NULL,addr szMemFailChar,addr szToolTip,MB_OK
			mov		pax,[pbx].EDIT.hmem
		.endif
		mov		[pbx].EDIT.hmem,pax
	.endif
	invoke GlobalLock,[pbx].EDIT.hmem
	add		pdi,pax
	mov		psi,lpChar
	mov		ecx,nChars
	rep movsb
	invoke GlobalUnlock,[pbx].EDIT.hmem
	ret

PutChar endp

InsertChars proc uses pbx psi pdi,hMem:PARG,ncp:DWORD,nChars:DWORD
	LOCAL	lpMem:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		nChars, r8d
ENDIF

	mov		pbx,hMem
	mov		edi,ncp
	.if edi>[pbx].EDIT.nbytes
		mov		edi,[pbx].EDIT.nbytes
		mov		ncp,edi
	.endif
	mov		eax,[pbx].EDIT.nbytes
	add		eax,nChars
	.if eax>=[pbx].EDIT.nsize
		and		eax,-1 xor (MAXCHARMEM-1)
		add		eax,MAXCHARMEM
		mov		[pbx].EDIT.nsize,eax
		invoke GlobalReAlloc,[pbx].EDIT.hmem,eax,GMEM_MOVEABLE or GMEM_ZEROINIT
		.if !pax
			invoke MessageBox,NULL,addr szMemFailChar,addr szToolTip,MB_OK
			mov		pax,[pbx].EDIT.hmem
		.endif
		mov		[pbx].EDIT.hmem,pax
	.endif
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		lpMem,pax
	mov		psi,pax
	mov		eax,[pbx].EDIT.nbytes
	add		psi,pax
	mov		pdi,psi
	mov		eax,nChars
	add		pdi,pax
	mov		ecx,[pbx].EDIT.nbytes
	inc		ecx
	sub		ecx,ncp
	std
	rep movsb
	cld
	mov		edi,ncp
	add		pdi,lpMem
	mov		ecx,nChars
	xor		eax,eax
	rep stosb
	invoke GlobalUnlock,[pbx].EDIT.hmem
	mov		eax,nChars
	add		[pbx].EDIT.nbytes,eax
	ret

InsertChars endp

DeleteChars proc uses pbx psi pdi,hMem:PARG,ncp:DWORD,nChars:DWORD
	LOCAL	lpMem:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		nChars, r8d
ENDIF

	mov		pbx,hMem
	mov		eax,ncp
	.if eax>[pbx].EDIT.nbytes
		mov		eax,[pbx].EDIT.nbytes
		mov		ncp,eax
	.endif
	add		eax,nChars
	.if eax>[pbx].EDIT.nbytes
		mov		eax,[pbx].EDIT.nbytes
		sub		eax,ncp
		mov		nChars,eax
	.endif
	mov		edi,ncp
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		lpMem,pax
	add		pdi,pax
	mov		psi,pdi
	mov		eax,nChars
	add		psi,pax
	mov		ecx,[pbx].EDIT.nbytes
	add		pcx,lpMem
	sub		pcx,psi
	rep movsb
	invoke GlobalUnlock,[pbx].EDIT.hmem
	mov		eax,nChars
	sub		[pbx].EDIT.nbytes,eax
	ret

DeleteChars endp

DeleteSelection proc uses pbx,hMem:PARG,cpMin:DWORD,cpMax:DWORD
	LOCAL	nCount:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		cpMin, edx
	mov		cpMax, r8d
ENDIF

	mov		pbx,hMem
	mov		eax,cpMin
	mov		ecx,cpMax
	.if eax>ecx
		xchg	eax,ecx
	.endif
	mov		cpMin,eax
	mov		cpMax,ecx
	shr		eax,1
	shr		ecx,1
	sub		ecx,eax
	shl		eax,1
	mov		nCount,ecx
	invoke SaveUndo,pbx,UNDO_DELETEBLOCK,eax,0,nCount
	mov		eax,cpMin
	mov		ecx,cpMax
	shr		eax,1
	shr		ecx,1
	sub		ecx,eax
	.if ecx
		mov		nCount,ecx
		invoke DeleteChars,pbx,eax,nCount
		mov		eax,cpMin
		mov		[pbx].EDIT.cpMin,eax
		mov		[pbx].EDIT.cpMax,eax
		invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
		invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
		mov		[pbx].EDIT.fChanged,TRUE
		inc		[pbx].EDIT.nchange
		invoke ScrollCaret,[pbx].EDIT.focus
		invoke InvalidateRect,[pbx].EDIT.hsta,NULL,TRUE
		invoke SetCaret,[pbx].EDIT.focus
		invoke SelChange,pbx,SEL_TEXT
	.endif
	ret

DeleteSelection endp

InsertBlock proc uses pbx,hMem:PARG,ncp:DWORD,lpStr:PARG,nBytes:DWORD
	LOCAL	nCp2:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		lpStr, r8
	mov		nBytes, r9d
ENDIF

	mov		pbx,hMem
	.if nBytes
		invoke InsertChars,pbx,ncp,nBytes
		invoke PutChar,pbx,ncp,lpStr,nBytes
		mov		edx,ncp
		shl		edx,1
		mov		nCp2,edx
		invoke SaveUndo,pbx,UNDO_INSERTBLOCK,nCp2,0,nBytes
	.endif
	ret

InsertBlock endp

InsertHexString proc uses pbx psi,hMem:PARG,ncp:DWORD,lpStr:PARG
	LOCAL	savedNcp:DWORD
	LOCAL	nByteCount:DWORD
	LOCAL	nCp2:DWORD
	LOCAL	nTotal:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		lpStr, r8
ENDIF

	mov		pbx,hMem
	mov		psi,lpStr
	mov		eax,ncp
	mov		savedNcp,eax
  Nxt:
	invoke ConvertHexString,psi
	.if edx
		add		psi,pdx
		mov		nByteCount,eax
		invoke InsertChars,pbx,ncp,nByteCount
		mov		eax,nByteCount
		invoke PutChar,pbx,ncp,offset charbuff,eax
		mov		eax,nByteCount
		add		ncp,eax
		jmp		Nxt
	.endif
	mov		eax,savedNcp
	mov		edx,eax
	sub		eax,ncp
	neg		eax
	shl		edx,1
	mov		nCp2,edx
	mov		nTotal,eax
	invoke SaveUndo,pbx,UNDO_INSERTBLOCK,nCp2,0,nTotal
	mov		eax,savedNcp
	sub		eax,ncp
	neg		eax
	ret

InsertHexString endp

InsertAsciiString proc uses pbx,hMem:PARG,ncp:DWORD,lpStr:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		ncp, edx
	mov		lpStr, r8
ENDIF

	mov		pbx,hMem
	invoke lstrlen,lpStr
	invoke InsertBlock,pbx,ncp,lpStr,eax
	ret

InsertAsciiString endp

StreamIn proc uses pbx psi pdi,hMem:PARG,lParam:PARG
	LOCAL	dwRead:DWORD
	LOCAL	hCMem:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		lParam, rdx
ENDIF

	mov		pbx,hMem
	invoke GlobalAlloc,GMEM_FIXED or GMEM_ZEROINIT,MAXSTREAM
	mov     hCMem,pax
	invoke GlobalLock,hCMem
	xor		edi,edi
  @@:
	mov		psi,lParam
	mov		[psi].EDITSTREAM.dwError,0
IFDEF RAX64
	lea		r9,dwRead
	mov		r8d,MAXSTREAM
	mov		rdx,hCMem
	mov		rcx,[psi].EDITSTREAM.dwCookie
	mov		rax,[psi].EDITSTREAM.pfnCallback
	call	rax
ELSE
	mov		psi,lParam
	lea		pax,dwRead
	push	pax
	mov		eax,MAXSTREAM
	push	pax
	push	hCMem
	mov		pax,[psi].EDITSTREAM.dwCookie
	push	pax
	mov		pax,[psi].EDITSTREAM.pfnCallback
	call	pax
ENDIF
	or		eax,eax
	jne		@f
	.if dwRead
		mov		psi,hCMem
		invoke PutChar,pbx,edi,psi,dwRead
		add		edi,dwRead
		mov		[pbx].EDIT.nbytes,edi
		jmp		@b
	.endif
  @@:
	invoke GlobalUnlock,hCMem
	invoke GlobalFree,hCMem
	ret

StreamIn endp

StreamOut proc uses pbx psi pdi,hMem:PARG,lParam:PARG
	LOCAL	dwWrite:DWORD
	LOCAL	hCMem:PARG
	LOCAL	svCnt:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		lParam, rdx
ENDIF

	mov		pbx,hMem
	invoke GlobalAlloc,GMEM_FIXED or GMEM_ZEROINIT,MAXSTREAM
	mov     hCMem,pax
	invoke GlobalLock,hCMem
	xor		esi,esi
  @@:
	call	FillCMem
	or		ecx,ecx
	je		@f
	mov		pdx,lParam
	mov		[pdx].EDITSTREAM.dwError,0
IFDEF RAX64
	mov		r8d,ecx
	mov		rax,[pdx].EDITSTREAM.pfnCallback
	mov		rcx,[pdx].EDITSTREAM.dwCookie
	mov		rdx,hCMem
	lea		r9,dwWrite
	call	rax
ELSE
	lea		pax,dwWrite
	push	pax
	push	pcx
	push	hCMem
	mov		pax,[pdx].EDITSTREAM.dwCookie
	push	pax
	mov		pax,[pdx].EDITSTREAM.pfnCallback
	call	pax
ENDIF
	or		eax,eax
	je		@b
  @@:
	invoke GlobalUnlock,hCMem
	invoke GlobalFree,hCMem
	ret

FillCMem:
	mov		pdi,hCMem
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		pdx,pax
	xor		ecx,ecx
	.while esi<[pbx].EDIT.nbytes && ecx<MAXSTREAM
		mov		al,[pdx+psi]
		mov		[pdi],al
		inc		ecx
		inc		esi
		inc		pdi
	.endw
	mov		svCnt,ecx
	invoke GlobalUnlock,[pbx].EDIT.hmem
	mov		ecx,svCnt
	retn

StreamOut endp
