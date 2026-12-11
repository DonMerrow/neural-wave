.intel_syntax noprefix

.section .bss
.align 32

inputs:   .skip 16
beta:     .skip 1000
history:  .skip 34000
adjoint:  .skip 34000
gradient: .skip 1000

.section .rodata
coupling: .double 0.02
two:      .double 2.0
six:      .double 6.0

.section .text
.global _start

_start:
    # Read original input amplitudes.
    lea rsi, [rip + inputs]
    mov edx, 16
    call read_exact

    # Read 125 internal coefficients.
    lea rsi, [rip + beta]
    mov edx, 1000
    call read_exact

    # Reconstruct u(-1) and u(0).
    lea rax, [rip + history]

    movsd xmm0, [rip + inputs]
    movsd [rax + 31*8], xmm0
    movsd [rax + 1000 + 31*8], xmm0

    movsd xmm0, [rip + inputs + 8]
    movsd [rax + 93*8], xmm0
    movsd [rax + 1000 + 93*8], xmm0

    # Read u(1) through u(32).
    lea rsi, [rip + history + 2000]
    mov edx, 32000
    call read_exact

    # Read terminal gradient dL/du(32).
    lea rsi, [rip + adjoint + 33000]
    mov edx, 1000
    call read_exact

    # Reverse temporal traversal.
    mov r15d, 32

backward_time:
    imul eax, r15d, 1000

    lea r12, [rip + history]
    add r12, rax

    lea r13, [rip + adjoint]
    add r13, rax

    # r12 = forward state u(t-1)
    # r13 = adjoint of u(t-1)
    # r14 = adjoint of u(t)
    lea r14, [r13 + 1000]

    xor ebx, ebx

backward_node:
    # Decode spatial coordinates.
    mov eax, ebx
    xor edx, edx
    mov ecx, 5
    div ecx
    mov r8d, edx
    xor edx, edx
    div ecx
    mov r9d, edx
    mov r10d, eax

    # Current incoming gradient.
    movsd xmm0, [r14 + rbx*8]

    # Accumulate temporal contribution:
    # dL/du(t-2) -= dL/du(t)
    movsd xmm1, [r13 + rbx*8 - 1000]
    subsd xmm1, xmm0
    movsd [r13 + rbx*8 - 1000], xmm1

    # Compute nonlinear function and derivative.
    movsd xmm2, [r12 + rbx*8]

    movapd xmm3, xmm2
    mulsd xmm3, xmm2

    movapd xmm4, xmm3
    addsd xmm4, [rip + two]

    # g(u)
    mulsd xmm2, xmm3
    divsd xmm2, xmm4

    # Internal parameter gradient:
    # dL/dbeta -= incoming * g(u)
    mulsd xmm2, xmm0
    lea rax, [rip + gradient]
    movsd xmm5, [rax + rbx*8]
    subsd xmm5, xmm2
    movsd [rax + rbx*8], xmm5

    # g'(u)
    movapd xmm5, xmm3
    addsd xmm5, [rip + six]
    mulsd xmm5, xmm3
    mulsd xmm4, xmm4
    divsd xmm5, xmm4

    lea rax, [rip + beta]
    mulsd xmm5, [rax + rbx*8]

    # Local temporal derivative: 2 - beta*g'(u)
    movsd xmm6, [rip + two]
    subsd xmm6, xmm5
    mulsd xmm6, xmm0

    # Neighbor contribution per valid edge.
    movapd xmm7, xmm0
    mulsd xmm7, [rip + coupling]

    mov r11d, -1

bz_loop:
    mov esi, -1

by_loop:
    mov edi, -1

bx_loop:
    mov eax, edi
    or eax, esi
    or eax, r11d
    jz bskip

    lea eax, [r8 + rdi]
    cmp eax, 4
    ja bskip

    lea ecx, [r9 + rsi]
    cmp ecx, 4
    ja bskip

    lea edx, [r10 + r11]
    cmp edx, 4
    ja bskip

    imul ecx, ecx, 5
    imul edx, edx, 25
    add eax, ecx
    add eax, edx

    # Propagate gradient into neighboring node.
    movsd xmm1, [r13 + rax*8]
    addsd xmm1, xmm7
    movsd [r13 + rax*8], xmm1

    # Subtract local degree contribution.
    subsd xmm6, xmm7

bskip:
    inc edi
    cmp edi, 1
    jle bx_loop

    inc esi
    cmp esi, 1
    jle by_loop

    inc r11d
    cmp r11d, 1
    jle bz_loop

    # Accumulate local gradient.
    addsd xmm6, [r13 + rbx*8]
    movsd [r13 + rbx*8], xmm6

    inc ebx
    cmp ebx, 125
    jl backward_node

    dec r15d
    jnz backward_time

    # Output all 125 internal gradients.
    mov eax, 1
    mov edi, 1
    lea rsi, [rip + gradient]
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
