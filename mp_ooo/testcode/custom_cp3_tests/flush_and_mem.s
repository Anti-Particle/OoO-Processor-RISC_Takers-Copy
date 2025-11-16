.align 4

.section .data
test_mem_space:
    .word 0x11112222      # mem[0] initial value
    .word 0x33334444      # mem[4]
    .word 0x55556666      # mem[8]

.section .text
.globl _start

_start:
# ============================================================
# Register initialization
# ============================================================
    lui x31, %hi(test_mem_space)
    addi x31, x31, %lo(test_mem_space)

    li x1, 0               # base = 0 offset
    li x2, 99              # wrong-path store data
    li x3, 123             # correct-path store data

# ============================================================
#  FLUSH TEST 1: WRONG PATH STORE MUST NOT COMMIT
# ============================================================
#
#   if (1 == 0) {
#       mem[0] = 99;       # WRONG PATH — MUST NEVER BE VISIBLE
#   } 
#   else {
#       mem[0] = 123;      # RIGHT PATH
#   }
#
# After this block, mem[0] MUST equal 123.
#
# ============================================================

    li   x4, 1
    beq  x4, x0, wrong_path_store      # always NOT taken → flush the wrong path

right_path_code:
    # Correct-path store
    sw   x3, 0(x31)
    j    after_flush_test

wrong_path_store:
    # THIS STORE MUST NEVER HAPPEN
    sw   x2, 0(x31)
    addi x5, x5, 1       # noise
    addi x6, x6, 1
    j right_path_code

after_flush_test:

# ============================================================
#  LOAD THE MEMORY TO VERIFY NO WRONG-PATH STORE
# ============================================================
    lw x7, 0(x31)        # Should be 123 (x3)
    # Store result for debugging
    sw x7, 4(x31)        # mem[4] = observed_value

# ============================================================
#  FLUSH TEST 2: WRONG-PATH LOAD SHOULD NOT REACH COMMIT
# ============================================================
#
#   if (0 != 0) {
#       val = mem[8];  # WRONG PATH — MUST BE DISCARDED
#   } else {
#       val = 0xABCDEF01;
#   }
# ============================================================

    li x8, 0
    bne x8, x0, wrong_path_load

correct_path_load:
    li x9, 0xABCDEF01
    j after_flush_test2

wrong_path_load:
    lw x9, 8(x31)        # MUST BE FLUSHED, never committed
    addi x10, x10, 1
    j correct_path_load

after_flush_test2:
    # Save load result for debug
    sw x9, 8(x31)

# ============================================================
#  END / HALT
# ============================================================
halt:
    slti x0, x0, -256
