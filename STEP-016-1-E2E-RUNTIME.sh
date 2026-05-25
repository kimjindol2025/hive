#!/bin/bash

# STEP-016-1: Agent Runtime E2E Tests
# 포트 40300에서 Runtime Server 검증

set -e

PORT=40300
SERVER_FILE="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/agents/runtime-server.fl"
FREELANG="/home/kimjin/freelang-v11/bootstrap.js"

echo "===== STEP-016-1: Agent Runtime Server E2E Tests ====="

# Kill any existing process on port
lsof -i :$PORT | grep -v PID | awk '{print $2}' | xargs kill -9 2>/dev/null || true
sleep 1

# Start server
echo "1. Starting Agent Runtime Server on port $PORT..."
node --stack-size=8192 $FREELANG run $SERVER_FILE > /tmp/agent-runtime.log 2>&1 &
SERVER_PID=$!
sleep 2

# Verify server started
if ! curl -s http://localhost:$PORT/health > /dev/null 2>&1; then
    echo "❌ Server failed to start"
    cat /tmp/agent-runtime.log
    kill $SERVER_PID 2>/dev/null || true
    exit 1
fi
echo "✅ Server started (PID: $SERVER_PID)"

# ==================== CT-1: Basic Prompt ====================
echo ""
echo "CT-1: Basic Prompt Execution"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/api/agents/run \
  -H "Content-Type: application/json" \
  -d '{
    "type": "service_creation",
    "prompt": "Create blog service",
    "context": {
      "count": 1,
      "template": "blog-basic"
    },
    "constraints": {
      "max_concurrent": 1,
      "timeout_sec": 60,
      "rollback_on_failure": false
    }
  }')

RUN_ID=$(echo $RESPONSE | grep -o '"agent_run_id":"[^"]*' | cut -d'"' -f4)
STATUS=$(echo $RESPONSE | grep -o '"status":"[^"]*' | head -1 | cut -d'"' -f4)

if [ -n "$RUN_ID" ] && [ "$STATUS" = "completed" ]; then
    echo "✅ CT-1 PASS: Agent run created (ID: $RUN_ID)"
else
    echo "❌ CT-1 FAIL: Response=$RESPONSE"
fi

# ==================== CT-2: Batch Creation ====================
echo ""
echo "CT-2: Batch Creation (3 Services)"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/api/agents/run \
  -H "Content-Type: application/json" \
  -d '{
    "type": "service_creation",
    "prompt": "Create 3 blog services",
    "context": {
      "count": 3,
      "template": "blog-basic"
    },
    "constraints": {
      "max_concurrent": 3,
      "timeout_sec": 60,
      "rollback_on_failure": false
    }
  }')

RUN_ID=$(echo $RESPONSE | grep -o '"agent_run_id":"[^"]*' | cut -d'"' -f4)
TOTAL_TASKS=$(echo $RESPONSE | grep -o '"total_tasks":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL_TASKS" = "3" ]; then
    echo "✅ CT-2 PASS: Created 3 tasks (Run ID: $RUN_ID)"
else
    echo "❌ CT-2 FAIL: Expected 3 tasks, got $TOTAL_TASKS"
fi

# ==================== CT-3: Status Retrieval ====================
echo ""
echo "CT-3: Status Retrieval"
if [ -n "$RUN_ID" ]; then
    STATUS_RESPONSE=$(curl -s http://localhost:$PORT/api/agents/run/$RUN_ID)
    RETRIEVED_ID=$(echo $STATUS_RESPONSE | grep -o '"agent_run_id":"[^"]*' | cut -d'"' -f4)

    if [ "$RETRIEVED_ID" = "$RUN_ID" ]; then
        echo "✅ CT-3 PASS: Status retrieved correctly"
    else
        echo "❌ CT-3 FAIL: Retrieved ID mismatch"
    fi
else
    echo "⏭️  CT-3 SKIP: No valid Run ID from CT-2"
fi

# ==================== CT-4: History Listing ====================
echo ""
echo "CT-4: History Listing"
HISTORY=$(curl -s "http://localhost:$PORT/api/agents/history?limit=10&offset=0")
TOTAL=$(echo $HISTORY | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL" -ge "2" ]; then
    echo "✅ CT-4 PASS: History contains $TOTAL runs"
else
    echo "❌ CT-4 FAIL: Expected ≥2 runs, got $TOTAL"
fi

# ==================== CT-5: Error Handling ====================
echo ""
echo "CT-5: Error Handling (Unknown Type)"
ERROR_RESPONSE=$(curl -s -X POST http://localhost:$PORT/api/agents/run \
  -H "Content-Type: application/json" \
  -d '{
    "type": "unknown_type",
    "prompt": "Invalid",
    "context": {}
  }')

ERROR_RUN_ID=$(echo $ERROR_RESPONSE | grep -o '"agent_run_id":"[^"]*' | cut -d'"' -f4)
if [ -n "$ERROR_RUN_ID" ]; then
    echo "✅ CT-5 PASS: Error handled gracefully (Run ID: $ERROR_RUN_ID)"
else
    echo "❌ CT-5 FAIL: Error not handled properly"
fi

# ==================== CT-6: Health Check ====================
echo ""
echo "CT-6: Health Check"
HEALTH=$(curl -s http://localhost:$PORT/health)
HEALTH_STATUS=$(echo $HEALTH | grep -o '"status":"[^"]*' | cut -d'"' -f4)

if [ "$HEALTH_STATUS" = "healthy" ]; then
    echo "✅ CT-6 PASS: Server is healthy"
else
    echo "❌ CT-6 FAIL: Server not healthy"
fi

# ==================== CLEANUP ====================
echo ""
echo "===== CLEANUP ====="
kill $SERVER_PID 2>/dev/null || true
wait $SERVER_PID 2>/dev/null || true
sleep 1

echo "✅ All tests completed"
