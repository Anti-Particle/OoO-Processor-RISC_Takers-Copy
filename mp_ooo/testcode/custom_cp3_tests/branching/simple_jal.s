.align 4
.section .text
.globl _start

# ====================================================
# Basic Out-of-Order Test with JAL and JALR
# ====================================================
# This test checks that:
#   - JAL correctly jumps forward and returns
#   - JALR correctly jumps via register + offset
#   - Return addresses are written to rd
#   - Control flow resumes correctly
# ====================================================

_start:
    # initialize registers
    li x1, 100          # base address (used for jalr)
    li x2, 4            # offset for jalr
    li x3, 0            # will hold return address from jal
    li x4, 0            # will hold return address from jalr
    li x5, 123
    li x6, 321
    li x7, 0
    li x8, 0
    li x9, 0

    nop
    nop
    nop

# ----------------------------------------------------
# JAL test: jump forward to target1
#   jal rd, imm
#   rd should get return address
# ----------------------------------------------------
    jal x3, target1 - _start
    add x7, x5, x6      # should be skipped by jal

after_target1:
    addi x7, x3, 1      # executes after returning from target1

# ----------------------------------------------------
# JALR test: jump to (x1 + 4)
#   jalr rd, rs1, imm
#   rd should get return address
# ----------------------------------------------------
    jalr x4, x1, 4      # legal: immediate offset 4
    add x8, x5, x6      # should be skipped by jalr

after_target2:
    addi x9, x4, 1      # executes after returning from target2

# ----------------------------------------------------
# HALT (standard stop instruction)
# ----------------------------------------------------
halt:
    slti x0, x0, -256   # halt trigger for simulation

# ====================================================
# Targets
# ====================================================

# JAL target
target1:
    addi x5, x5, 10     # simple op to mark execution
    jalr x0, x3, 0      # return to after_target1

# JALR target (computed as x1 + 4)
# We place it here at a reasonable offset
    .align 2
    .org 104            # x1 (100) + 4 = 104, aligns target2
target2:
    addi x6, x6, 20     # simple op to mark execution
    jalr x0, x4, 0      # return to after_target2
