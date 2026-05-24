#!/bin/bash
# ============================================================
# STEP-010: E2E Platform Demo
# 8가지 Critical Tests + 시간 측정 + 결과 집계
# ============================================================

set -e

# 설정
FL_RUNTIME="/home/kimjin/freelang-v11/bootstrap.js"
E2E_RUNNER="platform/e2e-blog-demo.fl"
HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"

# 현재 디렉토리 변경
cd "$HIVE_DIR" || exit 1

echo ""
echo "════════════════════════════════════════════════════════"
echo "STEP-010: E2E Platform Demo"
echo "════════════════════════════════════════════════════════"
echo ""

# 사전 확인
echo "📋 사전 확인..."
if [ ! -f "$E2E_RUNNER" ]; then
  echo "❌ E2E 러너 파일 없음: $E2E_RUNNER"
  exit 1
fi

if [ ! -d "platform/templates/blog-basic" ]; then
  echo "❌ blog-basic 템플릿 없음"
  exit 1
fi

echo "✅ 모든 파일 준비 완료"
echo ""

# 시간 측정 시작
START_TIME=$(date +%s)
echo "⏱️  시작: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# E2E 테스트 실행
echo "🚀 E2E 테스트 실행 중..."
echo ""

if node "$FL_RUNTIME" run "$E2E_RUNNER"; then
  E2E_EXIT_CODE=0
else
  E2E_EXIT_CODE=$?
fi

echo ""

# 시간 측정 종료
END_TIME=$(date +%s)
ELAPSED=$((END_TIME - START_TIME))

# 결과 요약
echo ""
echo "════════════════════════════════════════════════════════"
echo "결과 요약"
echo "════════════════════════════════════════════════════════"
echo ""
echo "⏱️  실행 시간: ${ELAPSED}초 (목표: < 300초)"

if [ $ELAPSED -lt 300 ]; then
  echo "✅ 5분 이내 완료"
else
  echo "⚠️  5분 초과 ($(( ELAPSED / 60 ))분 $((ELAPSED % 60))초)"
fi

echo ""
echo "📝 로그 위치:"
echo "   - /tmp/hive-deploy.log (배포 로그)"
echo "   - /tmp/hive-service-events.log (서비스 이벤트)"
echo ""

if [ $E2E_EXIT_CODE -eq 0 ]; then
  echo "🎉 E2E 테스트 완료"
else
  echo "⚠️  E2E 테스트 중 오류 발생"
fi

echo ""
echo "════════════════════════════════════════════════════════"
echo "끝: $(date '+%Y-%m-%d %H:%M:%S')"
echo "════════════════════════════════════════════════════════"
echo ""

exit $E2E_EXIT_CODE
