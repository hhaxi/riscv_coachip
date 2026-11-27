set script_dir [file dirname [file normalize [info script]]]
set origin_dir [file normalize [file join $script_dir ".."]]
set repo_dir [file normalize [file join $origin_dir ".."]]

proc read_text_file {path} {
    set fd [open $path r]
    fconfigure $fd -encoding utf-8
    set data [read $fd]
    close $fd
    return $data
}

proc write_text_file {path data} {
    file mkdir [file dirname $path]
    set fd [open $path w]
    fconfigure $fd -encoding utf-8
    puts -nonewline $fd $data
    close $fd
}

proc replace_once {text old new} {
    set first [string first $old $text]
    if {$first < 0} {
        error "replacement pattern not found: [string range $old 0 80]"
    }
    set second [string first $old $text [expr {$first + 1}]]
    if {$second >= 0} {
        error "replacement pattern matched more than once: [string range $old 0 80]"
    }
    set last [expr {$first + [string length $old] - 1}]
    return [string replace $text $first $last $new]
}

proc generate_riscv_fpga {repo_dir origin_dir} {
    set src [file join $repo_dir "riscv.v"]
    set out [file join $origin_dir "rtl" "generated" "riscv_fpga.v"]
    set text [read_text_file $src]

    set text [replace_once $text {module riscv(
    input clk,
    input rst
);} {module riscv_fpga(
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
);}]

    set text [replace_once $text {    wire [31:0] PC, NPC, PCA4, if_req_pc;
} {    wire [31:0] PC, NPC, PCA4, if_req_pc;
    assign debug_pc = PC;
}]

    set text [replace_once $text {        .RD(RD),
        .rst(rst),
        .PipeWD(exmem_store_data),} {        .RD(RD),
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
        .PipeWD(exmem_store_data),}]

    set text [replace_once $text {    RD,
    rst,
    PipeWD,} {    RD,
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
    PipeWD,}]

    set text [replace_once $text {    input rst;
    input [31:0] PipeWD;} {    input rst;
    input [3:0] mmio_key_n;
    output reg [3:0] mmio_led;
    output reg [9:0] display_square_x;
    output reg [9:0] display_square_y;
    output reg [11:0] display_square_rgb;
    input display_tile_busy;
    output reg display_tile_we;
    output reg [10:0] display_tile_addr;
    output reg [3:0] display_tile_value;
    input [31:0] PipeWD;}]

    set text [replace_once $text {    wire [1:0] sram_tsel;
    wire ex_mem_req;

    assign ex_mem_req = ExPipeValid && ExPipeEn &&
                        (ExDMCtrl || (ExWDSel == `WDSel_FromMEM));
    assign write_en = !rst && ExPipeValid && ExPipeEn && ExDMCtrl;
    assign sram_addr = ex_mem_req ? {1'b0, ExAddr} : {1'b0, Addr};} {    wire [1:0] sram_tsel;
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

    assign sram_addr = (ex_mem_req && !ex_is_mmio_addr) ? {1'b0, ExAddr} : {1'b0, Addr};}]

    set text [replace_once $text {            memwb_ALU_result <= 32'b0;
            memwb_mem_data <= 32'b0;
        end
        else begin
            memwb_valid <= PipeValid;} {            memwb_ALU_result <= 32'b0;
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
            memwb_valid <= PipeValid;}]

    set text [replace_once $text {            memwb_mem_data <= sram_q[31:0];} {            memwb_mem_data <= mmio_read_pending ? mmio_read_pending_data : sram_q[31:0];}]
    set text [replace_once $text {.WEB(~write_en),} {.WEB(~ram_write_en),}]
    set text [replace_once $text {    assign sram_bweb = write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;} {    assign sram_bweb = ram_write_en ? 64'hffff_ffff_0000_0000 : 64'hffff_ffff_ffff_ffff;}]
    set text [replace_once $text {    TS1N65LPLL2048X64M8 U_IM_SRAM(} {    TS1N65LPLL2048X64M8 #(.INIT_NOP(1), .INIT_LED_MMIO(1)) U_IM_SRAM(}]

    write_text_file $out $text
    puts "Generated $out from $src"
}

proc read_program_words {origin_dir} {
    set out [file join $origin_dir "mem" "program.hex"]
    if {![file exists $out]} {
        error "Missing $out. Run python fpga_ax7020_pl/sw/build_snake_hex.py before creating the Vivado project."
    }
    set raw [read_text_file $out]
    set words {}
    foreach line [split $raw "\n"] {
        set word [string trim $line]
        if {$word ne ""} {
            if {![regexp {^[0-9a-fA-F]{8}$} $word]} {
                error "Bad program.hex word: $word"
            }
            lappend words [string tolower $word]
        }
    }
    if {[llength $words] != 2048} {
        error "program.hex must contain exactly 2048 words; got [llength $words]. Run python fpga_ax7020_pl/sw/build_snake_hex.py."
    }
    return $words
}

proc generate_program_hex {origin_dir} {
    set out [file join $origin_dir "mem" "program.hex"]
    set program [read_program_words $origin_dir]
    file mkdir [file dirname $out]
    set fd [open $out w]
    foreach word $program {
        puts $fd $word
    }
    for {set idx [llength $program]} {$idx < 2048} {incr idx} {
        puts $fd "00000013"
    }
    close $fd
    puts "Generated $out"
}

generate_riscv_fpga $repo_dir $origin_dir
generate_program_hex $origin_dir
