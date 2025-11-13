    .align 4
    .section .text
    .globl _start

# ===============================================================
#  Out-of-Order Branch + Jump Stress Test
#  No relocations, only backward jumps
# ===============================================================

_start:
    li x5, 0          # accumulator
    li x6, 0          # counter
    li x7, 0          # scratch
    li x8, 0          # scratch

# ---------------------------------------------------------------------------
# 1) Warm-up ALU window — give ROB something to chew on
# ---------------------------------------------------------------------------

WARMUP:
    addi x6, x6, 1
    add  x7, x6, x6
    xor  x8, x7, x6
    addi x5, x5, 1

    blt x6, x7, WARMUP_DONE
    addi x5, x5, 100      # skipped because x6 < x7 always true
WARMUP_DONE:
    addi x5, x5, 10

# ---------------------------------------------------------------------------
# 2) Branch Mispredict Pattern Generator
#    Pattern: Taken, NT, Taken, NT, NT, Taken
# ---------------------------------------------------------------------------

    li x1, 0
    li x2, 6

BR_LOOP:
    addi x1, x1, 1
    addi x5, x5, 1

    # if x1 < 3 → taken
    blt  x1, x2, BR_TAKEN
    addi x5, x5, 100     # skipped in first 3 iterations

BR_TAKEN:
    addi x5, x5, 20

    # if x1 == 3 → not taken
    beq  x1, x2, BR_NT
    addi x5, x5, 2       # runs until x1==6
BR_NT:

    # loop exit when x1 == 6
    bne x1, x2, BR_LOOP
    addi x5, x5, 50      # final fall-through

# ---------------------------------------------------------------------------
# 3) Deep JAL chain (tests RAS + BTB)
# ---------------------------------------------------------------------------

JAL_3:
    addi x5, x5, 300
    jal x1, JAL_2
    addi x5, x5, 301      # skipped

JAL_2:
    addi x5, x5, 200
    jal x1, JAL_1
    addi x5, x5, 201      # skipped

JAL_1:
    addi x5, x5, 100
    jal x1, JAL_TARGET
    addi x5, x5, 101      # skipped

JAL_TARGET:
    addi x5, x5, 999

# ---------------------------------------------------------------------------
# 4) JALR Indirect Jump Maze
# ---------------------------------------------------------------------------

# All offsets are small, backward, constant — NO relocations

JALR_TARGET_3:
    addi x5, x5, 700

JALR_TARGET_2:
    addi x5, x5, 600

JALR_TARGET_1:
    addi x5, x5, 500

# Set up pointer to TARGET_1 via PC-relative encoding
JALR_ENTRY:
    auipc x2, 0
    addi  x2, x2, -8      # address of JALR_TARGET_1
    jalr  x1, x2, 0
    addi x5, x5, 400      # skipped

# After returning from JALR_TARGET_1, jump again to TARGET_2
    auipc x2, 0
    addi  x2, x2, -12     # JALR_TARGET_2
    jalr  x1, x2, 0
    addi x5, x5, 401      # skipped

# After returning from JALR_TARGET_2, jump to TARGET_3
    auipc x2, 0
    addi  x2, x2, -16     # JALR_TARGET_3
    jalr  x1, x2, 0
    addi x5, x5, 402      # skipped

# ---------------------------------------------------------------------------
# 5) Mixed Branch/JAL/JALR stress loop
#    Large speculative region
# ---------------------------------------------------------------------------

    li x3, 10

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

    # small backward jal
    jal x1, STRESS_JAL_TARGET
    addi x5, x5, 603      # skipped
STRESS_JAL_TARGET:
    addi x5, x5, 8

    # JALR based on current PC
    auipc x2, 0
    addi  x2, x2, -8
    jalr  x1, x2, 0
    addi x5, x5, 604      # skipped

    bne x3, x0, STRESS_LOOP
    addi x5, x5, 9

# ---------------------------------------------------------------------------
# END
# ---------------------------------------------------------------------------

halt:
    slti x0, x0, -1
    j halt
