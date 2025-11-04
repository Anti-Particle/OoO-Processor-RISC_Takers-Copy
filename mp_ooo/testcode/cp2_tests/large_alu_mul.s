###############################################################
# test_alu_mul_suite.S
# Big ALU + MUL stress and edge-case suite (RV32IM)
# - Small immediates only (imem-friendly)
# - Many sequences to fill RS and force ALU stalls vs MUL
# - No DIV/REM here (ALU+MUL only as requested)
###############################################################

        .section .text
        .globl _start
_start:
###############################################################
# 0) Small immediate init (all fit in 12-bit addi)
###############################################################
        addi x1,  x0,   1
        addi x2,  x0,   2
        addi x3,  x0,   3
        addi x4,  x0,   4
        addi x5,  x0,   5
        addi x6,  x0,   6
        addi x7,  x0,   7
        addi x8,  x0,   8
        addi x9,  x0,   9
        addi x10, x0,  10
        addi x11, x0,  11
        addi x12, x0,  12
        addi x13, x0,  13
        addi x14, x0,  14
        addi x15, x0,  15
        addi x16, x0, -1
        addi x17, x0, -2
        addi x18, x0, -3
        addi x19, x0, -4
        addi x20, x0, -5
        addi x21, x0, -6
        addi x22, x0, -7
        addi x23, x0, -8
        addi x24, x0, -9
        addi x25, x0,  16
        addi x26, x0,  31
        addi x27, x0,   0
        addi x28, x0, 123
        addi x29, x0,  64
        addi x30, x0, 255
        addi x31, x0, 511

###############################################################
# 1) Warm-up ALU: mix fills ALU RS
###############################################################
        add  x5,  x1,  x2
        sub  x6,  x3,  x1
        xor  x7,  x4,  x5
        and  x8,  x6,  x7
        or   x9,  x8,  x2
        sll  x10, x9,  x1
        srl  x11, x10, x1
        sra  x12, x16, x1
        slt  x13, x17, x2
        sltu x14, x28, x27
        addi x15, x15,  1
        xori x5,  x5,  63
        ori  x6,  x6,  15
        andi x7,  x7, 255
        slli x8,  x8,   3
        srli x9,  x9,   2
        srai x10, x16,  4
        add  x11, x10, x11
        sub  x12, x12, x3
        xor  x13, x13, x14
        and  x14, x14, x30
        or   x15, x15, x29   #53

###############################################################
# 2) Fill MUL RS and start backpressure on ALU
###############################################################
        mul    x20, x1,  x31
        mulh   x21, x16, x31
        mulhsu x22, x16, x31
        mulhu  x23, x30, x29
        mul    x24, x25, x26     # likely pushes RS full

        # Interleave ALU that should finish before MUL (to force ALU stall)
        add  x5,  x5,  x1
        xor  x6,  x6,  x2  #60
        and  x7,  x7,  x3
        or   x8,  x8,  x4
        sll  x9,  x9,  x1

###############################################################
# 3) Designed simultaneous finishes (MUL vs ALU)
#    If your MUL latency is L, schedule ALU L cycles after issue
###############################################################
        mul    x25, x2,  x15
        add    x10, x4,  x6     # likely to coincide
        mulh   x26, x18, x14
        sub    x11, x7,  x5     # overlap with mulh
        mulhsu x27, x19, x15
        xor    x12, x8,  x9     # overlap with mulhsu   #69
        mulhu  x28, x30, x31
        and    x13, x10, x11    # overlap with mulhu
        mul    x29, x25, x3
        or     x14, x12, x13    # overlap with mul   #73

###############################################################
# 4) Burst pattern: ensure alu_stall stays asserted multiple cycles
#    Long streak of MULs with ALUs peppered
###############################################################
        mul    x20, x4,  x5
        mulh   x21, x16, x5
        mul    x22, x6,  x7
        mulhu  x23, x29, x2
        mulhsu x24, x17, x7
        add    x5,  x5,  x5      # quick
        add    x6,  x6,  x6      # quick
        add    x7,  x7,  x7      # quick
        add    x8,  x8,  x8      # quick
        mul    x25, x8,  x9
        mulh   x26, x19, x10
        mulhu  x27, x30, x11
        mulhsu x28, x18, x12
        mul    x29, x13, x14
        xor    x9,  x9,  x5      # quick (should stall behind many MULs)
        and    x10, x10, x6
        or     x11, x11, x7
        sub    x12, x12, x8      #91

###############################################################
# 5) Dependency chains (ALU then MUL using result) + independent waves
###############################################################
        add  x15, x1,  x2
        mul  x16, x15, x3
        add  x17, x15, x4
        mulh x18, x17, x5
        xor  x19, x15, x6
        mul  x20, x19, x7
        and  x21, x19, x8
        mulhu x22, x21, x9
        or   x23, x19, x10       #100
        mulhsu x24, x23, x11

        # Independent wave to let OoO reorder aggressively
        add  x5,  x1,  x4
        add  x6,  x2,  x5
        add  x7,  x3,  x6
        add  x8,  x4,  x7
        add  x9,  x5,  x8
        mul  x10, x1,  x2
        mul  x11, x3,  x4
        mulh x12, x16, x17
        mulhu x13, x28, x29
        mulhsu x14, x19, x25

