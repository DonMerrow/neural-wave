.intel_syntax noprefix

.section .rodata

kernel_path:
    .asciz "language/vector-113-F3E4oanm/temporal-119/corrected.cubin"
kernel_name:
    .asciz "wave_vector_forward"

error_fmt:
    .asciz "CUDA driver error: %d\n"
io_error:
    .asciz "History write failed."

write_mode:
    .asciz "wb"

path_fmt:
    .asciz "language/vector-113-F3E4oanm/temporal-119/corrected-%d.bin"

.align 8
timesteps:
    .double 1.0, 0.75, 0.5, 0.25, 0.125, 0.0625

.align 8
parameters:
    .incbin "language/reversal-107-gj2ii7Um/start.bin",0,10288

.align 8
coupling:
    .incbin "language/vector-113-F3E4oanm/coupling.bin"

.align 8
.include "learning/028/topology.inc"

.section .bss
.align 8

device:       .skip 8
context:      .skip 8
module:       .skip 8
function:     .skip 8
buffers:      .skip 40
arguments:    .skip 48
host_inputs:  .skip 3000
host_history: .skip 288000
output_path:  .skip 256
file_handle:  .skip 8
run_index:    .skip 8

.section .text
.global main

.macro check
    test eax,eax
    jne fail
.endm

.macro allocate slot,bytes
    lea rdi,[rip+buffers+\slot]
    mov esi,\bytes
    call cuMemAlloc_v2@PLT
    check
.endm

.macro upload slot,source,bytes
    mov rdi,[rip+buffers+\slot]
    lea rsi,[rip+\source]
    mov edx,\bytes
    call cuMemcpyHtoD_v2@PLT
    check
.endm

main:
    push rbp
    mov rbp,rsp

    xor edi,edi
    call cuInit@PLT
    check

    lea rdi,[rip+device]
    xor esi,esi
    call cuDeviceGet@PLT
    check

    lea rdi,[rip+context]
    xor esi,esi
    mov edx,[rip+device]
    call cuCtxCreate_v2@PLT
    check

    lea rdi,[rip+module]
    lea rsi,[rip+kernel_path]
    call cuModuleLoad@PLT
    check

    lea rdi,[rip+function]
    mov rsi,[rip+module]
    lea rdx,[rip+kernel_name]
    call cuModuleGetFunction@PLT
    check

    // Central neuron: X displacement = 0.125.
    // Y and Z initially zero.

    lea rax,[rip+host_inputs]
    movabs rdx,0x3fc0000000000000
    mov [rax+1488],rdx

    allocate 0,3000
    allocate 8,10288
    allocate 16,8288
    allocate 24,74592
    allocate 32,288000

    upload 0,host_inputs,3000
    upload 8,parameters,10288
    upload 16,edge_nodes,8288
    upload 24,coupling,74592

    lea rax,[rip+buffers]
    lea rdx,[rip+arguments]
    xor ecx,ecx

argument_loop:
    lea rsi,[rax+rcx*8]
    mov [rdx+rcx*8],rsi
    inc ecx
    cmp ecx,5
    jb argument_loop

    mov qword ptr [rip+run_index],0

experiment_loop:
    mov rax,[rip+run_index]
    lea rdx,[rip+timesteps]
    lea rax,[rdx+rax*8]
    mov [rip+arguments+40],rax

    sub rsp,48

    mov qword ptr [rsp],1
    mov qword ptr [rsp+8],0
    mov qword ptr [rsp+16],0

    lea rax,[rip+arguments]
    mov [rsp+24],rax
    mov qword ptr [rsp+32],0

    mov rdi,[rip+function]
    mov esi,1
    mov edx,1
    mov ecx,1
    mov r8d,128
    mov r9d,1

    call cuLaunchKernel@PLT
    add rsp,48
    check

    call cuCtxSynchronize@PLT
    check

    lea rdi,[rip+host_history]
    mov rsi,[rip+buffers+32]
    mov edx,288000
    call cuMemcpyDtoH_v2@PLT
    check

    lea rdi,[rip+output_path]
    mov esi,256
    lea rdx,[rip+path_fmt]
    mov ecx,[rip+run_index]
    xor eax,eax
    call snprintf@PLT

    lea rdi,[rip+output_path]
    lea rsi,[rip+write_mode]
    call fopen@PLT
    test rax,rax
    jz io_fail

    mov [rip+file_handle],rax
    lea rdi,[rip+host_history]
    mov esi,1
    mov edx,288000
    mov rcx,rax
    call fwrite@PLT

    cmp rax,288000
    jne io_fail

    mov rdi,[rip+file_handle]
    call fclose@PLT
    test eax,eax
    jne io_fail

    inc qword ptr [rip+run_index]
    cmp qword ptr [rip+run_index],6
    jb experiment_loop

    mov rdi,[rip+context]
    call cuCtxDestroy_v2@PLT
    check

    xor eax,eax
    leave
    ret

fail:
    mov esi,eax
    lea rdi,[rip+error_fmt]
    xor eax,eax
    call printf@PLT
    mov eax,1
    leave
    ret

io_fail:
    lea rdi,[rip+io_error]
    call puts@PLT
    mov eax,1
    leave
    ret

.section .note.GNU-stack,"",@progbits
