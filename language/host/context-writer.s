.intel_syntax noprefix

.section .bss
.align 8
encoded: .skip 1000

.section .text
.global main

main:
    push rbp
    mov rbp, rsp

    cmp edi, 2
    jne failed

    mov rdi, [rsi+8]
    push rdi
    sub rsp, 8
    call strlen@PLT
    add rsp, 8
    pop rdi

    cmp rax, 15
    jne failed

    lea rsi, [rip + encoded]
    call wave_encode_context

    lea rdi, [rip + encoded]
    mov esi, 1
    mov edx, 1000
    mov rcx, [rip + stdout@GOTPCREL]
    mov rcx, [rcx]
    call fwrite@PLT

    cmp rax, 1000
    jne failed

    xor eax, eax
    leave
    ret

failed:
    mov eax, 1
    leave
    ret

.section .note.GNU-stack,"",@progbits
