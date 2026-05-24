#!/bin/bash

## Phase 4-4: Durability Test 5️⃣ - Log Isolation
## 각 서비스 로그가 격리되어 있는지 검증 (교차 오염 없음)

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
WORKSPACE="${HIVE_DIR}/workspace"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║      Phase 4-4: Durability Test 5️⃣ - Log Isolation             ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# 1️⃣ 3개 서비스 생성
echo "1️⃣  3개 서비스 생성..."
bash "${HIVE_DIR}/tests/gen-boilerplate.sh" 40201 > /dev/null 2>&1
bash "${HIVE_DIR}/tests/gen-boilerplate.sh" 40202 > /dev/null 2>&1
bash "${HIVE_DIR}/tests/gen-boilerplate.sh" 40203 > /dev/null 2>&1
echo "✅ 생성 완료"
echo ""

# 2️⃣ 각 서비스 실행 (개별 로그)
echo "2️⃣  서비스 실행..."
LOG_A="/tmp/service-a-$(date +%s).log"
LOG_B="/tmp/service-b-$(date +%s).log"
LOG_C="/tmp/service-c-$(date +%s).log"

node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo-a/app/server.fl" > "$LOG_A" 2>&1 &
PID_A=$!
sleep 1

node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo-b/app/server.fl" > "$LOG_B" 2>&1 &
PID_B=$!
sleep 1

node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo/app/server.fl" > "$LOG_C" 2>&1 &
PID_C=$!
sleep 2

echo "✅ 서비스 실행 (A: $PID_A, B: $PID_B, C: $PID_C)"
echo ""

# 3️⃣ API 요청 (로그 생성)
echo "3️⃣  로그 생성 중..."
for i in {1..5}; do
  curl -s http://localhost:40201/api/status > /dev/null 2>&1
  curl -s http://localhost:40202/api/status > /dev/null 2>&1
  curl -s http://localhost:40203/api/status > /dev/null 2>&1
  sleep 0.1
done
echo "✅ 로그 생성 완료"
echo ""

# 4️⃣ 로그 검증
echo "4️⃣  로그 격리 검증..."
echo ""

ISOLATION_PASS=1

echo "=== Service A 로그 ==="
echo "파일: $LOG_A"
head -10 "$LOG_A" | sed 's/^/   /'
echo ""

echo "=== Service B 로그 ==="
echo "파일: $LOG_B"
head -10 "$LOG_B" | sed 's/^/   /'
echo ""

echo "=== Service C 로그 ==="
echo "파일: $LOG_C"
head -10 "$LOG_C" | sed 's/^/   /'
echo ""

# 5️⃣ 교차 오염 확인
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "교차 오염 확인:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# A 로그에 B/C 포트 없나?
if grep -q "40202\|40203" "$LOG_A" 2>/dev/null; then
  echo "❌ Service A 로그에 다른 포트 발견"
  ISOLATION_PASS=0
else
  echo "✅ Service A: 격리됨"
fi

# B 로그에 A/C 포트 없나?
if grep -q "40201\|40203" "$LOG_B" 2>/dev/null; then
  echo "❌ Service B 로그에 다른 포트 발견"
  ISOLATION_PASS=0
else
  echo "✅ Service B: 격리됨"
fi

# C 로그에 A/B 포트 없나?
if grep -q "40201\|40202" "$LOG_C" 2>/dev/null; then
  echo "❌ Service C 로그에 다른 포트 발견"
  ISOLATION_PASS=0
else
  echo "✅ Service C: 격리됨"
fi

echo ""

# 6️⃣ 정리
echo "6️⃣  정리..."
kill -9 $PID_A $PID_B $PID_C 2>/dev/null || true
sleep 1
rm -rf "${WORKSPACE}/hive-e2e-demo"* 2>/dev/null || true
rm -f "$LOG_A" "$LOG_B" "$LOG_C"
echo "✅ 정리 완료"
echo ""

# 결과
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                    📊 테스트 결과                              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

if [ $ISOLATION_PASS -eq 1 ]; then
  echo "🎉 로그 격리 테스트 PASS ✅"
  echo ""
  echo "결론: 3개 서비스 로그 완전 격리"
  echo "      교차 오염: 0건"
  exit 0
else
  echo "⚠️  로그 격리 테스트 FAIL"
  exit 1
fi
