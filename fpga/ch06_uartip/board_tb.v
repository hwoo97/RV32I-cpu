`timescale 1ns/1ps
// BLINK_HEX: program image path. run_board_tb.py writes board_tb_hex.vh; in the Vivado GUI set it as a
// Verilog define of the simulation set instead (BLINK_HEX="C:/.../fw/hex/uartip/blink.hex")
`ifndef BLINK_HEX
`include "board_tb_hex.vh"
`endif
// Simulation of core5300_top with the simulation build of fw/blink (fw/hex/uartip/blink.hex):
// switches 0 -> the LEDs must count 0, 1, 2, ... (8 steps of 200 clocks in the SIM build).
// Checks the power-on reset, the GPIO -> LED wiring and the program image parameter.
//   python fpga/ch06_uartip/run_board_tb.py
module board_tb;
    reg clk = 0;
    always #10 clk = ~clk;                       // 50 MHz
    wire [3:0] led;
    core5300_top #(.IMEM_INIT(`BLINK_HEX)) dut (.clk(clk), .sw(4'b0000), .pb(2'b00), .led(led));

    integer i, seen = 0;
    reg [3:0] last = 4'hx;
    initial begin
        for (i = 0; i < 120000; i = i + 1) begin           // 50 MHz board clock, MCU at 25 MHz
            @(posedge clk);
            if (led !== last) begin
                $display("t=cycle %0d led=%h", i, led);
                if (led === seen[3:0]) seen = seen + 1;
                last = led;
            end
        end
        if (seen >= 8) $display("PASS: board_tb (LED counted 0..%0d)", seen - 1);
        else           $display("FAIL: board_tb (LED counted only to %0d)", seen - 1);
        $finish;
    end
endmodule
