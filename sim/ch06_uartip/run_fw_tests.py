"""Runs C firmware built for the UART IP (make UART=ip -> fw/hex/uartip/*.hex) on the ch06_uartip mcu_top
with the UART decoder of sim/ch06_exception/fw_exc_tb.v (16 clocks per bit unit) (xsim on this PC).

    python sim/ch06_uartip/run_fw_tests.py            # all programs in fw/hex/uartip
    python sim/ch06_uartip/run_fw_tests.py hello      # only the named ones
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UART_IP = [os.path.join(ROOT, "rtl", "ip_uart", f) for f in
           ("uart_fifo.v", "uart_baud.v", "uart_tx.v", "uart_rx.v", "uart_regs.v", "uart_top.v")]
env = dict(os.environ)
env.update(
    RTL_DIR=os.path.join(ROOT, "rtl", "ch06_uartip"),
    TB_FILE=os.path.join(ROOT, "sim", "ch06_exception", "fw_exc_tb.v"),
    TB_TOP="fw_exc_tb",
    EXTRA_SRC=" ".join(UART_IP + [os.path.join(ROOT, "sim", "ch14a_mcu", "tohost_mon.v")]),
    HEX_DIR=os.path.join(ROOT, "fw", "hex", "uartip"),
    PLUSARGS="UART_OVS=16",
)
sys.exit(subprocess.run([sys.executable, os.path.join(ROOT, "sim", "run_riscv_tests.py")] + sys.argv[1:], env=env).returncode)
