ENDIF

STYLE				equ WS_CHILD or WS_VISIBLE
EXSTYLE				equ WS_EX_CLIENTEDGE

;Used by RadASM 1.2.0.5
CCDEF struct
	ID				dd ?		;Controls uniqe ID
	lptooltip		PDATA ?		;Pointer to tooltip text
	hbmp			PDATA ?		;Handle of bitmap
	lpcaption		PDATA ?		;Pointer to default caption text
	lpname			PDATA ?		;Pointer to default id-name text
	lpclass			PDATA ?		;Pointer to class text
	style			dd ?		;Default style
	exstyle			dd ?		;Default ex-style
	flist1			dd ?		;Property listbox 1
	flist2			dd ?		;Property listbox 2
	disable			dd ?		;Disable controls child windows. 0=No, 1=Use method 1, 2=Use method 2
CCDEF ends

;Used by RadASM 2.1.0.4
CCDEFEX struct
	ID				dd ?		;Controls uniqe ID
	lptooltip		PDATA ?		;Pointer to tooltip text
	hbmp			PDATA ?		;Handle of bitmap
	lpcaption		PDATA ?		;Pointer to default caption text
	lpname			PDATA ?		;Pointer to default id-name text
	lpclass			PDATA ?		;Pointer to class text
	style			dd ?		;Default style
	exstyle			dd ?		;Default ex-style
	flist1			dd ?		;Property listbox 1
	flist2			dd ?		;Property listbox 2
	flist3			dd ?		;Property listbox 3
	flist4			dd ?		;Property listbox 4
	lpproperty		PDATA ?		;Pointer to properties text to add
	lpmethod		PDATA ?		;Pointer to property methods
CCDEFEX ends

PROP_STYLETRUEFALSE		equ 1
PROP_EXSTYLETRUEFALSE	equ 2
PROP_STYLEMULTI			equ 3

.data

szCap				db 0
szName				db 'IDC_RAH',0

szProperty			db 'Address,Ascii,SplitBar,LineNbr,ScrollBar,UpperCase',0
PropertyAddress		dd -1 xor HEX_STYLE_NOADDRESS,HEX_STYLE_NOADDRESS
					dd -1 xor HEX_STYLE_NOADDRESS,0
PropertyAscii		dd -1 xor HEX_STYLE_NOASCII,HEX_STYLE_NOASCII
					dd -1 xor HEX_STYLE_NOASCII,0
PropertySplitBar	dd -1 xor HEX_STYLE_NOSPLITT,HEX_STYLE_NOSPLITT
					dd -1 xor HEX_STYLE_NOSPLITT,0
PropertyLineNbr		dd -1 xor HEX_STYLE_NOLINENUMBER,HEX_STYLE_NOLINENUMBER
					dd -1 xor HEX_STYLE_NOLINENUMBER,0
PropertyScrollBar	db 'None,Horizontal,Vertical,Both',0
					dd -1 xor (HEX_STYLE_NOHSCROLL or HEX_STYLE_NOVSCROLL),HEX_STYLE_NOHSCROLL or HEX_STYLE_NOVSCROLL
					dd -1,0
					dd -1 xor (HEX_STYLE_NOHSCROLL or HEX_STYLE_NOVSCROLL),HEX_STYLE_NOVSCROLL
					dd -1,0
					dd -1 xor (HEX_STYLE_NOHSCROLL or HEX_STYLE_NOVSCROLL),HEX_STYLE_NOHSCROLL
					dd -1,0
					dd -1 xor (HEX_STYLE_NOHSCROLL or HEX_STYLE_NOVSCROLL),0
					dd -1,0
PropertyUpperCase	dd -1 xor HEX_STYLE_NOUPPERCASE,HEX_STYLE_NOUPPERCASE
					dd -1 xor HEX_STYLE_NOUPPERCASE,0
Methods				dd PROP_STYLETRUEFALSE
					PDATA offset PropertyAddress
					dd PROP_STYLETRUEFALSE
					PDATA offset PropertyAscii
					dd PROP_STYLETRUEFALSE
					PDATA offset PropertySplitBar
					dd PROP_STYLETRUEFALSE
					PDATA offset PropertyLineNbr
					dd PROP_STYLEMULTI
					PDATA offset PropertyScrollBar
					dd PROP_STYLETRUEFALSE
					PDATA offset PropertyUpperCase

;Create an inited struct
ccdef				CCDEF <261,offset szToolTip,0,offset szCap,offset szName,offset szRAHexEdClassName,STYLE,EXSTYLE,11111101000111000000000001000000b,00010000000000011000000000000000b,1>
ccdefex				CCDEFEX <261,offset szToolTip,0,offset szCap,offset szName,offset szRAHexEdClassName,STYLE,EXSTYLE,11111101000111000000000001000000b,00010000000000011000000000000000b,0h,0h,offset szProperty,offset Methods>

.code

IFDEF RAX64
DllEntry proc public hInst:QWORD,reason:DWORD,reserved1:QWORD
ELSE
DllEntry proc public hInst:HINSTANCE,reason:DWORD,reserved1:DWORD
ENDIF
IFDEF RAX64
	mov		hInst, rcx
	mov		reason, edx
ENDIF

	.if reason==DLL_PROCESS_ATTACH
		mov		pax,hInst
		mov		hInstance,pax
		invoke RAHexEdInstall,pax
	.elseif reason==DLL_PROCESS_DETACH
		invoke RAHexEdUnInstall
	.endif
	mov     eax,TRUE
	ret

DllEntry Endp

GetDef proc public nInx:DWORD
IFDEF RAX64
	mov		nInx, ecx
ENDIF

	mov		eax,nInx
	.if !eax
		;Get the toolbox bitmap
		invoke LoadBitmap,hInstance,IDB_RAHEXEDBUTTON
		mov		ccdef.hbmp,pax
		;Return pointer to inited struct
		mov		pax,offset ccdef
	.else
		xor		eax,eax
	.endif
	ret

GetDef endp

GetDefEx proc public nInx:DWORD
IFDEF RAX64
	mov		nInx, ecx
ENDIF

	mov		eax,nInx
	.if !eax
		;Get the toolbox bitmap
		invoke LoadBitmap,hInstance,IDB_RAHEXEDBUTTON
		mov		ccdefex.hbmp,pax
		;Return pointer to inited struct
		mov		pax,offset ccdefex
	.else
		xor		eax,eax
	.endif
	ret

GetDefEx endp

IFNDEF RAX64
End DllEntry
ENDIF
End
