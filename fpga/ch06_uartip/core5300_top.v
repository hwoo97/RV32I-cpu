`timescale 1ns/1ps

// Core-5300 board top for the RV32I MCU with the UART IP (rtl/ch06_uartip mcu_top), PL only (no PS)
//  - clk   : PL clock 50 MHz (pin U18) -> MMCM -> 25 MHz MCU clock. The single-cycle path (pc -> IMEM
//            -> register file -> ALU -> DMEM -> register file) is about 22 ns with LUT RAM memories, so
//            50 MHz does not meet timing (first build: WNS -2.333 ns); the firmware uses CPU_HZ = 25 MHz
//  - reset : power-on reset only (the MCU starts 128 clocks after the MMCM locks; program the board
//            again to restart). The buttons are left to the firmware, so a wrong button level
//            (not checked on the board yet) cannot hold the MCU in reset.
//  - GPIO  : gpio_out[3:0] -> LED 0..3 (when the GPIO direction bit is 1), gpio_in[3:0] <- SW 0..3,
//            gpio_in[5:4] <- PB 0..1, the other inputs 0. The MCU synchronizes the inputs (2 FF).
//  - UART  : the board has no PL UART pin; uart_tx is not connected, uart_rx is held at 1 (idle)
//  - IMEM_INIT: program image (fw/blink, make UART=ip TARGET=fpga) loaded at configuration
module core5300_top #(
    parameter IMEM_INIT = ""
) (
    input        clk,
    input  [3:0] sw,
    input  [1:0] pb,
    output [3:0] led
);
    // -- 50 MHz -> 25 MHz: VCO 50 x 20 = 1000 MHz, / 40 --
    wire clk_fb, clk_mmcm, locked, mclk;
    MMCME2_BASE #(
        .CLKIN1_PERIOD    (20.0),
        .CLKFBOUT_MULT_F  (20.0),
        .DIVCLK_DIVIDE    (1),
        .CLKOUT0_DIVIDE_F (40.0)
    ) u_mmcm (
        .CLKIN1 (clk), .CLKFBIN (clk_fb), .CLKFBOUT (clk_fb), .CLKOUT0 (clk_mmcm),
        .LOCKED (locked), .PWRDWN (1'b0), .RST (1'b0),
        .CLKFBOUTB (), .CLKOUT0B (), .CLKOUT1 (), .CLKOUT1B (), .CLKOUT2 (), .CLKOUT2B (),
        .CLKOUT3 (), .CLKOUT3B (), .CLKOUT4 (), .CLKOUT5 (), .CLKOUT6 ()
    );
    BUFG u_bufg (.I(clk_mmcm), .O(mclk));

    // -- power-on reset: counts 128 MCU clocks after the MMCM locks, then releases rst_n --
    reg [7:0] por = 8'd0;
    always @(posedge mclk or negedge locked)
        if (!locked)      por <= 8'd0;
        else if (!por[7]) por <= por + 8'd1;
    wire rst_n = por[7];

    wire [15:0] gpio_out, gpio_oe;
    wire        uart_tx, timer_irq, trap, irq_taken, bus_err;
    wire [31:0] dbg_pc;

    mcu_top #(.IMEM_INIT(IMEM_INIT)) u_mcu_top (
        .clk       (mclk),
        .rst_n     (rst_n),
        .gpio_in   ({10'd0, pb, sw}),
        .gpio_out  (gpio_out),
        .gpio_oe   (gpio_oe),
        .uart_rx   (1'b1),
        .uart_tx   (uart_tx),
        .ext_irq   (1'b0),
        .timer_irq (timer_irq),
        .dbg_pc    (dbg_pc),
        .trap      (trap),
        .irq_taken (irq_taken),
        .bus_err   (bus_err)
    );

    assign led = gpio_out[3:0] & gpio_oe[3:0];
endmodule
