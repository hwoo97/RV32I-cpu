# fpga/ch06_uartip — Core-5300 보드에 RV32I MCU 올리기 (1단계: PL 단독)

UART IP를 붙인 RV32I MCU(`rtl/ch06_uartip`의 `mcu_top`)를 Core-5300 보드(Zynq XC7Z010)의 PL(FPGA 영역)에 올린다. PS(ARM)는 쓰지 않는다. 보드 정보는 [02_setup/board](../../02_setup/board/README.md) 1절.

| 파일 | 내용 |
|------|------|
| `core5300_top.v` | 보드 최상위: 50 MHz → MMCM → **25 MHz** MCU 클럭, 전원 켤 때 리셋(MMCM 잠금 뒤 128클럭), GPIO ↔ LED·스위치·버튼 연결 |
| `core5300.xdc` | 핀 제약 (클럭 U18, LED 4, 슬라이드 스위치 4, 버튼 2, LVCMOS33) |
| `build.tcl` | Vivado 비프로젝트 흐름: 합성 → 구현 → 비트스트림 (`## STEP n.` 블록) |
| `board_tb.v`, `run_board_tb.py` | 보드 최상위 시뮬레이션 (시뮬레이션용 `blink.hex`로 LED가 0→7 세는지) |

## 연결
| MCU | 보드 | 비고 |
|------|------|------|
| `gpio_out[3:0]` | PL LED 0~3 (P15, P16, N20, P20) | GPIO 방향 비트가 1일 때만 켜짐 |
| `gpio_in[3:0]` | 슬라이드 스위치 SW 0~3 (W14, Y14, T16, U17) | MCU 안에서 2단 동기화. 내리면 0 (보드 확인) |
| `gpio_in[5:4]` | 버튼 PB 0~1 (V15, W15) | 누르면 1 (보드 확인 2026-12-03) |
| `uart_tx`, `uart_rx` | 연결 없음 | PL에 UART 핀이 없음 (PS UART만 USB로 연결) |
| 리셋 | 전원 켤 때 리셋만 | 처음에는 버튼 레벨을 몰라 리셋에 쓰지 않음. 다시 시작은 비트스트림 다시 쓰기 |

## 펌웨어 `fw/blink`
- MCU 클럭 25 MHz에 맞춰 `TARGET=fpga` 빌드는 `CPU_HZ=25000000`(blink Makefile)
- SW3 = 0: LED가 0.25초마다 2진수로 셈 (PB0을 누르고 있으면 4배 빠름)
- SW3 = 1: LED[2:0] = SW[2:0], LED3 = 버튼 하나라도 눌림 (입력 시험)
- 빌드 (WSL `rv32i`): `make -C fw/blink UART=ip TARGET=fpga` → `fw/blink/build/fpga_uartip/blink.hex` (보드용, 커밋 안 함), `make -C fw/blink UART=ip` → `fw/hex/uartip/blink.hex` (시뮬레이션용)

## 실행 (이 PC)
```
python sim/ch06_uartip/run_fw_tests.py        # 펌웨어 시뮬레이션 (hello, blink)
python fpga/ch06_uartip/run_board_tb.py        # 보드 최상위 시뮬레이션
vivado -mode batch -source fpga/ch06_uartip/build.tcl   # 저장소 루트에서, -> fpga/ch06_uartip/build/core5300_top.bit
```
- 대화형: 저장소 루트에서 Vivado를 띄우고 `source fpga/ch06_uartip/build.tcl` 또는 STEP 블록을 차례로 붙여 넣기
- 보드에 쓰기: Vivado Hardware Manager → Open Target → Program Device → `core5300_top.bit` (보드 JTAG USB 연결)

## Vivado GUI로 처음부터 (프로젝트 방식, 교재 1-3장 순서)
`build.tcl`과 같은 결과를 GUI에서 직접 만든다. 저장소 파일을 그대로 쓰므로 **"Copy sources into project"는 끈다**. 경로의 `<저장소>`는 이 저장소 폴더(예 `C:/Claude/rv32i-cpu`).

