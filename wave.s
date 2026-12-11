.intel_syntax noprefix

.section .bss
.align 32
previous: .skip 500
current:  .skip 500
next:     .skip 500

.section .rodata
coupling: .float 0.02
two:      .float 2.0
positive: .float 1.0
negative: .float -0.5

.section .text
.global _start

_start:
    lea r12, [rip + previous]
    lea r13, [rip + current]
    lea r14, [rip + next]

    # Independent disturbances in the field.
    movss xmm0, [rip + positive]
    movss [r13 + 31*4], xmm0
    movss [r12 + 31*4], xmm0
    movss [r13 + 93*4], xmm0
    movss [r12 + 93*4], xmm0

    movss xmm0, [rip + negative]
    movss [r13 + 43*4], xmm0
    movss [r12 + 43*4], xmm0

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
    movss xmm0, [r13 + rbx*4]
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

    movss xmm2, [r13 + rax*4]
    subss xmm2, xmm0
    addss xmm1, xmm2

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

    mulss xmm1, [rip + coupling]
    mulss xmm0, [rip + two]
    subss xmm0, [r12 + rbx*4]
    addss xmm0, xmm1
    movss [r14 + rbx*4], xmm0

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
    mov edx, 500
    syscall

    dec r15d
    jnz time_step

    mov eax, 60
    xor edi, edi
    syscall

.section .note.GNU-stack,"",@progbits
