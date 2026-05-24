#!/bin/bash

##############################################################################
# hive-provision.sh — Hive 자동 프로비저닝 엔진
# 역할: SERVICES.yaml 읽기 → Claude API → FreeLang 코드 생성 → 배포
# 사용: bash platform/hive-provision.sh SERVICES.yaml
##############################################################################

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
FL_BIN="/home/kimjin/freelang-v11/bootstrap.js"
PROMPT_FILE="$HIVE_DIR/platform/fl-codegen-prompt.txt"

# 색상
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

##############################################################################
# 1. 입력 검증
##############################################################################

if [ -z "$ANTHROPIC_API_KEY" ]; then
  echo -e "${RED}❌ ANTHROPIC_API_KEY 미설정${NC}"
  echo "다음 명령어로 설정:"
  echo "  export ANTHROPIC_API_KEY='sk-ant-...'"
  exit 1
fi

if [ -z "$1" ]; then
  echo -e "${RED}❌ 사용: bash hive-provision.sh SERVICES.yaml${NC}"
  exit 1
fi

SERVICES_FILE="$1"
if [ ! -f "$SERVICES_FILE" ]; then
  echo -e "${RED}❌ 파일 없음: $SERVICES_FILE${NC}"
  exit 1
fi

if [ ! -f "$PROMPT_FILE" ]; then
  echo -e "${RED}❌ 프롬프트 파일 없음: $PROMPT_FILE${NC}"
  exit 1
fi

echo -e "${GREEN}✅ 프로비저닝 시작${NC}"
echo "   설정 파일: $SERVICES_FILE"
echo ""

##############################################################################
# 2. SERVICES.yaml 파싱 (Python으로 JSON 변환)
##############################################################################

SERVICES_JSON=$(python3 - "$SERVICES_FILE" << 'PYTHON_EOF'
import yaml
import json
import sys

with open(sys.argv[1]) as f:
    data = yaml.safe_load(f)

print(json.dumps(data["services"]))
PYTHON_EOF
)

##############################################################################
# 3. Claude API 호출 함수
##############################################################################

call_claude() {
  local service_name="$1"
  local service_port="$2"
  local service_desc="$3"
  local service_api="$4"

  # 시스템 프롬프트 로드
  local system_prompt=$(cat "$PROMPT_FILE")

  # 사용자 프롬프트 구성
  local user_prompt="다음 서비스를 FreeLang v11로 구현해주세요.

서비스명: $service_name
포트: $service_port
설명: $service_desc

API 명세:
$service_api

코드만 생성해주세요 (설명 없음)."

  # Claude API 호출
  local response=$(curl -s -X POST "https://api.anthropic.com/v1/messages" \
    -H "x-api-key: $ANTHROPIC_API_KEY" \
    -H "anthropic-version: 2023-06-01" \
    -H "content-type: application/json" \
    -d @- << JSON_REQUEST
{
  "model": "claude-opus-4-7",
  "max_tokens": 4096,
  "system": $(echo "$system_prompt" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))'),
  "messages": [
    {
      "role": "user",
      "content": $(echo "$user_prompt" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')
    }
  ]
}
JSON_REQUEST
)

  # 응답에서 content 추출
  echo "$response" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['content'][0]['text'])" 2>/dev/null || {
    echo -e "${RED}❌ Claude API 오류${NC}"
    echo "$response"
    return 1
  }
}

##############################################################################
# 4. 각 서비스 프로비저닝
##############################################################################

SERVICES_COUNT=$(echo "$SERVICES_JSON" | python3 -c "import json,sys; print(len(json.load(sys.stdin)))")
echo "📊 발견된 서비스: $SERVICES_COUNT개"
echo ""

