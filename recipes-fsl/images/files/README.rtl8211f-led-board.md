# RTL8211F 보드 LED 시나리오

`rtl8211f_led_board.py`는 **보드에서 직접 실행**하는 시나리오 도구다.
속도별 링크 협상, LED 레지스터 확인, ping, 관찰 결과 기록, 원래 설정 복구를
수행한다. LED의 실제 색과 점등·점멸은 실행자가 보고 입력한다.

**기존 BSP와 기존 RJ45 커넥터에서 바로 사용할 수 있다.** 커널, DTB, 회로를 먼저
변경할 필요가 없다. 스크립트가 MDIO로 테스트할 LED 정책과 링크 광고를 임시 적용하고,
종료 시 실행 전 값을 복구한다. 새 BSP의 부팅 시 정책 적용 여부는 별도로 검사한다.

기본 `existing`은 **ORANGE(LED0)·GREEN(LED1)·YELLOW(LED2)의 기존 3-LED 보드**다.
기존·변경 보드 모두 실제 요구 정책 `0x0279`로 LED0·LED1을 검사하고 LED2는 끈다.
10M에서는 LED0·LED1을 동시에 구동하며, 기존 보드의 혼합색이 주황색처럼 보여도
그 색조만으로 불합격을 판정하지 않는다. 새 녹색/황색 배선은 `--board modified`로 선택한다.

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

## 기존 BSP와 기존 보드에서 실행

보드에 `/opt/wlan/tests/cts-led-test`가 없다면 개발 PC의 레이어 루트에서 아래처럼
두 파일만 복사한다. 이미지 빌드나 교체는 필요하지 않다.

```sh
ssh root@192.168.1.5 'install -d -m 0755 /opt/wlan/tests'
scp recipes-fsl/images/files/rtl8211f_led_board.py root@192.168.1.5:/opt/wlan/tests/cts-led-test
scp recipes-fsl/images/files/README.rtl8211f-led-board.md root@192.168.1.5:/opt/wlan/tests/README.cts-led-test.md
ssh -t root@192.168.1.5
chmod 0755 /opt/wlan/tests/cts-led-test
chmod 0644 /opt/wlan/tests/README.cts-led-test.md
```

이후 보드 터미널에서 root로 실행한다. 테스트 도구를 기본 PATH에 추가하지 않으므로
전체 경로로 실행한다. `--board existing`이 기본값이다.

```sh
# 기존 보드의 표시창·색상에 맞는 시나리오 확인 (하드웨어 접근 없음)
/opt/wlan/tests/cts-led-test --plan

# 현재 레지스터 조회: 기존 BSP의 초기 정책도 정상 조회, 설정은 바꾸지 않음
/opt/wlan/tests/cts-led-test --check-current

# 기존 BSP/보드에서 전체 기능 확인: 임시 설정 -> 링크/ping/LED 관찰 -> 원래 설정 복구
/opt/wlan/tests/cts-led-test --scenario all --peer 192.168.1.2
```

`--check-current`의 `policy_matches`는 목표 정책과의 일치 여부를 표시하는 정보다.
기존 BSP의 LCR이 `0x0279`가 아니거나 EEELCR의 LED EEE 비트가 켜져 있어도
조회는 성공한다. 예를 들어 LCR `0x6251`, EEELCR `0x600f`이면 `policy_matches`는
`false`이고, 이후 기능 테스트를 실행할 수 있다. 조회 실패·PHY ID 불일치는 오류다.

이미지에 기본 포함하는 경우에는 `imx-image-core.bbappend`가 위 두 경로로 직접
설치한다. 새 패키지는 만들지 않으며 `wlan-proc` / `wlan-package`의 파일 목록에도
포함하지 않는다. 해당 애플리케이션 패키지가 이 두 경로를 배포하거나 정리하지 않는
구성으로 유지한다.

## 속도별 개별 시나리오와 확인 방법

기존 보드에서는 아래 세 명령 중 확인하려는 속도의 명령을 실행한다.
각 명령은 해당 속도의 LINK와 ACT만 검사하며, 다른 속도·개별 출력 진단·케이블
분리 단계로 넘어가지 않는다. 명령마다 시작 전 설정을 백업하고 종료 시 복구한다.

