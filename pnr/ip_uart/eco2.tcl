###############
#### ECO 2 ####
###############
# UART IP - second ECO (2026-12-04): hold fix found by the OCV sign-off with 5 % derate
# (tempus.tcl Practice 3). The first ECO is already in RouteDesign_ECO_mmmc1 (eco.tcl).
#   innovus      then  source eco2.tcl   (or paste the sections one by one)
# Before: rename the outputs of the first ECO (they are overwritten here), e.g. uart_top_pnr_eco.v ->
#   uart_top_pnr_eco_eco1.v. After: tempus.tcl Practice 3 (final check, SDF), then post-layout sim.

restoreDesign RouteDesign_ECO_mmmc1.dat uart_top
puts "insts before: [llength [dbGet top.insts]]"
source innovus_eco2.eco
puts "insts after : [llength [dbGet top.insts]]  FE_ECO: [llength [dbGet -e top.insts.name *FE_ECO*]]"

# ECO routing and optimization (single mode, as eco.tcl)
setAnalysisMode -analysisType single -checkType setup
optDesign -postRoute -setup
setAnalysisMode -analysisType single -checkType hold
optDesign -postRoute -hold
puts "insts after opt: [llength [dbGet top.insts]]"
extractRC
timeDesign -postRoute -outDir reports/timing/eco2_setup
timeDesign -postRoute -hold -outDir reports/timing/eco2_hold
verify_drc
verifyConnectivity -type all -geomConnect -error 1000 -warning 50
saveDesign -rc -def RouteDesign_ECO2

#######################
#### Chip Finish ######
#######################
getFillerMode -quiet
addFiller -cell FILL1 FILL8 FILL64 FILL4 FILL32 FILL2 FILL16 -prefix FILLER
checkPlace
verify_drc
verifyConnectivity -type all -geomConnect -error 1000 -warning 50
extractRC
saveDesign -rc -def ChipFinish_after_ECO2

#####################
#### Write Out ######
#####################
# Same names as eco.tcl: these are the final outputs (post-layout simulation and LEC read them)
saveNetlist uart_top_pnr_eco.v
writeTimingCon uart_top_pnr_eco.sdc
write_lef_abstract -5.8 uart_top_eco.lef
defOut -floorplan -netlist -routing uart_top_eco.def
streamOut uart_top_eco.gds -libName DesignLib -units 2000 -mode ALL
# SDF: tempus.tcl Practice 3 (before the derates)
