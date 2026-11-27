`include "global_def.v"
`include "ctrl_signal_def.v"

module RF(
    input  [4:0]  RR1,      // 璇诲彇瀵勫瓨鍣ㄧ鍙? 1 鍦板潃 (rs1)
    input  [4:0]  RR2,      // 璇诲彇瀵勫瓨鍣ㄧ鍙? 2 鍦板潃 (rs2)
    input  [4:0]  WR,       // 鍐欏叆瀵勫瓨鍣ㄥ湴鍧? (rd)
    input  [31:0] WD,       // 鍐欏叆鏁版嵁 (Write Data)
    input         RFWrite,  // 瀵勫瓨鍣ㄥ啓浣胯兘淇″彿
    input         clk,      // 鏃堕挓淇″彿
    output [31:0] RD1,      // 杈撳嚭鏁版嵁 1
    output [31:0] RD2       // 杈撳嚭鏁版嵁 2
);

    // 瀹氫箟 32 涓? 32 浣嶅鐨勫瘎瀛樺櫒
    reg [31:0] register [0:31];

    // 寮哄埗瑙勫畾 x0 瀵勫瓨鍣ㄦ亽涓? 0
    // 鍦? RISC-V 涓紝瀵? x0 鐨勫啓鍏ュ簲褰撹蹇界暐锛岃鍙栨案杩滆繑鍥? 0
// 1. 只有这一路驱动写入
always @(posedge clk) begin
    if (RFWrite && (WR != 5'b0)) begin // 确保只有当地址不是 0 时才写入
        register[WR] <= WD;
                  // 璋冭瘯淇℃伅锛氬鏋滃畾涔変簡 DEBUG 瀹忥紝鍒欏湪鎺у埗鍙版墦鍗板瘎瀛樺櫒褰撳墠鐘舵??
            `ifdef DEBUG
                $display("-------------------------------------------------------------------------");
                $display("R[00-07]=%8X %8X %8X %8X %8X %8X %8X %8X", 0, register[1], register[2], register[3], register[4], register[5], register[6], register[7]);
                $display("R[08-15]=%8X %8X %8X %8X %8X %8X %8X %8X", register[8], register[9], register[10], register[11], register[12], register[13], register[14], register[15]);
                $display("R[16-23]=%8X %8X %8X %8X %8X %8X %8X %8X", register[16], register[17], register[18], register[19], register[20], register[21], register[22], register[23]);
                $display("R[24-31]=%8X %8X %8X %8X %8X %8X %8X %8X", register[24], register[25], register[26], register[27], register[28], register[29], register[30], register[31]);
            `endif
    end
end

// 2. 在读取逻辑中强制 x0 为 0 (组合逻辑读取)
assign RD1 = (RR1 == 5'b0) ? 32'h0 : register[RR1];
assign RD2 = (RR2 == 5'b0) ? 32'h0 : register[RR2];

  

    // 璇绘搷浣滐細缁勫悎閫昏緫锛堝紓姝ヨ锛?
    // 鍙杈撳叆鍦板潃鏀瑰彉锛岃緭鍑烘暟鎹珛鍗虫洿鏂?

endmodule