; compat.inc - Architecture abstraction layer for RAHexEd
; Include AFTER windows includes, BEFORE Data.inc
;
; Provides:
;   PDATA       - dd (x86) or dq (x64) for pointer-sized data fields
;   PTRSIZE     - 4 or 8
;   pax..pdi    - pointer-width register aliases
;   GetWindowLongAuto / SetWindowLongAuto - correct API for each arch

IFDEF RAX64
  ; --- 64-bit definitions ---
  PDATA         textequ <dq>
  PARG          textequ <QWORD>
  PTRSIZE       equ 8

  pax           textequ <rax>
  pbx           textequ <rbx>
  pcx           textequ <rcx>
  pdx           textequ <rdx>
  psi           textequ <rsi>
  pdi           textequ <rdi>

  GetWindowLongAuto  textequ <GetWindowLongPtrA>
  SetWindowLongAuto  textequ <SetWindowLongPtrA>

  HWND_         typedef QWORD
  HANDLE_       typedef QWORD
  WPARAM_       typedef QWORD
  LPARAM_       typedef QWORD
  LRESULT_      typedef QWORD

ELSE
  ; --- 32-bit definitions ---
  PDATA         textequ <dd>
  PARG          textequ <DWORD>
  PTRSIZE       equ 4

  pax           textequ <eax>
  pbx           textequ <ebx>
  pcx           textequ <ecx>
  pdx           textequ <edx>
  psi           textequ <esi>
  pdi           textequ <edi>

  GetWindowLongAuto  textequ <GetWindowLong>
  SetWindowLongAuto  textequ <SetWindowLong>

  HWND_         typedef DWORD
  HANDLE_       typedef DWORD
  WPARAM_       typedef DWORD
  LPARAM_       typedef DWORD
  LRESULT_      typedef DWORD

ENDIF
