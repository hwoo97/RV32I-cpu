#####################################################################
# UART IP block PnR - lab style (based on the lab Innovus all.tcl, only paths and numbers changed)
#  Run in this folder (pnr/ip_uart) after synthesis (syn/ip_uart/mapped/uart_top_syn_final.v):
#    innovus           then  source all.tcl        (whole flow)
#                      or paste the sections one by one and look at the result after each
#    innovus -files all.tcl                         (same, from the shell)
#  The UART IP is a BLOCK (hard macro) without IO pads, so compared with the lab chip flow:
#    - no pad placement, IO fillers, outer ring, pad-pin sroute or ring-to-ring stripes
#    - block pins placed with editPin (APB on the left, read data / serial / irq on the right)
#    - small core margin (room for the core ring only), thinner ring and stripes
#    - target 5 ns (200 MHz): uart_top_func.sdc, power analysis period 5 ns
#    - write out adds the block LEF (abstract) and SDF for both corners (gate-level simulation)
#####################################################################

## GPDK045 folder (at / on the school server; change this line if it moves). Used by the mmmc view too.
set GPDK045 /GPDK045

## Cell count log for the portfolio (hold-fix buffer insertion): appends one line per call to
## reports/cell_count.txt -> instances, BUF*, CLKBUF*, DLY* (gsclib045 delay cells used for hold)
proc count_cells {tag} {
  file mkdir reports
  set n_all [llength [dbGet top.insts]]
  set n_buf [llength [dbGet -e -p2 top.insts.cell.name BUF*]]
  set n_cbf [llength [dbGet -e -p2 top.insts.cell.name CLKBUF*]]
  set n_dly [llength [dbGet -e -p2 top.insts.cell.name DLY*]]
  set f [open reports/cell_count.txt a]
  puts $f [format "%-22s insts %5d  BUF %4d  CLKBUF %4d  DLY %4d" $tag $n_all $n_buf $n_cbf $n_dly]
  close $f
  puts [format "CELLCOUNT %-22s insts %5d  BUF %4d  CLKBUF %4d  DLY %4d" $tag $n_all $n_buf $n_cbf $n_dly]
}

########################################
# InitDesign (Setup, Floorplan)
########################################

## Initialization
set init_gnd_net VSS
set init_lef_file "$GPDK045/digital/gsclib045_all_v4.4/gsclib045_tech/lef/gsclib045_tech.lef $GPDK045/digital/gsclib045_all_v4.4/gsclib045/lef/gsclib045_macro.lef $GPDK045/digital/gsclib045_all_v4.4/gsclib045/lef/gsclib045_multibitsDFF.lef"
set init_verilog ../../syn/ip_uart/mapped/uart_top_syn_final.v
set init_mmmc_file uart_top.mmmc.view
set init_top_cell uart_top
set init_pwr_net VDD
init_design

## Check Design
checkDesign -io -netlist -physicalLibrary -powerGround -tieHilo -timingLibrary -spef -floorplan -place -outdir checkDesign

##################################################
## Floorplan :: core utilization 70 %, aspect 1, 10 um from core to block edge (core ring)
##################################################
floorPlan -site CoreSite -r 1 0.7 10 10 10 10

## Block pins (no IO pads): APB inputs on the left, outputs and serial line on the right
set PINS_L {pclk presetn psel penable pwrite}
for {set i 11} {$i >= 0} {incr i -1} { lappend PINS_L "paddr\[$i\]" }
for {set i 31} {$i >= 0} {incr i -1} { lappend PINS_L "pwdata\[$i\]" }
set PINS_R {pready pslverr irq uart_rx uart_tx}
for {set i 31} {$i >= 0} {incr i -1} { lappend PINS_R "prdata\[$i\]" }
setPinAssignMode -pinEditInBatch true
editPin -fixOverlap 1 -unit MICRON -spreadDirection clockwise -side Left  -layer 3 -spreadType center -spacing 0.8 -pin $PINS_L
editPin -fixOverlap 1 -unit MICRON -spreadDirection clockwise -side Right -layer 3 -spreadType center -spacing 0.8 -pin $PINS_R
setPinAssignMode -pinEditInBatch false

# Verify Timing
report_analysis_views
timeDesign -prePlace

## If there is no error, Save Design
saveDesign -def InitDesign


########################################
# PowerPlan
########################################

#restoreDesign InitDesign.dat uart_top