| Scenario | Link speed | LED0 ORANGE | LED1 GREEN | LED2 YELLOW |
| --- | ---: | --- | --- | --- |
| 1000M | 1000Mbps Full | ON+ACT | OFF | OFF |
| 100M | 100Mbps Full | OFF | ON+ACT | OFF |
| 10M | 10Mbps Full | ON+ACT | ON+ACT | OFF |

```sh
# 1000M LINK/ACT: LED0 ORANGE
/opt/wlan/tests/cts-led-test --scenario 1000M --peer 192.168.1.2

# 100M LINK/ACT: LED1 GREEN
/opt/wlan/tests/cts-led-test --scenario 100M --peer 192.168.1.2

# 10M LINK/ACT: LED0+LED1 동시 구동, LED2는 OFF
/opt/wlan/tests/cts-led-test --scenario 10M --peer 192.168.1.2
```

1. 보드 시리얼 콘솔이나 `ssh -t root@192.168.1.5`로 접속한다. 상대 포트는
   자동 협상 상태로 두고 `192.168.1.2`가 ping에 응답하도록 준비한다.
2. 위 명령 하나를 실행한다. 스크립트가 선택한 속도로 협상하고 LINK 관찰을 묻는다.
   표의 ON+ACT 출력 표시가 켜지고 OFF 출력이 꺼졌으면 `p`, 다르면 `f`를 입력한다.
3. ping 20개를 보내는 약 4초 동안 해당 LED의 점멸을 본다. 이어지는 ACT 관찰에서도
   기대한 출력 표시가 점멸하고 OFF 출력이 꺼져 있었으면 `p`, 다르면 `f`를 입력한다.
   10M의 기존 복색 표시에서는 혼합 표시의 점등·점멸과 LED2 OFF를 확인하며 색조는 채점하지 않는다.
4. 결과 파일 경로와 종료 코드를 확인한다. 종료 후에는 원래 링크 광고·LED 설정으로 돌아가므로
   색상 판정은 관찰 질문과 ping을 실행하는 동안에 한다. 다음 속도는 별도 명령으로 실행한다.

`q`는 중단 후 복구, `s`는 관찰 생략이다. `p`/`p`와 ping 20/20, 설정 복구가 모두
성공하면 선택한 시나리오는 종료 코드 0이다. 불일치는 1, 관찰 생략은 2다.

실제 시나리오는 **10M에서 LED0·LED1 동시 구동, LED2 OFF**다. 기존 보드에서는
ORANGE와 GREEN이 혼합되어 주황색처럼 보일 수 있다. 혼합색을 반드시 YELLOW로
판정하거나 별도 황색 LED2로 대체하면 실제 요구를 검증하는 것이 아니다.
두 출력은 아래 단독 진단에서 ORANGE(LED0)·GREEN(LED1)으로 각각 확인한다.
레지스터 설정과 개별 진단은 두 패드의 동시 파형을 계측한 것으로 간주하지 않는다.

```sh
/opt/wlan/tests/cts-led-test --scenario 10M_LED0_only --peer 192.168.1.2
/opt/wlan/tests/cts-led-test --scenario 10M_LED1_only --peer 192.168.1.2
```

전체 목록은 `--plan`, 선택한 시나리오만 보려면 `--scenario 100M --plan`을 사용한다.
`--scenario all` 또는 옵션 생략 시에는 아래 전체 순서(다섯 출력 검사와 케이블 검사)를 실행한다.

## 진행 순서와 판정

각 속도는 해당 **full-duplex 광고만 허용한 자동 협상**으로 선택한다.
실제 carrier, speed, duplex와 PHY BMSR의 링크/협상 완료를 확인한다.
상대가 해당 모드를 지원하지 않으면 시간 초과로 종료하며 강제 속도로 우회하지 않는다.

기존·변경 보드 모두 Mode A의 LCR `0x0279`를 사용한다. LED0의 10/1000M+ACT
`0x0019`와 LED1의 10/100M+ACT `0x0260`을 합친 값이며 LED2는 OFF다.
점등과 ping 중 점멸을 각각 입력한다.

