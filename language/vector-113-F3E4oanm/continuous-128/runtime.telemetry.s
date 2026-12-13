.intel_syntax noprefix

.section .rodata
objective_path: .asciz "language/vector-113-F3E4oanm/continuous-128/objective.cubin"
forward_path:  .asciz "language/vector-113-F3E4oanm/continuous-128/forward.cubin"
backward_path: .asciz "language/vector-113-F3E4oanm/continuous-128/backward.cubin"
update_path:   .asciz "language/vector-113-F3E4oanm/continuous-128/update.cubin"

objective_name: .asciz "wave_language_objective"
forward_name:  .asciz "wave_vector_forward"
backward_name: .asciz "wave_vector_backward"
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
    .asciz "language/vector-113-F3E4oanm/continuous-128/projection.cubin"
projection_name:
    .asciz "wave_projection"

projection_backward_path:
    .asciz "language/vector-113-F3E4oanm/continuous-128/projection-backward.cubin"
projection_backward_name:
    .asciz "wave_projection_backward"
adjoint_name:
    .asciz "wave_language_adjoint"

projection_update_path:
    .asciz "language/vector-113-F3E4oanm/continuous-128/projection-update.cubin"
projection_update_name:
    .asciz "wave_projection_update"

language_parameters_path:
    .asciz "language/vector-113-F3E4oanm/continuous-128/expanded.bin"

language_candidate_path:
    .asciz "language/tests/language-candidate.bin"

loss_before_path:
    .asciz "language/tests/loss-before.bin"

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
.pushsection .data
.align 8
learning_scale:
    .double 0.0625
.popsection

.align 4
.section .data
target_byte:
    .long 32
.section .rodata

complete_message:
    .asciz "PASS: Complete native language update executed."

.section .text

.include "language/vector-113-F3E4oanm/continuous-128/train-memory.inc"
.include "language/vector-113-F3E4oanm/continuous-128/persistent-macros.inc"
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
    argument 3, 136
    argument 4, 24
    scalar_argument 5, geometric_timestep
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

.section .rodata
count_path: .asciz "language/training/continuous/count.bin"
scale_path: .asciz "language/training/continuous/scale.bin"
train_data_path: .asciz "language/vector-113-F3E4oanm/continuous-128/train.bin"
validation_data_path: .asciz "language/vector-113-F3E4oanm/continuous-128/validation.bin"
pilot_candidate_path: .asciz "language/vector-113-F3E4oanm/continuous-128/candidate.bin"
validation_fmt: .asciz "Validation loss: %.12f\n"
training_fmt: .asciz "Training loss: %.12f\n"
progress_fmt: .asciz "Training updates: %lu / %lu\n"
validation_progress_fmt: .asciz "Validation records: %lu / %lu\n"
.section .bss
.align 8
train_data: .skip 160000
validation_data: .skip 187120
record_index: .skip 8
record_count: .skip 8
loss_sum: .skip 8
record_pointer: .skip 8
.section .text
run_language:

    read_file language_parameters_path, language_parameters, 780336

    lea rdi, [rip + fixture]
    lea rsi, [rip + host_inputs]
    call wave_encode_vector

    # Initialize both historical frames.

    lea rsi, [rip + host_inputs]
    lea rdi, [rip + extended_history]
    mov ecx, 375
    rep movsq

    lea rsi, [rip + host_inputs]
    lea rdi, [rip + extended_history + 3000]
    mov ecx, 375
    rep movsq

    # Allocate GPU buffers.

    allocate 0, 3000
    allocate 8, 10288
    allocate 16, 8288
    allocate 32, 198000
    allocate 40, 198000
    allocate 48, 10288
    allocate 56, 10288
    allocate 64, 4
    allocate 80, 8

    allocate 88, 770048
    allocate 96, 2048
    allocate 104, 2048
    allocate 112, 2048
    allocate 120, 770048
    allocate 128, 770048
    allocate 136, 74592

    # Forward history is a view into extended history.

    mov rax, [rip + buffers + 32]
    add rax, 6000
    mov [rip + buffers + 24], rax

    upload 0, host_inputs, 3000
    upload 8, language_parameters, 10288
    upload 16, edge_nodes, 8288
    upload 136, geometric_coupling, 74592
    upload 32, extended_history, 198000
    upload 88, language_parameters+10288, 770048
    upload 64, host_error, 4

    jmp pilot_start
update_rejected:
    lea rdi, [rip + invalid_update]
    call puts@PLT
    mov edi, 1
    call exit@PLT

io_fail:
    lea rdi, [rip + io_error]
    call puts@PLT
    mov edi, 1
    call exit@PLT

fail:
    mov esi, eax
    lea rdi, [rip + failure]
    xor eax, eax
    call printf@PLT
    mov edi, 1
    call exit@PLT


.section .bss
.align 8
language_parameters: .skip 780336
language_candidate: .skip 780336
host_logits: .skip 2048
host_probabilities: .skip 2048
host_delta: .skip 2048
host_projection_gradient: .skip 770048

.section .note.GNU-stack,"",@progbits

.section .text

.macro pilot_record dataset, stride
    mov rax, [rip+record_index]
    imul rax, \stride*16
    lea rdi, [rip+\dataset]
    add rdi, rax

    movzx eax, byte ptr [rdi+15]
    mov [rip+target_byte], eax

    lea rsi, [rip+host_inputs]
    call wave_encode_vector

    lea rsi, [rip+host_inputs]
    lea rdi, [rip+extended_history]
    mov ecx, 375
    rep movsq

    lea rsi, [rip+host_inputs]
    lea rdi, [rip+extended_history+3000]
    mov ecx, 375
    rep movsq

    upload 0, host_inputs, 3000
    upload 32, extended_history, 6000
