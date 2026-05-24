#!/bin/bash

## STEP-015: Phase 3 E2E 시연 통합 파이프라인 (Boilerplate E2E 스크립트)
## Boilerplate 생성 → PM2 배포 → 헬스체크 → 모니터링

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
WORKSPACE="${HIVE_DIR}/workspace"
SERVICE_NAME="hive-e2e-demo"
SERVICE_PATH="${WORKSPACE}/${SERVICE_NAME}"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║          🚀 Phase 3: E2E 시연 통합 파이프라인 시작             ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# ==================== STEP 1: Boilerplate 생성 ====================

echo "📦 STEP 1: Boilerplate 생성..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 기존 데모 앱 정리
if [ -d "${SERVICE_PATH}" ]; then
  echo "⚠️  기존 ${SERVICE_NAME} 정리 중..."
  rm -rf "${SERVICE_PATH}"
fi

# Boilerplate 생성
cd "${HIVE_DIR}"
echo "boilerplate 생성 실행 중..."
bash tests/gen-boilerplate.sh

# 생성 확인
if [ ! -d "${SERVICE_PATH}" ]; then
  echo "❌ Boilerplate 생성 실패"
  exit 1
fi

echo "✅ Boilerplate 생성 완료"
echo "   경로: ${SERVICE_PATH}"
echo ""

# ==================== STEP 2: .projectrc.json 검증 ====================

echo "📋 STEP 2: 설정 파일 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/.projectrc.json" ]; then
  echo "❌ .projectrc.json 없음"
  exit 1
fi

PORT=$(grep "port" "${SERVICE_PATH}/.projectrc.json" | grep -o '[0-9]\{4,5\}' | head -1)
echo "포트: ${PORT}"

if [ -f "${SERVICE_PATH}/FREEDOC.fds" ]; then
  echo "✅ FREEDOC.fds 생성됨"
else
  echo "❌ FREEDOC.fds 없음"
  exit 1
fi

echo "✅ 설정 파일 검증 완료"
echo ""

# ==================== STEP 3: app/server.fl 검증 ====================

echo "📝 STEP 3: app/server.fl 검증..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -f "${SERVICE_PATH}/app/server.fl" ]; then
  echo "❌ app/server.fl 없음"
  exit 1
fi

if grep -q "server-start ${PORT}" "${SERVICE_PATH}/app/server.fl"; then
  echo "✅ server-start ${PORT} 확인됨"
else
  echo "❌ server-start 패턴 없음"
  exit 1
fi

if grep -q "server_get" "${SERVICE_PATH}/app/server.fl"; then
  echo "✅ 라우팅 정의 확인됨"
else
  echo "❌ 라우팅 정의 없음"
  exit 1
fi

echo "✅ app/server.fl 검증 완료"
echo ""

# ==================== STEP 4: PM2 배포 ====================

echo "🚀 STEP 4: PM2 배포..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 기존 프로세스 정리
pm2 delete "${SERVICE_NAME}" 2>/dev/null || true

# PM2 시작
echo "PM2 시작 중: ${SERVICE_NAME} on port ${PORT}..."
pm2 start "${FL_BIN}" \
  --name "${SERVICE_NAME}" \
  --interpreter "node" \
  -- run "${SERVICE_PATH}/app/server.fl" 2>&1 | grep -E "started|error|online"

# 상태 확인
sleep 2
STATUS=$(pm2 show "${SERVICE_NAME}" 2>/dev/null | grep "status" | awk '{print $NF}')
if [ "${STATUS}" != "online" ]; then
  echo "❌ PM2 시작 실패 (status: ${STATUS})"
  pm2 logs "${SERVICE_NAME}" | tail -20
  exit 1
fi

echo "✅ PM2 배포 완료"
echo "   프로세스: ${SERVICE_NAME}"
echo "   상태: ${STATUS}"
echo ""

# ==================== STEP 5: 헬스체크 ====================

echo "💚 STEP 5: 헬스체크..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 포트가 오픈될 때까지 대기
RETRY=0
MAX_RETRY=10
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
  pm2 logs "${SERVICE_NAME}" | tail -20
  exit 1
fi

# GET /api/status 테스트
echo "API 상태 확인 중..."
RESPONSE=$(curl -s "http://localhost:${PORT}/api/status")
if echo "${RESPONSE}" | grep -q "running"; then
  echo "✅ GET /api/status → 200 OK"
  echo "   응답: ${RESPONSE}"
else
  echo "❌ API 응답 오류"
  echo "   응답: ${RESPONSE}"
  exit 1
fi

echo "✅ 헬스체크 완료"
echo ""

# ==================== STEP 6: 모니터링 정보 수집 ====================

echo "📊 STEP 6: 모니터링 정보..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

echo "PM2 상세 정보:"
pm2 show "${SERVICE_NAME}" | head -20

echo ""
echo "최근 로그:"
pm2 logs "${SERVICE_NAME}" --lines 5 --err 2>/dev/null || echo "(로그 없음)"

echo "✅ 모니터링 정보 수집 완료"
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
echo ""
echo "🔗 접속:"
echo "   웹: http://localhost:${PORT}/"
echo "   API: http://localhost:${PORT}/api/status"
echo ""
echo "📋 관리 명령어:"
echo "   상태: pm2 show ${SERVICE_NAME}"
echo "   로그: pm2 logs ${SERVICE_NAME}"
echo "   중지: pm2 stop ${SERVICE_NAME}"
echo "   재시작: pm2 restart ${SERVICE_NAME}"
echo "   삭제: pm2 delete ${SERVICE_NAME}"
echo ""
