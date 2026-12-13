.intel_syntax noprefix

.section .rodata
.align 8
scale: .double 0.000000152587890625

.section .bss
.align 8
projection: .skip 258048

.section .text
.global main

main:
    push rbp
    mov rbp, rsp

    lea r8, [rip + projection]

    # Deterministic initialization seed.
    mov eax, 20261212
    xor ecx, ecx

weight_loop:
    # Xorshift32.
    mov edx, eax
    shl edx, 13
    xor eax, edx

    mov edx, eax
    shr edx, 17
    xor eax, edx

    mov edx, eax
    shl edx, 5
    xor eax, edx

    # Convert to a small signed FP64 weight.
    mov edx, eax
    and edx, 65535
    sub edx, 32768

    cvtsi2sd xmm0, edx
    mulsd xmm0, [rip + scale]

    movsd [r8 + rcx*8], xmm0

    inc ecx
    cmp ecx, 32000
    jb weight_loop

    # Remaining 256 biases are initialized to zero.

    lea rdi, [rip + projection]
    mov esi, 8
    mov edx, 32256

    mov rcx, [rip + stdout@GOTPCREL]
    mov rcx, [rcx]

    call fwrite@PLT

    cmp rax, 32256
    jne failed

    xor eax, eax
    leave
    ret

failed:
    mov eax, 1
    leave
    ret

.section .note.GNU-stack,"",@progbits
