    # Backward bne loop, forward beq not-taken path and jal skip.

    ori   x1, x0, 0
    ori   x2, x0, 5
    ori   x3, x0, 0
loop:
    addi  x1, x1, 1
    add   x3, x3, x1
    bne   x1, x2, loop
    beq   x3, x0, fail
    ori   x4, x0, 1
    jal   x0, end
fail:
    ori   x4, x0, 0
end:
    addi  x5, x3, 0
    jal   x0, 0
