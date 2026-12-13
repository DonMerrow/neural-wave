.intel_syntax noprefix
.section .text

.global wave_encode_byte
.type wave_encode_byte, @function

# Input:
# edi = byte value (0..255)
# rsi = destination for eight FP64 values
#
# Output:
# Eight signals, least significant bit first.
# Zero bit = -0.125
# One bit  = +0.125

wave_encode_byte:
    mov ecx, 8
    movabs rax, 0x3fc0000000000000
    movabs rdx, 0xbfc0000000000000

encode_loop:
    test edi, 1
    mov r8, rdx
    cmovne r8, rax
    mov [rsi], r8

    add rsi, 8
    shr edi, 1
    dec ecx
    jne encode_loop

    ret

.size wave_encode_byte, .-wave_encode_byte

.section .note.GNU-stack,"",@progbits
