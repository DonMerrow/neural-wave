.intel_syntax noprefix

.section .rodata

forward_path:
    .asciz "language/vector-113-F3E4oanm/training-120/forward.cubin"
backward_path:
    .asciz "language/vector-113-F3E4oanm/training-120/backward.cubin"
objective_path:
    .asciz "language/vector-113-F3E4oanm/training-120/gradient-objective.cubin"

forward_name: .asciz "wave_vector_forward"
backward_name: .asciz "wave_vector_backward"
objective_name: .asciz "wave_gradient_objective"

error_fmt: .asciz "CUDA error: %d\n"
result_fmt: .asciz "%d %.12e %.12e %.12e %.12e %d\n"

.align 8
dt: .double 0.5
two: .double 2.0
absolute_tol: .double 0.00000001
relative_tol: .double 0.0001

epsilons:
    .double 0.00001, 0.000001

indices:
    .long 0, 31, 62, 93, 124
    .long 125, 250, 500, 750, 1000, 1160
    .long 1161, 1192, 1223, 1254, 1285

.align 8
original:
    .incbin "language/vector-113-F3E4oanm/training-120/expanded.bin",0,10288

coupling:
    .incbin "language/vector-113-F3E4oanm/coupling.bin"

.align 8
.include "learning/028/topology.inc"

.section .bss
.align 8

device: .skip 8
context: .skip 8
modules: .skip 24
functions: .skip 24
buffers: .skip 64
arguments: .skip 48

inputs: .skip 3000
parameters: .skip 10288
gradient: .skip 10288

forward_history: .skip 8
loss: .skip 8
plus_loss: .skip 8
minus_loss: .skip 8

index_pos: .skip 8
epsilon_pos: .skip 8
parameter_index: .skip 8
failures: .skip 8

.section .text
.global main

.macro check
    test eax,eax
    jne fail
.endm

.macro load slot,path,name
    lea rdi,[rip+modules+\slot]
    lea rsi,[rip+\path]
    call cuModuleLoad@PLT
    check

    lea rdi,[rip+functions+\slot]
    mov rsi,[rip+modules+\slot]
    lea rdx,[rip+\name]
    call cuModuleGetFunction@PLT
    check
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

.macro arg index,slot
    lea rax,[rip+buffers+\slot]
    mov [rip+arguments+\index*8],rax
.endm

.macro launch slot,threads
    sub rsp,48
    mov qword ptr [rsp],1
    mov qword ptr [rsp+8],0
    mov qword ptr [rsp+16],0
    lea rax,[rip+arguments]
    mov [rsp+24],rax
    mov qword ptr [rsp+32],0

    mov rdi,[rip+functions+\slot]
    mov esi,1
    mov edx,1
    mov ecx,1
    mov r8d,\threads
    mov r9d,1

    call cuLaunchKernel@PLT
    add rsp,48
    check

    call cuCtxSynchronize@PLT
    check
.endm

.macro evaluate
    upload 8,parameters,10288

    arg 0,0
    arg 1,8
    arg 2,16
    arg 3,24

    lea rax,[rip+forward_history]
    mov [rip+arguments+32],rax

    lea rax,[rip+dt]
    mov [rip+arguments+40],rax

    launch 0,128

    arg 0,32
    arg 1,40
    arg 2,56

    launch 16,1

    lea rdi,[rip+loss]
    mov rsi,[rip+buffers+56]
    mov edx,8
    call cuMemcpyDtoH_v2@PLT
    check
.endm


.section .rodata

projection_path:
    .asciz "language/vector-113-F3E4oanm/training-120/projection.cubin"
projection_backward_path:
    .asciz "language/vector-113-F3E4oanm/training-120/projection-backward.cubin"

projection_name: .asciz "wave_projection"
projection_backward_name: .asciz "wave_projection_backward"
adjoint_name: .asciz "wave_language_adjoint"

projection_weights:
    .incbin "language/vector-113-F3E4oanm/training-120/expanded.bin",10288,770048

state_file: .asciz "language/vector-113-F3E4oanm/training-120/test-state.bin"
logits_file: .asciz "language/vector-113-F3E4oanm/training-120/test-logits.bin"
gradient_file: .asciz "language/vector-113-F3E4oanm/training-120/test-projection-gradient.bin"
adjoint_file: .asciz "language/vector-113-F3E4oanm/training-120/test-adjoint.bin"

