set DESIGN_NAME riscv

set STD_LIB  tcbn65lpwcz0d9.db
set SRAM_LIB ts1n65lpll2048x64m8_220a_ss1p08v125c.db

set_app_var search_path [list . ./rtl ./riscv ./riscv/rtl ./lib ./work]
set_app_var target_library [list $STD_LIB]
set_app_var link_library   [list * $STD_LIB $SRAM_LIB]

define_design_lib WORK -path ./work

if {[file exists ./riscv/rtl/riscv.v]} {
    set RTL_FILES [list \
        ./riscv/rtl/riscv.v \
        ./riscv/rtl/ControlUnit.v \
        ./riscv/rtl/ALU.v \
        ./riscv/rtl/DM.v \
        ./riscv/rtl/EXT.v \
        ./riscv/rtl/Flopr.v \
        ./riscv/rtl/IM.v \
        ./riscv/rtl/IR.v \
        ./riscv/rtl/MUX_2to1_A.v \
        ./riscv/rtl/MUX_3to1.v \
        ./riscv/rtl/MUX_3to1_B.v \
        ./riscv/rtl/MUX_3to1_LMD.v \
        ./riscv/rtl/NPC.v \
        ./riscv/rtl/PC.v \
        ./riscv/rtl/RF.v \
    ]
} elseif {[file exists ./riscv/riscv.v]} {
    set RTL_FILES [list ./riscv/riscv.v]
} elseif {[file exists ./riscv.v]} {
    set RTL_FILES [list ./riscv.v]
} elseif {[file exists ./rtl/top_dc.v]} {
    set RTL_FILES [list ./rtl/top_dc.v]
} else {
    error "Cannot find RTL source. Expected ./riscv/rtl/riscv.v, ./riscv/riscv.v, ./riscv.v, or ./rtl/top_dc.v"
}

analyze -format verilog $RTL_FILES

elaborate $DESIGN_NAME
current_design $DESIGN_NAME
link

set_wire_load_model -name TSMC128K_Lowk_Conservative -library tcbn65lpwcz0d9 [current_design]
set_wire_load_mode top
report_wire_load

check_design > reports/check_design_timing_first.rpt

create_clock -name clk -period 4.800 [get_ports clk]

set_clock_uncertainty 0.30 [get_clocks clk]
set_fix_hold [get_clocks clk]
set_false_path -from [get_ports rst]

# Reset is asynchronous and high fanout. Keep it out of data-path
# optimization/DRC noise at synthesis; backend reset-tree insertion can
# handle the physical buffering.
set_ideal_network [get_ports rst]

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

# Protect only SRAM macros. Do not dont_touch the IM/DM wrappers, because
# DC must still be free to resize/buffer wrapper logic around the macros.
set_dont_touch [get_cells -hierarchical *SRAM*]

set_ungroup [get_cells U_NPC] true
set_ungroup [get_cells U_ControlUnit] true
set_ungroup [get_cells U_RF] true

# Allow cross-module timing optimization.
set_boundary_optimization [current_design] true

# Flatten small combinational modules; SRAM macros remain protected.
set_ungroup [get_designs {ControlUnit NPC ALU EXT MUX_2to1_A MUX_3to1 MUX_3to1_B MUX_3to1_LMD}] true

# Current setup-critical paths after IF/ID register insertion.
set IR_REGS      [get_cells -quiet -hierarchical U_IR/out_ins_reg*]
set IM_ADDR_PINS [get_pins  -quiet -hierarchical U_IM/U_IM_SRAM/A*]
if {[sizeof_collection $IM_ADDR_PINS] > 0} {
    if {[sizeof_collection $IR_REGS] > 0} {
        group_path -name ID_REDIRECT_TO_IM \
            -from $IR_REGS \
            -to $IM_ADDR_PINS \
            -critical_range 0.5 \
            -weight 8
    } else {
        group_path -name TO_IM_ADDR \
            -to $IM_ADDR_PINS \
            -critical_range 0.5 \
            -weight 8
    }
}

