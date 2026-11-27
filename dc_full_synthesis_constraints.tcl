# ============================================================
# Competition DC full-synthesis flow — local reviewable copy.
#
# Generated with archive/tooling/generate_dc_competition_tcl.py
# from the final, server-validated configuration.  The original
# server-generated Tcl could not be exported, so this is a
# parameter-equivalent reconstruction, not a byte-for-byte copy.
# The 20 critical endpoints and the 58-entry WLM partition map
# are embedded below; no local generator input file is required.
# ============================================================
set PROJECT_DIR "/home/project/cp_training_backend1/users/cpu6/target/dc_final_submission"
set RUN_DIR "/home/project/cp_training_backend1/users/cpu6/target/dc_full_synthesis_run"
if {[info exists ::env(PROJECT_DIR)] && $::env(PROJECT_DIR) ne ""} {
  set PROJECT_DIR $::env(PROJECT_DIR)
}
if {[info exists ::env(RUN_DIR)] && $::env(RUN_DIR) ne ""} {
  set RUN_DIR $::env(RUN_DIR)
}
set RUN_LABEL "final_submission_full_synthesis"
set DESIGN_NAME "riscv"
set RTL_FILES [list "$PROJECT_DIR/rtl/riscv.v"]
set FLOW_MODE "wlm"

set STD_DB "/home/project/cp_training_backend1/users/cpu6/target/zxy_practice/tsmc65lp/std/TSMCHOME/digital/Front_End/timing_power_noise/NLDM/tcbn65lp_220a/tcbn65lpwc.db"
set SRAM_DB "/home/project/cp_training_backend1/users/cpu6/target/zxy_practice/lib/ts1n65lpll2048x64m8_220a_ss1p08v125c.db"
set SRAM_CELL "TS1N65LPLL2048X64M8"
set LIB_NAME "tcbn65lpwc"
set OPERATING_CONDITION "WCCOM"
set LIBRARY_POLICY_BASIS "Competition single-corner tcbn65lpwc WCCOM plus specified SRAM DB"

set CLK_PORT "clk"
set CLK_NAME "clk"
set CLK_PERIOD_NS 5
set CLK_UNCERT_NS 0.2
set RESET_PORT "rst"
set RESET_ACTIVE_LEVEL "high"
set RESET_DEASSERT_EDGE "fall"
set RESET_CHECK_MODE "report_only"

set WIRE_LOAD_MODEL "TSMC8K_Lowk_Conservative"
set WIRE_LOAD_MODE "enclosed"
set WLM_POLICY "partition_map"

set REPORT_DIR "$RUN_DIR/reports"
set NETLIST_DIR "$RUN_DIR/netlist"
set CONSTRAINT_DIR "$RUN_DIR/constraints"
set SDF_DIR "$RUN_DIR/sdf"
set LOG_DIR "$RUN_DIR/logs"
set RUN_ARCHIVE_DIR "$RUN_DIR/archive"
set WORK_DIR "$RUN_ARCHIVE_DIR/work"
set ALIB_DIR "$RUN_ARCHIVE_DIR/alib"
set DB_DIR "$RUN_ARCHIVE_DIR/db"

foreach _dir [list $RUN_DIR $REPORT_DIR $NETLIST_DIR $CONSTRAINT_DIR $SDF_DIR $LOG_DIR \
                   $RUN_ARCHIVE_DIR $WORK_DIR $ALIB_DIR $DB_DIR] {
  file mkdir $_dir
}

set RUN_FAILED 0
set RUN_FAILURES [list]
proc mark_failure {message} {
  global RUN_FAILED RUN_FAILURES
  set RUN_FAILED 1
  lappend RUN_FAILURES $message
  puts stderr "RUN_FAILURE: $message"
}
proc write_status {status} {
  global REPORT_DIR RUN_FAILURES
  set _fp [open "$REPORT_DIR/99_run_status.rpt" "w"]
  puts $_fp "STATUS=$status"
  foreach _reason $RUN_FAILURES {puts $_fp "FAIL_REASON=$_reason"}
  close $_fp
}
proc fatal_now {message} {
  mark_failure $message
  write_status "FAIL"
  exit 2
}
proc safe_report {file_name cmd_body} {
  if {[catch {uplevel 1 [list redirect $file_name $cmd_body]} _report_error]} {
    set _fp [open $file_name "w"]
    puts $_fp "REPORT_COMMAND_FAILED"
    puts $_fp $_report_error
    close $_fp
    mark_failure "Report failed: $file_name : $_report_error"
  }
}

safe_report "$REPORT_DIR/00_file_and_physical_precheck.rpt" {
  foreach _file [concat $RTL_FILES [list $STD_DB]] {
    if {![file exists $_file]} {error "Missing mandatory input: $_file"}
    puts "FOUND: $_file"
  }
  if {![file exists $SRAM_DB]} {error "Missing SRAM DB: $SRAM_DB"}
  
puts "FLOW_MODE=wlm; physical collateral is not used."

}
if {$RUN_FAILED} {fatal_now "Input/physical precheck failed"}

remove_design -all
set_svf "$LOG_DIR/riscv_competition.svf"
if {[catch {set_app_var enable_recovery_removal_arcs true} _rr_app_var_error]} {
  fatal_now "Cannot enable recovery/removal arcs: $_rr_app_var_error"
}
if {![get_app_var enable_recovery_removal_arcs]} {
  fatal_now "enable_recovery_removal_arcs did not become true"
}
set_app_var search_path [list . $PROJECT_DIR "$PROJECT_DIR/rtl" $WORK_DIR \
  [file dirname $STD_DB] [file dirname $SRAM_DB]]
set_app_var target_library [list $STD_DB]
set_app_var link_library [list "*" $STD_DB $SRAM_DB]
set_app_var alib_library_analysis_path $ALIB_DIR
if {[catch {
  
puts "LIBRARY_ANALYSIS_POLICY=single_logical_corner_competition"
puts "SET_MIN_LIBRARY_EXECUTED=0"

} _library_policy_error]} {
  fatal_now "Single-corner library policy setup failed before link: $_library_policy_error"
}
set_host_options -max_cores 1
define_design_lib WORK -path $WORK_DIR

if {[catch {
  
puts "Logical WLM synthesis; no Milkyway/TLU+ setup."

} _physical_setup_error]} {
  fatal_now "Physical setup failed: $_physical_setup_error"
}


safe_report "$REPORT_DIR/00_run_manifest.rpt" {
  puts "SCHEMA_VERSION=4"
  puts "RUN_LABEL=final_submission_full_synthesis"
  puts "FLOW_MODE=wlm"
  puts "DESIGN_NAME=riscv"
  puts "RTL_FILES=rtl/riscv.v"
  puts "STD_DB=/home/project/cp_training_backend1/users/cpu6/target/zxy_practice/tsmc65lp/std/TSMCHOME/digital/Front_End/timing_power_noise/NLDM/tcbn65lp_220a/tcbn65lpwc.db"
  puts "SRAM_DB=/home/project/cp_training_backend1/users/cpu6/target/zxy_practice/lib/ts1n65lpll2048x64m8_220a_ss1p08v125c.db"
  puts "OPERATING_CONDITION=WCCOM"
  puts "CLOCK_PORT=clk"
  puts "CLOCK_PERIOD_NS=5"
  puts "CLOCK_UNCERTAINTY_NS=0.2"
  puts "RESET_PORT=rst"
  puts "RESET_CHECK_MODE=report_only"
  puts "RESET_TIMING_BASIS="
  puts "RESET_FALSE_PATH_POLICY=NONE_KEEP_RECOVERY_REMOVAL_VISIBLE"
  puts "CLOCK_GROUP_POLICY=SINGLE_PRIMARY_CLOCK_NO_SET_CLOCK_GROUPS"
  puts "WIRE_LOAD_MODEL=TSMC8K_Lowk_Conservative"
  puts "WIRE_LOAD_MODE=enclosed"
  puts "WLM_POLICY=partition_map"
  puts "WIRE_LOAD_BASIS=Reconstructed frozen 58-design W2B area-map evidence; top=128K subdesigns=8K enclosed"
  puts "WLM_PARTITION_COUNT=58"
  puts "COMPILE_ENGINE=ultra"
  puts "COMPILE_EFFORT=standard"
  puts "COMPILE_COMMAND=compile_ultra -gate_clock -no_autoungroup -no_boundary_optimization"
  puts "GATE_CLOCK=1"
  puts "RETIME=0"
  puts "PRESERVE_HIERARCHY=1"
  puts "BOUNDARY_OPTIMIZATION=0"
  puts "INCREMENTAL=1"
  puts "HOLD_ONLY_PASSES=1"
  puts "POWER_ACTIVITY_MODE=vectorless"
  puts "MAX_CORES=1"
  puts "PHYSICAL_BASIS="
  puts "WITH_SRAM=1"
  puts "COMPARISON_GROUP=cpu6_final_submission"
  puts "SRAM_CELL=TS1N65LPLL2048X64M8"
  puts "LIB_NAME=tcbn65lpwc"
  puts "LIBRARY_ANALYSIS_POLICY=single_logical_corner_competition"
  puts "LIBRARY_POLICY_BASIS=Competition single-corner tcbn65lpwc WCCOM plus specified SRAM DB"
  puts "CLOCK_NAME=clk"
  puts "CLOCK_CONSTRAINT_BASIS=Competition requirement 200MHz with fixed 0.200ns uncertainty"
  puts "RESET_ACTIVE_LEVEL=high"
  puts "RESET_DEASSERT_EDGE=fall"
  puts "RESET_ASYNC_DISCOVERY_BASIS="
  puts "RESET_RELEASE_MAX_NS="
  puts "RESET_RELEASE_MIN_NS="
  puts "RESET_RISE_TRANSITION_NS=0.2"
  puts "RESET_FALL_TRANSITION_NS=0.2"
  puts "CLOCK_RISE_TRANSITION_NS=0.1"
  puts "CLOCK_FALL_TRANSITION_NS=0.1"
  puts "INTERFACE_TRANSITION_BASIS=Pre-CTS finite-source sensitivity result clock=0.10ns reset=0.20ns"
  puts "MAX_TRANSITION_NS="
  puts "MAX_TRANSITION_BASIS="
  puts "MAX_CAPACITANCE_LIB_UNITS="
  puts "UNITS_BASIS=DC report_units: time=ns capacitance=pF"
  puts "MAX_CAPACITANCE_BASIS="
  puts "MAX_FANOUT="
  puts "MAX_FANOUT_BASIS="
  puts "RESET_MAX_FANOUT="
  puts "RESET_MAX_FANOUT_BASIS="
  puts "MAX_AREA="
  puts "MAX_AREA_BASIS="
  puts "MAP_EFFORT=high"
  puts "AREA_EFFORT=high"
  puts "FIX_HOLD=clock"
  puts "LOCAL_HOLD_ECO_MODE=proven_w2b_buffd0"
  puts "LOCAL_HOLD_ECO_CELL=BUFFD0"
  puts "LOCAL_HOLD_ECO_EXPECTED_TARGET_COUNT=5"
  puts "CRITICAL_ENDPOINT_FILE=EMBEDDED_RECONSTRUCTED_20_ENDPOINT_SET"
  puts "CRITICAL_ENDPOINT_COUNT=20"
  puts "CRITICAL_PATH_WEIGHT=1"
  puts "CRITICAL_PATH_CRITICAL_RANGE_NS="
  puts "CRITICAL_PATH_BASIS=EMBEDDED_RECONSTRUCTED_SERVER_VALIDATED_PWI0_BASIS"
  puts "CLOCK_GATE_CELLS=CKLNQD1"
  puts "CLOCK_GATE_CELL_BASIS=Server-verified CKLNQD1 legal integrated clock-gating reference; observed count=41"
  puts "WLM_ALLOWED_MODELS="
  puts "WLM_PARTITION_REQUIRE_EXACT_COVERAGE=1"
  puts "SAIF_FILE="
  puts "SAIF_INSTANCE="
  puts "SAIF_HIERARCHY_OPTION="
  puts "SAIF_HIERARCHY_OPTION_BASIS="
  puts "POWER_ACTIVITY_BASIS=Vectorless inherited DDC activity; no SAIF supplied"
  puts "SAIF_USE_PHASE=report_only"
  puts "MW_TECH_FILE="
  puts "MW_REFERENCE_LIBS="
  puts "TLUPLUS_MAX_FILE="
  puts "TLUPLUS_MIN_FILE="
  puts "TECH2ITF_MAP_FILE="
  puts "FLOORPLAN_FILE="
  puts "FLOORPLAN_FORMAT=def"
  puts "WLM_PARTITION_0=riscv|TSMC128K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_1=ControlUnit|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_2=ALU|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_3=DM|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_4=EXT|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_5=Flopr_0|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_6=Flopr_1|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_7=Flopr_2|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_8=IM|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_9=IR|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_10=MUX_2to1_A|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_11=MUX_3to1|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_12=MUX_3to1_B|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_13=MUX_3to1_LMD|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_14=NPC|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_15=PC|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_16=RF|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_17=SNPS_CLOCK_GATE_HIGH_DM|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_18=SNPS_CLOCK_GATE_HIGH_Flopr_0_0|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_19=SNPS_CLOCK_GATE_HIGH_Flopr_0_1|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_20=SNPS_CLOCK_GATE_HIGH_Flopr_0_2|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_21=SNPS_CLOCK_GATE_HIGH_IR|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_22=SNPS_CLOCK_GATE_HIGH_NPC|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_23=SNPS_CLOCK_GATE_HIGH_ControlUnit|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_24=SNPS_CLOCK_GATE_HIGH_IM|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_25=SNPS_CLOCK_GATE_HIGH_PC_0|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_26=SNPS_CLOCK_GATE_HIGH_RF_0|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_27=SNPS_CLOCK_GATE_HIGH_RF_1|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_28=SNPS_CLOCK_GATE_HIGH_RF_2|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_29=SNPS_CLOCK_GATE_HIGH_RF_3|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_30=SNPS_CLOCK_GATE_HIGH_RF_4|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_31=SNPS_CLOCK_GATE_HIGH_RF_5|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_32=SNPS_CLOCK_GATE_HIGH_RF_6|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_33=SNPS_CLOCK_GATE_HIGH_RF_7|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_34=SNPS_CLOCK_GATE_HIGH_RF_8|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_35=SNPS_CLOCK_GATE_HIGH_RF_9|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_36=SNPS_CLOCK_GATE_HIGH_RF_10|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_37=SNPS_CLOCK_GATE_HIGH_RF_11|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_38=SNPS_CLOCK_GATE_HIGH_RF_12|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_39=SNPS_CLOCK_GATE_HIGH_RF_13|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_40=SNPS_CLOCK_GATE_HIGH_RF_14|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_41=SNPS_CLOCK_GATE_HIGH_RF_15|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_42=SNPS_CLOCK_GATE_HIGH_RF_16|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_43=SNPS_CLOCK_GATE_HIGH_RF_17|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_44=SNPS_CLOCK_GATE_HIGH_RF_18|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_45=SNPS_CLOCK_GATE_HIGH_RF_19|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_46=SNPS_CLOCK_GATE_HIGH_RF_20|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_47=SNPS_CLOCK_GATE_HIGH_RF_21|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_48=SNPS_CLOCK_GATE_HIGH_RF_22|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_49=SNPS_CLOCK_GATE_HIGH_RF_23|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_50=SNPS_CLOCK_GATE_HIGH_RF_24|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_51=SNPS_CLOCK_GATE_HIGH_RF_25|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_52=SNPS_CLOCK_GATE_HIGH_RF_26|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_53=SNPS_CLOCK_GATE_HIGH_RF_27|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_54=SNPS_CLOCK_GATE_HIGH_RF_28|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_55=SNPS_CLOCK_GATE_HIGH_RF_29|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_56=SNPS_CLOCK_GATE_HIGH_RF_30|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
  puts "WLM_PARTITION_57=SNPS_CLOCK_GATE_HIGH_RF_31|TSMC8K_Lowk_Conservative|enclosed|reconstructed_from_validated_W2B_area_map"
}


