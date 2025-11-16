    .section .bss
    .align 4
mem_area:
    .space 256     # enlarge as needed

    
    .section .text
    .globl _start
_start:

    # Base pointer
    #la      x1, mem_area          # pointer to test region
    lui   x1, %hi(mem_area)
    addi  x1, x1, %lo(mem_area)


    # lui  x1, %hi(mem_area) # load upper bytes of DATA_SECTION address into register addr_reg
    # addi x1, x1, %lo(mem_area) # load lower bytes of DATA_SECTION into register addr_reg

    # Some pattern sources
    #li      x2, 0xAAAAAAAA
    lui     x2, 0xAAAAA        # upper 20 bits = 0xAAAAA
    addi    x2, x2, -1366      # low 12 bits = 0xAAA = 2730, sign-extended as -1366 (0xAAA - 4096)

    #li      x3, 0x55555555
    lui     x3, 0x55555
    addi    x3, x3, 1365       # low 12 bits = 0x555 = 1365

    #li      x4, 0x12345678
    lui     x4, 0x12345
    addi    x4, x4, 1656       # low 12 bits = 0x678 = 1656

    #li      x5, 0xDEADBEEF
    lui     x5, 0xDEADB
    addi    x5, x5, -273       # low 12 bits = 0xEEF = 3823 → 3823 - 4096 = -273


    # Word stores
    sw      x2, 0(x1) #10
    sw      x3, 4(x1) #11
    sw      x4, 8(x1) #12
    sw      x5, 12(x1)#13

    # Word loads + XOR rewrite
    lw      x6, 0(x1)
    # lw      x7, 4(x1)
    # lw      x8, 8(x1)   #16
    # lw      x9, 12(x1)    

    xor     x6, x6, x3
    xor     x7, x7, x4
    xor     x8, x8, x5
    xor     x9, x9, x2

    # sw      x6, 0(x1)
    # sw      x7, 4(x1)
    # sw      x8, 8(x1)
    # sw      x9, 12(x1)

    # # Halfword store/load mixed sign/zero extension
    # sh      x2, 16(x1)
    # sh      x3, 18(x1)
    # lhu     x10, 16(x1)           # zero-extend
    # lh      x11, 18(x1)           # sign-extend
    # add     x10, x10, x11
    # sw      x10, 20(x1)

    # # Byte store/load mixed sign/zero extension
    # sb      x4, 24(x1)
    # sb      x5, 25(x1)
    # lbu     x12, 24(x1)
    # lb      x13, 25(x1)
    # add     x12, x12, x13
    # sw      x12, 28(x1)

    # # Overlapping writes
    # sw      x2, 32(x1)
    # sh      x3, 32(x1)            # lower half rewrite
    # sb      x4, 33(x1)            # byte rewrite
    # lw      x14, 32(x1)
    # sw      x14, 36(x1)

    # Optional: misaligned (uncomment only if core supports unaligned)
    # sw      x5, 33(x1)
    # lw      x15, 33(x1)

    # # End: store a known final signature
    # li      x16, 0xCAFEBABE
    # sw      x16, 40(x1)

    # Done: fall off (or ecall if you want)
    # ecall
halt:
    slti x0, x0, -256