# UART IP 블록 PnR (실습 방식)

실습 Innovus `all.tcl`과 같은 형식에서 경로·수치만 바꾸고, 패드가 없는 **블록**에 맞게 일부 구역을 뺐다.

| 파일 | 내용 |
|------|------|
| `all.tcl` | InitDesign → PowerPlan → Placement → CTS → Route → Power → Chip Finish → Write Out |
| `uart_top.mmmc.view` | 실습 mmmc와 같은 형식(BEST/WORST RC, FF/SS 라이브러리), 단 RC 코너의 `-cap_table`은 뺌(45 nm QRC tech 파일만), 패드 라이브러리 없음, SDC = `uart_top_func.sdc` |
| `uart_top_func.sdc` | 목표 5 ns(200 MHz), 합성 SDC와 주기·입출력 지연만 다름 |
| `tempus.tcl` | 실습 Tempus 스크립트 형식: Practice 0 사인오프 STA, Practice 1 ECO(hold 수정 → `innovus.eco`), Practice 2 ECO 뒤 STA·SDF |
| `eco.tcl` | 실습 6_ECO.tcl 형식: `innovus.eco` 반영 → single 모드 최적화 → 타이밍·DRC·연결 → Filler → 출력(`_eco` 이름) |
| `eco2.tcl` | 두 번째 ECO (OCV 5 % 디레이트에서 찾은 hold 위반): `innovus_eco2.eco` 반영 → 최적화 → 검사 → Filler → 출력(같은 `_eco` 이름) |

## 실습 all.tcl과 다른 점
| 실습(칩) | UART IP(블록) |
|------|------|
| 패드 배치(`placeInstance pad*`), IO 필러, 바깥 링, 패드 전원 연결, 링 사이 스트라이프 | 없음 |
| `init_io_file` (패드 위치) | `editPin`으로 핀 배치: 왼쪽 APB 입력 49개, 오른쪽 출력·직렬·irq 37개 (Metal3, 0.8 µm 간격) |
| floorPlan 여백 1200 µm | 10 µm (코어 링만) |
| 링·스트라이프 폭 5, 간격 5, 100 µm마다 | 폭 2, 간격 1, 20 µm마다 (작은 블록) |
| 전력 분석 주기 8 ns | 5 ns |
| SDF 하나 | slow·fast 두 개 (게이트 수준 시뮬레이션) |
| — | 블록 LEF(`write_lef_abstract`), DEF 추가 |

## 실행 (학교 서버, 합성 뒤 이 폴더에서)
```
cd pnr/ip_uart
innovus
```
Innovus 프롬프트에서 `source all.tcl` (전체) 또는 구역별로 붙여 넣으며 GUI에서 확인. 중간 저장(`InitDesign`, `PowerPlan`, `PlaceOpt`, `PostCTSopt`, `RouteDesign`, `ChipFinish`)에서 `restoreDesign <이름>.dat uart_top`으로 다시 시작

## 사인오프 STA · ECO (실습 방식, Tempus)
1. `all.tcl`이 Route 뒤에 분석 모드를 `single`로 바꾸고 `RouteDesign_for_ECO`를 저장한다. 이미 PnR을 끝냈다면 Innovus에서 `restoreDesign RouteDesign.dat uart_top` → `setAnalysisMode -analysisType single` → `saveDesign -rc -def RouteDesign_for_ECO`.
2. `tempus` 실행 → `tempus.tcl` Practice 0 붙여 넣기: `report_analysis_coverage` 위반 확인.
3. 위반이 있으면 Practice 1: `add_repeater`로 고치고 다시 검사한 뒤 `write_eco`로 `innovus.eco`를 쓴다.
4. Innovus에서 `source eco.tcl`: ECO 반영(`*FE_ECO*` 셀) → 최적화 → 타이밍·DRC·연결 확인 → `ChipFinish_after_ECO`와 `_eco` 이름 출력(최종본).
5. Tempus Practice 2: ECO 뒤 설계 STA와 SDF 출력.
- **실행 결과 (2026-12-01, Practice 0, QRC만)**: RC 적용 real net 1,498/1,498 = 100 %. Setup 743·Hold 743 모두 Met, **Removal 위반 4**(163 Met, 18 Untested), Recovery 167 Met·18 Untested(최악 +2.874)
  - 위반: `u_txf/wp_reg_0~3/RN` (slack −0.004 ~ −0.005). `presetn` 포트가 버퍼 없이 리셋 핀에 바로 연결돼 도착 0.314 < 필요 0.319 ns. 다섯 번째 경로부터는 인버터 두 개(`FE_OFC0_presetn`, `FE_OFC1_presetn`)를 지나 +0.062
  - ECO (2026-12-01): 네 핀 앞에 BUFX2를 하나씩 추가(`FE_ECOC0~3_presetn`), `innovus.eco` 저장. Innovus 반영과 ECO 뒤 STA 결과는 아래 "ECO 결과"