| Case | Mbps | LCR | LED0 ORANGE | LED1 GREEN | LED2 YELLOW |
| --- | ---: | --- | --- | --- | --- |
| 1000M | 1000 | 0x0279 | ON+ACT | OFF | OFF |
| 100M | 100 | 0x0279 | OFF | ON+ACT | OFF |
| 10M | 10 | 0x0279 | ON+ACT | ON+ACT | OFF |
| 10M_LED0_only | 10 | 0x0019 | ON+ACT | OFF | OFF |
| 10M_LED1_only | 10 | 0x0260 | OFF | ON+ACT | OFF |
| cable_down_up | 1000 | 0x0279 | OFF on down | OFF on down | OFF on down |

기존 커넥터는 LED0과 LED1이 한 복색 표시창을 공유한다. 변경 예정 커넥터와의
색상 대응은 다음과 같다.

| Output | Existing connector | Planned connector |
| --- | --- | --- |
| LED0 | Orange, shared window | Green |
| LED1 | Green, shared window | Yellow |
| LED2 | Yellow, separate window | Unused |

회로 변경 후 LED0 녹색·LED1 황색이 별도 표시창인 보드에서는
`--board modified`를 지정한다. 이 경우에도 같은 LCR `0x0279`를 적용한다.
보드 선택은 관찰할 실제 색상·표시창 안내만 바꾸며 LED0·LED1의 요구 동작은 바꾸지 않는다.

```sh
/opt/wlan/tests/cts-led-test --board modified --plan
/opt/wlan/tests/cts-led-test --board modified --peer 192.168.1.2
```

각 속도/출력 단계에서 다음 순서로 진행한다.

1. 레지스터를 설정하고 링크 협상 결과를 확인한다.
2. 유휴 상태에서 기대한 출력이 켜지고 나머지가 꺼지는지 관찰해 입력한다.
3. ping 20개를 약 4초간 보낸다. 이때 LED 점멸을 관찰한다.
4. ping 20/20 응답 여부를 기록하고, 점멸 관찰 결과를 입력한다.

입력은 `p`(기대와 일치), `f`(불일치), `s`(관찰 생략), `q`(중단 후 복구)다.
기본 관찰 입력 제한은 45초이며, 유휴 점등 판정에는 관리 트래픽 때문에 생기는
순간적인 점멸을 고려해야 한다. 기존 보드의 10M 정책은 LED0·LED1을 함께 구동하며
혼합 표시의 점등·점멸을 확인한다. 개별 출력 진단에서는 LED0-only가
ORANGE, LED1-only가 GREEN이어야 한다.

케이블 단계는 `all`에서만 실행하며 1000Mbps와 공통 정책으로 돌아간 뒤 안내한다. 준비 입력 후 케이블을
뽑아 모든 표시창이 꺼지는지 확인하고 곧 재연결한다. 스크립트는 carrier down/up을
자동 기록하며, 재연결·협상 후에 꺼짐 관찰 결과를 묻는다. 케이블을 뽑아 둔 상태에서
SSH로 입력할 필요는 없다.

```sh
# 케이블 단계만 생략: 종료 코드 2, 전체 검증 미완료
/opt/wlan/tests/cts-led-test --peer 192.168.1.2 --skip-cable

# 터미널 입력 없이 링크/레지스터/ping만 확인: 시각/케이블 단계 생략, 종료 코드 2
/opt/wlan/tests/cts-led-test --peer 192.168.1.2 --no-observe
```

## 새 BSP의 부팅 정책 검사

커널/DTB의 영구 설정을 적용한 뒤 부팅 시 정책을 확인하려는 경우에 아래 명령을 사용한다.
LCR의 쓰기 가능 비트가 `0x0279`이고 EEELCR 비트 3:1이 0이면 종료 코드 0,
불일치하면 1을 반환한다. 기존 BSP에서 이 검사가 실패해도 위 기능 테스트의 실행을
막지 않는다.

```sh
/opt/wlan/tests/cts-led-test --check-policy
```

