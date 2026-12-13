.section .rodata

validation_path:
    .asciz "gpu/datasets/validation.bin"

validation_fmt:
    .asciz "Validation epoch %d/1000 loss: %.17g\n"

validation_error:
    .asciz "Validation rejected: nonfinite loss."

validation_count:
    .double 36.0

.section .bss
.align 8

validation_records: .skip 1728
validation_index: .skip 4
validation_epoch: .skip 4
validation_loss: .skip 8
validation_return: .skip 8

.section .text

wave_validation:

    read_file validation_path, validation_records, 1728

    mov dword ptr [rip + validation_index], 0
    mov qword ptr [rip + validation_loss], 0

validation_loop:

    mov eax, [rip + validation_index]
    imul rax, rax, 48
    lea rsi, [rip + validation_records]
    add rsi, rax

    lea rdi, [rip + host_inputs]
    mov ecx, 2
    rep movsq

    lea rdi, [rip + host_targets]
    mov ecx, 4
    rep movsq

    upload 0, host_inputs, 16
    upload 72, host_targets, 32

    # Forward inference only.
    argument 0, 0
    argument 1, 8
    argument 2, 16
    argument 3, 24
    launch 0, 1

    # Independent objective measurement.
    argument 0, 24
    argument 1, 72
    argument 2, 40
    argument 3, 80
    launch 24, 1

    download 80, host_loss, 8

    mov rax, [rip + host_loss]
    shr rax, 52
    and eax, 2047
    cmp eax, 2047
    je validation_rejected

    movsd xmm0, [rip + validation_loss]
    addsd xmm0, [rip + host_loss]
    movsd [rip + validation_loss], xmm0

    inc dword ptr [rip + validation_index]
    cmp dword ptr [rip + validation_index], 36
    jb validation_loop

    movsd xmm0, [rip + validation_loss]
    divsd xmm0, [rip + validation_count]
    movsd [rip + validation_loss], xmm0

    movq rax, xmm0
    shr rax, 52
    and eax, 2047
    cmp eax, 2047
    je validation_rejected

    lea rdi, [rip + validation_fmt]
    mov esi, [rip + validation_epoch]
    mov eax, 1
    call printf@PLT

    xor edi, edi
    call fflush@PLT

    jmp wave_select_best

validation_rejected:

    lea rdi, [rip + validation_error]
    call puts@PLT

    mov edi, 1
    call exit@PLT

.include "gpu/host/best-candidate.inc"
