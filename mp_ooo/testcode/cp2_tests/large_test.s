  .align 4
    .section .text
    .globl _start

###############################################################################

_start:
# -----------------------------------------------------------------------------
# Init small constants (ADDI only)
# -----------------------------------------------------------------------------
    addi x1,  x0, 1
    addi x2,  x0, 2
    addi x3,  x0, 3
    addi x4,  x0, 4
    addi x5,  x0, 5
    addi x6,  x0, 6
    addi x7,  x0, 7
    addi x8,  x0, 8
    addi x9,  x0, 9
    addi x10, x0, 10
    addi x11, x0, 11
    addi x12, x0, 12
    addi x13, x0, 13
    addi x14, x0, 14
    addi x15, x0, 15
    addi x16, x0, -1         # 0xFFFF_FFFF
    addi x17, x0, -2
    addi x18, x0, -3
    addi x19, x0, -4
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

# -----------------------------------------------------------------------------
# Block A: Baseline RAW chains with interleaved long MULs to force OoO
# -----------------------------------------------------------------------------
A0:
    add  x20, x5,  x6          # RAW producer
    mul  x24, x7,  x8          # long
    sub  x21, x20, x1          # RAW consumer
    xor  x22, x20, x2          # RAW consumer
    and  x23, x20, x3          # RAW consumer
    sll  x25, x20, x1
    srl  x26, x20, x2
    or   x27, x20, x4
    add  x28, x20, x9
    mul  x29, x20, x10         # another long uses RAW

    add  x20, x21, x22         # fold
    mul  x24, x11, x12         # keep mul busy
    add  x21, x20, x23
    xor  x22, x20, x25
    and  x23, x20, x26
    or   x27, x20, x27
    nop; nop

# -----------------------------------------------------------------------------
# Block B: WAW cascades (older long, younger quicks) + read of final value
# -----------------------------------------------------------------------------
B0:
    mul  x5,  x13, x14         # older long write to x5
    add  x5,  x1,  x2          # younger quick write
    sub  x5,  x5,  x1          # youngest quick write
    xor  x6,  x5,  x3          # must see youngest x5

    div  x10, x15, x2          # older long write to x10
    add  x10, x4,  x4          # younger quick write
    and  x10, x10, x1          # youngest quick write
    or   x7,  x10, x6          # must see youngest x10

    rem  x21, x16, x3          # older long write to x21
    add  x21, x2,  x2          # younger
    xor  x21, x21, x4          # youngest
    add  x8,  x21, x7          # must see youngest x21
    nop

# -----------------------------------------------------------------------------
# Block C: WAR hazards (reader renamed to old PR, later writer to same AR)
# -----------------------------------------------------------------------------
C0:
    mul  x24, x3,  x12         # keep long op running
    add  x22, x9,  x1          # EARLY reader: wants old x9
    add  x9,  x4,  x5          # YOUNGER writer: redefines x9
    xor  x23, x22, x9          # mix old-read with new value (WAR sensitive)

    mul  x29, x6,  x7
    add  x20, x5,  x2          # EARLY reader of x5
    add  x5,  x1,  x1          # YOUNGER writer
    sub  x21, x20, x5          # WAR sensitive
    nop

# -----------------------------------------------------------------------------
# Block D: RAR fan-out from a hot source (x10) after lots of renames
# -----------------------------------------------------------------------------
D0:
    add  x10, x1,  x2
    add  x24, x10, x10
    xor  x25, x10, x1
    and  x26, x10, x2
    or   x27, x10, x3
    sll  x28, x10, x1
    srl  x29, x10, x1
    sra  x30, x10, x1
    add  x31, x31, x10
    nop

# -----------------------------------------------------------------------------
# Block E: Full M-variant sweep (signed/unsigned mixes)
# -----------------------------------------------------------------------------
E0:
    mul     x12, x11, x12
    mulh    x13, x16, x15
    mulhu   x14, x8,  x7
    mulhsu  x15, x18, x6
    div     x16, x17, x1
    rem     x17, x17, x2
    divu    x18, x14, x3
    remu    x19, x14, x4

# Quick ALU to race ahead while the above are busy
    add  x20, x1,  x2
    xor  x21, x3,  x4
    and  x22, x5,  x6
    or   x23, x7,  x8
    sll  x24, x9,  x1
    srl  x25, x10, x1
    sra  x26, x16, x1
    nop

