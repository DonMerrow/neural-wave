.intel_syntax noprefix

.section .rodata
objective_path: .asciz "gpu/kernels/objective.cubin"
forward_path:  .asciz "gpu/kernels/forward.cubin"
backward_path: .asciz "gpu/kernels/backward.cubin"
update_path:   .asciz "gpu/kernels/update-adaptive.cubin"

objective_name: .asciz "wave_objective"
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
modules:  .skip 32
functions: .skip 32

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

    jmp run_training
forward_complete:
    lea rdi, [rip + success]
    call puts@PLT

    mov rdi, [rip + modules + 24]
    call cuModuleUnload@PLT
    check
    mov rdi, [rip + modules + 16]
    call cuModuleUnload@PLT
    check

    mov rdi, [rip + modules + 8]
    call cuModuleUnload@PLT
    check

    mov rdi, [rip + modules]
    call cuModuleUnload@PLT
    check

    mov rdi, [rip + context]
    call cuCtxDestroy_v2@PLT
    check

    xor eax, eax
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

.include "gpu/host/persistent-memory.inc"
.include "gpu/host/persistent-macros.inc"
.include "gpu/host/integrity.inc"
.include "gpu/host/persistent-training.inc"
.section .note.GNU-stack,"",@progbits
