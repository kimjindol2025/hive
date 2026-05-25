#!/bin/bash

# STEP-019 Model Registry E2E Tests

BASE="http://localhost:45005"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=================================================="
echo "STEP-019 Model Registry E2E Tests (포트 45005)"
echo "=================================================="
echo ""

# T1: 모델 생성
echo "T1: 모델 생성..."
RESULT=$(curl -s -X POST "$BASE/api/model/create" \
  -H "Content-Type: application/json" \
  -d '{"name":"claude-sonnet","provider":"anthropic","endpoint":"https://api.anthropic.com"}')
MODEL_ID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('id',''))" 2>/dev/null)

if [ -n "$MODEL_ID" ]; then
  echo -e "${GREEN}PASS${NC} (id: $MODEL_ID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
  exit 1
fi
echo ""

# T2: 단건 조회
echo "T2: 모델 조회..."
RESULT=$(curl -s "$BASE/api/model?id=$MODEL_ID" 2>/dev/null)
NAME=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('name',''))" 2>/dev/null)

if [ "$NAME" = "claude-sonnet" ]; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (got: $NAME)"
  ((FAIL++))
fi
echo ""

# T3: 상태 업데이트
echo "T3: 모델 상태 업데이트..."
RESULT=$(curl -s -X POST "$BASE/api/model/update" \
  -H "Content-Type: application/json" \
  -d "{\"id\":\"$MODEL_ID\",\"status\":\"inactive\"}" 2>/dev/null)
STATUS=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('status',''))" 2>/dev/null)

if [ "$STATUS" = "inactive" ]; then
  echo -e "${GREEN}PASS${NC}"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (got: $STATUS)"
  ((FAIL++))
fi
echo ""

# T4: 목록 조회
echo "T4: 모델 목록 조회..."
RESULT=$(curl -s "$BASE/api/models" 2>/dev/null)
COUNT=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('data',[])))" 2>/dev/null || echo "0")

if [ "$COUNT" -ge 1 ]; then
  echo -e "${GREEN}PASS${NC} (count: $COUNT)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (count: $COUNT)"
  ((FAIL++))
fi
echo ""

# T5: 모델 삭제
echo "T5: 모델 삭제 및 검증..."
# 삭제
curl -s -X POST "$BASE/api/model/delete" \
  -H "Content-Type: application/json" \
  -d "{\"id\":\"$MODEL_ID\"}" > /dev/null 2>&1

sleep 1

# 삭제된 모델 조회 시도 (error 메시지 기대)
RESULT=$(curl -s "$BASE/api/model?id=$MODEL_ID" 2>/dev/null)

if echo "$RESULT" | grep -q "Model not found" 2>/dev/null; then
  echo -e "${GREEN}PASS${NC} (모델 삭제 확인)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (모델이 여전히 존재)"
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
