
.code

ExpandUndoMem proc uses pbx pdi,hMem:PARG,cb:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		cb, edx
ENDIF

	invoke GetProcessHeap
	mov		pdi,pax
	mov		pbx,hMem
	mov		eax,[pbx].EDIT.rpundo
	add		eax,cb
	add		eax,sizeof HEUNDO*2
	.if eax>[pbx].EDIT.cbundo
		and		eax,-1 xor (MAXUNDOMEM-1)
		add		eax,MAXUNDOMEM
		mov		[pbx].EDIT.cbundo,eax
		invoke HeapReAlloc,pdi,HEAP_GENERATE_EXCEPTIONS or HEAP_NO_SERIALIZE or HEAP_ZERO_MEMORY,[pbx].EDIT.hundo,[pbx].EDIT.cbundo
		.if !pax
			invoke MessageBox,[pbx].EDIT.hwnd,offset szMemFailUndo,offset szToolTip,MB_OK
			xor		eax,eax
		.else
			mov		[pbx].EDIT.hundo,pax
		.endif
	.endif
	ret

ExpandUndoMem endp

DoUndo proc uses pbx psi pdi,hMem:PARG
	LOCAL	svChar:DWORD
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	mov		pdi,[pbx].EDIT.hundo
	mov		edx,[pbx].EDIT.rpundo
	.if edx
		mov		edx,[pdi+pdx].HEUNDO.rpPrev
		mov		[pbx].EDIT.rpundo,edx
		mov		al,[pdi+pdx].HEUNDO.fun
		.if al==UNDO_CHARINSERT
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke DeleteChars,pbx,esi,1
		.elseif al==UNDO_CHAROVERWRITE
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke GetChar,pbx,esi
			mov		svChar,eax
			invoke PutChar,pbx,esi,addr [pdi+sizeof HEUNDO],1
			mov		eax,svChar
			mov		[pdi+sizeof HEUNDO],al
		.elseif al==UNDO_INSERTBLOCK
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke DeleteChars,pbx,esi,[pdi].HEUNDO.cb
		.elseif al==UNDO_DELETEBLOCK
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			shr		esi,1
			invoke InsertChars,pbx,esi,[pdi].HEUNDO.cb
			invoke PutChar,pbx,esi,addr [pdi+sizeof HEUNDO],[pdi].HEUNDO.cb
			add		esi,[pdi].HEUNDO.cb
			shl		esi,1
			mov		[pbx].EDIT.cpMax,esi
		.endif
	.endif
	ret

DoUndo endp

DoRedo proc uses pbx psi pdi,hMem:PARG
	LOCAL	svChar:DWORD
IFDEF RAX64
	mov		hMem, rcx
ENDIF

	mov		pbx,hMem
	mov		pdi,[pbx].EDIT.hundo
	mov		edx,[pbx].EDIT.rpundo
	mov		eax,[pdi+pdx].HEUNDO.cb
	.if eax
		mov		al,[pdi+pdx].HEUNDO.fun
		.if al==UNDO_CHARINSERT
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke InsertChars,pbx,esi,1
			invoke PutChar,pbx,esi,addr [pdi+sizeof HEUNDO],1
			inc		[pbx].EDIT.cpMin
			inc		[pbx].EDIT.cpMax
			add		[pbx].EDIT.rpundo,sizeof HEUNDO+1
		.elseif al==UNDO_CHAROVERWRITE
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke GetChar,pbx,esi
			mov		svChar,eax
			invoke PutChar,pbx,esi,addr [pdi+sizeof HEUNDO],1
			mov		eax,svChar
			mov		[pdi+sizeof HEUNDO],al
			inc		[pbx].EDIT.cpMin
			inc		[pbx].EDIT.cpMax
			add		[pbx].EDIT.rpundo,sizeof HEUNDO+1
		.elseif al==UNDO_INSERTBLOCK
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke InsertChars,pbx,esi,[pdi].HEUNDO.cb
			invoke PutChar,pbx,esi,addr [pdi+sizeof HEUNDO],[pdi].HEUNDO.cb
			mov		eax,[pdi].HEUNDO.cb
			add		eax,sizeof HEUNDO
			add		[pbx].EDIT.rpundo,eax
		.elseif al==UNDO_DELETEBLOCK
			lea		pdi,[pdi+pdx]
			mov		esi,[pdi].HEUNDO.cp
			mov		[pbx].EDIT.cpMin,esi
			mov		[pbx].EDIT.cpMax,esi
			shr		esi,1
			invoke DeleteChars,pbx,esi,[pdi].HEUNDO.cb
			mov		eax,[pdi].HEUNDO.cb
			add		eax,sizeof HEUNDO
			add		[pbx].EDIT.rpundo,eax
		.endif
	.endif
	ret

