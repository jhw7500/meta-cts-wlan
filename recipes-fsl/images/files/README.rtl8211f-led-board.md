# RTL8211F 보드 LED 시나리오

`rtl8211f_led_board.py`는 **보드에서 직접 실행**하는 시나리오 도구다.
속도별 링크 협상, LED 레지스터 확인, ping, 관찰 결과 기록, 원래 설정 복구를
수행한다. LED의 실제 색과 점등·점멸은 실행자가 보고 입력한다.

## 준비

- Linux pidfd API가 있는 Python 3.9 이상, `ping`, `/sys`, `/run/lock`이 필요하다.
  추가 Python 패키지는 사용하지 않는다. watchdog을 시작하지 못하면 시나리오 설정을 적용하지 않는다.
- root로 실행하고, `eth0`는 이미 UP 상태여야 한다. 스크립트가 IP나 라우팅을 바꾸지 않는다.
- `eth0`에 연결된 PHY 주소 0, ID `0x001cc916`인 RTL8211F를 확인한 후 진행한다.
  다른 인터페이스나 주소는 `--interface`와 `--phy-addr`로 지정한다.
- 상대 포트가 10/100/1000Mbps 자동 협상을 지원해야 한다. 직접 연결한 상대 PC나
  스위치 포트가 강제 속도로 설정되어 있으면 먼저 상대 설정을 정리한다.
- ping 대상의 ICMP 응답이 필요하다. 앞선 구성에서는 보드가 `192.168.1.5`,
  상대 PC가 `192.168.1.2`였다. 현재 환경의 주소로 인자를 지정한다.
- 속도 전환과 케이블 분리 중 유선 접속이 일시적으로 끊긴다. 시리얼 콘솔이 편하다.
  SSH는 `-t`로 터미널을 할당한다. 케이블 단계는 재연결 후에 관찰을 입력한다.
- 실행 중 같은 PHY에 `phytool`, `ethtool -s` 또는 별도 MDIO 설정 도구를 병행하지 않는다.

## 이미지 포함과 실행

`imx-image-core.bbappend`가 이미지 생성 시 `/opt/wlan/tests/cts-led-test`와
`/opt/wlan/tests/README.cts-led-test.md`를 직접 설치한다. 새 패키지는 만들지 않으며
`wlan-proc` / `wlan-package`의 파일 목록에도 포함하지 않는다. 해당 애플리케이션
패키지가 이 두 경로를 배포하거나 정리하지 않는 구성으로 유지한다.

아래 명령은 이 변경으로 빌드한 이미지가 설치된 후 보드 터미널에서 root로 실행한다.
테스트 도구를 기본 PATH에 추가하지 않으므로 전체 경로로 실행한다.

```sh
# 하드웨어 접근 없이 시나리오 목록만 표시
/opt/wlan/tests/cts-led-test --plan

# 현재 LED 설정 확인: LED 정책과 링크 광고를 바꾸지 않음
/opt/wlan/tests/cts-led-test --check-current

# 전체 시나리오
/opt/wlan/tests/cts-led-test --peer 192.168.1.2
```

이미지를 교체하기 전에 수동 복사로 사용할 경우에는 개발 PC의 레이어 루트에서
스크립트와 안내 문서를 보드의 같은 경로에 복사한다.

```sh
ssh root@192.168.1.5 'install -d -m 0755 /opt/wlan/tests'
scp recipes-fsl/images/files/rtl8211f_led_board.py root@192.168.1.5:/opt/wlan/tests/cts-led-test
scp recipes-fsl/images/files/README.rtl8211f-led-board.md root@192.168.1.5:/opt/wlan/tests/README.cts-led-test.md
ssh -t root@192.168.1.5
chmod 0755 /opt/wlan/tests/cts-led-test
chmod 0644 /opt/wlan/tests/README.cts-led-test.md
/opt/wlan/tests/cts-led-test --peer 192.168.1.2
```

