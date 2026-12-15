.code

extern ExitProcess: PROC
extern GetStdHandle: PROC
extern WriteConsoleA: PROC

main PROC
    ; Reserve shadow space + alignment (32 bytes) + local variables
    sub rsp, 48h                    ; 72d bytes
    
    ; Get console handle: GetStdHandle(STD_OUTPUT_HANDLE)
    mov rcx, -11                    ; STD_OUTPUT_HANDLE = -11
    call GetStdHandle
    mov [rsp+30h], rax              ; Save handle on stack instead of R12
    
    ; Check if handle is valid (not NULL and not INVALID_HANDLE_VALUE)
    test rax, rax                   ; Check for NULL
    jz exit_program
    cmp rax, -1                     ; Check for INVALID_HANDLE_VALUE
    je exit_program
    
    ; WriteConsoleA(handle, buffer, length, &written, NULL)
    mov rcx, rax                    ; 1st param: Console handle
    lea rdx, [message]              ; 2nd param: Buffer address
    mov r8d, messageLen             ; 3rd param: Number of chars to write
    lea r9, [rsp+28h]               ; 4th param: Address for bytes written
    mov qword ptr [rsp+28h], 0      ; Initialize bytes written variable
    mov qword ptr [rsp+20h], 0      ; 5th param: lpReserved (NULL) - MUST be at [rsp+20h]
    call WriteConsoleA
    
exit_program:
    ; ExitProcess(0)
    xor ecx, ecx                    ; Exit code 0
    call ExitProcess
    
main ENDP

.data
message db "Hello World, 2026!", 13, 10
messageLen equ $ - message

END