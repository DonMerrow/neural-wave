.intel_syntax noprefix

.section .bss
.align 8
signals: .skip 64

.section .rodata
success: .asciz "PASS: 256 bytes, 2048 signals, 256 exact round trips."
failure: .asciz "FAIL: Byte %u, bit %u."

.section .text
.global main

main:
    push rbp
    mov rbp, rsp
    push r12
    push r13

    xor r12d, r12d

byte_loop:
    mov edi, r12d
    lea rsi, [rip + signals]
    call wave_encode_byte

    lea rsi, [rip + signals]
    xor ecx, ecx
    xor r13d, r13d

bit_loop:
    mov rax, [rsi + rcx*8]

    movabs rdx, 0x3fc0000000000000
    cmp rax, rdx
    je positive

    movabs rdx, 0xbfc0000000000000
    cmp rax, rdx
    jne failed

    bt r12d, ecx
    jc failed
    jmp next_bit

positive:
    bt r12d, ecx
    jnc failed
    bts r13d, ecx

next_bit:
    inc ecx
    cmp ecx, 8
    jb bit_loop

    cmp r13d, r12d
    jne failed

    inc r12d
    cmp r12d, 256
    jb byte_loop

    lea rdi, [rip + success]
    call puts@PLT

    xor eax, eax
    jmp finish

failed:
    lea rdi, [rip + failure]
    mov esi, r12d
    mov edx, ecx
    xor eax, eax
    call printf@PLT

    mov eax, 1

finish:
    pop r13
    pop r12
    leave
    ret

.section .note.GNU-stack,"",@progbits
