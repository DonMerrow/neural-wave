.intel_syntax noprefix

.section .text
.global main

main:
    push rbp
    mov rbp, rsp

    cmp edi, 3
    jne invalid

    mov rdi, [rsi+8]
    mov rax, [rsi+16]

    cmp byte ptr [rax], 45
    sete byte ptr [rip+negative]

    xor esi, esi
    mov edx, 10
    call strtol@PLT

    cmp rax, 1285
    ja invalid

    mov [rip+index], rax

    lea rdi, [rip+source]
    lea rsi, [rip+read_mode]
    call fopen@PLT
    test rax, rax
    jz invalid

    mov [rip+handle], rax

    lea rdi, [rip+parameters]
    mov esi, 1
    mov edx, 268336
    mov rcx, rax
    call fread@PLT

    cmp rax, 268336
    jne invalid

    mov rdi, [rip+handle]
    call fclose@PLT

    lea rax, [rip+parameters]
    mov rcx, [rip+index]

    movsd xmm0, [rax+rcx*8]
    movsd xmm1, [rip+epsilon]

    cmp byte ptr [rip+negative], 1
    je subtract

    addsd xmm0, xmm1
    jmp store

subtract:
    subsd xmm0, xmm1

store:
    movsd [rax+rcx*8], xmm0

    lea rdi, [rip+destination]
    lea rsi, [rip+write_mode]
    call fopen@PLT
    test rax, rax
    jz invalid

    mov [rip+handle], rax

    lea rdi, [rip+parameters]
    mov esi, 1
    mov edx, 268336
    mov rcx, rax
    call fwrite@PLT

    cmp rax, 268336
    jne invalid

    mov rdi, [rip+handle]
    call fclose@PLT

    test eax, eax
    jne invalid

    xor eax, eax
    leave
    ret

invalid:
    mov eax, 1
    leave
    ret

.section .rodata

source:
    .asciz "language/training/initial-language.bin"

destination:
    .asciz "language/tests/gradient-probe.bin"

read_mode:
    .asciz "rb"

write_mode:
    .asciz "wb"

.align 8
epsilon:
    .double 0.001

.section .bss
.align 8
parameters: .skip 268336
handle: .skip 8
index: .skip 8
negative: .skip 1

.section .note.GNU-stack,"",@progbits
