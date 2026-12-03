#####################################################################
# RV32I MCU chip (UART IP version) sign-off STA in Tempus - lab style (same sections as the lab tempus.tcl)
#  Run in this folder after all.tcl (it saves RouteDesign_for_ECO with analysis mode single):
#    tempus            then paste one Practice at a time (Practice 0 is active, 1 and 2 are commented)
#  Practice 0 : STA of the routed design -> coverage report (violations 0 means no ECO is needed)
#  Practice 1 : ECO, only if Practice 0 shows violations (add_repeater, write_eco -> innovus.eco).
#               The pins / nets come from the Practice 0 reports, so they are not filled in yet
#  Practice 2 : STA of the design after the ECO, SDF out (the Innovus side, eco.tcl, is written only
#               if an ECO is needed)
#  Practice 3 : OCV sign-off with a 5 % derate (2026-12-04) -> hold fix in Innovus (ocv_hold_fix.tcl)
#  Notes
#  - RST_N, GPIO, UART_RX and EXT_IRQ are false paths in the SDC. The flops use the reset of the
#    two-flop synchronizer (rst_sync in rv32i_mcu), so recovery / removal from that flop is timed.
#  - analysis mode single has no OCV and no SI (crosstalk). The optimization in all.tcl ran in OCV.
#  - the virtual clock vclk must keep the latency set after CTS (check with report_clocks and with the
#    IMEM / RAM paths in the setup report).
#####################################################################

## Practice 0.
################
### SET UP #####
################
read_design RouteDesign_for_ECO.dat rv32i_chip

check_timing                  ;# warnings are skipped
report_clocks                 ;# clk propagated, vclk with its latency
report_annotated_parasitics   ;# real nets (complete) should be 100 %
report_analysis_coverage      ;# violated checks should be 0

# DataCheckSetup and DataCheckHold :: constants are skipped
report_analysis_coverage -check_type data_setup -verbose untested -exclude_untested const

# Worst paths of the real design (portfolio)
file mkdir tempus_reports
report_analysis_coverage > tempus_reports/real_coverage.rpt
report_timing -late  -max_paths 10 > tempus_reports/real_setup.rpt
report_timing -early -max_paths 10 > tempus_reports/real_hold.rpt
# -check_type cannot be combined with -early / -late (TCLCMD-393)
report_timing -check_type removal  -max_paths 6 > tempus_reports/real_removal.rpt
report_timing -check_type recovery -max_paths 6 > tempus_reports/real_recovery.rpt

# Result 2026-12-01: no violation, no ECO. SDF for the post-layout simulation (sim/ch06_uartip
# run_post_max.tcl / run_post_min.tcl). After an ECO the files of Practice 2 are used instead.
# The names differ from the Innovus SDF of all.tcl (rv32i_chip_slow.sdf / rv32i_chip_fast.sdf).
write_sdf -view FUNC_SS_WORST -recompute_parallel_arcs rv32i_chip_sta_slow.sdf
write_sdf -view FUNC_FF_BEST  -recompute_parallel_arcs rv32i_chip_sta_fast.sdf
exit

## Practice 1.
################
### SET UP #####
################
#read_design RouteDesign_for_ECO.dat rv32i_chip

##############################
### BELOW is ECO #############
##############################
#report_analysis_coverage

#######################
### ECO 0: FIX ########
#######################
# GUI way (lab): Timing SI -> Debug Timing -> Browse -> Generate (violating paths)
# Select a path -> right click -> Show Timing Path Analyzer
# Interactive ECO/WhatIf -> Add Repeater -> Evaluation Type Early -> New Cells BUFX2 -> Apply
# Command way (UART IP, pnr/ip_uart/tempus.tcl): one repeater per violating pin
#set pins {<pins from tempus_reports>}
#foreach p $pins { add_repeater -term $p -cell BUFX2 -relativeDistToSink 0 }

#######################
#### ECO 1 : CHECK ####
#######################
#report_analysis_coverage                ;# violated checks should be 0 again
#report_timing -late  -max_paths 10 > tempus_reports/eco_setup_after.rpt
#report_timing -early -max_paths 10 > tempus_reports/eco_hold_after.rpt
#report_timing -check_type removal  -max_paths 6 > tempus_reports/eco_removal_after.rpt
#report_timing -check_type recovery -max_paths 6 > tempus_reports/eco_recovery_after.rpt

#write_eco -format innovus -output innovus.eco   ;# last action of the ECO

## Practice 2.
################
### SET UP #####
################
#read_design ChipFinish_after_ECO.dat rv32i_chip

#check_timing
#report_annotated_parasitics
#report_analysis_coverage

##################
#### FILE OUT ####
##################
#write_sdf -view FUNC_SS_WORST -recompute_parallel_arcs rv32i_chip_eco_slow.sdf
#write_sdf -view FUNC_FF_BEST  -recompute_parallel_arcs rv32i_chip_eco_fast.sdf

## Practice 3. OCV sign-off with derating (2026-12-04)
################
# Single mode has no on-chip variation. Here: OCV with CPPR and a 5 % derate (assumption: late 1.05,
# early 0.95, cell and net delays, data and clock paths). Write the SDF files before the derates.
# Result on ChipFinish (all.tcl): setup 897 violations (889 + ExternalDelay 8), worst -0.230
# IMEM_DATA[20] -> TRAP, all IO paths (memory round trip outside the chip + pads; reg2reg +4.649):
# recorded, not fixed. Hold 22 x -0.001 inside the chip (UART, GPIO, timer, CSR) -> ocv_hold_fix.tcl.
#read_design ChipFinish.dat rv32i_chip
#set_analysis_mode -analysisType onChipVariation -cppr both    ;# CPPR default is none
#set_timing_derate -late 1.05
#set_timing_derate -early 0.95
#report_timing_derate                     ;# check: Late 1.050 and Early 0.950 in both corners
#report_analysis_coverage
#report_timing -late  -max_paths 5 > tempus_reports/ocv5_setup.rpt
#report_timing -early -max_paths 5 > tempus_reports/ocv5_hold.rpt

## Final check of ChipFinish_OCVfix (ocv_hold_fix.tcl): SDF first (no derate), then OCV + 5 %
#read_design ChipFinish_OCVfix.dat rv32i_chip
#report_annotated_parasitics
#report_analysis_coverage
#write_sdf -view FUNC_SS_WORST -recompute_parallel_arcs rv32i_chip_sta_slow.sdf
#write_sdf -view FUNC_FF_BEST  -recompute_parallel_arcs rv32i_chip_sta_fast.sdf
#set_analysis_mode -analysisType onChipVariation -cppr both
#set_timing_derate -late 1.05
#set_timing_derate -early 0.95
#report_timing_derate
#report_analysis_coverage                 ;# hold 0 violations, setup 889 + 8 (IO, same as before)
#report_timing -late  -max_paths 5 > tempus_reports/ocv5_setup_fixed.rpt    ;# -0.231 IMEM_DATA[20] -> TRAP
#report_timing -early -max_paths 5 > tempus_reports/ocv5_hold_fixed.rpt     ;# +0.019 u_txf/count_reg_3
