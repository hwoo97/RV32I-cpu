# RV32I MCU chip with the UART IP - post-layout gate simulation, fast corner (FUNC_FF_BEST, min delays).
# Lab style (same form as run_pre.tcl / the lab run_post_min.tcl). Run from this folder (sim/ch06_uartip)
# in csh after the chip PnR (pnr/ch06_uartip, all.tcl) and the Tempus STA (tempus.tcl writes the SDF):
#   source run_post_min.tcl
#
# - copies the PnR netlist and the Tempus fast SDF into this folder (not committed)
# - +define+GATE_SDF : chip_tb calls $sdf_annotate(<file>, dut, ..., "MINIMUM")
#                    because of +define+GATE_SDF_MIN
# - -neg_tchk        : keep negative setup / hold values from the SDF
# - +PERIOD_PS=13000 : the 13 ns target clock of the PnR
# - +CLK_DELAY_PS=13000 : the first clock edge comes one period later, after the logic has settled
#   from time 0 (first slow run: 2 hold violations at 7 ns, in reset, at the very first edge)
# - memories (mcu_imem / mcu_dmem) stay behavioral models outside the chip, as in the RTL run
# - the cell and pad models are the slow library Verilog; the delays come from the SDF
# - the PnR netlist has no power pads (all.tcl saveNetlist -excludeCellInst); pad_power.v is harmless
# - check: PASS line (same cycles as the RTL run), no "Timing violation" lines, sdf_post_bst.log has no *E,
#   xmelab SDF statistics "Annotated" close to 100 % and no SDFINF warnings
# - GPDK045 folder: one variable (csh syntax). In bash, use  GPDK045=/GPDK045  instead
# - -gui opens SimVision (type 'run'); delete the -gui line for a batch run

set GPDK045 = /GPDK045
set HEX = ./tests/hex/uart_irq.hex

cp ../../pnr/ch06_uartip/rv32i_chip_pnr.v ./
cp ../../pnr/ch06_uartip/rv32i_chip_sta_fast.sdf ./

xrun -64bit \
     -timescale 1ns/1ps \
     +max_err_count+50 \
     +define+GATE_SDF=\"rv32i_chip_sta_fast.sdf\" \
     +define+GATE_SDF_MIN \
     -neg_tchk \
     -access +rwc \
     -gui \
     -incdir ../../rtl/ch06_uartip \
     -incdir ../ch14a_mcu \
     ./rv32i_chip_pnr.v \
     ../../rtl/ch06_uartip/mcu_imem.v \
     ../../rtl/ch06_uartip/mcu_dmem.v \
     $GPDK045/digital/gsclib045_all_v4.4/gsclib045/verilog/slow_vdd1v0_basicCells.v \
     $GPDK045/digital/giolib045_v3.5/vlog/pads_SS_s1vg.v \
     ../ch06_exception/pad_power.v \
     ../ch14a_mcu/tohost_mon.v \
     ../ch06_exception/chip_tb.v \
     -top chip_tb \
     +HEX=$HEX \
     +PERIOD_PS=13000 \
     +CLK_DELAY_PS=13000 \
     +MAXCYC=400000 \
     -l post_sim_min.log

# the testbench always writes sdf_annotate.log: keep one log per corner
mv sdf_annotate.log sdf_post_bst.log