- 이전 실행 (2026-11-26, Practice 0, cap table 사용): Tempus 분석 모드 `single` 확인. 배선 RC 적용 real net 1,544/1,544 = 100 %. `report_analysis_coverage` 위반 0(Setup 743·Hold 743 모두 Met, Recovery/Removal 167 Met·18 Untested, External delay 25 Met·11 Untested, Pulse width 910 Met·185 Untested, Data check 18 Untested). 최악 slack setup +0.100 ns, hold +0.001 ns(Innovus bcwc +0.008, OCV +0.001)
- 그때는 위반이 없어 ECO를 하지 않았음
- 미확인: Untested 항목이 모두 상수 때문인지(`report_analysis_coverage -verbose untested -exclude_untested const`), hold 최악 경로의 시작·끝점

## 확인할 것
| 단계 | 볼 것 |
|------|------|
| floorPlan·핀 | 블록 크기, 핀이 왼쪽·오른쪽에 겹치지 않고 놓였는지 |
| PowerPlan | verify_drc·verifyConnectivity 오류 0 |
| preCTS·postCTS·postRoute | `timeDesign` setup·hold WNS ≥ 0 |
| Chip Finish | verify_drc 0, verifyConnectivity 0, checkPlace 위반 0 |
| Write Out | `uart_top_pnr.v`, `uart_top_slow.sdf`, `uart_top_fast.sdf`, `uart_top.lef` |

## 결과 (2026-11-30, cap table 없이 QRC tech 파일만)
| 시점 | setup WNS all / reg2reg | hold WNS all / reg2reg / default | 위반 |
|------|------|------|------|
| preCTS | +0.125 / +2.562 | — | 0 |
| postCTS | +0.159 / +2.555 | +0.007 / +0.007 / +0.030 (hold 수정 전후 같음) | 0 |
| NanoRoute 직후 (OCV) | +0.131 / +2.553 | **−0.005** / +0.006 / −0.005 | **hold 4** (TNS −0.018, default 그룹) |
| postRoute 최적화 뒤 (bcwc, Filler 전) | +0.129 / +2.552 | +0.007 / +0.007 / +0.030 | 0 |

- DRV 0, verify_drc 0, verifyConnectivity 문제·경고 0, checkPlace 미배치 0·Filler 포함 밀도 100 %(배치 3,333, 고정 19). Filler 전 밀도 70.006 %
- 셀 수(BUF / CLKBUF / DLY): place_opt 뒤 1,382(24 / 2 / 0), CTS 뒤 1,400(23 / 21 / 0), postCTS 이후 1,402(23 / 21 / 0). 두 번의 hold 수정에서 DLY 0, 개수 변화 없음
- 같은 설계라도 hold가 OCV에서는 −0.005(4 경로), bcwc에서는 +0.007. 배선 직후와 최적화 뒤는 시점도 달라 분석 모드만의 차이인지는 미확인. 사인오프(Tempus single)에서는 Removal 위반 4가 남음(위 절)
- ECO 뒤 Post-layout max/min PASS(2026-12-01, [test.md](../../03_chapters/ip_uart/test.md)). ECO 뒤 syn2pnr LEC PASS(Equivalent 491, [ec/ip_uart](../../ec/ip_uart/README.md))

