  addi x5, x0, 1
  addi x6, x0, 11
  addi x7, x0, 0
.Lwhile_0:
  beq x5, x6, .Lwend_1
  add x7, x7, x5
  addi x5, x5, 1
  jal x0, .Lwhile_0
.Lwend_1:
  sw x7, 100(x0)
  jal x0, 0