## Global Net Connection
globalNetConnect VDD -type pgpin -pin VDD -instanceBasename *
globalNetConnect VSS -type pgpin -pin VSS -instanceBasename *
globalNetConnect VDD -type tiehi -instanceBasename *
globalNetConnect VSS -type tielo -instanceBasename *
setTieHiLoMode -reset
setTieHiLoMode -cell {  TIELO TIEHI } -honorDontTouch false -createHierPort false

## Make Rectangular Ring  :: core ring (the only ring of the block)
setAddRingMode -ring_target default -extend_over_row 0 -ignore_rows 0 -avoid_short 0 -skip_crossing_trunks none -stacked_via_top_layer Metal11 -stacked_via_bottom_layer Metal1 -via_using_exact_crossover_size 1 -orthogonal_only true -skip_via_on_pin {  standardcell } -skip_via_on_wire_shape {  noshape }

addRing -nets {VDD VSS} -type core_rings -follow core -layer {top Metal11 bottom Metal11 left Metal10 right Metal10} -width {top 2 bottom 2 left 2 right 2} -spacing {top 1 bottom 1 left 1 right 1} -offset {top 1 bottom 1 left 1 right 1} -center 0 -threshold 0 -jog_distance 0 -snap_wire_center_to_grid None

## Make STD cells's Power Rail
setSrouteMode -viaConnectToShape { noshape }

sroute -connect { corePin } -layerChangeRange { Metal1(1) Metal11(11) } -blockPinTarget { nearestTarget } -corePinTarget { firstAfterRowEnd } -allowJogging 1 -crossoverViaLayerRange { Metal1(1) Metal11(11) } -nets { VDD VSS } -allowLayerChange 1 -targetViaLayerRange { Metal1(1) Metal11(11) }

## Make Vertical Stripe in Core Area (every 20 um)
setAddStripeMode -ignore_block_check false -break_at none -route_over_rows_only false -rows_without_stripes_only false -extend_to_closest_target none -stop_at_last_wire_for_area false -partial_set_thru_domain false -ignore_nondefault_domains false -trim_antenna_back_to_shape none -spacing_type edge_to_edge -spacing_from_block 0 -stripe_min_length stripe_width -stacked_via_top_layer Metal11 -stacked_via_bottom_layer Metal1 -via_using_exact_crossover_size false -split_vias false -orthogonal_only true -allow_jog { padcore_ring  block_ring } -skip_via_on_pin {  standardcell } -skip_via_on_wire_shape {  noshape   }

addStripe -nets {VDD VSS} -layer Metal10 -direction vertical -width 2 -spacing 1 -set_to_set_distance 20 -start_from left -start_offset 10 -stop_offset 0 -switch_layer_over_obs false -max_same_layer_jog_length 2 -padcore_ring_top_layer_limit Metal11 -padcore_ring_bottom_layer_limit Metal1 -block_ring_top_layer_limit Metal11 -block_ring_bottom_layer_limit Metal1 -use_wire_group 0 -snap_wire_center_to_grid None

## DRC
set_verify_drc_mode -area {0 0 0 0}
set_verify_drc_mode -disable_rules {} -check_ndr_spacing auto -check_only default -check_same_via_cell true -exclude_pg_net false -ignore_trial_route false -ignore_cell_blockage false -use_min_spacing_on_block_obs auto -report uart_top.drc.rpt -limit 1000

verify_drc
setLayerPreference violation -isVisible 1
violationBrowser -all -no_display_false -displayByLayer

## verifyConnectiviy -only Soft PG Connect
verifyConnectivity -type all -noOpen -noAntenna -noWeakConnect -noUnConnPin -noUnroutedNet -error 1000 -warning 50

setLayerPreference violation -isVisible 1
violationBrowser -all -no_display_false -displayByLayer

## If there is no error, Save Design
saveDesign -def PowerPlan

######################################
## Placement & Optimization
######################################
#restoreDesign PowerPlan.dat uart_top
set_db place_global_cong_effort high

# First placement
place_design

# Check the Placement Density
checkPlace uart_top.checkPlace

# Early GlobalRoute :: analisys of Congestion and Timing after Placement
setRouteMode -earlyGlobalMinRouteLayer 1 -earlyGlobalMaxRouteLayer 11 -earlyGlobalHonorMsvRouteConstraint false -earlyGlobalRoutePartitionPinGuide true
earlyGlobalRoute
reportCongestion -hotSpot
reportCongestion -overflow

