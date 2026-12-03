/* UART driver (polling). Two register maps (fw/common/mcu.h):
   - default: the simple MCU UART (1-byte buffer, BAUDDIV = clocks per bit - 1), ch14a / ch06_exception
   - UART_IP: the UART IP (rtl/ip_uart, FIFO 16, BAUD: bit = 16 x (BAUD + 1) clocks), ch06_uartip
   The functions keep the same meaning for both: uart_init(divider), putc waits for room,
   getc returns -1 when nothing was received, flush waits until the last bit has left the pin. */
#include "fwlib.h"

#ifdef UART_IP
void uart_init(uint32_t bauddiv)
{
    uart_flush();
    UART_CTRL = UART_CTRL_8N1 | UART_CTRL_TXFLUSH | UART_CTRL_RXFLUSH;   /* empty both FIFOs, 8N1 */
    UART_BAUD = bauddiv;
    UART_ISR = UART_ISR_STICKY;           /* clear old sticky flags (W1C) */
}

void uart_putc(char c)
{
    while (UART_STATUS & UART_TX_FULL)
        ;
    UART_TXDATA = (uint8_t)c;
}

void uart_puts(const char *s)
{
    while (*s)
        uart_putc(*s++);
}

int uart_getc(void)
{
    uint32_t v = UART_RXDATA;             /* takes the oldest byte out of the RX FIFO */
    if (v & UART_RXDATA_EMPTY)
        return -1;
    return (int)(v & 0xFF);
}

void uart_flush(void)
{
    while ((UART_STATUS & (UART_TX_EMPTY | UART_TX_BUSY)) != UART_TX_EMPTY)
        ;
}
#else

void uart_init(uint32_t bauddiv)
{
    uart_flush();
    UART_BAUDDIV = bauddiv;
    (void)UART_STATUS;                    /* clear old RX_OVERRUN / RX_FRAME */
}

void uart_putc(char c)
{
    while (UART_STATUS & UART_TX_FULL)
        ;
    UART_TXDATA = (uint8_t)c;
}

void uart_puts(const char *s)
{
    while (*s)
        uart_putc(*s++);
}

int uart_getc(void)
{
    if (!(UART_STATUS & UART_RX_VALID))
        return -1;
    return (int)(UART_RXDATA & 0xFF);
}

void uart_flush(void)
{
    while (!(UART_STATUS & UART_TX_IDLE))
        ;
}
#endif
