.macro allocate slot, bytes
    lea rdi, [rip + buffers + \slot]
    mov esi, \bytes
    call cuMemAlloc_v2@PLT
    check
.endm

.macro upload slot, source, bytes
    mov rdi, [rip + buffers + \slot]
    lea rsi, [rip + \source]
    mov edx, \bytes
    call cuMemcpyHtoD_v2@PLT
    check
.endm

.macro read_file path, destination, bytes
    lea rdi, [rip + \path]
    lea rsi, [rip + read_mode]
    call fopen@PLT
    test rax, rax
    jz io_fail
    mov [rip + file_handle], rax

    lea rdi, [rip + \destination]
    mov esi, 1
    mov edx, \bytes
    mov rcx, rax
    call fread@PLT
    cmp rax, \bytes
    jne io_fail

    mov rdi, [rip + file_handle]
    call fclose@PLT
.endm

.section .rodata
read_mode: .asciz "rb"
write_mode: .asciz "wb"
input_path: .asciz "learning/040/inputs.bin"
parameter_path: .asciz "learning/040/initial-parameters.bin"
history_path: .asciz "gpu/tests/forward-history.bin"
forward_success: .asciz "GPU forward pass completed: 4000 FP64 values."
io_error: .asciz "Reference file I/O failed."

.align 8
.include "learning/028/topology.inc"

.section .bss
.align 8
buffers: .skip 72
arguments: .skip 40
host_inputs: .skip 16
host_parameters: .skip 10288
host_history: .skip 32000
file_handle: .skip 8

.section .text
run_forward:
    read_file input_path, host_inputs, 16
    read_file parameter_path, host_parameters, 10288

    allocate 0, 16
    allocate 8, 10288
    allocate 16, 8288
    allocate 24, 32000

    upload 0, host_inputs, 16
    upload 8, host_parameters, 10288
    upload 16, edge_nodes, 8288

    lea rax, [rip + buffers]
    mov [rip + arguments], rax
    lea rax, [rip + buffers + 8]
    mov [rip + arguments + 8], rax
    lea rax, [rip + buffers + 16]
    mov [rip + arguments + 16], rax
    lea rax, [rip + buffers + 24]
    mov [rip + arguments + 24], rax

    sub rsp, 48

    mov qword ptr [rsp], 1
    mov qword ptr [rsp+8], 0
    mov qword ptr [rsp+16], 0

    lea rax, [rip + arguments]
    mov [rsp+24], rax
    mov qword ptr [rsp+32], 0

    mov rdi, [rip + functions]
    mov esi, 1
    mov edx, 1
    mov ecx, 1
    mov r8d, 128
    mov r9d, 1

    call cuLaunchKernel@PLT
    add rsp, 48
    check

    call cuCtxSynchronize@PLT
    check

    lea rdi, [rip + host_history]
    mov rsi, [rip + buffers + 24]
    mov edx, 32000
    call cuMemcpyDtoH_v2@PLT
    check

    lea rdi, [rip + history_path]
    lea rsi, [rip + write_mode]
    call fopen@PLT
    test rax, rax
    jz io_fail
    mov [rip + file_handle], rax

    lea rdi, [rip + host_history]
    mov esi, 1
    mov edx, 32000
    mov rcx, rax
    call fwrite@PLT
    cmp rax, 32000
    jne io_fail

    mov rdi, [rip + file_handle]
    call fclose@PLT
    test eax, eax
    jne io_fail

    jmp run_learning
learning_complete:
    mov rdi, [rip + buffers + 24]
    call cuMemFree_v2@PLT
    check
    mov rdi, [rip + buffers + 16]
    call cuMemFree_v2@PLT
    check
    mov rdi, [rip + buffers + 8]
    call cuMemFree_v2@PLT
    check
    mov rdi, [rip + buffers]
    call cuMemFree_v2@PLT
    check

    lea rdi, [rip + forward_success]
    call puts@PLT

    jmp forward_complete

io_fail:
    lea rdi, [rip + io_error]
    call puts@PLT
    mov eax, 1
    leave
    ret
