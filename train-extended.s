.intel_syntax noprefix

.section .bss
.align 32
sample:  .skip 1008
weights: .skip 1008
gradient: .skip 1008
dataset: .skip 100800

.section .rodata
rate:    .double 0.01
ridge:   .double 0.000001
one:     .double 1.0
hundred: .double 100.0

.section .text
.global _start

_start:
    lea r12, [rip + dataset]
    xor r13d, r13d

read_data:
    xor eax, eax
    xor edi, edi
    lea rsi, [r12 + r13]
    mov edx, 100800
    sub rdx, r13
    syscall

    test rax, rax
    jle fail

    add r13, rax
    cmp r13, 100800
    jb read_data

    lea r14, [rip + weights]
    lea r15, [rip + gradient]

    mov ebp, 100000

epoch:
    mov rdi, r15
    xor eax, eax
    mov ecx, 126
    rep stosq

    mov rbx, r12
    mov r10d, 100

sample_loop:
    movsd xmm0, [r14 + 1000]
    xor ecx, ecx

predict:
    movsd xmm1, [rbx + rcx*8]
    mulsd xmm1, [r14 + rcx*8]
    addsd xmm0, xmm1

    inc ecx
    cmp ecx, 125
    jb predict

    subsd xmm0, [rbx + 1000]

    xor ecx, ecx

accumulate:
    movsd xmm1, [rbx + rcx*8]
    mulsd xmm1, xmm0
    addsd xmm1, [r15 + rcx*8]
    movsd [r15 + rcx*8], xmm1

    inc ecx
    cmp ecx, 125
    jb accumulate

    addsd xmm0, [r15 + 1000]
    movsd [r15 + 1000], xmm0

    add rbx, 1008
    dec r10d
    jnz sample_loop

    xor ecx, ecx

update:
    movsd xmm0, [r15 + rcx*8]
    divsd xmm0, [rip + hundred]

    movsd xmm1, [r14 + rcx*8]

    cmp ecx, 125
    je update_bias

    movapd xmm2, xmm1
    mulsd xmm2, [rip + ridge]
    addsd xmm0, xmm2

update_bias:
    mulsd xmm0, [rip + rate]
    subsd xmm1, xmm0
    movsd [r14 + rcx*8], xmm1

    inc ecx
    cmp ecx, 126
    jb update

    dec ebp
    jnz epoch

    mov eax, 1
    mov edi, 1
    mov rsi, r14
    mov edx, 1008
    syscall

    cmp rax, 1008
    jne fail

    mov eax, 60
    xor edi, edi
    syscall

fail:
    mov eax, 60
    mov edi, 1
    syscall

.section .note.GNU-stack,"",@progbits
