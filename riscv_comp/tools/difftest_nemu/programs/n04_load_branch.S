    # Store/load, immediate load-use consumer and load-branch consumer.

    jal   x20, 4
    ori   x1,  x0, 21
    sw    x1,  2000(x20)
    lw    x2,  2000(x20)
    add   x3,  x2, x1
    addi  x4,  x2, 5
    sw    x3,  2004(x20)
    lw    x5,  2004(x20)
    bne   x5,  x3, fail
    ori   x6,  x0, 1
    jal   x0,  end
fail:
    ori   x6,  x0, 0
end:
    add   x7,  x5, x6
    jal   x0, 0
