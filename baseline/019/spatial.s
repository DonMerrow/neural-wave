.intel_syntax noprefix

.section .bss
.align 8
beta: .skip 1000
.align 32
previous: .skip 1000
current:  .skip 1000
next:     .skip 1000

.section .rodata
coupling: .double 0.02
two:      .double 2.0
positive: .double 1.0
negative: .double -0.5
zero: .double 0.0

.section .text
.global _start

_start:
    lea r12, [rip + previous]
    lea r13, [rip + current]
    lea r14, [rip + next]

    xor eax, eax
    xor edi, edi
    lea rsi, [r13 + 31*8]
    mov edx, 8
    syscall
    cmp rax, 8
    jne input_error
    xor eax, eax
    xor edi, edi
    lea rsi, [r13 + 93*8]
    mov edx, 8
    syscall
    cmp rax, 8
    jne input_error
    movsd xmm0, [r13 + 31*8]
    movsd [r12 + 31*8], xmm0
    movsd xmm0, [r13 + 93*8]
    movsd [r12 + 93*8], xmm0
    # Read adjustable nonlinear coefficient
    xor eax, eax
    xor edi, edi
    lea rsi, [rip + beta]
    mov edx, 1000
    syscall
    cmp rax, 1000
    jne input_error
    mov r15d, 32

time_step:
    xor ebx, ebx

node_loop:
    # Decode node index into X, Y, Z.
    mov eax, ebx
    xor edx, edx
    mov ecx, 5
    div ecx
    mov r8d, edx
    xor edx, edx
    div ecx
    mov r9d, edx
    mov r10d, eax

    # Current local state.
    movsd xmm0, [r13 + rbx*8]
    xorps xmm1, xmm1

    # Visit all 26 neighboring directions.
    mov r11d, -1

z_loop:
    mov esi, -1

y_loop:
    mov edi, -1

x_loop:
    mov eax, edi
    or eax, esi
    or eax, r11d
    jz skip_neighbor

    lea eax, [r8 + rdi]
    cmp eax, 4
    ja skip_neighbor

    lea ecx, [r9 + rsi]
    cmp ecx, 4
    ja skip_neighbor

    lea edx, [r10 + r11]
    cmp edx, 4
    ja skip_neighbor

    imul ecx, ecx, 5
    imul edx, edx, 25
    add eax, ecx
    add eax, edx

    movsd xmm2, [r13 + rax*8]
    subsd xmm2, xmm0
    addsd xmm1, xmm2

skip_neighbor:
    inc edi
    cmp edi, 1
    jle x_loop

    inc esi
    cmp esi, 1
    jle y_loop

    inc r11d
    cmp r11d, 1
    jle z_loop

    # Temporal wave equation:
    # next = 2*current - previous
    #        + coupling*neighbor_difference

    mulsd xmm1, [rip + coupling]
    mulsd xmm0, [rip + two]
    subsd xmm0, [r12 + rbx*8]
    addsd xmm0, xmm1
    # Bounded nonlinear interaction
    movsd xmm3, [r13 + rbx*8]
    movapd xmm4, xmm3
    mulsd xmm4, xmm3
    mulsd xmm3, xmm4
    addsd xmm4, [rip + two]
    divsd xmm3, xmm4
    lea rax, [rip + beta]
    mulsd xmm3, [rax + rbx*8]
    subsd xmm0, xmm3
    movsd [r14 + rbx*8], xmm0

    inc ebx
    cmp ebx, 125
    jl node_loop

    # Rotate temporal buffers.
    mov rax, r12
    mov r12, r13
    mov r13, r14
    mov r14, rax

    # Output complete field for this time step.
    mov eax, 1
    mov edi, 1
    mov rsi, r13
    mov edx, 1000
    syscall

    dec r15d
    jnz time_step

    mov eax, 60
    xor edi, edi
    syscall

input_error:
    mov eax, 60
    mov edi, 1
    syscall
.section .note.GNU-stack,"",@progbits
