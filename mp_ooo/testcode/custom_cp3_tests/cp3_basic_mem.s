.align 4

.section .data
ram_section:
    # Data stuff you tryna load from/store to
    .word 0xBEEFAAAA
    .word 0x1111ECEB
    .word 0xABCD2222
    .word 0xCCCC1234
    .word 0x98765432
    .word 0x12121212
    .word 0xFFFFFFFF
    .word 0x12345678


.section .text
.globl _start

_start:
# --------------------------------------
# Register Initialization
# --------------------------------------
    li x1,  5
    li x2,  7
    li x3,  0
    li x4,  100
    li x5,  200
    li x6,  -3
    li x7,  15
    li x8,  12
    li x9,  8
    li x10, 2
    li x11, 0
    li x12, 50
    li x13, -5
    li x14, 1
    li x15, 9

# --------------------------------------
# Simple ALU Immediate Instructions
# --------------------------------------
    addi x16, x1, 10       # 5 + 10 = 15
    slti x17, x1, 6        # 1 if 5<6
    sltiu x18, x1, 6       # same result, unsigned
    xori x19, x2, 3        # 7 XOR 3 = 4
    ori  x20, x3, 1        # 0 | 1 = 1
    andi x21, x5, 255      # 200 & 255 = 200

    lui  x31, %hi(ram_section) # load upper bytes of DATA_SECTION address into register addr_reg
    addi x31, x31, %lo(ram_section) # load lower bytes of DATA_SECTION into register addr_reg

    sw x15, 0(x31)

    lw x31, 0(x31)

    #sw x20, 0(x0)

    slli x22, x14, 3       # 1 << 3 = 8
    srli x23, x5, 2        # 200 >> 2 = 50
    srai x24, x6, 1        # -3 >> 1 = -2 (arith)

# --------------------------------------
# Register ALU Instructions
# --------------------------------------
    add x25, x1, x2        # 12
    sub x26, x5, x4        # 100
    sll x27, x9, x10       # 8 << 2 = 32
    slt x28, x6, x5        # 1
    sltu x29, x13, x14     # compare unsigned (-5 vs 1)
    xor x30, x7, x8        # 15 XOR 12 = 3
    srl x31, x5, x10       # 200 >> 2 = 50
    sra x8, x6, x10        # -3 >> 2 = -1
    or  x9, x7, x8         # OR of 15 and -1 = -1
    and x10, x5, x7        # 200 & 15 = 8

# --------------------------------------
# Multiplication and Division (RV32M)
# --------------------------------------
    mul x11, x1, x2        # 5 * 7 = 35
    mulh x12, x1, x6       # signed high part
    mulhu x13, x5, x2      # unsigned high part
    div x14, x5, x1        # 200 / 5 = 40
    rem x15, x5, x1        # 200 % 5 = 0
    div x16, x1, x11       # 5 / 35 = 0
    rem x17, x1, x11       # 5 % 35 = 5
    div x18, x1, x0        # DIV by 0 → -1
    rem x19, x1, x0        # REM by 0 → dividend (5)

# --------------------------------------
# Out-of-Order Independence Stress Test
# --------------------------------------
    mul x20, x2, x5        # long-latency MUL
    add x21, x3, x4        # should resolve before MUL
    xor x22, x5, x6
    sll x23, x7, x10
    and x24, x8, x15
    sub x25, x5, x6
    div x26, x5, x10       # another long-latency DIV

# --------------------------------------
# Dependent Chain (in-order within dependency)
# --------------------------------------
    addi x27, x25, 1
    addi x28, x27, 1
    addi x29, x28, 1
    addi x30, x29, 1
    addi x31, x30, 1

# --------------------------------------
# NOP Padding
# --------------------------------------
    nop
    nop
    nop
    nop
    nop

# --------------------------------------
# End
# --------------------------------------
halt:
    slti x0, x0, -256


