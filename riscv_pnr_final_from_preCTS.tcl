# ============================================================================
# RISC-V Innovus final implementation flow
# Innovus 19.13
#
# Starting point:
#   ./db/preCTS_io_fixed.enc
#
# This checkpoint is expected to already contain:
#   - imported netlist/MMMC/LEF data
#   - floorplan and macro placement
#   - power ring/stripes/sroute
#   - standard-cell placement and pre-CTS optimization
#   - fixed top-level clk/rst pins on M3
#
# IMPORTANT:
#   Run this script from a FRESH Innovus session. Do not restore another
#   design first, otherwise Innovus may report IMPIMEX-7031.
# ============================================================================

setMultiCpuUsage -localCpu 8

set DB_DIR      ./db
set SCRIPT_DIR  ./scripts
set RPT_DIR     ./reports
set OUT_DIR     ./output

file mkdir $DB_DIR
file mkdir $SCRIPT_DIR
file mkdir $RPT_DIR
file mkdir $OUT_DIR

# ----------------------------------------------------------------------------
# 1. Restore the verified pre-CTS checkpoint
# ----------------------------------------------------------------------------
source $DB_DIR/preCTS_io_fixed.enc

puts "Loaded design: [dbGet top.name]"
puts "Unplaced top-level ports: [dbGet [dbGet -p top.terms.pStatus unplaced].name]"

checkPlace

# ----------------------------------------------------------------------------
# 2. Clock-tree synthesis
# ----------------------------------------------------------------------------
create_ccopt_clock_tree_spec \
    -file $SCRIPT_DIR/ccopt_final.spec

source $SCRIPT_DIR/ccopt_final.spec
ccopt_design

file mkdir $RPT_DIR/postCTS

report_ccopt_clock_trees \
    -file $RPT_DIR/postCTS/clock_trees.rpt

report_ccopt_skew_groups \
    -file $RPT_DIR/postCTS/skew_groups.rpt

verifyConnectivity \
    -nets {clk} \
    -type regular \
    -report $RPT_DIR/postCTS/clk_connectivity.rpt

# Post-CTS timing
file mkdir $RPT_DIR/postCTS/setup_before_opt
file mkdir $RPT_DIR/postCTS/hold_before_opt

timeDesign -postCTS \
    -outDir $RPT_DIR/postCTS/setup_before_opt

timeDesign -postCTS \
    -hold \
    -outDir $RPT_DIR/postCTS/hold_before_opt

# Small positive target avoids leaving a rounded -0.001 ns hold slack.
setOptMode -holdTargetSlack 0.003
optDesign -postCTS -hold

file mkdir $RPT_DIR/postCTS/setup_final
file mkdir $RPT_DIR/postCTS/hold_final

timeDesign -postCTS \
    -outDir $RPT_DIR/postCTS/setup_final

timeDesign -postCTS \
    -hold \
    -outDir $RPT_DIR/postCTS/hold_final

saveDesign $DB_DIR/postCTS_opt_ok.enc

# ----------------------------------------------------------------------------
# 3. Detailed routing
# ----------------------------------------------------------------------------
routeDesign
saveDesign $DB_DIR/postRoute_initial.enc

# ----------------------------------------------------------------------------
# 4. Post-route analysis and optimization
# ----------------------------------------------------------------------------
# Innovus 19.13 requires OCV analysis for post-route timing/optimization.
setAnalysisMode \
    -analysisType onChipVariation \
    -cppr both

file mkdir $RPT_DIR/postRoute/setup_before_opt
file mkdir $RPT_DIR/postRoute/hold_before_opt

timeDesign -postRoute \
    -outDir $RPT_DIR/postRoute/setup_before_opt

timeDesign -postRoute \
    -hold \
    -outDir $RPT_DIR/postRoute/hold_before_opt

# Setup optimization first, then hold optimization.
optDesign -postRoute

setOptMode -holdTargetSlack 0.003
optDesign -postRoute -hold

# ----------------------------------------------------------------------------
# 5. Final signoff-style checks
# ----------------------------------------------------------------------------
file mkdir $RPT_DIR/final/setup
file mkdir $RPT_DIR/final/hold

timeDesign -postRoute \
    -outDir $RPT_DIR/final/setup

timeDesign -postRoute \
    -hold \
    -outDir $RPT_DIR/final/hold

checkPlace

verifyConnectivity \
    -type regular \
    -report $RPT_DIR/final/connectivity.rpt

verify_drc \
    -report $RPT_DIR/final/drc.rpt

# Final timing path reports
report_timing \
    -late \
    -max_paths 20 \
    -slack_lesser_than 0 \
    > $RPT_DIR/final/setup_violations.rpt

report_timing \
    -early \
    -max_paths 20 \
    -slack_lesser_than 0 \
    > $RPT_DIR/final/hold_violations.rpt

# ----------------------------------------------------------------------------
# 6. Save final deliverables
# ----------------------------------------------------------------------------
saveDesign $DB_DIR/riscv_postRoute_final.enc
saveNetlist $OUT_DIR/riscv_postRoute_final.v

puts ""
puts "================================================================"
puts "RISC-V P&R flow completed."
puts "Final checkpoint : $DB_DIR/riscv_postRoute_final.enc"
puts "Routed netlist   : $OUT_DIR/riscv_postRoute_final.v"
puts "Final reports    : $RPT_DIR/final"
puts "================================================================"
