.section .rodata

integrity_error:
    .asciz "Integrity failure: SHA-256 verification rejected."

.section .bss
.align 8

integrity_digest: .skip 32

.section .text

.macro seal_state source
    lea rdi, [rip + \source]
    mov esi, 10304
    lea rdx, [rip + \source + 10304]
    call SHA256@PLT
    test rax, rax
    jz integrity_rejected
.endm

.macro verify_state source
    lea rdi, [rip + \source]
    mov esi, 10304
    lea rdx, [rip + integrity_digest]
    call SHA256@PLT
    test rax, rax
    jz integrity_rejected

    lea rdi, [rip + integrity_digest]
    lea rsi, [rip + \source + 10304]
    mov edx, 32
    call CRYPTO_memcmp@PLT
    test eax, eax
    jne integrity_rejected
.endm

integrity_rejected:

    lea rdi, [rip + integrity_error]
    call puts@PLT

    mov edi, 76
    call exit@PLT
