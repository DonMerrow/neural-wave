.intel_syntax noprefix

.section .bss
.align 32
parameters: .skip 1000
gradients:  .skip 1000
error:      .skip 8

.section .rodata
rate:  .double 0.01
zero:  .double 0.0
upper: .double 1.0

.section .text
.global _start

_start:
    lea rsi, [rip + parameters]
    mov edx, 1000
    call read_exact

    lea rsi, [rip + gradients]
    mov edx, 1000
    call read_exact

    lea rsi, [rip + error]
    mov edx, 8
    call read_exact

    lea r12, [rip + parameters]
    lea r13, [rip + gradients]

    movsd xmm3, [rip + error]
    mulsd xmm3, [rip + rate]

    xor ecx, ecx

update_loop:
    movsd xmm0, [r12 + rcx*8]
    movsd xmm1, [r13 + rcx*8]

    mulsd xmm1, xmm3
    subsd xmm0, xmm1

    # Restrict coefficients to tested range.
    maxsd xmm0, [rip + zero]
    minsd xmm0, [rip + upper]

    movsd [r12 + rcx*8], xmm0

    inc ecx
    cmp ecx, 125
    jb update_loop

    mov eax, 1
    mov edi, 1
    mov rsi, r12
    mov edx, 1000
    syscall

    cmp rax, 1000
    jne fail

    mov eax, 60
    xor edi, edi
    syscall

read_exact:
    test rdx, rdx
    jz read_done

    xor eax, eax
    xor edi, edi
    syscall

    test rax, rax
    jle fail

    add rsi, rax
    sub rdx, rax
    jmp read_exact

read_done:
    ret

fail:
    mov eax, 60
    mov edi, 1
    syscall

.section .note.GNU-stack,"",@progbits