### ECO 결과 (2026-12-01)
| 항목 | ECO 전 | ECO 뒤 |
|------|------|------|
| Tempus(single) 위반 | Removal 4 | **0** (Setup·Hold 743, Recovery·Removal 167 모두 Met) |
| Tempus `wp_reg_0~3` Removal slack | −0.004 ~ −0.005 | +0.020 (배선 전 추정 +0.021) |
| Tempus 최악 early / late | −0.005 / 기록 없음 | +0.007 (`u_rx/rx_s_reg` hold) / +0.129 (출력 포트) |
| Tempus 최악 Recovery | +2.874 | +2.881 |
| Tempus RC (real net) | 1,498 / 1,498 | 1,502 / 1,502 (100 %) |
| Innovus setup all / reg2reg | +0.129 / +2.552 (bcwc) | +0.129 / +2.552 (single) |
| Innovus hold all / reg2reg / default | +0.007 / +0.007 / +0.030 (bcwc) | +0.007 / +0.007 / +0.020 (single) |
| 셀 수 (Filler 제외) / BUF / FE_ECO | 1,402 / 23 / 0 | 1,406 / 27 / 4 (`optDesign`이 더 넣은 셀 없음) |
| 밀도 (Filler 전) | 70.006 % | 70.093 % |
| DRV / DRC / 연결 (DRC·연결은 Filler 뒤에도) | 0 / 0 / 0 | 0 / 0 / 0 |
| checkPlace (Filler 포함) | 배치 3,333, 미배치 0 | 배치 3,338, 미배치 0, 밀도 100 % |

- 버퍼 1개로 네 핀을 묶는 것은 `add_repeater`가 거부: `-relativeDistToSink 0`은 핀 하나만(IMPOPT-3724), 1은 넷의 모든 핀일 때만(IMPOPT-6108) → 핀마다 하나씩
- Untested(ExternalDelay 11, PulseWidth 185, Recovery·Removal 18, DataCheck 18)는 ECO 전과 같음. 이유는 미확인
- SDF: Tempus `write_sdf` 경고에 따라 `-recompute_parallel_arcs`로 다시 씀(값이 바뀌었는지는 비교하지 않음). Post-layout은 이 SDF로 실행
- 한계: Tempus는 single 모드라 OCV와 SI(크로스토크)를 포함하지 않음(로그 IMPESI-4001). → OCV는 2026-12-04에 따로 확인(아래 절). 로그의 IMPFP-10172, IMPSP-5234, IMPTCM-10은 DB를 읽을 때 난 것으로 보이며 타이밍 영향은 미확인

> 아래 결과와 위 2026-11-26 Tempus 결과는 **cap table을 쓴 이전 설정**의 값입니다.

### OCV 사인오프와 두 번째 ECO (2026-12-04)
Tempus에서 분석 모드를 OCV + CPPR로 바꾸고 디레이트 5 %(늦은 쪽 1.05, 빠른 쪽 0.95, 셀·배선, 데이터·클럭 모두 — 가정값)를 넣어 다시 검사 (`tempus.tcl` Practice 3).

| 조건 | Setup 최악 | Hold·Removal 최악 | 위반 |
|------|------|------|------|
| single, 첫 ECO 뒤 | +0.129 | +0.007 (`u_rx/rx_s_reg`) | 0 |
| OCV + early 0.95만 (late 누락) | +0.129 | +0.001 | 0 |
| OCV + 5 %, 첫 ECO 뒤 | +0.041 (`prdata[3]` 출력) | **−0.001** (`u_rx/rx_m_reg` → `rx_s_reg`) | **hold 1** |
| OCV + 5 %, **두 번째 ECO 뒤 (최종)** | **+0.041** | **+0.016** (`u_txf/wp_reg_0~3` Removal) | **0** |
| single, 두 번째 ECO 뒤 (Innovus) | +0.129 (reg2reg +2.552) | +0.020 (reg2reg +0.026) | 0 |

