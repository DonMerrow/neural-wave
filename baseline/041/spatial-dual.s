.intel_syntax noprefix

.section .bss
.align 32

inputs:      .skip 16
beta:        .skip 1000
connections: .skip 8288
gamma:       .skip 1000
previous:    .skip 1000
current:     .skip 1000
next:        .skip 1000
forces:      .skip 1000

.section .rodata
two: .double 2.0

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

    lea r12, [rip + previous]
    lea r13, [rip + current]
    lea r14, [rip + next]

    movsd xmm0, [rip + inputs]
    movsd [r12 + 31*8], xmm0
    movsd [r13 + 31*8], xmm0

    movsd xmm0, [rip + inputs + 8]
    movsd [r12 + 93*8], xmm0
    movsd [r13 + 93*8], xmm0

    mov r15d, 32

time_step:

    # Clear local interaction accumulators.
    lea rdi, [rip + forces]
    xor eax, eax
    mov ecx, 125
    rep stosq

    lea r8, [rip + edge_nodes]
    lea r9, [rip + connections]
    lea r10, [rip + forces]

    xor ebx, ebx

edge_loop:

    # Load the two connected spatial nodes.
    mov eax, [r8 + rbx*8]
    mov edx, [r8 + rbx*8 + 4]

    # Reciprocal local interaction.
    movsd xmm0, [r13 + rdx*8]
    subsd xmm0, [r13 + rax*8]
    mulsd xmm0, [r9 + rbx*8]

    movsd xmm1, [r10 + rax*8]
    addsd xmm1, xmm0
    movsd [r10 + rax*8], xmm1

    movsd xmm1, [r10 + rdx*8]
    subsd xmm1, xmm0
    movsd [r10 + rdx*8], xmm1

    inc ebx
    cmp ebx, EDGE_COUNT
    jb edge_loop

    lea r8, [rip + beta]
    xor ebx, ebx

node_loop:

    # Temporal recurrence.
    movsd xmm0, [r13 + rbx*8]
    mulsd xmm0, [rip + two]
    subsd xmm0, [r12 + rbx*8]
    addsd xmm0, [r10 + rbx*8]

    # Nonlinear local response.
    movsd xmm3, [r13 + rbx*8]
    movapd xmm4, xmm3

    mulsd xmm4, xmm3
    mulsd xmm3, xmm4
    addsd xmm4, [rip + two]
    divsd xmm3, xmm4

    mulsd xmm3, [r8 + rbx*8]
    subsd xmm0, xmm3

    # Even nonlinear response.
    movsd xmm5, [r13 + rbx*8]
    mulsd xmm5, xmm5
    divsd xmm5, xmm4
    lea rax, [rip + gamma]
    mulsd xmm5, [rax + rbx*8]
    subsd xmm0, xmm5

    movsd [r14 + rbx*8], xmm0

    inc ebx
    cmp ebx, 125
    jb node_loop

    # Advance temporal state.
    mov rax, r12
    mov r12, r13
    mov r13, r14
    mov r14, rax

    mov rsi, r13
    mov edx, 1000
    call write_exact

    dec r15d
    jnz time_step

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
