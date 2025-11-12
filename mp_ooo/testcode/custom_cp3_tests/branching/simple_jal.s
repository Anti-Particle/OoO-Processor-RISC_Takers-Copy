    .align 4
    .section .text
    .globl _start

# ====================================================
# Basic Out-of-Order Test with JAL and JALR (fixed)
# ====================================================

_start:
    # initialize registers
    li   x3, 0
    li   x4, 0
    li   x5, 123
    li   x6, 321
    li   x7, 0
    li   x8, 0
    li   x9, 0

    nop
    nop
    nop

# ----------------------------------------------------
# JAL test: jump forward to target1
# ----------------------------------------------------
    jal  x3, target1
    add  x7, x5, x6        # skipped by JAL

after_target1:
    addi x7, x3, 1         # executes after returning from target1

# ----------------------------------------------------
# JALR test: jump via register to target2
# ----------------------------------------------------
    la   x1, target2       # load absolute address of target2
    jalr x4, x1, 0         # jump to target2; x4 = old pc + 4
    add  x8, x5, x6        # skipped by JALR

after_target2:
    addi x9, x4, 1         # executes after returning from target2

# ----------------------------------------------------
# HALT
# ----------------------------------------------------
halt:
    slti x0, x0, -256      # halt trigger for simulation

# ----------------------------------------------------
# Targets
# ----------------------------------------------------
target1:
    addi x5, x5, 10        # visible side effect
    jalr x0, x3, 0         # return to after_target1

target2:
    addi x6, x6, 20        # visible side effect
    jalr x0, x4, 0         # return to after_target2
