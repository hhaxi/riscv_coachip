# Memory Images

The first scaffold fills both SRAM macro instances with NOP instructions in `rtl/fpga_sram_compat.v`.

Later bring-up steps should place generated RISC-V hex files here and update the FPGA SRAM compatibility flow so instruction memory can be initialized reproducibly without touching `../riscv.v`.
