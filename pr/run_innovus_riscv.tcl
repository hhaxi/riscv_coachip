# =============================================================================
#  Innovus PR flow for riscv (TSMC65LP, 2x TS1N65LPLL2048X64M8 SRAM macros)
#  Compatible with Innovus 19.13-s080_1
#  Single-script flow:
#    init -> floorplan -> power -> place -> preCTS opt -> CTS
#       -> postCTS opt -> route -> post-route opt -> signoff -> export
#
#  Run from the DC synthesis root (where netlist/ constraints/ sdf/ exist):
#     innovus -files pr/run_innovus_riscv.tcl -log pr/logs/innovus.log
#
#  All Innovus-generated files land under pr/ so they never mix with DC outputs.
# =============================================================================

# -----------------------------------------------------------------------------
# 0. CONFIG  --  EDIT THESE PATHS TO MATCH THE SERVER
# -----------------------------------------------------------------------------
set DESIGN_NAME    riscv
set NETLIST_FILE   netlist/riscv_syn_pipline.v
set SDC_FILE       constraints/riscv_syn_pipline.sdc

# --- TSMC65LP back-end LEF paths ---------------------------------------------
set TSMC_LEF_DIR   /home/library/tsmc65lp/std/TSMCHOME/digital/Back_End/lef/tcbn65lp_220a
set TECH_LEF       $TSMC_LEF_DIR/tech.lef
set STD_LEF        $TSMC_LEF_DIR/tcbn65lp_8lm.lef

# SRAM macro LEF
set SRAM_DIR       /home/library/tsmc65lp/sram/ts1n65lpll2048x64m8_220a
set SRAM_LEF       $SRAM_DIR/Back_End/lef/ts1n65lpll2048x64m8_220a.lef

# --- Timing libraries (.lib, NOT .db) ----------------------------------------
# Innovus reads .lib; .db is Synopsys-only. The paths below are typical;
# change them to the actual .lib files on the server.
set STD_LIB        /home/library/tsmc65lp/std/TSMCHOME/digital/Front_End/timing_power_noise/NLDM/tcbn65lp_220a/tcbn65lpwc.lib
set SRAM_LIB       $SRAM_DIR/SYNOPSYS/ts1n65lpll2048x64m8_220a_ss1p08v125c.lib

# --- QRC / extraction --------------------------------------------------------
set QRC_TECH       /home/library/tsmc65lp/std/TSMCHOME/digital/Back_End/qrc/tcbn65lp_8lm/qrcTechFile

# --- GDS map + stream out template -------------------------------------------
set GDS_MAP_FILE   /home/library/tsmc65lp/std/TSMCHOME/digital/Back_End/gds/tcbn65lp_8lm.map
set STD_GDS        $TSMC_LEF_DIR/tcbn65lp_8lm.gds
set SRAM_GDS       $SRAM_DIR/Back_End/gds/ts1n65lpll2048x64m8_220a.gds

# --- Design / process parameters --------------------------------------------
set SITE_NAME         tcbn65lpwcz0d9  ;# verify with "getSiteDefs *" in Innovus
set CORE_UTIL         60
set ASPECT_RATIO      1.0
set CORE_MARGIN_LEFT  30
set CORE_MARGIN_RIGHT 30
set CORE_MARGIN_TOP   30
set CORE_MARGIN_BOT   30
set MACRO_HALO_X      15
set MACRO_HALO_Y      15
set MACRO_CHANNEL     20

set VDD_NET   VDD
set GND_NET   VSS
set POWER_RING_WIDTH   4
set POWER_RING_SPACE   2
set POWER_STRIPE_WIDTH 3
set POWER_STRIPE_SPACE 5
set POWER_STRIPE_PITCH 120

# Output dirs (all under pr/)
set PR_DIR    pr
set RPT_DIR   $PR_DIR/reports
set OUT_DIR   $PR_DIR/output
set LOG_DIR   $PR_DIR/logs
file mkdir $PR_DIR $RPT_DIR $OUT_DIR $LOG_DIR

# =============================================================================
# 1. INIT  -- Innovus 19.13 style: set init_* variables, then init_design
# =============================================================================
setMultiCpuUsage -localCpu 16

set init_design_uniquify 1
set init_verilog   $NETLIST_FILE
set init_top_cell  $DESIGN_NAME
set init_pwr_net   $VDD_NET
set init_gnd_net   $GND_NET
set init_lef_file  [list $TECH_LEF $STD_LEF $SRAM_LEF]

