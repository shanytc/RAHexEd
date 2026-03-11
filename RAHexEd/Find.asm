
.code

FindTextUp proc uses pbx psi pdi,hMem:PARG,lpText:PARG,len:DWORD,cpMin:DWORD,cpMax:DWORD
	LOCAL	lpMem:PARG
	LOCAL	cpMinP:PARG
	LOCAL	cpMaxP:PARG
	LOCAL	svResult:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		lpText, rdx
	mov		len, r8d
	mov		cpMin, r9d
ENDIF

	mov		pbx,hMem
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		lpMem,pax
	mov		psi,pax
	mov		eax,cpMin
	mov		ecx,cpMax
	.if eax>ecx
		xchg	eax,ecx
	.endif
	shr		eax,1
	shr		ecx,1
	mov		cpMin,eax
	add		ecx,len
	mov		cpMax,ecx
	mov		eax,[pbx].EDIT.nbytes
	.if eax<cpMax
		mov		cpMax,eax
	.endif
	mov		eax,cpMin
	add		pax,psi
	mov		cpMinP,pax
	mov		eax,cpMax
	add		pax,psi
	mov		cpMaxP,pax
	mov		psi,cpMaxP
	.while psi>=cpMinP
		call	Compare
		.break .if !eax
		dec		psi
	.endw
	.if eax
		xor		eax,eax
		dec		eax
	.else
		mov		pax,psi
		sub		pax,lpMem
		shl		eax,1
	.endif
	mov		svResult,pax
	invoke GlobalUnlock,[pbx].EDIT.hmem
	mov		pax,svResult
	ret

Compare:
	mov		pdi,lpText
	mov		ecx,len
	lea		pax,[psi+pcx]
	cmp		pax,cpMaxP
	jg		Ex
	xor		eax,eax
  @@:
	dec		ecx
	js		Ex
	mov		al,[psi+pcx]
	sub		al,[pdi+pcx]
	je		@b
  Ex:
	retn

FindTextUp endp

FindTextDown proc uses pbx psi pdi,hMem:PARG,lpText:PARG,len:DWORD,cpMin:DWORD,cpMax:DWORD
	LOCAL	lpMem:PARG
	LOCAL	cpMinP:PARG
	LOCAL	cpMaxP:PARG
	LOCAL	svResult:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		lpText, rdx
	mov		len, r8d
	mov		cpMin, r9d
ENDIF

	mov		pbx,hMem
	invoke GlobalLock,[pbx].EDIT.hmem
	mov		lpMem,pax
	mov		psi,pax
	mov		eax,cpMin
	mov		ecx,cpMax
	.if eax>ecx
		xchg	eax,ecx
	.endif
	shr		eax,1
	shr		ecx,1
	mov		cpMin,eax
	mov		cpMax,ecx
	mov		eax,[pbx].EDIT.nbytes
	.if eax<cpMax
		mov		cpMax,eax
	.endif
	mov		eax,cpMin
	add		pax,psi
	mov		cpMinP,pax
	mov		eax,cpMax
	add		pax,psi
	mov		cpMaxP,pax
	mov		psi,cpMinP
	.while psi<cpMaxP
		call	Compare
		.break .if !eax
		inc		psi
	.endw
	.if eax
		xor		eax,eax
		dec		eax
	.else
		mov		pax,psi
		sub		pax,lpMem
		shl		eax,1
	.endif
	mov		svResult,pax
	invoke GlobalUnlock,[pbx].EDIT.hmem
	mov		pax,svResult
	ret

Compare:
	mov		pdi,lpText
	mov		ecx,len
	lea		pax,[psi+pcx]
	cmp		pax,cpMaxP
	jg		Ex
	xor		eax,eax
  @@:
	dec		ecx
	js		Ex
	mov		al,[psi+pcx]
	sub		al,[pdi+pcx]
	je		@b
  Ex:
	retn

FindTextDown endp

FindTextEx proc uses pbx psi pdi,hMem:PARG,fFlag:DWORD,lpFindTextEx:PARG
	LOCAL	lpText:PARG
	LOCAL	len:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		fFlag, edx
	mov		lpFindTextEx, r8
ENDIF

	mov		pbx,hMem
	mov		psi,lpFindTextEx
	mov		pax,[psi].FINDTEXTEX.lpstrText
	mov		lpText,pax
	invoke lstrlen,pax
	.if eax
		mov		len,eax
		mov		eax,fFlag
		and		eax,FR_HEX
		.if eax
			invoke ConvertHexString,lpText
			mov		len,eax
			lea		pax,charbuff
			mov		lpText,pax
		.endif
		mov		eax,[psi].FINDTEXTEX.chrg.cpMin
		.if eax<[psi].FINDTEXTEX.chrg.cpMax
			;Down
			invoke FindTextDown,pbx,lpText,len,[psi].FINDTEXTEX.chrg.cpMin,[psi].FINDTEXTEX.chrg.cpMax
		.elseif eax>[psi].FINDTEXTEX.chrg.cpMax
			;Up
			invoke FindTextUp,pbx,lpText,len,[psi].FINDTEXTEX.chrg.cpMax,[psi].FINDTEXTEX.chrg.cpMin
		.else
			mov		eax,-1
		.endif
		.if eax!=-1
			mov		[psi].FINDTEXTEX.chrgText.cpMin,eax
			mov		edx,len
			shl		edx,1
			add		edx,eax
			mov		[psi].FINDTEXTEX.chrgText.cpMax,edx
		.endif
	.else
		xor		eax,eax
		dec		eax
	.endif
	ret

FindTextEx endp
