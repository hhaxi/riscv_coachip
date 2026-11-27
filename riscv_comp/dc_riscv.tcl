#------------------------------------------------------------------------------
# dc_riscv.tcl
#
# Usage:
#   1. Optional design root override:
#        DC_DESIGN_ROOT
#      If not set, the script first tries the current working directory when
#      it contains rtl/, otherwise it falls back to the script directory.
#
#   2. Default standard-cell library directory is set in this script:
#        /home/library/tsmc65lp/std/TSMCHOME/digital/Front_End/timing_power_noise/NLDM/tcbn65lp_220a
#
#      You can still override it by setting either:
#        DC_STD_LIB_DIR
#      or all three files explicitly:
#        DC_LIB_WC
#        DC_LIB_TC
#        DC_LIB_BC
#
#      Default filenames expected under DC_STD_LIB_DIR:
#        tcbn65lpwc.db
#        tcbn65lptc.db
#        tcbn65lpbc.db
#
#   3. Optional contest SRAM integration:
#        DC_USE_CONTEST_SRAM=1
#        DC_SRAM_LIB_DIR
#        DC_SRAM_LIB
#
#      If formal rtl/IM.v or rtl/DM.v already instantiate
#      TS1N65LPLL2048X64M8, this script also enables contest SRAM libraries
#      automatically. Backup files such as IM_new.v/DM_new.v are not analyzed
#      until you rename them to IM.v/DM.v or change the rtl_files list below.
#
#      Default SRAM .db preference under DC_SRAM_LIB_DIR:
#        max: ts1n65lpll2048x64m8_220a_ss1p08v125c.db
#        min: ts1n65lpll2048x64m8_220a_ff1p32vm40c.db
#
#   4. Run:
#        dc_shell -f dc_riscv.tcl
#
#   5. Optional clock-gating inference:
#        DC_ENABLE_CLOCK_GATING=1
#        DC_CLOCK_GATE_MIN_BITWIDTH=2
#
#      Set DC_ENABLE_CLOCK_GATING=0 to fall back to normal compile.
#
# Notes:
#   - This script synthesizes the root rtl/ design with top module riscv.
#   - Behavioral IM/DM may be mapped to registers/logic unless later replaced
#     with memory macros.
#------------------------------------------------------------------------------

set SCRIPT_DIR [file dirname [file normalize [info script]]]

proc resolve_design_root {} {
    if {[info exists ::env(DC_DESIGN_ROOT)] && $::env(DC_DESIGN_ROOT) ne ""} {
        return [file normalize $::env(DC_DESIGN_ROOT)]
    }

    set cwd_root [file normalize [pwd]]
    if {[file isdirectory [file join $cwd_root rtl]]} {
        return $cwd_root
    }

    return $::SCRIPT_DIR
}

set TOP        riscv
set CLK_PORT   clk
set RST_PORT   rst
set CLK_PERIOD 5.0
if {[info exists ::env(DC_CLK_PERIOD)] && $::env(DC_CLK_PERIOD) ne ""} {
    set CLK_PERIOD $::env(DC_CLK_PERIOD)
}
set ENABLE_CLOCK_GATING 1
if {[info exists ::env(DC_ENABLE_CLOCK_GATING)] && $::env(DC_ENABLE_CLOCK_GATING) ne ""} {
    set ENABLE_CLOCK_GATING $::env(DC_ENABLE_CLOCK_GATING)
}
set CLOCK_GATE_MIN_BITWIDTH 2
if {[info exists ::env(DC_CLOCK_GATE_MIN_BITWIDTH)] && $::env(DC_CLOCK_GATE_MIN_BITWIDTH) ne ""} {
    set CLOCK_GATE_MIN_BITWIDTH $::env(DC_CLOCK_GATE_MIN_BITWIDTH)
}

set DESIGN_ROOT  [resolve_design_root]
set RTL_DIR      [file join $DESIGN_ROOT rtl]
set INCLUDE_DIR  [file join $RTL_DIR includes]