# Build a minimal single-corner MMMC file on-the-fly so Innovus can load
# timing libraries + SDC during init_design.
set mmmc_file $PR_DIR/mmmc.tcl
set fh [open $mmmc_file w]
puts $fh "create_rc_corner -name rc_default -qrc_tech $QRC_TECH"
puts $fh "create_library_set -name lib_default -timing [list $STD_LIB $SRAM_LIB]"
puts $fh "create_constraint_mode -name constraint_default -sdc_files [list $SDC_FILE]"
puts $fh "create_delay_corner -name delay_default -library_set lib_default -rc_corner rc_default"
puts $fh "create_analysis_view -name view_default -constraint_mode constraint_default -delay_corner delay_default"
puts $fh "set_analysis_view -setup [list view_default] -hold [list view_default]"
close $fh

set init_mmmc_file $mmmc_file

# Launch init
init_design

# Sanity check
report_design -status
check_design -type preliminary > $RPT_DIR/check_design_init.rpt

# =============================================================================
# 2. FLOORPLAN
#   - 2 SRAM macros at right edge, stacked vertically
#   - std-cell area on the left
#   - top pins (clk, rst) on left edge
# =============================================================================
# Std-cell area estimate (cells do not need placement to report area).
set all_cells     [get_cells -hier -filter "is_hard_macro==false"]
set stdcell_area  [get_property $all_cells area]
puts "INFO: std-cell area = $stdcell_area um^2"

# Macro footprint from LEF.
set macro_insts [get_cells -hier \
    -filter "is_hard_macro==true && ref_name==TS1N65LPLL2048X64M8"]
set macro_w 0
set macro_h 0
foreach_in_collection m $macro_insts {
    set macro_w [get_property $m width]
    set macro_h [get_property $m height]
    break
}
puts "INFO: SRAM macro size = $macro_w x $macro_h um"

# Compute core size.
set macro_block_w [expr {$macro_w + 2*$MACRO_HALO_X}]
set macro_block_h [expr {2*$macro_h + 2*$MACRO_HALO_Y + $MACRO_CHANNEL}]
set stdcell_block_area [expr {$stdcell_area * 100.0 / $CORE_UTIL}]
set stdcell_block_w [expr {int(ceil(sqrt($stdcell_block_area * $ASPECT_RATIO)))}]
set stdcell_block_h [expr {int(ceil($stdcell_block_area / $stdcell_block_w))}]

set core_w [expr {int(ceil($stdcell_block_w + $macro_block_w + 20))}]
set core_h $macro_block_h
if {$stdcell_block_h > $core_h} { set core_h $stdcell_block_h }
if {$core_h < 400} { set core_h 400 }
if {$core_w < 400} { set core_w 400 }

puts "INFO: core size = $core_w x $core_h um"

# floorPlan -b in 19.13 takes 12 numbers:
#   die_llx die_lly die_urx die_ury
#   core_llx core_lly core_urx core_ury
#   row_llx row_lly row_urx row_ury
set core_urx [expr {$core_w - $CORE_MARGIN_RIGHT}]
set core_ury [expr {$core_h - $CORE_MARGIN_TOP}]
floorPlan -site $SITE_NAME -b \
    0 0 $core_w $core_h \
    $CORE_MARGIN_LEFT $CORE_MARGIN_BOT $core_urx $core_ury \
    $CORE_MARGIN_LEFT $CORE_MARGIN_BOT $core_urx $core_ury

# Place the two SRAM macros along the right edge, stacked vertically.
set macro_list [lsort [get_object_name $macro_insts]]
set im_inst [lindex $macro_list 1]   ;# IM above DM (deterministic sort)
set dm_inst [lindex $macro_list 0]

set im_x [expr {$core_w - $CORE_MARGIN_RIGHT - $MACRO_HALO_X - $macro_w}]
set im_y [expr {$core_h - $CORE_MARGIN_TOP  - $MACRO_HALO_Y - $macro_h}]
set dm_x $im_x
set dm_y [expr {$CORE_MARGIN_BOT + $MACRO_HALO_Y}]

placeInstance $im_inst $im_x $im_y -orientation R0
placeInstance $dm_inst $dm_x $dm_y -orientation R0

# Halo keepouts around macros so std cells don't crowd them.
addHaloToBlock $MACRO_HALO_X $MACRO_HALO_X $MACRO_HALO_Y $MACRO_HALO_Y -allBlock

# Pin clk/rst on the left edge, M5, centered.
set top_pins [get_ports {clk rst}]
editPin -pin $top_pins -edge 0 -layer M5 -spreadType center -spacing 4 \
        -pinDepth 0.6 -snap TRACK -fixOverlap -force

checkFPlan -report $RPT_DIR/check_fplan.rpt
saveDesign $OUT_DIR/floorplan.enc -overwrite

