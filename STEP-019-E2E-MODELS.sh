#!/bin/bash

# ===== STEP-019: Model Registry E2E Tests =====
PORT=40313

# ==================== SETUP ====================
echo "1. Starting Model Registry Server on port $PORT..."

# Create data directory
mkdir -p /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/models/data

# Start server
node /home/kimjin/freelang-v11/bootstrap.js run /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/models/model-registry.fl > /tmp/model-registry.log 2>&1 &
SERVER_PID=$!
sleep 3

if lsof -i :$PORT >/dev/null 2>&1; then
    echo "✅ Server started (PID: $SERVER_PID)"
else
    echo "❌ Server failed to start"
    cat /tmp/model-registry.log
    exit 1
fi

# ==================== CT-1: Register Model ====================
echo ""
echo "CT-1: Register Model"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/models \
  -H "Content-Type: application/json" \
  -d '{
    "name": "claude-haiku-4-5",
    "provider": "anthropic",
    "cost_per_1k_input": 0.00025,
    "cost_per_1k_output": 0.00125,
    "max_tokens": 200000,
    "latency_ms": 150,
    "tags": ["fast", "cheap"]
  }')

STATUS=$(echo "$RESPONSE" | grep -o '"status":"[^"]*' | head -1 | cut -d'"' -f4)
MODEL_ID=$(echo "$RESPONSE" | grep -o '"id":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$STATUS" = "created" ] && [ -n "$MODEL_ID" ]; then
    echo "✅ CT-1 PASS: Model registered (id: $MODEL_ID)"
else
    echo "❌ CT-1 FAIL: Response=$RESPONSE"
fi

# ==================== CT-2: Multiple Registrations ====================
echo ""
echo "CT-2: Register 3 Models"
for i in 2 3; do
    curl -s -X POST http://localhost:$PORT/models \
      -H "Content-Type: application/json" \
      -d "{
        \"name\": \"claude-sonnet-$i\",
        \"provider\": \"anthropic\",
        \"cost_per_1k_input\": 0.003,
        \"cost_per_1k_output\": 0.015,
        \"max_tokens\": 200000,
        \"latency_ms\": 250,
        \"tags\": [\"balanced\"]
      }" > /dev/null
done

TOTAL=$(curl -s "http://localhost:$PORT/models" | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL" = "3" ]; then
    echo "✅ CT-2 PASS: 3 models registered"
else
    echo "❌ CT-2 FAIL: Expected total=3, got total=$TOTAL"
fi

# ==================== CT-3: List Models ====================
echo ""
echo "CT-3: List Models"
RESPONSE=$(curl -s "http://localhost:$PORT/models")
MODELS=$(echo "$RESPONSE" | grep -o '"models":\[' | wc -l)
TOTAL=$(echo "$RESPONSE" | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$MODELS" = "1" ] && [ "$TOTAL" = "3" ]; then
    echo "✅ CT-3 PASS: 3 models listed"
else
    echo "❌ CT-3 FAIL: Response=$RESPONSE"
fi

# ==================== CT-4: Get Model by ID ====================
echo ""
echo "CT-4: Get Model by ID"
RESPONSE=$(curl -s "http://localhost:$PORT/models/model-1")
NAME=$(echo "$RESPONSE" | grep -o '"name":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$NAME" = "claude-haiku-4-5" ]; then
    echo "✅ CT-4 PASS: Model retrieved"
else
    echo "❌ CT-4 FAIL: Response=$RESPONSE"
fi

# ==================== CT-5: Route Model (Speed Priority) ====================
echo ""
echo "CT-5: Route Model - Speed Priority"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/models/route \
  -H "Content-Type: application/json" \
  -d '{
    "priority": "speed",
    "max_cost": 0.004
  }')

ROUTED_ID=$(echo "$RESPONSE" | grep -o '"id":"[^"]*' | head -1 | cut -d'"' -f4)
ROUTED_NAME=$(echo "$RESPONSE" | grep -o '"name":"[^"]*' | head -1 | cut -d'"' -f4)

if [ -n "$ROUTED_ID" ] && [ -n "$ROUTED_NAME" ]; then
    echo "✅ CT-5 PASS: Model routed (id: $ROUTED_ID, name: $ROUTED_NAME)"
else
    echo "❌ CT-5 FAIL: Response=$RESPONSE"
fi

# ==================== CT-6: Update Model ====================
echo ""
echo "CT-6: Update Model Status"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/models/model-2 \
  -H "Content-Type: application/json" \
  -d '{
    "status": "inactive"
  }')

UPDATE_STATUS=$(echo "$RESPONSE" | grep -o '"status":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$UPDATE_STATUS" = "updated" ]; then
    echo "✅ CT-6 PASS: Model updated"
else
    echo "❌ CT-6 FAIL: Response=$RESPONSE"
fi

# ==================== CLEANUP ====================
echo ""
echo "===== CLEANUP ====="
kill $SERVER_PID 2>/dev/null || true
wait $SERVER_PID 2>/dev/null || true
sleep 1

echo "✅ All tests completed"
