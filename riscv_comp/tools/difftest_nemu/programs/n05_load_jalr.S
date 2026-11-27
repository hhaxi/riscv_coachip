    # jalr target comes from a preceding load. This stresses the conservative
    # JALR prediction-disable path for load-dependent rs1.

    jal   x20, 4
    addi  x1,  x20, 28
    sw    x1,  2000(x20)
    lw    x5,  2000(x20)
    jalr  x6,  0(x5)
    ori   x2,  x0, 0x66
    ori   x2,  x0, 0x77
    ori   x2,  x0, 0x88
jalr_loaded_target:
    ori   x7,  x0, 1
    jal   x0, 0
