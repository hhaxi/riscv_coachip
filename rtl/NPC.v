`include "ctrl_signal_def.v"
`include "instruction_def.v"

module NPC(
    input [1:0] NPCOp,
    input [12:1] Offset12,
    input [20:1] Offset20,
    input [31:0] PC,
    input [31:0] rs,
    output reg [31:0] PCA4,
    output reg [31:0] NPC,
    input [31:0] ImmJalr,
    input [6:0] IDOpcode,
    input [2:0] IDFunct3,
    input [31:0] IDPC,
    input IDValid,
    input [31:0] IDRsValue,
    input [31:0] IDImm32,
    input IDJalrPredEn,
    input zero,
    input [31:0] idex_PC,
    input [31:0] idex_PCA4,
    input [11:0] idex_Offset,
    input [20:1] idex_Offset20,
    input [31:0] idex_Imm32,
    input [6:0] idex_opcode,
    input [2:0] idex_Funct3,
    input idex_valid,
    input idex_pred_taken,
    input [31:0] idex_pred_target,
    input [31:0] rs_ex,
    input [31:0] wb_PCA4_in,
    output PredTaken_id,
    output [31:0] PredTarget_id,
    output PipeRedirect
);
    wire [31:0] id_offset13_ext;
    wire [31:0] id_offset21_ext;
    wire [31:0] ex_offset13_ext;
    wire [31:0] ex_offset21_ext;
    wire [31:0] rs_ex_value;
    wire [31:0] actual_target_ex;
    wire branch_taken_ex;
    wire is_jal_ex;
    wire is_jalr_ex;
    wire branch_mispredict;
    wire jal_mispredict;
    wire jalr_mispredict;

    assign id_offset13_ext = {{19{Offset12[12]}}, Offset12, 1'b0};
    assign id_offset21_ext = {{11{Offset20[20]}}, Offset20, 1'b0};
    assign ex_offset13_ext = {{19{idex_Offset[11]}}, idex_Offset, 1'b0};
    assign ex_offset21_ext = {{11{idex_Offset20[20]}}, idex_Offset20, 1'b0};
    assign rs_ex_value = rs_ex;

    


// 提取指令特征
wire id_is_jal   = IDValid && (IDOpcode == `INSTR_JAL_OP);
wire id_is_jalr  = IDValid && (IDOpcode == `INSTR_JALR_OP) && (IDFunct3 == 3'b000);
wire id_is_btype = IDValid && (IDOpcode == `INSTR_BTYPE_OP);

// 预测逻辑：JAL 必跳；JALR 视使能而定；B-Type 采用 BTFN (向后跳转则预测为跳)
wire id_pred_jal_taken   = id_is_jal;
wire id_pred_jalr_taken  = id_is_jalr && IDJalrPredEn;
wire id_pred_btype_taken = id_is_btype && id_offset13_ext[31]; // offset为负代表向后跳

assign PredTaken_id = id_pred_jal_taken || id_pred_jalr_taken || id_pred_btype_taken;

// 目标地址计算 (Datapath，并行算好)
wire [31:0] id_target_jal   = IDPC + id_offset21_ext;
wire [31:0] id_target_jalr  = (IDRsValue + IDImm32) & 32'hffff_fffe;
wire [31:0] id_target_btype = IDPC + id_offset13_ext;

// ID 级预测地址多路复用
assign PredTarget_id = id_is_jal   ? id_target_jal :
                       id_is_jalr  ? id_target_jalr :
                       id_is_btype ? id_target_btype :
                                     (IDPC + 32'd4);



// 提取执行级指令特征
assign is_jal_ex   = idex_valid && (idex_opcode == `INSTR_JAL_OP);
assign is_jalr_ex  = idex_valid && (idex_opcode == `INSTR_JALR_OP);
wire   is_btype_ex = idex_valid && (idex_opcode == `INSTR_BTYPE_OP);

// 计算实际是否应该跳转
assign branch_taken_ex = is_btype_ex &&
                         (((idex_Funct3 == `INSTR_BEQ_FUNCT) && zero) ||
                          ((idex_Funct3 == `INSTR_BNE_FUNCT) && !zero));

// 计算实际的跳转目标地址 (消除原有的 case 语句，用三元运算符展开为纯组合逻辑 MUX)
assign actual_target_ex = (NPCOp == `NPC_rs)       ? ((rs_ex_value + idex_Imm32) & 32'hffff_fffe) :
                          (NPCOp == `NPC_Offset20) ? (idex_PC + ex_offset21_ext) :
                          (NPCOp == `NPC_Offset12) ? (idex_PC + ex_offset13_ext) :
                                                     idex_PCA4;



// 分支指令预测错误：跳错方向，或者方向对但地址不对
assign branch_mispredict = is_btype_ex && 
                           ((idex_pred_taken != branch_taken_ex) || 
                            (branch_taken_ex && (idex_pred_target != actual_target_ex)));

// 绝对跳转指令预测错误：没预测跳，或者跳的地址不对
assign jal_mispredict  = is_jal_ex  && (!idex_pred_taken || (idex_pred_target != actual_target_ex));
assign jalr_mispredict = is_jalr_ex && (!idex_pred_taken || (idex_pred_target != actual_target_ex));

assign PipeRedirect = branch_mispredict || jal_mispredict || jalr_mispredict;


wire [31:0] ex_recovery_pc = (branch_mispredict && !branch_taken_ex) ? idex_PCA4 : actual_target_ex;
always @(*) begin
    PCA4 = wb_PCA4_in;
// 最终的 NPC 优先级选择：
// 优先级 1: EX 级纠错请求 (冲刷流水线)
// 优先级 2: ID 级预测请求 (前端顺畅取指)
// 优先级 3: 默认 PC + 4
    NPC = PipeRedirect ? ex_recovery_pc :
             PredTaken_id ? PredTarget_id :
                            (PC + 32'd4);
end
// 计算 EX 级纠错时应该恢复的 PC
// 如果是条件分支且实际不该跳，则恢复到顺序执行的 PC (idex_PCA4)；否则修正为实际目标地址




endmodule
