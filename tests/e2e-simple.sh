#!/bin/bash

## STEP-015: Boilerplate E2E 스크립트 (간소화 버전)
## Boilerplate 생성 → 서버 실행 → 헬스체크 → 모니터링

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
WORKSPACE="${HIVE_DIR}/workspace"
SERVICE_NAME="hive-e2e-demo"
SERVICE_PATH="${WORKSPACE}/${SERVICE_NAME}"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"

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
echo "사용 포트: $PORT"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          🚀 Phase 3: E2E 시연 (간소화 버전)                    ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# ==================== STEP 1: Boilerplate 생성 ====================

echo "📦 STEP 1: Boilerplate 생성..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

cd "${HIVE_DIR}"
bash tests/gen-boilerplate.sh "$PORT"

echo "✅ Boilerplate 생성 완료"
echo ""

# ==================== STEP 2: 설정 파일 검증 ====================

echo "📋 STEP 2: 설정 파일 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/.projectrc.json" ]; then
  echo "❌ .projectrc.json 없음"
  exit 1
fi

if [ ! -f "${SERVICE_PATH}/FREEDOC.fds" ]; then
  echo "❌ FREEDOC.fds 없음"
  exit 1
fi

echo "✅ 설정 파일 검증 완료"
echo "   - .projectrc.json"
echo "   - FREEDOC.fds"
echo ""

# ==================== STEP 3: app/server.fl 검증 ====================

echo "📝 STEP 3: app/server.fl 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/app/server.fl" ]; then
  echo "❌ app/server.fl 없음"
  exit 1
fi

if ! grep -q "server-start ${PORT}" "${SERVICE_PATH}/app/server.fl"; then
  echo "❌ server-start 패턴 없음"
  exit 1
fi

if ! grep -q "server_get" "${SERVICE_PATH}/app/server.fl"; then
  echo "❌ 라우팅 정의 없음"
  exit 1
fi

echo "✅ app/server.fl 검증 완료"
echo "   - server-start 포함"
echo "   - 라우팅 정의 포함"
echo ""

# ==================== STEP 4: 서버 실행 ====================

echo "🚀 STEP 4: 서버 실행..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 기존 프로세스 종료
pkill -f "hive-e2e-demo" 2>/dev/null || true
sleep 1

# 서버 시작 (백그라운드)
echo "FreeLang 서버 시작 중..."
node "${FL_BIN}" run "${SERVICE_PATH}/app/server.fl" > /tmp/hive-e2e-demo.log 2>&1 &
SERVER_PID=$!
echo "프로세스 ID: ${SERVER_PID}"

# 서버 시작 대기
sleep 3

# 서버가 실행 중인지 확인
if ! kill -0 ${SERVER_PID} 2>/dev/null; then
  echo "❌ 서버 시작 실패"
  echo "로그:"
  cat /tmp/hive-e2e-demo.log
  exit 1
fi

echo "✅ 서버 실행 (PID: ${SERVER_PID})"
echo ""

# ==================== STEP 5: 헬스체크 ====================

echo "💚 STEP 5: 헬스체크..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 포트가 오픈될 때까지 대기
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
  echo "❌ 헬스체크 실패: 포트 ${PORT} 응답 없음"
  echo "로그:"
  tail -20 /tmp/hive-e2e-demo.log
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
  echo "${RESPONSE}" | python3 -m json.tool 2>/dev/null | sed 's/^/   /'
else
  echo "❌ API 응답 오류"
  echo "   응답: ${RESPONSE}"
  kill ${SERVER_PID} 2>/dev/null || true
  exit 1
fi

echo "✅ 헬스체크 완료"
echo ""

# ==================== 완료 ====================

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                  ✅ E2E 시연 완료!                            ║"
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
echo "🛑 서버 종료:"
echo "   kill ${SERVER_PID}"
echo ""
