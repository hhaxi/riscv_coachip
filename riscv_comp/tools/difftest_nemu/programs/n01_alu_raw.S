    # ALU, shift and dense RAW forwarding test.

    ori   x1,  x0, 7
    ori   x2,  x0, 3
    add   x3,  x1, x2
    sub   x4,  x3, x2
    and   x5,  x3, x4
    or    x6,  x5, x2
    xor   x7,  x6, x1
    ori   x8,  x0, 1
    sll   x9,  x8, x2
    srl   x10, x9, x2
    sra   x11, x10, x8
    addi  x12, x11, 15
    add   x13, x12, x3
    jal   x0, 0
