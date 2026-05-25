#!/bin/bash

# ===== STEP-018: Vector Store E2E Tests =====
PORT=40312

# ==================== SETUP ====================
echo "1. Starting Vector Store Server on port $PORT..."

# Kill any existing servers on this port
lsof -i :$PORT 2>/dev/null | grep -v COMMAND | awk '{print $2}' | xargs -r kill -9 2>/dev/null || true
sleep 2

# Clean up old data and create fresh directory
rm -rf /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/vectors/data
mkdir -p /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/vectors/data

# Start server
node /home/kimjin/freelang-v11/bootstrap.js run /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/vectors/vector-store.fl > /tmp/vector-store.log 2>&1 &
SERVER_PID=$!
sleep 3

if lsof -i :$PORT >/dev/null 2>&1; then
    echo "✅ Server started (PID: $SERVER_PID)"
else
    echo "❌ Server failed to start"
    cat /tmp/vector-store.log
    exit 1
fi

# ==================== CT-1: Embed Prompt ====================
echo ""
echo "CT-1: Embed Prompt"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/vectors/embed \
  -H "Content-Type: application/json" \
  -d '{
    "prompt_id": "prompt-1",
    "content": "blog generator tips for content creators"
  }')

STATUS=$(echo "$RESPONSE" | grep -o '"status":"[^"]*' | cut -d'"' -f4)
DIMENSION=$(echo "$RESPONSE" | grep -o '"dimension":[0-9]*' | cut -d':' -f2)

if [ "$STATUS" = "embedded" ] && [ "$DIMENSION" = "384" ]; then
    echo "✅ CT-1 PASS: Prompt embedded (dimension: 384)"
else
    echo "❌ CT-1 FAIL: Response=$RESPONSE"
fi

# ==================== CT-2: Get Vector ====================
echo ""
echo "CT-2: Get Vector by ID"
RESPONSE=$(curl -s "http://localhost:$PORT/vectors/prompt-1")
PROMPT_ID=$(echo "$RESPONSE" | grep -o '"prompt_id":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$PROMPT_ID" = "prompt-1" ]; then
    echo "✅ CT-2 PASS: Vector retrieved"
else
    echo "❌ CT-2 FAIL: Response=$RESPONSE"
fi

# ==================== CT-3: List Vectors ====================
echo ""
echo "CT-3: List Vectors"
RESPONSE=$(curl -s "http://localhost:$PORT/vectors")
TOTAL=$(echo "$RESPONSE" | grep -o '"total":[0-9]*' | cut -d':' -f2)
VECTORS=$(echo "$RESPONSE" | grep -o '"vectors":\[' | wc -l)

if [ "$TOTAL" = "1" ] && [ "$VECTORS" = "1" ]; then
    echo "✅ CT-3 PASS: 1 vector listed"
else
    echo "❌ CT-3 FAIL: Expected total=1, got total=$TOTAL"
fi

# ==================== CT-4: Search (Single) ====================
echo ""
echo "CT-4: Search Similar Prompts"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/vectors/search \
  -H "Content-Type: application/json" \
  -d '{
    "query": "blog content writing",
    "limit": 5,
    "threshold": 0.3
  }')

RESULTS=$(echo "$RESPONSE" | grep -o '"results":\[' | wc -l)
QUERY=$(echo "$RESPONSE" | grep -o '"query":"[^"]*' | head -1 | cut -d'"' -f4)

if [ "$RESULTS" = "1" ] && [ -n "$QUERY" ]; then
    echo "✅ CT-4 PASS: Search results returned"
else
    echo "❌ CT-4 FAIL: Response=$RESPONSE"
fi

# ==================== CT-5: Multiple Embeds ====================
echo ""
echo "CT-5: Multiple Embeddings"
for i in 2 3; do
    curl -s -X POST http://localhost:$PORT/vectors/embed \
      -H "Content-Type: application/json" \
      -d "{
        \"prompt_id\": \"prompt-$i\",
        \"content\": \"content for prompt $i generative ai\"
      }" > /dev/null
done

TOTAL=$(curl -s "http://localhost:$PORT/vectors" | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL" = "3" ]; then
    echo "✅ CT-5 PASS: 3 vectors embedded"
else
    echo "❌ CT-5 FAIL: Expected 3 vectors, got $TOTAL"
fi

# ==================== CT-6: Ranking ====================
echo ""
echo "CT-6: Similarity Ranking"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/vectors/search \
  -H "Content-Type: application/json" \
  -d '{
    "query": "blog generator writing",
    "limit": 10,
    "threshold": 0.0
  }')

# Check if results have rank field
RANK1=$(echo "$RESPONSE" | grep -o '"rank":1' | wc -l)
RANK2=$(echo "$RESPONSE" | grep -o '"rank":2' | wc -l)

if [ "$RANK1" = "1" ] && [ "$RANK2" = "1" ]; then
    echo "✅ CT-6 PASS: Results ranked correctly"
else
    echo "❌ CT-6 FAIL: Rankings not found"
fi

# ==================== CLEANUP ====================
echo ""
echo "===== CLEANUP ====="
kill $SERVER_PID 2>/dev/null || true
wait $SERVER_PID 2>/dev/null || true
sleep 1

echo "✅ All tests completed"
