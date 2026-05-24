# Phase 4-4: 내구성 검증 (Durability Testing)

**목표**: Phase 4-3에서 검증한 기본 멀티테넌트 격리의 반복성, 내구성, 장시간 안정성 확보

**기간**: 2026-05-24 ~ 2026-05-31  
**우선순위**: ⭐⭐⭐ (운영 환경 진입 필수)

---

## 검증 항목 (우선순위 정렬)

### P0 (운영 신뢰성 핵심)

### 1️⃣ **반복성 (Repeatability)** — 10회 이상 성공 ⭐⭐⭐

#### 테스트 시나리오
```bash
#!/bin/bash
# 10회 반복 테스트

for i in {1..10}; do
  echo "=== 반복 #$i ==="
  
  # 1. 생성
  bash tests/gen-boilerplate.sh 40201
  
  # 2. 배포
  node /freelang-v11/bootstrap.js run ... &
  PID=$!
  sleep 2
  
  # 3. 헬스체크
  curl -f http://localhost:40201/api/status || exit 1
  
  # 4. 중단
  kill -9 $PID
  
  # 5. 검증 (포트 해제)
  sleep 1
  if lsof -i :40201; then
    echo "❌ 포트 미해제"
    exit 1
  fi
done

echo "✅ 10회 반복 성공"
```

#### 성공 기준
```
10/10 반복 성공
- 생성 실패 0회
- 배포 실패 0회
- 헬스체크 실패 0회
- 중단 실패 0회
- 포트 미해제 0회
```

---

### 2️⃣ **재부팅 내구성 (Reboot Resilience)** ⭐⭐⭐

#### 테스트 시나리오
```bash
# 1. 3개 서비스 배포
bash tests/gen-boilerplate.sh 40201
bash tests/gen-boilerplate.sh 40202
bash tests/gen-boilerplate.sh 40203

node ... run workspace/hive-e2e-demo-a/app/server.fl &
node ... run workspace/hive-e2e-demo-b/app/server.fl &
node ... run workspace/hive-e2e-demo/app/server.fl &

# 2. 상태 기록
echo "PID_A=$!" > /tmp/hive-state.txt
echo "PID_B=$!" >> /tmp/hive-state.txt
echo "PID_C=$!" >> /tmp/hive-state.txt

# 3. 서버 재부팅
sudo reboot

# 4. 재부팅 후 (별도 스크립트)
# 서비스가 자동으로 재시작되었는지 확인?
# (현재 구조상 자동 재시작 없음, 하지만 포트/상태 복구 가능성 검증)

curl http://localhost:40201/api/status || echo "복구 필요"
curl http://localhost:40202/api/status || echo "복구 필요"
curl http://localhost:40203/api/status || echo "복구 필요"
```

#### 성공 기준
```
재부팅 전 3개 서비스 실행 중
  ↓
재부팅 후
  ✅ 포트 40201, 40202, 40203 사용 가능 (재할당 가능)
  ✅ 기존 프로세스 자동 종료 (좀비 프로세스 없음)
  ✅ 로그 파일 기록 유지
```

---

### 5️⃣ **장시간 안정성 (Long-term Stability)** ⭐⭐⭐

#### 테스트 시나리오
```bash
# 1. 3개 서비스 배포
# (위와 동일)

# 2. 1시간/3시간/12시간/24시간 모니터링
for HOUR in 1 3 12 24; do
  echo "=== ${HOUR}시간 모니터링 ==="
  
  # 30초마다 헬스체크 (120 × HOUR 회)
  for j in $(seq 1 $((120 * HOUR))); do
    for PORT in 40201 40202 40203; do
      curl -s http://localhost:$PORT/api/status | grep -q "running" || {
        echo "❌ ${HOUR}시간 경과 중 Port $PORT 실패 (반복 #$j)"
        exit 1
      }
    done
    sleep 0.5
  done
  
  echo "✅ ${HOUR}시간 성공"
done
```

#### 성공 기준
```
✅ 24시간 무중단 운영
✅ 메모리 누수 없음 (RSS 안정적)
✅ CPU 스파이크 없음
✅ 응답 시간 일정함 (< 100ms)
```

---

### P1 (운영 품질 검증)

### 3️⃣ **로그 격리 (Log Isolation)** ⭐⭐

#### 테스트 시나리오
```bash
# 각 서비스 실행 시 로그 기록
LOG_A="/tmp/hive-service-a-${RANDOM}.log"
LOG_B="/tmp/hive-service-b-${RANDOM}.log"
LOG_C="/tmp/hive-service-c-${RANDOM}.log"

node ... run ... > $LOG_A 2>&1 &
node ... run ... > $LOG_B 2>&1 &
node ... run ... > $LOG_C 2>&1 &

sleep 5

# 로그 검증
echo "=== Service A 로그 ===" && head -20 $LOG_A
echo "=== Service B 로그 ===" && head -20 $LOG_B
echo "=== Service C 로그 ===" && head -20 $LOG_C

# 교차 오염 확인
grep "Service B" $LOG_A && echo "❌ 교차 오염 발생" || echo "✅ 격리됨"
grep "Service A" $LOG_B && echo "❌ 교차 오염 발생" || echo "✅ 격리됨"
```

