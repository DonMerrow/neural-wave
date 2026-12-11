.intel_syntax noprefix

.section .bss
.align 32
history: .skip 32000
adjoint: .skip 32000
targets: .skip 32
loss:    .skip 8

.section .rodata
half: .double 0.5

# Four independent space-time locations.
offsets:
    .quad 3248
    .quad 11496
    .quad 19744
    .quad 31136

.section .text
.global _start

_start:
    lea rsi, [rip + history]
    mov edx, 32000
    call read_exact

    lea rsi, [rip + targets]
    mov edx, 32
    call read_exact

    lea r12, [rip + history]
    lea r13, [rip + adjoint]
    lea r14, [rip + targets]
    lea r15, [rip + offsets]

    xorpd xmm3, xmm3
    xor ecx, ecx

objective_loop:
    mov rax, [r15 + rcx*8]

    movsd xmm0, [r12 + rax]
    subsd xmm0, [r14 + rcx*8]

    # Local derivative.
    movsd [r13 + rax], xmm0

    # Local squared error.
    mulsd xmm0, xmm0
    mulsd xmm0, [rip + half]
    addsd xmm3, xmm0

    inc ecx
    cmp ecx, 4
    jb objective_loop

    movsd [rip + loss], xmm3

    lea rsi, [rip + adjoint]
    mov edx, 32000
    call write_exact

    lea rsi, [rip + loss]
    mov edx, 8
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
