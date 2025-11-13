    .align 4
    .section .text
    .globl _start

# ============================================================
#  JAL / JALR Top-Down Test (targets come AFTER use)
#  - Uses only ALU/MUL/DIV + jal/jalr
#  - All immediates within range; large adds use li+add
#  - Each call sets its own link reg (x10 or x11) and returns via jalr x0, link, 0
# ============================================================

_start:
    # Init registers
    li   x1, 0
    li   x5, 5
    li   x6, 6
    li   x7, 7
    li   x8, 8
    li   x9, 9
    li   x10, 0          # link for jal
    li   x11, 0          # link for jalr
    li   x12, 0          # accumulator / breadcrumb
    nop
    nop

    # --------------------------------------------------------
    # (1) JAL to block_1 (forward target; assembler encodes offset)
    #     Next instruction should be SKIPPED.
    # --------------------------------------------------------
    jal  x10, block_1         # x10 := return PC
    addi x12, x12, 1000       # skipped (12-bit safe)

after_block_1:
    addi x12, x12, 1          # mark returning from block_1

    # --------------------------------------------------------
    # (2) JALR via la to block_2
    #     Next instruction should be SKIPPED.
    # --------------------------------------------------------
    la   x1, block_2
    jalr x11, x1, 0           # x11 := return PC, jump to block_2
    addi x12, x12, 1000       # skipped (12-bit safe)

after_block_2:
    addi x12, x12, 2          # mark returning from block_2

    # --------------------------------------------------------
    # (3) Nested call: block_3 -> inner_block -> return
    #     The add of 3000 occurs AFTER returning from block_3.
    # --------------------------------------------------------
    jal  x10, block_3
    li   x17, 3000
    add  x12, x12, x17        # executes after return from block_3

after_block_3:
    addi x12, x12, 3          # mark returning from block_3

    # --------------------------------------------------------
    # (4) Final arithmetic: mix ALU/MUL/DIV
    # --------------------------------------------------------
    add  x13, x10, x11        # both link regs were set by calls
    mul  x14, x5, x6          # 5*6 = 30 (given flow)
    div  x15, x14, x7         # 30/7 = 4 (truncate toward zero)
    add  x16, x12, x15

    # Halt for testbench
    slti x0, x0, -256


# ============================================================
#  Targets (placed AFTER callers; all offsets are well in-range)
# ============================================================

# --- block_1: basic ALU + MUL, return via x10 ---
block_1:
    add  x5, x5, x6           # x5 = x5 + x6
    add  x6, x6, x7           # x6 = x6 + x7
    mul  x7, x7, x5           # x7 = x7 * x5
    jalr x0, x10, 0           # return (PC := x10)

# --- block_2: some ALU + DIV, return via x11 ---
block_2:
    sub  x8, x8, x5           # x8 = x8 - x5
    add  x9, x9, x6           # x9 = x9 + x6
    div  x6, x7, x5           # x6 = x7 / x5
    jalr x0, x11, 0           # return (PC := x11)

# --- block_3: nested jal into inner_block, then finish and return via x10 ---
block_3:
    addi x12, x12, 10
    jal  x10, inner_block     # x10 := return PC, jump
    li   x18, 9999
    add  x12, x12, x18        # skipped due to jal above
after_inner_block:
    addi x12, x12, 20
    jalr x0, x10, 0           # return (PC := x10)

# --- inner_block: a few ops, then return via x10 ---
inner_block:
    mul  x5, x5, x6
    div  x7, x7, x5
    addi x12, x12, 30
    jalr x0, x10, 0