# -----------------------------------------------------------------------------
# Block F: Deep RAW chains across M and ALU (three independent chains)
# -----------------------------------------------------------------------------
F1:
    add  x5,  x1,  x2          # x5=3
    mul  x6,  x5,  x3          # RAW long
    add  x7,  x6,  x4
    xor  x8,  x7,  x1
    and  x9,  x8,  x2

F2:
    add  x10, x4,  x5
    mul  x11, x10, x6          # long dep chain
    add  x12, x11, x7
    sub  x13, x12, x5
    or   x14, x13, x10

F3:
    add  x15, x2,  x2
    div  x16, x15, x1          # long
    rem  x17, x16, x2
    add  x18, x17, x3
    xor  x19, x18, x4
    nop

# -----------------------------------------------------------------------------
# Block G: M edge cases
#  - divide by zero: DIV/REM define special outputs per spec
#  - signed overflow: (-2^31)/(-1) -> quotient = -2^31, rem = 0
# -----------------------------------------------------------------------------
G0:
    # Prepare edge operands entirely via ALU/shift, no big immediates
    addi x30, x0, -1           # x30 = 0xFFFF_FFFF
    slli x30, x30, 31          # x30 = 0x8000_0000  (MIN_INT: -2^31)
    addi x29, x0, -1           # x29 = -1

    # Signed overflow: MIN_INT / -1
    div  x28, x30, x29         # expect x28 = 0x8000_0000
    rem  x27, x30, x29         # expect x27 = 0

    # Divide by zero variants
    addi x23, x0, 0            # divisor = 0
    addi x22, x0, 123
    addi x21, x0, -123
    div  x26, x22, x23         # DIV by 0 -> quotient = -1 (all 1s)
    rem  x25, x22, x23         # REM by 0 -> remainder = dividend (x22)
    div  x24, x21, x23         # DIV by 0 -> -1
    rem  x23, x21, x23         # REM by 0 -> remainder = dividend (x21)

    # Unsigned div by zero (should also return 0xFFFF_FFFF, remainder=dividend)
    divu x22, x22, x0
    remu x21, x21, x0
    nop; nop

# -----------------------------------------------------------------------------
# Block H: More WAW with mixed latencies into same rd (pressure commit order)
# -----------------------------------------------------------------------------
H0:
    mul  x28, x3,  x8          # older, long
    add  x28, x1,  x1          # younger, quick
    sub  x28, x28, x2          # youngest, quick
    and  x20, x28, x3          # must see youngest x28

    div  x29, x16, x3          # older, long
    add  x29, x2,  x2          # younger
    xor  x29, x29, x1          # youngest
    or   x21, x29, x4          # must see youngest x29

    rem  x30, x17, x3          # older, long
    add  x30, x3,  x3          # younger
    add  x30, x30, x3          # youngest
    add  x22, x30, x5          # must see youngest x30
    nop

# -----------------------------------------------------------------------------
# Block I: Stress register shifts (reg-reg and imm) with realistic shift ranges
# -----------------------------------------------------------------------------
I0:
    andi x5,  x5,  31          # keep shift amounts in [0..31]
    andi x6,  x6,  31
    andi x7,  x7,  31
    sll  x23, x28, x5
    srl  x24, x28, x6
    sra  x25, x28, x7
    slli x26, x29, 1
    srli x27, x29, 2
    srai x28, x29, 3
    nop

# -----------------------------------------------------------------------------
# Block J: Interleaved bursts to fill RS/ROB (mix ALU and M)
# -----------------------------------------------------------------------------
J0:
    # Burst 1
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

    # Burst 2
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

    # Burst 3 (WAW + consumers)
    mul  x6,  x4,  x8          # older long to x6
    add  x6,  x1,  x2          # younger quick to x6
    sub  x6,  x6,  x1          # youngest quick to x6
    xor  x7,  x7,  x6          # read newest x6
    nop; nop

# -----------------------------------------------------------------------------
# Block K: Long chains with explicit back-to-back hazards
# -----------------------------------------------------------------------------
K0:
    # Chain A
    add  x5,  x1,  x2
    add  x6,  x5,  x3
    mul  x7,  x6,  x4
    add  x8,  x7,  x5
    sub  x9,  x8,  x6
    xor  x10, x9,  x7
    and  x11, x10, x8
    or   x12, x11, x9

    # Chain B
    add  x13, x2,  x3
    mul  x14, x13, x5
    div  x15, x14, x1
    rem  x16, x15, x2
    add  x17, x16, x4
    xor  x18, x17, x3
    and  x19, x18, x6
    or   x20, x19, x7
    nop

