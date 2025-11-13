    .align 4
    .section .text
    .globl _start

# ============================================================
#  RISC-V Branch Instruction Test Suite
#  PC start address: 0xAAAAA000
# ============================================================
#  Each branch type tested:
#    BEQ, BNE, BLT, BGE, BLTU, BGEU
#  Each has a TAKEN and NOT TAKEN case.
# ============================================================

_start:
    li  x5, 0              # accumulator

# ============================================================
# BEQ TESTS
# ============================================================
# --- BEQ Taken ---
    li  x1, 7
    li  x2, 7
    beq x1, x2, beq_taken
    addi x5, x5, 1         # skipped
beq_taken:
    addi x5, x5, 10        # taken path

# --- BEQ Not Taken ---
    li  x1, 7
    li  x2, 8
    beq x1, x2, beq_not_taken_target
    addi x5, x5, 2         # executes (not taken)
beq_not_taken_target:

# ============================================================
# BNE TESTS
# ============================================================
# --- BNE Taken ---
    li  x1, 9
    li  x2, 8
    bne x1, x2, bne_taken
    addi x5, x5, 3         # skipped
bne_taken:
    addi x5, x5, 10

# --- BNE Not Taken ---
    li  x1, 4
    li  x2, 4
    bne x1, x2, bne_not_taken_target
    addi x5, x5, 4         # executes
bne_not_taken_target:

# ============================================================
# BLT TESTS (signed)
# ============================================================
# --- BLT Taken ---
    li  x1, -3
    li  x2, 5
    blt x1, x2, blt_taken
    addi x5, x5, 5         # skipped
blt_taken:
    addi x5, x5, 10

# --- BLT Not Taken ---
    li  x1, 8
    li  x2, -2
    blt x1, x2, blt_not_taken_target
    addi x5, x5, 6         # executes
blt_not_taken_target:

# ============================================================
# BGE TESTS (signed)
# ============================================================
# --- BGE Taken ---
    li  x1, 9
    li  x2, 3
    bge x1, x2, bge_taken
    addi x5, x5, 7         # skipped
bge_taken:
    addi x5, x5, 10

# --- BGE Not Taken ---
    li  x1, -5
    li  x2, 2
    bge x1, x2, bge_not_taken_target
    addi x5, x5, 8         # executes
bge_not_taken_target:

# ============================================================
# BLTU TESTS (unsigned)
# ============================================================
# --- BLTU Taken ---
    li  x1, 1
    li  x2, 5
    bltu x1, x2, bltu_taken
    addi x5, x5, 9         # skipped
bltu_taken:
    addi x5, x5, 10

# --- BLTU Not Taken ---
    li  x1, 0xFFFFFFFE     # large unsigned
    li  x2, 10
    bltu x1, x2, bltu_not_taken_target
    addi x5, x5, 11        # executes
bltu_not_taken_target:

# ============================================================
# BGEU TESTS (unsigned)
# ============================================================
# --- BGEU Taken ---
    li  x1, 0xFFFFFFF0
    li  x2, 5
    bgeu x1, x2, bgeu_taken
    addi x5, x5, 12        # skipped
bgeu_taken:
    addi x5, x5, 10

# --- BGEU Not Taken ---
    li  x1, 1
    li  x2, 100
    bgeu x1, x2, bgeu_not_taken_target
    addi x5, x5, 13        # executes
bgeu_not_taken_target:

# ============================================================
# HALT (safe infinite loop)
# ============================================================
halt:
    slti x0, x0, -1        # trap-like no-op
    j halt
