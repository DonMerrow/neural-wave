.section .rodata

adaptive_half: .double 0.5

adaptive_fmt:
    .asciz "Adaptive recovery: scale %.17g consecutive regressions %d\n"

adaptive_stop:
    .asciz "Early stop: three consecutive validation regressions."

.section .data
.align 8

learning_scale: .double 1.0
regression_count: .long 0

.section .text
