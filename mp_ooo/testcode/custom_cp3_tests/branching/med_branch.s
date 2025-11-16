    .align 4
    .section .text
    .globl _start

# ===============================================================
#  Short OoO Branch + Jump Stress Test
#  Small loops, no infinite paths, ends at halt quickly
# ===============================================================

_start:
    li x5, 0    # accumulator
    li x6, 0    # counter
    li x7, 0    # scratch
    li x8, 0    # scratch

# ---------------------------------------------------------------------------
# 1) Warm-up to fill pipeline (3 iterations)
# ---------------------------------------------------------------------------

    li  x9, 3          # warmup iterations

WARMUP:
    addi x6, x6, 1
    add  x7, x6, x6
    xor  x8, x7, x6
    addi x5, x5, 1

    blt  x6, x9, WARMUP   # run 3 times
    addi x5, x5, 10

# ---------------------------------------------------------------------------
# 2) Branch pattern — tiny finite loop (3 iterations)
# ---------------------------------------------------------------------------

    li x1, 0
    li x2, 3          # loop exits at x1 == 3

BR_LOOP:
    addi x1, x1, 1
    addi x5, x5, 1

    # if x1 < 2 → taken first two iterations
    li   x3, 2
    blt  x1, x3, BR_TAKEN
    addi x5, x5, 100      # runs only on last iteration
BR_TAKEN:
    addi x5, x5, 20

    bne  x1, x2, BR_LOOP  # loop 3 times total
    addi x5, x5, 50

# ---------------------------------------------------------------------------
# 3) Short JAL chain
# ---------------------------------------------------------------------------

JAL_2:
    addi x5, x5, 200
    jal  x1, JAL_1
    addi x5, x5, 201      # skipped

JAL_1:
    addi x5, x5, 100
    jal  x1, JAL_TARGET
    addi x5, x5, 101      # skipped

JAL_TARGET:
    addi x5, x5, 999

# ---------------------------------------------------------------------------
# 4) Tiny JALR Indirect Maze
# ---------------------------------------------------------------------------

JALR_T2:
    addi x5, x5, 600
    jalr x0, x1, 0        # return

JALR_T1:
    addi x5, x5, 500
    jalr x0, x1, 0        # return

JALR_ENTRY:
    # Jump to T1
    auipc x2, 0
    addi  x2, x2, -8      # points to JALR_T1
    jalr  x1, x2, 0
    addi x5, x5, 400

    # Jump to T2
    auipc x2, 0
    addi  x2, x2, -12     # points to JALR_T2
    jalr  x1, x2, 0
    addi x5, x5, 401

# ---------------------------------------------------------------------------
# 5) Mixed stress loop — very small (3 iterations)
# ---------------------------------------------------------------------------

    li x3, 3

STRESS_LOOP:
    addi x3, x3, -1
    addi x5, x5, 5
    xor  x7, x3, x5
    add  x8, x7, x3

    blt  x3, x7, STRESS_B1
    addi x5, x5, 601
STRESS_B1:
    addi x5, x5, 6

    beq  x3, x7, STRESS_B2
    addi x5, x5, 602
STRESS_B2:
    addi x5, x5, 7

    # tiny backward jal
    jal  x1, STRESS_JAL_TARGET
    addi x5, x5, 603      # skipped
STRESS_JAL_TARGET:
    addi x5, x5, 8

    bne  x3, x0, STRESS_LOOP
    addi x5, x5, 9

# ---------------------------------------------------------------------------
# END — reaches halt quickly
# ---------------------------------------------------------------------------

halt:
    slti x0, x0, -256
    j halt