# -----------------------------------------------------------------------------
# Block L: Many WARs (early readers + later redefs) under long FU pressure
# -----------------------------------------------------------------------------
L0:
    mul  x24, x10, x11
    add  x26, x5,  x3          # EARLY read of x5
    add  x5,  x2,  x2          # YOUNGER redefine x5
    sub  x27, x26, x5          # WAR-sensitive

    mul  x25, x8,  x9
    add  x28, x9,  x4          # EARLY read of x9
    add  x9,  x1,  x1          # YOUNGER redefine x9
    xor  x29, x28, x9          # WAR-sensitive
    nop

# -----------------------------------------------------------------------------
# Block M: Keep all M units hot while issuing short ALU consumers
# -----------------------------------------------------------------------------
M0:
    mul   x12, x3,  x4
    mulh  x13, x16, x5
    mulhu x14, x7,  x8
    mulhsu x15, x18, x6
    div   x16, x30, x29        # MIN_INT/-1 again
    rem   x17, x30, x29
    divu  x18, x14, x2
    remu  x19, x14, x3

    add  x20, x12, x13
    sub  x21, x14, x15
    xor  x22, x16, x17
    and  x23, x18, x19
    or   x24, x20, x21
    sll  x25, x22, x1
    srl  x26, x23, x1
    sra  x27, x24, x1
    nop

# -----------------------------------------------------------------------------
# Block N: More WAW with interspersed indeps to ensure commit ordering
# -----------------------------------------------------------------------------
N0:
    div  x5,  x11, x2          # older long to x5
    add  x5,  x3,  x4          # younger quick
    add  x5,  x5,  x1          # youngest quick
    and  x6,  x5,  x7          # should read youngest x5

    rem  x10, x12, x3          # older long to x10
    xor  x10, x1,  x2          # younger
    sub  x10, x10, x1          # youngest
    or   x11, x10, x9

    mul  x21, x6,  x7          # older long to x21
    add  x21, x8,  x8          # younger
    xor  x21, x21, x2          # youngest
    add  x22, x21, x1
    nop; nop

# -----------------------------------------------------------------------------
# Block P: Final mixed barrage to push RS/ROB (repeatable pattern)
# -----------------------------------------------------------------------------
P0:
    # Repeat this pattern a few times to enlarge the test
    add  x3,  x3,  x1
    add  x4,  x4,  x2
    xor  x5,  x5,  x3
    and  x6,  x6,  x4
    or   x7,  x7,  x5
    mul  x8,  x6,  x7
    div  x9,  x8,  x1
    rem  x10, x9,  x2
    add  x11, x10, x3
    sub  x12, x11, x4
    xor  x13, x12, x5
    and  x14, x13, x6
    or   x15, x14, x7
    sll  x16, x15, x1
    srl  x17, x16, x1
    sra  x18, x17, x1

P1:
    add  x3,  x18, x1
    add  x4,  x17, x2
    xor  x5,  x16, x3
    and  x6,  x15, x4
    or   x7,  x14, x5
    mul  x8,  x6,  x7
    divu x9,  x8,  x2
    remu x10, x9,  x3
    add  x11, x10, x4
    sub  x12, x11, x5
    xor  x13, x12, x6
    and  x14, x13, x7
    or   x15, x14, x8
    slli x16, x15, 1
    srli x17, x16, 1
    srai x18, x17, 1

P2:
    # Another WAW inside the barrage
    mul  x6,  x4,  x8
    add  x6,  x1,  x2
    sub  x6,  x6,  x1
    xor  x7,  x7,  x6
    mulh x9,  x7,  x6
    mulhu x10, x5,  x4
    mulhsu x11, x3,  x2
    div  x12, x8,  x1
    rem  x13, x9,  x2
    divu x14, x10, x3
    remu x15, x11, x4
    nop; nop; nop

# -----------------------------------------------------------------------------
# Block Q: Final checksum-ish mixing (optional, no fixed golden needed)
# -----------------------------------------------------------------------------
Q0:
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

# -----------------------------------------------------------------------------
# HALT
# -----------------------------------------------------------------------------
halt:
    slti x0, x0, -256
