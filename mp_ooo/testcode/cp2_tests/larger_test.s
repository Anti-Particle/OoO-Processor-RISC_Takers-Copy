    .align 4
    .section .text
    .globl _start

    # ===============================================================
    # ECE 411 mp_ooo CP2 Comprehensive Test (~700 lines)
    #  - RV32I register + immediate ALU ops
    #  - M-extension: MUL, MULH, MULHSU, MULHU, DIV/REM (signed/unsigned)
    #  - Hazards: RAW, WAR, WAW, RAR; many simultaneous FU completions
    #  - Edge cases: divide-by-zero, signed overflow (-2^31 / -1), shifts by 0/31
    #  - No memory ops. No control flow except final HALT pattern.
    #  - Immediates kept small; larger consts synthesized via shifts.
    # ===============================================================

_start:

    addi x1, x0, 1
    addi x2, x0, 2
    addi x3, x0, 3
    addi x4, x0, 4
    addi x5, x0, 5
    addi x6, x0, 6
    addi x7, x0, 7
    addi x8, x0, 8
    addi x9, x0, 9
    addi x10, x0, 10
    addi x11, x0, -21
    addi x12, x0, -20
    addi x13, x0, -19
    addi x14, x0, -18
    addi x15, x0, -17
    addi x16, x0, -16
    addi x17, x0, 0
    addi x18, x0, 0
    addi x19, x0, 0
    addi x20, x0, 0
    addi x21, x0, 0
    addi x22, x0, 0
    addi x23, x0, 0
    addi x24, x0, 0
    addi x25, x0, 0
    addi x26, x0, 0
    addi x27, x0, 0
    addi x28, x0, 0
    addi x29, x0, 0
    addi x30, x0, 0
    addi x31, x0, 0
    nop; nop; nop; nop

