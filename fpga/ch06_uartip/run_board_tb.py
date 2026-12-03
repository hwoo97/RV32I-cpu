"""xsim run of fpga/ch06_uartip/board_tb.v (board top + MCU RTL + UART IP + fw/hex/uartip/blink.hex)."""
import glob, os, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VIV = os.environ.get("VIVADO_BIN", r"C:\Xilinx\Vivado\2023.1\bin")
B = os.path.join(ROOT, "sim", "build", "board_tb")
os.makedirs(B, exist_ok=True)
rtl = [f for f in glob.glob(os.path.join(ROOT, "rtl", "ch06_uartip", "*.v")) if not f.endswith("rv32i_chip.v")]
uip = [os.path.join(ROOT, "rtl", "ip_uart", f) for f in
       ("uart_fifo.v", "uart_baud.v", "uart_tx.v", "uart_rx.v", "uart_regs.v", "uart_top.v")]
top = [os.path.join(ROOT, "fpga", "ch06_uartip", f) for f in ("core5300_top.v", "board_tb.v")]
hexf = os.path.join(ROOT, "fw", "hex", "uartip", "blink.hex").replace("\\", "/")
t = lambda n: os.path.join(VIV, n + ".bat")
open(os.path.join(B, "board_tb_hex.vh"), "w").write('`define BLINK_HEX "%s"' % hexf + chr(10))
cmds = [[t("xvlog"), "-i", B, "-i", os.path.join(ROOT, "rtl", "ch06_uartip"),
         "-i", os.path.join(ROOT, "rtl", "ip_uart")] + rtl + uip + top,
        [t("xvlog"), os.path.join(os.path.dirname(VIV), "data", "verilog", "src", "glbl.v")],
        [t("xelab"), "-debug", "off", "-L", "unisims_ver", "board_tb", "glbl", "-s", "board_tb_sim"],
        [t("xsim"), "board_tb_sim", "-R"]]
for c in cmds:
    r = subprocess.run(c, cwd=B, capture_output=True, text=True)
    if r.returncode or "ERROR" in r.stdout:
        print(r.stdout[-3000:], r.stderr[-1000:]); sys.exit("FAIL: " + os.path.basename(c[0]))
out = [l for l in r.stdout.splitlines() if l.startswith(("t=", "PASS", "FAIL"))]
print("\n".join(out))
sys.exit(0 if any(l.startswith("PASS") for l in out) else 1)
