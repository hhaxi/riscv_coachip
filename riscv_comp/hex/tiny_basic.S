  addi x5, x0, 1
  addi x6, x5, 2
  sw x6, 2000(x0)
  lw x7, 2000(x0)
  jal x0, 0