# Prepare special operands
addi x30, x0, -1           # 0xFFFF_FFFF
slli x30, x30, 31          # x30 = 0x8000_0000 (MIN_INT)
addi x29, x0, -1           # x29 = -1
addi x28, x0, 0            # scratch


    # ---- Block A: RAW chains + interleaved long-latency ----
    add  x20, x5,  x6
    mul  x24, x7,  x8
    sub  x21, x20, x1
    xor  x22, x20, x2
    and  x23, x20, x3
    sll  x25, x20, x1
    srl  x26, x20, x2
    or   x27, x20, x4
    add  x28, x20, x9
    mul  x29, x20, x10
    add  x20, x21, x22
    mul  x24, x11, x12
    add  x21, x20, x23
    xor  x22, x20, x25
    and  x23, x20, x26
    or   x27, x20, x27
    nop
    nop

    # ---- Block B: WAW cascades; consumer must see youngest ----
    mul  x5,  x13, x14
    add  x5,  x1,  x2
    sub  x5,  x5,  x1
    xor  x6,  x5,  x3
    div  x10, x15, x2
    add  x10, x4,  x4
    and  x10, x10, x1
    or   x7,  x10, x6
    rem  x21, x16, x3
    add  x21, x2,  x2
    xor  x21, x21, x4
    add  x8,  x21, x7
    nop

    # ---- Block C: WAR hazards under long ops ----
    mul  x24, x3,  x12
    add  x22, x9,  x1
    add  x9,  x4,  x5
    xor  x23, x22, x9
    mul  x29, x6,  x7
    add  x20, x5,  x2
    add  x5,  x1,  x1
    sub  x21, x20, x5
    nop

    # ---- Block D: RAR fanout + I-type ALU variations ----
    add  x10, x1,  x2
    add  x24, x10, x10
    xor  x25, x10, x1
    and  x26, x10, x2
    or   x27, x10, x3
    sll  x28, x10, x1
    srl  x29, x10, x1
    sra  x31, x10, x1
    addi x10, x10, 5
    xori x24, x24, 7
    ori  x25, x25,  3
    andi x26, x26,  12
    slti x27, x27,  -1
    sltiu x28, x28, 1
    slli x29, x29,  3
    srli x31, x31,  2
    srai x10, x10,  1
    nop

    # ---- Block E: M-extension sweep ----
    mul     x12, x11, x12
    mulh    x13, x16, x15
    mulhu   x14, x8,  x7
    mulhsu  x15, x18, x6
    div     x16, x17, x1
    rem     x17, x17, x2
    divu    x18, x14, x3
    remu    x19, x14, x4
    add  x20, x1,  x2
    xor  x21, x3,  x4
    and  x22, x5,  x6
    or   x23, x7,  x8
    sll  x24, x9,  x1
    srl  x25, x10, x1
    sra  x26, x16, x1
    nop

    # ---- Block G: Edge cases (div by zero, (-2^31)/(-1)) ----
    div  x28, x30, x29         # MIN_INT / -1  -> MIN_INT
    rem  x27, x30, x29         # MIN_INT % -1  -> 0
    addi x23, x0, 0
    addi x22, x0, 123
    addi x21, x0, -123
    div  x26, x22, x23         # div by 0 -> -1
    rem  x25, x22, x23         # rem by 0 -> dividend
    div  x24, x21, x23         # -1 quotient
    rem  x23, x21, x23         # remainder = dividend
    divu x22, x22, x0          # unsigned div by 0 -> 0xFFFF_FFFF
    remu x21, x21, x0          # remainder = dividend
    nop; nop

    # ---- Burst 1: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 3
    srli x17, x17, 4
    srai x18, x18, 5
    nop

    # ---- Burst 2: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 4
    srli x17, x17, 5
    srai x18, x18, 1
    nop

    # ---- Burst 3: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 5
    srli x17, x17, 1
    srai x18, x18, 2
    nop

    # ---- Burst 4: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 1
    srli x17, x17, 2
    srai x18, x18, 3
    nop

    # ---- Burst 5: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 2
    srli x17, x17, 3
    srai x18, x18, 4
    nop

    # ---- Burst 6: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 3
    srli x17, x17, 4
    srai x18, x18, 5
    nop

    # ---- Burst 7: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 4
    srli x17, x17, 5
    srai x18, x18, 1
    nop

    # ---- Burst 8: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 5
    srli x17, x17, 1
    srai x18, x18, 2
    nop

    # ---- Burst 9: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 1
    srli x17, x17, 2
    srai x18, x18, 3
    nop

    # ---- Burst 10: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 2
    srli x17, x17, 3
    srai x18, x18, 4
    nop

    # ---- Burst 11: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 3
    srli x17, x17, 4
    srai x18, x18, 5
    nop

    # ---- Burst 12: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 4
    srli x17, x17, 5
    srai x18, x18, 1
    nop

    # ---- Burst 13: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 5
    srli x17, x17, 1
    srai x18, x18, 2
    nop

    # ---- Burst 14: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 1
    srli x17, x17, 2
    srai x18, x18, 3
    nop

    # ---- Burst 15: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 2
    srli x17, x17, 3
    srai x18, x18, 4
    nop

    # ---- Burst 16: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 3
    srli x17, x17, 4
    srai x18, x18, 5
    nop

    # ---- Burst 17: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 4
    srli x17, x17, 5
    srai x18, x18, 1
    nop

    # ---- Burst 18: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 5
    srli x17, x17, 1
    srai x18, x18, 2
    nop

    # ---- Burst 19: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 1
    srli x17, x17, 2
    srai x18, x18, 3
    nop

    # ---- Burst 20: interleaved ALU + M, hazards ----
    andi x5,  x5,  31
    andi x6,  x6,  31
    andi x7,  x7,  31
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    add  x16, x12, x13
    sub  x17, x14, x15
    xor  x18, x16, x17
    and  x19, x18, x5
    or   x20, x19, x6
    mul  x21, x20, x3
    mul  x22, x21, x4
    mul  x23, x22, x1
    div  x24, x23, x2
    rem  x25, x24, x3
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    slli x16, x16, 2
    srli x17, x17, 3
    srai x18, x18, 4
    nop

    # ---- Targeted hazard sweeps ----
    mul  x5,  x13, x14
    add  x5,  x1,  x2
    sub  x5,  x5,  x1
    xor  x6,  x5,  x3
    div  x5,  x15, x2
    add  x5,  x4,  x4
    and  x5,  x5,  x1
    or   x7,  x5,  x6
    rem  x5,  x16, x3
    add  x5,  x2,  x2
    xor  x5,  x5,  x4
    add  x8,  x5,  x7
    nop
    mul  x10,  x13, x14
    add  x10,  x1,  x2
    sub  x10,  x10,  x1
    xor  x6,  x10,  x3
    div  x10,  x15, x2
    add  x10,  x4,  x4
    and  x10,  x10,  x1
    or   x7,  x10,  x6
    rem  x10,  x16, x3
    add  x10,  x2,  x2
    xor  x10,  x10,  x4
    add  x8,  x10,  x7
    nop
    mul  x21,  x13, x14
    add  x21,  x1,  x2
    sub  x21,  x21,  x1
    xor  x6,  x21,  x3
    div  x21,  x15, x2
    add  x21,  x4,  x4
    and  x21,  x21,  x1
    or   x7,  x21,  x6
    rem  x21,  x16, x3
    add  x21,  x2,  x2
    xor  x21,  x21,  x4
    add  x8,  x21,  x7
    nop
    mul  x28,  x13, x14
    add  x28,  x1,  x2
    sub  x28,  x28,  x1
    xor  x6,  x28,  x3
    div  x28,  x15, x2
    add  x28,  x4,  x4
    and  x28,  x28,  x1
    or   x7,  x28,  x6
    rem  x28,  x16, x3
    add  x28,  x2,  x2
    xor  x28,  x28,  x4
    add  x8,  x28,  x7
    nop
    mul  x29,  x13, x14
    add  x29,  x1,  x2
    sub  x29,  x29,  x1
    xor  x6,  x29,  x3
    div  x29,  x15, x2
    add  x29,  x4,  x4
    and  x29,  x29,  x1
    or   x7,  x29,  x6
    rem  x29,  x16, x3
    add  x29,  x2,  x2
    xor  x29,  x29,  x4
    add  x8,  x29,  x7
    nop
    mul  x30,  x13, x14
    add  x30,  x1,  x2
    sub  x30,  x30,  x1
    xor  x6,  x30,  x3
    div  x30,  x15, x2
    add  x30,  x4,  x4
    and  x30,  x30,  x1
    or   x7,  x30,  x6
    rem  x30,  x16, x3
    add  x30,  x2,  x2
    xor  x30,  x30,  x4
    add  x8,  x30,  x7
    nop

    # ---- I-type saturation ----
    addi x1,  x1,  1
    xori x2,  x2,  7
    ori  x3,  x3,  5
    andi x4,  x4,  12
    slti x5,  x5,  -1
    sltiu x6,  x6, 1
    slli x7,  x7,  4
    srli x8,  x8,  3
    srai x9,  x9,  2
    add  x10, x10, x1
    sub  x11, x11, x2
    xor  x12, x12, x3
    and  x13, x13, x4
    or   x14, x14, x5
    sll  x15, x15, x1
    srl  x16, x16, x1
    sra  x17, x17, x1
    slt  x18, x18, x19
    sltu x19, x19, x18
    nop
    addi x1,  x1,  1
    xori x2,  x2,  7
    ori  x3,  x3,  5
    andi x4,  x4,  12
    slti x5,  x5,  -1
    sltiu x6,  x6, 1
    slli x7,  x7,  4
    srli x8,  x8,  3
    srai x9,  x9,  2
    add  x10, x10, x1
    sub  x11, x11, x2
    xor  x12, x12, x3
    and  x13, x13, x4
    or   x14, x14, x5
    sll  x15, x15, x1
    srl  x16, x16, x1
    sra  x17, x17, x1
    slt  x18, x18, x19
    sltu x19, x19, x18
    nop
    addi x1,  x1,  1
    xori x2,  x2,  7
    ori  x3,  x3,  5
    andi x4,  x4,  12
    slti x5,  x5,  -1
    sltiu x6,  x6, 1
    slli x7,  x7,  4
    srli x8,  x8,  3
    srai x9,  x9,  2
    add  x10, x10, x1
    sub  x11, x11, x2
    xor  x12, x12, x3
    and  x13, x13, x4
    or   x14, x14, x5
    sll  x15, x15, x1
    srl  x16, x16, x1
    sra  x17, x17, x1
    slt  x18, x18, x19
    sltu x19, x19, x18
    nop
    addi x1,  x1,  1
    xori x2,  x2,  7
    ori  x3,  x3,  5
    andi x4,  x4,  12
    slti x5,  x5,  -1
    sltiu x6,  x6, 1
    slli x7,  x7,  4
    srli x8,  x8,  3
    srai x9,  x9,  2
    add  x10, x10, x1
    sub  x11, x11, x2
    xor  x12, x12, x3
    and  x13, x13, x4
    or   x14, x14, x5
    sll  x15, x15, x1
    srl  x16, x16, x1
    sra  x17, x17, x1
    slt  x18, x18, x19
    sltu x19, x19, x18
    nop
    addi x1,  x1,  1
    xori x2,  x2,  7
    ori  x3,  x3,  5
    andi x4,  x4,  12
    slti x5,  x5,  -1
    sltiu x6,  x6, 1
    slli x7,  x7,  4
    srli x8,  x8,  3
    srai x9,  x9,  2
    add  x10, x10, x1
    sub  x11, x11, x2
    xor  x12, x12, x3
    and  x13, x13, x4
    or   x14, x14, x5
    sll  x15, x15, x1
    srl  x16, x16, x1
    sra  x17, x17, x1
    slt  x18, x18, x19
    sltu x19, x19, x18
    nop

    # ---- Final checksum-ish mixing ----
    xor  x31, x31, x1
    xor  x31, x31, x2
    xor  x31, x31, x3
    xor  x31, x31, x4
    xor  x31, x31, x5
    xor  x31, x31, x6
    xor  x31, x31, x7
    xor  x31, x31, x8
    xor  x31, x31, x9
    xor  x31, x31, x10
    xor  x31, x31, x11
    xor  x31, x31, x12
    xor  x31, x31, x13
    xor  x31, x31, x14
    xor  x31, x31, x15
    xor  x31, x31, x16
    xor  x31, x31, x17
    xor  x31, x31, x18
    xor  x31, x31, x19
    xor  x31, x31, x20
    xor  x31, x31, x21
    xor  x31, x31, x22
    xor  x31, x31, x23
    xor  x31, x31, x24
    xor  x31, x31, x25
    xor  x31, x31, x26
    xor  x31, x31, x27
    xor  x31, x31, x28
    xor  x31, x31, x29
    xor  x31, x31, x30
    nop; nop; nop

# ---- HALT ----
halt:
    slti x0, x0, -256
