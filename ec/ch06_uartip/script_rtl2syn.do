// RV32I MCU chip with the UART IP - Conformal LEC: RTL (golden) vs Genus netlist (revised)
// Lab style (same commands as the lab script_rtl2syn.tcl). Run in ec/ch06_uartip on the LEC server:
//   lec -xl -dofile script_rtl2syn.do       (or start lec -xl and paste the lines one by one)
// Extension .do: with .tcl LEC started in the TCL_SETUP mode and stopped at "set log file" (UART IP run)
// Before the first run (see README): mkdir log lib ; link the libraries into lib/ (PDK, not committed) ;
//   link rv32i_defs.vh, mcu_memmap.vh, uart_defs.vh into this folder (read design has no include option)
// Library, flatten options and the pc constraint are the ones of ec/ch06_chip/rtl2syn.do.

set log file ./log/rtl2syn.log -replace

// Power pads (PADVDD ...) are not in the libraries: empty black boxes on both sides
set undefined cell black_box -noascend -both

read library -liberty -both \
	./lib/slow_vdd1v0_basicCells.lib \
	./lib/pads_SS_s1vg.lib

// Undriven RTL nets are 0, as Genus treats them
set undriven signal 0 -golden

read design -verilog2k -golden \
	../../rtl/ch06_uartip/rv32i_core.v \
	../../rtl/ch06_uartip/csr.v \
	../../rtl/ch06_uartip/control.v \
	../../rtl/ch06_uartip/regfile.v \
	../../rtl/ch06_uartip/imm_gen.v \
	../../rtl/ch06_uartip/alu.v \
	../../rtl/ch06_uartip/branch_cmp.v \
	../../rtl/ch06_uartip/lsu.v \
	../../rtl/ch06_uartip/bus_mux.v \
	../../rtl/ch06_uartip/apb_bridge.v \
	../../rtl/ch06_uartip/apb_gpio.v \
	../../rtl/ch06_uartip/apb_timer.v \
	../../rtl/ip_uart/uart_fifo.v \
	../../rtl/ip_uart/uart_baud.v \
	../../rtl/ip_uart/uart_tx.v \
	../../rtl/ip_uart/uart_rx.v \
	../../rtl/ip_uart/uart_regs.v \
	../../rtl/ip_uart/uart_top.v \
	../../rtl/ch06_uartip/rv32i_mcu.v \
	../../rtl/ch06_uartip/rv32i_chip.v

read design ../../syn/ch06_uartip/mapped/rv32i_chip_syn_final.v -verilog -revised

// Registers that synthesis made constant are not reported as unmapped (as in the Genus dofile)
set flatten model -seq_constant
set flatten model -seq_constant_x_to 0

// pc[1:0] is always 0 in the RTL (reset 0, trap / mret targets aligned, misaligned jump targets trap);
// Genus removed the two flip-flops, LEC cannot prove it through the register's own feedback.
// Reason and first failing run: ec/ch06_chip/rtl2syn.do, README
add instance constraints 0 /u_mcu/u_core/pc_reg[0] -golden
add instance constraints 0 /u_mcu/u_core/pc_reg[1] -golden

set system mode lec

report unmapped points

add compare points -all

compare

report verification
report statistics