###############################################################
# 6) Shift/ALU corner cases with negatives while MULs in flight
###############################################################
        slli x25, x16,  5
        srai x26, x16,  5
        srli x27, x31,  4
        slli x28, x28,  2
        srai x29, x17,  1
        srli x30, x30,  3
        slt  x31, x18,  x19
        sltu x5,  x30,  x31
        addi x6,  x6,  -7
        xori x7,  x7,  127
        andi x8,  x8,  255
        ori  x9,  x9,  63

###############################################################
# 7) Another simultaneous-finish block (carefully spaced)
###############################################################
        mul    x10, x2,  x7
        mulh   x11, x18, x7
        add    x12, x4,  x5     # quick
        xor    x13, x6,  x7     # quick
        mulhu  x14, x30, x6
        sub    x15, x8,  x9     # quick
        mulhsu x16, x17, x7
        and    x17, x12, x13    # quick
        or     x18, x15, x17    # quick
        sll    x19, x18, x1     # quick
        # Many quick ALUs clustered to collide with MUL completions

###############################################################
# 8) Big ALU flood followed by MUL flood (queue-full behavior)
###############################################################
        add  x20, x1,  x2
        sub  x21, x3,  x4
        xor  x22, x5,  x6
        and  x23, x7,  x8
        or   x24, x9,  x10
        sll  x25, x11, x1
        srl  x26, x12, x1
        sra  x27, x16, x1
        slt  x28, x17, x2
        sltu x29, x28, x27
        addi x30, x30,   1
        xori x31, x31,  31
        andi x5,  x5,  255
        ori  x6,  x6,   63
        slli x7,  x7,    2
        srli x8,  x8,    2
        srai x9,  x16,   2
        add  x10, x10,  x10
        sub  x11, x11,  x1
        xor  x12, x12,  x2
        and  x13, x13,  x3
        or   x14, x14,  x4
        sll  x15, x15,  x1
        srl  x5,  x5,   x1
        sra  x6,  x6,   x1

        mul    x7,  x1,  x2
        mulh   x8,  x16, x2
        mulhu  x9,  x30, x3
        mulhsu x10, x17, x4
        mul    x11, x5,  x6
        mulh   x12, x18, x7
        mulhu  x13, x29, x8
        mulhsu x14, x19, x9
        mul    x15, x10, x11
        mulh   x20, x21, x12
        mulhu  x21, x22, x13
        mulhsu x22, x23, x14
        mul    x23, x24, x25
        mulh   x24, x26, x27
        mulhu  x25, x28, x29
        mulhsu x26, x30, x31

###############################################################
# 9) Long dependency ladders interleaved with MUL waves
###############################################################
        add  x5,  x5,  x1
        add  x6,  x5,  x1
        add  x7,  x6,  x1
        add  x8,  x7,  x1
        add  x9,  x8,  x1
        add  x10, x9,  x1
        add  x11, x10, x1
        add  x12, x11, x1
        add  x13, x12, x1
        add  x14, x13, x1

        mul  x15, x14, x2
        mulh x16, x15, x3
        mul  x17, x16, x4
        mulhu x18, x17, x5
        mulhsu x19, x18, x6

        # Quick ALUs that complete but should stall on WB when MUL finishes together
        xor  x20, x5,  x6
        and  x21, x6,  x7
        or   x22, x7,  x8
        sub  x23, x8,  x9
        add  x24, x9,  x10

###############################################################
# 10) More simultaneous-finish constructs (density burst)
###############################################################
        mul   x25, x3,  x4
        mul   x26, x4,  x5
        mul   x27, x5,  x6
        mul   x28, x6,  x7
        add   x10, x1,  x2
        add   x11, x2,  x3
        add   x12, x3,  x4
        add   x13, x4,  x5
        add   x14, x5,  x6
        add   x15, x6,  x7
        xor   x20, x10, x11
        and   x21, x12, x13
        or    x22, x14, x15
        sll   x23, x22, x1
        srl   x24, x23, x1
        sra   x25, x16, x1

###############################################################
# 11) Final verification waves (mixed signed/unsigned mul variants)
###############################################################
        mul    x5,  x1,  x16
        mulh   x6,  x16, x1
        mulhsu x7,  x16, x2
        mulhu  x8,  x30, x31
        mul    x9,  x25, x26
        mulh   x10, x17, x18
        mulhsu x11, x19, x20
        mulhu  x12, x28, x29

        addi x13, x13,  7
        addi x14, x14, -7
        xori x15, x15,  85
        andi x5,  x5,  255
        ori  x6,  x6,   63
        slli x7,  x7,    1
        srli x8,  x8,    1
        srai x9,  x16,   1
        slt  x10, x17,  x18
        sltu x11, x28,  x27

###############################################################
# Drain (stay here for wave capture)
###############################################################
done:
        addi x0, x0, 0       # NOP
        slti x0, x0, -256
