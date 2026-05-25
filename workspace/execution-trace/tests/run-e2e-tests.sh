#!/bin/bash

# STEP-022 Execution Trace Layer E2E Tests

BASE="http://localhost:45008"
PASS=0
FAIL=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "=================================================="
echo "STEP-022 Execution Trace Layer E2E Tests (45008)"
echo "=================================================="
echo ""

# T1: Event Record
echo "T1: Event Record (단일 이벤트 기록)..."
RESULT=$(curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d '{"trace_id":"trace_001","session_id":"sess_001","service":"inference","action":"infer","duration_ms":450,"cost":0.0012}')

EVENT_ID=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('event_id',''))" 2>/dev/null)

if [ -n "$EVENT_ID" ]; then
  echo -e "${GREEN}PASS${NC} (event_id: $EVENT_ID)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC}"
  ((FAIL++))
fi
echo ""

# T2: Trace Correlation
echo "T2: Trace Correlation (동일 trace_id로 5개 이벤트)..."
TRACE_ID="trace_correlation_$(date +%s%N)"

# 7개의 이벤트 기록 (session → memory → model → inference → cost → response)
curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d "{\"trace_id\":\"$TRACE_ID\",\"parent_event_id\":null,\"session_id\":\"sess_cor_001\",\"service\":\"session\",\"action\":\"create\",\"duration_ms\":50,\"cost\":0}" > /dev/null 2>&1

curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d "{\"trace_id\":\"$TRACE_ID\",\"parent_event_id\":\"ev_session\",\"session_id\":\"sess_cor_001\",\"service\":\"memory\",\"action\":\"search\",\"duration_ms\":100,\"cost\":0.0001}" > /dev/null 2>&1

curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d "{\"trace_id\":\"$TRACE_ID\",\"parent_event_id\":\"ev_session\",\"session_id\":\"sess_cor_001\",\"service\":\"model\",\"action\":\"resolve\",\"duration_ms\":30,\"cost\":0}" > /dev/null 2>&1

curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d "{\"trace_id\":\"$TRACE_ID\",\"parent_event_id\":\"ev_session\",\"session_id\":\"sess_cor_001\",\"service\":\"inference\",\"action\":\"infer\",\"duration_ms\":250,\"cost\":0.001}" > /dev/null 2>&1

curl -s -X POST "$BASE/api/event/record" \
  -H "Content-Type: application/json" \
  -d "{\"trace_id\":\"$TRACE_ID\",\"parent_event_id\":\"ev_inference\",\"session_id\":\"sess_cor_001\",\"service\":\"cost\",\"action\":\"record\",\"duration_ms\":20,\"cost\":0.0005}" > /dev/null 2>&1

sleep 1

# Trace 조회
TRACE_RESULT=$(curl -s "$BASE/api/trace?trace_id=$TRACE_ID" 2>/dev/null)
EVENT_COUNT=$(echo "$TRACE_RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('count',''))" 2>/dev/null)

if [ "$EVENT_COUNT" = "5" ]; then
  echo -e "${GREEN}PASS${NC} (5개 이벤트 연결됨)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (count: $EVENT_COUNT, expected: 5)"
  ((FAIL++))
fi
echo ""

# T3: Parent Event Chain
echo "T3: Parent Event Chain (계층 구조)..."
HIERARCHY=$(echo "$TRACE_RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); events=[e for e in d.get('data',{}).get('events',[]) if e.get('parent_event_id')]; print(len(events))" 2>/dev/null)

if [ "$HIERARCHY" -ge 2 ]; then
  echo -e "${GREEN}PASS${NC} (parent_event_id 있음: $HIERARCHY개)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (parent_event_id 부족)"
  ((FAIL++))
fi
echo ""

# T4: Timeline Query
echo "T4: Timeline Query (시간순 정렬)..."
TIMELINE=$(curl -s "$BASE/api/trace/timeline?trace_id=$TRACE_ID" 2>/dev/null)
TIMELINE_COUNT=$(echo "$TIMELINE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('count',''))" 2>/dev/null)

if [ "$TIMELINE_COUNT" = "5" ]; then
  echo -e "${GREEN}PASS${NC} (timeline $TIMELINE_COUNT개)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (timeline count: $TIMELINE_COUNT)"
  ((FAIL++))
fi
echo ""

# T5: Cost Attribution
echo "T5: Cost Attribution (비용 할당)..."
COST=$(curl -s "$BASE/api/trace/cost?trace_id=$TRACE_ID" 2>/dev/null)
TOTAL_COST=$(echo "$COST" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('data',{}).get('total_cost',''))" 2>/dev/null)

if [ -n "$TOTAL_COST" ] && [ "$(echo "$TOTAL_COST > 0" | bc)" = "1" ]; then
  echo -e "${GREEN}PASS${NC} (total_cost: $TOTAL_COST)"
  ((PASS++))
else
  echo -e "${RED}FAIL${NC} (total_cost: $TOTAL_COST)"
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
