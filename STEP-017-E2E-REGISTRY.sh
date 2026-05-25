#!/bin/bash

# ===== STEP-017: Prompt Registry E2E Tests =====
PORT=40310

# ==================== SETUP ====================
echo "1. Starting Prompt Registry Server on port $PORT..."

# Create data directory
mkdir -p /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/registry/data

# Start server
node /home/kimjin/freelang-v11/bootstrap.js run /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/platform/registry/prompt-registry.fl > /tmp/prompt-registry.log 2>&1 &
SERVER_PID=$!
sleep 3

if lsof -i :$PORT >/dev/null 2>&1; then
    echo "✅ Server started (PID: $SERVER_PID)"
else
    echo "❌ Server failed to start"
    cat /tmp/prompt-registry.log
    exit 1
fi

# ==================== CT-1: Create Prompt ====================
echo ""
echo "CT-1: Create Prompt"
RESPONSE=$(curl -s -X POST http://localhost:$PORT/prompts \
  -H "Content-Type: application/json" \
  -d '{
    "name": "blog-generator",
    "category": "content",
    "content": "You are a blog post generator...",
    "tags": ["blog", "generator"]
  }')

PROMPT_ID=$(echo "$RESPONSE" | grep -o '"id":"[^"]*' | head -1 | cut -d'"' -f4)
VERSION=$(echo "$RESPONSE" | grep -o '"version":[0-9]*' | cut -d':' -f2)

if [ -n "$PROMPT_ID" ] && [ "$VERSION" = "1" ]; then
    echo "✅ CT-1 PASS: Prompt created (ID: $PROMPT_ID)"
else
    echo "❌ CT-1 FAIL: Response=$RESPONSE"
fi

# ==================== CT-2: Create Multiple ====================
echo ""
echo "CT-2: Create Multiple Prompts"
for i in 2 3; do
    curl -s -X POST http://localhost:$PORT/prompts \
      -H "Content-Type: application/json" \
      -d "{
        \"name\": \"prompt-$i\",
        \"category\": \"content\",
        \"content\": \"Content for prompt $i\",
        \"tags\": [\"tag$i\"]
      }" > /dev/null
done

TOTAL=$(curl -s "http://localhost:$PORT/prompts?limit=10&offset=0" | grep -o '"total":[0-9]*' | cut -d':' -f2)

if [ "$TOTAL" = "3" ]; then
    echo "✅ CT-2 PASS: Created 3 prompts total"
else
    echo "❌ CT-2 FAIL: Expected 3 prompts, got $TOTAL"
fi

# ==================== CT-3: Get All Prompts ====================
echo ""
echo "CT-3: Get All Prompts"
RESPONSE=$(curl -s "http://localhost:$PORT/prompts?limit=10&offset=0")
ITEMS=$(echo "$RESPONSE" | grep -o '"items":\[' | wc -l)

if [ "$ITEMS" = "1" ]; then
    echo "✅ CT-3 PASS: All prompts retrieved"
else
    echo "❌ CT-3 FAIL: Items array not found"
fi

# ==================== CT-4: Get By ID ====================
echo ""
echo "CT-4: Get Prompt By ID"
if [ -n "$PROMPT_ID" ]; then
    RESPONSE=$(curl -s "http://localhost:$PORT/prompts/$PROMPT_ID")
    RETRIEVED_ID=$(echo "$RESPONSE" | grep -o '"id":"[^"]*' | head -1 | cut -d'"' -f4)

    if [ "$RETRIEVED_ID" = "$PROMPT_ID" ]; then
        echo "✅ CT-4 PASS: Prompt retrieved by ID"
    else
        echo "❌ CT-4 FAIL: Retrieved ID mismatch"
    fi
else
    echo "⏭️  CT-4 SKIP: No valid Prompt ID from CT-1"
fi

# ==================== CT-5: Update Prompt ====================
echo ""
echo "CT-5: Update Prompt (Version Increment)"
if [ -n "$PROMPT_ID" ]; then
    curl -s -X POST "http://localhost:$PORT/prompts/$PROMPT_ID" \
      -H "Content-Type: application/json" \
      -d '{
        "content": "Updated blog generator content..."
      }' > /dev/null

    RESPONSE=$(curl -s "http://localhost:$PORT/prompts/$PROMPT_ID")
    NEW_VERSION=$(echo "$RESPONSE" | grep -o '"version":[0-9]*' | cut -d':' -f2)

    if [ "$NEW_VERSION" = "2" ]; then
        echo "✅ CT-5 PASS: Prompt updated (version: 2)"
    else
        echo "❌ CT-5 FAIL: Version not incremented"
    fi
else
    echo "⏭️  CT-5 SKIP: No valid Prompt ID"
fi

# ==================== CT-6: Get Versions ====================
echo ""
echo "CT-6: Get Version History"
if [ -n "$PROMPT_ID" ]; then
    RESPONSE=$(curl -s "http://localhost:$PORT/prompts/$PROMPT_ID/versions")
    VERSIONS=$(echo "$RESPONSE" | grep -o '"versions":\[' | wc -l)

    if [ "$VERSIONS" = "1" ]; then
        echo "✅ CT-6 PASS: Version history retrieved"
    else
        echo "❌ CT-6 FAIL: Versions array not found"
    fi
else
    echo "⏭️  CT-6 SKIP: No valid Prompt ID"
fi

# ==================== CLEANUP ====================
echo ""
echo "===== CLEANUP ====="
kill $SERVER_PID 2>/dev/null || true
wait $SERVER_PID 2>/dev/null || true
sleep 1

echo "✅ All tests completed"
