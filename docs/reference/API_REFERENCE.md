# 📚 API Reference - Hive Platform

**버전**: 1.0.0-alpha  
**언어**: FreeLang v11.6.19

---

## 🎯 핵심 API (Phase 1)

### 1. service-create

```fl
(service-create $name $description)
```

**목적**: 새 서비스 생성 및 초기화

**파라미터**:
| 파라미터 | 타입 | 설명 | 예시 |
|---------|------|------|------|
| `$name` | string | 서비스명 (lowercase, no spaces) | `"payment"` |
| `$description` | string | 한 줄 설명 | `"Payment processing system"` |

**반환값**:
```fl
{
  "status" "✅ created"          ;; 성공 여부
  "name" "payment"               ;; 서비스명
  "port" 40203                   ;; 할당된 포트
  "path" "/home/kimjin/.../payment"  ;; 프로젝트 경로
  "next_steps" [                 ;; 다음 단계
    "1. Edit app/server.fl..."
    "2. Run: pm2 start..."
    "3. Test: curl..."
  ]
}
```

**자동 생성되는 것**:
```
payment/
├── app/                      (폴더)
├── data/                     (데이터)
├── logs/                     (로그)
├── .projectrc.json           (메타데이터)
├── FREEDOC.fds              (상태)
└── .gitignore              (git)
```

**예제 1: 쇼핑몰**
```fl
(service-create "shop" "E-commerce platform")
```

**예제 2: CRM**
```fl
(service-create "crm" "Customer relationship management")
```

**예제 3: API**
```fl
(service-create "api" "Microservice API gateway")
```

**오류 처리**:
```fl
;; 이미 존재하는 서비스
(service-create "payment" "...")
→ {
  "status" "❌ error"
  "error" "Service 'payment' already exists"
}
```

---

### 2. service-provision

```fl
(service-provision $name $type)
```

**목적**: 서비스의 리소스 및 보일러플레이트 자동 생성

**파라미터**:
| 파라미터 | 타입 | 설명 | 값 |
|---------|------|------|-----|
| `$name` | string | 서비스명 | `"payment"` |
| `$type` | string | 서비스 타입 | `"A"`, `"B"`, `"C"` |

**Type 설명**:
| Type | 설명 | 템플릿 | 개발 시간 |
|------|------|--------|---------|
| **A** | Fullstack (Server + UI) | server.fl + HTML + CSS + JS | 4-8시간 |
| **B** | Backend API Only | server.fl + handlers + db | 2-4시간 |
| **C** | AI Agent | agent-loop + tools | 3-6시간 |

**반환값**:
```fl
{
  "status" "✅ provisioned"
  "name" "payment"
  "type" "B"
  "resources" {
    "boilerplate" "ready"
    "env" "ready"
    "git" "ready"
  }
}
```

**자동 생성되는 파일**:
```
payment/
└── app/
    └── server.fl              ← Type별 템플릿 자동 생성
└── .env                       ← 환경변수 자동 생성
└── .gitignore               ← git 설정 자동 생성
```

**예제 1: Fullstack 앱 (Type A)**
```fl
(service-create "shop" "E-commerce")
(service-provision "shop" "A")
```

생성되는 server.fl:
```fl
;; Type A 템플릿
(defn handle-index [$req] (server_html "..."))
(defn handle-api-list [$req] (server_json {...}))
(defn route [$req] ...)
(server_start :port PORT :handler route)
```

**예제 2: Backend API (Type B)**
```fl
(service-create "payment" "Payment API")
(service-provision "payment" "B")
```

생성되는 server.fl:
```fl
;; Type B 템플릿
(defn handle-health [$req] (server_json {...}))
(defn route [$req] ...)
(server_start :port PORT :handler route)
```

**예제 3: AI Agent (Type C)**
```fl
(service-create "scheduler" "Task scheduler")
(service-provision "scheduler" "C")
```

생성되는 server.fl:
```fl
;; Type C 템플릿
(defn agent-loop [] 
  (loop [] 
    (do (print "Working...") (sleep 5000) (recur))))
(agent-loop)
```

---

### 3. boilerplate-generate

```fl
(boilerplate-generate $path $type)
```

**목적**: app/server.fl 템플릿 코드 생성

