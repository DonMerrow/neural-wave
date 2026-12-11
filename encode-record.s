.intel_syntax noprefix

.section .bss
.align 16
buffer: .skip 8192
output: .skip 1008

.section .rodata
ten: .double 10.0
one: .double 1.0

.section .text
.global _start

_start:
    xor eax, eax
    xor edi, edi
    lea rsi, [rip + buffer]
    mov edx, 8192
    syscall

    test rax, rax
    jle fail

    lea rsi, [rip + buffer]
    lea r9, [rsi + rax]
    lea rdi, [rip + output]
    mov r8d, 126

parse_number:
    mov r10d, 1
    cmp byte ptr [rsi], 45
    jne positive_number
    mov r10d, -1
    inc rsi
positive_number:
    xorps xmm0, xmm0
    movsd xmm1, [rip + one]
    xor ecx, ecx

parse_digit:
    cmp rsi, r9
    jae finish_number

    movzx eax, byte ptr [rsi]
    inc rsi

    cmp al, 46
    je decimal_point

    cmp al, 48
    jb finish_number
    cmp al, 57
    ja finish_number

    sub eax, 48
    cvtsi2sd xmm2, eax
    mulsd xmm0, [rip + ten]
    addsd xmm0, xmm2

    test ecx, ecx
    jz parse_digit

    mulsd xmm1, [rip + ten]
    jmp parse_digit

decimal_point:
    mov ecx, 1
    jmp parse_digit

finish_number:
    divsd xmm0, xmm1
    cvtsi2sd xmm2, r10d
    mulsd xmm0, xmm2
    movsd [rdi], xmm0
    add rdi, 8

    dec r8d
    jnz parse_number

    mov eax, 1
    mov edi, 1
    lea rsi, [rip + output]
    mov edx, 1008
    syscall

    mov eax, 60
    xor edi, edi
    syscall

fail:
    mov eax, 60
    mov edi, 1
    syscall

.section .note.GNU-stack,"",@progbits
