#!/bin/bash

# STEP-020 Cost Tracking E2E Tests

BASE="http://localhost:45006"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=================================================="
echo "STEP-020 Cost Tracking E2E Tests (포트 45006)"
echo "=================================================="
echo ""

# T1: 비용 기록
echo "T1: 비용 기록..."
RESULT=$(curl -s -X POST "$BASE/api/cost/record" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"sess_001","model_id":"claude-sonnet","prompt_tokens":1000,"completion_tokens":500}')
COST_ID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)
TOTAL_COST=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('total_cost',''))" 2>/dev/null)

if [ -n "$COST_ID" ] && [ -n "$TOTAL_COST" ]; then
  echo -e "${GREEN}PASS${NC} (id: $COST_ID, cost: $TOTAL_COST)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
  exit 1
fi
echo ""

# T2: 세션별 비용 조회
echo "T2: 세션별 비용 조회..."
RESULT=$(curl -s "$BASE/api/cost?session_id=sess_001" 2>/dev/null)
COUNT=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

if [ "$COUNT" -ge 1 ]; then
  echo -e "${GREEN}PASS${NC} (count: $COUNT)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (count: $COUNT)"
  ((FAIL++))
fi
echo ""

# T3: 비용 요약
echo "T3: 비용 요약..."
RESULT=$(curl -s "$BASE/api/cost/summary?session_id=sess_001" 2>/dev/null)
TOTAL_TOKENS=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('total_tokens',''))" 2>/dev/null)

if [ "$TOTAL_TOKENS" = "1500" ]; then
  echo -e "${GREEN}PASS${NC} (total_tokens: $TOTAL_TOKENS)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (got: $TOTAL_TOKENS, expected: 1500)"
  ((FAIL++))
fi
echo ""

# T4: 전체 비용 목록
echo "T4: 전체 비용 목록..."
RESULT=$(curl -s "$BASE/api/costs" 2>/dev/null)
LIST_COUNT=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

if [ "$LIST_COUNT" -ge 1 ]; then
  echo -e "${GREEN}PASS${NC} (count: $LIST_COUNT)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (count: $LIST_COUNT)"
  ((FAIL++))
fi
echo ""

# T5: 세션 격리
echo "T5: 세션 격리 검증..."
# Session A에 2건 추가
curl -s -X POST "$BASE/api/cost/record" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"sess_a","model_id":"gpt-4","prompt_tokens":2000,"completion_tokens":1000}' > /dev/null 2>&1

curl -s -X POST "$BASE/api/cost/record" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"sess_a","model_id":"gpt-4","prompt_tokens":500,"completion_tokens":200}' > /dev/null 2>&1

# Session B에 1건 추가
curl -s -X POST "$BASE/api/cost/record" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"sess_b","model_id":"gpt-3.5-turbo","prompt_tokens":1500,"completion_tokens":800}' > /dev/null 2>&1

sleep 1

# Session A 조회 → 3건 (sess_001 1건 + sess_a 2건)
RESULT_A=$(curl -s "$BASE/api/costs" 2>/dev/null)
TOTAL_COUNT=$(echo "$RESULT_A" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

# Session B만 조회 → 1건만
RESULT_B=$(curl -s "$BASE/api/cost?session_id=sess_b" 2>/dev/null)
SESS_B_COUNT=$(echo "$RESULT_B" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

if [ "$TOTAL_COUNT" -ge 3 ] && [ "$SESS_B_COUNT" = "1" ]; then
  echo -e "${GREEN}PASS${NC} (total: $TOTAL_COUNT, sess_b: $SESS_B_COUNT, 격리됨)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (total: $TOTAL_COUNT, sess_b: $SESS_B_COUNT)"
  ((FAIL++))
fi
echo ""

# T6: 헬스 체크
echo "T6: 헬스 체크..."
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
