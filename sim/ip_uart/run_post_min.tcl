# UART IP - post-layout gate simulation, fast corner (FUNC_FF_BEST, min delays)
# Lab style (same form as the lab run_post_max.tcl). Run from this folder (sim/ip_uart) in csh
# after the ECO (pnr/ip_uart: eco.tcl, then tempus.tcl Practice 2):  source run_post_min.tcl
#
# - copies the netlist and the fast SDF after the ECO into this folder (not committed), under the
#   names the testbench expects ($sdf_annotate)
# - +define+sdf_post_bst : the testbench calls $sdf_annotate("uart_top_fast.sdf", dut, ..., "MINIMUM")
#                    and moves uart_rx to the falling clock edge (no X from the synchronizer flop)
# - -neg_tchk    : keep negative setup/hold values from the SDF (as in the ch06 chip gate run)
# - the testbench needs no HEX file: it drives the APB bus itself (the lab MCU testbench loaded a program)
# - the cell model is the slow library Verilog; the fast run takes its delays from the fast SDF
# - check: "PASS" summary at $finish, no "Timing violation" lines, sdf_post_bst.log has no *E
# - GPDK045 folder: one variable (csh syntax). In bash, use  GPDK045=/GPDK045  instead
# - -gui opens SimVision (type 'run'); delete the -gui line for a batch run

set GPDK045 = /GPDK045

cp ../../pnr/ip_uart/uart_top_pnr_eco.v ./uart_top_pnr.v
cp ../../pnr/ip_uart/uart_top_eco_fast.sdf ./uart_top_fast.sdf

xrun -64bit      -timescale 1ns/1ps      +max_err_count+50      +define+sdf_post_bst      -neg_tchk      -access +rwc      -gui      -incdir ../../rtl/ip_uart      -incdir ../ch14a_mcu      ./uart_top_tb.v      uart_top_pnr.v      $GPDK045/digital/gsclib045_all_v4.4/gsclib045/verilog/slow_vdd1v0_basicCells.v      -top uart_top_tb      -l post_sim_min.log
