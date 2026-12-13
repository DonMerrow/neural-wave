.macro download slot, destination, bytes
    lea rdi, [rip + \destination]
    mov rsi, [rip + buffers + \slot]
    mov edx, \bytes
    call cuMemcpyDtoH_v2@PLT
    check
.endm

.macro argument index, slot
    lea rax, [rip + buffers + \slot]
    mov [rip + arguments + \index*8], rax
.endm

.macro launch slot, blocks
    sub rsp, 48
    mov qword ptr [rsp], 1
    mov qword ptr [rsp+8], 0
    mov qword ptr [rsp+16], 0
    lea rax, [rip + arguments]
    mov [rsp+24], rax
    mov qword ptr [rsp+32], 0

    mov rdi, [rip + functions + \slot]
    mov esi, \blocks
    mov edx, 1
    mov ecx, 1
    mov r8d, 128
    mov r9d, 1

    call cuLaunchKernel@PLT
    add rsp, 48
    check
    call cuCtxSynchronize@PLT
    check
.endm

.macro save_file path, source, bytes
    lea rdi, [rip + \path]
    lea rsi, [rip + write_mode]
    call fopen@PLT
    test rax, rax
    jz io_fail
    mov [rip + file_handle], rax

    lea rdi, [rip + \source]
    mov esi, 1
    mov edx, \bytes
    mov rcx, rax
    call fwrite@PLT
    cmp rax, \bytes
    jne io_fail

    mov rdi, [rip + file_handle]
    call fclose@PLT
    test eax, eax
    jne io_fail
.endm

.section .rodata
targets_path: .asciz "learning/040/targets.bin"
loss_path: .asciz "gpu/tests/gpu-loss.bin"
gpu_adjoint_path: .asciz "gpu/tests/gpu-adjoint.bin"
adjoint_path: .asciz "gpu/tests/objective-adjoint.bin"
gradient_path: .asciz "gpu/tests/gpu-gradient.bin"
candidate_path: .asciz "gpu/tests/gpu-candidate.bin"
learning_success: .asciz "GPU backward and update completed."
invalid_update: .asciz "Invalid update rejected."

.section .bss
.align 8
extended_history: .skip 34000
extended_adjoint: .skip 34000
host_gradient: .skip 10288
host_candidate: .skip 10288
host_error: .skip 4
host_targets: .skip 32
host_loss: .skip 8

.section .text
run_learning:
    # Reconstruct the original 34-frame layout.
    mov rax, [rip + host_inputs]
    mov [rip + extended_history + 248], rax
    mov [rip + extended_history + 1248], rax

    mov rax, [rip + host_inputs + 8]
    mov [rip + extended_history + 744], rax
    mov [rip + extended_history + 1744], rax

    lea rsi, [rip + host_history]
    lea rdi, [rip + extended_history + 2000]
    mov ecx, 4000
    rep movsq

    read_file targets_path, host_targets, 32

    allocate 32, 34000
    allocate 40, 34000
    allocate 48, 10288
    allocate 56, 10288
    allocate 64, 4
    allocate 72, 32
    allocate 80, 8

    upload 32, extended_history, 34000
    upload 48, host_gradient, 10288
    upload 64, host_error, 4
    upload 72, host_targets, 32

    argument 0, 24
    argument 1, 72
    argument 2, 40
    argument 3, 80
    launch 24, 1

    download 80, host_loss, 8
    save_file loss_path, host_loss, 8
    download 40, extended_adjoint, 34000
    save_file gpu_adjoint_path, extended_adjoint+2000, 32000

    # Backward propagation
    argument 0, 8
    argument 1, 16
    argument 2, 32
    argument 3, 40
    argument 4, 48

    launch 8, 1

    download 48, host_gradient, 10288
    save_file gradient_path, host_gradient, 10288

    # Parameter update
    argument 0, 8
    argument 1, 48
    argument 2, 56
    argument 3, 64

    launch 16, 11

    download 64, host_error, 4
    cmp dword ptr [rip + host_error], 0
    jne reject_update

    download 56, host_candidate, 10288
    save_file candidate_path, host_candidate, 10288

    lea rdi, [rip + learning_success]
    call puts@PLT

    jmp learning_complete

reject_update:
    lea rdi, [rip + invalid_update]
    call puts@PLT
    mov eax, 1
    leave
    ret
