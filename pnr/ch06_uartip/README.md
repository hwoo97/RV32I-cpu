# pnr/ch06_uartip — UART IP를 붙인 RV32I MCU 칩 PnR (실습 방식)

[03_chapters/ch06_uartip](../../03_chapters/ch06_uartip/design.md) 칩(`rv32i_chip`, IO 패드 197개)을 실습 Innovus `all.tcl` 형식으로 배치·배선합니다. 프로젝트 방식 흐름 [pnr/ch06_chip](../ch06_chip/README.md)(STEP 스크립트, UART IP 없는 칩)에서 찾은 해결책을 실습 형식 안에 옮겼고, UART IP 블록 흐름 [pnr/ip_uart](../ip_uart/README.md)처럼 포트폴리오용 리포트를 더했습니다.

| 파일 | 내용 |
|------|------|
| `all.tcl` | InitDesign → PowerPlan → Placement → CTS → Route → Power → Chip Finish → Write Out |
| `rv32i_chip.mmmc.view` | 실습 mmmc와 같은 BEST/WORST RC(단 `-cap_table` 뺌, 45 nm QRC tech 파일만), FF/SS 라이브러리 + 패드 라이브러리. 제약 모드 2개(`FUNC_S`, `FUNC_F`, 같은 SDC) |
| `rv32i_chip_func.sdc` | 13 ns 목표. 합성 SDC와 주기만 다름(가상 클럭 `vclk`, 메모리 핀 예산 같음) |
| `tempus.tcl` | 사인오프 STA(`RouteDesign_for_ECO`, single). Practice 0 사용, 1·2는 위반이 있을 때의 ECO 틀, 3은 OCV + 5 % 디레이트 검사 (2026-12-04) |
| `ocv_hold_fix.tcl` | OCV 5 % 디레이트에서 나온 hold 위반 22개를 Innovus `optDesign -postRoute -hold`로 수정 → 검사 → Filler → 출력(같은 이름) |
| `rv32i_chip.io` | 패드 순서. `pnr/ch06_chip/rv32i_chip.io`와 같음(칩 핀이 바뀌지 않음) |

## 실습 all.tcl과 다른 점
| 구역 | 실습 (cmsdk_mcu) | 이 칩 | 이유 |
|------|------|------|------|
| Init | — | 이중 높이 셀(`CoreSiteDouble`) dont_use | 행이 `CoreSite`뿐이라 checkPlace TechSite 위반 95개가 났던 것 |
| Floorplan | 코어 이용률 0.7, 여백 1200 | 다이 3705 µm(19 µm 배수: 배치 격자 0.2·0.19와 정수 µm), 코어 약 1400 µm(가운데) | 패드 197개로 다이가 정해짐. 코어가 패드에서 멀면 입력 패드 넷 max_tran 위반 |
| 패드 배치 | `placeInstance padNN x y`(전원 패드)를 손으로 | 변마다 모든 패드를 IO 파일 순서로 코너 사이에 고르게, 코너에서 **정수 µm** 위치에 다시 놓음(전원 패드 포함). `addIoFiller` 뒤 `ring_gaps`로 링 틈 수 출력 | AREAIO 전원 패드가 코어 안에 놓이는 문제. IO 파일 기본 배치는 좌표 끝수(예 .505)로 패드 사이 틈이 0.3 µm 정도 남아 가장 좁은 필러(1 µm)로 못 메움 |
| PowerPlan | 안쪽 링, 스트라이프, 바깥 링, 패드 연결, 링 사이 스트라이프 | 같은 순서 + 단계마다 전원 검사(`reports/03_pgcheck.txt`), 마지막 `editTrim` | 스트라이프 끝 76개 dangling을 정리 |
| Placement | — | `addTieHiLo` | 합성에서 TIE 셀을 쓰지 않음 |
| CTS | 목표 스큐 0.01 | 강한 클럭 셀, trunk Metal7-8, `update_io_latency false`, 목표 스큐 0.05, 가상 클럭 지연 = 측정한 삽입 지연 | 기본값 실행에서 hold −1.134 ns(2,216 경로) |
| Route 뒤 최적화 | bcwc로 setup·hold | OCV 유지 + setup 목표 여유 0.05 | hold 수정·Filler가 0 여유 setup을 먹었던 것(−0.012) |
| RC 코너 | cap table `cln28hpl_...capTbl` + QRC tech | QRC tech 파일만 | 실습 cap table은 머리말의 공정 이름이 28 nm이고 층별 최소 폭이 gpdk045 tech LEF와 다름(2026-11-30 확인). 첫 실행 CTS 뒤 패드-코어 넷(약 0.9 mm) max_tran 97넷(최대 1.154 ns, 한계 0.28), IO setup -0.818 ns |
| 출력 | `saveNetlist -flat` | 계층 넷리스트 | SDF 이름과 계층이 맞아야 함(UART IP에서 확인) |
| 포트폴리오 | — | 셀 개수 `reports/cell_count.txt`, 배선 직후 OCV 타이밍, hold 수정 전·후, Filler 뒤 최종, `RouteDesign_for_ECO`(single) | FE·BE 포트폴리오 항목 |

