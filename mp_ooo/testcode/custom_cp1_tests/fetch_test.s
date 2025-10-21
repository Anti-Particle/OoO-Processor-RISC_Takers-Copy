fetch_test.s:
.align 4
.section .text
.globl _start

_start:
    addi x1, x0, 0
    addi x2, x1, 1
    addi x3, x2, 2
    addi x4, x3, 3

    and  x5, x4, x3
    xor  x6, x5, x4

    lw  x7, 0(x6)
    lh  x8, 4(x6)
    lb  x9, 8(x6)

    sw  x7, 12(x6)
    sh  x8, 16(x6)
    sb  x9, 20(x6)

    beq  x1, x2, halt
    bne  x2, x3, halt
    bltu x3, x4, halt

    sub x10, x11, x12


halt:
    slti x0, x0, -256