#### 성공 기준
```
✅ 각 로그 파일이 자신의 서비스 정보만 포함
✅ 다른 서비스의 로그 항목 없음
✅ 타임스탬프 독립적
```

---

### 4️⃣ **포트 재할당 정책 (Port Reassignment)** ⭐⭐

#### 테스트 시나리오
```bash
# 1. Service A (40201) 실행
node ... run workspace/hive-e2e-demo-a/app/server.fl &
PID_A=$!
sleep 2
curl http://localhost:40201/api/status  # ✅ OK

# 2. Service A 강제 중단
kill -9 $PID_A
sleep 1

# 3. 포트 40201 재할당 가능?
bash tests/gen-boilerplate.sh 40201  # 같은 포트로 새 서비스 생성
node ... run workspace/hive-e2e-demo/app/server.fl &
PID_D=$!
sleep 2
curl http://localhost:40201/api/status  # ✅ 새 서비스 응답?
```

#### 성공 기준
```
✅ 포트 해제 후 즉시 재할당 가능
✅ 포트 충돌 없음
✅ 새 서비스가 포트 40201 점유 가능
```

---

### 6️⃣ **리소스 누수 검증 (Resource Leak Detection)** ⭐⭐⭐ **NEW**

#### 핵심 목표
멀티테넌트 플랫폼에서 가장 위험한 시나리오:
```
create → deploy → kill → restart
반복 (50~100회)
 ↓
누수 확인:
- 포트 누수 (TIME_WAIT)
- 프로세스 좀비
- 파일 핸들 누수
- 상태 레지스트리 누수
```

#### 테스트 시나리오
```bash
#!/bin/bash
# Resource Leak Detection (50회 반복)

LEAK_DETECTED=0

for i in {1..50}; do
  echo "=== 반복 #$i (포트 누수 검증) ==="
  
  # 기존 포트 상태 확인
  netstat -tuln 2>/dev/null | grep -E "40201|40202|40203" && {
    echo "⚠️  반복 #$i 시작 시 포트 점유 감지"
    LEAK_DETECTED=$((LEAK_DETECTED+1))
  }
  
  # 1. 서비스 생성
  bash tests/gen-boilerplate.sh 40201
  
  # 2. 배포
  node /freelang-v11/bootstrap.js run workspace/hive-e2e-demo/app/server.fl &
  PID=$!
  sleep 2
  
  # 3. 프로세스 확인
  PROC_COUNT=$(ps aux | grep "node.*hive-e2e-demo" | grep -v grep | wc -l)
  if [ $PROC_COUNT -gt 3 ]; then
    echo "⚠️  좀비 프로세스 감지 ($PROC_COUNT개)"
    LEAK_DETECTED=$((LEAK_DETECTED+1))
  fi
  
  # 4. 파일 핸들 확인 (시작)
  FH_START=$(lsof -p $PID 2>/dev/null | wc -l)
  
  # 5. 헬스체크 (100회 반복 요청)
  for j in {1..100}; do
    curl -s http://localhost:40201/api/status > /dev/null
  done
  
  # 6. 파일 핸들 확인 (종료 전)
  FH_END=$(lsof -p $PID 2>/dev/null | wc -l)
  FH_DIFF=$((FH_END - FH_START))
  
  if [ $FH_DIFF -gt 50 ]; then
    echo "⚠️  파일 핸들 누수 감지 (+$FH_DIFF)"
    LEAK_DETECTED=$((LEAK_DETECTED+1))
  fi
  
  # 7. 강제 종료
  kill -9 $PID
  sleep 1
  
  # 8. 포트 해제 확인
  if lsof -i :40201 >/dev/null 2>&1; then
    echo "⚠️  포트 미해제 (TIME_WAIT?)"
    LEAK_DETECTED=$((LEAK_DETECTED+1))
  fi
  
  echo "✅ 반복 #$i 완료 (누수 감지: $LEAK_DETECTED건)"
done

echo ""
echo "════════════════════════════════════════"
if [ $LEAK_DETECTED -eq 0 ]; then
  echo "✅ 50회 반복 — 누수 없음"
else
  echo "❌ 누수 감지: $LEAK_DETECTED건"
  echo "상세 분석 필요"
fi
echo "════════════════════════════════════════"
```

#### 성공 기준
```
✅ 50회 반복 완료
✅ 포트 누수: 0건
✅ 프로세스 누수: 0건
✅ 파일 핸들 누수: 0건
✅ 상태 레지스트리 누수: 0건

실패 기준:
❌ 누수 1건 이상 감지 → 버그 조사 필수
```