SERVICE_IDX=1
for service in $(echo "$SERVICES_JSON" | python3 -c "import json,sys; services=json.load(sys.stdin); [print(json.dumps(s)) for s in services]"); do

  SERVICE_NAME=$(echo "$service" | python3 -c "import json,sys; print(json.load(sys.stdin)['name'])")
  SERVICE_PORT=$(echo "$service" | python3 -c "import json,sys; print(json.load(sys.stdin)['port'])")
  SERVICE_DESC=$(echo "$service" | python3 -c "import json,sys; print(json.load(sys.stdin)['description'])")
  SERVICE_FEATURES=$(echo "$service" | python3 -c "import json,sys; d=json.load(sys.stdin); print('\\n'.join(d.get('features', [])))")

  echo -e "${YELLOW}[$SERVICE_IDX/$SERVICES_COUNT] 서비스: $SERVICE_NAME (포트 $SERVICE_PORT)${NC}"

  # 워크스페이스 디렉토리 생성
  WORKSPACE_DIR="$HIVE_DIR/workspace/$SERVICE_NAME"
  mkdir -p "$WORKSPACE_DIR/app"

  echo "  📁 디렉토리: $WORKSPACE_DIR"

  # Claude API 호출로 FreeLang 코드 생성
  echo "  🤖 Claude API 호출 중..."
  CODE=$(call_claude "$SERVICE_NAME" "$SERVICE_PORT" "$SERVICE_DESC" "$SERVICE_FEATURES")

  if [ -z "$CODE" ]; then
    echo -e "  ${RED}❌ 코드 생성 실패${NC}"
    continue
  fi

  # 코드 저장
  CODE_FILE="$WORKSPACE_DIR/app/server.fl"
  echo "$CODE" > "$CODE_FILE"
  echo "  ✅ 코드 저장: $CODE_FILE"

  # .projectrc.json 생성
  PROJECTRC="$WORKSPACE_DIR/.projectrc.json"
  cat > "$PROJECTRC" << PROJECTRC_EOF
{
  "name": "$SERVICE_NAME",
  "version": "0.1.0-alpha",
  "language": "FreeLang v11",
  "status": "todo",
  "description": "$SERVICE_DESC",
  "ports": [$SERVICE_PORT],
  "dependencies": [],
  "entry": "app/server.fl",
  "commands": {
    "start": "bash $HIVE_DIR/platform/watchdog.sh start $SERVICE_NAME $SERVICE_PORT app/server.fl",
    "stop": "bash $HIVE_DIR/platform/watchdog.sh stop $SERVICE_NAME",
    "test": "node /home/kimjin/freelang-v11/bootstrap.js run app/server.fl"
  }
}
PROJECTRC_EOF
  echo "  ✅ 메타데이터: $PROJECTRC"

  # FREEDOC.fds 생성
  FREEDOC="$WORKSPACE_DIR/FREEDOC.fds"
  cat > "$FREEDOC" << FREEDOC_EOF
version: 2

POSITION {
  status: todo
  current: "프로비저닝 완료, 배포 대기"
}

FIXED {
  port: $SERVICE_PORT
  stack: freelang_v11
  entry: app/server.fl
}

NEXT {
  task: "watchdog.sh start로 배포"
}
FREEDOC_EOF
  echo "  ✅ FREEDOC: $FREEDOC"

  # 배포 (watchdog.sh start)
  echo "  🚀 배포 중..."
  if bash "$HIVE_DIR/platform/watchdog.sh" start "$SERVICE_NAME" "$SERVICE_PORT" "app/server.fl"; then
    echo "  ✅ 배포 완료"
  else
    echo -e "  ${RED}❌ 배포 실패${NC}"
    continue
  fi

  # 헬스 체크 (3초 대기 후)
  sleep 3
  echo "  🔍 헬스 체크 중..."
  HEALTH=$(curl -s "http://localhost:$SERVICE_PORT/api/status" 2>/dev/null | python3 -m json.tool 2>/dev/null || echo '{}')

  if [ ! -z "$HEALTH" ] && [ "$HEALTH" != "{}" ]; then
    echo "  ✅ 헬스 체크 통과: $HEALTH"
  else
    echo -e "  ${YELLOW}⚠️  헬스 체크 응답 없음 (배포 진행 중)${NC}"
  fi

  echo ""
  SERVICE_IDX=$((SERVICE_IDX + 1))
done

##############################################################################
# 5. 최종 요약
##############################################################################

echo -e "${GREEN}✅ 프로비저닝 완료${NC}"
echo ""
echo "배포된 서비스:"
curl -s http://localhost:40251/api/status 2>/dev/null | python3 -m json.tool | head -30 || echo "대시보드 접속 불가"
echo ""
echo "다음 단계:"
echo "  1️⃣  대시보드: http://localhost:40251"
echo "  2️⃣  로그 확인: tail /tmp/hive-events.log"
echo "  3️⃣  서비스 중지: bash platform/watchdog.sh stop {서비스명}"