**파라미터**:
| 파라미터 | 타입 | 설명 |
|---------|------|------|
| `$path` | string | 프로젝트 경로 |
| `$type` | string | 타입 (A/B/C) |

**반환값**: nil (파일 직접 생성)

**생성되는 파일**: `$path/app/server.fl`

---

## 📋 헬퍼 함수

### env-generate

```fl
(env-generate $path)
```

**목적**: .env 파일 생성

**생성 내용**:
```
PORT=40200
NODE_ENV=development
DEBUG=false
```

---

### git-init

```fl
(git-init $path)
```

**목적**: git 저장소 초기화

**생성 파일**: `.gitignore`

**무시되는 항목**:
```
node_modules
.env
logs
data
```

---

## 🔄 워크플로우 (실제 사용)

### 1️⃣ 기본 흐름

```
service-create("myapp", "My app")
        ↓
service-provision("myapp", "A")
        ↓
[당신의 비즈니스 로직 구현]
        ↓
pm2 start app/server.fl --name myapp
        ↓
curl http://localhost:40203/health
```

### 2️⃣ 상세 예제: 결제 앱

```fl
;; Step 1: 생성
(service-create "payment" "Payment processing")

;; Step 2: 프로비저닝
(service-provision "payment" "B")

;; Step 3: 당신의 로직 구현 (app/server.fl)
;; - handle-create-payment
;; - handle-get-status
;; - handle-refund
;; 등을 추가 구현

;; Step 4: 배포
;; pm2 start app/server.fl --name payment

;; Step 5: 테스트
;; curl http://localhost:40203/api/health
```

### 3️⃣ 상세 예제: 쇼핑몰

```fl
;; Step 1: 생성
(service-create "shop" "Shopping platform")

;; Step 2: Fullstack으로 프로비저닝
(service-provision "shop" "A")

;; Step 3: 당신의 로직 구현
;; - handle-products (상품 목록)
;; - handle-cart (장바구니)
;; - handle-order (주문)
;; - HTML UI (index.html)
;; 등을 구현

;; Step 4: 배포
;; pm2 start app/server.fl --name shop

;; Step 5: 브라우저에서 확인
;; http://localhost:40204
```

---

## ✅ Type별 템플릿 상세

### Type A: Fullstack

```fl
;; app/server.fl (자동 생성)

(load "../../../akl-lib/req.fl")
(load "../../../akl-lib/auth.fl")
(load "../../../akl-lib/html-escape.fl")

(define PORT (parse-int (or (getenv "PORT") "40200")))

;; ==================== BACKEND ====================

(defn handle-index [$req]
  ;; UI 렌더링
  (server_html "<h1>Welcome</h1>"))

(defn handle-api-list [$req]
  ;; TODO: 당신의 로직
  (server_json {"items" []}))

(defn handle-api-create [$req]
  ;; TODO: 당신의 로직
  (let [[$data (req-body $req)]]
    (server_json {"ok" true})))

;; ==================== ROUTES ====================

(defn route [$req]
  (let [[$method (get $req "method")]
        [$path (get $req "path")]]
    (cond
      [(and (= $method "GET") (= $path "/"))
       (handle-index $req)]
      
      [(and (= $method "GET") (= $path "/api/list"))
       (handle-api-list $req)]
      
      [(and (= $method "POST") (= $path "/api/create"))
       (handle-api-create $req)]
      
      [true (server_json {"error" "Not found"} 404)])))

;; ==================== MAIN ====================

(server_start
  :port PORT
  :handler route
  :on-error (fn [$e] (print "Error:" $e)))
```

**당신의 작업**:
- [ ] handle-index 구현 (HTML UI)
- [ ] handle-api-list 구현 (데이터 조회)
- [ ] handle-api-create 구현 (데이터 생성)
- [ ] 추가 라우트 (edit, delete, search 등)

---

### Type B: Backend API

