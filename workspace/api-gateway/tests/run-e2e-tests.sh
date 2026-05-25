#!/bin/bash

# STEP-035 API Gateway E2E Tests

BASE="http://localhost:45000"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo "================================================"
echo "STEP-035 API Gateway E2E Tests (포트 45000-45003)"
echo "================================================"
echo ""

# T1: workspace 생성
echo "T1: workspace 생성..."
RESULT=$(curl -s -X POST "$BASE/api/workspace/create" -H "Content-Type: application/json" -d '{}')
SID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['data']['session_id'])" 2>/dev/null)

if [ -n "$SID" ]; then
  echo -e "${GREEN}PASS${NC} (session: $SID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
  exit 1
fi
echo ""

# T2: workspace 조회 (query parameter)
echo "T2: workspace 메타데이터 조회..."
result=$(curl -s "$BASE/api/workspace?id=$SID" 2>/dev/null)
if echo "$result" | grep -q "session_id" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (result: $result)"
  ((FAIL++))
fi
echo ""

# T3: 빈 터미널 이력
echo "T3: 빈 터미널 이력..."
result=$(curl -s "$BASE/api/terminal-history?id=$SID" 2>/dev/null)
if echo "$result" | grep -q '\[\]' 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (result: $result)"
  ((FAIL++))
fi
echo ""

# T4: 터미널 기록 및 조회
echo "T4: 터미널 기록 및 조회..."
curl -s -X POST "http://localhost:45002/api/terminal/exec" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"$SID\",\"command\":\"echo test\"}" > /dev/null 2>&1
sleep 2
result=$(curl -s "$BASE/api/terminal-history?id=$SID" 2>/dev/null)
if echo "$result" | grep -q "echo test" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (result: $result)"
  ((FAIL++))
fi
echo ""

# T5: 코드 기록 및 조회
echo "T5: 코드 기록 및 조회..."
curl -s -X POST "http://localhost:45003/api/execute" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"$SID\",\"code\":\"(+ 1 2)\"}" > /dev/null 2>&1
sleep 2
result=$(curl -s "$BASE/api/execution-history?id=$SID" 2>/dev/null)
if echo "$result" | grep -q "pending" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (result: $result)"
  ((FAIL++))
fi
echo ""

# T6: 헬스 체크
echo "T6: 헬스 체크..."
result=$(curl -s "$BASE/api/status" 2>/dev/null)
if echo "$result" | grep -q "healthy" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (result: $result)"
  ((FAIL++))
fi

echo ""
echo "================================================"
echo "결과: ${GREEN}$PASS PASS${NC} / ${RED}$FAIL FAIL${NC}"
echo "================================================"

if [ $FAIL -eq 0 ]; then
  exit 0
else
  exit 1
fi