`--check-current`는 LCR의 쓰기 가능 비트가 `0x0279`인지, EEELCR의 LED EEE
비트 3:1이 0인지 확인한다. 부팅 후 영구 설정을 확인하려면 **전체 시나리오를
실행하기 전에** 이 명령을 먼저 사용한다. 전체 시나리오는 실행 중 정책을 직접
적용하므로, 그 결과만으로 부팅 시 DTS 적용 여부를 판정할 수 없다.

## 진행 순서와 판정

각 속도는 해당 **full-duplex 광고만 허용한 자동 협상**으로 선택한다.
실제 carrier, speed, duplex와 PHY BMSR의 링크/협상 완료를 확인한다.
상대가 해당 모드를 지원하지 않으면 시간 초과로 종료하며 강제 속도로 우회하지 않는다.

| Case | Mbps | LCR | LED0 | LED1 | LED2 |
| --- | ---: | --- | --- | --- | --- |
| 1000M | 1000 | 0x0279 | ON+ACT | OFF | OFF |
| 100M | 100 | 0x0279 | OFF | ON+ACT | OFF |
| 10M | 10 | 0x0279 | ON+ACT | ON+ACT | OFF |
| 10M_LED0_only | 10 | 0x0019 | ON+ACT | OFF | OFF |
| 10M_LED1_only | 10 | 0x0260 | OFF | ON+ACT | OFF |
| cable_down_up | 1000 | 0x0279 | OFF on down | OFF on down | OFF |

기존 커넥터는 LED0과 LED1이 한 복색 표시창을 공유한다. 변경 예정 커넥터와의
색상 대응은 다음과 같다.

| Output | Existing connector | Planned connector |
| --- | --- | --- |
| LED0 | Orange, shared window | Green |
| LED1 | Green, shared window | Yellow |
| LED2 | Yellow, separate window | Unused |

각 속도/출력 단계에서 다음 순서로 진행한다.

1. 레지스터를 설정하고 링크 협상 결과를 확인한다.
2. 유휴 상태에서 기대한 출력이 켜지고 나머지가 꺼지는지 관찰해 입력한다.
3. ping 20개를 약 4초간 보낸다. 이때 LED 점멸을 관찰한다.
4. ping 20/20 응답 여부를 기록하고, 점멸 관찰 결과를 입력한다.

입력은 `p`(기대와 일치), `f`(불일치), `s`(관찰 생략), `q`(중단 후 복구)다.
기본 관찰 입력 제한은 45초이며, 유휴 점등 판정에는 관리 트래픽 때문에 생기는
순간적인 점멸을 고려해야 한다. 10M에서 복색 표시창만 보고 두 출력의 동시 출력을
확정하지 않도록 LED0-only와 LED1-only 단계를 따로 제공한다.

케이블 단계는 1000Mbps와 공통 정책으로 돌아간 뒤 안내한다. 준비 입력 후 케이블을
뽑아 모든 표시창이 꺼지는지 확인하고 곧 재연결한다. 스크립트는 carrier down/up을
자동 기록하며, 재연결·협상 후에 꺼짐 관찰 결과를 묻는다. 케이블을 뽑아 둔 상태에서
SSH로 입력할 필요는 없다.

```sh
# 케이블 단계만 생략: 종료 코드 2, 전체 검증 미완료
/opt/wlan/tests/cts-led-test --peer 192.168.1.2 --skip-cable

# 터미널 입력 없이 링크/레지스터/ping만 확인: 시각/케이블 단계 생략, 종료 코드 2
/opt/wlan/tests/cts-led-test --peer 192.168.1.2 --no-observe
```

## 로그와 복구

실행마다 `/tmp/rtl8211f-led-<임의문자열>/` 디렉터리를 만들고 경로를 출력한다.
디렉터리는 0700, 상태/결과 파일은 0600으로 생성한다.

