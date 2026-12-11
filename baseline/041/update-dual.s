.intel_syntax noprefix

.section .bss
.align 32
parameters: .skip 10288
gradients:  .skip 10288

.section .rodata
local_rate: .double 0.01
edge_rate:  .double 0.0001
gamma_rate: .double 0.01

local_max:  .double 1.0
edge_max:   .double 0.04
gamma_max:  .double 0.25
gamma_min:  .double -0.25
zero:       .double 0.0

.section .text
.global _start

_start:

    lea rsi, [rip + parameters]
    mov edx, 10288
    call read_exact

    lea rsi, [rip + gradients]
    mov edx, 10288
    call read_exact

    lea r12, [rip + parameters]
    lea r13, [rip + gradients]

    xor ecx, ecx

update_loop:

    movsd xmm0, [r12 + rcx*8]
    movsd xmm1, [r13 + rcx*8]

    # Reject NaN and infinity in parameters.
    movq rax, xmm0
    shr rax, 52
    and eax, 0x7ff
    cmp eax, 0x7ff
    je fail

    # Reject NaN and infinity in gradients.
    movq rax, xmm1
    shr rax, 52
    and eax, 0x7ff
    cmp eax, 0x7ff
    je fail

    cmp ecx, 125
    jb local_update

    cmp ecx, 1161
    jb edge_update

gamma_update:

    mulsd xmm1, [rip + gamma_rate]
    movsd xmm2, [rip + gamma_max]
    movsd xmm3, [rip + gamma_min]
    jmp apply_update

local_update:

    mulsd xmm1, [rip + local_rate]
    movsd xmm2, [rip + local_max]
    movsd xmm3, [rip + zero]
    jmp apply_update

edge_update:

    mulsd xmm1, [rip + edge_rate]
    movsd xmm2, [rip + edge_max]
    movsd xmm3, [rip + zero]

apply_update:

    subsd xmm0, xmm1

    # Reject nonfinite results before clipping.
    movq rax, xmm0
    shr rax, 52
    and eax, 0x7ff
    cmp eax, 0x7ff
    je fail

    maxsd xmm0, xmm3
    minsd xmm0, xmm2

    movsd [r12 + rcx*8], xmm0

    inc ecx
    cmp ecx, 1286
    jb update_loop

    lea rsi, [rip + parameters]
    mov edx, 10288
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