DoRedo endp

SaveUndo proc uses pbx psi pdi,hMem:PARG,nFun:DWORD,cp:DWORD,cr:DWORD,cb:DWORD
	LOCAL	svCnt:DWORD
IFDEF RAX64
	mov		hMem, rcx
	mov		nFun, edx
	mov		cp, r8d
	mov		cr, r9d
ENDIF

	mov		pbx,hMem
	invoke ExpandUndoMem,pbx,cb
	or		eax,eax
	je		Ex
	mov		pdi,[pbx].EDIT.hundo
	mov		edx,[pbx].EDIT.rpundo
	mov		eax,nFun
	.if eax==UNDO_CHARINSERT || eax==UNDO_CHAROVERWRITE
		lea		pdi,[pdi+pdx]
		mov		[pdi].HEUNDO.fun,al
		mov		eax,cp
		mov		[pdi].HEUNDO.cp,eax
		mov		[pdi].HEUNDO.cb,1
		mov		eax,cr
		mov		[pdi+sizeof HEUNDO],al
		mov		[pdi+sizeof HEUNDO+1].HEUNDO.rpPrev,edx
		add		[pbx].EDIT.rpundo,sizeof HEUNDO+1
	.elseif eax==UNDO_INSERTBLOCK || eax==UNDO_DELETEBLOCK
		lea		pdi,[pdi+pdx]
		mov		[pdi].HEUNDO.fun,al
		mov		esi,cp
		mov		[pdi].HEUNDO.cp,esi
		mov		ecx,cb
		mov		[pdi].HEUNDO.cb,ecx
		mov		eax,sizeof HEUNDO
		add		eax,cb
		mov		[pdi+pax].HEUNDO.rpPrev,edx
		add		eax,edx
		mov		[pbx].EDIT.rpundo,eax

		shr		esi,1
		add		pdi,sizeof HEUNDO
		.while ecx
			mov		svCnt,ecx
			invoke GetChar,pbx,esi
			mov		ecx,svCnt
			dec		ecx
			mov		[pdi],al
			inc		esi
			inc		pdi
		.endw
	.endif
  Ex:
	ret

SaveUndo endp

Undo proc uses pbx,hMem:PARG,hWin:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		hWin, rdx
ENDIF

	mov		pbx,hMem
	invoke DoUndo,pbx
	invoke ScrollCaret,hWin
	invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
	invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
	invoke SetCaret,hWin
	invoke SelChange,pbx,SEL_TEXT
	ret

Undo endp

Redo proc uses pbx,hMem:PARG,hWin:PARG
IFDEF RAX64
	mov		hMem, rcx
	mov		hWin, rdx
ENDIF

	mov		pbx,hMem
	invoke DoRedo,pbx
	invoke ScrollCaret,hWin
	invoke InvalidateRect,[pbx].EDIT.edta.hwnd,NULL,FALSE
	invoke InvalidateRect,[pbx].EDIT.edtb.hwnd,NULL,FALSE
	invoke SetCaret,hWin
	invoke SelChange,pbx,SEL_TEXT
	ret

Redo endp
