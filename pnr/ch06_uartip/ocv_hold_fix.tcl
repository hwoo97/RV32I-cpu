#####################################################################
# RV32I MCU chip (UART IP version) - hold fix found by the OCV sign-off with a 5 % derate (2026-12-04)
#  Lab style. Run in this folder after all.tcl and tempus.tcl Practice 3:
#    innovus           then paste one section at a time (or source ocv_hold_fix.tcl)
#  Why: tempus.tcl Practice 3 (OCV + CPPR, derate late 1.05 / early 0.95, an assumption, not a foundry
#  value) found 22 hold violations of -0.001 ns inside the chip (UART, GPIO, timer, CSR). Too many pins for
#  a hand ECO, so the Innovus hold optimization runs once with the same derate, then the derate is removed.
#  Before: rename the old outputs (they are overwritten here), e.g. rv32i_chip_pnr.v -> rv32i_chip_pnr_v1.v,
#  rv32i_chip_sta_slow.sdf -> rv32i_chip_sta_slow_v1.sdf.
#  After: tempus.tcl Practice 3 (final check, SDF before the derate), then post-layout simulation.
#####################################################################

######################
#### 1. HOLD FIX #####
######################
restoreDesign RouteDesign.dat rv32i_chip
setAnalysisMode -analysisType onChipVariation -cppr both
set_timing_derate -late 1.05
set_timing_derate -early 0.95
report_timing_derate                ;# check: Late 1.050 and Early 0.950 in both corners
optDesign -postRoute -hold
timeDesign -postRoute -outDir reports/timing/ocvfix_setup
timeDesign -postRoute -hold -outDir reports/timing/ocvfix_hold
puts "insts: [llength [dbGet top.insts]]"
# Result 2026-12-04: hold +0.019, 0 violations. Setup reg2reg +4.642, IO -0.230 (897, recorded, not fixed).
# Cells +530 (12,134): DLY 392 -> 425, CLKBUF 366 -> 863, BUF 98. Density 1.660 -> 1.710 %

########################
#### 2. CHECK, SAVE ####
########################
reset_timing_derate
verify_drc
verifyConnectivity -type all -geomConnect -error 1000 -warning 50
saveDesign -rc -def RouteDesign_OCVfix
setAnalysisMode -analysisType single
saveDesign -rc -def RouteDesign_for_ECO_OCVfix
setAnalysisMode -analysisType onChipVariation -cppr both

#########################
#### 3. CHIP FINISH #####
#########################
getFillerMode -quiet
addFiller -cell FILL1 FILL8 FILL64 FILL4 FILL32 FILL2 FILL16 -prefix FILLER
verify_drc
verifyConnectivity -type all -geomConnect -error 1000 -warning 50
checkPlace rv32i_chip.checkPlace
extractRC
timeDesign -postRoute -outDir reports/timing/final_ocvfix_setup
timeDesign -postRoute -hold -outDir reports/timing/final_ocvfix_hold
saveDesign -rc -def ChipFinish_OCVfix

#####################
#### Write Out ######
#####################
saveNetlist -excludeCellInst "PADVDD PADVSS PADVSSIOR PADVDDIOR" rv32i_chip_pnr.v
writeTimingCon rv32i_chip_pnr.sdc
defOut -floorplan -netlist -routing rv32i_chip.def
streamOut rv32i_chip.gds -libName DesignLib -units 2000 -mode ALL
# SDF: tempus.tcl Practice 3 (before the derates)
exit
