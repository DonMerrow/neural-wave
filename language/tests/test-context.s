.intel_syntax noprefix

.section .rodata
input_bytes:
    .byte 0,255,65,66,67,128,127,1,2,4,8,16,32,64,90

success:
    .asciz "PASS: 15 ordered bytes, 120 signals, 5 zero nodes."

failure:
    .asciz "FAIL: Context encoding mismatch."

.section .bss
.align 8
context: .skip 1000

.section .text
.global main

main:
    push rbp
    mov rbp, rsp

    lea rdi, [rip + input_bytes]
    lea rsi, [rip + context]
    call wave_encode_context

    lea r8, [rip + input_bytes]
    lea r9, [rip + context]

    xor ecx, ecx

verify_loop:
    mov eax, ecx
    shr eax, 3
    movzx edx, byte ptr [r8 + rax]

    mov eax, ecx
    and eax, 7
    bt edx, eax

    movabs rax, 0xbfc0000000000000
    movabs rdx, 0x3fc0000000000000
    cmovc rax, rdx

    cmp [r9 + rcx*8], rax
    jne failed

    inc ecx
    cmp ecx, 120
    jb verify_loop

zero_loop:
    cmp qword ptr [r9 + rcx*8], 0
    jne failed

    inc ecx
    cmp ecx, 125
    jb zero_loop

    lea rdi, [rip + success]
    call puts@PLT
    xor eax, eax
    leave
    ret

failed:
    lea rdi, [rip + failure]
    call puts@PLT
    mov eax, 1
    leave
    ret

.section .note.GNU-stack,"",@progbits
