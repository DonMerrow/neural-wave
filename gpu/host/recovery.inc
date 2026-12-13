.section .rodata

recovery_fmt:
    .asciz "Recovery: restored epoch %d with validation loss %.17g\n"

.section .text

wave_recover_best:
    inc dword ptr [rip + regression_count]
    movsd xmm0, [rip + learning_scale]
    mulsd xmm0, [rip + adaptive_half]
    movsd [rip + learning_scale], xmm0

    upload 8, best_data, 10288

    lea rdi, [rip + recovery_fmt]
    mov esi, [rip + best_data + 10296]
    movsd xmm0, [rip + best_data + 10288]
    mov eax, 1
    call printf@PLT

    xor edi, edi
    call fflush@PLT

    lea rdi, [rip + adaptive_fmt]
    movsd xmm0, [rip + learning_scale]
    mov esi, [rip + regression_count]
    mov eax, 1
    call printf@PLT
    xor edi, edi
    call fflush@PLT
    jmp wave_selection_complete
