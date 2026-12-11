.intel_syntax noprefix

.section .bss
.align 32
input:  .skip 16
output: .skip 16

.section .rodata
two: .double 2.0
six: .double 6.0

.section .text
.global _start

_start:
    xor eax, eax
    xor edi, edi
    lea rsi, [rip + input]
    mov edx, 16
    syscall

    cmp rax, 16
    jne fail

    movsd xmm0, [rip + input]

    # u squared
    movapd xmm1, xmm0
    mulsd xmm1, xmm0

    # Denominator: 2 + u squared
    movapd xmm2, xmm1
    addsd xmm2, [rip + two]

    # g(u) = u cubed / (2 + u squared)
    movapd xmm3, xmm1
    mulsd xmm3, xmm0
    divsd xmm3, xmm2

    movsd [rip + output], xmm3

    # Analytical derivative numerator
    movapd xmm4, xmm1
    addsd xmm4, [rip + six]
    mulsd xmm4, xmm1

    # Squared denominator
    mulsd xmm2, xmm2

    divsd xmm4, xmm2

    movsd [rip + output + 8], xmm4

    mov eax, 1
    mov edi, 1
    lea rsi, [rip + output]
    mov edx, 16
    syscall

    cmp rax, 16
    jne fail

    mov eax, 60
    xor edi, edi
    syscall

fail:
    mov eax, 60
    mov edi, 1
    syscall

.section .note.GNU-stack,"",@progbits
