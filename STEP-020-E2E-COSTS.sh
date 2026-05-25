#!/bin/bash

# ===== STEP-020: Cost Tracker E2E Tests =====
PORT=40314

# ==================== SETUP ====================
echo "1. Starting Cost Tracker Server on port $PORT..."

# Create data directory
mkdir -p /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/costs/data

# Start server
node /home/kimjin/freelang-v11/bootstrap.js run /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/costs/cost-tracker.fl > /tmp/cost-tracker.log 2>&1 &
SERVER_PID=$!
sleep 3

if lsof -i :$PORT >/dev/null 2>&1; then
    echo "✅ Server started (PID: $SERVER_PID)"
else
    echo "❌ Server failed to start"
    cat /tmp/cost-tracker.log
    exit 1
fi

# ==================== CT-1: Record Usage ====================
echo ""
echo "CT-1: Record Usage"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/costs/record \
  -H "Content-Type: application/json" \
  -d '{
    "session_id": "sess-1",
    "model_id": "model-1",
    "model_name": "claude-haiku-4-5",
    "input_tokens": 1500,
    "output_tokens": 300,
    "cost_per_1k_input": 0.00025,
    "cost_per_1k_output": 0.00125
  }')

COST=$(echo "$RESPONSE" | grep -o '"cost_usd":[0-9.]*' | cut -d':' -f2)

if [ -n "$COST" ]; then
    echo "✅ CT-1 PASS: Usage recorded (cost: $COST USD)"
else
    echo "❌ CT-1 FAIL: Response=$RESPONSE"
fi

# ==================== CT-2: Multiple Records ====================
echo ""
echo "CT-2: Record 3 Usage Events"
for i in 2 3; do
    curl -s -X POST http://localhost:$PORT/costs/record \
      -H "Content-Type: application/json" \
      -d "{
        \"session_id\": \"sess-$i\",
        \"model_id\": \"model-1\",
        \"model_name\": \"claude-haiku-4-5\",
        \"input_tokens\": 1000,
        \"output_tokens\": 200,
        \"cost_per_1k_input\": 0.00025,
        \"cost_per_1k_output\": 0.00125
      }" > /dev/null
done

TOTAL=$(curl -s "http://localhost:$PORT/costs" | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL" = "3" ]; then
    echo "✅ CT-2 PASS: 3 usage events recorded"
else
    echo "❌ CT-2 FAIL: Expected total=3, got total=$TOTAL"
fi

# ==================== CT-3: List Costs ====================
echo ""
echo "CT-3: List Costs"
RESPONSE=$(curl -s "http://localhost:$PORT/costs")
COSTS=$(echo "$RESPONSE" | grep -o '"costs":\[' | wc -l)

if [ "$COSTS" = "1" ] && [ "$TOTAL" = "3" ]; then
    echo "✅ CT-3 PASS: 3 costs listed"
else
    echo "❌ CT-3 FAIL: Response=$RESPONSE"
fi

# ==================== CT-4: Cost Summary ====================
echo ""
echo "CT-4: Cost Summary"
RESPONSE=$(curl -s "http://localhost:$PORT/costs/summary")
TOTAL_COST=$(echo "$RESPONSE" | grep -o '"total_cost":[0-9.]*' | cut -d':' -f2)
RECORD_COUNT=$(echo "$RESPONSE" | grep -o '"record_count":[0-9]*' | cut -d':' -f2)

if [ -n "$TOTAL_COST" ] && [ "$RECORD_COUNT" = "3" ]; then
    echo "✅ CT-4 PASS: Summary calculated (total: $TOTAL_COST USD)"
else
    echo "❌ CT-4 FAIL: Response=$RESPONSE"
fi

# ==================== CT-5: Session Costs ====================
echo ""
echo "CT-5: Session Costs"
RESPONSE=$(curl -s "http://localhost:$PORT/costs/session/sess-1")
SESSION_ID=$(echo "$RESPONSE" | grep -o '"session_id":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$SESSION_ID" = "sess-1" ]; then
    echo "✅ CT-5 PASS: Session costs retrieved"
else
    echo "❌ CT-5 FAIL: Response=$RESPONSE"
fi

# ==================== CT-6: Budget Check ====================
echo ""
echo "CT-6: Budget Check"
# Set budget first
curl -s -X POST http://localhost:$PORT/costs/budget \
  -H "Content-Type: application/json" \
  -d '{"monthly_budget_usd": 0.001}' > /dev/null

RESPONSE=$(curl -s "http://localhost:$PORT/costs/budget-check")
OVER_BUDGET=$(echo "$RESPONSE" | grep -o '"over_budget":[a-z]*' | cut -d':' -f2)

if [ "$OVER_BUDGET" = "true" ]; then
    echo "✅ CT-6 PASS: Budget exceeded detected"
else
    echo "❌ CT-6 FAIL: Expected over_budget=true, got $OVER_BUDGET"
fi

# ==================== CLEANUP ====================
echo ""
echo "===== CLEANUP ====="
kill $SERVER_PID 2>/dev/null || true
wait $SERVER_PID 2>/dev/null || true
sleep 1

echo "✅ All tests completed"