# =============================================================================
# 3. POWER PLANNING
# =============================================================================
# Connect VDD/VSS to all relevant pins globally.
globalNetConnect $VDD_NET -type pgpin -pin $VDD_NET -instanceBasename *
globalNetConnect $GND_NET -type pgpin -pin $GND_NET -instanceBasename *
globalNetConnect $VDD_NET -type tiehi
globalNetConnect $GND_NET -type tielo

# Core power ring (M7 top/bottom, M8 left/right)
addRing -nets "$VDD_NET $GND_NET" \
    -type core_rings -follow core \
    -layer {top M7 bottom M7 left M8 right M8} \
    -width {top $POWER_RING_WIDTH bottom $POWER_RING_WIDTH left $POWER_RING_WIDTH right $POWER_RING_WIDTH} \
    -spacing {top $POWER_RING_SPACE bottom $POWER_RING_SPACE left $POWER_RING_SPACE right $POWER_RING_SPACE} \
    -offset {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -center 1 -threshold 0 -jog_distance 0 \
    -snap_wire_center_to_grid None

# Macro rings around each SRAM (M5/M6, lighter than core rings)
addRing -nets "$VDD_NET $GND_NET" \
    -type block_rings -around each_block \
    -layer {top M5 bottom M5 left M6 right M6} \
    -width {top $POWER_RING_WIDTH bottom $POWER_RING_WIDTH left $POWER_RING_WIDTH right $POWER_RING_WIDTH} \
    -spacing {top $POWER_RING_SPACE bottom $POWER_RING_SPACE left $POWER_RING_SPACE right $POWER_RING_SPACE} \
    -offset {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -center 1 -threshold 0 -jog_distance 0 \
    -snap_wire_center_to_grid None

# Vertical stripes over the std-cell region only (avoid right-side macros).
set stripe_x0 [expr {$CORE_MARGIN_LEFT + 20}]
set stripe_x1 [expr {$im_x - $MACRO_HALO_X - 5}]
set stripe_y0 [expr {$CORE_MARGIN_BOT + 5}]
set stripe_y1 [expr {$core_h - $CORE_MARGIN_TOP - 5}]

addStripe -nets "$VDD_NET $GND_NET" \
    -layer M6 -direction vertical \
    -width $POWER_STRIPE_WIDTH -spacing $POWER_STRIPE_SPACE \
    -number_of_sets 8 -start_from left -start_offset $stripe_x0 \
    -stop_offset [expr {$core_w - $stripe_x1}] \
    -switch_layer_over_obs false \
    -max_same_layer_jog_length 2 \
    -padcore_ring_top_layer_limit M6 \
    -padcore_ring_bottom_layer_limit M1 \
    -block_ring_top_layer_limit M6 \
    -via using_exact_crossover_size \
    -split_via on wire shape { noshape }

# Sroute: connect std-cell follow-pins, macro pins, stripe taps.
sroute -connect { padPin padRing corePin floatingStripe } \
    -layerChangeRange { M1(1) M8(8) } \
    -blockPinTarget { nearestTarget } \
    -padPinPortConnect { allPort oneGeom } \
    -padPinTarget { nearestTarget } \
    -corePinTarget { firstAfterRowEnd } \
    -floatingStripeTarget { blockRing stripe ring } \
    -allowJogging 1 \
    -crossoverViaLayerRange { M1(1) M8(8) } \
    -nets "$VDD_NET $GND_NET" \
    -allowLayerChange 1 \
    -targetViaLayerRange { M1(1) M8(8) }

checkPowerGrid -net $VDD_NET -report $RPT_DIR/pg_vdd.rpt
checkPowerGrid -net $GND_NET -report $RPT_DIR/pg_vss.rpt
saveDesign $OUT_DIR/power.enc -overwrite

# =============================================================================
# 4. PLACEMENT
# =============================================================================
setPlaceMode -place_global_initial_padding_level 5
setPlaceMode -place_global_uniform_density 1
setPlaceMode -place_detail_legalization_inst_gap 2

place_opt_design

# Filler cells to close std-cell row gaps.
addFiller -cell {FILL64BWL FILL32BWL FILL16BWL FILL8BWL FILL4BWL FILL2BWL FILL1BWL} \
          -markFixed

checkPlace $RPT_DIR/check_place.rpt
saveDesign $OUT_DIR/place.enc -overwrite

# =============================================================================
# 5. PRE-CTS OPTIMIZATION
# =============================================================================
setOptMode -fixFanoutLoad true -holdMaxDelayAllowance 0.05
optDesign -preCTS -outDir $RPT_DIR -prefix preCTS
report_timing -max_paths 10 > $RPT_DIR/timing_preCTS.rpt
saveDesign $OUT_DIR/prects.enc -overwrite

# =============================================================================
# 6. CTS (CCOpt in 19.13)
# =============================================================================
set_ccopt_property buffer_cells {CLKBUFX16 CLKBUFX12 CLKBUFX10 CLKBUFX8 CLKBUFX6 CLKBUFX4 CLKBUFX2}
set_ccopt_property inverter_cells {CLKINVX16 CLKINVX12 CLKINVX10 CLKINVX8 CLKINVX6 CLKINVX4 CLKINVX2}

create_ccopt_clock_tree_spec
ccopt_design

update_io_latency
report_clock_tree_timing -clock clk > $RPT_DIR/cts_timing.rpt
saveDesign $OUT_DIR/cts.enc -overwrite

# =============================================================================
# 7. POST-CTS OPTIMIZATION
# =============================================================================
setOptMode -fixFanoutLoad true -holdMaxDelayAllowance 0.05 -usefulSkew true
optDesign -postCTS -outDir $RPT_DIR -prefix postCTS
optDesign -postCTS -hold  -outDir $RPT_DIR -prefix postCTS_hold
report_timing -max_paths 20 -delay max > $RPT_DIR/timing_postCTS_setup.rpt
report_timing -max_paths 20 -delay min > $RPT_DIR/timing_postCTS_hold.rpt
saveDesign $OUT_DIR/postcts.enc -overwrite

# =============================================================================
# 8. ROUTING
# =============================================================================
setNanoRouteMode -routeTopRoutingLayer 8
setNanoRouteMode -routeBottomRoutingLayer 1
setNanoRouteMode -drouteEndIteration 20
setNanoRouteMode -routeWithTimingDriven true
setNanoRouteMode -routeWithSiDriven true
setNanoRouteMode -routeInsertAntennaDiode true
setNanoRouteMode -routeInsertDiodeForClockNets true
setNanoRouteMode -routeAntennaCellName "ANTENNA_DIODE ANTENNA_DIODE"
setNanoRouteMode -routeUseAutoVia true
setNanoRouteMode -routeViaInPin 1:1
setNanoRouteMode -viaConnectToShape { stripe corewire }

routeDesign

# Post-route DRC cleanup + optimization
setExtractRCMode -engine postRoute -effortLevel signoff
extractRC
setOptMode -fixFanoutLoad true
optDesign -postRoute -outDir $RPT_DIR -prefix postRoute
optDesign -postRoute -hold  -outDir $RPT_DIR -prefix postRoute_hold

report_timing -max_paths 30 -delay max > $RPT_DIR/timing_final_setup.rpt
report_timing -max_paths 30 -delay min > $RPT_DIR/timing_final_hold.rpt
saveDesign $OUT_DIR/route.enc -overwrite

# =============================================================================
# 9. SIGNOFF CHECKS
# =============================================================================
addFiller -cell {FILL64BWL FILL32BWL FILL16BWL FILL8BWL FILL4BWL FILL2BWL FILL1BWL} \
          -markFixed

addMetalFill -layer {M1 M2 M3 M4 M5 M6 M7 M8} -nets "$VDD_NET $GND_NET" \
             -minDensity 20 -preferredDensity 30
trimMetalFill -area 0 0 $core_w $core_h

verifyConnectivity    -report $RPT_DIR/verify_conn.rpt    -error 1000
verifyGeometry        -report $RPT_DIR/verify_geom.rpt    -error 1000
verifyProcessAntenna  -report $RPT_DIR/verify_antenna.rpt -error 1000

extractRC
report_timing -max_paths 50 -delay max > $RPT_DIR/timing_signoff_setup.rpt
report_timing -max_paths 50 -delay min > $RPT_DIR/timing_signoff_hold.rpt
report_qor    > $RPT_DIR/qor_signoff.rpt
report_power  > $RPT_DIR/power_signoff.rpt
report_area   > $RPT_DIR/area_signoff.rpt

# =============================================================================
# 10. EXPORT
# =============================================================================
# Post-PR Verilog netlist
saveNetList $OUT_DIR/riscv_pr.v

# SDF / SPEF
saveSDF $OUT_DIR/riscv_pr.sdf
extractRC
saveParasitics -format SPEF $OUT_DIR/riscv_pr.spef

# GDS stream-out
streamOut $OUT_DIR/riscv_pr.gds \
    -mapFile $GDS_MAP_FILE \
    -merge $STD_GDS \
    -merge $SRAM_GDS \
    -units 1000 \
    -mode ALL

# Final checkpoint
saveDesign $OUT_DIR/riscv_final.enc -overwrite

puts "=========================================================="
puts "  Innovus PR flow for $DESIGN_NAME finished."
puts "  Reports : $RPT_DIR"
puts "  Outputs : $OUT_DIR"
puts "=========================================================="
exit
