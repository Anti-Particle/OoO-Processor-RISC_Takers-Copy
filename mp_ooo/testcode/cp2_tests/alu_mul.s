###############################################################
# test_alu_mul_stalls.S
# Stresses ALU ↔ MUL timing, reservation fullness, stalls
# -------------------------------------------------------------
# Expected: ex_wb_bus gives MUL > BR > DIV > ALU priority,
# so ALU should stall whenever both finish together.
###############################################################

        .section .text
        .globl _start
_start:
        ########################################################
        # Initialize small immediates (fit in single words)
        ########################################################
        addi x1,  x0,  2
        addi x2,  x0,  3
        addi x3,  x0, -1
        addi x4,  x0,  7
        addi x5,  x0,  9
        addi x6,  x0,  0
        addi x7,  x0,  5

        ########################################################
        # 1️⃣ Warm-up — independent ALU ops (fills ALU RS)
        ########################################################
        add  x10, x1, x2      # 2+3=5
        sub  x11, x5, x7      # 9-5=4
        xor  x12, x4, x7      # random mix
        and  x13, x1, x5
        or   x14, x2, x3      # first group fills ALU RS (depth≈4)

        ########################################################
        # 2️⃣ Fill MUL RS completely
        ########################################################
        mul   x15, x1, x2
        mulh  x16, x3, x4
        mulhsu x17, x5, x3
        mulhu x18, x4, x7
        mul   x19, x2, x2     # pushes queue full → issue stalls

        nop
        nop
        nop
        nop
        nop
        nop
        
        ########################################################
        # 3️⃣ Overlap ALU + MUL to force simultaneous completion
        ########################################################
        # If MUL latency = ~3–5 cycles, issue paired ALU ops 3–4 apart.
        mul   x20, x1, x5      # long op starts
        add   x21, x4, x7      # ALU starts soon after → finish same cycle
        sub   x22, x5, x4
        xor   x23, x1, x2
        mulh  x24, x4, x5      # another long MUL overlapping short ALU

        ########################################################
        # 4️⃣ Create a burst where ALU must stall multiple cycles
        ########################################################
        # Alternate 3 MULs (long latency) with 1 ALU each
        mul   x25, x2, x3
        add   x26, x1, x7      # completes quickly but waits on bus
        mul   x27, x5, x4
        sub   x28, x5, x2
        mul   x29, x1, x2
        xor   x30, x2, x1
        # ALU finishes first repeatedly while muls back-up → alu_stall high

        ########################################################
        # 5️⃣ Edge arithmetic — sign/overflow corner cases
        ########################################################
        add   x31, x3, x3      # -1 + -1 = -2 (neg overflow)
        mulh  x8,  x3, x3      # high bits of (-1)*(-1)
        mulhsu x9, x3, x5      # signed×unsigned cross case

        ########################################################
        # Drain & loop
        ########################################################
done:
        addi x0, x0, 0
        slti x0, x0, -256
