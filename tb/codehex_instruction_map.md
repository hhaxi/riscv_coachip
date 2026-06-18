# code.hex Instruction / Wave Signal Map

## How to know the current instruction

Use the stage-valid signal first. If `valid` is `0`, that stage is a bubble/NOP even if the PC or instruction word still has an old-looking value.

`+CYCLES=<n>` is only the simulation window length. For this `code.hex`, the program-completion marker is the final useful instruction `lw x28, 4(x29)` at `PC=0x00000080` reaching WB. The testbench prints this as `CODEHEX completed at cycle=...`.

| Pipeline stage | Valid signal | PC signal | Instruction word | Decoded name |
| --- | --- | --- | --- | --- |
| IF request | `dut.PCWrite` | `if_req_pc` (`dut.NPC`, actual IM address) | `if_req_inst` | `if_name` |
| ID / decode | `dut.ifid_valid` | `id_pc` / `dut.ifid_PC` | `id_inst` / `dut.out_ins` | `id_name` |
| EX | `dut.idex_valid` | `ex_pc` / `dut.idex_PC` | `ex_inst` | `ex_name` |
| MEM | `dut.exmem_valid` | `mem_pc` | `mem_inst` | `mem_name` |
| WB | `dut.memwb_valid` | `wb_pc` | `wb_inst` | `wb_name` |

For writeback, also watch:

| Meaning | Signal |
| --- | --- |
| Register write enable | `dut.RFWrite` |
| Write register number | `dut.WR` |
| Write data | `dut.WD` |
| Register file values | `rf_x00` ... `rf_x31` |

Note: this CPU uses a pre-IF style instruction SRAM request. The IM address is
driven by `NPC`, not by the currently latched `PC`. After a clock edge, the
new IF request PC and the instruction that just entered ID are visible at the
same waveform time, so `if_req_pc` and `id_pc` are intentionally one request
apart in steady state.

## code.hex map

| Index | PC | Instruction | Assembly/comment |
| ---: | ---: | --- | --- |
| 0 | `0x00000000` | `07b06b93` | `ori x23, x0, 123` |
| 1 | `0x00000004` | `67806c13` | `ori x24, x0, 0x678` |
| 2 | `0x00000008` | `00806093` | `ori x1, x0, 8` |
| 3 | `0x0000000c` | `00c06113` | `ori x2, x0, 12` |
| 4 | `0x00000010` | `00006193` | `ori x3, x0, 0` |
| 5 | `0x00000014` | `001105b3` | `add x11, x2, x1` |
| 6 | `0x00000018` | `40110633` | `sub x12, x2, x1` |
| 7 | `0x0000001c` | `00110693` | `addi x13, x2, 1` |
| 8 | `0x00000020` | `00316733` | `or x14, x2, x3` |
| 9 | `0x00000024` | `0020f7b3` | `and x15, x1, x2` |
| 10 | `0x00000028` | `001149b3` | `xor x19, x2, x1` |
| 11 | `0x0000002c` | `00406213` | `ori x4, x0, 4` |
| 12 | `0x00000030` | `004113b3` | `sll x7, x2, x4` |
| 13 | `0x00000034` | `08006793` | `ori x15, x0, 128` |
| 14 | `0x00000038` | `0047d333` | `srl x6, x15, x4` |
| 15 | `0x0000003c` | `4047d2b3` | `sra x5, x15, x4` |
| 16 | `0x00000040` | `00406213` | `ori x4, x0, 4` |
| 17 | `0x00000044` | `fe40ae23` | `sw x4, -4(x1)` |
| 18 | `0x00000048` | `00202023` | `sw x2, 0(x0)` |
| 19 | `0x0000004c` | `00302223` | `sw x3, 4(x0)` |
| 20 | `0x00000050` | `ff80a283` | `lw x5, -8(x1)` |
| 21 | `0x00000054` | `004112b3` | `sll x5, x2, x4` |
| 22 | `0x00000058` | `00110193` | `addi x3, x2, 1` |
| 23 | `0x0000005c` | `0001e133` | `or x2, x3, x0` |
| 24 | `0x00000060` | `fe519ce3` | `bne x3, x5, -8` |
| 25 | `0x00000064` | `04c00e93` | `addi x29, x0, 76` |
| 26 | `0x00000068` | `0ab00d93` | `addi x27, x0, 0xab` |
| 27 | `0x0000006c` | `01bea223` | `sw x27, 4(x29)` |
| 28 | `0x00000070` | `0100006f` | `jal x0, 16` |
| 29 | `0x00000074` | `0000e013` | `ori x0, x1, 0` |
| 30 | `0x00000078` | `0000e013` | `ori x0, x1, 0` |
| 31 | `0x0000007c` | `0000e013` | `ori x0, x1, 0` |
| 32 | `0x00000080` | `004eae03` | `lw x28, 4(x29)` |