write_mode: .asciz "wb"
io_fmt: .asciz "Projection verification file I/O failed."

.section .bss
.align 8

test_history: .skip 198000
test_logits: .skip 2048
test_gradient: .skip 770048
test_adjoint: .skip 198000

.section .text

.macro launch_grid slot,blocks,threads
    sub rsp,48
    mov qword ptr [rsp],1
    mov qword ptr [rsp+8],0
    mov qword ptr [rsp+16],0
    lea rax,[rip+arguments]
    mov [rsp+24],rax
    mov qword ptr [rsp+32],0

    mov rdi,[rip+functions+\slot]
    mov esi,\blocks
    mov edx,1
    mov ecx,1
    mov r8d,\threads
    mov r9d,1

    call cuLaunchKernel@PLT
    add rsp,48
    check

    call cuCtxSynchronize@PLT
    check
.endm

.macro download slot,destination,bytes
    lea rdi,[rip+\destination]
    mov rsi,[rip+buffers+\slot]
    mov edx,\bytes
    call cuMemcpyDtoH_v2@PLT
    check
.endm

.macro save path,source,bytes
    lea rdi,[rip+\path]
    lea rsi,[rip+write_mode]
    call fopen@PLT
    test rax,rax
    jz io_fail

    mov rbx,rax
    lea rdi,[rip+\source]
    mov esi,1
    mov edx,\bytes
    mov rcx,rbx
    call fwrite@PLT

    cmp rax,\bytes
    jne io_fail

    mov rdi,rbx
    call fclose@PLT
    test eax,eax
    jne io_fail
.endm

main:
    push rbp
    mov rbp,rsp
    push rbx
    sub rsp,8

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

    load 0,projection_path,projection_name
    load 8,projection_backward_path,projection_backward_name

    lea rdi,[rip+functions+16]
    mov rsi,[rip+modules+8]
    lea rdx,[rip+adjoint_name]
    call cuModuleGetFunction@PLT
    check

    allocate 0,198000
    allocate 8,770048
    allocate 16,2048
    allocate 24,770048
    allocate 32,198000

    // Deterministic spatial test fixture.

    lea rdi,[rip+test_history+195000]
    xor ecx,ecx

STATE_LOOP:
    mov eax,ecx
    and eax,31
    sub eax,16

    cvtsi2sd xmm0,eax
    movabs rax,0x3f80000000000000
    movq xmm1,rax
    mulsd xmm0,xmm1

    movsd [rdi+rcx*8],xmm0

    inc ecx
    cmp ecx,375
    jb STATE_LOOP

    upload 0,test_history,198000
    upload 8,projection_weights,770048

    // Projection expects history without initialization frames.

    mov rax,[rip+buffers]
    add rax,6000
    mov [rip+forward_history],rax

    lea rax,[rip+forward_history]
    mov [rip+arguments],rax
    arg 1,8
    arg 2,16

    launch_grid 0,1,256

    // For L = 0.5 * sum(logits^2), delta equals logits.

    lea rax,[rip+forward_history]
    mov [rip+arguments],rax
    arg 1,16
    arg 2,24

    launch_grid 8,256,384

    arg 0,8
    arg 1,16
    arg 2,32

    launch_grid 16,1,384

    download 16,test_logits,2048
    download 24,test_gradient,770048
    download 32,test_adjoint,198000

    save state_file,test_history+195000,3000
    save logits_file,test_logits,2048
    save gradient_file,test_gradient,770048
    save adjoint_file,test_adjoint,198000

    mov rdi,[rip+context]
    call cuCtxDestroy_v2@PLT
    check

    xor eax,eax
    jmp finish

io_fail:
    lea rdi,[rip+io_fmt]
    call puts@PLT
    mov eax,3
    jmp finish

fail:
    mov esi,eax
    lea rdi,[rip+error_fmt]
    xor eax,eax
    call printf@PLT
    mov eax,2

finish:
    add rsp,8
    pop rbx
    leave
    ret

.section .note.GNU-stack,"",@progbits