# View Density Map
setDrawView place
setLayerPreference densityMap -isVisible 1
setLayerPreference densityMap -isVisible 0

## View Pin Density Map
setLayerPreference pinDensityMap -isVisible 1
setLayerPreference pinDensityMap -isVisible 0

# Placement Optimization
place_opt_design
count_cells after_place_opt

# Early GlobalRoute :: analisys of Congestion and Timing after Placement
earlyGlobalRoute
reportCongestion -hotSpot
reportCongestion -overflow

#Timing summary
timeDesign -preCTS -outDir reports/timing/preCTS

#checkDesign :: Density
checkDesign -place

# If there is no error, Save Design
saveDesign -def PlaceOpt

########################################
# CTS & Optimization
########################################

#restoreDesign PlaceOpt.dat uart_top
# Target about skew
set_ccopt_property target_skew 0.01

create_ccopt_clock_tree_spec
# CTS and report all timing WNS, TNS results
ccopt_design
count_cells after_cts

# Propagated Clock
set_interactive_constraint_modes [all_constraint_modes -active]
set_propagated_clock [all_clocks]

# Check right-after CTS
timeDesign -postCTS -outDir reports/timing/postCTS
file mkdir reports/clock
report_ccopt_clock_trees -file reports/clock/clock_trees.rpt
report_ccopt_skew_groups -file reports/clock/skew_groups.rpt
report_clock_timing -type skew -nworst 5 > reports/clock/skew.rpt

# Optimization of my design after CTS
optDesign -postCTS 	; # Setup/DRV concurrently
# Hold before / after the post-CTS hold fix (portfolio: buffer insertion)
timeDesign -postCTS -hold -outDir reports/timing/postCTS_hold_before
count_cells postCTS_before_hold
optDesign -postCTS -hold ;# Only for hold violation
count_cells postCTS_after_hold
timeDesign -postCTS -hold -outDir reports/timing/postCTS_hold_after
timeDesign -postCTS -outDir reports/timing/postCTS

# If there is no error, Save Design
saveDesign -def PostCTSopt

##############
# Route
##############

#restoreDesign PostCTSopt.dat uart_top

# Route Auto : To Detail
setNanoRouteMode -quiet -drouteFixAntenna 1
setNanoRouteMode -quiet -routeInsertAntennaDiode 0
setNanoRouteMode -quiet -routeWithTimingDriven 1
setNanoRouteMode -quiet -routeWithEco 0
setNanoRouteMode -quiet -routeWithLithoDriven 0
setNanoRouteMode -quiet -droutePostRouteLithoRepair 0
setNanoRouteMode -quiet -routeWithSiDriven 1
setNanoRouteMode -quiet -routeTdrEffort 8
setNanoRouteMode -quiet -drouteAutoStop 0
setNanoRouteMode -quiet -routeSelectedNetOnly 0
setNanoRouteMode -quiet -routeTopRoutingLayer 11
setNanoRouteMode -quiet -routeBottomRoutingLayer 1
setNanoRouteMode -quiet -drouteEndIteration 5
setNanoRouteMode -quiet -routeWithTimingDriven true
setNanoRouteMode -quiet -routeWithSiDriven true
routeDesign -globalDetail

# Timing right after NanoRoute, before any post-route optimization (portfolio)
# Post-route timeDesign stops with IMPOPT-7027 unless the analysis mode is OCV (the lab order sets
# OCV only before optDesign -postRoute -drv below), so set it here first.
setAnalysisMode -analysisType onChipVariation -cppr both
timeDesign -postRoute -outDir reports/timing/route_setup
timeDesign -postRoute -hold -outDir reports/timing/route_hold
count_cells after_route

# DRC
set_verify_drc_mode -disable_rules {} -check_ndr_spacing auto -check_only default -check_same_via_cell true -exclude_pg_net false -ignore_trial_route false -ignore_cell_blockage false -use_min_spacing_on_block_obs auto -report uart_top.drc.rpt -limit 1000

verify_drc
set_verify_drc_mode -area {0 0 0 0}

# Auto DRC Fix
setAnalysisMode -analysisType onChipVariation
optDesign -postRoute -drv ; # auto DRC Fix

# LVS : Connectivity
verifyConnectivity -type all -geomConnect -error 1000 -warning 50