0. **프로그램 이미지 먼저** (WSL `rv32i`): `make -C fw/blink UART=ip TARGET=fpga` → `fw/blink/build/fpga_uartip/blink.hex`. 시뮬레이션용은 `make -C fw/blink UART=ip` → `fw/hex/uartip/blink.hex`
1. **Create Project**: 이름 `core5300_mcu`, 위치는 저장소 밖(예 `C:/vivado_work`), RTL Project, "Do not specify sources at this time" 체크
2. **Default Part**: `xc7z010clg400-1`
3. **Add Design Sources** (Add Files, 복사 끄기)
   - `<저장소>/rtl/ch06_uartip/` 안의 `.v` 전부 **단 `rv32i_chip.v`는 빼기** (ASIC 칩 최상위, PDK 패드 셀을 씀)
   - 같은 폴더의 `.vh` 2개 (`rv32i_defs.vh`, `mcu_memmap.vh`)
   - `<저장소>/rtl/ip_uart/`의 `.v` 6개와 `uart_defs.vh`
   - `<저장소>/fpga/ch06_uartip/core5300_top.v`
4. **Add Constraints**: `<저장소>/fpga/ch06_uartip/core5300.xdc`
5. **최상위 지정**: Sources 창에서 `core5300_top` 오른쪽 클릭 → Set as Top
6. **include 폴더**: Settings → General → Verilog options → Include Directories에 `<저장소>/rtl/ch06_uartip`, `<저장소>/rtl/ip_uart`
7. **프로그램 이미지**: Settings → General → Generics/Parameters에 `IMEM_INIT` = `"<저장소>/fw/blink/build/fpga_uartip/blink.hex"` (따옴표 포함, 슬래시 `/`)
8. **(선택) 시뮬레이션**: Add Simulation Sources → `fpga/ch06_uartip/board_tb.v`, Simulation Settings → Verilog options → Defines에 `BLINK_HEX="<저장소>/fw/hex/uartip/blink.hex"`, 최상위 `board_tb` → Run Behavioral Simulation → `run all` → Tcl 창에 `PASS: board_tb (LED counted 0..7)`. 이때 7번의 `IMEM_INIT`은 쓰이지 않음(테스트벤치가 지정)
9. **Run Synthesis → Run Implementation → Generate Bitstream**
10. **확인**: Open Implemented Design → Report Timing Summary(WNS 양수, 기대 +11.5 ns 안팎), Report Utilization(LUT 약 29 %)
11. **보드에 쓰기**: Open Hardware Manager → Open Target → Auto Connect → Program Device

