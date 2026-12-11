.intel_syntax noprefix

.section .bss
.align 32

inputs:      .skip 16
beta:        .skip 1000
connections: .skip 8288
gamma:       .skip 1000
history:     .skip 34000
adjoint:     .skip 34000
gradient:    .skip 1000
edge_grad:   .skip 8288
gamma_grad:  .skip 1000

.section .rodata
two: .double 2.0
six: .double 6.0
four: .double 4.0

.include "learning/028/topology.inc"

.section .text
.global _start

_start:
    lea rsi, [rip + inputs]
    mov edx, 16
    call read_exact

    lea rsi, [rip + beta]
    mov edx, 1000
    call read_exact

    lea rsi, [rip + connections]
    mov edx, 8288
    call read_exact

    lea rsi, [rip + gamma]
    mov edx, 1000
    call read_exact

    lea rax, [rip + history]

    movsd xmm0, [rip + inputs]
    movsd [rax + 31*8], xmm0
    movsd [rax + 1000 + 31*8], xmm0

    movsd xmm0, [rip + inputs + 8]
    movsd [rax + 93*8], xmm0
    movsd [rax + 1000 + 93*8], xmm0

    lea rsi, [rip + history + 2000]
    mov edx, 32000
    call read_exact

    lea rsi, [rip + adjoint + 2000]
    mov edx, 32000
    call read_exact

    mov r15d, 32

backward_time:

    imul eax, r15d, 1000

    lea r12, [rip + history]
    add r12, rax

    lea r13, [rip + adjoint]
    add r13, rax

    lea r14, [r13 + 1000]

    lea r8, [rip + beta]
    lea r9, [rip + gradient]

    xor ebx, ebx

node_loop:

    movsd xmm0, [r14 + rbx*8]

    # Previous temporal contribution.
    movsd xmm1, [r13 + rbx*8 - 1000]
    subsd xmm1, xmm0
    movsd [r13 + rbx*8 - 1000], xmm1

    # Local nonlinear response.
    movsd xmm2, [r12 + rbx*8]
    movapd xmm3, xmm2
    mulsd xmm3, xmm2

    movapd xmm4, xmm3
    addsd xmm4, [rip + two]

    # Local coefficient gradient.
    mulsd xmm2, xmm3
    divsd xmm2, xmm4
    mulsd xmm2, xmm0

    movsd xmm5, [r9 + rbx*8]
    subsd xmm5, xmm2
    movsd [r9 + rbx*8], xmm5

    # Derivative of nonlinear response.
    movapd xmm5, xmm3
    addsd xmm5, [rip + six]
    mulsd xmm5, xmm3
    mulsd xmm4, xmm4
    divsd xmm5, xmm4

    mulsd xmm5, [r8 + rbx*8]

    # Even response parameter gradient.
    movsd xmm7, [r12 + rbx*8]
    mulsd xmm7, xmm7
    movapd xmm8, xmm7
    addsd xmm8, [rip + two]
    divsd xmm7, xmm8
    mulsd xmm7, xmm0
    lea rax, [rip + gamma_grad]
    movsd xmm9, [rax + rbx*8]
    subsd xmm9, xmm7
    movsd [rax + rbx*8], xmm9

    # Even response state derivative.
    mulsd xmm8, xmm8
    movsd xmm7, [r12 + rbx*8]
    mulsd xmm7, [rip + four]
    divsd xmm7, xmm8
    lea rax, [rip + gamma]
    mulsd xmm7, [rax + rbx*8]
    addsd xmm5, xmm7

    movsd xmm6, [rip + two]
    subsd xmm6, xmm5
    mulsd xmm6, xmm0

    addsd xmm6, [r13 + rbx*8]
    movsd [r13 + rbx*8], xmm6

    inc ebx
    cmp ebx, 125
    jb node_loop

    # Reciprocal connection differentiation.
    lea r8, [rip + edge_nodes]
    lea r9, [rip + connections]
    lea r10, [rip + edge_grad]

    xor ebx, ebx

edge_loop:

    mov eax, [r8 + rbx*8]
    mov edx, [r8 + rbx*8 + 4]

    # Difference between incoming adjoints.
    movsd xmm0, [r14 + rax*8]
    subsd xmm0, [r14 + rdx*8]

    # Difference between local forward states.
    movsd xmm1, [r12 + rdx*8]
    subsd xmm1, [r12 + rax*8]

    # Connection parameter gradient.
    mulsd xmm1, xmm0
    addsd xmm1, [r10 + rbx*8]
    movsd [r10 + rbx*8], xmm1

    # Propagate reciprocal spatial derivatives.
    mulsd xmm0, [r9 + rbx*8]

    movsd xmm2, [r13 + rax*8]
    subsd xmm2, xmm0
    movsd [r13 + rax*8], xmm2

    movsd xmm2, [r13 + rdx*8]
    addsd xmm2, xmm0
    movsd [r13 + rdx*8], xmm2

    inc ebx
    cmp ebx, EDGE_COUNT
    jb edge_loop

    dec r15d
    jnz backward_time

    lea rsi, [rip + gradient]
    mov edx, 1000
    call write_exact

    lea rsi, [rip + edge_grad]
    mov edx, 8288
    call write_exact

    lea rsi, [rip + gamma_grad]
    mov edx, 1000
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
