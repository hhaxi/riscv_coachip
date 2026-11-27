  addi x5, x0, 3
  addi x6, x0, 3
  addi x7, x0, 0
  bne x5, x6, .Lelse_0
  addi x7, x0, 21
  jal x0, .Lifend_1
.Lelse_0:
  addi x7, x0, 99
.Lifend_1:
  addi x8, x0, 4
.Lwhile_2:
  beq x7, x8, .Lwend_3
  addi x7, x7, -1
  jal x0, .Lwhile_2
.Lwend_3:
  sw x7, 180(x0)
  jal x0, 0

