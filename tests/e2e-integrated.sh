#!/bin/bash

## STEP-015-D: 통합 E2E 파이프라인 (직접 프로세스 관리)
## Boilerplate 생성 → 서버 실행 → 헬스체크 → 모니터링 수집

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
WORKSPACE="${HIVE_DIR}/workspace"
SERVICE_NAME="hive-e2e-demo"
SERVICE_PATH="${WORKSPACE}/${SERVICE_NAME}"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
LOG_FILE="/tmp/hive-e2e-demo-${$}.log"

# 동적 포트 할당
find_available_port() {
  local port=40200
  while [ $port -lt 40300 ]; do
    if ! lsof -i :$port >/dev/null 2>&1; then
      echo $port
      return 0
    fi
    port=$((port + 1))
  done
  echo "포트 할당 실패" >&2; exit 1
}

PORT=$(find_available_port)

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          🚀 Phase 3: 통합 E2E 파이프라인                       ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# ==================== STEP 1: Boilerplate 생성 ====================

echo "📦 STEP 1: Boilerplate 생성 (포트 $PORT)..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

cd "${HIVE_DIR}"
bash tests/gen-boilerplate.sh "$PORT"

echo "✅ Boilerplate 생성 완료"
echo "   경로: ${SERVICE_PATH}"
echo ""

# ==================== STEP 2: 설정 검증 ====================

echo "📋 STEP 2: 설정 파일 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/.projectrc.json" ] || [ ! -f "${SERVICE_PATH}/FREEDOC.fds" ]; then
  echo "❌ 설정 파일 없음"
  exit 1
fi

echo "✅ 설정 파일 검증 완료"
echo ""

# ==================== STEP 3: 서버 코드 검증 ====================

echo "📝 STEP 3: app/server.fl 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/app/server.fl" ]; then
  echo "❌ app/server.fl 없음"
  exit 1
fi

if ! grep -q "server-start ${PORT}" "${SERVICE_PATH}/app/server.fl"; then
  echo "❌ server-start ${PORT} 패턴 없음"
  exit 1
fi

if ! grep -q "server_get" "${SERVICE_PATH}/app/server.fl"; then
  echo "❌ 라우팅 정의 없음"
  exit 1
fi

echo "✅ app/server.fl 검증 완료"
echo ""

# ==================== STEP 4: 서버 실행 ====================

echo "🚀 STEP 4: 서버 시작..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 기존 프로세스 정리
pkill -f "hive-e2e-demo" 2>/dev/null || true
sleep 1

# 서버 시작 (백그라운드)
node "${FL_BIN}" run "${SERVICE_PATH}/app/server.fl" > "$LOG_FILE" 2>&1 &
SERVER_PID=$!
echo "프로세스 ID: ${SERVER_PID}"

# 서버 시작 대기
sleep 2

# 프로세스 확인
if ! kill -0 ${SERVER_PID} 2>/dev/null; then
  echo "❌ 서버 시작 실패"
  tail -20 "$LOG_FILE"
  exit 1
fi

echo "✅ 서버 실행 (PID: ${SERVER_PID})"
echo ""

# ==================== STEP 5: 헬스체크 ====================

echo "💚 STEP 5: 헬스체크..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 포트 대기
RETRY=0
MAX_RETRY=5
while [ $RETRY -lt $MAX_RETRY ]; do
  if curl -s "http://localhost:${PORT}/" > /dev/null 2>&1; then
    echo "✅ 포트 ${PORT} 응답 확인"
    break
  fi
  echo "⏳ 서버 시작 대기 중... (${RETRY}/${MAX_RETRY})"
  sleep 1
  RETRY=$((RETRY + 1))
done

if [ $RETRY -eq $MAX_RETRY ]; then
  echo "❌ 헬스체크 실패"
  tail -20 "$LOG_FILE"
  kill ${SERVER_PID} 2>/dev/null || true
  exit 1
fi

# GET / 테스트
echo ""
echo "GET / 테스트..."
RESPONSE=$(curl -s "http://localhost:${PORT}/")
if echo "${RESPONSE}" | grep -q "hive-e2e-demo"; then
  echo "✅ GET / → 200 OK"
else
  echo "❌ GET / 응답 오류"
  kill ${SERVER_PID} 2>/dev/null || true
  exit 1
fi

# GET /api/status 테스트
echo ""
echo "GET /api/status 테스트..."
RESPONSE=$(curl -s "http://localhost:${PORT}/api/status")
if echo "${RESPONSE}" | grep -q "running"; then
  echo "✅ GET /api/status → 200 OK"
  echo "   응답:"
  echo "${RESPONSE}" | python3 -m json.tool 2>/dev/null | sed 's/^/   /' || echo "   $RESPONSE"
else
  echo "❌ API 응답 오류"
  echo "   응답: ${RESPONSE}"
  kill ${SERVER_PID} 2>/dev/null || true
  exit 1
fi

echo "✅ 헬스체크 완료"
echo ""

# ==================== STEP 6: 모니터링 메트릭 수집 ====================

echo "📊 STEP 6: 모니터링 정보 수집..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 프로세스 정보
echo "프로세스 정보:"
ps aux | grep "node.*bootstrap.js.*hive-e2e-demo" | grep -v grep || echo "   (프로세스 없음)"
echo ""

# 포트 정보
echo "포트 정보:"
netstat -tuln 2>/dev/null | grep ":${PORT}" || echo "   (포트 정보 없음)"
echo ""

# 로그 확인
echo "최근 로그 (5줄):"
tail -5 "$LOG_FILE" | sed 's/^/   /'
echo ""

echo "✅ 모니터링 정보 수집 완료"
echo ""

# ==================== 완료 ====================

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║              ✅ 통합 E2E 파이프라인 완료!                      ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📍 생성된 앱:"
echo "   서비스명: ${SERVICE_NAME}"
echo "   포트: ${PORT}"
echo "   경로: ${SERVICE_PATH}"
echo "   프로세스 ID: ${SERVER_PID}"
echo ""
echo "🔗 접속:"
echo "   웹: http://localhost:${PORT}/"
echo "   API: http://localhost:${PORT}/api/status"
echo ""
echo "📋 로그:"
echo "   ${LOG_FILE}"
echo ""
echo "🛑 서버 종료:"
echo "   kill ${SERVER_PID}"
echo ""