```text
/tmp/rtl8211f-led-xxxx/
  original.json          Original PHY configuration and initial link state
  events.log             Scenario and restoration events
  results.json           Automatic checks and operator observations
  *-ping.txt             Packet counts and ping output per scenario
  runner.py              Private copy for watchdog/manual recovery
  watchdog.log           Detached recovery process diagnostics
  watchdog-ready.json    Watchdog startup acknowledgement
  restored.json          Written only after register restoration succeeds
```

원래 ANAR, GBCR, BMCR, LCR, EEELCR와 페이지를 백업한다. 종료 시 원래 광고와
자동 협상 여부를 복구하고 LED 레지스터를 원래 값으로 되돌린다. 시작 전 LCR이
`0x0279`가 아니었다면 종료 후에도 그 원래 값으로 돌아간다. 복구 직후에는 링크가
다시 협상 중일 수 있으며, 복구 성공은 링크 재연결 자체를 보증하지 않는다.

Ctrl-C, SIGHUP, SIGTERM, 입력 종료와 관찰 시간 초과는 복구 경로로 들어간다.
페이지 선택과 원복 중에는 종료 신호 전달을 보류하고 원복 후 처리한다.
별도 세션의 watchdog은 부모 프로세스가 사라지거나 전체 제한 900초가 지나면
복구를 시도한다. 제한 도달 시에는 원래 프로세스를 종료한 뒤 복구해 MDIO 쓰기가
겹치지 않게 한다. watchdog도 같은 잠금을 유지하므로 복구가 끝나기 전에는 두 번째
시나리오가 시작되지 않는다. 읽어 온 설정과 달라진 값은 성공으로 숨기지 않는다.
부모 종료 판정과 종료 신호 전달은 pidfd로 수행해 PID 재사용이나 `/proc` 읽기 오류를
부모 종료로 오인하지 않도록 한다. SIGKILL로 종료한 경우 `results.json`은 없거나 일부만
기록되어 있을 수 있으므로 `events.log`, `watchdog.log`, `restored.json`도 함께 확인한다.

수동 복구가 필요하면 실행과 watchdog이 종료한 뒤, 출력된 실제 경로를 사용한다.

```sh
python3 /tmp/rtl8211f-led-xxxx/runner.py \
    --recover /tmp/rtl8211f-led-xxxx/original.json
```

전원 차단, 보드 재부팅, 커널 정지, 인터페이스 제거 등으로 복구 프로세스 자체가
동작하지 못하는 경우에는 자동 복구를 보장하지 않는다. 스크립트는 재부팅이나
이미지 설치를 수행하지 않는다.
watchdog을 가동하기 위한 최초 레지스터 백업 구간은 SIGKILL 복구 대상에 포함되지
않는다. 해당 구간에서도 일반 종료 신호는 페이지 원복 후 처리한다.

| Exit | Meaning |
| ---: | --- |
| 0 | All requested checks REDACTED_PUBLIC_EXPORTed and original registers restored |
| 1 | Failure, abort, timeout or incomplete restoration |
| 2 | Checks skipped or invalid CLI usage; complete verification remains pending |

## 구현 범위와 남은 검증

- 실제 LED 색·전압·전류·동시 파형을 자동 측정하는 도구는 아니다. 관찰 입력은
  `results.json`에 별도 항목으로 기록하며, 생략을 PASS로 처리하지 않는다.
- Linux 6.6.3 MII ioctl과 `phytool`의 로컬 소스로 ABI를 확인했다. 이 ioctl은 일부
  MDIO 버스 오류를 그대로 반환하지 않으므로 쓰기 후 읽기 검사를 수행한다.
  하드웨어/버스 오류의 모든 형태를 검출하는 것은 아니다.
- 사용자 공간의 페이지 선택과 읽기·쓰기는 커널의 단일 MDIO 트랜잭션이 아니다.
  페이지 구간을 짧게 유지하고 `finally`에서 원래 페이지를 복구하지만 커널 드라이버와의
  경쟁을 완전히 제거하지는 못한다. 파일 잠금은 이 도구를 실행한 프로세스끼리만 조정한다.
