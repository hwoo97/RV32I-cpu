#####################################################################
# UART IP sign-off STA and ECO in Tempus - lab style (same sections as the lab tempus.tcl)
#  Run in this folder after all.tcl (it saves RouteDesign_for_ECO with analysis mode single):
#    tempus            then paste one Practice at a time (Practice 0 is active, 1 and 2 are commented)
#  Practice 0 : STA of the real design -> coverage report (violations 0 means no ECO is needed)
#  Practice 1 : ECO. Practice 0 (2026-12-01) showed 4 removal violations, all on reset pins that the
#               presetn port drives without a buffer; a repeater is added in front of them and the
#               change is written to innovus.eco (applied in Innovus by eco.tcl)
#  Practice 2 : STA of the design after the ECO (ChipFinish_after_ECO from eco.tcl), SDF out
#####################################################################

## Practice 0.
################
### SET UP #####
################
read_design RouteDesign_for_ECO.dat uart_top

check_timing                  ;# warnings are skipped
report_annotated_parasitics   ;# real nets (complete) should be 100 %
report_analysis_coverage      ;# violated checks should be 0

# DataCheckSetup and DataCheckHold :: constants are skipped
report_analysis_coverage -check_type data_setup -verbose untested -exclude_untested const

# Worst setup / hold path of the real design (portfolio)
file mkdir tempus_reports
report_timing -late  -max_paths 1 > tempus_reports/real_setup.rpt
report_timing -early -max_paths 1 > tempus_reports/real_hold.rpt
# -check_type cannot be combined with -early / -late (TCLCMD-393)
report_timing -check_type removal  -max_paths 6 > tempus_reports/real_removal.rpt
report_timing -check_type recovery -max_paths 1 > tempus_reports/real_recovery.rpt
exit

## Practice 1.
################
### SET UP #####
################
#read_design RouteDesign_for_ECO.dat uart_top

##############################
### BELOW is ECO #############
## From FIX REMOVAL to CHECK #
##############################
# Violating end points: u_txf/wp_reg_0/RN ... u_txf/wp_reg_3/RN (removal, -0.004 ... -0.005 ns)
#report_analysis_coverage

#######################
## ECO 0: FIX REMOVAL #
#######################
# GUI way (lab): Timing SI -> Debug Timing -> Browse -> Generate (violating paths)
# Select a path -> right click -> Show Timing Path Analyzer
# Interactive ECO/WhatIf -> Add Repeater -> Evaluation Type Early -> New Cells BUFX2 -> Apply
# Command way: one BUFX2 per pin. One repeater for the four pins was refused:
# -relativeDistToSink 0 takes a single sink only (IMPOPT-3724), 1 needs all sinks of the net (IMPOPT-6108)
# The slack shown by -evaluate_only stayed negative for a single pin (the other three still violate,
# assumed), so judge by report_analysis_coverage after the four insertions.
#set pins {u_txf/wp_reg_0/RN u_txf/wp_reg_1/RN u_txf/wp_reg_2/RN u_txf/wp_reg_3/RN}
#foreach p $pins { add_repeater -term $p -cell BUFX2 -relativeDistToSink 0 }

#######################
#### ECO 1 : CHECK ####
#######################
#report_analysis_coverage                ;# violated checks should be 0 again
#report_analysis_coverage -check_type data_setup -verbose untested -exclude_untested const
#report_timing -early -max_paths 10 > tempus_reports/eco_hold_after.rpt
#report_timing -check_type removal  -max_paths 6 > tempus_reports/eco_removal_after.rpt
#report_timing -check_type recovery -max_paths 1 > tempus_reports/eco_recovery_after.rpt

#write_eco -format innovus -output innovus.eco   ;# last action of the ECO

## Practice 2.
################
### SET UP #####
################
#read_design ChipFinish_after_ECO.dat uart_top

#check_timing
#report_annotated_parasitics
#report_analysis_coverage

#report_analysis_coverage -check_type data_setup -verbose untested -exclude_untested const

##################
#### FILE OUT ####
##################
# Final SDF files for the post-layout simulation (sim/ip_uart run_post_max.tcl / run_post_min.tcl)
#write_sdf -view FUNC_SS_WORST -recompute_parallel_arcs uart_top_eco_slow.sdf
#write_sdf -view FUNC_FF_BEST  -recompute_parallel_arcs uart_top_eco_fast.sdf

## Practice 3. OCV sign-off with derating (2026-12-04)
################
# Single mode has no on-chip variation. Here: OCV with CPPR and a 5 % derate (assumption: late 1.05,
# early 0.95, cell and net delays, data and clock paths). Write the SDF files before the derates
# (otherwise the SDF delays carry the 5 %). -check_type cannot be combined with -early / -late.
# Result on ChipFinish_after_ECO (first ECO): setup +0.041, hold -0.001 on u_rx/rx_m_reg -> rx_s_reg
# (the 2-FF synchronizer, falling edge, no logic between) -> second ECO below.
#read_design ChipFinish_after_ECO.dat uart_top
#set_analysis_mode -analysisType onChipVariation -cppr both    ;# CPPR default is none
#set_timing_derate -late 1.05
#set_timing_derate -early 0.95
#report_timing_derate                     ;# check: Late 1.050 and Early 0.950 in both corners
#report_analysis_coverage
#report_timing -late  -max_paths 5 > tempus_reports/ocv5_setup.rpt
#report_timing -early -max_paths 5 > tempus_reports/ocv5_hold.rpt

## Second ECO (in the same OCV session): one BUFX2 in front of the synchronizer pin
#add_repeater -term u_rx/rx_s_reg/D -cell BUFX2 -evaluate_only -early -relativeDistToSink 0   ;# -0.0011 -> +0.0166
#add_repeater -term u_rx/rx_s_reg/D -cell BUFX2 -relativeDistToSink 0
#report_analysis_coverage                 ;# violated 0
#write_eco -format innovus -output innovus_eco2.eco      ;# applied by eco2.tcl

## Final check of ChipFinish_after_ECO2 (eco2.tcl): SDF first (no derate), then OCV + 5 %
#read_design ChipFinish_after_ECO2.dat uart_top
#report_analysis_coverage
#write_sdf -view FUNC_SS_WORST -recompute_parallel_arcs uart_top_eco_slow.sdf
#write_sdf -view FUNC_FF_BEST  -recompute_parallel_arcs uart_top_eco_fast.sdf
#set_analysis_mode -analysisType onChipVariation -cppr both
#set_timing_derate -late 1.05
#set_timing_derate -early 0.95
#report_analysis_coverage                 ;# violated 0 (2026-12-04)
