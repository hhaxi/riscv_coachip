// Behavioral model for TS1N65LPLL2048X64M8 SRAM macro (simulation only)
// 2048 words x 64 bits, single-port synchronous

module TS1N65LPLL2048X64M8 (
    input  CLK,
    input  CEB,      // chip enable, active low
    input  WEB,      // write enable, active low
    input  [10:0] A,
    input  [63:0] D,
    input  [63:0] BWEB,  // byte write enable, active low
    output [63:0] Q,
    input  [1:0] TSEL   // timing select
);
    reg [63:0] mem [0:2047];

    reg [63:0] q_reg;
    assign Q = q_reg;

    always @(posedge CLK) begin
        if (!CEB) begin
            if (!WEB) begin
                // byte write
                if (!BWEB[0])  mem[A][7:0]   <= D[7:0];
                if (!BWEB[8])  mem[A][15:8]  <= D[15:8];
                if (!BWEB[16]) mem[A][23:16] <= D[23:16];
                if (!BWEB[24]) mem[A][31:24] <= D[31:24];
                if (!BWEB[32]) mem[A][39:32] <= D[39:32];
                if (!BWEB[40]) mem[A][47:40] <= D[47:40];
                if (!BWEB[48]) mem[A][55:48] <= D[55:48];
                if (!BWEB[56]) mem[A][63:56] <= D[63:56];
            end
            q_reg <= mem[A];
        end
    end
endmodule
