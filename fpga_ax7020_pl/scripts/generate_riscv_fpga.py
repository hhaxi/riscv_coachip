#!/usr/bin/env python3
"""Generate the FPGA-local CPU derivative from ../riscv.v.

The original CPU file stays untouched. This script makes a local copy named
`riscv_fpga` and adds a small MMIO window inside the local DM module.
"""

from __future__ import annotations

from pathlib import Path


FPGA_ROOT = Path(__file__).resolve().parents[1]
REPO_ROOT = FPGA_ROOT.parent
SRC = REPO_ROOT / "riscv.v"
OUT = FPGA_ROOT / "rtl" / "generated" / "riscv_fpga.v"


def replace_once(text: str, old: str, new: str) -> str:
    count = text.count(old)
    if count != 1:
        raise RuntimeError(f"expected one match for replacement, found {count}: {old[:80]!r}")
    return text.replace(old, new, 1)


def main() -> int:
    text = SRC.read_text(encoding="utf-8")

    text = replace_once(
        text,
        """module riscv(
    input clk,
    input rst
);""",
        """module riscv_fpga(
    input clk,
    input rst,
    input [3:0] mmio_key_n,
    output [3:0] mmio_led,
    output [9:0] display_square_x,
    output [9:0] display_square_y,
    output [11:0] display_square_rgb,
    input display_tile_busy,
    output display_tile_we,
    output [10:0] display_tile_addr,
    output [3:0] display_tile_value,
    output [31:0] debug_pc
);""",
    )

    text = replace_once(
        text,
        "    wire [31:0] PC, NPC, PCA4, if_req_pc;\n",
        "    wire [31:0] PC, NPC, PCA4, if_req_pc;\n    assign debug_pc = PC;\n",
    )

    text = replace_once(
        text,
        """        .RD(RD),
        .rst(rst),
        .PipeWD(exmem_store_data),""",
        """        .RD(RD),
        .rst(rst),
        .mmio_key_n(mmio_key_n),
        .mmio_led(mmio_led),
        .display_square_x(display_square_x),
        .display_square_y(display_square_y),
        .display_square_rgb(display_square_rgb),
        .display_tile_busy(display_tile_busy),
        .display_tile_we(display_tile_we),
        .display_tile_addr(display_tile_addr),
        .display_tile_value(display_tile_value),
        .PipeWD(exmem_store_data),""",
    )

    text = replace_once(
        text,
        """    RD,
    rst,
    PipeWD,""",
        """    RD,
    rst,
    mmio_key_n,
    mmio_led,
    display_square_x,
    display_square_y,
    display_square_rgb,
    display_tile_busy,
    display_tile_we,
    display_tile_addr,
    display_tile_value,
    PipeWD,""",
    )

    text = replace_once(
        text,
        """    input rst;
    input [31:0] PipeWD;""",
        """    input rst;
    input [3:0] mmio_key_n;
    output reg [3:0] mmio_led;
    output reg [9:0] display_square_x;
    output reg [9:0] display_square_y;
    output reg [11:0] display_square_rgb;
    input display_tile_busy;
    output reg display_tile_we;
    output reg [10:0] display_tile_addr;
    output reg [3:0] display_tile_value;
    input [31:0] PipeWD;""",
    )

    text = replace_once(
        text,
        """    wire [1:0] sram_tsel;
    wire ex_mem_req;

    assign ex_mem_req = ExPipeValid && ExPipeEn &&
                        (ExDMCtrl || (ExWDSel == `WDSel_FromMEM));
    assign write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl;
    assign sram_addr = ex_mem_req ? {1'b0, ExAddr} : {1'b0, Addr};""",
        """    wire [1:0] sram_tsel;
    wire ex_mem_req;
    reg [31:0] mmio_timer;
    reg [31:0] mmio_lfsr;
    reg [10:0] display_tile_addr_reg;
    reg tile_write_pending;
    reg [10:0] pending_tile_addr;
    reg [3:0] pending_tile_value;

    localparam [9:0] MMIO_LED_WORD   = 10'h3c0; // byte address 0xf00
    localparam [9:0] MMIO_KEY_WORD   = 10'h3c1; // byte address 0xf04
    localparam [9:0] MMIO_TIMER_WORD = 10'h3c2; // byte address 0xf08
    localparam [9:0] MMIO_LFSR_WORD  = 10'h3c3; // byte address 0xf0c
    localparam [9:0] MMIO_DISPLAY_X_WORD   = 10'h3c4; // byte address 0xf10
    localparam [9:0] MMIO_DISPLAY_Y_WORD   = 10'h3c5; // byte address 0xf14
    localparam [9:0] MMIO_DISPLAY_RGB_WORD = 10'h3c6; // byte address 0xf18
    localparam [9:0] MMIO_TILE_ADDR_WORD   = 10'h3c7; // byte address 0xf1c
    localparam [9:0] MMIO_TILE_DATA_WORD   = 10'h3c8; // byte address 0xf20
    localparam [9:0] MMIO_TILE_STATUS_WORD = 10'h3c9; // byte address 0xf24

    wire ex_is_mmio_addr = (ExAddr == MMIO_LED_WORD) ||
                           (ExAddr == MMIO_KEY_WORD) ||
                           (ExAddr == MMIO_TIMER_WORD) ||
                           (ExAddr == MMIO_LFSR_WORD) ||
                           (ExAddr == MMIO_DISPLAY_X_WORD) ||
                           (ExAddr == MMIO_DISPLAY_Y_WORD) ||
                           (ExAddr == MMIO_DISPLAY_RGB_WORD) ||
                           (ExAddr == MMIO_TILE_ADDR_WORD) ||
                           (ExAddr == MMIO_TILE_DATA_WORD) ||
                           (ExAddr == MMIO_TILE_STATUS_WORD);
    wire ram_write_en;
    wire mmio_write_en;
    wire mmio_read_en;
    wire mmio_lfsr_tick;
    wire [31:0] mmio_lfsr_next;
    wire display_tile_status_busy;
    reg [31:0] mmio_rdata;
    reg mmio_read_pending;
    reg [31:0] mmio_read_pending_data;

    assign ex_mem_req = ExPipeValid && ExPipeEn &&
                        (ExDMCtrl || (ExWDSel == `WDSel_FromMEM));
    assign write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl;
    assign ram_write_en = write_en && !ex_is_mmio_addr;
    assign mmio_write_en = write_en && ex_is_mmio_addr;
    assign mmio_read_en = ExPipeValid && ExPipeEn && !ExDMCtrl &&
                          (ExWDSel == `WDSel_FromMEM) && ex_is_mmio_addr;
    assign mmio_lfsr_tick = (mmio_timer[22:0] == 23'h7fffff);
    assign mmio_lfsr_next = {mmio_lfsr[30:0],
                             mmio_lfsr[31] ^ mmio_lfsr[21] ^
                             mmio_lfsr[1] ^ mmio_lfsr[0]};
    assign display_tile_status_busy = display_tile_busy || tile_write_pending;

    always @(*) begin
        case (ExAddr)
            MMIO_LED_WORD:   mmio_rdata = {28'b0, mmio_led};
            MMIO_KEY_WORD:   mmio_rdata = {28'b0, ~mmio_key_n};
            MMIO_TIMER_WORD: mmio_rdata = mmio_timer;
            MMIO_LFSR_WORD:  mmio_rdata = mmio_lfsr;
            MMIO_DISPLAY_X_WORD:   mmio_rdata = {22'b0, display_square_x};
            MMIO_DISPLAY_Y_WORD:   mmio_rdata = {22'b0, display_square_y};
            MMIO_DISPLAY_RGB_WORD: mmio_rdata = {20'b0, display_square_rgb};
            MMIO_TILE_ADDR_WORD:   mmio_rdata = {21'b0, display_tile_addr_reg};
            MMIO_TILE_DATA_WORD:   mmio_rdata = {28'b0, display_tile_value};
            MMIO_TILE_STATUS_WORD: mmio_rdata = {31'b0, display_tile_status_busy};
            default:         mmio_rdata = 32'b0;
        endcase
    end

    assign sram_addr = (ex_mem_req && !ex_is_mmio_addr) ? {1'b0, ExAddr} : {1'b0, Addr};""",
    )

    text = replace_once(
        text,
        """            memwb_ALU_result <= 32'b0;
            memwb_mem_data <= 32'b0;
        end
        else begin
            memwb_valid <= PipeValid;""",
        """            memwb_ALU_result <= 32'b0;
            memwb_mem_data <= 32'b0;
            mmio_led <= 4'b0000;
            mmio_timer <= 32'b0;
            mmio_lfsr <= 32'h0000_0001;
            display_square_x <= 10'd304;
            display_square_y <= 10'd224;
            display_square_rgb <= 12'h0f0;
            display_tile_we <= 1'b0;
            display_tile_addr <= 11'd0;
            display_tile_addr_reg <= 11'd0;
            display_tile_value <= 4'd0;
            tile_write_pending <= 1'b0;
            pending_tile_addr <= 11'd0;
            pending_tile_value <= 4'd0;
            mmio_read_pending <= 1'b0;
            mmio_read_pending_data <= 32'b0;
        end
        else begin
            display_tile_we <= 1'b0;
            mmio_timer <= mmio_timer + 32'd1;
            if (mmio_lfsr_tick) begin
                mmio_lfsr <= mmio_lfsr_next;
            end
            if (tile_write_pending && !display_tile_busy) begin
                display_tile_addr <= pending_tile_addr;
                display_tile_value <= pending_tile_value;
                display_tile_we <= 1'b1;
                tile_write_pending <= 1'b0;
            end
            mmio_read_pending <= mmio_read_en;
            mmio_read_pending_data <= mmio_rdata;
            if (mmio_write_en) begin
                case (ExAddr)
                    MMIO_LED_WORD:  mmio_led <= ExPipeWD[3:0];
                    MMIO_LFSR_WORD: mmio_lfsr <= (ExPipeWD == 32'b0) ? 32'h0000_0001 : ExPipeWD;
                    MMIO_DISPLAY_X_WORD: display_square_x <= ExPipeWD[9:0];
                    MMIO_DISPLAY_Y_WORD: display_square_y <= ExPipeWD[9:0];
                    MMIO_DISPLAY_RGB_WORD: display_square_rgb <= ExPipeWD[11:0];
                    MMIO_TILE_ADDR_WORD: display_tile_addr_reg <= ExPipeWD[10:0];
                    MMIO_TILE_DATA_WORD: begin
                        if (!display_tile_status_busy) begin
                            display_tile_addr <= display_tile_addr_reg;
                            display_tile_value <= ExPipeWD[3:0];
                            display_tile_we <= 1'b1;
                        end
                        else begin
                            pending_tile_addr <= display_tile_addr_reg;
                            pending_tile_value <= ExPipeWD[3:0];
                            tile_write_pending <= 1'b1;
                        end
                    end
                    default:        mmio_led <= mmio_led;
                endcase
            end
            memwb_valid <= PipeValid;""",
    )

    text = replace_once(
        text,
        "            memwb_mem_data <= sram_q[31:0];",
        "            memwb_mem_data <= mmio_read_pending ? mmio_read_pending_data : sram_q[31:0];",
    )

    text = replace_once(text, ".WEB(~write_en),", ".WEB(~ram_write_en),")

    text = replace_once(
        text,
        "    assign sram_bweb = write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;",
        "    assign sram_bweb = ram_write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;",
    )

    text = replace_once(
        text,
        "    TS1N65LPLL2048X64M8 U_IM_SRAM(",
        "    TS1N65LPLL2048X64M8 #(.INIT_NOP(1), .INIT_LED_MMIO(1)) U_IM_SRAM(",
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    print(f"Generated {OUT.relative_to(REPO_ROOT)} from {SRC.name}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
