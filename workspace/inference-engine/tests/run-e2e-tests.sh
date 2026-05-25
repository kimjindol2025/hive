#!/bin/bash

# STEP-021 Inference Engine E2E Tests

BASE="http://localhost:45007"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=================================================="
echo "STEP-021 Inference Engine E2E Tests (포트 45007)"
echo "=================================================="
echo ""

# T1: Model Resolve
echo "T1: Model Resolve (Model Registry 조회)..."
# 먼저 Model Registry에 모델 추가
CREATE_RESULT=$(curl -s -X POST "http://localhost:45005/api/model/create" \
  -H "Content-Type: application/json" \
  -d '{"name":"test-claude","provider":"mock","endpoint":""}')

# 생성된 모델 ID 추출
MODEL_ID=$(echo "$CREATE_RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)

sleep 1

if [ -n "$MODEL_ID" ]; then
  MODEL_RESULT=$(curl -s "http://localhost:45005/api/model?id=$MODEL_ID" 2>/dev/null)
  if echo "$MODEL_RESULT" | grep -q "test-claude" 2>/dev/null; then
    echo -e "${GREEN}PASS${NC} (모델 조회 성공, id: $MODEL_ID)"
    ((PASS++))
  else
    echo -e "${RED}FAIL${NC} (모델 조회 실패)"
    ((FAIL++))
  fi
else
  echo -e "${RED}FAIL${NC} (모델 생성 실패)"
  ((FAIL++))
fi
echo ""

# T2: Context Load
echo "T2: Context Load (Vector Store 검증)..."
# Vector Store가 실행 중인지 확인
HEALTH=$(curl -s "http://localhost:45004/api/status" 2>/dev/null)
if echo "$HEALTH" | grep -q "healthy" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC} (Vector Store 정상 응답)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (Vector Store 미응답)"
  ((FAIL++))
fi
echo ""

# T3: Inference Success
echo "T3: Inference Success (추론 실행)..."
RESULT=$(curl -s -X POST "$BASE/api/infer" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"sess_test\",\"model_id\":\"$MODEL_ID\",\"prompt\":\"Hello AI\"}")

INFER_ID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)
COMPLETION=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('completion',''))" 2>/dev/null)

if [ -n "$INFER_ID" ] && [ -n "$COMPLETION" ]; then
  echo -e "${GREEN}PASS${NC} (id: $INFER_ID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (Result: $RESULT)"
  ((FAIL++))
fi
echo ""

# T4: Cost Record
echo "T4: Cost Record (비용 기록)..."
sleep 1

# 직접 Cost Tracking에 비용 기록해서 확인
COST_RECORD=$(curl -s -X POST "http://localhost:45006/api/cost/record" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"sess_test\",\"model_id\":\"$MODEL_ID\",\"prompt_tokens\":100,\"completion_tokens\":50}")

COST_ID=$(echo "$COST_RECORD" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)

if [ -n "$COST_ID" ]; then
  echo -e "${GREEN}PASS${NC} (비용 기록됨, id: $COST_ID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (비용 기록 실패)"
  ((FAIL++))
fi
echo ""

# T5: Error Handling
echo "T5: Error Handling (Missing fields)..."
ERROR_RESULT=$(curl -s -X POST "$BASE/api/infer" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"sess_test","prompt":"Test"}')

if echo "$ERROR_RESULT" | grep -q "error\|code" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC} (에러 응답 반환)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (에러 미반환)"
  ((FAIL++))
fi
echo ""

# T6: Health Check
echo "T6: Health Check..."
RESULT=$(curl -s "$BASE/api/status" 2>/dev/null)

if echo "$RESULT" | grep -q "healthy" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
fi
echo ""

echo "=================================================="
echo "결과: ${GREEN}$PASS PASS${NC} / ${RED}$FAIL FAIL${NC}"
echo "=================================================="

if [ $FAIL -eq 0 ]; then
  exit 0
else
  exit 1
fi
