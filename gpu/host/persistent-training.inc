.section .rodata

training_path: .asciz "gpu/datasets/train.bin"
initial_path: .asciz "baseline/041/initial-parameters.bin"
output_path: .asciz "gpu/training/parameters.bin"

epoch_fmt: .asciz "Epoch %d/1000 loss: %.17g\n"
training_done: .asciz "Completed 100000 GPU parameter updates."
nonfinite: .asciz "Training rejected: nonfinite loss."

hundred: .double 100.0

.section .bss
.align 8

training_records: .skip 4800
history_view: .skip 8
epoch_number: .skip 4
record_number: .skip 4
epoch_loss: .skip 8

.section .text

run_training:
    read_file training_path, training_records, 4800
    read_file initial_path, host_parameters, 10288

    # Allocate once for the entire training session.
    allocate 0, 16
    allocate 8, 10288
    allocate 16, 8288
    allocate 32, 34000
    allocate 40, 34000
    allocate 48, 10288
    allocate 56, 10288
    allocate 64, 4
    allocate 72, 32
    allocate 80, 8

    upload 8, host_parameters, 10288
    upload 16, edge_nodes, 8288

    # Forward history is a view into the extended history.
    mov rax, [rip + buffers + 32]
    add rax, 2000
    mov [rip + buffers + 24], rax

    jmp wave_restore
wave_restore_complete:
    cmp dword ptr [rip + regression_count], 3
    jae wave_early_stop
    cmp dword ptr [rip + epoch_number], 1
    jne validation_initial_complete
    mov dword ptr [rip + validation_epoch], 0
    lea rax, [rip + validation_initial_complete]
    mov [rip + validation_return], rax
    jmp wave_validation
validation_initial_complete:
    cmp dword ptr [rip + epoch_number], 1000
    ja wave_finish

epoch_loop:
    mov dword ptr [rip + record_number], 0
    mov qword ptr [rip + epoch_loss], 0

record_loop:
    # Load one 48-byte training record.
    mov eax, [rip + record_number]
    imul rax, rax, 48
    lea rsi, [rip + training_records]
    add rsi, rax

    lea rdi, [rip + host_inputs]
    mov ecx, 2
    rep movsq

    lea rdi, [rip + host_targets]
    mov ecx, 4
    rep movsq

    # Reconstruct the two initial history frames.
    mov rax, [rip + host_inputs]
    mov [rip + extended_history + 248], rax
    mov [rip + extended_history + 1248], rax

    mov rax, [rip + host_inputs + 8]
    mov [rip + extended_history + 744], rax
    mov [rip + extended_history + 1744], rax

    upload 0, host_inputs, 16
    upload 72, host_targets, 32
    upload 32, extended_history, 2000

    # Clear gradients and update status.
    mov rdi, [rip + buffers + 48]
    xor esi, esi
    mov edx, 10288
    call cuMemsetD8_v2@PLT
    check

    mov rdi, [rip + buffers + 64]
    xor esi, esi
    mov edx, 4
    call cuMemsetD8_v2@PLT
    check

    # Forward.
    argument 0, 0
    argument 1, 8
    argument 2, 16
    argument 3, 24
    launch 0, 1

    # Objective.
    argument 0, 24
    argument 1, 72
    argument 2, 40
    argument 3, 80
    launch 24, 1

    download 80, host_loss, 8

    # Reject NaN and infinity.
    mov rax, [rip + host_loss]
    shr rax, 52
    and eax, 2047
    cmp eax, 2047
    je loss_rejected

    movsd xmm0, [rip + epoch_loss]
    addsd xmm0, [rip + host_loss]
    movsd [rip + epoch_loss], xmm0

    # Backward.
    argument 0, 8
    argument 1, 16
    argument 2, 32
    argument 3, 40
    argument 4, 48
    launch 8, 1

    # Update.
    argument 0, 8
    argument 1, 48
    argument 2, 56
    argument 3, 64
    lea rax, [rip + learning_scale]
    mov [rip + arguments + 32], rax
    launch 16, 11

    download 64, host_error, 4
    cmp dword ptr [rip + host_error], 0
    jne reject_update

    # Swap active and candidate parameter pointers.
    mov rax, [rip + buffers + 8]
    mov rdx, [rip + buffers + 56]
    mov [rip + buffers + 8], rdx
    mov [rip + buffers + 56], rax

    inc dword ptr [rip + record_number]
    cmp dword ptr [rip + record_number], 100
    jb record_loop

    # Report mean epoch loss.
    movsd xmm0, [rip + epoch_loss]
    divsd xmm0, [rip + hundred]

    lea rdi, [rip + epoch_fmt]
    mov esi, [rip + epoch_number]
    mov eax, 1
    call printf@PLT

    xor edi, edi
    call fflush@PLT

    mov eax, [rip + epoch_number]
    mov [rip + validation_epoch], eax
    lea rax, [rip + validation_epoch_complete]
    mov [rip + validation_return], rax
    jmp wave_validation
validation_epoch_complete:
    jmp wave_checkpoint
wave_checkpoint_complete:
    cmp dword ptr [rip + regression_count], 3
    jae wave_early_stop
    inc dword ptr [rip + epoch_number]
    cmp dword ptr [rip + epoch_number], 1000
    jbe epoch_loop

    jmp wave_finish
wave_early_stop:
    download 8, host_parameters, 10288
    save_file output_path, host_parameters, 10288
    lea rdi, [rip + adaptive_stop]
    call puts@PLT
    jmp forward_complete

wave_finish:
    download 8, host_parameters, 10288
    save_file output_path, host_parameters, 10288

    lea rdi, [rip + training_done]
    call puts@PLT

    jmp forward_complete

loss_rejected:
    lea rdi, [rip + nonfinite]
    call puts@PLT
    mov eax, 1
    leave
    ret

reject_update:
    lea rdi, [rip + invalid_update]
    call puts@PLT
    mov eax, 1
    leave
    ret

io_fail:
    lea rdi, [rip + io_error]
    call puts@PLT
    mov eax, 1
    leave
    ret

.include "gpu/host/checkpoint.inc"

.include "gpu/host/validation.inc"

.include "gpu/host/adaptive.inc"
