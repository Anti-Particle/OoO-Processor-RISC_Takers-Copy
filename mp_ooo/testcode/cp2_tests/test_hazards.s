    .align  4
    .section .text
    .globl  _start

###############################################################################
# mp_ooo CP2: BIG HAZARD TEST (RAW, WAW, RAR, WAR) + long-latency M ops
# - No memory usage; all immediates are 12-bit (ADDI form).
# - Designed to create pressure on rename/ROB/RS and show correct OoO behavior.
# - Long MUL/DIV/REM interleave with short ALU to force reordering.
###############################################################################

_start:
# -----------------------------------------------------------------------------
# Init small constants (ADDI only; all in [-2048, 2047])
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
    addi x16, x0, -1     # 0xFFFFFFFF
    addi x17, x0, -2
    addi x18, x0, -3
    addi x19, x0, -4
    addi x20, x0, 0      # scratch/accum buckets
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

    nop; nop; nop; nop; nop                # give fetch/linebuffer time

# -----------------------------------------------------------------------------
# BLOCK A: RAW (Read-After-Write) Stress
# Producer results feed consumers; interleave long MUL to let later ALUs run early
# -----------------------------------------------------------------------------
# A1: produce t0 = x5 + x6; then use it in multiple consumers
    add   x20, x5, x6          # RAW producer: x20 = 5+6=11
    mul   x24, x7, x8          # long op in parallel path (stall FU)
    sub   x21, x20, x1         # RAW use 1
    xor   x22, x20, x2         # RAW use 2
    and   x23, x20, x3         # RAW use 3
    sll   x25, x20, x1         # RAW use 4
    srl   x26, x20, x2         # RAW use 5
    or    x27, x20, x4         # RAW use 6
    add   x28, x20, x9         # RAW use 7
    mul   x29, x20, x10        # RAW use 8 (more latency)

# More RAW chains with scattered independents
    add   x20, x21, x22        # new producer from consumers
    xor   x30, x24, x24        # independent zeroing
    sub   x31, x28, x27        # independent ALU
    mul   x24, x11, x12        # keep MUL busy
    add   x21, x20, x23        # RAW use
    xor   x22, x20, x25        # RAW use
    and   x23, x20, x26        # RAW use
    or    x27, x20, x27        # RAW self-or

# -----------------------------------------------------------------------------
# BLOCK B: WAW (Write-After-Write) Stress
# Two (or more) writes to same rd; fast op should not commit before earlier
# ROB must retire in order; final value must be of the *last* in program order.
# -----------------------------------------------------------------------------
# WAW to x5:
    mul   x5,  x13, x14        # long write to x5 (older)
    add   x5,  x1,  x2         # quick write to x5 (younger)
    xor   x6,  x5,  x3         # read x5 -> must see the *youngest* value at commit
# WAW to x10 cascade:
    mul   x10, x15, x2         # long
    add   x10, x4,  x4         # quick
    sub   x10, x10, x1         # quick again
    and   x7,  x10, x6         # read x10 -> must see last write above
# WAW to x21 with interleaved long path:
    div   x21, x16, x3         # long (signed div) write to x21 (older)
    add   x21, x2,  x2         # quick (younger)
    rem   x21, x21, x4         # quick (youngest)
    or    x8,  x21, x7         # reader -> must see the youngest x21

# -----------------------------------------------------------------------------
# BLOCK C: WAR (Write-After-Read) Stress
# Earlier instruction reads a reg; a later instruction writes that same arch reg.
# OoO may execute the writer first, but the earlier reader must still get the old value.
# Renaming should eliminate WAR; this verifies your RAT snapshot on rename.
# -----------------------------------------------------------------------------
# Make early reader of x9 depend on a long op so it stalls in RS:
    mul   x24, x3,  x12        # keep long op running
    add   x22, x9,  x1         # EARLY: wants old x9 (reads here at rename)
    add   x9,  x4,  x5         # LATER: writes x9 quickly (should not affect x22’s read)
    xor   x23, x22, x9         # mixes old-read result (from x22) with new x9

# Another WAR: reader waits on dependency; younger write to same arch reg
    mul   x29, x6,  x7         # long
    add   x20, x5,  x2         # EARLY: reads old x5
    add   x5,  x1,  x1         # YOUNGER: writes x5 quick
    sub   x21, x20, x5         # combine -> if WAR failed, value wrong

# -----------------------------------------------------------------------------
# BLOCK D: RAR (Read-After-Read) Stress
# Multiple reads of same reg in parallel; should be trivial but verifies RAT/PRF fan-out.
# -----------------------------------------------------------------------------
    add   x24, x10, x10
    xor   x25, x10, x1
    and   x26, x10, x2
    or    x27, x10, x3
    sll   x28, x10, x1
    srl   x29, x10, x1
    sra   x30, x10, x1
    add   x31, x31, x10

# -----------------------------------------------------------------------------
# BLOCK E: Long-latency M mixes to force OoO (also generates plentiful ready-broadcasts)
# -----------------------------------------------------------------------------
    mul   x12, x11, x12
    mulh  x13, x16, x15
    mulhu x14, x8,  x7
    mulhsu x15, x18, x6
    div   x16, x17, x1
    rem   x17, x17, x2
    divu  x18, x14, x3
    remu  x19, x14, x4

