.intel_syntax noprefix
.section .text

.global wave_encode_context
.type wave_encode_context, @function

# rdi = pointer to 15 input bytes
# rsi = destination for 125 FP64 nodes
#
# Nodes 0..119: ordered byte signals
# Nodes 120..124: zero

wave_encode_context:
    push r12
    push r13
    push r14

    mov r12, rdi
    mov r13, rsi
    xor r14d, r14d

context_loop:
    movzx edi, byte ptr [r12 + r14]
    mov rsi, r13
    call wave_encode_byte

    add r13, 64
    inc r14d
    cmp r14d, 15
    jb context_loop

    mov qword ptr [r13], 0
    mov qword ptr [r13+8], 0
    mov qword ptr [r13+16], 0
    mov qword ptr [r13+24], 0
    mov qword ptr [r13+32], 0

    pop r14
    pop r13
    pop r12
    ret

.size wave_encode_context, .-wave_encode_context

.section .note.GNU-stack,"",@progbits