safe_report "$REPORT_DIR/00_app_vars.rpt" {
  printvar enable_recovery_removal_arcs
  printvar search_path
  printvar target_library
  printvar link_library
  printvar alib_library_analysis_path
}
if {[catch {
  redirect "$REPORT_DIR/01_analyze_elaborate.rpt" {
    analyze -format verilog -library WORK $RTL_FILES
    elaborate $DESIGN_NAME -library WORK
  }
  current_design $DESIGN_NAME
  redirect "$REPORT_DIR/02_link.rpt" {
    set _link_ok [link]
    if {!$_link_ok} {error "link returned failure"}
  }
  uniquify
} _frontend_error]} {
  fatal_now "Analyze/elaborate/link failed: $_frontend_error"
}


set SRAM_LIB_CELLS [get_lib_cells -quiet "*/$SRAM_CELL"]
set SRAM_CELLS [get_cells -quiet -hierarchical -filter "ref_name == $SRAM_CELL"]
if {[sizeof_collection $SRAM_LIB_CELLS] == 0} {fatal_now "SRAM logical library cell not found: $SRAM_CELL"}
if {[sizeof_collection $SRAM_CELLS] != 2} {
  fatal_now "Expected exactly 2 SRAM instances, found [sizeof_collection $SRAM_CELLS]"
}
set_dont_touch $SRAM_CELLS
safe_report "$REPORT_DIR/00_sram_link_check.rpt" {
  puts "SRAM_CELL=$SRAM_CELL"
  puts "SRAM_LIBRARY_CELL_COUNT=[sizeof_collection $SRAM_LIB_CELLS]"
  puts "SRAM_INSTANCE_COUNT=[sizeof_collection $SRAM_CELLS]"
  foreach_in_collection _sram $SRAM_CELLS {puts "SRAM_INSTANCE=[get_object_name $_sram]"}
}


safe_report "$REPORT_DIR/00_report_lib_contest.rpt" {report_lib $LIB_NAME}
if {$RUN_FAILED} {fatal_now "Post-link library evidence report failed"}

if {[catch {
  puts "FLOORPLAN_STATUS=not_applicable"

} _floorplan_setup_error]} {
  fatal_now "Post-link floorplan setup failed: $_floorplan_setup_error"
}
safe_report "$REPORT_DIR/00_physical_setup.rpt" {
  puts "FLOW_MODE=$FLOW_MODE"
  if {$FLOW_MODE == "topographical"} {
    puts "SHELL_TOPOGRAPHICAL=[get_app_var shell_is_in_topographical_mode]"
    check_library
    check_tlu_plus_files
    report_physical_constraints
    puts "DCT_PHYSICAL_COMMANDS_COMPLETED=1"
    puts "Review this report for logical/physical library, SRAM macro, layer-map, and TLU+ diagnostics."
  } else {
    puts "DCT_PHYSICAL_COMMANDS_COMPLETED=NOT_APPLICABLE"
  }
}
if {$RUN_FAILED} {fatal_now "Physical evidence report failed"}

