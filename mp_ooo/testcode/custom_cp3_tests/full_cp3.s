    .section .bss
    .align 4
mem_area:
    .space 256     # scratch region for signatures / results

    .section .text
    .align 4
    .globl _start

_start:
    ################################################################
    # Setup: base pointer to mem_area in x1
    ################################################################
    lui     x1, %hi(mem_area)
    addi    x1, x1, %lo(mem_area)

    ################################################################
    # 0) AUIPC / PC check (assumes PC starts at 0xAAAAA000)
    #    We check that high 20 bits of PC are 0xAAAAA
    ################################################################
    auipc   x20, 0            # x20 = current PC
    srli    x21, x20, 12      # high 20 bits
    li      x22, 0xAAAAA
    li      x23, 0x11111111   # "PC good" signature
    bne     x21, x22, pc_bad
pc_good:
    sw      x23, 0(x1)
    j       pc_done

pc_bad:
    li      x23, 0xDEAD0001   # "PC bad" signature
    sw      x23, 0(x1)

pc_done:
    ################################################################
    # 1) Basic RV32I ALU + immediate tests
    ################################################################
    # x2 = 5, x3 = -3
    li      x2, 5
    li      x3, -3

    # ADD / SUB
    add     x4, x2, x3        # 5 + (-3) = 2
    sub     x5, x2, x3        # 5 - (-3) = 8

    # SLT / SLTU
    slt     x6, x3, x2        # -3 < 5 => 1
    sltu    x7, x3, x2        # unsigned(-3) > 5 => 0

    # Logical ops
    xor     x8, x2, x3
    or      x9, x2, x3
    and     x10, x2, x3

    # Immediate ops (small immediates only)
    addi    x11, x2, 10       # 5 + 10 = 15
    slti    x12, x3, -1       # -3 < -1 = 1
    sltiu   x13, x3, -1       # unsigned(-3) < unsigned(-1) = 1
    xori    x14, x2, 0xF
    ori     x15, x2, 0xF
    andi    x16, x2, 0xF

    # Shifts (reg)
    sll     x17, x2, x0       # 5 << 0 = 5
    srl     x18, x2, x0       # 5 >> 0 = 5
    sra     x19, x3, x0       # -3 >> 0 = -3

    # Shifts (imm) – use small immediates
    slli    x17, x2, 1        # 5 << 1 = 10
    srli    x18, x2, 1        # 5 >> 1 = 2
    srai    x19, x3, 1        # -3 >> 1 = -2 (arith)

    # Store ALU test signatures at offsets 4..(4+?)
    sw      x4,  4(x1)
    sw      x5,  8(x1)
    sw      x6, 12(x1)
    sw      x7, 16(x1)
    sw      x8, 20(x1)
    sw      x9, 24(x1)
    sw      x10, 28(x1)
    sw      x11, 32(x1)
    sw      x12, 36(x1)
    sw      x13, 40(x1)
    sw      x14, 44(x1)
    sw      x15, 48(x1)
    sw      x16, 52(x1)
    sw      x17, 56(x1)
    sw      x18, 60(x1)
    sw      x19, 64(x1)

    ################################################################
    # 2) Memory tests: LW / SW / LH / LHU / LB / LBU / SH / SB
    ################################################################
    # Patterns
    li      x2, 0xAAAAAAAA
    li      x3, 0x55555555
    li      x4, 0x12345678
    li      x5, 0xDEADBEEF

    # word stores
    sw      x2,  68(x1)
    sw      x3,  72(x1)
    sw      x4,  76(x1)
    sw      x5,  80(x1)

    # word loads + XOR rewrite
    lw      x6,  68(x1)
    lw      x7,  72(x1)
    lw      x8,  76(x1)
    lw      x9,  80(x1)

    xor     x6, x6, x3        # mix patterns
    xor     x7, x7, x4
    xor     x8, x8, x5
    xor     x9, x9, x2

    sw      x6,  68(x1)
    sw      x7,  72(x1)
    sw      x8,  76(x1)
    sw      x9,  80(x1)

    # Halfword store/load mixed sign/zero extension
    # Use values that exercise sign bit
    li      x2, 0x0000FFF0    # low half negative if treated signed
    li      x3, 0x0000000F

    sh      x2, 84(x1)        # store low 16 bits = 0xFFF0
    sh      x3, 86(x1)        # store low 16 bits = 0x000F

    lhu     x10, 84(x1)       # 0x0000FFF0
    lh      x11, 86(x1)       # 0x000F

    add     x10, x10, x11
    sw      x10, 88(x1)

    # Byte store/load mixed sign/zero extension
    li      x4, 0x00000080    # 0x80 has sign bit set as byte
    li      x5, 0x0000007F

    sb      x4, 92(x1)        # store 0x80
    sb      x5, 93(x1)        # store 0x7F

    lbu     x12, 92(x1)       # 0x00000080
    lb      x13, 93(x1)       # 0x0000007F

    add     x12, x12, x13     # combined byte test
    sw      x12, 96(x1)

    # Overlapping writes: SW -> SH -> SB -> LW
    li      x2, 0x11223344
    li      x3, 0x0000ABCD
    li      x4, 0x000000EF

    sw      x2, 100(x1)
    sh      x3, 100(x1)       # overwrite low half
    sb      x4, 101(x1)       # overwrite low byte

    lw      x14, 100(x1)
    sw      x14, 104(x1)

    ################################################################
    # 3) Branch tests: BEQ/BNE/BLT/BGE/BLTU/BGEU
    ################################################################
    # Simple loop using BNE
    li      x10, 0            # counter
    li      x11, 5
