.section .rodata
checkpoint_path: .asciz "gpu/training/checkpoint.bin"
checkpoint_temp: .asciz "gpu/training/checkpoint.tmp"
pause_path: .asciz "gpu/training/pause.request"
paused_message: .asciz "Wave paused: checkpoint saved."
resumed_message: .asciz "Wave resumed from checkpoint."

.section .bss
.align 8
checkpoint_data: .skip 10336

.section .text

wave_restore:
    lea rdi, [rip + checkpoint_path]
    xor esi, esi
    call access@PLT
    test eax, eax
    jne wave_fresh

    read_file checkpoint_path, checkpoint_data, 10336
    verify_state checkpoint_data

    mov eax, [rip + checkpoint_data + 10288]
    cmp eax, 1
    jb io_fail
    cmp eax, 1000
    ja io_fail

    inc eax
    mov [rip + epoch_number], eax

    upload 8, checkpoint_data, 10288
    mov eax, [rip + checkpoint_data + 10292]
    cmp eax, 3
    ja io_fail
    mov [rip + regression_count], eax
    movsd xmm0, [rip + checkpoint_data + 10296]
    xorpd xmm1, xmm1
    ucomisd xmm0, xmm1
    jbe io_fail
    movabs rax, 0x3ff0000000000000
    movq xmm1, rax
    ucomisd xmm0, xmm1
    ja io_fail
    movsd [rip + learning_scale], xmm0

    lea rdi, [rip + resumed_message]
    call puts@PLT
    jmp wave_restore_complete

wave_fresh:
    mov dword ptr [rip + epoch_number], 1
    jmp wave_restore_complete

wave_checkpoint:
    download 8, checkpoint_data, 10288

    mov eax, [rip + epoch_number]
    mov [rip + checkpoint_data + 10288], eax

    mov eax, [rip + regression_count]
    mov [rip + checkpoint_data + 10292], eax
    mov rax, [rip + learning_scale]
    mov [rip + checkpoint_data + 10296], rax
    seal_state checkpoint_data
    save_file checkpoint_temp, checkpoint_data, 10336

    lea rdi, [rip + checkpoint_temp]
    lea rsi, [rip + checkpoint_path]
    call rename@PLT
    test eax, eax
    jne io_fail

    lea rdi, [rip + pause_path]
    xor esi, esi
    call access@PLT
    test eax, eax
    jne wave_checkpoint_complete

    lea rdi, [rip + paused_message]
    call puts@PLT

    mov edi, 75
    call exit@PLT
