; x64call.inc - invoke macro for ml64
;
; Emulates MASM32's invoke for 64-bit:
;   invoke FuncName, arg1, arg2, ...
;   invoke FuncName, addr localVar, ...
;
; - First 4 args -> RCX, RDX, R8, R9
; - Additional args pushed right-to-left on the stack
; - Shadow space (32 bytes min) always allocated
; - 16-byte stack alignment maintained
; - Handles ADDR keyword (generates LEA)

; Helper: move one argument into a register or stack slot
; _movarg dest, argtext
; If argtext starts with "addr " or "ADDR ", use LEA; otherwise MOV.
_movarg MACRO dest, argval
    LOCAL argstr, stripped
    argstr CATSTR <argval>
    ;; Check for addr prefix (case-insensitive via two checks)
    IF @SizeStr(argstr) GT 5
        stripped SUBSTR argstr, 1, 5
        IFIDNI stripped, <addr >
            stripped SUBSTR argstr, 6
            lea dest, stripped
            EXITM
        ENDIF
        IFIDNI stripped, <ADDR >
            stripped SUBSTR argstr, 6
            lea dest, stripped
            EXITM
        ENDIF
    ENDIF
    ;; Not addr - regular mov (skip if source == dest)
    IFIDNI <dest>, <argval>
        ;; no-op: mov rcx, rcx etc.
    ELSE
        mov dest, argval
    ENDIF
ENDM

; Main invoke macro
invoke MACRO funcname:REQ, args:VARARG
    LOCAL argcount, stackargs, shadowsize, totalalloc, i, argN

    ;; Count arguments
    argcount = 0
    FOR a, <args>
        argcount = argcount + 1
    ENDM

    ;; Compute stack allocation:
    ;;   shadow space = 32 bytes (4 x 8) always
    ;;   extra args beyond 4: (argcount - 4) * 8  (each qword-aligned)
    ;;   round total up to 16-byte boundary (add 8 if odd number of qwords)
    IF argcount GT 4
        stackargs = argcount - 4
    ELSE
        stackargs = 0
    ENDIF
    shadowsize = 32
    totalalloc = shadowsize + stackargs * 8
    ;; Ensure 16-byte alignment: totalalloc must be multiple of 16
    ;; After CALL pushes 8-byte return address, RSP must be 16-aligned.
    ;; So before CALL, RSP should be 16-aligned + 8.
    ;; We just ensure totalalloc is a multiple of 8 but also keep
    ;; the (totalalloc + 8) mod 16 == 0, i.e. totalalloc mod 16 == 8.
    IF (totalalloc MOD 16) EQ 0
        totalalloc = totalalloc + 8
    ENDIF

    ;; Allocate stack space
    sub rsp, totalalloc

    ;; Place arguments beyond the 4th onto the stack (right-to-left order
    ;; doesn't matter since we index directly, but we iterate forward).
    IF argcount GT 4
        i = 0
        FOR a, <args>
            i = i + 1
            IF i EQ 5
                _movarg rax, <a>
                mov [rsp + 32], rax
            ENDIF
            IF i EQ 6
                _movarg rax, <a>
                mov [rsp + 40], rax
            ENDIF
            IF i EQ 7
                _movarg rax, <a>
                mov [rsp + 48], rax
            ENDIF
            IF i EQ 8
                _movarg rax, <a>
                mov [rsp + 56], rax
            ENDIF
            IF i EQ 9
                _movarg rax, <a>
                mov [rsp + 64], rax
            ENDIF
            IF i EQ 10
                _movarg rax, <a>
                mov [rsp + 72], rax
            ENDIF
            IF i EQ 11
                _movarg rax, <a>
                mov [rsp + 80], rax
            ENDIF
            IF i EQ 12
                _movarg rax, <a>
                mov [rsp + 88], rax
            ENDIF
            IF i EQ 13
                _movarg rax, <a>
                mov [rsp + 96], rax
            ENDIF
            IF i EQ 14
                _movarg rax, <a>
                mov [rsp + 104], rax
            ENDIF
            IF i EQ 15
                _movarg rax, <a>
                mov [rsp + 112], rax
            ENDIF
            IF i EQ 16
                _movarg rax, <a>
                mov [rsp + 120], rax
            ENDIF
        ENDM
    ENDIF

    ;; Place first 4 arguments into registers.
    ;; We must be careful about ordering: load R9 first, then R8, RDX, RCX
    ;; so that if an arg references RCX/RDX it hasn't been clobbered yet.
    IF argcount GE 4
        i = 0
        FOR a, <args>
            i = i + 1
            IF i EQ 4
                _movarg r9, <a>
            ENDIF
        ENDM
    ENDIF
    IF argcount GE 3
        i = 0
        FOR a, <args>
            i = i + 1
            IF i EQ 3
                _movarg r8, <a>
            ENDIF
        ENDM
    ENDIF
    IF argcount GE 2
        i = 0
        FOR a, <args>
            i = i + 1
            IF i EQ 2
                _movarg rdx, <a>
            ENDIF
        ENDM
    ENDIF
    IF argcount GE 1
        i = 0
        FOR a, <args>
            i = i + 1
            IF i EQ 1
                _movarg rcx, <a>
            ENDIF
        ENDM
    ENDIF

    call funcname

    ;; Deallocate stack space
    add rsp, totalalloc
ENDM
