.intel_syntax noprefix

.section .rodata
objective_path: .asciz "language/kernels/objective.cubin"
forward_path:  .asciz "language/kernels/forward.cubin"
backward_path: .asciz "language/kernels/backward.cubin"
update_path:   .asciz "language/kernels/update-adaptive.cubin"

objective_name: .asciz "wave_language_objective"
forward_name:  .asciz "wave_forward"
backward_name: .asciz "wave_backward"
update_name:   .asciz "wave_update"

success: .asciz "Neural Wave: all four GPU kernels loaded."
failure: .asciz "CUDA driver error: %d\n"
device_fmt: .asciz "Training GPU: %s\n"

.section .bss
.align 8
device:   .skip 4
gpu_name: .skip 256
.align 8
context:  .skip 8
modules:  .skip 64
functions: .skip 64

.section .text
.global main

.macro check
    test eax, eax
    jne fail
.endm

.macro load_kernel slot, path, name
    lea rdi, [rip + modules + \slot]
    lea rsi, [rip + \path]
    call cuModuleLoad@PLT
    check

    lea rdi, [rip + functions + \slot]
    mov rsi, [rip + modules + \slot]
    lea rdx, [rip + \name]
    call cuModuleGetFunction@PLT
    check
.endm

main:
    push rbp
    mov rbp, rsp

    xor edi, edi
    call cuInit@PLT
    check

    lea rdi, [rip + device]
    xor esi, esi
    call cuDeviceGet@PLT
    check

    lea rdi, [rip + gpu_name]
    mov esi, 256
    mov edx, [rip + device]
    call cuDeviceGetName@PLT
    check

    lea rdi, [rip + device_fmt]
    lea rsi, [rip + gpu_name]
    xor eax, eax
    call printf@PLT

    lea rdi, [rip + context]
    xor esi, esi
    mov edx, [rip + device]
    call cuCtxCreate_v2@PLT
    check


    load_kernel 0, forward_path, forward_name
    load_kernel 8, backward_path, backward_name
    load_kernel 16, update_path, update_name
    load_kernel 24, objective_path, objective_name
    load_kernel 32, projection_path, projection_name
    load_kernel 40, projection_backward_path, projection_backward_name
    load_kernel 48, projection_backward_path, adjoint_name
    load_kernel 56, projection_update_path, projection_update_name

    jmp run_language

.section .rodata

projection_path:
    .asciz "language/kernels/projection.cubin"
projection_name:
    .asciz "wave_projection"

projection_backward_path:
    .asciz "language/kernels/projection-backward.cubin"
projection_backward_name:
    .asciz "wave_projection_backward"
adjoint_name:
    .asciz "wave_language_adjoint"

projection_update_path:
    .asciz "language/kernels/projection-update.cubin"
projection_update_name:
    .asciz "wave_projection_update"

language_parameters_path:
    .asciz "language/tests/gradient-probe.bin"

language_candidate_path:
    .asciz "language/tests/language-candidate.bin"

loss_before_path:
    .asciz "language/tests/gradient-probe-loss.bin"

loss_after_path:
    .asciz "language/tests/loss-after.bin"

logits_path:
    .asciz "language/tests/logits.bin"

probabilities_path:
    .asciz "language/tests/probabilities.bin"

delta_path:
    .asciz "language/tests/delta.bin"

projection_gradient_path:
    .asciz "language/tests/projection-gradient.bin"

wave_gradient_path:
    .asciz "language/tests/wave-gradient.bin"

final_state_path:
    .asciz "language/tests/final-state.bin"

fixture:
    .ascii "Alice is awake."

.align 8
learning_scale:
    .double 1.0

.align 4
target_byte:
    .long 32

complete_message:
    .asciz "PASS: Complete native language update executed."

.section .text

.include "language/host/train-memory.inc"
.include "gpu/host/persistent-macros.inc"
.section .text

.macro launch_language slot, blocks, threads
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
    mov r8d, \threads
    mov r9d, 1

    call cuLaunchKernel@PLT
    add rsp, 48
    check

    call cuCtxSynchronize@PLT
    check
.endm

.macro scalar_argument index, source
    lea rax, [rip + \source]
    mov [rip + arguments + \index*8], rax
.endm

.macro copy_device destination, source, bytes
    mov rdi, [rip + buffers + \destination]
    mov rsi, [rip + buffers + \source]
    mov edx, \bytes
    call cuMemcpyDtoD_v2@PLT
    check
.endm

.macro predict
    argument 0, 0
    argument 1, 8
    argument 2, 16
    argument 3, 24
    launch_language 0, 1, 128

    argument 0, 24
    argument 1, 88
    argument 2, 96
    launch_language 32, 1, 256

    argument 0, 96
    argument 1, 104
    argument 2, 112
    argument 3, 80
    scalar_argument 4, target_byte
    launch_language 24, 1, 1
.endm

run_language:

    read_file language_parameters_path, language_parameters, 268336

    lea rdi, [rip + fixture]
    lea rsi, [rip + host_inputs]
    call wave_encode_context

    # Initialize both historical frames.

    lea rsi, [rip + host_inputs]
    lea rdi, [rip + extended_history]
    mov ecx, 125
    rep movsq

    lea rsi, [rip + host_inputs]
    lea rdi, [rip + extended_history + 1000]
    mov ecx, 125
    rep movsq

    # Allocate GPU buffers.

    allocate 0, 1000
    allocate 8, 10288
    allocate 16, 8288
    allocate 32, 34000
    allocate 40, 34000
    allocate 48, 10288
    allocate 56, 10288
    allocate 64, 4
    allocate 80, 8

    allocate 88, 258048
    allocate 96, 2048
    allocate 104, 2048
    allocate 112, 2048
    allocate 120, 258048
    allocate 128, 258048

    # Forward history is a view into extended history.

    mov rax, [rip + buffers + 32]
    add rax, 2000
    mov [rip + buffers + 24], rax

    upload 0, host_inputs, 1000
    upload 8, language_parameters, 10288
    upload 16, edge_nodes, 8288
    upload 32, extended_history, 34000
    upload 88, language_parameters+10288, 258048
    upload 64, host_error, 4

    predict
    download 80, host_loss, 8
    save_file loss_before_path, host_loss, 8
    mov rdi, [rip + context]
    call cuCtxDestroy_v2@PLT
    check
    xor eax, eax
    leave
    ret
update_rejected:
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

fail:
    mov esi, eax
    lea rdi, [rip + failure]
    xor eax, eax
    call printf@PLT
    mov eax, 1
    leave
    ret


.section .bss
.align 8
language_parameters: .skip 268336
language_candidate: .skip 268336
host_logits: .skip 2048
host_probabilities: .skip 2048
host_delta: .skip 2048
host_projection_gradient: .skip 258048

.section .note.GNU-stack,"",@progbits
