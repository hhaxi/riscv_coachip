  addi x5, x0, 5
  addi x6, x0, 3
  sll x7, x5, x6
  xor x8, x5, x6
  or x9, x7, x8
  addi x30, x0, 1
  srl x10, x9, x30
  and x11, x10, x9
  sw x11, 200(x0)
  jal x0, 0

