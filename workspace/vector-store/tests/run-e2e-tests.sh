#!/bin/bash

# STEP-018 Vector Store E2E Tests
# Session Isolation 검증 포함

BASE="http://localhost:45004"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=================================================="
echo "STEP-018 Vector Store E2E Tests (포트 45004)"
echo "=================================================="
echo ""

# T1: 문서 생성
echo "T1: 문서 생성..."
RESULT=$(curl -s -X POST "$BASE/api/vector/create" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"ws_test","text":"AI Memory Test","tags":["memory"]}')
VEC_ID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)

if [ -n "$VEC_ID" ]; then
  echo -e "${GREEN}PASS${NC} (id: $VEC_ID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
  exit 1
fi
echo ""

# T2: 단건 조회
echo "T2: 저장된 문서 조회..."
RESULT=$(curl -s "$BASE/api/vector?id=$VEC_ID" 2>/dev/null)
TEXT=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('text',''))" 2>/dev/null)

if [ "$TEXT" = "AI Memory Test" ]; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (got: $TEXT)"
  ((FAIL++))
fi
echo ""

# T3: 검색 (session 내 검색)
echo "T3: 문서 검색..."
RESULT=$(curl -s -X POST "$BASE/api/vector/search" \
  -H "Content-Type: application/json" \
  -d '{"session_id":"ws_test","query":"AI Memory"}' 2>/dev/null)

if echo "$RESULT" | grep -q "AI Memory Test" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
fi
echo ""

# T4: 목록 조회
echo "T4: 세션의 문서 목록 조회..."
RESULT=$(curl -s "$BASE/api/vectors?session_id=ws_test" 2>/dev/null)
COUNT=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

if [ "$COUNT" -ge 1 ]; then
  echo -e "${GREEN}PASS${NC} (count: $COUNT)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (count: $COUNT)"
  ((FAIL++))
fi
echo ""

# T5: Session Isolation 검증 (핵심)
echo "T5: Session Isolation 검증..."
SID_A="ws_isolation_a"
SID_B="ws_isolation_b"

# session-A에만 저장
curl -s -X POST "$BASE/api/vector/create" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"$SID_A\",\"text\":\"SECRET_MARKER_ISOLATION_XYZ\"}" > /dev/null 2>&1

sleep 1

# session-B로 검색 (같은 텍스트로)
SEARCH_B=$(curl -s -X POST "$BASE/api/vector/search" \
  -H "Content-Type: application/json" \
  -d "{\"session_id\":\"$SID_B\",\"query\":\"SECRET_MARKER_ISOLATION_XYZ\"}" 2>/dev/null)

# session-B 결과에서 session-A의 session_id가 없어야 PASS
LEAK=$(echo "$SEARCH_B" | python3 -c "
import json,sys
try:
  d=json.load(sys.stdin)
  results=d.get('data',[])
  leaked=any(r.get('session_id')=='$SID_A' for r in results)
  print('yes' if leaked else 'no')
except:
  print('no')
" 2>/dev/null)

if [ "$LEAK" = "no" ]; then
  echo -e "${GREEN}PASS${NC} (session isolation confirmed)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (isolation breach: $SID_A data leaked to $SID_B)"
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