set DEFAULT_STD_LIB_DIR "/home/library/tsmc65lp/std/TSMCHOME/digital/Front_End/timing_power_noise/NLDM/tcbn65lp_220a"
set DEFAULT_SRAM_LIB_DIR "/home/library/tsmc65lp/sram/ts1n65lpll2048x64m8_220a/SYNOPSYS"

set DC_DIR       [file join $DESIGN_ROOT dc]
set WORK_DIR     [file join $DC_DIR work]
set REPORT_DIR   [file join $DC_DIR reports]
set OUTPUT_DIR   [file join $DC_DIR outputs]

file mkdir $DC_DIR
file mkdir $WORK_DIR
file mkdir $REPORT_DIR
file mkdir $OUTPUT_DIR

define_design_lib WORK -path $WORK_DIR

proc resolve_std_lib {env_name dir_env fallback_name} {
    if {[info exists ::env($env_name)] && $::env($env_name) ne ""} {
        return $::env($env_name)
    }
    if {[info exists ::env($dir_env)] && $::env($dir_env) ne ""} {
        return [file join $::env($dir_env) $fallback_name]
    }
    if {$::DEFAULT_STD_LIB_DIR ne ""} {
        return [file join $::DEFAULT_STD_LIB_DIR $fallback_name]
    }
    return ""
}

proc resolve_existing_libs {dir candidates} {
    set libs {}
    foreach candidate $candidates {
        set lib_path [file join $dir $candidate]
        if {[file exists $lib_path] && [string equal -nocase [file extension $lib_path] ".db"]} {
            lappend libs $lib_path
        }
    }
    return $libs
}

proc resolve_rtl_file {dir expected_name} {
    set exact_path [file join $dir $expected_name]
    if {[file exists $exact_path]} {
        return $exact_path
    }

    foreach found_path [glob -nocomplain -directory $dir *] {
        if {[string equal -nocase [file tail $found_path] $expected_name]} {
            return $found_path
        }
    }

    puts stderr "ERROR: RTL file not found under $dir : $expected_name"
    exit 1
}

proc rtl_files_contain {files pattern} {
    foreach rtl_file $files {
        set fp [open $rtl_file r]
        set contents [read $fp]
        close $fp
        if {[string first $pattern $contents] >= 0} {
            return 1
        }
    }
    return 0
}

proc rtl_file_declares_module {rtl_file module_name} {
    set fp [open $rtl_file r]
    set contents [read $fp]
    close $fp
    return [regexp -line -- "^[ \t]*module[ \t]+$module_name\\M" $contents]
}

proc rtl_file_mentions_identifier {rtl_file identifier} {
    set fp [open $rtl_file r]
    set contents [read $fp]
    close $fp
    return [regexp -- "\\m$identifier\\M" $contents]
}

set rtl_files [list \
    [resolve_rtl_file $RTL_DIR alu.v] \
    [resolve_rtl_file $RTL_DIR ControlUnit.v] \
    [resolve_rtl_file $RTL_DIR DM.v] \
    [resolve_rtl_file $RTL_DIR EXT.v] \
    [resolve_rtl_file $RTL_DIR Flopr.v] \
    [resolve_rtl_file $RTL_DIR IM.v] \
    [resolve_rtl_file $RTL_DIR IR.v] \
    [resolve_rtl_file $RTL_DIR MUX_2to1_A.v] \
    [resolve_rtl_file $RTL_DIR MUX_3to1_B.v] \
    [resolve_rtl_file $RTL_DIR MUX_3to1.v] \
    [resolve_rtl_file $RTL_DIR MUX_3to1_LMD.v] \
    [resolve_rtl_file $RTL_DIR NPC.v] \
    [resolve_rtl_file $RTL_DIR PC.v] \
    [resolve_rtl_file $RTL_DIR RF.v] \
    [resolve_rtl_file $RTL_DIR riscv.v] \
]

foreach required_module [list IM DM riscv] {
    set required_file [resolve_rtl_file $RTL_DIR ${required_module}.v]
    if {![rtl_file_declares_module $required_file $required_module]} {
        puts stderr "ERROR: $required_file must declare module $required_module."
        puts stderr "If you copied IM_new.v/DM_new.v over IM.v/DM.v, also rename the module header."
        exit 1
    }
}

