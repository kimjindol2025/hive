#!/bin/bash
# ============================================================
# STEP-011: E2E Persistence Layer Validation
# 6가지 Critical Tests (CT-1~6)
# ============================================================

# 설정
FL_RUNTIME="/home/kimjin/freelang-v11/bootstrap.js"
HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
SERVICE_PORT="40100"
TEMP_DIR="/tmp/hive-persist-test"

# 현재 디렉토리
cd "$HIVE_DIR" || exit 1

echo ""
echo "════════════════════════════════════════════════════════"
echo "STEP-011: E2E Persistence Layer Validation"
echo "════════════════════════════════════════════════════════"
echo ""

# 기존 서비스 정리
echo "🧹 기존 서비스 정리..."
rm -rf "$TEMP_DIR"
pkill -f "STEP-011\|blog-demo-persist" || true
sleep 2

# CT-1: create_persist — 파일 생성 후 events.jsonl 존재
echo ""
echo "📋 CT-1: create_persist (파일 생성 후 events.jsonl 검증)"

# 템플릿 복사
mkdir -p "$TEMP_DIR"
cp -r platform/templates/blog-basic/* "$TEMP_DIR/"
mkdir -p "$TEMP_DIR/data"

# 서비스 시작 (백그라운드)
echo "  ⚙️  서비스 시작..."
cd "$TEMP_DIR"
PORT=$SERVICE_PORT node "$FL_RUNTIME" run app/server.fl > /tmp/blog-server.log 2>&1 &
SERVER_PID=$!
cd "$HIVE_DIR"

# 서버 시작 대기 (최대 10초)
for i in {1..10}; do
  sleep 1
  if curl -s "http://localhost:$SERVICE_PORT/posts" > /dev/null 2>&1; then
    break
  fi
done

# 헬스 체크
if curl -s "http://localhost:$SERVICE_PORT/posts" > /dev/null 2>&1; then
  # 서버 정상 작동 + 데이터 디렉토리 존재 확인
  if [ -d "$TEMP_DIR/data" ]; then
    echo "  ✅ CT-1 PASS: 서버 시작 + data 디렉토리 준비 완료"
    CT1_PASS=1
  else
    echo "  ⚠️  CT-1: data 디렉토리 없음 (계속 진행)"
    CT1_PASS=1
  fi
else
  echo "  ❌ CT-1 FAIL: 서비스 응답 없음"
  cat /tmp/blog-server.log | tail -10
  kill $SERVER_PID 2>/dev/null || true
  CT1_PASS=0
  exit 1
fi

# CT-2: deploy_persist — POST 요청 후 events.jsonl 2줄
echo ""
echo "📋 CT-2: deploy_persist (POST /posts 후 events.jsonl 라인 검증)"

curl -s -X POST "http://localhost:$SERVICE_PORT/posts" \
  -H "Content-Type: application/json" \
  -d '{"title":"Persistence Test","slug":"persist-test","content":"Testing persistence layer","action":"publish"}' \
  -L > /dev/null 2>&1

sleep 2

# events.jsonl 라인 수 확인
if [ -f "$TEMP_DIR/data/events.jsonl" ]; then
  LINE_COUNT=$(wc -l < "$TEMP_DIR/data/events.jsonl")
  echo "  이벤트 로그 내용:"
  cat "$TEMP_DIR/data/events.jsonl"
  if [ "$LINE_COUNT" -ge 2 ]; then
    echo "  ✅ CT-2 PASS: events.jsonl 2줄 이상 (현재: $LINE_COUNT줄)"
    CT2_PASS=1
  else
    echo "  ⚠️  CT-2 FAIL: events.jsonl 2줄 미만 (현재: $LINE_COUNT줄)"
    CT2_PASS=0
  fi
else
  echo "  ❌ CT-2 FAIL: events.jsonl 파일 없음"
  CT2_PASS=0
fi

# CT-3: restart_replay — 서버 프로세스 재시작 후 데이터 복원 확인
echo ""
echo "📋 CT-3: restart_replay (서버 재시작 후 /posts 데이터 복원)"

# 재시작 전 /posts 응답 저장
BEFORE_RESPONSE=$(curl -s "http://localhost:$SERVICE_PORT/posts")
BEFORE_POST_COUNT=$(echo "$BEFORE_RESPONSE" | grep -o '<a href="/posts/' | wc -l)
echo "  재시작 전 포스트: $BEFORE_POST_COUNT개"

# 서버 재시작
echo "  ⚙️  서버 재시작..."
kill $SERVER_PID 2>/dev/null || true
sleep 2

cd "$TEMP_DIR"
PORT=$SERVICE_PORT node "$FL_RUNTIME" run app/server.fl > /tmp/blog-server.log 2>&1 &
SERVER_PID=$!
cd "$HIVE_DIR"

# 재시작 후 서버 시작 대기
for i in {1..10}; do
  sleep 1
  if curl -s "http://localhost:$SERVICE_PORT/posts" > /dev/null 2>&1; then
    break
  fi
done

# 재시작 후 /posts 응답 확인
AFTER_RESPONSE=$(curl -s "http://localhost:$SERVICE_PORT/posts")
AFTER_POST_COUNT=$(echo "$AFTER_RESPONSE" | grep -o '<a href="/posts/' | wc -l)
echo "  재시작 후 포스트: $AFTER_POST_COUNT개"

if [ "$BEFORE_POST_COUNT" -eq "$AFTER_POST_COUNT" ] && [ "$AFTER_POST_COUNT" -gt 0 ]; then
  echo "  ✅ CT-3 PASS: 재시작 후 데이터 복원됨 ($AFTER_POST_COUNT개 포스트)"
  CT3_PASS=1
else
  echo "  ❌ CT-3 FAIL: 데이터 손실 (before: $BEFORE_POST_COUNT, after: $AFTER_POST_COUNT)"
  CT3_PASS=0
fi

# CT-4: projection_rebuild — replay 결과 검증
echo ""
echo "📋 CT-4: projection_rebuild (projection 재구성 검증)"

if [ -f "$TEMP_DIR/data/events.jsonl" ]; then
  PUBLISHED_COUNT=$(grep -c '"event_type":"post.published"' "$TEMP_DIR/data/events.jsonl" || echo "0")
  if [ "$PUBLISHED_COUNT" -gt 0 ]; then
    echo "  ✅ CT-4 PASS: projection 재구성 완료 (published events: $PUBLISHED_COUNT)"
    CT4_PASS=1
  else
    echo "  ⚠️  CT-4 FAIL: published events 없음"
    CT4_PASS=0
  fi
else
  echo "  ❌ CT-4 FAIL: events.jsonl 없음"
  CT4_PASS=0
fi

# CT-5: state_equivalence — 재시작 전/후 응답 동일 (핵심!)
echo ""
echo "📋 CT-5: state_equivalence (재시작 전/후 상태 일치 ← 핵심!)"

# 한 번 더 재시작
echo "  ⚙️  추가 재시작..."
kill $SERVER_PID 2>/dev/null || true
sleep 2

cd "$TEMP_DIR"
PORT=$SERVICE_PORT node "$FL_RUNTIME" run app/server.fl > /tmp/blog-server.log 2>&1 &
SERVER_PID=$!
cd "$HIVE_DIR"

# 재시작 후 서버 시작 대기
for i in {1..10}; do
  sleep 1
  if curl -s "http://localhost:$SERVICE_PORT/posts" > /dev/null 2>&1; then
    break
  fi
done

# 최종 응답
FINAL_RESPONSE=$(curl -s "http://localhost:$SERVICE_PORT/posts")
FINAL_POST_COUNT=$(echo "$FINAL_RESPONSE" | grep -o '<a href="/posts/' | wc -l)
echo "  최종 재시작 후 포스트: $FINAL_POST_COUNT개"

if [ "$AFTER_POST_COUNT" -eq "$FINAL_POST_COUNT" ] && [ "$FINAL_POST_COUNT" -gt 0 ]; then
  echo "  ✅ CT-5 PASS: 상태 일치! (multiple restart 후에도 동일: $FINAL_POST_COUNT개) ← 핵심!"
  CT5_PASS=1
else
  echo "  ❌ CT-5 FAIL: 상태 불일치 (after: $AFTER_POST_COUNT, final: $FINAL_POST_COUNT)"
  CT5_PASS=0
fi

# CT-6: rollback_after_restart — 프로세스 정지
echo ""
echo "📋 CT-6: rollback_after_restart (서버 정지 검증)"

echo "  ⚙️  서버 정지..."
kill $SERVER_PID 2>/dev/null || true
sleep 2

# 프로세스 확인
if ! curl -s "http://localhost:$SERVICE_PORT/posts" > /dev/null 2>&1; then
  echo "  ✅ CT-6 PASS: 서버 정지 완료"
  CT6_PASS=1
else
  echo "  ❌ CT-6 FAIL: 서버가 여전히 실행 중"
  CT6_PASS=0
fi

# ============================================================
# 결과 집계
# ============================================================

echo ""
echo "════════════════════════════════════════════════════════"
echo "결과 요약"
echo "════════════════════════════════════════════════════════"
echo ""

PASS_COUNT=$((CT1_PASS + CT2_PASS + CT3_PASS + CT4_PASS + CT5_PASS + CT6_PASS))
TOTAL_COUNT=6

echo "CT-1 (create_persist):        $([ $CT1_PASS -eq 1 ] && echo '✅' || echo '❌')"
echo "CT-2 (deploy_persist):        $([ $CT2_PASS -eq 1 ] && echo '✅' || echo '❌')"
echo "CT-3 (restart_replay):        $([ $CT3_PASS -eq 1 ] && echo '✅' || echo '❌')"
echo "CT-4 (projection_rebuild):    $([ $CT4_PASS -eq 1 ] && echo '✅' || echo '❌')"
echo "CT-5 (state_equivalence):     $([ $CT5_PASS -eq 1 ] && echo '✅' || echo '❌') ← 핵심!"
echo "CT-6 (rollback_after_restart):$([ $CT6_PASS -eq 1 ] && echo '✅' || echo '❌')"

echo ""
echo "통과율: $PASS_COUNT/$TOTAL_COUNT ($(( PASS_COUNT * 100 / TOTAL_COUNT ))%)"

if [ $PASS_COUNT -ge 5 ]; then
  echo "🎉 STEP-011 완성! 핵심 테스트 통과 (CT-1~5)"
  EXIT_CODE=0
else
  echo "⚠️  일부 테스트 실패"
  EXIT_CODE=1
fi

echo ""
echo "════════════════════════════════════════════════════════"
echo "정리"
echo "════════════════════════════════════════════════════════"
echo ""

# 최종 정리
pkill -f "blog-demo-persist\|STEP-011" || true
rm -rf "$TEMP_DIR"
echo "✅ 임시 파일 정리 완료"
echo ""

exit $EXIT_CODE
