/* blink - first program for the FPGA board (Core-5300, fpga/ch06_uartip)
   GPIO wiring of the board top (fpga/ch06_uartip/core5300_top.v):
     gpio_out[3:0] -> PL LED 0..3, gpio_in[3:0] <- slide switches SW 0..3, gpio_in[5:4] <- buttons PB 0..1
   Behavior:
     SW3 = 0 : the LEDs count in binary, one step every 0.25 s (PB0 held: 4 times faster)
     SW3 = 1 : LED[2:0] = SW[2:0], LED3 = a button is pressed (input test)
   The board has no PL UART pin, so printf output is not visible on the board (it still runs through
   the UART IP). The simulation build (-DSIM) uses short steps, prints each step and returns 0 after
   8 steps; the testbench (sim/ch06_exception/fw_exc_tb.v) loops gpio_in = {gpio_out[7:0], 8'hC3}. */
#include "fwlib.h"

#ifdef SIM
#define STEP_CYCLES 200u
#define RUN_STEPS   8u
#else
#define STEP_CYCLES (CPU_HZ / 4u)
#endif

int main(void)
{
    uint32_t n = 0;

    timer_init();
    uart_init(UART_BAUDDIV_INIT);
    GPIO_DIR = 0x000Fu;                   /* LED 0..3 outputs, the rest inputs */
    printf("blink: RV32I MCU with UART IP\n");

    for (;;) {
        uint32_t in = GPIO_DATA_IN;
        uint32_t sw = in & 0xFu;
        uint32_t pb = (in >> 4) & 0x3u;
        uint32_t out = (sw & 0x8u) ? ((sw & 0x7u) | (pb ? 0x8u : 0u)) : (n & 0xFu);

        GPIO_DATA_OUT = out;
        delay_cycles((pb & 1u) ? STEP_CYCLES / 4u : STEP_CYCLES);
        n++;
#ifdef SIM
        printf("step %u led %x\n", (unsigned)n, (unsigned)out);
        if (n == RUN_STEPS)
            return 0;
#endif
    }
}
