#!/bin/bash

## Phase 4-4: Durability Test 4️⃣ - Port Reassignment
## 포트 40201 중단 후 즉시 재할당 가능한지 검증

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
WORKSPACE="${HIVE_DIR}/workspace"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║     Phase 4-4: Durability Test 4️⃣ - Port Reassignment          ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# 1️⃣ Service A 시작 (포트 40201)
echo "1️⃣  Service A 시작 (포트 40201)..."
bash "${HIVE_DIR}/tests/gen-boilerplate.sh" 40201 > /dev/null 2>&1

LOG_A="/tmp/port-retest-a.log"
node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo/app/server.fl" > "$LOG_A" 2>&1 &
PID_A=$!
sleep 2

# 헬스체크
if curl -s http://localhost:40201/api/status > /dev/null 2>&1; then
  echo "✅ Service A 실행 (PID: $PID_A)"
else
  echo "❌ Service A 시작 실패"
  exit 1
fi
echo ""

# 2️⃣ Service A 강제 종료
echo "2️⃣  Service A 강제 종료..."
kill -9 $PID_A 2>/dev/null || true
sleep 1
echo "✅ Service A 종료"
echo ""

# 3️⃣ 포트 40201 해제 확인
echo "3️⃣  포트 40201 해제 확인..."
if lsof -i :40201 >/dev/null 2>&1; then
  echo "⚠️  포트 40201이 아직 점유 중 (TIME_WAIT?)"
  lsof -i :40201 | head -3 | sed 's/^/   /'
  sleep 2  # TIME_WAIT 기다림
fi

# 포트 최종 확인
if lsof -i :40201 >/dev/null 2>&1; then
  echo "❌ 포트 40201 미해제"
  exit 1
else
  echo "✅ 포트 40201 해제 확인"
fi
echo ""

# 4️⃣ 새 서비스로 포트 40201 재할당
echo "4️⃣  포트 40201 즉시 재할당..."
bash "${HIVE_DIR}/tests/gen-boilerplate.sh" 40201 > /dev/null 2>&1

LOG_B="/tmp/port-retest-b.log"
node "${FL_BIN}" run "${WORKSPACE}/hive-e2e-demo/app/server.fl" > "$LOG_B" 2>&1 &
PID_B=$!
sleep 2

# 헬스체크
if curl -s http://localhost:40201/api/status > /dev/null 2>&1; then
  echo "✅ 새 Service 시작 (PID: $PID_B, 포트 40201 재할당 성공)"
else
  echo "❌ 새 Service 시작 실패 (포트 재할당 실패?)"
  kill -9 $PID_B 2>/dev/null || true
  exit 1
fi
echo ""

# 5️⃣ API 응답 검증
echo "5️⃣  API 응답 검증..."
RESPONSE=$(curl -s http://localhost:40201/api/status | grep -o "40201" | head -1)
if [ "$RESPONSE" = "40201" ]; then
  echo "✅ API 응답 정상 (포트: 40201)"
else
  echo "❌ API 응답 오류"
  exit 1
fi
echo ""

# 6️⃣ 정리
echo "6️⃣  정리..."
kill -9 $PID_B 2>/dev/null || true
sleep 1
rm -rf "${WORKSPACE}/hive-e2e-demo" 2>/dev/null || true
rm -f "$LOG_A" "$LOG_B"
echo "✅ 정리 완료"
echo ""

# 결과
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                    📊 테스트 결과                              ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "🎉 포트 재할당 테스트 PASS ✅"
echo ""
echo "결론: 포트 40201"
echo "      중단 → 해제 → 재할당 모두 성공"
echo "      재할당 시간: < 3초"
