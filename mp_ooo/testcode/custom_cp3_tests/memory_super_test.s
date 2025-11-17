    .section .bss
    .align 4
mem_area:
    .space 16384    # 16 KB test region


    .section .text
    .globl _start
_start:

    # Base pointer: x1 = &mem_area
    lui   x1, %hi(mem_area)
    addi  x1, x1, %lo(mem_area)

    # x10 = word region base (&mem_area +   0)
    addi    x10, x1, 0

    # x11 = halfword region (&mem_area + 512)
    addi    x11, x1, 512

    # x12 = byte region (&mem_area + 1024)
    addi    x12, x1, 1024

    # x13 = mixed region (&mem_area + 1536)
    addi    x13, x1, 1536


    ############################################################
    # Seed some registers with patterns using simple immediates
    ############################################################

    addi    x1,  x0, 1
    addi    x2,  x0, 2
    addi    x3,  x0, 3
    addi    x4,  x0, 4
    addi    x5,  x0, 5
    addi    x6,  x0, 6
    addi    x7,  x0, 7
    addi    x8,  x0, 8
    addi    x9,  x0, 9

    # some wider patterns via LUI/ADDI (still simple)
    lui     x14, 0x0000F        # 0x0000F000  #17
    addi    x14, x14, 0x0F0     # 0x0000F0F0
    lui     x15, 0x0000A        # 0x0000A000
    addi    x15, x15, 0x0A0     # 0x0000A0A0
    lui     x16, 0x00005        # 0x00005000
    addi    x16, x16, 0x050     # 0x00005050
    lui     x17, 0x0000C        # 0x0000C000
    addi    x17, x17, 0x0C0     # 0x0000C0C0

    ############################################################
    # WORD REGION: write a block of words with simple patterns
    ############################################################

    # words at base_word_region + 4*n
    sw      x1,   0(x10)   #25
    sw      x2,   4(x10)
    sw      x3,   8(x10)
    sw      x4,  12(x10)
    sw      x5,  16(x10)
    sw      x6,  20(x10)
    sw      x7,  24(x10)
    sw      x8,  28(x10)

    # reload and mix them a bit
    lw      x18,  0(x10)
    lw      x19,  4(x10)
    lw      x20,  8(x10)
    lw      x21, 12(x10)
    lw      x22, 16(x10)
    lw      x23, 20(x10)
    lw      x24, 24(x10)
    lw      x25, 28(x10)

    add     x18, x18, x19
    add     x19, x20, x21
    xor     x20, x22, x23
    or      x21, x24, x25
    and     x22, x18, x21
    sub     x23, x19, x20
    add     x24, x22, x23
    xor     x25, x24, x18

    sw      x18, 32(x10)
    sw      x19, 36(x10)
    sw      x20, 40(x10)
    sw      x21, 44(x10)
    sw      x22, 48(x10)
    sw      x23, 52(x10)
    sw      x24, 56(x10)
    sw      x25, 60(x10)

    ############################################################
    # More word traffic with ALU/M-extension interactions
    ############################################################

    # multiply some patterns
    mul     x26, x14, x1
    mul     x27, x15, x2
    mul     x28, x16, x3
    mul     x29, x17, x4

    sw      x26, 64(x10)
    sw      x27, 68(x10)
    sw      x28, 72(x10)
    sw      x29, 76(x10)

    # mixed add/mul/div on values loaded from memory
    lw      x5,  64(x10)
    lw      x6,  68(x10)
    lw      x7,  72(x10)
    lw      x8,  76(x10)

    add     x5, x5, x6
    sub     x6, x7, x8
    mul     x7, x5, x1
    mulh    x8, x6, x2

    # div/rem with non-zero divisors (no trap)
    addi    x9, x0, 7
    div     x5, x5, x9
    rem     x6, x6, x9
    divu    x7, x7, x9
    remu    x8, x8, x9

    sw      x5,  80(x10)
    sw      x6,  84(x10)
    sw      x7,  88(x10)
    sw      x8,  92(x10)

    # more loads to force RAW on address calculation and data
    addi    x10, x10, 96       # move base_word_region forward (still 4-byte aligned)
    sw      x5,   0(x10)
    sw      x6,   4(x10)
    sw      x7,   8(x10)
    sw      x8,  12(x10)

    lw      x18,  0(x10)
    lw      x19,  4(x10)
    lw      x20,  8(x10)
    lw      x21, 12(x10)

    xor     x18, x18, x19
    xor     x19, x20, x21
    xor     x20, x18, x19
    xor     x21, x20, x18

    sw      x18, 16(x10)
    sw      x19, 20(x10)
    sw      x20, 24(x10)
    sw      x21, 28(x10)

    ############################################################
    # HALFWORD REGION: dense LH/LHU/SH traffic, aligned
    ############################################################

    # basic halfword writes (2-byte aligned offsets)
    addi    x1, x0, 0x007F
    addi    x2, x0, 0x00FF
    li    x3, 0xFF01    # sign-extended negative halfword for LH
    addi    x4, x0, 0x00AA
    addi    x5, x0, 0x0055
    li    x6, 0x7F00
    li    x7, 0x8001    # negative

    sh      x1,   0(x11)
    sh      x2,   2(x11)
    sh      x3,   4(x11)
    sh      x4,   6(x11)
    sh      x5,   8(x11)
    sh      x6,  10(x11)
    sh      x7,  12(x11)

    # sign-extended vs zero-extended loads
    lh      x18,  0(x11)
    lhu     x19,  0(x11)
    lh      x20,  2(x11)
    lhu     x21,  2(x11)
    lh      x22,  4(x11)
    lhu     x23,  4(x11)
    lh      x24,  6(x11)
    lhu     x25,  6(x11)

    # write back combinations
    add     x26, x18, x19
    sub     x27, x20, x21
    xor     x28, x22, x23
    or      x29, x24, x25

    sh      x26, 14(x11)
    sh      x27, 16(x11)
    sh      x28, 18(x11)
    sh      x29, 20(x11)

    # more halfword traffic with address arithmetic
    addi    x11, x11,  22      # move base_half_region forward (still even)
    addi    x30, x0,  123
    addi    x31, x0, -45

    sh      x30,  0(x11)
    sh      x31,  2(x11)
    lh      x18,  0(x11)
    lh      x19,  2(x11)

    add     x20, x18, x19
    sub     x21, x18, x19
    sh      x20,  4(x11)
    sh      x21,  6(x11)

    # mix with M-extension on halfword values
    lh      x22,  4(x11)
    lh      x23,  6(x11)

    mul     x24, x22, x1
    mulh    x25, x23, x2
    div     x24, x24, x9
    rem     x25, x25, x9

    sh      x24,  8(x11)
    sh      x25, 10(x11)

    ############################################################
    # BYTE REGION: LB/LBU/SB patterns (sign and zero extension)
    ############################################################

    # bytes at offsets 0..15
    addi    x1, x0, 0x7F       # +127
    addi    x2, x0, 0x80       # -128 as 8-bit
    addi    x3, x0, 0xFF       # -1 as 8-bit
    addi    x4, x0, 0x01
    addi    x5, x0, 0xAA
    addi    x6, x0, 0x55
    addi    x7, x0, 0x0F
    addi    x8, x0, 0xF0

    sb      x1,  0(x12)
    sb      x2,  1(x12)
    sb      x3,  2(x12)
    sb      x4,  3(x12)
    sb      x5,  4(x12)
    sb      x6,  5(x12)
    sb      x7,  6(x12)
    sb      x8,  7(x12)
    sb      x1,  8(x12)
    sb      x2,  9(x12)
    sb      x3, 10(x12)
    sb      x4, 11(x12)
    sb      x5, 12(x12)
    sb      x6, 13(x12)
    sb      x7, 14(x12)
    sb      x8, 15(x12)

    # read back with LB/LBU to stress sign extension logic
    lb      x18,  0(x12)
    lbu     x19,  0(x12)
    lb      x20,  1(x12)
    lbu     x21,  1(x12)
    lb      x22,  2(x12)
    lbu     x23,  2(x12)
    lb      x24,  3(x12)
    lbu     x25,  3(x12)
    lb      x26,  4(x12)
    lbu     x27,  4(x12)
    lb      x28,  5(x12)
    lbu     x29,  5(x12)
    lb      x30,  6(x12)
    lbu     x31,  6(x12)

    # combine and write again, overlapping addresses
    add     x18, x18, x19
    sub     x20, x20, x21
    xor     x22, x22, x23
    or      x24, x24, x25
    and     x26, x26, x27
    add     x28, x28, x29
    xor     x30, x30, x31

    sb      x18, 16(x12)
    sb      x20, 17(x12)
    sb      x22, 18(x12)
    sb      x24, 19(x12)
    sb      x26, 20(x12)
    sb      x28, 21(x12)
    sb      x30, 22(x12)

    # more loads after modifying bytes
    lb      x5,  16(x12)
    lbu     x6,  17(x12)
    lb      x7,  18(x12)
    lbu     x8,  19(x12)
    lb      x9,  20(x12)
    lbu     x14, 21(x12)
    lb      x15, 22(x12)

    # store them again shifted, to different bytes
    slli    x5,  x5, 1
    slli    x6,  x6, 2
    slli    x7,  x7, 3
    slli    x8,  x8, 4
    slli    x9,  x9, 5
    slli    x14, x14, 6
    slli    x15, x15, 7

    sb      x5,  23(x12)
    sb      x6,  24(x12)
    sb      x7,  25(x12)
    sb      x8,  26(x12)
    sb      x9,  27(x12)
    sb      x14, 28(x12)
    sb      x15, 29(x12)

    ############################################################
    # Mixed REGION: combine word/half/byte accesses on same area
    ############################################################

    # x13 is base for mixed tests (0x00010600)
    # lay down some words first
    addi    x1,  x0, 11
    addi    x2,  x0, 22
    addi    x3,  x0, 33
    addi    x4,  x0, 44
    addi    x5,  x0, 55
    addi    x6,  x0, 66
    addi    x7,  x0, 77
    addi    x8,  x0, 88

    sw      x1,   0(x13)
    sw      x2,   4(x13)
    sw      x3,   8(x13)
    sw      x4,  12(x13)
    sw      x5,  16(x13)
    sw      x6,  20(x13)
    sw      x7,  24(x13)
    sw      x8,  28(x13)

    # now overwrite lower / upper halves with SH, preserving alignment
    li    x9,  0x1234
    li    x14, 0x5678
    li    x15, 0x9ABC
    li    x16, 0xDEF0

    # overwrite lower half of each word
    sh      x9,   0(x13)
    sh      x14,  4(x13)
    sh      x15,  8(x13)
    sh      x16, 12(x13)

    # overwrite upper half of each word (offset +2)
    sh      x14,  2(x13)
    sh      x15,  6(x13)
    sh      x16, 10(x13)
    sh      x9,  14(x13)

    # load as words and as halfwords to stress forwarding + alignment
    lw      x18,  0(x13)
    lw      x19,  4(x13)
    lw      x20,  8(x13)
    lw      x21, 12(x13)

    lh      x22,  0(x13)
    lh      x23,  2(x13)
    lh      x24,  4(x13)
    lh      x25,  6(x13)
    lh      x26,  8(x13)
    lh      x27, 10(x13)
    lh      x28, 12(x13)
    lh      x29, 14(x13)

    # combine and write more words further into region
    add     x18, x18, x22
    add     x19, x19, x24
    add     x20, x20, x26
    add     x21, x21, x28

    sub     x22, x23, x25
    sub     x23, x27, x29

    sw      x18, 32(x13)
    sw      x19, 36(x13)
    sw      x20, 40(x13)
    sw      x21, 44(x13)
    sw      x22, 48(x13)
    sw      x23, 52(x13)

    # overlay bytes inside these words
    addi    x30, x0, 0x01
    addi    x31, x0, 0xFE   # -2 as 8-bit
    sb      x30, 32(x13)
    sb      x31, 33(x13)
    sb      x30, 34(x13)
    sb      x31, 35(x13)
    sb      x30, 36(x13)
    sb      x31, 37(x13)
    sb      x30, 38(x13)
    sb      x31, 39(x13)

    lb      x5,  32(x13)
    lbu     x6,  33(x13)
    lb      x7,  34(x13)
    lbu     x8,  35(x13)
    lb      x9,  36(x13)
    lbu     x14, 37(x13)
    lb      x15, 38(x13)
    lbu     x16, 39(x13)

    add     x17, x5, x6
    add     x18, x7, x8
    add     x19, x9, x14
    add     x20, x15, x16

    sw      x17, 56(x13)
    sw      x18, 60(x13)
    sw      x19, 64(x13)
    sw      x20, 68(x13)

    ############################################################
    # More stress: stride through word region with dependent addr
    ############################################################

    # use x10 as running pointer through a big window of words
    #addi    x10, x10, 0x800      # new region at 0x00010800
    addi    x10, x10, 2047
    addi    x10, x10, 1


    addi    x1, x0, 100
    addi    x2, x0, 200
    addi    x3, x0, 300
    addi    x4, x0, 400

    # pattern: store, load-back, modify, store again, advancing pointer
    sw      x1,   0(x10)
    lw      x5,   0(x10)
    add     x5,  x5, x2
    sw      x5,   4(x10)

    addi    x10, x10, 8

    sw      x2,   0(x10)
    lw      x6,   0(x10)
    sub     x6,  x6, x3
    sw      x6,   4(x10)

    addi    x10, x10, 8

    sw      x3,   0(x10)
    lw      x7,   0(x10)
    xor     x7,  x7, x4
    sw      x7,   4(x10)

    addi    x10, x10, 8

    sw      x4,   0(x10)
    lw      x8,   0(x10)
    add     x8,  x8, x1
    sw      x8,   4(x10)

    addi    x10, x10, 8

    # repeat style manually a bit more (still no branches)
    sw      x5,   0(x10)
    lw      x9,   0(x10)
    mul     x9,  x9, x2
    sw      x9,   4(x10)

    addi    x10, x10, 8

    sw      x6,   0(x10)
    lw      x14,  0(x10)
    mulh    x14, x14, x3
    sw      x14,  4(x10)

    addi    x10, x10, 8

    sw      x7,   0(x10)
    lw      x15,  0(x10)
    div     x15, x15, x1
    sw      x15,  4(x10)

    addi    x10, x10, 8

    sw      x8,   0(x10)
    lw      x16,  0(x10)
    rem     x16, x16, x2
    sw      x16,  4(x10)

    addi    x10, x10, 8

    ############################################################
    # Halfword striding: packed structure-style access
    ############################################################
    #addi    x11, x11, 0xA00      # 0x00010A00, even
    addi    x11, x11, 2047
    addi    x11, x11, 256
    addi    x11, x11, 257


    addi    x1, x0, 10
    addi    x2, x0, 20
    addi    x3, x0, 30
    addi    x4, x0, 40

    sh      x1,  0(x11)
    sh      x2,  2(x11)
    sh      x3,  4(x11)
    sh      x4,  6(x11)

    lh      x5,  0(x11)
    lh      x6,  2(x11)
    lh      x7,  4(x11)
    lh      x8,  6(x11)

    add     x9,  x5, x6
    add     x14, x7, x8
    sh      x9,   8(x11)
    sh      x14, 10(x11)

    lhu     x15,  8(x11)
    lhu     x16, 10(x11)
    sub     x17, x15, x16
    sh      x17, 12(x11)

    lh      x18, 12(x11)
    mul     x19, x18, x1
    sh      x19, 14(x11)

    ############################################################
    # Byte striding: simulate char arrays / packed bytes
    ############################################################
    #addi    x12, x12, 0xC00      # 0x00010C00
    addi    x12, x12, 2047
    addi    x12, x12, 513
    addi    x12, x12, 512


    addi    x1, x0, 1
    addi    x2, x0, 2
    addi    x3, x0, 3
    addi    x4, x0, 4
    addi    x5, x0, 5
    addi    x6, x0, 6
    addi    x7, x0, 7
    addi    x8, x0, 8

    sb      x1,  0(x12)
    sb      x2,  1(x12)
    sb      x3,  2(x12)
    sb      x4,  3(x12)
    sb      x5,  4(x12)
    sb      x6,  5(x12)
    sb      x7,  6(x12)
    sb      x8,  7(x12)

    lb      x9,  0(x12)
    lb      x14, 1(x12)
    lb      x15, 2(x12)
    lb      x16, 3(x12)
    lb      x17, 4(x12)
    lb      x18, 5(x12)
    lb      x19, 6(x12)
    lb      x20, 7(x12)

    add     x21, x9,  x14
    add     x22, x15, x16
    add     x23, x17, x18
    add     x24, x19, x20

    sb      x21,  8(x12)
    sb      x22,  9(x12)
    sb      x23, 10(x12)
    sb      x24, 11(x12)

    lbu     x25,  8(x12)
    lbu     x26,  9(x12)
    lbu     x27, 10(x12)
    lbu     x28, 11(x12)

    xor     x29, x25, x26
    xor     x30, x27, x28
    sb      x29, 12(x12)
    sb      x30, 13(x12)

    ############################################################
    # Tail: straight-line NOPs (addi x0,x0,0) – no branches
    ############################################################

    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0
    addi    x0, x0, 0

halt:
    slti x0, x0, -256