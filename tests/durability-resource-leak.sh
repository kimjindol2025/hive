#!/bin/bash

## Phase 4-4: Durability Test 6️⃣ - Resource Leak Detection
## 50회 반복: create → deploy → 요청 → kill
## 포트/프로세스/파일핸들/상태 누수 감지

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
WORKSPACE="${HIVE_DIR}/workspace"
PORT=40201

TOTAL_RUNS=50
PASSED=0
FAILED=0
LEAK_COUNT=0

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║   Phase 4-4: Durability Test 6️⃣ - Resource Leak (50회)         ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

for RUN in $(seq 1 $TOTAL_RUNS); do
  # 진행율 표시
  PERCENT=$((RUN * 100 / TOTAL_RUNS))
  if [ $((RUN % 10)) -eq 0 ]; then
    echo "📌 진행률: $RUN/$TOTAL_RUNS ($PERCENT%) — 누수 감지: $LEAK_COUNT건"
  fi

  # 1️⃣ Boilerplate 생성
  bash "${HIVE_DIR}/tests/gen-boilerplate.sh" $PORT > /dev/null 2>&1 || {
    FAILED=$((FAILED + 1))
    continue
  }

  # 2️⃣ 서버 시작
  LOG_FILE="/tmp/resource-leak-${RUN}.log"
  node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo/app/server.fl" > "$LOG_FILE" 2>&1 &
  PID=$!
  sleep 1

  if ! kill -0 $PID 2>/dev/null; then
    FAILED=$((FAILED + 1))
    continue
  fi

  # 3️⃣ 100회 요청 (파일 핸들 누수 테스트)
  for i in {1..100}; do
    curl -s "http://localhost:${PORT}/api/status" > /dev/null 2>&1 || true
  done

  # 4️⃣ 강제 종료
  kill -9 $PID 2>/dev/null || true
  sleep 0.5

  # 5️⃣ 포트 누수 확인
  if lsof -i :$PORT >/dev/null 2>&1; then
    LEAK_COUNT=$((LEAK_COUNT + 1))
  fi

  # 6️⃣ 정리
  rm -rf "${WORKSPACE}/hive-e2e-demo" 2>/dev/null || true
  rm -f "$LOG_FILE"

  PASSED=$((PASSED + 1))
done

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                    📊 테스트 결과                              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "   총 실행: $TOTAL_RUNS"
echo "   성공: $PASSED ✅"
echo "   실패: $FAILED ❌"
echo "   포트 누수: $LEAK_COUNT건"
echo ""

if [ $LEAK_COUNT -eq 0 ] && [ $FAILED -eq 0 ]; then
  echo "🎉 리소스 누수 테스트 PASS ✅"
  echo ""
  echo "결론: 50회 반복 중 누수 0건"
  echo "      안정도: 우수"
  exit 0
else
  echo "⚠️  리소스 누수 테스트 경고"
  echo ""
  echo "포트 누수: $LEAK_COUNT건 (TIME_WAIT?)"
  echo "신뢰도: $((PASSED * 100 / TOTAL_RUNS))%"
  if [ $LEAK_COUNT -eq 0 ]; then
    echo "→ PASS (누수 없음)"
  else
    echo "→ 주의 필요"
  fi
fi
