07b06b93  // ori   x23, x0, 123
67806c13  // ori   x24, x0, 0x678
00806093  // ori   x1,  x0, 8
00c06113  // ori   x2,  x0, 12
00006193  // ori   x3,  x0, 0
001105b3  // add   x11, x2, x1
40110633  // sub   x12, x2, x1
00110693  // addi  x13, x2, 1
00316733  // or    x14, x2, x3
0020f7b3  // and   x15, x1, x2
001149b3  // xor   x19, x2, x1
00406213  // ori   x4,  x0, 4
004113b3  // sll   x7,  x2, x4
08006793  // ori   x15, x0, 128
0047d333  // srl   x6,  x15, x4
4047d2b3  // sra   x5,  x15, x4
00406213  // ori   x4,  x0, 4
fe40ae23  // sw    x4,  -4(x1)
00202023  // sw    x2,  0(x0)
00302223  // sw    x3,  4(x0)
ff80a283  // lw    x5,  -8(x1)
004112b3  // sll   x5,  x2, x4
00110193  // addi  x3,  x2, 1    (_addi 标签处)
0001e133  // or    x2,  x3, x0
fe519ce3  // bne   x3,  x5, -8   (跳转回 _addi)
04c00e93  // addi  x29, x0, 76
0ab00d93  // addi  x27, x0, 0xab
01bea223  // sw    x27, 4(x29)
0100006f  // jal   x0, 16        (跳转到 _jtest, 偏移量需计算)
0000e013  // ori   x0, x1, 0     (nop)
0000e013  // ori   x0, x1, 0     (nop)
0000e013  // ori   x0, x1, 0     (nop)
004eae03  // lw    x28, 4(x29)   (_jtest 标签处)