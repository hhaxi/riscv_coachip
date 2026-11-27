    # Direct jal and register-indirect jalr control-flow test.

    ori   x1, x0, 0
    jal   x5, after_jal
    ori   x1, x0, 1
after_jal:
    ori   x2, x0, 22
    jalr  x6, 20(x5)
    ori   x2, x0, 99
    ori   x3, x0, 99
jalr_target:
    ori   x7, x0, 42
    jal   x0, 0
