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

    load 0,forward_path,forward_name
    load 8,backward_path,backward_name
    load 16,objective_path,objective_name

    lea rsi,[rip+original]
    lea rdi,[rip+parameters]
    mov ecx,1286
    rep movsq

    // Deterministic nonzero displacement on all axes.

    lea rdi,[rip+inputs]
    xor ecx,ecx

INPUT_LOOP:
    movabs rax,0x3fc0000000000000
    test ecx,1
    jz INPUT_STORE
    btc rax,63

INPUT_STORE:
    mov [rdi+rcx*8],rax
    inc ecx
    cmp ecx,375
    jb INPUT_LOOP

    allocate 0,3000
    allocate 8,10288
    allocate 16,8288
    allocate 24,74592
    allocate 32,198000
    allocate 40,198000
    allocate 48,10288
    allocate 56,8

    upload 0,inputs,3000
    upload 16,edge_nodes,8288
    upload 24,coupling,74592

    mov rax,[rip+buffers+32]
    add rax,6000
    mov [rip+forward_history],rax

    // Populate both initialization frames.

    upload 32,inputs,3000

    mov rdi,[rip+buffers+32]
    add rdi,3000
    lea rsi,[rip+inputs]
    mov edx,3000
    call cuMemcpyHtoD_v2@PLT
    check

    evaluate

    // Clear parameter gradient buffer.

    mov rdi,[rip+buffers+48]
    xor esi,esi
    mov edx,10288
    call cuMemsetD8_v2@PLT
    check

    arg 0,8
    arg 1,16
    arg 2,24
    arg 3,32
    arg 4,40
    arg 5,48

    launch 8,128

    lea rdi,[rip+gradient]
    mov rsi,[rip+buffers+48]
    mov edx,10288
    call cuMemcpyDtoH_v2@PLT
    check

    mov qword ptr [rip+index_pos],0

INDEX_LOOP:

    mov rax,[rip+index_pos]
    lea rdx,[rip+indices]
    mov eax,[rdx+rax*4]
    mov [rip+parameter_index],rax

    mov qword ptr [rip+epsilon_pos],0

EPSILON_LOOP:

    mov rax,[rip+parameter_index]
    lea rdx,[rip+original]
    movsd xmm0,[rdx+rax*8]

    mov rcx,[rip+epsilon_pos]
    lea rdx,[rip+epsilons]
    addsd xmm0,[rdx+rcx*8]

    lea rdx,[rip+parameters]
    movsd [rdx+rax*8],xmm0

    evaluate

    movsd xmm0,[rip+loss]
    movsd [rip+plus_loss],xmm0

    mov rax,[rip+parameter_index]
    lea rdx,[rip+original]
    movsd xmm0,[rdx+rax*8]

    mov rcx,[rip+epsilon_pos]
    lea rdx,[rip+epsilons]
    subsd xmm0,[rdx+rcx*8]

    lea rdx,[rip+parameters]
    movsd [rdx+rax*8],xmm0

    evaluate

    movsd xmm0,[rip+loss]
    movsd [rip+minus_loss],xmm0

    // Restore original parameter.

    mov rax,[rip+parameter_index]
    lea rdx,[rip+original]
    movsd xmm0,[rdx+rax*8]
    lea rdx,[rip+parameters]
    movsd [rdx+rax*8],xmm0

    // Numerical central difference.

    mov rcx,[rip+epsilon_pos]
    lea rdx,[rip+epsilons]
    movsd xmm0,[rdx+rcx*8]

    movsd xmm2,[rip+plus_loss]
    subsd xmm2,[rip+minus_loss]

    movapd xmm4,xmm0
    mulsd xmm4,[rip+two]
    divsd xmm2,xmm4

    lea rdx,[rip+gradient]
    movsd xmm1,[rdx+rax*8]

    // Absolute gradient difference.

    movapd xmm3,xmm1
    subsd xmm3,xmm2

    movabs rdx,0x7fffffffffffffff
    movq xmm5,rdx

    andpd xmm3,xmm5

    movapd xmm4,xmm1
    andpd xmm4,xmm5

    movapd xmm6,xmm2
    andpd xmm6,xmm5

    maxsd xmm4,xmm6

    mulsd xmm4,[rip+relative_tol]
    addsd xmm4,[rip+absolute_tol]

    // Reject nonfinite analytical or numerical values.

    movq rdx,xmm1
    shr rdx,52
    and edx,2047
    cmp edx,2047
    je BAD

    movq rdx,xmm2
    shr rdx,52
    and edx,2047
    cmp edx,2047
    je BAD

    ucomisd xmm3,xmm4
    jp BAD
    ja BAD

    xor edx,edx
    jmp PRINT

BAD:
    inc qword ptr [rip+failures]
    mov edx,1

PRINT:
    lea rdi,[rip+result_fmt]
    mov esi,[rip+parameter_index]
    mov eax,4
    call printf@PLT

    inc qword ptr [rip+epsilon_pos]
    cmp qword ptr [rip+epsilon_pos],2
    jb EPSILON_LOOP

    inc qword ptr [rip+index_pos]
    cmp qword ptr [rip+index_pos],16
    jb INDEX_LOOP

    mov rdi,[rip+context]
    call cuCtxDestroy_v2@PLT
    check

    xor eax,eax
    cmp qword ptr [rip+failures],0
    setne al

    leave
    ret

fail:
    mov esi,eax
    lea rdi,[rip+error_fmt]
    xor eax,eax
    call printf@PLT
    mov eax,2
    leave
    ret

.section .note.GNU-stack,"",@progbits