foreach required_port {
    {IM clk}
    {IM rst}
    {IM InsMemRW}
    {IM PCWrite}
    {IM addr}
    {IM Ins}
    {DM Addr}
    {DM WD}
    {DM clk}
    {DM DMCtrl}
    {DM RD}
    {DM rst}
    {DM PipeWD}
    {DM PipeValid}
    {DM PipeRFWrite}
    {DM PipeWR}
    {DM PipeWDSel}
    {DM PipePCA4}
    {DM PipeALUResult}
    {DM memwb_valid}
    {DM memwb_RFWrite}
    {DM memwb_WR}
    {DM memwb_WDSel}
    {DM memwb_PCA4}
    {DM memwb_ALU_result}
} {
    set required_module [lindex $required_port 0]
    set required_name [lindex $required_port 1]
    set required_file [resolve_rtl_file $RTL_DIR ${required_module}.v]
    if {![rtl_file_mentions_identifier $required_file $required_name]} {
        puts stderr "ERROR: $required_file must expose port/identifier '$required_name' for top-level riscv.v."
        puts stderr "Check that IM_new.v/DM_new.v were copied over with the current pipeline interface, not the older backup interface."
        exit 1
    }
}

set lib_wc [resolve_std_lib DC_LIB_WC DC_STD_LIB_DIR tcbn65lpwc.db]
set lib_tc [resolve_std_lib DC_LIB_TC DC_STD_LIB_DIR tcbn65lptc.db]
set lib_bc [resolve_std_lib DC_LIB_BC DC_STD_LIB_DIR tcbn65lpbc.db]

if {$lib_wc eq "" || $lib_tc eq "" || $lib_bc eq ""} {
    puts stderr "ERROR: missing standard-cell libraries."
    puts stderr "Set DC_STD_LIB_DIR, or set DC_LIB_WC/DC_LIB_TC/DC_LIB_BC explicitly."
    exit 1
}

foreach lib_file [list $lib_wc $lib_tc $lib_bc] {
    if {![file exists $lib_file]} {
        puts stderr "ERROR: library file not found: $lib_file"
        exit 1
    }
}

set extra_link_libs {}
if {[info exists ::env(DC_LINK_LIB)] && $::env(DC_LINK_LIB) ne ""} {
    set extra_link_libs $::env(DC_LINK_LIB)
}

set use_contest_sram 0
if {[info exists ::env(DC_USE_CONTEST_SRAM)] && $::env(DC_USE_CONTEST_SRAM) ne "" && $::env(DC_USE_CONTEST_SRAM) ne "0"} {
    set use_contest_sram 1
}

set rtl_uses_contest_sram [rtl_files_contain $rtl_files "TS1N65LPLL2048X64M8"]
if {$rtl_uses_contest_sram} {
    set use_contest_sram 1
}

set sram_link_libs {}
set sram_max_lib ""
set sram_min_lib ""
if {$use_contest_sram} {
    if {[info exists ::env(DC_SRAM_LIB)] && $::env(DC_SRAM_LIB) ne ""} {
        set sram_link_libs [list $::env(DC_SRAM_LIB)]
    } else {
        if {[info exists ::env(DC_SRAM_LIB_DIR)] && $::env(DC_SRAM_LIB_DIR) ne ""} {
            set sram_lib_dir $::env(DC_SRAM_LIB_DIR)
        } else {
            set sram_lib_dir $::DEFAULT_SRAM_LIB_DIR
        }

        set sram_max_lib [file join $sram_lib_dir ts1n65lpll2048x64m8_220a_ss1p08v125c.db]
        set sram_min_lib [file join $sram_lib_dir ts1n65lpll2048x64m8_220a_ff1p32vm40c.db]
        set sram_link_libs [resolve_existing_libs $sram_lib_dir [list \
            ts1n65lpll2048x64m8_220a_ss1p08v125c.db \
            ts1n65lpll2048x64m8_220a_ff1p32vm40c.db \
        ]]
    }

    if {[llength $sram_link_libs] == 0} {
        puts stderr "ERROR: contest SRAM library not found under $sram_lib_dir"
        exit 1
    }

    foreach sram_lib $sram_link_libs {
        if {![file exists $sram_lib]} {
            puts stderr "ERROR: contest SRAM library not found: $sram_lib"
            exit 1
        }
        if {![string equal -nocase [file extension $sram_lib] ".db"]} {
            puts stderr "ERROR: contest SRAM library must be a .db file: $sram_lib"
            exit 1
        }
    }
}

