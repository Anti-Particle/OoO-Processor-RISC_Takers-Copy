    .align 4
    .section .text
    .globl _start

# ============================================================
#  Minimal BEQ Test (Taken Case Only)
# ============================================================
# Setup:
#   x1 = 5
#   x2 = 5
# Test:
#   beq x1, x2, target   → should be TAKEN
# Behavior:
#   The addi after the beq should be SKIPPED.
#   x5 accumulates values to verify correct flow.
# ============================================================

_start:
    # Initialize
    li  x1, 5
    li  x2, 5
    li  x5, 0          # accumulator

    nop
    nop

# ------------------------------------------------------------
# BEQ (taken)
# ------------------------------------------------------------
    beq x1, x2, beq_taken
    addi x5, x5, 1         # should NOT execute (should be skipped)

beq_taken:
    addi x5, x5, 10        # taken path executes

# ------------------------------------------------------------
# Halt (safe infinite loop)
# ------------------------------------------------------------
halt:
    slti x0, x0, -1        # trap-like no-op