- ANAR/GBCR/BMCR 복구는 하드웨어와 phylib 광고 상태를 함께 돌려놓는다. 커널이
  지원 모드나 master/slave 설정에 맞춰 값을 조정해 읽기 값이 달라지면 복구 오류를 보고한다.
- BSP 소스와 실보드의 Python 3.11.5에서 pidfd API를 확인했다. 현재 보드와 다른
  이미지에서는 실행 시에도 해당 API의 제공 여부를 확인한다.
- 이미지에 필요한 Python 모듈과 `iputils-ping`을 명시한다. 도구는 수동으로 실행하며
  부팅 서비스나 자동 실행 항목을 등록하지 않는다.
- 이미지 후처리 설치 파일도 `do_rootfs[file-checksums]`에 등록해 원본이 바뀌면
  이미지 생성 태스크의 입력 변경으로 반영되도록 한다. 실제 이미지 빌드와
  패키지 업데이트 후의 보존 여부는 아직 실행 검증하지 않았다.

## 실보드 실행 기록 (2026-10-30)

기존 보드 `192.168.1.5`, `eth0`, PHY 0에서 검증용 복사본을 실행했다.
커널은 `6.6.3-lts-next-g1c0b4db17dce`, Python은 3.11.5이며 ping 상대는
`192.168.1.2`였다. 보드 RTC가 2026-01-14를 가리켜 보드 로그의 날짜와 이
작업 기록의 날짜는 다르다. 테스트 중 보드 시각은 변경하지 않았다.

`--no-observe` 전체 실행에서 아래 항목의 실제 full-duplex 협상 속도,
LCR/EEELCR 읽기 검사와 ping 응답을 확인했다.

| Case | Mbps | LCR | Ping | Visual |
| --- | ---: | --- | --- | --- |
| 1000M | 1000 | 0x0279 | 20/20 | SKIP |
| 100M | 100 | 0x0279 | 20/20 | SKIP |
| 10M | 10 | 0x0279 | 20/20 | SKIP |
| 10M_LED0_only | 10 | 0x0019 | 20/20 | SKIP |
| 10M_LED1_only | 10 | 0x0260 | 20/20 | SKIP |

- 각 단계에서 EEELCR의 LED EEE 비트 3:1이 0임을 확인했다.
- 관찰과 케이블 분리를 생략했으므로 전체 실행은 설계대로 종료 코드 2를 반환했다.
  이번 실행을 물리적인 색상·점멸·케이블 분리 관찰의 PASS로 취급하지 않는다.
- `--watchdog-timeout 2`로 제한 시간 종료를 유도했고, 종료 코드 1과 설정 복구를 확인했다.
- PTY에서 `s`(관찰 생략), `q`(중단)를 입력해 기록과 종료 코드 1, 복구를 확인했다.
- 관찰 입력을 기다리는 부모 프로세스를 pidfd로 SIGKILL 종료한 후, 별도 watchdog의
  복구 이벤트와 `restored.json`을 확인했다.
- 저장한 `original.json`의 `--recover` 수동 복구와 잘못된 PHY 주소의 거부도 확인했다.
- 최종 PAGE `0x0a42`, BMCR `0x1040`, ANAR `0x0de1`, GBCR `0x0200`,
  LCR `0x0279`, EEELCR `0x6001`이 시작 값과 정확히 일치했다.
  링크는 1000Mbps Full Duplex, 최종 ping은 20/20이었고 진단 잠금은 해제됐다.
- 이미지 설치 함수는 별도 임시 rootfs에서 실행해 설치 파일의 내용과 0755/0644
  모드, 설치 경로에서의 `--plan`/`--help` 동작을 확인했다. BitBake나 실제 이미지
  빌드는 실행하지 않았으므로 생성 이미지의 포함 여부와 부팅 검증은 남아 있다.