- 위반 경로: 수신 2단 동기화기의 1단 → 2단. 두 플립플롭 모두 하강 에지(`DFFNSRX1`), 사이에 로직 없음 → 데이터 지연이 clk→Q 0.057 ns뿐. 필요 시간의 대부분이 SDC hold 불확실성 0.050 ns
- 두 번째 ECO: `rx_s_reg/D` 앞에 BUFX2 1개(`FE_ECOC4_rx_m`). 평가 −0.0011 → +0.0166, 추가 뒤 +0.017
- Innovus: 첫 ECO가 들어간 `RouteDesign_ECO_mmmc1`에 반영(`eco2.tcl`) → setup +0.129, hold +0.020, DRV 0, DRC 0, 연결 0, 밀도 70.093 → 70.114 %. `FE_ECOC` 5개
- Post-layout max/min PASS(3,517 검사), Timing violation 0, SDF 경로 지연 3,755 / 3,755 = 100 % (첫 ECO 뒤 3,754에서 버퍼 1개만큼 늘어남)
- 첫 ECO 출력은 `_eco1` 이름으로 보관(서버)
- `report_timing_derate`로 Late·Early가 모두 들어갔는지 확인해야 함: 첫 시도에서 late 줄이 빠져 setup이 single과 같게 나옴
- 한계: SI(크로스토크)는 여전히 제외 (RC에 결합 용량 없음). 디레이트 5 %는 공정이 정해 준 값이 아니라 가정
- syn2pnr LEC (2026-12-08): PASS, Equivalent 491(PO 36 + DFF 455), unmapped 0 — 첫 ECO 뒤와 같음

## 결과 (2026-11-24 서버 실행, cap table 사용)
| 항목 | 결과 |
|------|------|
| 블록 크기 | 110.2 × 107.35 µm (이용률 71.5 %) |
| postRoute setup (FUNC_SS_WORST, 5 ns) | WNS +0.100 ns (reg2reg +2.474, default +0.100), 위반 0 / 935 경로 |
| postRoute hold (FUNC_FF_BEST) | WNS +0.008 ns (reg2reg +0.008, default +0.040), 위반 0 |
| DRV (max_cap·max_tran·max_fanout) | 0 |
| verify_drc | 0 |
| verifyConnectivity | 0 오류, 0 경고 |
| checkPlace | 배치 3,356(고정 30), 미배치 0, 위반 없음, 필러 포함 밀도 100 % |

- setup 최악은 입력 → 출력 조합 경로(APB 읽기, default 그룹)로 합성 때와 같은 경로로 보이며, 플립플롭 사이 경로는 2.5 ns 여유가 있음. 최악 경로 상세는 미확인
- 핀: 왼쪽 49개·오른쪽 37개가 겹치지 않고 놓임 (레이아웃 화면으로 확인)
- 미확인: 출력 파일(`uart_top_pnr.v`, SDF 2개, `uart_top.lef`) 생성 여부

### 재실행 (2026-11-25, 리포트 추가된 all.tcl)
최종 결과는 첫 실행과 같습니다(setup +0.100, hold +0.008, 밀도 71.466 %). 추가한 리포트 결과는 아래와 같습니다.

| 시점 | setup WNS | hold WNS | 비고 |
|------|------:|------:|------|
| postCTS, hold 수정 전 → 후 | — | +0.009 → +0.009 | 위반 없음, 삽입 0 |
| NanoRoute 직후 (OCV, CPPR) | +0.107 | +0.001 | 위반 0, DRV 0 |
| postRoute, hold 수정 전 → 후 (bcwc) | +0.100 | +0.008 → +0.008 | 위반 없음, 삽입 0 |

| 단계 (`reports/cell_count.txt`) | 인스턴스 | BUF | CLKBUF | DLY |
|------|------:|------:|------:|------:|
| place_opt 뒤 | 1,422 | 56 | 3 | 0 |
| CTS 뒤 | 1,449 | 60 | 31 | 0 |
| postCTS hold 수정 전·후, Route 뒤, postRoute hold 수정 전·후 | 1,448 | 56 | 31 | 0 |

- 버퍼가 늘어난 곳은 CTS(클럭 버퍼 +28)뿐이고, 두 번의 hold 수정은 위반이 없어 아무것도 넣지 않았습니다.
- NanoRoute 직후 `timeDesign -postRoute`는 분석 모드가 OCV가 아니면 `IMPOPT-7027`로 멈춥니다. 그래서 바로 앞에 `setAnalysisMode -analysisType onChipVariation -cppr both`를 넣었습니다. 첫 재실행에서는 이 줄 없이 오류가 났고, `PostCTSopt`를 복원해 배선과 측정만 다시 했습니다.
