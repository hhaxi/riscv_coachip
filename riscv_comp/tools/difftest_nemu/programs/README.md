# NEMU difftest programs

These programs are organized for the Verilator + NEMU lockstep flow.

The RTL uses separate low-address IM/DM memories, while NEMU uses a unified
memory image loaded at `0x80000000`. Tests with `lw`/`sw` therefore use a `jal`
link register as the data base. In RTL this register contains a low PC value;
in NEMU it contains `0x80000000 + pc`. The difftest harness normalizes PC and
link writeback values, so both sides remain comparable.

## Program list

| ID | Main purpose |
| --- | --- |
| `n00_full_subset_hazard` | 16-instruction subset, mixed RAW/load/control hazards |
| `n01_alu_raw` | ALU, shift and dense RAW forwarding |
| `n02_branch_loop` | backward loop branch and forward branch path |
| `n03_jal_jalr` | `jal` skip and register-indirect `jalr` |
| `n04_load_branch` | load-use ALU consumer and load-branch consumer |
| `n05_load_jalr` | load-dependent `jalr` target path |

`manifest.csv` gives the program path and recommended cycle budget used by
`tools/difftest_nemu/run_suite.sh`.