#### 왜 중요한가?
```
멀티테넌트 플랫폼에서 가장 흔한 버그:

create × 100 (1시간)
 ↓
누적 누수 (포트 부족)
 ↓
신규 서비스 생성 불가
 ↓
플랫폼 마비

이 테스트로 조기 발견 가능
```

---

## 실행 계획 (우선순위 정렬)

### 일정 (P0 먼저, P1 병행)

#### P0 (운영 신뢰성)
| 날짜 | 항목 | 예상 시간 | 우선순위 |
|------|------|---------|---------|
| 2026-05-24 | 반복성 테스트 (10회) | 30분 | ⭐⭐⭐ |
| 2026-05-25 | 리소스 누수 (50회) | 1시간 | ⭐⭐⭐ |
| 2026-05-26 | 재부팅 테스트 | 30분 | ⭐⭐⭐ |
| 2026-05-27~30 | 장시간 안정성 (24h) | 지속 | ⭐⭐⭐ |

#### P1 (운영 품질, P0 병행)
| 날짜 | 항목 | 예상 시간 |
|------|------|---------|
| 2026-05-25 | 로그 격리 검증 | 20분 |
| 2026-05-26 | 포트 재할당 | 20분 |

#### 최종화
| 날짜 | 항목 | 예상 시간 |
|------|------|---------|
| 2026-05-31 | 결과 정리 + 리포트 | 1시간 |

### 자동화 스크립트
```
tests/
├── durability-repeatability.sh       # 1️⃣ (P0)
├── durability-resource-leak.sh       # 6️⃣ (P0) NEW
├── durability-reboot.sh              # 2️⃣ (P0)
├── durability-longterm.sh            # 5️⃣ (P0)
├── durability-log-isolation.sh       # 3️⃣ (P1)
└── durability-port-reassign.sh       # 4️⃣ (P1)
```

---

## 성공 기준

**Phase 4-4 PASS**: 모든 항목 ✅

### P0 (운영 신뢰성) — 모두 필수
```
✅ 반복성: 10/10 성공
✅ 재부팅: 포트/프로세스 복구 가능
✅ 장시간: 24h 무중단 운영
✅ 리소스 누수: 50회 반복 누수 0건
```

### P1 (운영 품질) — 모두 필수
```
✅ 로그: 교차 오염 없음
✅ 포트: 재할당 정상
```

**최종 PASS**: P0 4/4 + P1 2/2 = 6/6

---

## 실패 시 조치

### 반복성 실패
```
→ 원인 분석 (포트 미해제? 프로세스 좀비?)
→ 자동화 스크립트 개선
→ 재테스트
```

### 재부팅 실패
```
→ 자동 재시작 메커니즘 추가? (systemd/PM2)
→ 또는 수동 복구 절차 문서화
```

### 로그 오염
```
→ 로그 파일 경로 정규화
→ 각 서비스별 고유 로그 디렉토리
```

### 포트 재할당 실패
```
→ netstat 기반 강제 해제 메커니즘
→ TIME_WAIT 상태 처리
```

### 장시간 안정성 실패
```
→ 메모리 누수 분석 (heapdump)
→ 리소스 정리 로직 추가
```

---

## 최종 결과물

**문서**: DURABILITY_REPORT.md
```
Phase 4-4 내구성 검증 보고서

기간: 2026-05-24 ~ 2026-05-31
결과: PASS / FAIL

항목별 결과:
1. 반복성: 10/10 ✅
2. 재부팅: ✅
3. 로그: ✅
4. 포트: ✅
5. 장시간: ✅

결론: Hive는 운영 환경 진입 가능 ✅
```

---

## 예상 결과

### 성공 시나리오 (확률 70%)
```
✅ Phase 4-4 PASS
→ Hive v0.1.0-alpha 운영 환경 진입 승인
→ Phase 5 (선택적 최적화) 시작
```

### 실패 시나리오 (확률 30%)
```
⚠️ 1-2개 항목 실패
→ 버그 수정 (2-3일)
→ 재테스트 (1일)
→ Phase 4-4-B 재검증
```

---

## 공식 상태 정의

### 현재
```
STEP-015 Phase 4-3
Operational E2E Validation
PASS 후보

증명 사항:
✅ Service Create
✅ Service Deploy
✅ 3개 서비스 동시 운영
✅ 포트/프로세스/상태 격리
✅ 장애 전파 차단
✅ 재시작 성공
```

### 다음 게이트
```
STEP-015-4-4 Phase 4-4
Durability Validation

6개 검증 항목:
① 반복성 (P0)
② 재부팅 (P0)
③ 장시간 (P0)
④ 리소스 누수 (P0) ← NEW
⑤ 로그 격리 (P1)
⑥ 포트 재할당 (P1)

PASS 조건: 6/6 모두 ✅
```

---

**다음 단계**: Phase 4-4 자동화 테스트 스크립트 작성 (2026-05-25)
