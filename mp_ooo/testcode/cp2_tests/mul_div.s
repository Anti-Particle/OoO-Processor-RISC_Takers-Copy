###############################################################
# test_muldiv_stalls_compact.S
# Compact MULDIV stress test for OoO CPU
# -------------------------------------------------------------
# Exercises:
#   - mul/div reservation queue fullness
#   - simultaneous FU completions (div_stall / wb bus)
#   - divide-by-zero, overflow edge cases
#   - signed/unsigned mix
###############################################################

        .section .text
        .globl _start
_start:

        ########################################################
        # Initialize small immediates (all fit within 12 bits)
        ########################################################
        addi x1,  x0, 10        # +10
        addi x2,  x0, -10       # -10
        addi x3,  x0,  7        # +7
        addi x4,  x0, -1        # -1
        addi x5,  x0,  0        #  0
        addi x6,  x0,  3        # +3
        addi x7,  x0,  2        # +2

        ########################################################
        # 1️⃣ Fill MUL reservation queue
        # (Assume depth=4 → one extra triggers full stall)
        ########################################################
        mul     x10, x1, x2      # 10 * -10 = -100
        mulh    x11, x1, x3      # high bits of 10*7
        mulhu   x12, x2, x3      # unsigned high bits
        mulhsu  x13, x2, x3      # mixed signed/unsigned
        mul     x14, x6, x7      # pushes queue full

        ########################################################
        # 2️⃣ Fill DIV reservation queue
        ########################################################
        div     x15, x1, x6      # 10 / 3 = 3
        divu    x16, x1, x7      # 10 / 2 = 5
        rem     x17, x1, x6      # 10 % 3 = 1
        remu    x18, x1, x7      # 10 % 2 = 0
        div     x19, x2, x7      # -10 / 2 = -5  (fills queue)

        nop
        nop
        nop #20
        nop
        nop
        nop
        nop
        nop
        nop
        nop

        ########################################################
        # 3️⃣ Simultaneous finish: interleave MUL & DIV
        ########################################################
        mul     x20, x6, x7      # 3*2
        div     x21, x6, x7      # 3/2 → expect 1
        rem     x22, x6, x7      # 3%2 → 1
        mul     x23, x7, x6      # 2*3  → triggers same-cycle finish   #31
        divu    x24, x6, x7      # unsigned pair with same timing

        ########################################################
        # 4️⃣ Edge cases
        ########################################################
        div     x25, x1, x5      # 10 / 0  -> -1
        rem     x26, x1, x5      # 10 % 0  -> 10
        div     x27, x4, x4      # -1 / -1 = 1
        rem     x28, x4, x4      # -1 % -1 = 0         #36
        divu    x29, x2, x4      # unsigned(-10)/(-1)
        remu    x30, x2, x4

        ########################################################
        # 5️⃣ Drain pipeline
        ########################################################
done:
        addi x0, x0, 0           # NOP
        slti x0, x0, -256