```fl
;; app/server.fl (자동 생성)

(load "../../../akl-lib/req.fl")
(load "../../../akl-lib/db.fl")

(define PORT (parse-int (or (getenv "PORT") "40200")))

;; ==================== HANDLERS ====================

(defn handle-health [$req]
  (server_json {"status" "ok"}))

(defn handle-create [$req]
  ;; TODO: 당신의 로직
  (let [[$data (req-body $req)]]
    (server_json {"ok" true})))

(defn handle-list [$req]
  ;; TODO: 당신의 로직
  (server_json {"items" []}))

;; ==================== ROUTES ====================

(defn route [$req]
  (let [[$method (get $req "method")]
        [$path (get $req "path")]]
    (cond
      [(and (= $method "GET") (= $path "/health"))
       (handle-health $req)]
      
      [(and (= $method "POST") (= $path "/api/create"))
       (handle-create $req)]
      
      [(and (= $method "GET") (= $path "/api/list"))
       (handle-list $req)]
      
      [true (server_json {"error" "Not found"} 404)])))

;; ==================== MAIN ====================

(server_start
  :port PORT
  :handler route)
```

**당신의 작업**:
- [ ] handle-create 구현
- [ ] handle-list 구현
- [ ] handle-update 구현
- [ ] handle-delete 구현

---

### Type C: AI Agent

```fl
;; app/server.fl (자동 생성)

(define AGENT_ID (or (getenv "AGENT_ID") "agent-1"))
(define CHECK_INTERVAL 5000)

;; ==================== AGENT LOOP ====================

(defn agent-loop []
  "Main agent execution loop"
  (loop []
    (try
      (do
        (print "🤖 Agent" AGENT_ID "checking tasks...")
        
        ;; TODO: 당신의 로직
        ;; - 상태 확인
        ;; - 작업 처리
        ;; - 결과 저장
        
        (sleep CHECK_INTERVAL)
        (recur))
      (catch [$e]
        (print "⚠️  Agent error:" $e)
        (sleep 1000)
        (recur)))))

;; ==================== MAIN ====================

(print "🚀 Agent" AGENT_ID "started")
(agent-loop)
```

**당신의 작업**:
- [ ] 상태 확인 로직 구현
- [ ] 작업 처리 로직 구현
- [ ] 결과 저장 로직 구현
- [ ] 에러 핸들링 추가

---

## 🔐 자동 보안 기능

**모든 서비스에 자동 적용**:

### XSS 방어
```fl
(html-escape "<script>alert('xss')</script>")
→ "&lt;script&gt;alert('xss')&lt;/script&gt;"
```

### CSRF 방어
```fl
(auth-csrf-token "secret")
→ "token_string_with_60min_ttl"

(auth-csrf-verify "token_string" "secret")
→ true/false
```

### 인증
```fl
(auth_jwt_sign {"user_id" 123} "secret")
→ "jwt_token"

(auth_jwt_verify "jwt_token" "secret")
→ {"user_id" 123} or nil
```

---

## 📊 상태 확인

```fl
;; 다음 Phase 2에서 제공 예정
(service-status "payment")
→ {
  "name" "payment"
  "status" "deployed"
  "port" 40203
  "health" "ok"
  "uptime" "1 day 3 hours"
}
```

---

## 🚨 에러 처리

### 서비스 이미 존재
```fl
(service-create "payment" "...")
→ {"status" "❌ error" "error" "Service already exists"}
```

### 서비스 찾을 수 없음
```fl
(service-provision "nonexistent" "A")
→ {"status" "❌ error" "error" "Service not found"}
```

### 잘못된 타입
```fl
(service-provision "app" "Z")
→ {"status" "❌ error" "error" "Unknown type: Z"}
```

---

## 📝 사용 팁

### Tip 1: 메타데이터 확인
```bash
cat /home/kimjin/kim/Desktop/kim/01_Active_Projects/payment/.projectrc.json
cat /home/kimjin/kim/Desktop/kim/01_Active_Projects/payment/FREEDOC.fds
```

### Tip 2: 포트 할당 규칙
```
40200-40299: 서비스 플랫폼 예약
40100-40199: 기존 앱
40000-40099: DB/시스템
```

### Tip 3: 환경변수 커스터마이즈
```bash
# .env 파일 수정
PORT=40350
NODE_ENV=production
DEBUG=true
```

### Tip 4: PM2 명령어
```bash
pm2 list          # 모든 프로세스 보기
pm2 logs payment  # 로그 보기
pm2 stop payment  # 중지
pm2 restart payment # 재시작
```

---

**최종 수정**: 2026-05-23  
**다음 문서**: [QUICK_START.md](QUICK_START.md)