.endm

.macro accumulate_loss
    download 80, host_loss, 8

    mov rax, [rip+host_loss]
    mov rdx, rax
    shr rdx, 52
    and edx, 2047
    cmp edx, 2047
    je update_rejected

    test rax, rax
    js update_rejected

    movsd xmm0, [rip+loss_sum]
    addsd xmm0, [rip+host_loss]
    movsd [rip+loss_sum], xmm0
.endm

pilot_start:
    read_file count_path, record_count, 8
    read_file scale_path, learning_scale, 8
    cmp qword ptr [rip+record_count], 1
    jb io_fail
    cmp qword ptr [rip+record_count], 10000
    ja io_fail

    read_file train_data_path, train_data, 160000
    read_file validation_data_path, validation_data, 187120

    # Baseline validation.

    call pilot_validate

    # Persistent training.

    mov qword ptr [rip+record_index], 0
    mov qword ptr [rip+loss_sum], 0

pilot_train_loop:

    pilot_record train_data, 1
    predict
    accumulate_loss

    # Projection gradients.

    argument 0, 24
    argument 1, 112
    argument 2, 120
    launch_language 40, 256, 384

    # Wave adjoint.

    argument 0, 88
    argument 1, 112
    argument 2, 40
    launch_language 48, 1, 384

    mov rdi, [rip+buffers+48]
    xor esi, esi
    mov edx, 10288
    call cuMemsetD8_v2@PLT
    check

    argument 0, 8
    argument 1, 16
    argument 2, 32
    argument 3, 40
    argument 4, 48
    argument 2, 136
    argument 3, 32
    argument 4, 40
    argument 5, 48
    launch_language 8, 1, 128

    # Reset update error flag.

    mov rdi, [rip+buffers+64]
    xor esi, esi
    mov edx, 4
    call cuMemsetD8_v2@PLT
    check

    # Wave parameter update.

    argument 0, 8
    argument 1, 48
    argument 2, 56
    argument 3, 64
    scalar_argument 4, learning_scale
    launch_language 16, 11, 128

    # Language projection update.

    argument 0, 88
    argument 1, 120
    argument 2, 128
    argument 3, 64
    scalar_argument 4, learning_scale
    launch_language 56, 752, 128

    download 64, host_error, 4

    cmp dword ptr [rip+host_error], 0
    jne update_rejected

    copy_device 8, 56, 10288
    copy_device 88, 128, 770048

    inc qword ptr [rip+record_index]

    mov rax, [rip+record_index]
    test rax, 255
    jne pilot_continue

    lea rdi, [rip+progress_fmt]
    mov rsi, rax
    mov rdx, [rip+record_count]
    xor eax, eax
    call printf@PLT

    xor edi, edi
    call fflush@PLT

pilot_continue:

    mov rax, [rip+record_count]
    cmp qword ptr [rip+record_index], rax
    jb pilot_train_loop

    movsd xmm0, [rip+loss_sum]
    mov rax, [rip+record_count]
    cvtsi2sd xmm1, eax
    divsd xmm0, xmm1

    lea rdi, [rip+training_fmt]
    mov eax, 1
    call printf@PLT

    # Evaluate the same validation records again.

    call pilot_validate

    # Save isolated pilot candidate.

    download 8, language_candidate, 10288
    download 88, language_candidate+10288, 770048

    save_file pilot_candidate_path, language_candidate, 780336

    mov rdi, [rip+context]
    call cuCtxDestroy_v2@PLT
    check

    xor eax, eax
    leave
    ret

pilot_validate:

    push rbp
    mov rbp, rsp

    mov qword ptr [rip+record_index], 0
    mov qword ptr [rip+loss_sum], 0

pilot_validation_loop:

    pilot_record validation_data, 1
    predict
    accumulate_loss

    inc qword ptr [rip+record_index]

    mov rax, [rip+record_index]
    cmp rax, 11695
    je validation_report
    test rax, 255
    jne validation_continue

validation_report:
    lea rdi, [rip+validation_progress_fmt]
    mov rsi, rax
    mov edx, 11695
    xor eax, eax
    call printf@PLT

    xor edi, edi
    call fflush@PLT

validation_continue:
    cmp qword ptr [rip+record_index], 11695
    jb pilot_validation_loop

    movsd xmm0, [rip+loss_sum]
    mov eax, 11695
    cvtsi2sd xmm1, eax
    divsd xmm0, xmm1

    lea rdi, [rip+validation_fmt]
    mov eax, 1
    call printf@PLT

    xor edi, edi
    call fflush@PLT

    leave
    ret

.section .note.GNU-stack,"",@progbits

.section .rodata
.align 8

geometric_timestep:
    .double 0.5

geometric_coupling:
    .incbin "language/vector-113-F3E4oanm/coupling.bin"

.section .bss
.align 8

scalar_encoding:
    .skip 1000

.section .text

// Preserve original language encoding on X.
// Y and Z develop through geometric coupling.

wave_encode_vector:

    push rbp
    mov rbp,rsp
    push rbx
    sub rsp,8

    mov rbx,rsi
    lea rsi,[rip+scalar_encoding]

    call wave_encode_context

    lea rsi,[rip+scalar_encoding]
    mov rdi,rbx
    mov ecx,125

VECTOR_ENCODE_LOOP:

    mov rax,[rsi]
    mov [rdi],rax

    mov qword ptr [rdi+8],0
    mov qword ptr [rdi+16],0

    add rsi,8
    add rdi,24

    dec ecx
    jnz VECTOR_ENCODE_LOOP

    add rsp,8
    pop rbx
    leave
    ret

.section .note.GNU-stack,"",@progbits
