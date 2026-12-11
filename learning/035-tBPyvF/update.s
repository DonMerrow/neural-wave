.intel_syntax noprefix

.section .bss
.align 32
parameters: .skip 9288
gradients:  .skip 9288

.section .rodata
local_rate: .double 0.01
edge_rate:  .double 0.0001
local_max:  .double 1.0
edge_max:   .double 0.04
zero:       .double 0.0

.section .text
.global _start

_start:
    lea rsi, [rip + parameters]
    mov edx, 9288
    call read_exact

    lea rsi, [rip + gradients]
    mov edx, 9288
    call read_exact

    lea r12, [rip + parameters]
    lea r13, [rip + gradients]

    xor ecx, ecx

update_loop:

    movsd xmm0, [r12 + rcx*8]
    movsd xmm1, [r13 + rcx*8]

    # Reject invalid gradients and parameters.
    ucomisd xmm0, xmm0
    jp fail

    ucomisd xmm1, xmm1
    jp fail

    cmp ecx, 125
    jae edge_update

    mulsd xmm1, [rip + local_rate]
    movsd xmm2, [rip + local_max]
    jmp apply_update

edge_update:

    mulsd xmm1, [rip + edge_rate]
    movsd xmm2, [rip + edge_max]

apply_update:

    subsd xmm0, xmm1

    ucomisd xmm0, xmm0
    jp fail

    maxsd xmm0, [rip + zero]
    minsd xmm0, xmm2

    movsd [r12 + rcx*8], xmm0

    inc ecx
    cmp ecx, 1161
    jb update_loop

    lea rsi, [rip + parameters]
    mov edx, 9288
    call write_exact

    mov eax, 60
    xor edi, edi
    syscall

read_exact:
    test rdx, rdx
    jz io_done
    xor eax, eax
    xor edi, edi
    syscall
    test rax, rax
    jle fail
    add rsi, rax
    sub rdx, rax
    jmp read_exact

write_exact:
    test rdx, rdx
    jz io_done
    mov eax, 1
    mov edi, 1
    syscall
    test rax, rax
    jle fail
    add rsi, rax
    sub rdx, rax
    jmp write_exact

io_done:
    ret

fail:
    mov eax, 60
    mov edi, 1
    syscall

.section .note.GNU-stack,"",@progbits
