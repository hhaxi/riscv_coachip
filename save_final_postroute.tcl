# ================================================================
# Save the current successful post-route database and final reports
# Run this script in the CURRENT Innovus session after setup/hold pass.
# ================================================================

set PROJECT_ROOT [pwd]
set DB_DIR       ./db
set RPT_DIR      ./reports/final
set OUT_DIR      ./output

file mkdir $DB_DIR
file mkdir $RPT_DIR
file mkdir $OUT_DIR

# Required for post-route timing in Innovus 19.13
setAnalysisMode -analysisType onChipVariation -cppr both

# Final timing reports
timeDesign -postRoute \
    -outDir $RPT_DIR/setup

timeDesign -postRoute \
    -hold \
    -outDir $RPT_DIR/hold

# Final physical checks
checkPlace
verifyConnectivity \
    -type regular \
    -report $RPT_DIR/connectivity.rpt

verify_drc \
    -report $RPT_DIR/drc.rpt

# Save the final Innovus checkpoint and routed netlist
saveDesign $DB_DIR/riscv_postRoute_final.enc
saveNetlist $OUT_DIR/riscv_postRoute_final.v

puts ""
puts "============================================================"
puts "Final post-route result saved."
puts "Checkpoint : $DB_DIR/riscv_postRoute_final.enc"
puts "Netlist    : $OUT_DIR/riscv_postRoute_final.v"
puts "Reports    : $RPT_DIR"
puts "============================================================"
