set DESIGN_NAME riscv

set STD_LIB  tcbn65lpwcz0d9.db
set SRAM_LIB ts1n65lpll2048x64m8_220a_ss1p08v125c.db

set_app_var search_path [list ./rtl ./lib ./work]
set_app_var target_library [list $STD_LIB]
set_app_var link_library   [list * $STD_LIB $SRAM_LIB]

file mkdir work reports reports/hhx netlist constraints sdf

define_design_lib WORK -path ./work

analyze -format verilog {
    ./rtl/top_dc.v
}

elaborate $DESIGN_NAME
current_design $DESIGN_NAME
link

set_wire_load_model -name TSMC128K_Lowk_Conservative -library tcbn65lpwcz0d9 [current_design]
set_wire_load_mode top
report_wire_load

check_design > reports/check_design_timing_first.rpt

create_clock -name clk -period 4.800 [get_ports clk]

set_clock_uncertainty 0.30 [get_clocks clk]
set_false_path -from [get_ports rst]


set_dont_touch [get_cells U_IM]
set_dont_touch [get_cells U_DM]

set DATA_INPUTS [remove_from_collection [remove_from_collection [all_inputs] [get_ports clk]] [get_ports rst]]
if {[sizeof_collection $DATA_INPUTS] > 0} {
    set_input_delay 0.50 -clock clk $DATA_INPUTS
} else {
    echo "Info: No data input ports except clk/rst. Skip set_input_delay."
}

set OUTPUTS [all_outputs]
if {[sizeof_collection $OUTPUTS] > 0} {
    set_output_delay 0.50 -clock clk $OUTPUTS
    set_load 0.05 $OUTPUTS
} else {
    echo "Info: No output ports on top design. Skip set_output_delay and set_load."
}

set_dont_touch [get_cells -hierarchical *SRAM*]

set_ungroup [get_cells U_NPC] true
set_ungroup [get_cells U_ControlUnit] true

# 允许跨模块优化
set_boundary_optimization [current_design] true

# 小组合模块可以打平，别打平 SRAM macro
set_ungroup [get_designs {ControlUnit NPC ALU EXT MUX_2to1_A MUX_3to1 MUX_3to1_B MUX_3to1_LMD}] true

# 给关键路径更高优化权重
# group_path -name IM_TO_PC \
#     -from [get_pins -hierarchical U_IM/U_IM_SRAM/Q*] \
#     -to   [get_cells -hierarchical U_PC/PC_reg*] \
#     -critical_range 2.5 \
#     -weight 10

# group_path -name IM_TO_IDEX \
#     -from [get_pins -hierarchical U_IM/U_IM_SRAM/Q*] \
#     -to   [get_cells -hierarchical U_A/A_pred_target_out_reg*] \
#     -critical_range 2.5 \
#     -weight 5

# set_critical_range 2.0 [current_design]

# 限制过大扇出和过慢转换，促使 DC 插 buffer/换大驱动
# set_max_fanout 16 [current_design]
# set_max_transition 0.20 [current_design]
# set_dont_use [get_lib_cells */*D0*]
# set_dont_use [get_lib_cells */*D1*]
# set_max_area 0

proc append_collection {base extra} {
    if {[sizeof_collection $base] == 0} {
        return $extra
    }
    if {[sizeof_collection $extra] == 0} {
        return $base
    }
    return [add_to_collection $base $extra]
}

proc collect_pins_or_exit {label direct_patterns full_name_patterns} {
    set result [get_pins -quiet __no_such_pin__]

    foreach pattern $direct_patterns {
        set pins [get_pins -quiet $pattern]
        set result [append_collection $result $pins]
    }

    foreach pattern $full_name_patterns {
        set pins [filter_collection [get_pins -quiet -hierarchical *] "full_name =~ $pattern"]
        set result [append_collection $result $pins]
    }

    set count [sizeof_collection $result]
    echo "Info: $label count = $count"
    if {$count == 0} {
        echo "Error: Cannot find pins for $label."
        echo "       Direct patterns    : $direct_patterns"
        echo "       full_name patterns : $full_name_patterns"
        echo "       Check names with: report_hierarchy and report_timing -input_pins"
        exit 1
    }
    return $result
}

# Do not use "get_pins -hierarchical U_IM/U_IM_SRAM/Q*":
# DC matches hierarchical full paths more reliably without -hierarchical, or
# through a full_name filter. The ALUOut register generated from Flopr is
# out_data_reg*, not ALUOut_reg*.
set IM_SRAM_Q_PINS [collect_pins_or_exit "IM SRAM Q pins" \
    [list U_IM/U_IM_SRAM/Q*] \
    [list */U_IM_SRAM/Q*]]

set PC_REG_D_PINS [collect_pins_or_exit "PC register D pins" \
    [list U_PC/PC_reg*/D] \
    [list */PC_reg*/D]]

set ALUOUT_REG_D_PINS [collect_pins_or_exit "ALUOut register D pins" \
    [list U_ALUOut/out_data_reg*/D] \
    [list */U_ALUOut/out_data_reg*/D]]

set_multicycle_path 2 -setup -from $IM_SRAM_Q_PINS -to $PC_REG_D_PINS
set_multicycle_path 1 -hold  -from $IM_SRAM_Q_PINS -to $PC_REG_D_PINS

set_multicycle_path 2 -setup -from $IM_SRAM_Q_PINS -to $ALUOUT_REG_D_PINS
set_multicycle_path 1 -hold  -from $IM_SRAM_Q_PINS -to $ALUOUT_REG_D_PINS

set_clock_gating_style -sequential_cell latch -positive_edge_logic and -minimum_bitwidth 4 -max_fanout 32
compile_ultra  -timing_high_effort_script
compile_ultra -incremental -timing_high_effort_script

report_qor > reports/hhx/qor_mul.rpt
report_timing -max_paths 20 > reports/hhx/timing_mul.rpt
report_area > reports/hhx/area_mul.rpt
report_area -hierarchy > reports/hhx/area_hier_mul.rpt
report_power > reports/hhx/power_mul.rpt
report_constraint -all_violators > reports/hhx/constraint_mul.rpt
report_reference > reports/hhx/reference_mul.rpt
report_timing \
    -delay max \
    -max_paths 5 \
    -input_pins \
    -nets \
    -transition_time \
    -capacitance \
    -significant_digits 4 \
    > reports/hhx/timing_detail_after_opt.rpt

write -format verilog -hierarchy -output netlist/riscv_syn_mul.v
write_sdc constraints/riscv_syn_mul.sdc
write_sdf sdf/riscv_syn_mul.sdf
