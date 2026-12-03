/* Peripheral registers of the stage 4 MCU (03_chapters/ch14a_mcu/design.md sec. 5)
   Base addresses come from memmap.h (generated from memmap.txt).
   All peripheral registers are 32-bit and must be accessed as words (lw/sw):
   a byte or halfword store to the APB window is an error (bus_err) and does nothing. */
#ifndef MCU_H
#define MCU_H

#include <stdint.h>
#include "memmap.h"

#define REG32(addr)        (*(volatile uint32_t *)(addr))

/* GPIO (0x4000_0000) */
#define GPIO_DATA_OUT      REG32(GPIO_BASE + 0x00)   /* R/W output value */
#define GPIO_DATA_IN       REG32(GPIO_BASE + 0x04)   /* R   input pins (synchronized) */
#define GPIO_DIR           REG32(GPIO_BASE + 0x08)   /* R/W 1 = output */

/* TIMER (0x4000_1000) */
#define TIMER_CTRL         REG32(TIMER_BASE + 0x00)
#define TIMER_COUNT        REG32(TIMER_BASE + 0x04)
#define TIMER_CMP          REG32(TIMER_BASE + 0x08)
#define TIMER_STATUS       REG32(TIMER_BASE + 0x0C)  /* W1C */
#define TIMER_CTRL_EN      (1u << 0)
#define TIMER_CTRL_AUTO    (1u << 1)
#define TIMER_CTRL_IE      (1u << 2)
#define TIMER_STATUS_MATCH (1u << 0)

#ifdef UART_IP
/* UART IP (rtl/ip_uart, 03_chapters/ip_uart/design.md sec. 3) at 0x4000_2000 - chips of ch06_uartip.
   Build with UART=ip (common.mk). Bit time = 16 x (BAUD + 1) clocks. */
#define UART_TXDATA        REG32(UART_BASE + 0x00)   /* W  byte -> TX FIFO */
#define UART_RXDATA        REG32(UART_BASE + 0x04)   /* R  [7:0] data, [8] PERR, [9] FERR, [31] RX FIFO empty */
#define UART_STATUS        REG32(UART_BASE + 0x08)   /* R  bits below, [12:8] TX count, [20:16] RX count */
#define UART_CTRL          REG32(UART_BASE + 0x0C)   /* R/W bits below */
#define UART_BAUD          REG32(UART_BASE + 0x10)   /* R/W divider: bit = 16 x (BAUD + 1) clocks */
#define UART_FIFO_THR      REG32(UART_BASE + 0x14)
#define UART_IER           REG32(UART_BASE + 0x18)
#define UART_ISR           REG32(UART_BASE + 0x1C)   /* level bits + sticky bits (W1C) */
#define UART_TX_FULL       (1u << 0)
#define UART_TX_EMPTY      (1u << 1)
#define UART_RX_FULL       (1u << 2)
#define UART_RX_EMPTY      (1u << 3)
#define UART_TX_BUSY       (1u << 4)
#define UART_RXDATA_EMPTY  (1u << 31)
#define UART_CTRL_8N1      0x0Fu                     /* TX_EN, RX_EN, 8 data bits, no parity, 1 stop */
#define UART_CTRL_TXFLUSH  (1u << 8)
#define UART_CTRL_RXFLUSH  (1u << 9)
#define UART_ISR_STICKY    0xF0u                     /* RXOVR, PERR, FERR, TXOVR */
#else
/* UART (0x4000_2000), 8N1 */
#define UART_TXDATA        REG32(UART_BASE + 0x00)   /* W */
#define UART_RXDATA        REG32(UART_BASE + 0x04)   /* R, clears RX_VALID */
#define UART_STATUS        REG32(UART_BASE + 0x08)   /* R, clears RX_OVERRUN and RX_FRAME */
#define UART_BAUDDIV       REG32(UART_BASE + 0x0C)   /* R/W clocks per bit - 1 */
#define UART_TX_FULL       (1u << 0)
#define UART_RX_VALID      (1u << 1)
#define UART_RX_OVERRUN    (1u << 2)
#define UART_TX_IDLE       (1u << 3)
#define UART_RX_FRAME      (1u << 4)
#endif

/* TOHOST words at the end of DMEM (0x1000_3FF0): plain RAM; the simulation testbench watches stores to them */
#define TOHOST_FINISH      REG32(TOHOST_BASE + 0x00) /* 1 = PASS, (n << 1) | 1 = FAIL n */
#define TOHOST_PUTC        REG32(TOHOST_BASE + 0x04) /* low byte printed on the simulator console */

/* Clock and baud rate. The board clock is 50 MHz (to be confirmed with the board data).
   Simulation builds (-DSIM) use a short bit time so that printf output is fast to simulate. */
#ifndef CPU_HZ
#define CPU_HZ             50000000u
#endif
#ifndef UART_BAUDDIV_INIT
#ifdef UART_IP
#define UART_BAUDDIV_INIT  ((CPU_HZ / 16u + 57600u) / 115200u - 1u)   /* 50 MHz: 26 (+0.47 %), 25 MHz: 13 */
#else
#define UART_BAUDDIV_INIT  ((CPU_HZ + 57600u) / 115200u - 1u)         /* 50 MHz: 433 */
#endif
#endif

#endif