# Interleave short ALU to race ahead
    add   x20, x1,  x2
    xor   x21, x3,  x4
    and   x22, x5,  x6
    or    x23, x7,  x8
    sll   x24, x9,  x1
    srl   x25, x10, x1
    sra   x26, x16, x1

# -----------------------------------------------------------------------------
# BLOCK F: RAW chains across M/ALU with bursts (rename and PRF readiness)
# -----------------------------------------------------------------------------
# F1: chain 1
    add   x5,  x1,  x2         # x5=3
    mul   x6,  x5,  x3         # RAW long
    add   x7,  x6,  x4         # waits on x6
    xor   x8,  x7,  x1
    and   x9,  x8,  x2

# F2: chain 2 (parallel)
    add   x10, x4,  x5
    mul   x11, x10, x6         # long dep chain
    add   x12, x11, x7
    sub   x13, x12, x5
    or    x14, x13, x10

# F3: chain 3 with DIV/REM
    add   x15, x2,  x2
    div   x16, x15, x1        # long
    rem   x17, x16, x2
    add   x18, x17, x3
    xor   x19, x18, x4

# -----------------------------------------------------------------------------
# BLOCK G: WAW cascade with mixed latencies into the same rd repeatedly
# Ensures commit order controls the final architectural value.
# -----------------------------------------------------------------------------
    mul    x28, x3,  x8        # older, long write to x28
    add    x28, x1,  x1        # younger, quick
    sub    x28, x28, x2        # youngest, quick
    and    x20, x28, x3        # read x28 -> must reflect youngest

    div    x29, x16, x3        # older, long write
    add    x29, x2,  x2        # younger
    xor    x29, x29, x1        # youngest
    or     x21, x29, x4        # must see youngest x29

    rem    x30, x17, x3        # older, long write
    add    x30, x3,  x3        # younger
    add    x30, x30, x3        # youngest
    add    x22, x30, x5        # must see youngest x30

# -----------------------------------------------------------------------------
# BLOCK H: WAR with multiple readers delayed by long ops, then quick writer
# -----------------------------------------------------------------------------
    mul    x24, x6,  x7        # keep a long op busy
    add    x23, x9,  x2        # EARLY reader: wants old x9
    add    x9,  x1,  x1        # YOUNGER writer: overwrite x9 (should not affect x23)
    xor    x25, x23, x9        # combine old-read and new value (sensitive to WAR bug)

# Repeat a similar pattern with different regs
    mul    x27, x10, x11
    add    x26, x5,  x3        # EARLY reader of x5
    add    x5,  x2,  x2        # YOUNGER writer of x5
    sub    x27, x26, x5        # sensitive to WAR bug

# -----------------------------------------------------------------------------
# BLOCK I: RAR flood after many renames (fan-out from one hot source)
# -----------------------------------------------------------------------------
    add    x10, x1,  x2        # refresh x10 quickly
    add    x11, x10, x3
    sub    x12, x10, x4
    xor    x13, x10, x5
    and    x14, x10, x6
    or     x15, x10, x7
    sll    x16, x10, x1
    srl    x17, x10, x1
    sra    x18, x10, x1
    add    x19, x19, x10
    xor    x20, x20, x10
    and    x21, x21, x10
    or     x22, x22, x10

# -----------------------------------------------------------------------------
# BLOCK J: Long-latency mixing and more WAW to pressure ROB capacity
# (repeat patterns to push >200 instructions)
# -----------------------------------------------------------------------------
    mul    x6,  x4,  x8
    mulh   x7,  x16, x6
    mulhu  x8,  x15, x14
    mulhsu x9,  x18, x13
    div    x12, x11, x3
    rem    x13, x12, x4
    add    x6,  x1,  x2        # WAW quick on x6
    sub    x6,  x6,  x1        # younger again on x6
    xor    x7,  x7,  x6

    divu   x14, x8,  x2
    remu   x15, x14, x3
    add    x8,  x5,  x6        # WAW quick on x8
    and    x8,  x8,  x7        # younger on x8
    or     x9,  x8,  x9

# A few deliberate NOPs to keep front-end relaxed; OoO should keep reordering anyway.
    nop; nop; nop; nop

# -----------------------------------------------------------------------------
# Optional: small “checksum-ish” mixing to have nontrivial final regs (not required)
# -----------------------------------------------------------------------------
    xor    x31, x31, x5
    xor    x31, x31, x6
    xor    x31, x31, x7
    xor    x31, x31, x8
    xor    x31, x31, x9
    xor    x31, x31, x10
    xor    x31, x31, x11
    xor    x31, x31, x12
    xor    x31, x31, x13
    xor    x31, x31, x14
    xor    x31, x31, x15
    xor    x31, x31, x16
    xor    x31, x31, x17
    xor    x31, x31, x18
    xor    x31, x31, x19
    xor    x31, x31, x20
    xor    x31, x31, x21
    xor    x31, x31, x22
    xor    x31, x31, x23
    xor    x31, x31, x24
    xor    x31, x31, x25
    xor    x31, x31, x26
    xor    x31, x31, x27
    xor    x31, x31, x28
    xor    x31, x31, x29
    xor    x31, x31, x30

# -----------------------------------------------------------------------------
# HALT
# -----------------------------------------------------------------------------
halt:
    slti x0, x0, -256
