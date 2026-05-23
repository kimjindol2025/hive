#!/bin/bash

# STEP-007 Verification Script
# Run tests and validate implementation

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HIVE_DIR="$(dirname "$SCRIPT_DIR")"
TEST_FILE="$HIVE_DIR/tests/test-step-007.fl"
BOOTSTRAP="/home/kimjin/freelang-v11/bootstrap.js"

echo "==============================================="
echo "STEP-007: service.create() MVP Verification"
echo "==============================================="
echo ""

# Check if bootstrap.js exists
if [ ! -f "$BOOTSTRAP" ]; then
  echo "❌ ERROR: FreeLang bootstrap not found at $BOOTSTRAP"
  exit 1
fi

# Check if test file exists
if [ ! -f "$TEST_FILE" ]; then
  echo "❌ ERROR: Test file not found at $TEST_FILE"
  exit 1
fi

echo "📋 Running tests..."
echo ""

# Run the tests
if node "$BOOTSTRAP" run "$TEST_FILE"; then
  echo ""
  echo "✅ STEP-007 Verification Passed!"
  echo ""

  # Summary
  echo "📊 Summary"
  echo "  - Port management: ✅"
  echo "  - Folder creation: ✅"
  echo "  - .projectrc.json generation: ✅"
  echo "  - FREEDOC.fds generation: ✅"
  echo "  - Complete service creation: ✅"
  echo ""
  echo "🎉 Ready for STEP-008 (deploy API)"
  exit 0
else
  echo ""
  echo "❌ STEP-007 Verification Failed"
  exit 1
fi