| 막힐 때 | 원인 · 조치 |
|------|------|
| `cannot open include file mcu_memmap.vh` | 6번 include 폴더 누락 |
| `PAD...` 모듈을 찾을 수 없음 | 3번에서 `rv32i_chip.v`를 넣음 → 빼기 |
| LED가 전혀 안 켜짐 | 7번 경로 오류로 IMEM이 비어 있음 (합성 로그에서 `$readmemh` 경고 확인) |
| 타이밍 실패 | `core5300_top.v`의 MMCM(25 MHz)을 지우고 50 MHz를 바로 쓴 경우 (50 MHz는 −2.3 ns) |
| `[Place 30-99] IO Clock Placer failed` | 클럭 핀이 U18에 고정되지 않음: XDC가 프로젝트에 없거나 구현에서 빠짐, 최상위가 `core5300_top`이 아님. GUI 진행 중 사용자가 겪음 — 같은 때 최상위가 `mcu_top`으로 합성돼 XDC 포트를 못 찾은 메시지(아래 두 줄)가 남아 있어 그것이 원인이었던 것으로 추정 |
| `[Common 17-55] set_property expects at least one object`, `[Vivado 12-4739] set_false_path: No valid object(s)` (core5300.xdc) | 최상위가 `core5300_top`이 아닐 때 XDC 포트(`clk`, `led`, `sw`, `pb`)를 못 찾음 → Set as Top 뒤 Reset Runs, 다시 실행. 확인: Open Synthesized Design → I/O Ports에서 `clk` = U18 |
| `[Synth 8-6895]` incremental synthesis 체크포인트 부적합 (critical warning) | 이전 합성(`mcu_top.dcp`)을 증분 합성 기준으로 저장해 둔 것. 일반 합성으로 진행되어 결과 영향 없음. 없애려면 Settings → Synthesis → Incremental synthesis 끄기 |
| DRC `ZPS7-1` (PS7 cell must be used) | PS를 쓰지 않는 PL 단독 설계라 나오는 권고. 동작 영향 없음. 2단계(PS + AXI)에서 PS7을 넣으면 사라짐 |
| Methodology `SYNTH-5` 512개 (`mem_reg_0_255_N_N` is implemented as distributed LUT RAM) | 정보성. DMEM 16 KB(4,096워드 × 32비트)를 깊이 256 × 1비트 조각으로 나눠 LUT RAM으로 만든 것: 4,096 ÷ 256 = 16 × 32비트 = 512. 단일 사이클 CPU는 메모리를 같은 클럭에 읽어야 해서(비동기 읽기) 동기 읽기인 블록 RAM을 쓸 수 없음 → BRAM 0, LUTRAM 35 % |

## 결과 (이 PC, Vivado 2023.1)
| 날짜 | 항목 | 결과 |
|------|------|------|
| 2026-12-03 | 펌웨어 시뮬 (`run_fw_tests.py`) | hello · blink PASS |
| 2026-12-03 | 보드 최상위 시뮬 (`run_board_tb.py`) | PASS — LED가 0 → 7로 셈 (MMCM 포함, unisim 모델) |
| 2026-12-03 | 1차 구현 (MCU 50 MHz) | 비트스트림은 나왔지만 **setup WNS −2.333 ns** (2,543 끝점). 최악 경로 `pc_reg` → 레지스터 파일 LUT RAM, 데이터 경로 21.987 ns, 21단(배선 82 %). 단일 사이클이라 pc → IMEM → 레지스터 파일 → ALU → DMEM → 레지스터 파일이 한 클럭 |
| 2026-12-03 | 2차 구현 (MMCM 25 MHz) | **setup WNS +11.544 ns, hold WHS +0.085 ns, 위반 0**, 오류·심각 경고 0. LUT 5,122 / 17,600 (29.1 %, 그중 LUT RAM 2,106 = IMEM·DMEM·레지스터 파일), FF 585, BRAM 0, IO 11. 비트스트림 `build/core5300_top.bit` |
| 2026-12-03 | GUI 프로젝트 (사용자 직접, 교재 순서) | 스크립트와 같은 결과: WNS +11.544 / WHS +0.085 ns, 실패 끝점 0 / 22,907, LUT 5,122 (29 %), FF 585, LUTRAM 35 %, MMCM 50 %, 전력 0.218 W(추정). 합성 1분 27초, 구현 1분 38초. 경고: Synth 8-6895(증분 합성), DRC ZPS7-1, Methodology 512 — 아래 표 |
| 2026-12-03 | **보드 동작 (사용자 확인)** | **PASS** — SW4(설계 SW3)를 내리면 LED가 2진수로 셈, SW1~3(설계 SW0~2)이 LED1~3을 켜고 끔, PB1(설계 PB0)을 누르면 4배 빠르게 셈. 보드 표기는 1부터, 설계 이름은 0부터 |

- 25 MHz에서 setup 여유 11.5 ns → 이 구조의 한계는 약 35 MHz로 추정 (40 − 11.5 = 28.5 ns 경로, 다른 경로라 정확한 값은 아님)
- 메모리를 블록 RAM으로 바꾸려면 읽기가 동기식이어야 함 → 단일 사이클 구조에서는 LUT RAM 유지 (7장 멀티사이클에서 다시 검토)
