# ec/ch06_uartip — UART IP를 붙인 RV32I MCU 칩 등가성 검사 (Conformal LEC, 실습 방식)

| 비교 | golden (기준) | revised (비교 대상) | 스크립트 |
|------|------|------|------|
| RTL ↔ 합성 | `rtl/ch06_uartip` 14개 + `rtl/ip_uart` 6개 (Genus가 읽은 목록) | `syn/ch06_uartip/mapped/rv32i_chip_syn_final.v` | [script_rtl2syn.do](script_rtl2syn.do) |
| 합성 ↔ PnR | 위 합성 넷리스트 | `pnr/ch06_uartip/rv32i_chip_pnr.v` (계층, 전원 패드 제외) | [script_syn2pnr.do](script_syn2pnr.do) |

- 실습 LEC 스크립트와 같은 명령 순서입니다. 라이브러리 종류, flatten 옵션, `pc[1:0]` = 0 제약과 그 이유는 [ec/ch06_chip](../ch06_chip/README.md)과 같습니다.
- 확장자를 `.do`로 둔 이유: UART IP에서 `.tcl`로 실행했을 때 LEC가 Tcl 모드(`TCL_SETUP>`)로 떠서 `set log file`에서 멈췄습니다.
- 라이브러리: rtl2syn은 Genus가 쓴 Liberty(`.lib`), syn2pnr은 Verilog 시뮬레이션 모델입니다. PDK 파일은 저장소에 넣지 않고 실행 폴더의 `lib/`에 링크합니다.

## 실행 순서
1. **학교 서버에서 묶기** (저장소 루트)
   ```
   tar czf ~/lec_mcu_uartip.tar.gz ec/ch06_uartip rtl/ch06_uartip rtl/ip_uart sim/ch06_exception/pad_power.v syn/ch06_uartip/mapped/rv32i_chip_syn_final.v pnr/ch06_uartip/rv32i_chip_pnr.v
   ```
2. **LEC 서버에서 풀기** (`$GPDK045` = GPDK045 폴더)
   ```
   mkdir ~/mcu_lec ; cd ~/mcu_lec ; tar xzf ~/lec_mcu_uartip.tar.gz
   cd ec/ch06_uartip ; mkdir log lib
   ln -s ../../rtl/ch06_uartip/rv32i_defs.vh ../../rtl/ch06_uartip/mcu_memmap.vh ../../rtl/ip_uart/uart_defs.vh .
   cd lib
   ln -s $GPDK045/digital/gsclib045_all_v4.4/gsclib045/timing/slow_vdd1v0_basicCells.lib .
   ln -s $GPDK045/digital/giolib045_v3.5/timing/pads_SS_s1vg.lib .
   ln -s $GPDK045/digital/gsclib045_all_v4.4/gsclib045/verilog/slow_vdd1v0_basicCells.v .
   ln -s $GPDK045/digital/giolib045_v3.5/vlog/pads_SS_s1vg.v .
   ln -s ../../../sim/ch06_exception/pad_power.v .
   cd ..
   ```
3. **실행**: `lec -xl -dofile script_rtl2syn.do`, 닫은 뒤 `lec -xl -dofile script_syn2pnr.do`. Tcl 모드로 뜨면 `vpxmode`를 입력하고 줄을 붙여 넣습니다.

## 확인할 것
- `read design`에 `Error`가 없고 top이 `rv32i_chip`
- rtl2syn unmapped: 합성이 지운 레지스터(unreachable)와 전원 패드 블랙박스만
- syn2pnr unmapped: 없음(실행 결과). 있다면 전원 패드 블랙박스만
- `compare`: Non-equivalent 0, Abort 0

## 결과
| 날짜 | 비교 | 결과 | 비고 |
|------|------|------|------|
| 2026-12-01 | rtl2syn | **PASS** — Equivalent PO 81·DFF 1,877 = 1,958 | unmapped: golden DFF 2(unreachable, `pc[1:0]`로 보임, 이름 미확인), 양쪽 블랙박스 16(unreachable, 전원 패드 4종 × 4와 같은 수). Verification Report 1번 1(`Floating signals tied to Z: no`, `set undriven signal 0` 설정으로 보임), 5번 1(Liberty에 없는 전원 패드 블랙박스로 보임), 2·3·4번 0 |
| 2026-12-01 | syn2pnr | **PASS** — Equivalent PO 81·DFF 1,877 = 1,958 | 매핑 PI 132·PO 81·DFF 1,877·Z 32 양쪽 같음, unmapped 없음, Verification Report 1~5번 0 |
| 2026-12-08 | syn2pnr (OCV hold 수정 뒤) | **PASS** — Equivalent PO 81·DFF 1,877 = 1,958 | `ocv_hold_fix.tcl` 넷리스트(지연·버퍼 셀 +530). 매핑 PI 132·PO 81·DFF 1,877·Z 32 양쪽 같음, unmapped 없음, Verification Report 1~5번 0 |

- rtl2syn의 PASS는 `pc[1:0]` = 0 제약을 전제로 합니다(근거는 [ec/ch06_chip](../ch06_chip/README.md)).
