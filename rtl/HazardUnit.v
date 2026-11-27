module HazardUnit(
    input ex_valid,
    input ex_is_load,
    input [4:0] ex_rd,
    input [4:0] id_rs1,
    input [4:0] id_rs2,
    input id_use_rs1,
    input id_use_rs2,
    output stall
);

    assign stall = ex_valid && ex_is_load && (ex_rd != 5'b0) &&
                   ((id_use_rs1 && (id_rs1 == ex_rd)) ||
                    (id_use_rs2 && (id_rs2 == ex_rd)));
endmodule
