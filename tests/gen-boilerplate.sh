#!/bin/bash

## STEP-015-A: Boilerplate 생성 스크립트 (Bash 버전)

SERVICE_NAME="hive-e2e-demo"
WORKSPACE="/home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive/workspace"
SERVICE_PATH="${WORKSPACE}/${SERVICE_NAME}"
PORT="${1:-40203}"  # 파라미터로 받거나 40203 기본값

echo "📦 Boilerplate 생성 중..."

# 기존 서비스 정리
rm -rf "${SERVICE_PATH}"

# 폴더 생성
mkdir -p "${SERVICE_PATH}/app"
mkdir -p "${SERVICE_PATH}/docs"
mkdir -p "${SERVICE_PATH}/db"

echo "✅ 폴더 구조 생성 완료"

# .projectrc.json 생성
cat > "${SERVICE_PATH}/.projectrc.json" << EOF
{
  "name": "hive-e2e-demo",
  "version": "0.1.0",
  "language": "FreeLang v11",
  "port": ${PORT},
  "status": "in_progress",
  "description": "Hive E2E 시연 앱"
}
EOF

echo "✅ .projectrc.json 생성"

# FREEDOC.fds 생성
cat > "${SERVICE_PATH}/FREEDOC.fds" << EOF
version: 2

POSITION {
  status: todo
  current: "E2E 시연 앱 초기화"
}

FIXED {
  port: ${PORT}
  stack: freelang_v11
  entry: app/server.fl
  db: sqlite
  description: "hive-e2e-demo - Hive E2E Demo"
}

NEXT {
  task: "비즈니스 로직 구현"
}
EOF

echo "✅ FREEDOC.fds 생성"

# app/server.fl 생성
cat > "${SERVICE_PATH}/app/server.fl" << EOF
;;; hive-e2e-demo — Fullstack 서버 (포트 ${PORT})
;;; Hive E2E 시연 앱

;; ==================== 핸들러 ====================

(defn handle-index [req]
  "GET / — 메인 페이지"
  (server-html
    "<!DOCTYPE html>
<html lang='ko'>
<head>
  <meta charset='utf-8'>
  <title>hive-e2e-demo</title>
  <style>
    body { font-family: sans-serif; margin: 0; padding: 20px; }
    .container { max-width: 800px; margin: 0 auto; }
    h1 { color: #333; }
    button { padding: 10px 20px; background: #007bff; color: white; border: none; border-radius: 4px; cursor: pointer; }
    button:hover { background: #0056b3; }
  </style>
</head>
<body>
  <div class='container'>
    <h1>✅ hive-e2e-demo Running</h1>
    <p>Hive E2E 시연 애플리케이션</p>
    <button onclick='loadData()'>📊 API 상태 확인</button>
    <div id='result'></div>
  </div>
  <script>
    function loadData() {
      fetch('/api/status')
        .then(r => r.json())
        .then(d => {
          document.getElementById('result').innerHTML =
            '<pre>' + JSON.stringify(d, null, 2) + '</pre>';
        })
        .catch(e => alert('Error: ' + e));
    }
  </script>
</body>
</html>"))

(defn handle-api-status [req]
  "GET /api/status — API 응답"
  (server-json {
    "app" "hive-e2e-demo"
    "status" "running"
    "port" ${PORT}
    "timestamp" (now-ms)
  }))

;; ==================== 라우팅 ====================

(server_get "/" "handle-index")
(server_get "/api/status" "handle-api-status")

(println "🚀 hive-e2e-demo on port ${PORT}")
(server-start ${PORT})
EOF

echo "✅ app/server.fl 생성"

# Git 초기화
cd "${SERVICE_PATH}"
git init > /dev/null 2>&1
git config user.name "Hive Bot" > /dev/null 2>&1
git config user.email "bot@hive.local" > /dev/null 2>&1
git add . > /dev/null 2>&1
git commit -m "Initial commit" > /dev/null 2>&1

echo "✅ Git 초기화 완료"

echo ""
echo "✅ Boilerplate 생성 완료!"
echo "   경로: ${SERVICE_PATH}"
echo "   포트: ${PORT}"
