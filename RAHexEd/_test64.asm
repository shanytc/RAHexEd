option casemap:none

MessageBeep PROTO :DWORD

.code

TestProc proc uses rbx, hWin:QWORD
    .if hWin
        invoke MessageBeep, 0
    .endif
    ret
TestProc endp

end