set_app_var search_path [concat $search_path [list $SCRIPT_DIR $RTL_DIR $INCLUDE_DIR]]
set_app_var target_library [list $lib_wc]
set_app_var link_library [concat [list "*" $lib_wc $lib_tc $lib_bc] $sram_link_libs $extra_link_libs]

if {[llength [info commands set_min_library]] > 0} {
    set_min_library $lib_wc -min_version $lib_bc
    if {$use_contest_sram && $sram_max_lib ne "" && $sram_min_lib ne "" && [file exists $sram_max_lib] && [file exists $sram_min_lib]} {
        set_min_library $sram_max_lib -min_version $sram_min_lib
    }
}

if {$use_contest_sram} {
    set analyze_status [catch {analyze -format verilog -define {USE_CONTEST_SRAM} $rtl_files} analyze_msg]
} else {
    set analyze_status [catch {analyze -format verilog $rtl_files} analyze_msg]
}
if {$analyze_status != 0} {
    puts stderr "ERROR: analyze failed:"
    puts stderr $analyze_msg
    exit 1
}

set elaborate_status [catch {elaborate $TOP} elaborate_msg]
if {$elaborate_status != 0} {
    puts stderr "ERROR: elaborate failed for top $TOP:"
    puts stderr $elaborate_msg
    exit 1
}
current_design $TOP
link

if {$use_contest_sram} {
    set sram_cells [get_cells -hierarchical -quiet *U_IM_SRAM*]
    set sram_cells [add_to_collection $sram_cells [get_cells -hierarchical -quiet *U_DM_SRAM*]]
    if {[sizeof_collection $sram_cells] > 0} {
        set_dont_touch $sram_cells true
    }
}

redirect [file join $REPORT_DIR check_design_pre.rpt] {check_design}

create_clock -name $CLK_PORT -period $CLK_PERIOD [get_ports $CLK_PORT]
set_clock_uncertainty 0.10 [get_clocks $CLK_PORT]
if {[llength [info commands set_fix_hold]] > 0} {
    puts "Applying hold fixing on clock: $CLK_PORT"
    set_fix_hold [all_clocks]
}
catch {set_cost_priority -delay}

if {[sizeof_collection [get_ports $RST_PORT -quiet]] > 0} {
    set_false_path -from [get_ports $RST_PORT]
}

set non_clock_inputs [remove_from_collection [all_inputs] [get_ports $CLK_PORT]]
if {[sizeof_collection $non_clock_inputs] > 0} {
    set_input_delay 0.0 -clock $CLK_PORT $non_clock_inputs
}

if {[sizeof_collection [all_outputs]] > 0} {
    set_output_delay 0.0 -clock $CLK_PORT [all_outputs]
}
set_fix_multiple_port_nets -all -buffer_constants
uniquify

if {$ENABLE_CLOCK_GATING ne "0"} {
    if {[llength [info commands set_clock_gating_style]] > 0} {
        set cg_style_status [catch {
            set_clock_gating_style \
                -positive_edge_logic {integrated} \
                -negative_edge_logic {integrated} \
                -minimum_bitwidth $CLOCK_GATE_MIN_BITWIDTH \
                -control_point before
        } cg_style_msg]
        if {$cg_style_status != 0} {
            puts "WARNING: set_clock_gating_style failed: $cg_style_msg"
        }
    } else {
        puts "WARNING: set_clock_gating_style is not available in this DC version."
    }
}

