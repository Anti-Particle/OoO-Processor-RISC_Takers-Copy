.align 4
.section .text
.globl _start

# ====================================================
# Simple Branch Instruction Test
# ====================================================
# Tests:
#   1. BEQ  (branch if equal)
#   2. BNE  (branch if not equal)
# Verifies both taken and not-taken cases
# ====================================================

_start:
    # Initialize registers
    li x1, 5
    li x2, 5
    li x3, 10
    li x4, 20
    li x5, 0       # will store results

    nop
    nop

# ----------------------------------------------------
# BEQ test — should branch (x1 == x2)
# ----------------------------------------------------
    beq x1, x2, branch_taken_1
    addi x5, x5, 1         # skipped if branch taken
branch_taken_1:
    addi x5, x5, 10        # executes if branch taken

# ----------------------------------------------------
# BNE test — should NOT branch (x3 != x4)
# ----------------------------------------------------
    bne x3, x4, branch_taken_2
    addi x5, x5, 100       # executes if branch NOT taken
branch_taken_2:
    addi x5, x5, 1000      # executes if branch taken

# ----------------------------------------------------
# HALT
# ----------------------------------------------------
halt:
    slti x0, x0, -256
