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
extended_history: .skip 198000
extended_adjoint: .skip 198000
host_gradient: .skip 10288
host_candidate: .skip 10288
host_error: .skip 4
host_targets: .skip 32
host_loss: .skip 8

.section .text