if {[catch {
  
set_operating_conditions -library $LIB_NAME $OPERATING_CONDITION
puts "LIBRARY_ANALYSIS_POLICY=single_logical_corner_competition"
puts "LIBRARY_POLICY_BASIS=$LIBRARY_POLICY_BASIS"
puts "HOLD_REMOVAL_SCOPE=specified_single_library_condition"

  
set_app_var auto_wire_load_selection false
set _wlm_saved_design [current_design]
foreach_in_collection _wlm_design [get_designs -quiet "*"] {
  current_design $_wlm_design
  set_wire_load_model -name $WIRE_LOAD_MODEL -library $LIB_NAME [current_design]
  set_wire_load_mode $WIRE_LOAD_MODE
}
current_design $_wlm_saved_design
puts "WLM_POLICY=partition_map basis=Reconstructed frozen 58-design W2B area-map evidence; top=128K subdesigns=8K enclosed"
puts "Apply per-design WLM assignments: phase=precompile require_all=0"
set _top_design_name $DESIGN_NAME
set _wlm_designs_0 [get_designs -quiet "riscv"]
if {[sizeof_collection $_wlm_designs_0] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=riscv"
}
foreach_in_collection _d $_wlm_designs_0 {
  current_design $_d
  set_wire_load_model -name "TSMC128K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC128K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_1 [get_designs -quiet "ControlUnit"]
if {[sizeof_collection $_wlm_designs_1] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=ControlUnit"
}
foreach_in_collection _d $_wlm_designs_1 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_2 [get_designs -quiet "ALU"]
if {[sizeof_collection $_wlm_designs_2] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=ALU"
}
foreach_in_collection _d $_wlm_designs_2 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_3 [get_designs -quiet "DM"]
if {[sizeof_collection $_wlm_designs_3] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=DM"
}
foreach_in_collection _d $_wlm_designs_3 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_4 [get_designs -quiet "EXT"]
if {[sizeof_collection $_wlm_designs_4] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=EXT"
}
foreach_in_collection _d $_wlm_designs_4 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_5 [get_designs -quiet "Flopr_0"]
if {[sizeof_collection $_wlm_designs_5] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=Flopr_0"
}
foreach_in_collection _d $_wlm_designs_5 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_6 [get_designs -quiet "Flopr_1"]
if {[sizeof_collection $_wlm_designs_6] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=Flopr_1"
}
foreach_in_collection _d $_wlm_designs_6 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_7 [get_designs -quiet "Flopr_2"]
if {[sizeof_collection $_wlm_designs_7] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=Flopr_2"
}
foreach_in_collection _d $_wlm_designs_7 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_8 [get_designs -quiet "IM"]
if {[sizeof_collection $_wlm_designs_8] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=IM"
}
foreach_in_collection _d $_wlm_designs_8 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_9 [get_designs -quiet "IR"]
if {[sizeof_collection $_wlm_designs_9] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=IR"
}
foreach_in_collection _d $_wlm_designs_9 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_10 [get_designs -quiet "MUX_2to1_A"]
if {[sizeof_collection $_wlm_designs_10] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=MUX_2to1_A"
}
foreach_in_collection _d $_wlm_designs_10 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_11 [get_designs -quiet "MUX_3to1"]
if {[sizeof_collection $_wlm_designs_11] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=MUX_3to1"
}
foreach_in_collection _d $_wlm_designs_11 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_12 [get_designs -quiet "MUX_3to1_B"]
if {[sizeof_collection $_wlm_designs_12] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=MUX_3to1_B"
}
foreach_in_collection _d $_wlm_designs_12 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_13 [get_designs -quiet "MUX_3to1_LMD"]
if {[sizeof_collection $_wlm_designs_13] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=MUX_3to1_LMD"
}
foreach_in_collection _d $_wlm_designs_13 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_14 [get_designs -quiet "NPC"]
if {[sizeof_collection $_wlm_designs_14] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=NPC"
}
foreach_in_collection _d $_wlm_designs_14 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_15 [get_designs -quiet "PC"]
if {[sizeof_collection $_wlm_designs_15] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=PC"
}
foreach_in_collection _d $_wlm_designs_15 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_16 [get_designs -quiet "RF"]
if {[sizeof_collection $_wlm_designs_16] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=RF"
}
foreach_in_collection _d $_wlm_designs_16 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_17 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_DM"]
if {[sizeof_collection $_wlm_designs_17] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_DM"
}
foreach_in_collection _d $_wlm_designs_17 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_18 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_0"]
if {[sizeof_collection $_wlm_designs_18] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_Flopr_0_0"
}
foreach_in_collection _d $_wlm_designs_18 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_19 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_1"]
if {[sizeof_collection $_wlm_designs_19] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_Flopr_0_1"
}
foreach_in_collection _d $_wlm_designs_19 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_20 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_2"]
if {[sizeof_collection $_wlm_designs_20] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_Flopr_0_2"
}
foreach_in_collection _d $_wlm_designs_20 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_21 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_IR"]
if {[sizeof_collection $_wlm_designs_21] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_IR"
}
foreach_in_collection _d $_wlm_designs_21 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_22 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_NPC"]
if {[sizeof_collection $_wlm_designs_22] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_NPC"
}
foreach_in_collection _d $_wlm_designs_22 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_23 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_ControlUnit"]
if {[sizeof_collection $_wlm_designs_23] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_ControlUnit"
}
foreach_in_collection _d $_wlm_designs_23 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_24 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_IM"]
if {[sizeof_collection $_wlm_designs_24] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_IM"
}
foreach_in_collection _d $_wlm_designs_24 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_25 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_PC_0"]
if {[sizeof_collection $_wlm_designs_25] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_PC_0"
}
foreach_in_collection _d $_wlm_designs_25 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_26 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_0"]
if {[sizeof_collection $_wlm_designs_26] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_0"
}
foreach_in_collection _d $_wlm_designs_26 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_27 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_1"]
if {[sizeof_collection $_wlm_designs_27] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_1"
}
foreach_in_collection _d $_wlm_designs_27 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_28 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_2"]
if {[sizeof_collection $_wlm_designs_28] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_2"
}
foreach_in_collection _d $_wlm_designs_28 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_29 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_3"]
if {[sizeof_collection $_wlm_designs_29] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_3"
}
foreach_in_collection _d $_wlm_designs_29 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_30 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_4"]
if {[sizeof_collection $_wlm_designs_30] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_4"
}
foreach_in_collection _d $_wlm_designs_30 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_31 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_5"]
if {[sizeof_collection $_wlm_designs_31] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_5"
}
foreach_in_collection _d $_wlm_designs_31 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_32 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_6"]
if {[sizeof_collection $_wlm_designs_32] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_6"
}
foreach_in_collection _d $_wlm_designs_32 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_33 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_7"]
if {[sizeof_collection $_wlm_designs_33] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_7"
}
foreach_in_collection _d $_wlm_designs_33 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_34 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_8"]
if {[sizeof_collection $_wlm_designs_34] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_8"
}
foreach_in_collection _d $_wlm_designs_34 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_35 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_9"]
if {[sizeof_collection $_wlm_designs_35] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_9"
}
foreach_in_collection _d $_wlm_designs_35 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_36 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_10"]
if {[sizeof_collection $_wlm_designs_36] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_10"
}
foreach_in_collection _d $_wlm_designs_36 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_37 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_11"]
if {[sizeof_collection $_wlm_designs_37] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_11"
}
foreach_in_collection _d $_wlm_designs_37 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_38 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_12"]
if {[sizeof_collection $_wlm_designs_38] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_12"
}
foreach_in_collection _d $_wlm_designs_38 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_39 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_13"]
if {[sizeof_collection $_wlm_designs_39] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_13"
}
foreach_in_collection _d $_wlm_designs_39 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_40 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_14"]
if {[sizeof_collection $_wlm_designs_40] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_14"
}
foreach_in_collection _d $_wlm_designs_40 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_41 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_15"]
if {[sizeof_collection $_wlm_designs_41] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_15"
}
foreach_in_collection _d $_wlm_designs_41 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_42 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_16"]
if {[sizeof_collection $_wlm_designs_42] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_16"
}
foreach_in_collection _d $_wlm_designs_42 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_43 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_17"]
if {[sizeof_collection $_wlm_designs_43] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_17"
}
foreach_in_collection _d $_wlm_designs_43 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_44 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_18"]
if {[sizeof_collection $_wlm_designs_44] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_18"
}
foreach_in_collection _d $_wlm_designs_44 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_45 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_19"]
if {[sizeof_collection $_wlm_designs_45] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_19"
}
foreach_in_collection _d $_wlm_designs_45 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_46 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_20"]
if {[sizeof_collection $_wlm_designs_46] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_20"
}
foreach_in_collection _d $_wlm_designs_46 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_47 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_21"]
if {[sizeof_collection $_wlm_designs_47] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_21"
}
foreach_in_collection _d $_wlm_designs_47 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_48 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_22"]
if {[sizeof_collection $_wlm_designs_48] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_22"
}
foreach_in_collection _d $_wlm_designs_48 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_49 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_23"]
if {[sizeof_collection $_wlm_designs_49] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_23"
}
foreach_in_collection _d $_wlm_designs_49 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_50 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_24"]
if {[sizeof_collection $_wlm_designs_50] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_24"
}
foreach_in_collection _d $_wlm_designs_50 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_51 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_25"]
if {[sizeof_collection $_wlm_designs_51] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_25"
}
foreach_in_collection _d $_wlm_designs_51 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_52 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_26"]
if {[sizeof_collection $_wlm_designs_52] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_26"
}
foreach_in_collection _d $_wlm_designs_52 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_53 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_27"]
if {[sizeof_collection $_wlm_designs_53] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_27"
}
foreach_in_collection _d $_wlm_designs_53 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_54 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_28"]
if {[sizeof_collection $_wlm_designs_54] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_28"
}
foreach_in_collection _d $_wlm_designs_54 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_55 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_29"]
if {[sizeof_collection $_wlm_designs_55] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_29"
}
foreach_in_collection _d $_wlm_designs_55 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_56 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_30"]
if {[sizeof_collection $_wlm_designs_56] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_30"
}
foreach_in_collection _d $_wlm_designs_56 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_57 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_31"]
if {[sizeof_collection $_wlm_designs_57] == 0} {
  puts "WLM_PARTITION_DEFERRED phase=precompile design=SNPS_CLOCK_GATE_HIGH_RF_31"
}
foreach_in_collection _d $_wlm_designs_57 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=precompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name


set _wlm_default_libs [get_libs -quiet $LIB_NAME]
if {[sizeof_collection $_wlm_default_libs] != 1} {
  error "Expected exactly one loaded library for WLM inheritance setup: $LIB_NAME"
}
set _wlm_default_before [get_attribute $_wlm_default_libs default_wire_load]
set _wlm_default_remove_error ""
if {[catch {
  remove_attribute $_wlm_default_libs default_wire_load
} _wlm_default_remove_error]} {
  error "Cannot remove in-memory library default_wire_load for enclosed inheritance: $_wlm_default_remove_error"
}
set _wlm_default_after ""
set _wlm_default_read_error ""
if {[catch {
  set _wlm_default_after [get_attribute $_wlm_default_libs default_wire_load]
} _wlm_default_read_error]} {
  set _wlm_default_after ""
}
if {![string equal $_wlm_default_after ""]} {
  error "Library default_wire_load removal readback mismatch: expected=<EMPTY> actual=$_wlm_default_after"
}
puts "LIBRARY_DEFAULT_WLM_INHERITANCE=PASS LIB=$LIB_NAME BEFORE=$_wlm_default_before AFTER=<EMPTY> MODE=enclosed PERSISTED_TO_DB=NO"

report_wire_load

} _analysis_context_error]} {
  fatal_now "Operating condition/WLM setup failed: $_analysis_context_error"
}

if {[sizeof_collection [get_ports -quiet $CLK_PORT]] != 1} {
  fatal_now "Expected exactly one clock port named $CLK_PORT"
}
if {[sizeof_collection [get_ports -quiet $RESET_PORT]] != 1} {
  fatal_now "Expected exactly one reset port named $RESET_PORT"
}
if {[catch {
  create_clock -name $CLK_NAME -period $CLK_PERIOD_NS [get_ports $CLK_PORT]
  set_clock_uncertainty $CLK_UNCERT_NS [get_clocks $CLK_NAME]
} _clock_constraint_error]} {
  fatal_now "Clock constraint setup failed: $_clock_constraint_error"
}

safe_report "$REPORT_DIR/05_operating_condition_and_interconnect.rpt" {
  list_libs
  report_operating_conditions -library $LIB_NAME
  report_design
  if {$FLOW_MODE == "wlm"} {
    puts "WLM_POLICY=$WLM_POLICY"
    if {$WLM_POLICY == "library_auto"} {
      puts "APPLIED_WIRE_LOAD_MODEL=LIBRARY_AUTO_SEE_REPORT_WIRE_LOAD"
    } else {
      puts "APPLIED_WIRE_LOAD_MODEL=$WIRE_LOAD_MODEL"
    }
    puts "APPLIED_WIRE_LOAD_MODE=$WIRE_LOAD_MODE"
    report_wire_load
  } else {
    puts "APPLIED_INTERCONNECT=topographical"
  }
}
safe_report "$REPORT_DIR/05_wire_load_actual.rpt" {
  if {$FLOW_MODE == "wlm"} {
    set _wlm_report_saved_design [current_design]
    foreach_in_collection _wlm_report_design [get_designs -quiet "*"] {
      current_design $_wlm_report_design
      puts "BEGIN_ACTUAL_WLM_DESIGN=[get_object_name [current_design]]"
      set _wlm_actual_mode_error ""
      if {[catch {
        set _wlm_actual_mode [get_attribute [current_design] wire_load_mode]
      } _wlm_actual_mode_error] || $_wlm_actual_mode == ""} {
        puts "WIRE_LOAD_MODE_QUERY=UNAVAILABLE"
        puts "WIRE_LOAD_MODE_QUERY_ERROR=$_wlm_actual_mode_error"
      } else {
        puts "WIRE_LOAD_MODE=$_wlm_actual_mode"
      }
      report_wire_load
      puts "END_ACTUAL_WLM_DESIGN"
    }
    current_design $_wlm_report_saved_design
  } else {
    puts "WLM_NOT_APPLICABLE_IN_TOPOGRAPHICAL_MODE"
  }
}
current_design $DESIGN_NAME
if {$RUN_FAILED} {fatal_now "Precompile WLM evidence report failed"}

safe_report "$REPORT_DIR/06_constraint_policy.rpt" {
  
puts "RESET_CHECK_MODE=report_only"
puts "No reset release input-delay window is applied; slew, if configured, is handled independently below."
puts "Recovery/removal cannot be submission PASS in report_only mode."

  puts "RESET_INPUT_SLEW_BASIS=Pre-CTS finite-source sensitivity result clock=0.10ns reset=0.20ns"
set_input_transition -rise 0.2 [get_ports $RESET_PORT]
set_input_transition -fall 0.2 [get_ports $RESET_PORT]
puts "CLOCK_SOURCE_SLEW_BASIS=Pre-CTS finite-source sensitivity result clock=0.10ns reset=0.20ns"
set_clock_transition -rise 0.1 [get_clocks $CLK_NAME]
set_clock_transition -fall 0.1 [get_clocks $CLK_NAME]

  puts "UNITS_BASIS=DC report_units: time=ns capacitance=pF"
puts "INTERFACE_TRANSITION_BASIS=Pre-CTS finite-source sensitivity result clock=0.10ns reset=0.20ns"
puts "MAX_TRANSITION_NS=library_default; no user override"
puts "MAX_CAPACITANCE_LIB_UNITS=library_default; no user override"
puts "MAX_FANOUT=library_default; no user override"
puts "MAX_AREA=unset; no contest/backend area ceiling supplied"
puts "RESET_MAX_FANOUT=unset; no reset-specific override"

  
set _fix_hold_clocks [get_clocks $CLK_NAME]
set _fix_hold_clock_count [sizeof_collection $_fix_hold_clocks]
puts "FIX_HOLD=clock"
puts "FIX_HOLD_CLOCK_COUNT=$_fix_hold_clock_count"
if {$_fix_hold_clock_count != 1} {
  error "FIX_HOLD=clock requires exactly one clock named $CLK_NAME; found $_fix_hold_clock_count"
}
set_fix_hold $_fix_hold_clocks
puts "FIX_HOLD_COMMAND_STATUS=APPLIED_NO_TOOL_ERROR"
puts "FIX_HOLD_NOTE=compile may trade setup/area/power/runtime to repair min paths"

  
set _critical_endpoint_names [list "U_PC/PC_reg\[31\]/D" "U_PC/PC_reg\[30\]/D" "U_ALUout/out_data_reg\[31\]/D" "U_PC/ifid_PCA4_reg\[31\]/D" "U_IM/U_IM_SRAM/A\[9\]" "U_ALUout/out_data_reg\[30\]/D" "U_IM/U_IM_SRAM/A\[5\]" "U_IM/U_IM_SRAM/A\[0\]" "U_IM/U_IM_SRAM/A\[1\]" "U_IM/U_IM_SRAM/A\[2\]" "U_IM/U_IM_SRAM/A\[3\]" "U_IM/U_IM_SRAM/A\[4\]" "U_IM/U_IM_SRAM/A\[6\]" "U_IM/U_IM_SRAM/A\[7\]" "U_IM/U_IM_SRAM/A\[8\]" "U_PC/ifid_PCA4_reg\[30\]/D" "U_PC/PC_reg\[29\]/D" "U_ALUout/out_data_reg\[29\]/D" "U_PC/PC_reg\[28\]/D" "U_ALUout/out_data_reg\[0\]/D"]
set _critical_endpoint_patterns [list {U_PC/PC_reg\[31\]/D} {U_PC/PC_reg\[30\]/D} {U_ALUout/out_data_reg\[31\]/D} {U_PC/ifid_PCA4_reg\[31\]/D} {U_IM/U_IM_SRAM/A\[9\]} {U_ALUout/out_data_reg\[30\]/D} {U_IM/U_IM_SRAM/A\[5\]} {U_IM/U_IM_SRAM/A\[0\]} {U_IM/U_IM_SRAM/A\[1\]} {U_IM/U_IM_SRAM/A\[2\]} {U_IM/U_IM_SRAM/A\[3\]} {U_IM/U_IM_SRAM/A\[4\]} {U_IM/U_IM_SRAM/A\[6\]} {U_IM/U_IM_SRAM/A\[7\]} {U_IM/U_IM_SRAM/A\[8\]} {U_PC/ifid_PCA4_reg\[30\]/D} {U_PC/PC_reg\[29\]/D} {U_ALUout/out_data_reg\[29\]/D} {U_PC/PC_reg\[28\]/D} {U_ALUout/out_data_reg\[0\]/D}]
set _critical_expected_count [llength $_critical_endpoint_names]
set _critical_exact_pin_patterns [list]
set _critical_macro_cell_patterns [list]
set _critical_exact_pin_endpoint_count 0
set _critical_macro_fallback_endpoint_count 0
set _critical_unresolved_names [list]
puts "CRITICAL_ENDPOINT_DEBUG_BEGIN"
foreach _critical_endpoint_name $_critical_endpoint_names _critical_endpoint_pattern $_critical_endpoint_patterns {
  set _critical_one_pin [get_pins -quiet $_critical_endpoint_pattern]
  set _critical_one_pin_count [sizeof_collection $_critical_one_pin]
  if {$_critical_one_pin_count == 1} {
    lappend _critical_exact_pin_patterns $_critical_endpoint_pattern
    incr _critical_exact_pin_endpoint_count
    puts "CRITICAL_ENDPOINT_DEBUG NAME=$_critical_endpoint_name PIN_PATTERN=$_critical_endpoint_pattern PIN_COUNT=1 RESOLUTION=EXACT_PIN"
  } elseif {$_critical_one_pin_count == 0} {
    # A timing report endpoint can be a timing-table pin on a linked macro.
    # Such an endpoint is not guaranteed to be queryable as a design get_pins
    # object in this DC release.  Resolve its parent macro explicitly and later
    # group all input pins of that macro; never discard it silently.
    set _critical_parent_name [file dirname $_critical_endpoint_name]
    set _critical_parent_pattern [file dirname $_critical_endpoint_pattern]
    set _critical_one_cell [get_cells -quiet $_critical_parent_pattern]
    set _critical_one_cell_count [sizeof_collection $_critical_one_cell]
    if {$_critical_one_cell_count == 1} {
      lappend _critical_macro_cell_patterns $_critical_parent_pattern
      incr _critical_macro_fallback_endpoint_count
      puts "CRITICAL_ENDPOINT_DEBUG NAME=$_critical_endpoint_name PIN_PATTERN=$_critical_endpoint_pattern PIN_COUNT=0 PARENT=$_critical_parent_name PARENT_PATTERN=$_critical_parent_pattern PARENT_CELL_COUNT=1 RESOLUTION=MACRO_CELL_FALLBACK"
    } else {
      lappend _critical_unresolved_names $_critical_endpoint_name
      puts "CRITICAL_ENDPOINT_DEBUG NAME=$_critical_endpoint_name PIN_PATTERN=$_critical_endpoint_pattern PIN_COUNT=0 PARENT=$_critical_parent_name PARENT_PATTERN=$_critical_parent_pattern PARENT_CELL_COUNT=$_critical_one_cell_count RESOLUTION=UNRESOLVED"
    }
  } else {
    lappend _critical_unresolved_names $_critical_endpoint_name
    puts "CRITICAL_ENDPOINT_DEBUG NAME=$_critical_endpoint_name PIN_PATTERN=$_critical_endpoint_pattern PIN_COUNT=$_critical_one_pin_count RESOLUTION=AMBIGUOUS_PIN"
  }
}
set _critical_exact_pin_patterns [lsort -unique $_critical_exact_pin_patterns]
set _critical_macro_cell_patterns [lsort -unique $_critical_macro_cell_patterns]
set _critical_unresolved_count [llength $_critical_unresolved_names]
set _critical_resolved_endpoint_count [expr {$_critical_exact_pin_endpoint_count + $_critical_macro_fallback_endpoint_count}]

# Always create valid collection handles, even when one resolution class is
# empty, so the debug counters below remain safe on old DC Tcl releases.
if {[llength $_critical_exact_pin_patterns] > 0} {
  set _critical_endpoint_pins [get_pins -quiet $_critical_exact_pin_patterns]
} else {
  set _critical_endpoint_pins [get_pins -quiet [list __critical_no_such_pin__]]
}
if {[llength $_critical_macro_cell_patterns] > 0} {
  set _critical_macro_cells [get_cells -quiet $_critical_macro_cell_patterns]
  set _critical_macro_input_pins [get_pins -quiet -of_objects $_critical_macro_cells -filter "direction == in"]
} else {
  set _critical_macro_cells [get_cells -quiet [list __critical_no_such_cell__]]
  set _critical_macro_input_pins [get_pins -quiet [list __critical_no_such_pin__]]
}
set _critical_group_pin_count [sizeof_collection $_critical_endpoint_pins]
set _critical_macro_cell_count [sizeof_collection $_critical_macro_cells]
set _critical_macro_input_pin_count [sizeof_collection $_critical_macro_input_pins]
puts "CRITICAL_ENDPOINT_DEBUG_END"
puts "CRITICAL_PATH_GROUP=critical_setup"
puts "CRITICAL_PATH_GROUP_MACRO_FALLBACK=critical_setup_macro"
puts "CRITICAL_ENDPOINT_FILE=EMBEDDED_RECONSTRUCTED_20_ENDPOINT_SET"
puts "CRITICAL_PATH_BASIS=EMBEDDED_RECONSTRUCTED_SERVER_VALIDATED_PWI0_BASIS"
puts "CRITICAL_PATH_WEIGHT=1"
puts "CRITICAL_PATH_CRITICAL_RANGE_NS="
puts "CRITICAL_ENDPOINT_EXPECTED_COUNT=$_critical_expected_count"
puts "CRITICAL_ENDPOINT_SOURCE_COUNT=$_critical_expected_count"
puts "CRITICAL_ENDPOINT_EXACT_PIN_ENDPOINT_COUNT=$_critical_exact_pin_endpoint_count"
puts "CRITICAL_ENDPOINT_MACRO_FALLBACK_ENDPOINT_COUNT=$_critical_macro_fallback_endpoint_count"
puts "CRITICAL_ENDPOINT_RESOLVED_COUNT=$_critical_resolved_endpoint_count"
puts "CRITICAL_ENDPOINT_UNRESOLVED_COUNT=$_critical_unresolved_count"
puts "CRITICAL_ENDPOINT_UNRESOLVED_NAMES=[join $_critical_unresolved_names ,]"
puts "CRITICAL_ENDPOINT_GROUP_PIN_COUNT=$_critical_group_pin_count"
puts "CRITICAL_ENDPOINT_MACRO_CELL_COUNT=$_critical_macro_cell_count"
puts "CRITICAL_ENDPOINT_MACRO_INPUT_PIN_COUNT=$_critical_macro_input_pin_count"
if {$_critical_resolved_endpoint_count != $_critical_expected_count ||
    $_critical_unresolved_count != 0 ||
    $_critical_group_pin_count != $_critical_exact_pin_endpoint_count ||
    $_critical_macro_cell_count != [llength $_critical_macro_cell_patterns] ||
    ($_critical_macro_fallback_endpoint_count > 0 && $_critical_macro_input_pin_count == 0)} {
  puts "CRITICAL_ENDPOINT_LOOKUP_STATUS=FAIL"
  error "Critical endpoint resolution failed: source=$_critical_expected_count exact_pin_endpoints=$_critical_exact_pin_endpoint_count macro_fallback_endpoints=$_critical_macro_fallback_endpoint_count unresolved=$_critical_unresolved_count grouped_pins=$_critical_group_pin_count macro_cells=$_critical_macro_cell_count macro_input_pins=$_critical_macro_input_pin_count unresolved_names=[join $_critical_unresolved_names ,]"
}
puts "CRITICAL_ENDPOINT_PATTERN_MODE=LITERAL_GLOB_ESCAPED"
if {$_critical_macro_fallback_endpoint_count > 0} {
  puts "CRITICAL_ENDPOINT_LOOKUP_STATUS=PASS_WITH_MACRO_FALLBACK"
} else {
  puts "CRITICAL_ENDPOINT_LOOKUP_STATUS=PASS_EXACT_PINS"
}
if {$_critical_group_pin_count > 0} {
  group_path -name critical_setup -to $_critical_endpoint_pins -weight 1
  puts "CRITICAL_PATH_GROUP_PIN_STATUS=APPLIED"
} else {
  puts "CRITICAL_PATH_GROUP_PIN_STATUS=EMPTY_NOT_APPLIED"
}
if {$_critical_macro_input_pin_count > 0} {
  group_path -name critical_setup_macro -to $_critical_macro_input_pins -weight 1
  puts "CRITICAL_PATH_GROUP_MACRO_STATUS=APPLIED"
} else {
  puts "CRITICAL_PATH_GROUP_MACRO_STATUS=EMPTY_NOT_APPLIED"
}
puts "CRITICAL_PATH_GROUP_STATUS=APPLIED_NO_TOOL_ERROR"

}
if {$RUN_FAILED} {fatal_now "Constraint setup failed"}

safe_report "$REPORT_DIR/07_clock_before_compile.rpt" {report_clock}
safe_report "$REPORT_DIR/08_check_timing_before_compile.rpt" {check_timing}
safe_report "$REPORT_DIR/09_constraint_before_compile.rpt" {report_constraint -all}
safe_report "$REPORT_DIR/09a_power_activity_before_compile.rpt" {puts "POWER_ACTIVITY_PRECOMPILE=none_vectorless"
}
if {$RUN_FAILED} {fatal_now "Precompile power-activity setup failed"}

safe_report "$REPORT_DIR/10_compile_configuration.rpt" {
  puts "FLOW_MODE=$FLOW_MODE"
  puts "COMPILE_COMMAND=compile_ultra -gate_clock -no_autoungroup -no_boundary_optimization"
}
if {[catch {
  redirect "$REPORT_DIR/11_compile.rpt" {compile_ultra -gate_clock -no_autoungroup -no_boundary_optimization}
} _compile_error]} {
  fatal_now "Primary compile failed: $_compile_error"
}


if {[catch {
  redirect "$REPORT_DIR/11a_compile_incremental.rpt" {compile_ultra -incremental}
} _incremental_error]} {
  fatal_now "compile_ultra -incremental failed: $_incremental_error"
}


safe_report "$REPORT_DIR/11b_compile_hold_only_help.rpt" {help compile}
safe_report "$REPORT_DIR/11b_compile_hold_only_summary.rpt" {
  puts "HOLD_ONLY_PASSES=1"
  puts "HOLD_ONLY_COMMAND=compile -map_effort high -incremental_mapping -only_hold_time"
  puts "HOLD_ONLY_SCOPE=MIN_DELAY_ONLY_NO_CONSTRAINT_OVERRIDE"
}
if {[catch {
  redirect "$REPORT_DIR/11b_compile_hold_only_pass_01.rpt" {compile -map_effort high -incremental_mapping -only_hold_time}
} _hold_only_error_01]} {
  fatal_now "hold-only compile pass 1 failed: $_hold_only_error_01"
}


if {[catch {
  
set_app_var auto_wire_load_selection false
set _wlm_reapply_saved_design [current_design]
foreach_in_collection _wlm_reapply_design [get_designs -quiet "*"] {
  current_design $_wlm_reapply_design
  set_wire_load_model -name $WIRE_LOAD_MODEL -library $LIB_NAME [current_design]
  set_wire_load_mode $WIRE_LOAD_MODE
}
current_design $_wlm_reapply_saved_design
puts "Apply per-design WLM assignments: phase=postcompile require_all=1"
set _top_design_name $DESIGN_NAME
set _wlm_designs_0 [get_designs -quiet "riscv"]
if {[sizeof_collection $_wlm_designs_0] == 0} {
  error "WLM partition design did not match after compile: riscv"
}
foreach_in_collection _d $_wlm_designs_0 {
  current_design $_d
  set_wire_load_model -name "TSMC128K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC128K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_1 [get_designs -quiet "ControlUnit"]
if {[sizeof_collection $_wlm_designs_1] == 0} {
  error "WLM partition design did not match after compile: ControlUnit"
}
foreach_in_collection _d $_wlm_designs_1 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_2 [get_designs -quiet "ALU"]
if {[sizeof_collection $_wlm_designs_2] == 0} {
  error "WLM partition design did not match after compile: ALU"
}
foreach_in_collection _d $_wlm_designs_2 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_3 [get_designs -quiet "DM"]
if {[sizeof_collection $_wlm_designs_3] == 0} {
  error "WLM partition design did not match after compile: DM"
}
foreach_in_collection _d $_wlm_designs_3 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_4 [get_designs -quiet "EXT"]
if {[sizeof_collection $_wlm_designs_4] == 0} {
  error "WLM partition design did not match after compile: EXT"
}
foreach_in_collection _d $_wlm_designs_4 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_5 [get_designs -quiet "Flopr_0"]
if {[sizeof_collection $_wlm_designs_5] == 0} {
  error "WLM partition design did not match after compile: Flopr_0"
}
foreach_in_collection _d $_wlm_designs_5 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_6 [get_designs -quiet "Flopr_1"]
if {[sizeof_collection $_wlm_designs_6] == 0} {
  error "WLM partition design did not match after compile: Flopr_1"
}
foreach_in_collection _d $_wlm_designs_6 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_7 [get_designs -quiet "Flopr_2"]
if {[sizeof_collection $_wlm_designs_7] == 0} {
  error "WLM partition design did not match after compile: Flopr_2"
}
foreach_in_collection _d $_wlm_designs_7 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_8 [get_designs -quiet "IM"]
if {[sizeof_collection $_wlm_designs_8] == 0} {
  error "WLM partition design did not match after compile: IM"
}
foreach_in_collection _d $_wlm_designs_8 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_9 [get_designs -quiet "IR"]
if {[sizeof_collection $_wlm_designs_9] == 0} {
  error "WLM partition design did not match after compile: IR"
}
foreach_in_collection _d $_wlm_designs_9 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_10 [get_designs -quiet "MUX_2to1_A"]
if {[sizeof_collection $_wlm_designs_10] == 0} {
  error "WLM partition design did not match after compile: MUX_2to1_A"
}
foreach_in_collection _d $_wlm_designs_10 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_11 [get_designs -quiet "MUX_3to1"]
if {[sizeof_collection $_wlm_designs_11] == 0} {
  error "WLM partition design did not match after compile: MUX_3to1"
}
foreach_in_collection _d $_wlm_designs_11 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_12 [get_designs -quiet "MUX_3to1_B"]
if {[sizeof_collection $_wlm_designs_12] == 0} {
  error "WLM partition design did not match after compile: MUX_3to1_B"
}
foreach_in_collection _d $_wlm_designs_12 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_13 [get_designs -quiet "MUX_3to1_LMD"]
if {[sizeof_collection $_wlm_designs_13] == 0} {
  error "WLM partition design did not match after compile: MUX_3to1_LMD"
}
foreach_in_collection _d $_wlm_designs_13 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_14 [get_designs -quiet "NPC"]
if {[sizeof_collection $_wlm_designs_14] == 0} {
  error "WLM partition design did not match after compile: NPC"
}
foreach_in_collection _d $_wlm_designs_14 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_15 [get_designs -quiet "PC"]
if {[sizeof_collection $_wlm_designs_15] == 0} {
  error "WLM partition design did not match after compile: PC"
}
foreach_in_collection _d $_wlm_designs_15 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_16 [get_designs -quiet "RF"]
if {[sizeof_collection $_wlm_designs_16] == 0} {
  error "WLM partition design did not match after compile: RF"
}
foreach_in_collection _d $_wlm_designs_16 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_17 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_DM"]
if {[sizeof_collection $_wlm_designs_17] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_DM"
}
foreach_in_collection _d $_wlm_designs_17 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_18 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_0"]
if {[sizeof_collection $_wlm_designs_18] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_Flopr_0_0"
}
foreach_in_collection _d $_wlm_designs_18 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_19 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_1"]
if {[sizeof_collection $_wlm_designs_19] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_Flopr_0_1"
}
foreach_in_collection _d $_wlm_designs_19 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_20 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_Flopr_0_2"]
if {[sizeof_collection $_wlm_designs_20] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_Flopr_0_2"
}
foreach_in_collection _d $_wlm_designs_20 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_21 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_IR"]
if {[sizeof_collection $_wlm_designs_21] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_IR"
}
foreach_in_collection _d $_wlm_designs_21 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_22 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_NPC"]
if {[sizeof_collection $_wlm_designs_22] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_NPC"
}
foreach_in_collection _d $_wlm_designs_22 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_23 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_ControlUnit"]
if {[sizeof_collection $_wlm_designs_23] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_ControlUnit"
}
foreach_in_collection _d $_wlm_designs_23 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_24 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_IM"]
if {[sizeof_collection $_wlm_designs_24] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_IM"
}
foreach_in_collection _d $_wlm_designs_24 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_25 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_PC_0"]
if {[sizeof_collection $_wlm_designs_25] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_PC_0"
}
foreach_in_collection _d $_wlm_designs_25 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_26 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_0"]
if {[sizeof_collection $_wlm_designs_26] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_0"
}
foreach_in_collection _d $_wlm_designs_26 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_27 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_1"]
if {[sizeof_collection $_wlm_designs_27] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_1"
}
foreach_in_collection _d $_wlm_designs_27 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_28 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_2"]
if {[sizeof_collection $_wlm_designs_28] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_2"
}
foreach_in_collection _d $_wlm_designs_28 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_29 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_3"]
if {[sizeof_collection $_wlm_designs_29] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_3"
}
foreach_in_collection _d $_wlm_designs_29 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_30 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_4"]
if {[sizeof_collection $_wlm_designs_30] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_4"
}
foreach_in_collection _d $_wlm_designs_30 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_31 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_5"]
if {[sizeof_collection $_wlm_designs_31] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_5"
}
foreach_in_collection _d $_wlm_designs_31 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_32 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_6"]
if {[sizeof_collection $_wlm_designs_32] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_6"
}
foreach_in_collection _d $_wlm_designs_32 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_33 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_7"]
if {[sizeof_collection $_wlm_designs_33] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_7"
}
foreach_in_collection _d $_wlm_designs_33 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_34 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_8"]
if {[sizeof_collection $_wlm_designs_34] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_8"
}
foreach_in_collection _d $_wlm_designs_34 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_35 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_9"]
if {[sizeof_collection $_wlm_designs_35] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_9"
}
foreach_in_collection _d $_wlm_designs_35 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_36 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_10"]
if {[sizeof_collection $_wlm_designs_36] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_10"
}
foreach_in_collection _d $_wlm_designs_36 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_37 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_11"]
if {[sizeof_collection $_wlm_designs_37] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_11"
}
foreach_in_collection _d $_wlm_designs_37 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_38 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_12"]
if {[sizeof_collection $_wlm_designs_38] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_12"
}
foreach_in_collection _d $_wlm_designs_38 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_39 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_13"]
if {[sizeof_collection $_wlm_designs_39] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_13"
}
foreach_in_collection _d $_wlm_designs_39 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_40 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_14"]
if {[sizeof_collection $_wlm_designs_40] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_14"
}
foreach_in_collection _d $_wlm_designs_40 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_41 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_15"]
if {[sizeof_collection $_wlm_designs_41] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_15"
}
foreach_in_collection _d $_wlm_designs_41 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_42 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_16"]
if {[sizeof_collection $_wlm_designs_42] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_16"
}
foreach_in_collection _d $_wlm_designs_42 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_43 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_17"]
if {[sizeof_collection $_wlm_designs_43] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_17"
}
foreach_in_collection _d $_wlm_designs_43 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_44 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_18"]
if {[sizeof_collection $_wlm_designs_44] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_18"
}
foreach_in_collection _d $_wlm_designs_44 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_45 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_19"]
if {[sizeof_collection $_wlm_designs_45] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_19"
}
foreach_in_collection _d $_wlm_designs_45 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_46 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_20"]
if {[sizeof_collection $_wlm_designs_46] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_20"
}
foreach_in_collection _d $_wlm_designs_46 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_47 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_21"]
if {[sizeof_collection $_wlm_designs_47] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_21"
}
foreach_in_collection _d $_wlm_designs_47 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_48 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_22"]
if {[sizeof_collection $_wlm_designs_48] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_22"
}
foreach_in_collection _d $_wlm_designs_48 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_49 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_23"]
if {[sizeof_collection $_wlm_designs_49] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_23"
}
foreach_in_collection _d $_wlm_designs_49 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_50 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_24"]
if {[sizeof_collection $_wlm_designs_50] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_24"
}
foreach_in_collection _d $_wlm_designs_50 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_51 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_25"]
if {[sizeof_collection $_wlm_designs_51] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_25"
}
foreach_in_collection _d $_wlm_designs_51 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_52 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_26"]
if {[sizeof_collection $_wlm_designs_52] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_26"
}
foreach_in_collection _d $_wlm_designs_52 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_53 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_27"]
if {[sizeof_collection $_wlm_designs_53] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_27"
}
foreach_in_collection _d $_wlm_designs_53 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_54 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_28"]
if {[sizeof_collection $_wlm_designs_54] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_28"
}
foreach_in_collection _d $_wlm_designs_54 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_55 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_29"]
if {[sizeof_collection $_wlm_designs_55] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_29"
}
foreach_in_collection _d $_wlm_designs_55 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_56 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_30"]
if {[sizeof_collection $_wlm_designs_56] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_30"
}
foreach_in_collection _d $_wlm_designs_56 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name
set _wlm_designs_57 [get_designs -quiet "SNPS_CLOCK_GATE_HIGH_RF_31"]
if {[sizeof_collection $_wlm_designs_57] == 0} {
  error "WLM partition design did not match after compile: SNPS_CLOCK_GATE_HIGH_RF_31"
}
foreach_in_collection _d $_wlm_designs_57 {
  current_design $_d
  set_wire_load_model -name "TSMC8K_Lowk_Conservative" -library $LIB_NAME [current_design]
  set_wire_load_mode "enclosed"
  puts "WLM_PARTITION phase=postcompile design=[get_object_name [current_design]] model=TSMC8K_Lowk_Conservative mode=enclosed basis=reconstructed_from_validated_W2B_area_map"
}
current_design $_top_design_name

current_design $DESIGN_NAME
  puts "POSTCOMPILE_WLM_REAPPLY=partition_map"
  
  current_design $DESIGN_NAME
  update_timing
} _postcompile_wlm_error]} {
  fatal_now "Post-compile WLM reapply failed: $_postcompile_wlm_error"
}


# Formal W2B hold close-out.  Do not replace this with endpoint false paths:
# these are real same-clock min-delay paths, including synchronizer stage 1->2.
set _lhe_negative_paths [get_timing_paths -delay_type min -slack_lesser_than 0.0 \
  -nworst 1 -max_paths 200]
set _lhe_negative_count [sizeof_collection $_lhe_negative_paths]
set _lhe_pc4_count 0
set _lhe_rfwrite_count 0
set _lhe_sync_count 0
set _lhe_other_count 0
set _lhe_target_names [list]
set _lhe_target_rows [list]
foreach_in_collection _lhe_path $_lhe_negative_paths {
  set _lhe_start [get_attribute $_lhe_path startpoint]
  set _lhe_end [get_attribute $_lhe_path endpoint]
  set _lhe_start_name [get_object_name $_lhe_start]
  set _lhe_end_name [get_object_name $_lhe_end]
  set _lhe_slack [get_attribute $_lhe_path slack]
  set _lhe_class OTHER
  if {[string first "PCA4_out_reg" $_lhe_start_name] >= 0 && \
      [string first "PCA4_out_reg" $_lhe_end_name] >= 0 && \
      [string match "*/D" $_lhe_end_name]} {
    set _lhe_class PC4
    incr _lhe_pc4_count
  } elseif {[string first "RFWrite_out_reg" $_lhe_start_name] >= 0 && \
            [string first "RFWrite_out_reg" $_lhe_end_name] >= 0 && \
            [string match "*/D" $_lhe_end_name]} {
    set _lhe_class RFWRITE
    incr _lhe_rfwrite_count
  } elseif {[string first "rst_sr_reg" $_lhe_start_name] >= 0 && \
            [string first "rst_sr_reg" $_lhe_end_name] >= 0 && \
            [string match "*/D" $_lhe_end_name]} {
    set _lhe_class SYNCHRONIZER
    incr _lhe_sync_count
  } else {
    incr _lhe_other_count
  }
  if {$_lhe_class != "OTHER"} {
    lappend _lhe_target_names $_lhe_end_name
    lappend _lhe_target_rows [list $_lhe_class $_lhe_slack $_lhe_start_name $_lhe_end_name]
  }
}
set _lhe_target_names [lsort -unique $_lhe_target_names]
set _lhe_target_count [llength $_lhe_target_names]

set _lhe_candidate [get_lib_cells -quiet "$LIB_NAME/BUFFD0"]
set _lhe_candidate_count [sizeof_collection $_lhe_candidate]
set _lhe_candidate_area NA
set _lhe_candidate_dont_use NA
set _lhe_candidate_sequential NA
set _lhe_input_count 0
set _lhe_output_count 0
set _lhe_input_name ""
set _lhe_output_name ""
set _lhe_output_function NA
set _lhe_output_function_normalized NA
set _lhe_output_three_state NA
set _lhe_candidate_status FAIL_NOT_UNIQUE
if {$_lhe_candidate_count == 1} {
  catch {set _lhe_candidate_area [get_attribute $_lhe_candidate area]}
  catch {set _lhe_candidate_dont_use [get_attribute $_lhe_candidate dont_use]}
  catch {set _lhe_candidate_sequential [get_attribute $_lhe_candidate is_sequential]}
  set _lhe_inputs [get_lib_pins -quiet -of_objects $_lhe_candidate -filter "direction == in"]
  set _lhe_outputs [get_lib_pins -quiet -of_objects $_lhe_candidate -filter "direction == out"]
  set _lhe_input_count [sizeof_collection $_lhe_inputs]
  set _lhe_output_count [sizeof_collection $_lhe_outputs]
  if {$_lhe_input_count == 1} {
    set _lhe_input_name [file tail [get_object_name $_lhe_inputs]]
  }
  if {$_lhe_output_count == 1} {
    set _lhe_output_name [file tail [get_object_name $_lhe_outputs]]
    catch {set _lhe_output_function [get_attribute $_lhe_outputs function]}
    catch {set _lhe_output_three_state [get_attribute $_lhe_outputs three_state]}
    if {$_lhe_output_function != "NA" && $_lhe_output_function != ""} {
      set _lhe_output_function_normalized [string map \
        [list " " "" "\"" "" "(" "" ")" ""] $_lhe_output_function]
    }
  }
  set _lhe_dont_use_true [expr {[string tolower [string trim $_lhe_candidate_dont_use]] in {true 1 yes}}]
  set _lhe_sequential_true [expr {[string tolower [string trim $_lhe_candidate_sequential]] in {true 1 yes}}]
  set _lhe_three_state_true [expr {[string tolower [string trim $_lhe_output_three_state]] in {true 1 yes}}]
  if {$_lhe_input_count == 1 && $_lhe_output_count == 1 && \
      $_lhe_output_function_normalized == $_lhe_input_name && \
      !$_lhe_dont_use_true && !$_lhe_sequential_true && !$_lhe_three_state_true} {
    set _lhe_candidate_status PASS_PROVEN_SINGLE_INPUT_NONINVERTING_COMBINATIONAL_NOT_EXPLICIT_DONT_USE
  } else {
    set _lhe_candidate_status FAIL_FUNCTION_OR_POLICY
  }
}

safe_report "$REPORT_DIR/11c_local_hold_eco_summary.rpt" {
  puts "LOCAL_HOLD_ECO_MODE=proven_w2b_buffd0"
  puts "LOCAL_HOLD_ECO_POLICY=REDISCOVER_EXACT_3_PC4_1_RFWRITE_1_SYNCHRONIZER_THEN_INSERT_ONE_BUFFD0_PER_ENDPOINT"
  puts "BASELINE_NEGATIVE_MIN_PATH_COUNT=$_lhe_negative_count"
  puts "DISCOVERED_PC4_TARGET_COUNT=$_lhe_pc4_count"
  puts "DISCOVERED_RFWRITE_TARGET_COUNT=$_lhe_rfwrite_count"
  puts "DISCOVERED_SYNCHRONIZER_TARGET_COUNT=$_lhe_sync_count"
  puts "UNCLASSIFIED_NEGATIVE_MIN_PATH_COUNT=$_lhe_other_count"
  puts "UNIQUE_TARGET_COUNT=$_lhe_target_count"
  foreach _lhe_row $_lhe_target_rows {
    puts "TARGET_CLASS=[lindex $_lhe_row 0] SLACK_NS=[lindex $_lhe_row 1] STARTPOINT=[lindex $_lhe_row 2] ENDPOINT=[lindex $_lhe_row 3]"
  }
  puts "ECO_LIB_CELL=$LIB_NAME/BUFFD0"
  puts "ECO_LIB_CELL_COUNT=$_lhe_candidate_count"
  puts "ECO_LIB_CELL_AREA=$_lhe_candidate_area"
  puts "ECO_LIB_CELL_DONT_USE=$_lhe_candidate_dont_use"
  puts "ECO_LIB_CELL_IS_SEQUENTIAL=$_lhe_candidate_sequential"
  puts "ECO_LIB_CELL_INPUT_COUNT=$_lhe_input_count"
  puts "ECO_LIB_CELL_INPUT=$_lhe_input_name"
  puts "ECO_LIB_CELL_OUTPUT_COUNT=$_lhe_output_count"
  puts "ECO_LIB_CELL_OUTPUT=$_lhe_output_name"
  puts "ECO_LIB_CELL_FUNCTION=$_lhe_output_function_normalized"
  puts "ECO_LIB_CELL_THREE_STATE=$_lhe_output_three_state"
  puts "ECO_LIB_CELL_PROOF_STATUS=$_lhe_candidate_status"
}
if {$RUN_FAILED} {fatal_now "Local hold ECO evidence report failed"}

if {$_lhe_negative_count != 5 || $_lhe_pc4_count != 3 || \
    $_lhe_rfwrite_count != 1 || $_lhe_sync_count != 1 || \
    $_lhe_other_count != 0 || $_lhe_target_count != 5} {
  fatal_now "Local hold ECO target set drifted; expected exact 3 PC4 + 1 RFWrite + 1 synchronizer"
}
if {[string first "PASS_PROVEN_" $_lhe_candidate_status] != 0} {
  fatal_now "Local hold ECO BUFFD0 proof failed: $_lhe_candidate_status"
}

set _lhe_inserted_count 0
set _lhe_inserted_names [list]
foreach _lhe_target_name $_lhe_target_names {
  set _lhe_target [get_pins -quiet $_lhe_target_name]
  if {[sizeof_collection $_lhe_target] != 1} {
    fatal_now "Local hold ECO endpoint is not unique: $_lhe_target_name"
  }
  if {[catch {set _lhe_result [insert_buffer $_lhe_target $_lhe_candidate]} _lhe_insert_error]} {
    fatal_now "Local hold ECO insert_buffer failed at $_lhe_target_name: $_lhe_insert_error"
  }
  incr _lhe_inserted_count
  if {![catch {set _lhe_result_names [get_object_name $_lhe_result]}]} {
    foreach _lhe_result_name $_lhe_result_names {lappend _lhe_inserted_names $_lhe_result_name}
  }
}
if {$_lhe_inserted_count != 5} {fatal_now "Local hold ECO did not insert exactly five cells"}
if {[catch {update_timing} _lhe_update_error]} {
  fatal_now "Local hold ECO update_timing failed: $_lhe_update_error"
}

# In this DC release an unqualified get_timing_paths can return an empty
# collection after explicit group_path commands, even though each named path
# group has valid paths.  Scan every live path group and take the true worst
# slack instead of treating that empty default-group query as a timing result.
set _lhe_final_hold_slack NA
set _lhe_final_setup_slack NA
set _lhe_final_hold_group ""
set _lhe_final_hold_startpoint ""
set _lhe_final_hold_endpoint ""
set _lhe_final_setup_group ""
set _lhe_final_setup_startpoint ""
set _lhe_final_setup_endpoint ""
set _lhe_final_negative_count 0
set _lhe_final_negative_setup_count 0
set _lhe_group_query_error_count 0
set _lhe_group_timing_rows [list]
set _lhe_path_groups [get_path_groups -quiet *]
foreach_in_collection _lhe_group $_lhe_path_groups {
  set _lhe_group_name [get_object_name $_lhe_group]
  foreach _lhe_delay_type [list min max] {
    set _lhe_group_paths ""
    if {[catch {
      set _lhe_group_paths [get_timing_paths -group $_lhe_group_name \
        -delay_type $_lhe_delay_type -nworst 1 -max_paths 1]
    } _lhe_group_query_error]} {
      incr _lhe_group_query_error_count
      lappend _lhe_group_timing_rows [list $_lhe_group_name $_lhe_delay_type \
        NA "ERROR=$_lhe_group_query_error"]
      continue
    }
    set _lhe_group_slack NA
    if {[sizeof_collection $_lhe_group_paths] > 0} {
      catch {set _lhe_group_slack \
        [get_attribute [index_collection $_lhe_group_paths 0] slack]}
    }
    lappend _lhe_group_timing_rows \
      [list $_lhe_group_name $_lhe_delay_type $_lhe_group_slack OK]
    if {[string is double -strict $_lhe_group_slack]} {
      if {$_lhe_delay_type == "min" && \
          ($_lhe_final_hold_slack == "NA" || $_lhe_group_slack < $_lhe_final_hold_slack)} {
        set _lhe_final_hold_slack $_lhe_group_slack
        set _lhe_final_hold_group $_lhe_group_name
        set _lhe_worst_path [index_collection $_lhe_group_paths 0]
        catch {set _lhe_final_hold_startpoint \
          [get_object_name [get_attribute $_lhe_worst_path startpoint]]}
        catch {set _lhe_final_hold_endpoint \
          [get_object_name [get_attribute $_lhe_worst_path endpoint]]}
      }
      if {$_lhe_delay_type == "max" && \
          ($_lhe_final_setup_slack == "NA" || $_lhe_group_slack < $_lhe_final_setup_slack)} {
        set _lhe_final_setup_slack $_lhe_group_slack
        set _lhe_final_setup_group $_lhe_group_name
        set _lhe_worst_path [index_collection $_lhe_group_paths 0]
        catch {set _lhe_final_setup_startpoint \
          [get_object_name [get_attribute $_lhe_worst_path startpoint]]}
        catch {set _lhe_final_setup_endpoint \
          [get_object_name [get_attribute $_lhe_worst_path endpoint]]}
      }
    }
    set _lhe_group_negative_paths ""
    if {[catch {
      set _lhe_group_negative_paths [get_timing_paths -group $_lhe_group_name \
        -delay_type $_lhe_delay_type -slack_lesser_than 0.0 \
        -nworst 1 -max_paths 200]
    } _lhe_group_negative_error]} {
      incr _lhe_group_query_error_count
      continue
    }
    if {$_lhe_delay_type == "min"} {
      incr _lhe_final_negative_count [sizeof_collection $_lhe_group_negative_paths]
    } else {
      incr _lhe_final_negative_setup_count [sizeof_collection $_lhe_group_negative_paths]
    }
  }
}
set _lhe_target_min_worst NA
set _lhe_target_setup_worst NA
safe_report "$REPORT_DIR/11d_local_hold_eco_target_timing.rpt" {
  foreach _lhe_target_name $_lhe_target_names {
    set _lhe_target [get_pins -quiet $_lhe_target_name]
    foreach _lhe_delay_type [list min max] {
      set _lhe_paths [get_timing_paths -to $_lhe_target -delay_type $_lhe_delay_type \
        -nworst 1 -max_paths 1]
      set _lhe_slack NA
      if {[sizeof_collection $_lhe_paths] == 1} {
        set _lhe_slack [get_attribute [index_collection $_lhe_paths 0] slack]
      }
      puts "TARGET=$_lhe_target_name DELAY_TYPE=$_lhe_delay_type SLACK_NS=$_lhe_slack"
      if {[string is double -strict $_lhe_slack]} {
        if {$_lhe_delay_type == "min" && \
            ($_lhe_target_min_worst == "NA" || $_lhe_slack < $_lhe_target_min_worst)} {
          set _lhe_target_min_worst $_lhe_slack
        }
        if {$_lhe_delay_type == "max" && \
            ($_lhe_target_setup_worst == "NA" || $_lhe_slack < $_lhe_target_setup_worst)} {
          set _lhe_target_setup_worst $_lhe_slack
        }
      }
    }
  }
}
if {$RUN_FAILED} {fatal_now "Local hold ECO target timing report failed"}
set _lhe_close_failures [list]
if {$_lhe_group_query_error_count != 0} {
  lappend _lhe_close_failures "PATH_GROUP_QUERY_ERRORS=$_lhe_group_query_error_count"
}
if {$_lhe_final_negative_count != 0} {
  lappend _lhe_close_failures "NEGATIVE_MIN_PATH_COUNT=$_lhe_final_negative_count"
}
if {$_lhe_final_negative_setup_count != 0} {
  lappend _lhe_close_failures "NEGATIVE_MAX_PATH_COUNT=$_lhe_final_negative_setup_count"
}
if {![string is double -strict $_lhe_final_hold_slack] || $_lhe_final_hold_slack < 0.0} {
  lappend _lhe_close_failures "GLOBAL_HOLD_SLACK=$_lhe_final_hold_slack"
}
if {![string is double -strict $_lhe_final_setup_slack] || $_lhe_final_setup_slack < 0.0} {
  lappend _lhe_close_failures "GLOBAL_SETUP_SLACK=$_lhe_final_setup_slack"
}
if {![string is double -strict $_lhe_target_min_worst] || $_lhe_target_min_worst < 0.0} {
  lappend _lhe_close_failures "TARGET_MIN_SLACK=$_lhe_target_min_worst"
}
if {![string is double -strict $_lhe_target_setup_worst] || $_lhe_target_setup_worst < 0.0} {
  lappend _lhe_close_failures "TARGET_SETUP_SLACK=$_lhe_target_setup_worst"
}
set _lhe_fp [open "$REPORT_DIR/11c_local_hold_eco_summary.rpt" "a"]
puts $_lhe_fp "INSERT_STATUS=PASS"
puts $_lhe_fp "INSERTED_CELL_COUNT=$_lhe_inserted_count"
puts $_lhe_fp "INSERTED_CELLS=[join [lsort -unique $_lhe_inserted_names] ,]"
puts $_lhe_fp "FINAL_NEGATIVE_MIN_PATH_COUNT=$_lhe_final_negative_count"
puts $_lhe_fp "FINAL_NEGATIVE_MAX_PATH_COUNT=$_lhe_final_negative_setup_count"
puts $_lhe_fp "FINAL_HOLD_WORST_SLACK_NS=$_lhe_final_hold_slack"
puts $_lhe_fp "FINAL_SETUP_WORST_SLACK_NS=$_lhe_final_setup_slack"
puts $_lhe_fp "FINAL_HOLD_WORST_GROUP=$_lhe_final_hold_group"
puts $_lhe_fp "FINAL_HOLD_WORST_STARTPOINT=$_lhe_final_hold_startpoint"
puts $_lhe_fp "FINAL_HOLD_WORST_ENDPOINT=$_lhe_final_hold_endpoint"
puts $_lhe_fp "FINAL_SETUP_WORST_GROUP=$_lhe_final_setup_group"
puts $_lhe_fp "FINAL_SETUP_WORST_STARTPOINT=$_lhe_final_setup_startpoint"
puts $_lhe_fp "FINAL_SETUP_WORST_ENDPOINT=$_lhe_final_setup_endpoint"
puts $_lhe_fp "ECO_TARGET_MIN_WORST_SLACK_NS=$_lhe_target_min_worst"
puts $_lhe_fp "ECO_TARGET_SETUP_WORST_SLACK_NS=$_lhe_target_setup_worst"
puts $_lhe_fp "PATH_GROUP_QUERY_ERROR_COUNT=$_lhe_group_query_error_count"
foreach _lhe_group_row $_lhe_group_timing_rows {
  puts $_lhe_fp "PATH_GROUP=[lindex $_lhe_group_row 0] DELAY_TYPE=[lindex $_lhe_group_row 1] SLACK_NS=[lindex $_lhe_group_row 2] STATUS=[lindex $_lhe_group_row 3]"
}
puts $_lhe_fp "CLOSE_GATE_FAILURE_COUNT=[llength $_lhe_close_failures]"
puts $_lhe_fp "CLOSE_GATE_FAILURES=[join $_lhe_close_failures ,]"
puts $_lhe_fp "RESET_EXCEPTION_POLICY=NO_FALSE_PATH_NO_CLOCK_GROUP_RECOVERY_REMOVAL_REPORTED_LATER"
if {[llength $_lhe_close_failures] == 0} {
  puts $_lhe_fp "LOCAL_HOLD_ECO_STATUS=PASS"
} else {
  puts $_lhe_fp "LOCAL_HOLD_ECO_STATUS=FAIL_CLOSE_GATE"
}
close $_lhe_fp
if {[llength $_lhe_close_failures] != 0} {
  fatal_now "Local hold ECO close gate failed: [join $_lhe_close_failures {; }]"
}


safe_report "$REPORT_DIR/12_check_design_after_compile.rpt" {check_design}
safe_report "$REPORT_DIR/13_check_timing_after_compile.rpt" {check_timing}
safe_report "$REPORT_DIR/14_interconnect_after_compile.rpt" {
  if {$FLOW_MODE == "wlm"} {
    report_wire_load
  } else {
    catch {report_physical_constraints}
    catch {report_congestion}
  }
  report_design
}
safe_report "$REPORT_DIR/14a_wire_load_actual_after_compile.rpt" {
  if {$FLOW_MODE == "wlm"} {
    set _wlm_report_saved_design [current_design]
    foreach_in_collection _wlm_report_design [get_designs -quiet "*"] {
      current_design $_wlm_report_design
      puts "BEGIN_ACTUAL_WLM_DESIGN=[get_object_name [current_design]]"
      set _wlm_actual_mode_error ""
      if {[catch {
        set _wlm_actual_mode [get_attribute [current_design] wire_load_mode]
      } _wlm_actual_mode_error] || $_wlm_actual_mode == ""} {
        puts "WIRE_LOAD_MODE_QUERY=UNAVAILABLE"
        puts "WIRE_LOAD_MODE_QUERY_ERROR=$_wlm_actual_mode_error"
      } else {
        puts "WIRE_LOAD_MODE=$_wlm_actual_mode"
      }
      report_wire_load
      puts "END_ACTUAL_WLM_DESIGN"
    }
    current_design $_wlm_report_saved_design
  } else {
    puts "WLM_NOT_APPLICABLE_IN_TOPOGRAPHICAL_MODE"
  }
}
current_design $DESIGN_NAME
safe_report "$REPORT_DIR/15_wlm_diagnostic.rpt" {
  puts "This is a WLM diagnostic, not DC-T.  A real DC-T run has FLOW_MODE=topographical."
  if {$FLOW_MODE == "wlm"} {report_wire_load}
  report_qor
  report_timing -delay_type max -max_paths 20 -path full -nets -transition_time -capacitance -significant_digits 6
}
safe_report "$REPORT_DIR/16_clock_after_compile.rpt" {report_clock}
safe_report "$REPORT_DIR/17_clock_gating_after_compile.rpt" {report_clock_gating -verbose}
safe_report "$REPORT_DIR/17a_clock_gating_machine_check.rpt" {
set _expected_gate_refs [list "CKLNQD1"]
set _mapped_gate_count 0
puts "CLOCK_GATE_CELL_BASIS=Server-verified CKLNQD1 legal integrated clock-gating reference; observed count=41"
foreach _gate_ref $_expected_gate_refs {
  set _gate_cells [get_cells -quiet -hierarchical -filter "ref_name == $_gate_ref"]
  set _gate_count [sizeof_collection $_gate_cells]
  incr _mapped_gate_count $_gate_count
  puts "CLOCK_GATE_REF=$_gate_ref COUNT=$_gate_count"
}
puts "MAPPED_CLOCK_GATE_COUNT=$_mapped_gate_count"
if {$_mapped_gate_count > 0} {
  puts "CLOCK_GATING_VERIFICATION=PASS"
} else {
  puts "CLOCK_GATING_VERIFICATION=FAIL_NO_PROFILED_MAPPED_GATE_CELL"
}
}
safe_report "$REPORT_DIR/18_qor.rpt" {report_qor}
safe_report "$REPORT_DIR/19_area_hier.rpt" {report_area -hierarchy}
safe_report "$REPORT_DIR/19b_wlm_design_area_machine.rpt" {
  puts "WLM_DESIGN_AREA_BEGIN"
  set _wlm_area_saved_design [get_object_name [current_design]]
  foreach_in_collection _wlm_area_design [get_designs -quiet "*"] {
    set _wlm_area_name [get_object_name $_wlm_area_design]
    if {[catch {current_design $_wlm_area_name} _wlm_area_select_error]} {
      puts "WLM_DESIGN_AREA_ERROR\t$_wlm_area_name\tCURRENT_DESIGN\t$_wlm_area_select_error"
      continue
    }
    set _wlm_area_local_cells 0
    catch {set _wlm_area_local_cells [sizeof_collection [get_cells -quiet "*"]]}
    set _wlm_area_value 0.0
    set _wlm_area_leaf_count 0
    set _wlm_area_missing_count 0
    set _wlm_area_all_cells [get_cells -quiet -hierarchical "*"]
    if {[catch {
      set _wlm_area_leaf_cells [filter_collection $_wlm_area_all_cells "is_hierarchical == false"]
    } _wlm_area_filter_error]} {
      puts "WLM_DESIGN_AREA_ERROR\t$_wlm_area_name\tLEAF_FILTER\t$_wlm_area_filter_error"
      puts "WLM_DESIGN_AREA\t$_wlm_area_name\tNA\t$_wlm_area_local_cells\t0\tLEAF_CELL_SUM"
      continue
    }
    set _wlm_area_leaf_count [sizeof_collection $_wlm_area_leaf_cells]
    foreach_in_collection _wlm_area_leaf_cell $_wlm_area_leaf_cells {
      set _wlm_area_cell_value ""
      if {[catch {
        set _wlm_area_cell_value [get_attribute $_wlm_area_leaf_cell area]
      } _wlm_area_cell_error] || ![string is double -strict $_wlm_area_cell_value]} {
        incr _wlm_area_missing_count
      } else {
        set _wlm_area_value [expr {$_wlm_area_value + double($_wlm_area_cell_value)}]
      }
    }
    if {$_wlm_area_missing_count > 0} {
      puts "WLM_DESIGN_AREA_ERROR\t$_wlm_area_name\tLEAF_AREA_MISSING\t$_wlm_area_missing_count"
      puts "WLM_DESIGN_AREA\t$_wlm_area_name\tNA\t$_wlm_area_local_cells\t$_wlm_area_leaf_count\tLEAF_CELL_SUM"
    } else {
      puts [format "WLM_DESIGN_AREA\t%s\t%.9f\t%d\t%d\tLEAF_CELL_SUM" \
        $_wlm_area_name $_wlm_area_value $_wlm_area_local_cells $_wlm_area_leaf_count]
    }
  }
  catch {current_design $_wlm_area_saved_design}
  puts "WLM_DESIGN_AREA_END"
}

safe_report "$REPORT_DIR/20_power_activity.rpt" {
puts "POWER_ACTIVITY_MODE=vectorless"
puts "Power is comparison-only unless identical activity assumptions are verified."
}
safe_report "$REPORT_DIR/20_power.rpt" {report_power}
safe_report "$REPORT_DIR/21_constraint_all_violators.rpt" {
  if {[catch {report_constraint -all_violators -significant_digits 9} _constraint_error]} {
    report_constraint -all_violators
  }
}
safe_report "$REPORT_DIR/22_constraint_all.rpt" {report_constraint -all}

# Run the three DC-version-sensitive reset diagnostics independently.  A single
# unsupported report command must not hide which command failed.  Exploratory
# report_only runs preserve the evidence and continue; constrained runs remain
# strict because they are candidates for reset sign-off.
set _reset_exception_audit_strict 0
set _reset_exception_audit_failed 0
set _reset_disable_timing_status "CAPTURED"
set _reset_input_delay_status "CAPTURED"
set _reset_drive_status "CAPTURED"
set _reset_disable_timing_error ""
set _reset_input_delay_error ""
set _reset_drive_error ""

if {[catch {
  redirect "$REPORT_DIR/22a_reset_disable_timing_detail.rpt" {report_disable_timing}
} _reset_disable_timing_error]} {
  set _reset_disable_timing_status "UNSUPPORTED_OR_FAILED"
  set _reset_exception_audit_failed 1
  set _fp [open "$REPORT_DIR/22a_reset_disable_timing_detail.rpt" "a"]
  puts $_fp "REPORT_COMMAND_FAILED"
  puts $_fp $_reset_disable_timing_error
  close $_fp
}

if {[catch {
  redirect "$REPORT_DIR/22a_reset_input_delay_detail.rpt" {
    report_port -input_delay [get_ports $RESET_PORT]
  }
} _reset_input_delay_error]} {
  set _reset_input_delay_status "UNSUPPORTED_OR_FAILED"
  set _reset_exception_audit_failed 1
  set _fp [open "$REPORT_DIR/22a_reset_input_delay_detail.rpt" "a"]
  puts $_fp "REPORT_COMMAND_FAILED"
  puts $_fp $_reset_input_delay_error
  close $_fp
}

if {[catch {
  redirect "$REPORT_DIR/22a_reset_drive_detail.rpt" {
    report_port -drive [get_ports $RESET_PORT]
  }
} _reset_drive_error]} {
  set _reset_drive_status "UNSUPPORTED_OR_FAILED"
  set _reset_exception_audit_failed 1
  set _fp [open "$REPORT_DIR/22a_reset_drive_detail.rpt" "a"]
  puts $_fp "REPORT_COMMAND_FAILED"
  puts $_fp $_reset_drive_error
  close $_fp
}

set _reset_exception_audit_status "CAPTURED_ALL_COMMANDS"
if {$_reset_exception_audit_failed} {
  if {$_reset_exception_audit_strict} {
    set _reset_exception_audit_status "FAIL_STRICT_DIAGNOSTIC_COMMAND"
  } else {
    set _reset_exception_audit_status "INCOMPLETE_REPORT_ONLY"
  }
}
set _fp [open "$REPORT_DIR/22a_reset_exception_audit.rpt" "w"]
puts $_fp "RESET_EXCEPTION_AUDIT_STATUS=$_reset_exception_audit_status"
puts $_fp "RESET_EXCEPTION_AUDIT_STRICT=$_reset_exception_audit_strict"
puts $_fp "RESET_CHECK_MODE=$RESET_CHECK_MODE"
puts $_fp "RESET_PORT=$RESET_PORT"
puts $_fp "POLICY=Reset must not be hidden by false paths, case analysis, or disabled timing."
puts $_fp "RESET_FALSE_PATH_POLICY=NONE; external async reset remains diagnostic and internal recovery/removal remains timed."
puts $_fp "CLOCK_GROUP_POLICY=SINGLE_PRIMARY_CLOCK; reset is an asynchronous control, not a clock group."
puts $_fp "DISABLE_TIMING_REPORT_STATUS=$_reset_disable_timing_status"
puts $_fp "DISABLE_TIMING_REPORT_FILE=22a_reset_disable_timing_detail.rpt"
puts $_fp "INPUT_DELAY_REPORT_STATUS=$_reset_input_delay_status"
puts $_fp "INPUT_DELAY_REPORT_FILE=22a_reset_input_delay_detail.rpt"
puts $_fp "DRIVE_REPORT_STATUS=$_reset_drive_status"
puts $_fp "DRIVE_REPORT_FILE=22a_reset_drive_detail.rpt"
if {$_reset_disable_timing_status != "CAPTURED"} {
  puts $_fp "DISABLE_TIMING_REPORT_ERROR=$_reset_disable_timing_error"
}
if {$_reset_input_delay_status != "CAPTURED"} {
  puts $_fp "INPUT_DELAY_REPORT_ERROR=$_reset_input_delay_error"
}
if {$_reset_drive_status != "CAPTURED"} {
  puts $_fp "DRIVE_REPORT_ERROR=$_reset_drive_error"
}
close $_fp

if {$_reset_exception_audit_failed && $_reset_exception_audit_strict} {
  mark_failure "Reset exception audit command unavailable in constrained mode; see 22a_reset_exception_audit.rpt"
}

safe_report "$REPORT_DIR/23_design.rpt" {report_design}
safe_report "$REPORT_DIR/24_reference.rpt" {report_reference}
safe_report "$REPORT_DIR/24a_mapped_reference_counts.rpt" {
  array unset _mapped_reference_count
  foreach_in_collection _mapped_cell [get_cells -quiet -hierarchical *] {
    set _mapped_reference_name ""
    catch {set _mapped_reference_name [get_attribute $_mapped_cell ref_name]}
    if {[string length $_mapped_reference_name] > 0} {
      if {![info exists _mapped_reference_count($_mapped_reference_name)]} {
        set _mapped_reference_count($_mapped_reference_name) 0
      }
      incr _mapped_reference_count($_mapped_reference_name)
    }
  }
  foreach _mapped_reference_name [lsort [array names _mapped_reference_count]] {
    puts "MAPPED_REF=$_mapped_reference_name COUNT=$_mapped_reference_count($_mapped_reference_name)"
  }
}
safe_report "$REPORT_DIR/24b_path_groups.rpt" {
  if {[info exists _critical_actual_count] && $_critical_actual_count > 0} {
    if {[catch {report_path_group} _path_group_report_error]} {
      puts "REPORT_PATH_GROUP_STATUS=UNSUPPORTED_OR_FAILED"
      puts "REPORT_PATH_GROUP_ERROR=$_path_group_report_error"
    } else {
      puts "REPORT_PATH_GROUP_STATUS=CAPTURED"
    }
  } else {
    puts "REPORT_PATH_GROUP_STATUS=NOT_REQUESTED"
  }
}
safe_report "$REPORT_DIR/25_timing_setup_top100.rpt" {
  report_timing -delay_type max -max_paths 100 -path full -nets -transition_time -capacitance -significant_digits 6
}
safe_report "$REPORT_DIR/26_timing_hold_top100.rpt" {
  report_timing -delay_type min -max_paths 100 -path full -nets -transition_time -capacitance -significant_digits 6
}


proc is_finite_dc_number {value} {
  set _normalized [string tolower [string trim $value]]
  if {[string first "nan" $_normalized] >= 0 || [string first "inf" $_normalized] >= 0} {
    return 0
  }
  return [string is double -strict $value]
}

set RESET_FANOUT_ENDPOINTS ""
set RESET_ENDPOINT_DISCOVERY_OK 1
if {[catch {
  set RESET_FANOUT_ENDPOINTS [all_fanout -from [get_ports $RESET_PORT] -flat -endpoints_only -trace_arcs all]
} _reset_endpoint_error]} {
  set RESET_ENDPOINT_DISCOVERY_OK 0
}
set RESET_RECOVERY_PATHS ""
set RESET_REMOVAL_PATHS ""
set RESET_PATH_QUERY_OK 1
set _structural_count [sizeof_collection $RESET_FANOUT_ENDPOINTS]
set _structural_names [lsort -unique [get_object_name $RESET_FANOUT_ENDPOINTS]]
set _expected_async_names $_structural_names
set _expected_async_count [llength $_expected_async_names]
set _rr_path_cap [expr {2 * $_structural_count + 10}]
if {$_structural_count > 0} {
  if {[catch {
    set RESET_RECOVERY_PATHS [get_timing_paths -fall_from [get_ports $RESET_PORT] -to $RESET_FANOUT_ENDPOINTS -delay_type max -nworst 1 -max_paths $_rr_path_cap]
    set RESET_REMOVAL_PATHS [get_timing_paths -fall_from [get_ports $RESET_PORT] -to $RESET_FANOUT_ENDPOINTS -delay_type min -nworst 1 -max_paths $_rr_path_cap]
  } _reset_path_error]} {
    set RESET_PATH_QUERY_OK 0
  }
}

safe_report "$REPORT_DIR/27_timing_reset_recovery.rpt" {
  puts "Active-$RESET_ACTIVE_LEVEL reset deassert edge; recovery uses max analysis."
  puts "Structural reset fanout endpoints: $_structural_count; ordinary data/control endpoints may be present."
  if {$_structural_count > 0} {
    report_timing -fall_from [get_ports $RESET_PORT] -to $RESET_FANOUT_ENDPOINTS       -delay_type max -nworst 1 -max_paths $_rr_path_cap -path full -nets -transition_time -capacitance -significant_digits 6
  } else {
    puts "NO_STRUCTURAL_RESET_FANOUT_ENDPOINTS"
  }
}

safe_report "$REPORT_DIR/28_timing_reset_removal.rpt" {
  puts "Active-$RESET_ACTIVE_LEVEL reset deassert edge; removal uses min analysis."
  puts "Structural reset fanout endpoints: $_structural_count; ordinary data/control endpoints may be present."
  if {$_structural_count > 0} {
    report_timing -fall_from [get_ports $RESET_PORT] -to $RESET_FANOUT_ENDPOINTS       -delay_type min -nworst 1 -max_paths $_rr_path_cap -path full -nets -transition_time -capacitance -significant_digits 6
  } else {
    puts "NO_STRUCTURAL_RESET_FANOUT_ENDPOINTS"
  }
}

set _rec_raw_count [sizeof_collection $RESET_RECOVERY_PATHS]
set _rem_raw_count [sizeof_collection $RESET_REMOVAL_PATHS]
set _rec_audited_count 0
set _rem_audited_count 0
set _rec_slack "NA"
set _rem_slack "NA"
set _rec_arc_value "NA"
set _rem_arc_value "NA"
set _rec_unclassified_count 0
set _rem_unclassified_count 0
set _rec_nonnumeric_arc 0
set _rem_nonnumeric_arc 0
set _rec_nonnumeric_slack 0
set _rem_nonnumeric_slack 0
set _rec_seen [list]
set _rem_seen [list]
foreach_in_collection _path $RESET_RECOVERY_PATHS {
  set _endpoint [get_attribute $_path endpoint]
  if {[catch {set _arc [get_attribute $_path endpoint_recovery_time_value]}] || $_arc == ""} {
    incr _rec_unclassified_count
    continue
  }
  incr _rec_audited_count
  if {![is_finite_dc_number $_arc]} {incr _rec_nonnumeric_arc}
  lappend _rec_seen [get_object_name $_endpoint]
  set _slack [get_attribute $_path slack]
  if {![is_finite_dc_number $_slack]} {
    incr _rec_nonnumeric_slack
  } elseif {$_rec_slack == "NA" || $_slack < $_rec_slack} {
    set _rec_slack $_slack
  }
  if {$_rec_arc_value == "NA"} {set _rec_arc_value $_arc}
}
foreach_in_collection _path $RESET_REMOVAL_PATHS {
  set _endpoint [get_attribute $_path endpoint]
  if {[catch {set _arc [get_attribute $_path endpoint_removal_time_value]}] || $_arc == ""} {
    incr _rem_unclassified_count
    continue
  }
  incr _rem_audited_count
  if {![is_finite_dc_number $_arc]} {incr _rem_nonnumeric_arc}
  lappend _rem_seen [get_object_name $_endpoint]
  set _slack [get_attribute $_path slack]
  if {![is_finite_dc_number $_slack]} {
    incr _rem_nonnumeric_slack
  } elseif {$_rem_slack == "NA" || $_slack < $_rem_slack} {
    set _rem_slack $_slack
  }
  if {$_rem_arc_value == "NA"} {set _rem_arc_value $_arc}
}
set _rec_seen [lsort -unique $_rec_seen]
set _rem_seen [lsort -unique $_rem_seen]
set _rec_unique_count [llength $_rec_seen]
set _rem_unique_count [llength $_rem_seen]
set _audited_union [lsort -unique [concat $_rec_seen $_rem_seen]]
set _audited_unique_count [llength $_audited_union]
set _audited_endpoint_sets_match [string equal $_rec_seen $_rem_seen]
set _recovery_expected_coverage [string equal $_rec_seen $_expected_async_names]
set _removal_expected_coverage [string equal $_rem_seen $_expected_async_names]
set RESET_ASYNC_DISCOVERY_OK [expr {
  $RESET_ENDPOINT_DISCOVERY_OK && $RESET_PATH_QUERY_OK &&
  $_structural_count > 0 && $_rec_raw_count > 0 && $_rem_raw_count > 0
}]

safe_report "$REPORT_DIR/27b_reset_async_discovery_raw.rpt" {
  puts "RESET_ASYNC_DISCOVERY_METHOD=structural_rst_fanout_equals_recovery_and_removal_endpoint_sets"
  puts "SERVER_EVIDENCE=DC_2018_06_SP5_all_registers_has_no_async_pins_option"
  puts "STRUCTURAL_ENDPOINT_COUNT=$_structural_count"
  foreach _name $_structural_names {puts "STRUCTURAL_ENDPOINT=$_name"}
  puts "RECOVERY_ENDPOINT_COUNT=$_rec_unique_count"
  foreach _name $_rec_seen {puts "RECOVERY_ENDPOINT=$_name"}
  puts "REMOVAL_ENDPOINT_COUNT=$_rem_unique_count"
  foreach _name $_rem_seen {puts "REMOVAL_ENDPOINT=$_name"}
  puts "RECOVERY_REMOVAL_ENDPOINT_SETS_MATCH=$_audited_endpoint_sets_match"
  puts "RECOVERY_COVERS_ALL_STRUCTURAL_ENDPOINTS=$_recovery_expected_coverage"
  puts "REMOVAL_COVERS_ALL_STRUCTURAL_ENDPOINTS=$_removal_expected_coverage"
}

set RESET_SIGNOFF_STATUS "INCOMPLETE"
set _reset_strict 0
if {!$RESET_ENDPOINT_DISCOVERY_OK || !$RESET_PATH_QUERY_OK} {
  set RESET_SIGNOFF_STATUS "FAIL_QUERY"
} elseif {$_expected_async_count == 0} {
  set RESET_SIGNOFF_STATUS "FAIL_NO_EXPECTED_ASYNC_ENDPOINT"
} elseif {$_structural_count == 0 || $_rec_raw_count == 0 || $_rem_raw_count == 0} {
  set RESET_SIGNOFF_STATUS "FAIL_NO_PATH"
} elseif {$_rec_audited_count == 0 || $_rem_audited_count == 0 || $_rec_arc_value == "NA" || $_rem_arc_value == "NA"} {
  set RESET_SIGNOFF_STATUS "FAIL_NO_LIBRARY_CHECK_VALUE"
} elseif {!$_audited_endpoint_sets_match} {
  set RESET_SIGNOFF_STATUS "FAIL_RECOVERY_REMOVAL_ENDPOINT_SET_MISMATCH"
} elseif {!$_recovery_expected_coverage || !$_removal_expected_coverage} {
  set RESET_SIGNOFF_STATUS "FAIL_EXPECTED_ASYNC_ENDPOINT_COVERAGE"
} elseif {$_rec_nonnumeric_arc > 0 || $_rem_nonnumeric_arc > 0} {
  set RESET_SIGNOFF_STATUS "FAIL_NONNUMERIC_LIBRARY_CHECK_VALUE"
} elseif {!$_reset_strict} {
  set RESET_SIGNOFF_STATUS "INCOMPLETE_NO_EXTERNAL_RESET_TIMING"
} elseif {$_rec_nonnumeric_slack > 0 || $_rem_nonnumeric_slack > 0 || $_rec_slack == "NA" || $_rem_slack == "NA"} {
  set RESET_SIGNOFF_STATUS "FAIL_NONNUMERIC_SLACK"
} elseif {$_rec_slack < 0.0 || $_rem_slack < 0.0} {
  set RESET_SIGNOFF_STATUS "FAIL_NEGATIVE_SLACK"
} else {
  set RESET_SIGNOFF_STATUS "PASS"
}

safe_report "$REPORT_DIR/27a_reset_summary.rpt" {
  puts "RESET_CHECK_MODE=$RESET_CHECK_MODE"
  puts "RESET_ACTIVE_LEVEL=$RESET_ACTIVE_LEVEL"
  puts "RESET_DEASSERT_EDGE=$RESET_DEASSERT_EDGE"
  puts "RESET_ASYNC_DISCOVERY_METHOD=structural_rst_fanout_equals_recovery_and_removal_endpoint_sets"
  puts "RESET_ASYNC_DISCOVERY_BASIS="
  puts "RESET_ENDPOINT_DISCOVERY_OK=$RESET_ENDPOINT_DISCOVERY_OK"
  puts "RESET_ASYNC_DISCOVERY_OK=$RESET_ASYNC_DISCOVERY_OK"
  puts "RESET_STRUCTURAL_ENDPOINT_COUNT=$_structural_count"
  puts "RESET_EXPECTED_ASYNC_ENDPOINT_COUNT=$_expected_async_count"
  foreach _expected_async $_expected_async_names {puts "RESET_EXPECTED_ASYNC_ENDPOINT=$_expected_async"}
  puts "RESET_AUDITED_ASYNC_ENDPOINT_COUNT=$_audited_unique_count"
  puts "RESET_AUDITED_ENDPOINT_SETS_MATCH=$_audited_endpoint_sets_match"
  puts "RECOVERY_EXPECTED_COVERAGE=$_recovery_expected_coverage"
  puts "REMOVAL_EXPECTED_COVERAGE=$_removal_expected_coverage"
  puts "RECOVERY_PATH_COUNT=$_rec_raw_count"
  puts "RECOVERY_AUDITED_PATH_COUNT=$_rec_audited_count"
  puts "RECOVERY_UNIQUE_ENDPOINT_COUNT=$_rec_unique_count"
  puts "RECOVERY_WORST_SLACK=$_rec_slack"
  puts "RECOVERY_LIBRARY_VALUE=$_rec_arc_value"
  puts "RECOVERY_UNCLASSIFIED_PATH_COUNT=$_rec_unclassified_count"
  puts "RECOVERY_NONNUMERIC_LIBRARY_VALUE_COUNT=$_rec_nonnumeric_arc"
  puts "RECOVERY_NONNUMERIC_SLACK_COUNT=$_rec_nonnumeric_slack"
  puts "REMOVAL_PATH_COUNT=$_rem_raw_count"
  puts "REMOVAL_AUDITED_PATH_COUNT=$_rem_audited_count"
  puts "REMOVAL_UNIQUE_ENDPOINT_COUNT=$_rem_unique_count"
  puts "REMOVAL_WORST_SLACK=$_rem_slack"
  puts "REMOVAL_LIBRARY_VALUE=$_rem_arc_value"
  puts "REMOVAL_UNCLASSIFIED_PATH_COUNT=$_rem_unclassified_count"
  puts "REMOVAL_NONNUMERIC_LIBRARY_VALUE_COUNT=$_rem_nonnumeric_arc"
  puts "REMOVAL_NONNUMERIC_SLACK_COUNT=$_rem_nonnumeric_slack"
  puts "LIBRARY_ANALYSIS_POLICY=single_logical_corner_competition"
  puts "HOLD_REMOVAL_SCOPE=specified_single_library_condition"
  puts "RESET_SIGNOFF_STATUS=$RESET_SIGNOFF_STATUS"
  if {!$RESET_ENDPOINT_DISCOVERY_OK} {puts "ENDPOINT_ERROR=$_reset_endpoint_error"}
  if {!$RESET_PATH_QUERY_OK} {puts "PATH_ERROR=$_reset_path_error"}
}

if {$RESET_SIGNOFF_STATUS != "PASS" && $_reset_strict} {
  mark_failure "Reset recovery/removal strict check: $RESET_SIGNOFF_STATUS"
}


safe_report "$REPORT_DIR/29_transition_capacitance_paths.rpt" {
  report_timing -delay_type max -max_paths 100 -path full -nets -transition_time -capacitance -significant_digits 6
}
safe_report "$REPORT_DIR/30_high_fanout.rpt" {
  puts "Inspection threshold 16 is a report filter only, not a design constraint."
  if {[catch {report_net_fanout -threshold 16} _fanout_error]} {
    puts "report_net_fanout unsupported: $_fanout_error"
  }
}

change_names -rule verilog -hierarchy
if {[catch {
  write -format verilog -hierarchy -output "$NETLIST_DIR/riscv_current.v"
  write -format ddc -hierarchy -output "$DB_DIR/riscv_current.ddc"
  write_sdc "$CONSTRAINT_DIR/riscv_current.sdc"
  write_sdf "$SDF_DIR/riscv_current.sdf"
} _write_error]} {
  fatal_now "Writing deliverables failed: $_write_error"
}
set_svf -off

if {[catch {
  redirect "$REPORT_DIR/32_readback_ddc_check.rpt" {
    remove_design -all
    read_ddc "$DB_DIR/riscv_current.ddc"
    current_design $DESIGN_NAME
    set _readback_link [link]
    if {!$_readback_link} {error "DDC readback link failed"}
    check_design
    check_timing
    report_qor
  }
} _readback_error]} {
  mark_failure "DDC readback failed: $_readback_error"
}

set RUN_EXIT_CODE 0
if {$RUN_FAILED} {
  write_status "FAIL"
  set RUN_EXIT_CODE 2
} else {
  write_status "PASS"
}
exit $RUN_EXIT_CODE