# Violation Browser
setLayerPreference violation -isVisible 1
violationBrowser -all -no_display_false -displayByLayer

# Net Parasitic RC Extraction
extractRC

# Timing optimization (same order as the lab: setup then hold with bcwc analysis)
setDelayCalMode -SIAware false ; # Delete SI effect
setAnalysisMode -analysisType bcwc -checkType setup
optDesign -postRoute -setup; # 0 : Optimization and resolve the Setup Violation

setAnalysisMode -analysisType bcwc -checkType hold
# Hold before / after the post-route hold fix (portfolio: STA -> buffer insertion)
timeDesign -postRoute -hold -outDir reports/timing/postRoute_hold_before
count_cells postRoute_before_hold
optDesign -postRoute -hold; # 1 : Optimization and resolve the Hold Violation
count_cells postRoute_after_hold

timeDesign -postRoute -outDir reports/timing/final_setup 	; # Setup time report
timeDesign -postRoute -hold -outDir reports/timing/final_hold; # Hold time report

# If there is no error, save Design
saveDesign -rc -def RouteDesign

# Design for the Tempus sign-off STA and the ECO (tempus.tcl, eco.tcl): analysis mode single as in
# the lab ECO flow. Back to bcwc afterwards: the SDF files below are written in the same mode as the
# first run (2026-11-24, before the single-mode save was added).
setAnalysisMode -analysisType single
saveDesign -rc -def RouteDesign_for_ECO
setAnalysisMode -analysisType bcwc -checkType hold


##################
# Power Analysis
##################

set_power_analysis_mode -reset
set_power_analysis_mode -method static -analysis_view FUNC_SS_WORST -corner max -create_binary_db true -write_static_currents true -honor_negative_energy true -ignore_control_signals true

## Once again : Global Net Connection
globalNetConnect VDD -type pgpin -pin VDD -instanceBasename *
globalNetConnect VSS -type pgpin -pin VSS -instanceBasename *
globalNetConnect VDD -type tiehi -instanceBasename *
globalNetConnect VSS -type tielo -instanceBasename *

set_power_output_dir -reset
set_power_output_dir ./run1
set_dynamic_power_simulation -reset
set_default_switching_activity -reset
set_default_switching_activity -input_activity 0.2 -period 5.0 ;# 5 ns operation (200 MHz)
read_activity_file -reset
set_power -reset
set_powerup_analysis -reset
report_power -rail_analysis_format VS -outfile ./run1/uart_top.rpt


#######################
#### Chip Finish ######
#######################
#restoreDesign RouteDesign.dat uart_top

# Add Filler
getFillerMode -quiet
addFiller -cell FILL1 FILL8 FILL64 FILL4 FILL32 FILL2 FILL16 -prefix FILLER

# DRC
verify_drc

# LVS : Connectivity
verifyConnectivity -type all -geomConnect -error 1000 -warning 50

# Placement check (also after fillers)
checkPlace uart_top.checkPlace

# Error Browser
setLayerPreference violation -isVisible 1
violationBrowser -all -no_display_false -displayByLayer

# Extraction
extractRC

# If there is no error, save Design
saveDesign -rc -def ChipFinish

#####################
#### Write Out ######
#####################
# Write Out Files

# Netlist file (hierarchical) for gate-level simulation and LEC.
# The design keeps its hierarchy (Genus auto_ungroup none) and write_sdf writes hierarchical
# instance names (u_tx/...), so the netlist must keep the hierarchy too: with -flat the SDF
# scopes u_tx, u_rx, ... are not found and almost nothing is annotated (first gate run: 1.32 %).
saveNetlist uart_top_pnr.v

# SDF for gate-level simulation: slow (setup side) and fast (hold side)
write_sdf -view FUNC_SS_WORST uart_top_slow.sdf
write_sdf -view FUNC_FF_BEST  uart_top_fast.sdf

# Write Out Constraint
writeTimingCon uart_top_pnr.sdc

# Block abstract for a parent design (pins, obstructions)
write_lef_abstract -5.8 uart_top.lef

# DEF and GDS
defOut -floorplan -netlist -routing uart_top.def
streamOut uart_top.gds -libName DesignLib -units 2000 -mode ALL

puts "UART IP PnR finished - check the timeDesign summaries, verify_drc, verifyConnectivity, checkPlace"
#exit
