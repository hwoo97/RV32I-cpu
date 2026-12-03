# blink - LEDs and switches of the Core-5300 board on the MCU with the UART IP (see main.c)
#   make UART=ip               simulation build -> ../hex/uartip/blink.hex (8 steps, then PASS)
#   make UART=ip TARGET=fpga   board build      -> build/fpga_uartip/blink.hex (runs forever)
# the board top runs the MCU at 25 MHz (MMCM, fpga/ch06_uartip/core5300_top.v)
ifeq ($(TARGET),fpga)
  EXTRA_CFLAGS += -DCPU_HZ=25000000u
endif
PROG := blink
SRCS := main.c
include ../common/common.mk
