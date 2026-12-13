.section .rodata

best_path: .asciz "gpu/training/best.bin"
best_temp: .asciz "gpu/training/best.tmp"

best_fmt:
    .asciz "Best candidate: epoch %d loss %.17g\n"

regression_fmt:
    .asciz "Validation regression: epoch %d loss %.17g\n"

.section .bss
.align 8

best_data: .skip 10336

.section .text

wave_select_best:

    lea rdi, [rip + best_path]
    xor esi, esi
    call access@PLT
    test eax, eax
    jne wave_save_best

    read_file best_path, best_data, 10336
    verify_state best_data

    movsd xmm0, [rip + validation_loss]
    ucomisd xmm0, [rip + best_data + 10288]
    jp validation_rejected
    ja wave_regression
    je wave_equal_loss

wave_save_best:
    mov dword ptr [rip + regression_count], 0

    download 8, best_data, 10288

    mov rax, [rip + validation_loss]
    mov [rip + best_data + 10288], rax

    mov eax, [rip + validation_epoch]
    mov [rip + best_data + 10296], eax
    mov dword ptr [rip + best_data + 10300], 0

    seal_state best_data
    save_file best_temp, best_data, 10336

    lea rdi, [rip + best_temp]
    lea rsi, [rip + best_path]
    call rename@PLT
    test eax, eax
    jne io_fail

    lea rdi, [rip + best_fmt]
    jmp wave_selection_report

wave_regression:

    lea rdi, [rip + regression_fmt]

wave_recovery_report:
    mov esi, [rip + validation_epoch]
    movsd xmm0, [rip + validation_loss]
    mov eax, 1
    call printf@PLT
    jmp wave_recover_best

wave_selection_report:

    mov esi, [rip + validation_epoch]
    movsd xmm0, [rip + validation_loss]
    mov eax, 1
    call printf@PLT

    xor edi, edi
    call fflush@PLT
    jmp wave_selection_complete

wave_equal_loss:
    mov dword ptr [rip + regression_count], 0
    jmp wave_selection_complete

wave_selection_complete:

    jmp qword ptr [rip + validation_return]

.include "gpu/host/recovery.inc"