branch_loop:
    addi    x10, x10, 1
    addi    x11, x11, -1
    bne     x11, x0, branch_loop   # loop 5 times

    # x10 should be 5
    sw      x10, 108(x1)

    # BLT / BGE
    li      x12, -10
    li      x13, 20
    li      x14, 0xABCDEF00

    blt     x12, x13, blt_taken
    li      x14, 0xBAD00001
    j       blt_done
blt_taken:
    li      x14, 0x1234ABCD
blt_done:
    sw      x14, 112(x1)

    # BLTU / BGEU: unsigned compare
    li      x15, -1           # 0xFFFFFFFF
    li      x16, 1
    li      x17, 0xCAF00000

    bltu    x16, x15, bltu_taken
    li      x17, 0xBAD00002
    j       bltu_done
bltu_taken:
    li      x17, 0xCAFEBABE
bltu_done:
    sw      x17, 116(x1)

    # BEQ exact-match test
    li      x18, 123
    li      x19, 123
    li      x20, 0xFACE0000

    beq     x18, x19, beq_taken
    li      x20, 0xBAD00003
    j       beq_done
beq_taken:
    li      x20, 0xFACEB00C
beq_done:
    sw      x20, 120(x1)

    ################################################################
    # 4) JAL / JALR tests (simple subroutine with return value)
    ################################################################
    # Use JAL to call, JALR to return.
    la      x2, func_entry       # function address in x2
    jal     x5, func_entry       # x5 = return address

func_returned:
    # func will place a result in x6
    sw      x6, 124(x1)

    ################################################################
    # 5) M-extension tests: MUL*, DIV*, REM* including divide-by-zero
    ################################################################
    # Basic MUL
    li      x20, 6
    li      x21, 7
    mul     x22, x20, x21        # 42
    sw      x22, 128(x1)

    # MULH/MULHU with 0x10000000 * 0x10 => 0x00000001_00000000
    li      x20, 0x10000000
    li      x21, 0x10
    mul     x22, x20, x21        # low 32 bits = 0x00000000
    mulh    x23, x20, x21        # high signed = 0x00000001
    mulhu   x24, x20, x21        # high unsigned = 0x00000001
    sw      x22, 132(x1)
    sw      x23, 136(x1)
    sw      x24, 140(x1)

    # MULHSU: negative * positive
    li      x20, -2
    li      x21, 0x80000000      # large positive, unsigned
    mulhsu  x25, x20, x21        # check sign handling
    sw      x25, 144(x1)

    # DIV / REM normal
    li      x20, 20
    li      x21, 6
    div     x22, x20, x21        # =3
    rem     x23, x20, x21        # =2
    sw      x22, 148(x1)
    sw      x23, 152(x1)

    # DIVU / REMU normal
    divu    x24, x20, x21
    remu    x25, x20, x21
    sw      x24, 156(x1)
    sw      x25, 160(x1)

    # DIV / REM with negative dividend
    li      x20, -20
    li      x21, 6
    div     x22, x20, x21        # trunc toward zero => -3
    rem     x23, x20, x21        # => -2
    sw      x22, 164(x1)
    sw      x23, 168(x1)

    ################################################################
    # Divide-by-zero behavior:
    #   DIV  x,y,0  -> -1
    #   DIVU x,y,0  -> 0xFFFFFFFF
    #   REM  x,y,0  -> x
    #   REMU x,y,0  -> x
    ################################################################
    li      x20, 123456789
    li      x21, 0

    div     x22, x20, x21
    divu    x23, x20, x21
    rem     x24, x20, x21
    remu    x25, x20, x21

    sw      x22, 172(x1)     # expect 0xFFFFFFFF
    sw      x23, 176(x1)     # expect 0xFFFFFFFF
    sw      x24, 180(x1)     # expect original x20
    sw      x25, 184(x1)     # expect original x20

    ################################################################
    # 6) LUI / AUIPC constant building
    ################################################################
    # Use LUI + ADDI to form a known constant and store it.
    lui     x26, 0x12345
    addi    x26, x26, 0x678     # combine to 0x12345678 (via standard relocation)
    sw      x26, 188(x1)

    # Another AUIPC check: PC-relative address difference
    auipc   x27, 0              # current PC
    addi    x27, x27, 8         # some offset
    sw      x27, 192(x1)

    ################################################################
    # Final signature and halt
    ################################################################
    li      x16, 0xCAFEBABE
    sw      x16, 196(x1)

halt:
    # Simple "do nothing forever" pattern
    j       halt

################################################################
# Subroutine for JAL / JALR test
################################################################
# func_entry:
#   - uses JALR to return
#   - computes a simple result: x6 = 0x13579BDF
################################################################
func_entry:
    # x5 holds return address from JAL
    li      x6, 0x13579BDF
    jalr    x0, 0(x5)           # return to caller (func_returned)
