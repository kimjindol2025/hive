#!/bin/bash

## Phase 4-4: Durability Test 1️⃣ - Repeatability
## 반복 10회 create → deploy → health-check → kill 사이클

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
WORKSPACE="${HIVE_DIR}/workspace"
PORT=40201

TOTAL_RUNS=10
PASSED=0
FAILED=0

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║     Phase 4-4: Durability Test 1️⃣ - Repeatability (10회)       ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

for RUN in $(seq 1 $TOTAL_RUNS); do
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "📌 반복 #$RUN / $TOTAL_RUNS"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

  # 1️⃣ Boilerplate 생성
  echo "   1️⃣  Boilerplate 생성..."
  if ! bash "${HIVE_DIR}/tests/gen-boilerplate.sh" $PORT > /dev/null 2>&1; then
    echo "   ❌ 생성 실패"
    FAILED=$((FAILED + 1))
    continue
  fi
  echo "   ✅ 생성 완료"

  # 2️⃣ 서버 시작
  echo "   2️⃣  서버 시작..."
  LOG_FILE="/tmp/durability-test-${RUN}.log"
  node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo/app/server.fl" > "$LOG_FILE" 2>&1 &
  PID=$!
  sleep 2

  # 프로세스 확인
  if ! kill -0 $PID 2>/dev/null; then
    echo "   ❌ 서버 시작 실패"
    FAILED=$((FAILED + 1))
    continue
  fi
  echo "   ✅ 서버 시작 (PID: $PID)"

  # 3️⃣ 헬스체크
  echo "   3️⃣  헬스체크..."
  RETRY=0
  MAX_RETRY=5
  HEALTH_OK=0

  while [ $RETRY -lt $MAX_RETRY ]; do
    if curl -s "http://localhost:${PORT}/api/status" > /dev/null 2>&1; then
      HEALTH_OK=1
      break
    fi
    RETRY=$((RETRY + 1))
    sleep 1
  done

  if [ $HEALTH_OK -eq 0 ]; then
    echo "   ❌ 헬스체크 실패"
    kill -9 $PID 2>/dev/null || true
    FAILED=$((FAILED + 1))
    continue
  fi
  echo "   ✅ 헬스체크 성공"

  # 4️⃣ 강제 종료
  echo "   4️⃣  강제 종료..."
  kill -9 $PID 2>/dev/null || true
  sleep 1

  # 포트 해제 확인
  if lsof -i :$PORT >/dev/null 2>&1; then
    echo "   ⚠️  포트 미해제 (TIME_WAIT?)"
  else
    echo "   ✅ 포트 해제 확인"
  fi

  # 5️⃣ 정리
  echo "   5️⃣  정리..."
  rm -rf "${WORKSPACE}/hive-e2e-demo" 2>/dev/null || true
  rm -f "$LOG_FILE"
  echo "   ✅ 정리 완료"

  PASSED=$((PASSED + 1))
  echo "✅ 반복 #$RUN 성공"
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                    📊 테스트 결과                              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "   총 실행: $TOTAL_RUNS"
echo "   성공: $PASSED ✅"
echo "   실패: $FAILED ❌"
echo ""

if [ $FAILED -eq 0 ]; then
  echo "🎉 반복성 테스트 PASS ✅"
  echo ""
  echo "결론: $TOTAL_RUNS회 반복 모두 성공"
  echo "      신뢰도: 100%"
  exit 0
else
  echo "⚠️  반복성 테스트 FAIL ❌"
  echo ""
  echo "실패 원인: $FAILED회 실패"
  echo "신뢰도: $((PASSED * 100 / TOTAL_RUNS))%"
  exit 1
fi
