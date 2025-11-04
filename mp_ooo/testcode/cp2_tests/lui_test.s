    .align 4
    .section .text
    .globl _start

# ===============================================================
# CP2 Comprehensive Test — LUI + Edge Cases
#  • Full LUI coverage (positive, negative, large, small)
#  • RAW/WAR/WAW/RAR hazards
#  • Shifts, sign-ext, x0 writes, SLT/SLTU, ADDI extremes
#  • Interleaved MUL/MULH for wb-arbiter stress
#  • Ends with HALT pattern
# ===============================================================

_start:

# ---- Initialize small constants ----
    addi x1,  x0, 1
    addi x2,  x0, 2
    addi x3,  x0, 3
    addi x4,  x0, 4
    addi x5,  x0, 5
    addi x6,  x0, 6
    addi x7,  x0, 7
    addi x8,  x0, 8
    addi x9,  x0, 9
    addi x10, x0, -1
    nop; nop; nop

# ---- LUI core coverage ----
    lui  x1,  0x00000
    lui  x2,  0x00001
    lui  x3,  0x00ABC
    lui  x4,  0x7FFFF
    lui  x5,  0x80000
    lui  x6,  0xABCDE
    lui  x7,  0xDEADB
    lui  x8,  0xFFFFF

# ---- LUI + ADDI synthesis ----
    lui  x9,  0x12345
    addi x9,  x9, 7
    lui  x10, 0xABCDE
    addi x10, x10, -8
    lui  x11, 0x00001
    addi x11, x11, -1
    lui  x12, 0x80000
    addi x12, x12, 0
    lui  x13, 0x7FFFF
    addi x13, x13, 2047
    lui  x14, 0x00000
    addi x14, x14, -2048

# ---- x0 write attempts (should be ignored) ----
    lui  x0, 0x1337A
    addi x0, x0, 123

# ---- LUI RAW chains ----
    lui  x15, 0x34567
    add  x19, x15, x1
    xor  x20, x15, x2
    and  x21, x15, x3
    or   x22, x15, x4
    lui  x16, 0x02468
    add  x19, x16, x1
    xor  x20, x16, x2
    and  x21, x16, x3
    or   x22, x16, x4

# ---- WAW example ----
    mulh x5, x6, x7
    lui  x5, 0x05555
    addi x5, x5, 99
    xor  x6, x5, x3

# ---- WAR hazard ----
    add  x23, x8, x5
    lui  x5, 0x06666
    nop

# ---- RAR fanout ----
    lui  x24, 0x0AAAB
    add  x25, x24, x1
    sub  x25, x24, x2
    xor  x25, x24, x3
    and  x25, x24, x4
    or   x25, x24, x5

# ---- Shift edge cases ----
    addi x1, x0, 31
    addi x2, x0, 0
    lui  x26, 0x80000
    slli x27, x26, 0
    slli x27, x26, 31
    srli x28, x26, 0
    srli x28, x26, 31
    srai x29, x26, 31
    srai x29, x26, 0
    sll  x30, x26, x2
    srl  x30, x26, x1
    sra  x30, x26, x1

# ---- SLT / SLTU corners ----
    addi x3, x0, -1
    addi x4, x0, 1
    lui  x5, 0x80000
    slt  x6, x3, x4
    sltu x7, x3, x4
    slt  x8, x5, x3
    sltu x9, x5, x3

# ---- ADDI limits ----
    lui  x10, 0x10000
    addi x10, x10, -2048
    addi x10, x10, 2047
    addi x11, x0, -2048
    addi x12, x0, 2047

# ---- Optional AUIPC (comment out if unsupported) ----
#    auipc x13, 0
#    auipc x14, 0x1
#    add   x15, x14, x13

# ---- Interleave LUI / ALU / MULH ----
    lui  x16, 0x15555
    add  x5,  x5,  x16
    mulh x6,  x5,  x17
    xor  x7,  x6,  x18
    addi x19, x19, 1
    mul  x20, x7,  x19
    add  x21, x20, x5
    nop

# ---- LUI bursts with hazards ----
    mul  x4, x2, x3
    lui  x10, 0x0A000
    addi x10, x10, 3
    xor  x5, x10, x6
    add  x6, x5, x7
    mulh x7, x6, x8
    add  x10, x10, x1
    and  x8, x10, x2
    or   x9, x10, x3
    nop

# ---- M-ext edge with LUI operands ----
    lui  x22, 0x7FFFF
    lui  x23, 0x80000
    mulh x24, x22, x23
    mulhu x25, x22, x22
    mulhsu x26, x23, x22
    mul  x27, x23, x22

# ---- Final checksum ----
    addi x31, x0, 0
    xor  x31, x31, x1
    xor  x31, x31, x2
    xor  x31, x31, x3
    xor  x31, x31, x4
    xor  x31, x31, x5
    xor  x31, x31, x6
    xor  x31, x31, x7
    xor  x31, x31, x8
    xor  x31, x31, x9
    nop; nop; nop

# ---- HALT ----
halt:
    slti x0, x0, -256
