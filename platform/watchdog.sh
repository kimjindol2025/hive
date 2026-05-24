#!/bin/bash

## Hive Watchdog Daemon
## 자동 복구 + 이벤트 스트림
## 사용: watchdog.sh start|stop|status|events <service> [port] [script-path]

set -e

HIVE_DIR="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive"
PID_DIR="/tmp"
EVENTS_LOG="${PID_DIR}/hive-events.log"
WATCHDOG_INTERVAL=5
MAX_RESTARTS=3

# ==================== 유틸리티 ====================

log_event() {
  local event=$1
  local service=$2
  local port=${3:-""}
  local pid=${4:-""}
  local attempt=${5:-""}

  local ts=$(date +%s)
  local json="{\"ts\":${ts},\"event\":\"${event}\",\"service\":\"${service}\""

  [ -n "$port" ] && json="${json},\"port\":${port}"
  [ -n "$pid" ] && json="${json},\"pid\":${pid}"
  [ -n "$attempt" ] && json="${json},\"attempt\":${attempt}"

  json="${json}}"

  echo "$json" >> "$EVENTS_LOG"
  echo "[$(date +'%H:%M:%S')] $event: $service" >&2
}

get_service_port() {
  local service=$1
  grep "port" "${PID_DIR}/hive-${service}.pid" 2>/dev/null | grep -o '[0-9]\+' | head -1
}

# ==================== START ====================

watchdog_start() {
  local service=$1
  local port=$2
  local script_path=$3

  if [ -z "$service" ] || [ -z "$port" ] || [ -z "$script_path" ]; then
    echo "사용법: watchdog.sh start <service> <port> <script-path>"
    exit 1
  fi

  # PID 파일 생성
  local pid_file="${PID_DIR}/hive-${service}.pid"

  if [ -f "$pid_file" ]; then
    local old_pid=$(cat "$pid_file")
    if kill -0 "$old_pid" 2>/dev/null; then
      echo "❌ 서비스가 이미 실행 중 (PID: $old_pid)"
      exit 1
    fi
  fi

  # 서비스 시작
  echo "🚀 서비스 시작: $service (포트: $port)"
  node "/home/kimjin/freelang-v11/bootstrap.js" run "$script_path" > "/tmp/hive-${service}.log" 2>&1 &
  local new_pid=$!
  sleep 2

  if ! kill -0 "$new_pid" 2>/dev/null; then
    echo "❌ 서비스 시작 실패"
    exit 1
  fi

  # PID 파일 저장
  echo "$new_pid" > "$pid_file"
  log_event "start" "$service" "$port" "$new_pid"

  echo "✅ 서비스 시작 완료 (PID: $new_pid)"

  # Watchdog 루프 시작 (백그라운드)
  watchdog_loop "$service" "$port" "$script_path" &
  local watchdog_pid=$!
  echo "$watchdog_pid" > "${PID_DIR}/hive-watchdog-${service}.pid"

  echo "✅ Watchdog 시작 (PID: $watchdog_pid)"
}

# ==================== WATCHDOG LOOP ====================

watchdog_loop() {
  local service=$1
  local port=$2
  local script_path=$3

  local pid_file="${PID_DIR}/hive-${service}.pid"
  local restart_count=0

  while true; do
    sleep $WATCHDOG_INTERVAL

    # PID 파일에서 프로세스 PID 읽기
    if [ ! -f "$pid_file" ]; then
      log_event "pidfile-missing" "$service"
      break
    fi

    local app_pid=$(cat "$pid_file")

    # 프로세스 생존 확인
    if ! kill -0 "$app_pid" 2>/dev/null; then
      log_event "crash" "$service"

      if [ $restart_count -ge $MAX_RESTARTS ]; then
        log_event "max-restarts-exceeded" "$service"
        echo "❌ 최대 재시작 횟수 초과"
        break
      fi

      # 재시작
      do_restart "$service" "$port" "$script_path" "$pid_file" "$restart_count"
      restart_count=$((restart_count + 1))
      continue
    fi

    # 헬스체크
    if ! curl -s "http://localhost:${port}/api/status" > /dev/null 2>&1; then
      log_event "unhealthy" "$service"

      if [ $restart_count -ge $MAX_RESTARTS ]; then
        log_event "max-restarts-exceeded" "$service"
        echo "❌ 최대 재시작 횟수 초과"
        break
      fi

      # 재시작
      do_restart "$service" "$port" "$script_path" "$pid_file" "$restart_count"
      restart_count=$((restart_count + 1))
    fi
  done
}