set DM_ADDR_PINS [get_pins -quiet -hierarchical U_DM/U_DM_SRAM/A*]
if {[sizeof_collection $DM_ADDR_PINS] > 0} {
    group_path -name EX_TO_DM_ADDR \
        -to $DM_ADDR_PINS \
        -critical_range 0.5 \
        -weight 6
}

set ALUOUT_REGS [get_cells -quiet -hierarchical U_ALUOut/out_data_reg*]
if {[sizeof_collection $ALUOUT_REGS] > 0} {
    group_path -name EX_TO_ALUOUT \
        -to $ALUOUT_REGS \
        -critical_range 0.5 \
        -weight 5
}

set ALUOUT_DUP_REGS [get_cells -quiet -hierarchical U_ALUOut/out_data_dup_reg*]
if {[sizeof_collection $ALUOUT_DUP_REGS] > 0} {
    # Keep the explicitly duplicated ALUOut flops. Otherwise DC can legally
    # merge them back into out_data_reg*, recreating the high-transition net
    # that the RTL duplication was meant to split.
    set_dont_touch $ALUOUT_DUP_REGS true
}

set_critical_range 2.0 [current_design]

# Use slightly tighter synthesis-only DRC targets to leave margin for the
# real report/signoff targets below. The final constraints are restored before
# reports and write_sdc.
set SYN_MAX_FANOUT     14
set SYN_MAX_TRANSITION 0.18
set RPT_MAX_FANOUT     24
set RPT_MAX_TRANSITION 0.28

# Limit excessive fanout/transition so DC inserts buffers and upsizes cells.
set_max_fanout $SYN_MAX_FANOUT [current_design]
set_max_transition $SYN_MAX_TRANSITION [current_design]
set_max_fanout 128 [get_ports rst]
set_max_transition 1.0 [get_ports rst]
set_dont_use [get_lib_cells */*D0*]
set_dont_use [get_lib_cells */*D1*]
set_max_area 0

# Prioritize design-rule cleanup for the remaining max_transition/max_fanout
# violations. Timing has already been mostly closed; these DRCs need buffer
# insertion and cell upsizing more than path restructuring.
set_cost_priority -design_rules

set_clock_gating_style \
    -sequential_cell latch \
    -positive_edge_logic and \
    -minimum_bitwidth 4 \
    -max_fanout 32

compile_ultra -timing_high_effort_script
compile_ultra -incremental -timing_high_effort_script

# Restore the real report/signoff DRC targets after synthesis-only
# over-constraint.
set_max_fanout $RPT_MAX_FANOUT [current_design]
set_max_transition $RPT_MAX_TRANSITION [current_design]
set_max_fanout 128 [get_ports rst]
set_max_transition 1.0 [get_ports rst]

report_qor > reports/hhx/qor_pipline.rpt
report_timing -max_paths 20 > reports/hhx/timing_pipline.rpt
report_area > reports/hhx/area_pipline.rpt
report_area -hierarchy > reports/hhx/area_hier_pipline.rpt
report_power > reports/hhx/power_pipline.rpt
report_constraint -all_violators -significant_digits 4 > reports/hhx/constraint_pipline.rpt
report_reference > reports/hhx/reference_pipline.rpt

report_timing \
    -delay max \
    -max_paths 5 \
    -input_pins \
    -nets \
    -transition_time \
    -capacitance \
    -significant_digits 4 \
    > reports/hhx/timing_detail_after_opt.rpt

report_timing \
    -delay min \
    -max_paths 20 \
    -input_pins \
    -nets \
    -transition_time \
    -capacitance \
    -significant_digits 4 \
    > reports/hhx/hold_detail_after_opt.rpt

write -format verilog -hierarchy -output netlist/riscv_syn_pipline.v
write_sdc constraints/riscv_syn_pipline.sdc
write_sdf sdf/riscv_syn_pipline.sdf
