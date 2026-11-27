    # Spike-compatible difftest program for the 16-instruction subset CPU.
    # The RTL has separate IM/DM at low addresses, while Spike uses unified
    # memory loaded at 0x80000000. jal x20, 4 writes PC+4 into x20, so x20 is
    # a low DM base in RTL and the matching high RAM base in Spike.

    ori   x23, x0, 123
    ori   x24, x0, 0x678
    ori   x1,  x0, 8
    ori   x2,  x0, 12
    ori   x3,  x0, 0

    add   x11, x2, x1
    sub   x12, x2, x1
    addi  x13, x2, 1
    or    x14, x2, x3
    and   x15, x1, x2
    xor   x19, x2, x1
    ori   x4,  x0, 4
    sll   x7,  x2, x4
    ori   x15, x0, 128
    srl   x6,  x15, x4
    sra   x5,  x15, x4

    jal   x20, 4
    sw    x4,  2000(x20)
    sw    x2,  2004(x20)
    sw    x3,  2008(x20)
    lw    x21, 2004(x20)
    add   x22, x21, x4

    ori   x5,  x0, 4
loop:
    addi  x3,  x3, 1
    or    x2,  x3, x0
    bne   x3,  x5, loop

    ori   x27, x0, 0xab
    sw    x27, 2012(x20)
    lw    x28, 2012(x20)
    add   x29, x28, x2
    beq   x28, x0, branch_skip
    jal   x0,  jal_target
branch_skip:
    ori   x0,  x1, 0
    ori   x0,  x1, 0
    ori   x0,  x1, 0
jal_target:
    jal   x25, 4
    jalr  x26, 12(x25)
    ori   x30, x0, 0xee
    ori   x30, x0, 0xff
jalr_target:
    addi  x31, x28, 1