do_restart() {
  local service=$1
  local port=$2
  local script_path=$3
  local pid_file=$4
  local attempt=$5

  echo "🔄 재시작 시도... (${attempt}/${MAX_RESTARTS})"

  # 기존 프로세스 종료
  pkill -f "$(basename "$script_path")" 2>/dev/null || true
  sleep 1

  # 포트 해제 대기
  if lsof -i :$port >/dev/null 2>&1; then
    sleep 2
  fi

  # 새 프로세스 시작
  node "/home/kimjin/freelang-v11/bootstrap.js" run "$script_path" > "/tmp/hive-${service}-restart-${attempt}-$(date +%s).log" 2>&1 &
  local new_pid=$!
  sleep 2

  if kill -0 "$new_pid" 2>/dev/null; then
    echo "$new_pid" > "$pid_file"
    log_event "restart" "$service" "$port" "$new_pid" "$((attempt + 1))"
    echo "✅ 재시작 완료 (PID: $new_pid, 시도: $((attempt + 1)))"
  else
    log_event "restart-failed" "$service"
    echo "❌ 재시작 실패"
  fi
}

# ==================== STOP ====================

watchdog_stop() {
  local service=$1

  if [ -z "$service" ]; then
    echo "사용법: watchdog.sh stop <service>"
    exit 1
  fi

  local pid_file="${PID_DIR}/hive-${service}.pid"
  local watchdog_pid_file="${PID_DIR}/hive-watchdog-${service}.pid"

  if [ ! -f "$pid_file" ]; then
    echo "❌ 서비스 PID 파일 없음"
    exit 1
  fi

  local app_pid=$(cat "$pid_file")

  # Watchdog 프로세스 종료
  if [ -f "$watchdog_pid_file" ]; then
    local watchdog_pid=$(cat "$watchdog_pid_file")
    kill -9 "$watchdog_pid" 2>/dev/null || true
    rm -f "$watchdog_pid_file"
  fi

  # 애플리케이션 프로세스 종료
  if kill -0 "$app_pid" 2>/dev/null; then
    kill -9 "$app_pid" 2>/dev/null || true
  fi

  rm -f "$pid_file"
  log_event "stop" "$service"

  echo "✅ 서비스 종료"
}

# ==================== STATUS ====================

watchdog_status() {
  local service=$1

  if [ -z "$service" ]; then
    echo "사용법: watchdog.sh status <service>"
    exit 1
  fi

  local pid_file="${PID_DIR}/hive-${service}.pid"

  if [ ! -f "$pid_file" ]; then
    echo "❌ 서비스 실행 안 함"
    exit 1
  fi

  local app_pid=$(cat "$pid_file")

  if kill -0 "$app_pid" 2>/dev/null; then
    echo "✅ 실행 중 (PID: $app_pid)"
    return 0
  else
    echo "❌ 프로세스 사망 (PID: $app_pid)"
    exit 1
  fi
}

# ==================== EVENTS ====================

watchdog_events() {
  local n=${1:-20}

  if [ ! -f "$EVENTS_LOG" ]; then
    echo "❌ 이벤트 로그 없음"
    return
  fi

  tail -n "$n" "$EVENTS_LOG"
}

# ==================== MAIN ====================

cmd=$1
shift || true

case "$cmd" in
  start)
    watchdog_start "$@"
    ;;
  stop)
    watchdog_stop "$@"
    ;;
  status)
    watchdog_status "$@"
    ;;
  events)
    watchdog_events "$@"
    ;;
  *)
    echo "사용법: watchdog.sh start|stop|status|events ..."
    exit 1
    ;;
esac
