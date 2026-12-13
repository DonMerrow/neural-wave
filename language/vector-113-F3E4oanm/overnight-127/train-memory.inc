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
buffers: .skip 144
arguments: .skip 48
host_inputs: .skip 3000
host_parameters: .skip 10288
host_history: .skip 192000
file_handle: .skip 8

.section .text
