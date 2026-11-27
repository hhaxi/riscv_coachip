  addi x5, x0, 7
  sw x5, 160(x0)
  lw x6, 160(x0)
  addi x7, x6, 5
  sw x7, 164(x0)
  lw x8, 164(x0)
  add x9, x8, x6
  sw x9, 168(x0)
  jal x0, 0