## 실행 (학교 서버, 합성 뒤 이 폴더에서)
```
cd pnr/ch06_uartip
innovus
```
Innovus 프롬프트에서 `source all.tcl`(전체) 또는 구역별로 붙여 넣습니다. 중간 저장(`InitDesign`, `PowerPlan`, `PlaceOpt`, `PostCTSopt`, `RouteDesign`, `RouteDesign_for_ECO`, `ChipFinish`)에서 `restoreDesign <이름>.dat rv32i_chip`으로 다시 시작합니다. 다시 시작할 때는 파일 위쪽의 `proc`들과 `set GPDK045 /GPDK045`를 먼저 붙여 넣고, CTS부터라면 `set DOUBLE_CELLS [dont_use_double_height]`도 실행합니다.

## 확인할 것
| 단계 | 볼 것 |
|------|------|
| Floorplan | 로그 `side <변>: N pads ... gap about ...`(4줄), `pads placed again: 197`, `core box = 1150 1150 2550 2550`, `IO ring gaps: 0` |
| PowerPlan | `reports/03_pgcheck.txt` 단계마다 opens 없음·DRC 0 |
| CTS | 로그 `vclk latency (FUNC_S / FUNC_F)`, `reports/clock/skew_groups.rpt` |
| 각 timeDesign | `reports/timing/<단계>/` setup·hold WNS ≥ 0 |
| Chip Finish | verify_drc 0, verifyConnectivity(신호 넷 0, IO 링 항목은 예전 칩과 같은 종류만), checkPlace 위반 0 |
| Write Out | `rv32i_chip_pnr.v`, `rv32i_chip_slow.sdf`, `rv32i_chip_fast.sdf` |

- 서버 실행(2026-11-27): DRC 0, 최종 setup +0.038, hold +0.021. 단계별 결과는 [design.md](../../03_chapters/ch06_uartip/design.md) "PnR 결과"
- Tempus(`tempus.tcl`, 2026-12-01): 위반 0 → ECO 없음. setup +0.038, hold +0.021, removal +0.030. 결과는 design.md "Tempus STA 결과"

## OCV 사인오프와 hold 수정 (2026-12-04)
Tempus에서 OCV + CPPR, 디레이트 5 %(늦은 쪽 1.05, 빠른 쪽 0.95, 셀·배선, 데이터·클럭 — 가정값)로 다시 검사(`tempus.tcl` Practice 3).

| 조건 | Setup | Hold |
|------|------|------|
| single (12-01) | +0.038, 위반 0 | +0.021, 위반 0 |
| OCV + 5 %, `ChipFinish` | **−0.230, 위반 897** (889 + 외부 지연 8, 모두 IO 경로, reg2reg +4.649) | **−0.001, 위반 22** (UART·GPIO·타이머·CSR) |
| Innovus OCV + 5 % hold 수정 뒤 (`RouteDesign`) | reg2reg +4.642, IO −0.230 (897) | +0.019, 위반 0 |
| Innovus 최종 (Filler 뒤, 디레이트 없음) | +0.036 (reg2reg +5.043), 위반 0 | +0.040, 위반 0 |
| **OCV + 5 %, `ChipFinish_OCVfix` (최종)** | −0.231, 위반 897 (같음, IMEM_DATA[20] → TRAP) | **+0.019, 위반 0** (`u_txf/count_reg_3`) |

- hold 위반은 22개가 칩 여러 곳에 흩어져 있어 핀마다 ECO를 넣지 않고 Innovus hold 최적화를 같은 디레이트로 한 번 돌림(`ocv_hold_fix.tcl`) → 셀 +530(12,134: DLY 392 → 425, CLKBUF 366 → 863, BUF 98), 밀도 1.660 → 1.710 %
- DRC 0, 연결 18(VDD·VSS IO 링 항목, 이전과 같음), checkPlace 배치 117,503 / 미배치 0, max_cap 16(GPIO, 기록만)
- setup 위반은 모두 칩 밖 메모리 왕복(IMEM·DMEM 핀 예산)과 패드를 지나는 IO 경로. 칩 안 reg2reg는 여유 +4.6 ns 이상 → 기록만 함 (5 % 디레이트를 견디려면 주기 약 13.3 ns 필요)
- Post-layout max/min PASS(1,589 사이클, 예외 5, 인터럽트 2), Timing violation 0 / 0, SDF `*E` 0, 경로 지연 28,100 / 28,100 = 100 %(이전 27,570에서 셀 530개만큼 늘어남), 타이밍 검사 89.70 %(이전과 같음)
- 이전 출력은 서버에서 `_v1` 이름으로 보관
- 한계: SI(크로스토크) 제외, 디레이트 5 %는 가정값. syn2pnr LEC (2026-12-08): PASS, Equivalent 1,958, unmapped 0
