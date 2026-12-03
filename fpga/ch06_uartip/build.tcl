## Vivado non-project flow for the Core-5300 board: RV32I MCU with the UART IP (PL only)
## Batch (from the repository root, Windows cmd / PowerShell):
##   vivado -mode batch -source fpga/ch06_uartip/build.tcl
##   -> fpga/ch06_uartip/build/: core5300_top.bit, reports (utilization, timing), checkpoints
## Interactive: start vivado (Tcl console or GUI) in the repository root, then  source fpga/ch06_uartip/build.tcl
##   or paste one STEP block at a time (STEP 0 first). start_gui after STEP 2 shows the netlist.
## The program image is fw/blink/build/fpga_uartip/blink.hex (make -C fw/blink UART=ip TARGET=fpga, WSL rv32i);
## set HEX before STEP 0 to use another one.

## STEP 0. Paths and part
set ROOT  [file normalize [file join [file dirname [info script]] .. ..]]
if {[info script] eq ""} { set ROOT [pwd] }
set OUT   [file join $ROOT fpga ch06_uartip build]
set PART  xc7z010clg400-1
if {![info exists HEX]} { set HEX [file join $ROOT fw blink build fpga_uartip blink.hex] }
if {![file exists $HEX]} { error "program image not found: $HEX (make -C fw/blink UART=ip TARGET=fpga)" }
file mkdir $OUT
puts "ROOT $ROOT\nHEX  $HEX"

## STEP 1. Sources: MCU RTL (no pads: rv32i_chip.v is the ASIC chip top), UART IP, board top, pins
set RTL [file join $ROOT rtl ch06_uartip]
set UIP [file join $ROOT rtl ip_uart]
foreach f [glob [file join $RTL *.v]] {
    if {[file tail $f] ne "rv32i_chip.v"} { read_verilog $f }
}
foreach f {uart_fifo.v uart_baud.v uart_tx.v uart_rx.v uart_regs.v uart_top.v} { read_verilog [file join $UIP $f] }
read_verilog [file join $ROOT fpga ch06_uartip core5300_top.v]
read_xdc     [file join $ROOT fpga ch06_uartip core5300.xdc]

## STEP 2. Synthesis
synth_design -top core5300_top -part $PART -include_dirs [list $RTL $UIP] \
    -generic "IMEM_INIT=$HEX"
report_utilization -file [file join $OUT util_synth.rpt]
write_checkpoint -force [file join $OUT post_synth.dcp]

## STEP 3. Implementation
opt_design
place_design
route_design
report_utilization     -file [file join $OUT util_route.rpt]
report_timing_summary  -file [file join $OUT timing_route.rpt]
write_checkpoint -force [file join $OUT post_route.dcp]

## STEP 4. Bitstream and summary
write_bitstream -force [file join $OUT core5300_top.bit]
set wns [get_property SLACK [get_timing_paths -max_paths 1 -nworst 1 -setup]]
puts "SUMMARY WNS $wns ns (setup, worst clock group; MCU clock 25 MHz from the MMCM)"
puts "SUMMARY bitstream [file join $OUT core5300_top.bit]"