if {[llength [info commands compile_ultra]] > 0} {
    if {$ENABLE_CLOCK_GATING ne "0"} {
        set compile_status [catch {compile_ultra -gate_clock} compile_msg]
        if {$compile_status != 0} {
            puts "WARNING: compile_ultra -gate_clock failed, retrying compile_ultra without clock gating."
            puts $compile_msg
            compile_ultra
        }
    } else {
        compile_ultra
    }
    catch {compile_ultra -incremental -only_hold_time}
    if {$ENABLE_CLOCK_GATING ne "0"} {
        set incremental_status [catch {compile_ultra -incremental -gate_clock} incremental_msg]
        if {$incremental_status != 0} {
            puts "WARNING: compile_ultra -incremental -gate_clock failed, retrying normal incremental compile."
            puts $incremental_msg
            compile_ultra -incremental
        }
    } else {
        compile_ultra -incremental
    }
} else {
    if {$ENABLE_CLOCK_GATING ne "0"} {
        set compile_status [catch {compile -gate_clock} compile_msg]
        if {$compile_status != 0} {
            puts "WARNING: compile -gate_clock failed, retrying compile without clock gating."
            puts $compile_msg
            compile
        }
    } else {
        compile
    }
    catch {compile -only_hold_time}
    if {$ENABLE_CLOCK_GATING ne "0"} {
        set incremental_status [catch {compile -incremental_mapping -gate_clock} incremental_msg]
        if {$incremental_status != 0} {
            puts "WARNING: compile -incremental_mapping -gate_clock failed, retrying normal incremental mapping."
            puts $incremental_msg
            compile -incremental_mapping
        }
    } else {
        compile -incremental_mapping
    }
}

change_names -rules verilog -hierarchy

redirect [file join $REPORT_DIR check_design_post.rpt]   {check_design}
redirect [file join $REPORT_DIR report_qor.rpt]          {report_qor}
redirect [file join $REPORT_DIR report_area.rpt]         {report_area -hierarchy}
redirect [file join $REPORT_DIR report_timing_max.rpt]   {report_timing -delay max -max_paths 10}
redirect [file join $REPORT_DIR report_timing_min.rpt]   {report_timing -delay min -max_paths 10}
catch {redirect [file join $REPORT_DIR report_timing_max_im_sram_q.rpt] {report_timing -delay max -from [get_pins -hierarchical *U_IM_SRAM/Q*] -max_paths 50}}
catch {redirect [file join $REPORT_DIR report_timing_min_dm_sram_d.rpt] {report_timing -delay min -to [get_pins -hierarchical *U_DM_SRAM/D*] -max_paths 50}}
redirect [file join $REPORT_DIR report_constraints.rpt]  {report_constraints -all_violators}
catch {redirect [file join $REPORT_DIR report_power.rpt] {report_power}}
if {[llength [info commands report_clock_gating]] > 0} {
    set rcg_status [catch {
        redirect [file join $REPORT_DIR report_clock_gating.rpt] {report_clock_gating -hierarchical}
    }]
    if {$rcg_status != 0} {
        catch {redirect [file join $REPORT_DIR report_clock_gating.rpt] {report_clock_gating}}
    }
}

write -hierarchy -format ddc     -output [file join $OUTPUT_DIR ${TOP}_syn.ddc]
write -hierarchy -format verilog -output [file join $OUTPUT_DIR ${TOP}_syn.v]
write_sdc [file join $OUTPUT_DIR ${TOP}_syn.sdc]

puts "Synthesis finished."
puts "Target library (max): $lib_wc"
puts "Reference library (typ): $lib_tc"
puts "Min library: $lib_bc"
puts "Clock gating enabled: $ENABLE_CLOCK_GATING"
puts "Clock gate minimum bitwidth: $CLOCK_GATE_MIN_BITWIDTH"
if {$use_contest_sram} {
    puts "Contest SRAM detected in selected RTL: $rtl_uses_contest_sram"
    puts "Contest SRAM libraries: $sram_link_libs"
    if {$sram_max_lib ne "" && $sram_min_lib ne ""} {
        puts "Contest SRAM max/min pair: $sram_max_lib / $sram_min_lib"
    }
}
puts "Reports: $REPORT_DIR"
puts "Outputs: $OUTPUT_DIR"

exit
