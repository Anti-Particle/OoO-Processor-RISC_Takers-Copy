    .align 4
    .section .text
    .globl _start

# ===============================================================
#  CP3 Branchy Non-Memory Test (Corrected)
#  - No loops except final halt
#  - Branches, JAL, JALR, AUIPC, ALU ops, M-extension
#  - NO loads or stores
#  - All labels defined
# ===============================================================

_start:
    # Zero registers
    li x1, 0
    li x2, 0
    li x3, 0
    li x4, 0
    li x5, 0
    li x6, 0
    li x7, 0
    li x8, 0
    li x9, 0
    li x10, 0
    li x11, 0
    li x12, 0
    li x13, 0
    li x14, 0
    li x15, 0
    li x16, 0
    li x17, 0
    li x18, 0
    li x19, 0
    li x20, 0
    li x21, 0
    li x22, 0
    li x23, 0
    li x24, 0
    li x25, 0
    li x26, 0
    li x27, 0
    li x28, 0
    li x29, 0
    li x30, 0
    li x31, 0

# ---------------------------------------------------------------
# 1) RV32I ALU test
# ---------------------------------------------------------------

ALU_START:
    li x1, 5
    li x2, 10

    addi  x3, x1, 3
    slti  x4, x1, 10
    sltiu x5, x2, -1
    xori  x6, x2, 0xFF
    ori   x7, x1, 0x10
    andi  x8, x2, 0xF
    slli  x9, x1, 2
    srli  x10, x2, 1
    srai  x11, x2, 1

    add   x12, x1, x2
    sub   x13, x2, x1
    slt   x14, x1, x2
    sltu  x15, x1, x2
    xor   x16, x1, x2
    or    x17, x1, x2
    and   x18, x1, x2
    sll   x19, x1, x2
    srl   x20, x2, x1
    sra   x21, x2, x1

    beq x0, x0, BRANCH_TESTS

# ---------------------------------------------------------------
# 2) Branch tests
# ---------------------------------------------------------------

BRANCH_TESTS:
    li x1, 5
    li x2, 5
    li x3, 7
    li x4, -3
    li x5, 0
    li x6, -1

BEQ_TEST:
    beq x1, x2, BEQ_TAKEN
    addi x31, x31, 1
BEQ_TAKEN:
    addi x31, x31, 10

    bne x1, x3, BNE_TAKEN
    addi x31, x31, 2
BNE_TAKEN:
    addi x31, x31, 20

    blt x4, x1, BLT_TAKEN
    addi x31, x31, 3
BLT_TAKEN:
    addi x31, x31, 30

    bge x1, x4, BGE_TAKEN
    addi x31, x31, 4
BGE_TAKEN:
    addi x31, x31, 40

    bltu x5, x6, BLTU_TAKEN
    addi x31, x31, 5
BLTU_TAKEN:
    addi x31, x31, 50

    bgeu x6, x5, BGEU_TAKEN
    addi x31, x31, 6
BGEU_TAKEN:
    addi x31, x31, 60

    beq x0, x0, M_EXT_TESTS

# ---------------------------------------------------------------
# 3) RV32M Extension tests
# ---------------------------------------------------------------

M_EXT_TESTS:
    li x1, 12345
    li x2, -54321

    mul    x3, x1, x2
    mulh   x4, x1, x2
    mulhsu x5, x1, x2
    mulhu  x6, x1, x2

    div    x7, x1, x2
    divu   x8, x1, x1
    rem    x9, x2, x1
    remu   x10, x1, x2

    li x2, 0
    div    x11, x1, x2
    divu   x12, x1, x2
    rem    x13, x1, x2
    remu   x14, x1, x2

    beq x0, x0, JAL_CHAIN

# ---------------------------------------------------------------
# 4) JAL chain
# ---------------------------------------------------------------

JAL_CHAIN:
    addi x22, x22, 1
    jal  x5, JAL_L1
    addi x22, x22, 100

JAL_L1:
    addi x22, x22, 2
    jal  x6, JAL_L2
    addi x22, x22, 101

JAL_L2:
    addi x22, x22, 3
    jal  x7, JAL_END
    addi x22, x22, 102

JAL_END:
    addi x22, x22, 4

    auipc x23, 0
    addi  x23, x23, 8

    beq x0, x0, JALR_TESTS     # FIXED - label now exists

# ---------------------------------------------------------------
# 5) JALR tests
# ---------------------------------------------------------------

JALR_TESTS:

JLR_TARGET:
    addi x24, x24, 7
    jalr x0, x1, 0         # return to caller

JLR_CALL:
    auipc x1, 0            # pc_here
    addi  x1, x1, -8       # points to JLR_TARGET
    jalr  x1, x1, 0        # jump, LR = return address
    addi x24, x24, 1       # executes AFTER return

    beq x0, x0, FINAL_STRESS

# ---------------------------------------------------------------
# 6) Final straight-line OoO stress
# ---------------------------------------------------------------

FINAL_STRESS:
    li x1, 3
    li x2, 7

    add   x3,  x1, x2
    mul   x4,  x3, x2
    sub   x5,  x4, x1
    div   x6,  x5, x1
    rem   x7,  x6, x2
    xor   x8,  x7, x6
    or    x9,  x8, x5
    and   x10, x9, x4
    sll   x11, x10, x1
    sra   x12, x11, x2
    slt   x13, x12, x11
    sltu  x14, x11, x12
    addi  x15, x14, -1
    xori  x16, x15, 0xAA
    andi  x17, x16, 0x0F
    ori   x18, x17, 0xF0

    beq x18, x18, DONE_LABEL

DONE_LABEL:
    addi x31, x31, 123

# ---------------------------------------------------------------
# HALT
# ---------------------------------------------------------------

halt:
    slti x0, x0, -256