부팅 후 **전체 시나리오를 실행하기 전에** 검사한다. 전체 시나리오는 MDIO로 정책을
직접 적용하므로, 테스트 도중 목표 값이 보인다는 이유만으로 DTS 적용을 판정할 수 없다.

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
기존 BSP의 초기 정책에서 LED2가 켜졌다면 테스트가 끝난 뒤 다시 켜질 수 있다.
속도별 표는 임시 테스트 정책을 적용한 동안의 기대 동작이며 원복 후에는 적용되지 않는다.

`results.json`에는 선택한 `board`와 `scenario`, `policy_source=temporary-mdio`, 시작 전 설정,
각 단계의 실제 표시창에 대한 `expected` 안내와 관찰 결과를 함께 저장한다.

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

## 이전 0x0279 자동 검증 기록 (2026-10-30)

아래 기록은 레지스터·링크·복구 자동 검사다. LED 색상·점멸이나 두 패드의 동시 파형을
직접 관찰·계측한 것으로 간주하지 않는다.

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

## 이전 0x0279 자동 검증 기록 (2026-11-03)

같은 기존 커널의 보드 `192.168.1.5`에서 확인했다. 부팅된 DT에는
`realtek,led-config`가 없었고, 시작 값은 LCR `0x6251`, EEELCR `0x600f`였다.
커널/DTB/이미지나 배선 변경 없이 수정된 스크립트만 배치했다.

- `--check-current`는 `policy_matches=false`와 원래 값을 출력하고 종료 코드 0을
  반환했다. 목표 정책만 검사하는 `--check-policy`는 예상대로 1을 반환했다.
- 기본 `existing` 모드의 `--no-observe` 실행에서 위 다섯 단계의 링크 협상,
  LCR/EEELCR와 ping 각각 20/20, 총 100/100을 확인했다. 육안 관찰·케이블 분리는
  SKIP으로 남았으며 종료 코드 2였다.
- 종료 후 PAGE `0x0a42`, BMCR `0x1040`, ANAR `0x0de1`, GBCR `0x0200`,
  LCR `0x6251`, EEELCR `0x600f`가 시작 값과 일치했다. 1000Mbps Full,
  최종 ping 3/3과 진단 잠금 해제를 확인했다.
- 호스트 회귀 테스트 12건으로 기존 정책 조회, 엄격한 정책 검사, 보드별 관찰 안내,
  속도별 단독 실행과 케이블 단계 제외, 정상 종료와 링크 실패 시 원래 레지스터 복구를
  확인했다. 하드웨어 I/O는 레지스터 메모리로 대체하고 실제 페이지 접근·LED 설정·복구
  함수를 실행한다.
- `--scenario 1000M` / `100M` / `10M`도 보드에서 각각 단독 실행했다. 각 실행은
  해당 한 단계만 기록했고 ping 20/20(총 60/60), 원래 여섯 레지스터와 1000Mbps Full로의
  복구를 확인했다. `--no-observe`를 사용해 실제 색상·점멸은 SKIP이며 종료 코드는 각각 2였다.

## 실제 LED0·LED1 정책 검증 (2026-11-03)

한때 기존 보드의 별도 황색 LED2를 켜는 `0x4658`을 시험했지만 이는 실제 요구와
달라 제거했다. 최종 정책은 두 보드 모두 `0x0279`이며 10M은 LED0·LED1 동시 구동이다.
별도 LED2의 황색이나 혼합 표시의 특정 색조를 실제 요구로 대체하지 않는다.

호스트 회귀 테스트 15건으로 두 보드의 실제 쓰기 값 `0x0279`, LED2 OFF,
단독 진단 `0x0019`/`0x0260`, 케이블 복귀 정책과 정상·실패 시 원래 설정 복구를 확인한다.

수정본을 기존 보드에 재배치하고 10M 단독 자동 실행에서 LCR `0x0279` 읽기 검사,
10Mbps Full 링크와 ping 20/20을 확인했다. 관찰은 SKIP(종료 코드 2)이며 원래 여섯
레지스터, 1000Mbps Full과 최종 ping 3/3으로 복구했다. 특정 혼합색의 발광을 확인한 결과는 아니다.

개발 PC에서 회귀 테스트만 실행하려면 레이어 루트에서 아래 명령을 사용한다.

```sh
python3 -B -m unittest discover -s recipes-fsl/images/tests -p 'test_rtl8211f_led_board.py' -v
```
