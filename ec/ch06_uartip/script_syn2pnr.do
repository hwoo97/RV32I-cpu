// RV32I MCU chip with the UART IP - Conformal LEC: Genus netlist (golden) vs Innovus netlist (revised)
// Lab style (same commands as the lab script_syn2pnr.tcl). Run in ec/ch06_uartip on the LEC server:
//   lec -xl -dofile script_syn2pnr.do       (or start lec -xl and paste the lines one by one)
// Before the first run (see README): mkdir log lib ; link the cell and pad models into lib/ (PDK, not committed)
// The PnR netlist is hierarchical and has no power pads (pnr/ch06_uartip/all.tcl, saveNetlist -excludeCellInst);
// no ECO was needed (Tempus 2026-12-01). Since 2026-12-04 the same file name holds the netlist of
// pnr/ch06_uartip/ocv_hold_fix.tcl (hold fix for the OCV 5 % derate: delay and buffer cells only).

set log file ./log/syn2pnr.log -replace

read library -verilog -both \
	./lib/slow_vdd1v0_basicCells.v \
	./lib/pads_SS_s1vg.v \
	./lib/pad_power.v

read design ../../syn/ch06_uartip/mapped/rv32i_chip_syn_final.v -verilog -golden

read design ../../pnr/ch06_uartip/rv32i_chip_pnr.v -verilog -revised

set system mode lec

report unmapped points

add compare points -all

compare

report verification
report statistics
