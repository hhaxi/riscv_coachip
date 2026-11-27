# 0..35: 全指令覆盖 + 基本控制流
0:   addi x1,  x0, 5
1:   addi x2,  x0, 3
2:   add  x3,  x1, x2
3:   sub  x4,  x1, x2
4:   and  x5,  x1, x2
5:   or   x6,  x1, x2
6:   xor  x7,  x1, x2
7:   ori  x8,  x2, 12
8:   sll  x9,  x2, x1
9:   srl  x10, x8, x2
10:  addi x11, x0, -16
11:  sra  x12, x11, x2
12:  sw   x3,  0(x0)
13:  lw   x13, 0(x0)
14:  beq  x13, x3, L_beq_taken_0
15:  addi x14, x0, 99          # 应跳过
L_beq_taken_0:
16:  bne  x1,  x2, L_bne_taken_0
17:  addi x15, x0, 88          # 应跳过
L_bne_taken_0:
18:  jal  x16, L_after_jal
19:  addi x17, x0, 77          # 应跳过
20:  addi x18, x0, 66          # 应跳过
L_after_jal:
21:  addi x19, x0, 87
22:  jalr x20, 21(x19)         # 跳到 108B，对应指令 27
23:  addi x21, x0, 55          # 应跳过
24:  addi x22, x0, 44          # 应跳过
25:  addi x23, x0, 33          # 应跳过
26:  addi x24, x0, 22          # 应跳过
27:  addi x23, x0, 7
28:  add  x24, x23, x13
29:  sw   x24, 4(x0)
30:  lw   x25, 4(x0)
31:  beq  x25, x24, L_beq_taken_1
32:  addi x26, x0, 11          # 应跳过
L_beq_taken_1:
33:  bne  x24, x3, L_bne_taken_1
34:  addi x27, x0, 22          # 应跳过
L_bne_taken_1:
35:  ori  x28, x24, 1

# 36..41: 显式 EX/MEM、MEM/WB forwarding
36:  addi x29, x0, 9
37:  addi x31, x0, 1
38:  add  x5,  x29, x31
39:  addi x30, x0, 4
40:  addi x26, x0, 2
41:  sub  x6,  x26, x30

# 42..46: 分支比较使用新鲜 ALU 结果
42:  addi x7,  x0, 6
43:  addi x8,  x0, 6
44:  sub  x9,  x7, x8
45:  beq  x9,  x0, L_beq_taken_2
46:  addi x10, x0, 123         # 应跳过
L_beq_taken_2:

# 47..48: load -> store 冒险
47:  lw   x11, 0(x0)
48:  sw   x11, 8(x0)

# 49..50: load -> ALU 冒险
49:  lw   x12, 4(x0)
50:  add  x28, x12, x1
