# 🤖 SPEC-008: AI Developer Guide

**Spec-Version**: 1.0.1  
**Status**: Approved  
**Implementation**: None (Guide Only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23  
**대상**: Claude (AI Agent) & 다른 AI 모델

---

## 당신(AI)을 위한 가이드

이 문서는 **당신(Claude 또는 다른 AI)**이 Hive 플랫폼에서 서비스를 만들 때 따를 규칙입니다.

---

## 원칙 7가지 (다시 읽기)

```
1. AI First        → 당신이 쉽게 할 수 있도록 설계
2. Service First   → 인프라 신경 쓸 필요 없음
3. Infrastructure Hidden → 서버, DB, 포트 몰라도 됨
4. FreeLang Native → FreeLang만 사용
5. One Command Deploy → deploy() 한 줄
6. Secure By Default → 보안은 자동
7. Multi-Tenant Isolation → 서비스 격리 자동
```

---

## How to Create a Service (5분 안에)

### Step 1: Create

```fl
(service.create "myapp" "My awesome app")
```

새 서비스를 생성한다.

플랫폼은 포트, 폴더, 인프라를 자동으로 준비한다. (Infrastructure Hidden)

### Step 2: Define Structure

```fl
;; 테이블 정의
(db.table "users" {
  "id" "uuid primary"
  "email" "string unique"
  "password" "string"
  "created_at" "timestamp"
})

(db.table "posts" {
  "id" "uuid primary"
  "user_id" "uuid"
  "title" "string"
  "content" "text"
})
```

### Step 3: Define Routes

```fl
;; 조회
(route.get "/users" list-users)
(route.get "/users/:id" get-user)

;; 생성
(route.post "/users" create-user)

;; 수정
(route.patch "/users/:id" update-user)

;; 삭제
(route.delete "/users/:id" delete-user)
```

### Step 4: Deploy

```fl
(db.migrate)
(deploy)
```

**완료!** 서비스가 HTTPS + 보안 + 모니터링과 함께 배포됨

---

## 패턴 1: 기본 CRUD

```fl
;; 테이블
(db.table "items" {
  "id" "uuid primary"
  "name" "string"
  "description" "text"
})

;; 조회 (List)
(route.get "/items" (fn [$req]
  (let [items (db.list "items")]
    (server_json {"items" items}))))

;; 조회 (Detail)
(route.get "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")
        item (db.first "items" {"id" id})]
    (if (nil item)
      (error 404 "Item not found")
      (server_json item)))))

;; 생성
(route.post "/items" (fn [$req]
  (let [data (get $req "body")]
    (db.insert "items" data)
    (server_json {"ok" true}))))

;; 수정
(route.patch "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")
        data (get $req "body")]
    (db.update "items" data id)
    (server_json {"ok" true}))))

;; 삭제
(route.delete "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")]
    (db.delete "items" id)
    (server_json {"ok" true}))))
```

---

## 패턴 2: 인증이 필요한 API

```fl
;; 인증 미들웨어 (전역 적용)
(defn auth-middleware [$req]
  (let [token (get (get $req "headers") "Authorization")]
    (if (nil token)
      (error 401 "Unauthorized")
      (let [user (auth.verify token)]
        (if (nil user)
          (error 401 "Invalid token")
          true)))))

;; 미들웨어 등록
(route.middleware auth-middleware)

;; 이제 모든 이후 route는 인증 필요
(route.get "/me" (fn [$req]
  (server_json (auth.user))))

(route.get "/profile" (fn [$req]
  (let [user (auth.user)]
    (server_json {"name" (get user "name") "email" (get user "email")}))))
```

**중요**: `auth.user()`는 HTTP 요청 컨텍스트 내부에서만 동작합니다.  
task, workflow, startup 등에서는 사용 불가 (nil 반환).

---

## 패턴 3: 파일 업로드

```fl
(route.post "/upload" (fn [$req]
  (let [file (get $req "file")
        path (str "/uploads/" (uuid) "-" (get file "name"))]
    (let [$result (storage.upload "tenant-1" path (get file "content"))]
      (server_json {
        "url" (get $result "url")  ;; storage.upload 반환값에서 :url 추출
        "path" path
      })))))
```

---

## 패턴 4: 이메일 발송

```fl
;; 즉시 발송
(route.post "/notify" (fn [$req]
  (let [email (get (get $req "body") "email")]
    (mail.send email "Welcome" "Hello {{name}}")
    (server_json {"sent" true}))))

;; 정기 발송
(mail.schedule "admin@example.com" "Daily Report" "..." "0 9 * * *")

;; 지연 발송 (1시간 후)
(mail.queue "user@example.com" "Reminder" "Don't forget!" 3600)
```

---

## 패턴 5: 백그라운드 작업

```fl
;; 일회성 작업 (즉시 실행)
(task.create "import-data" (fn []
  (print "Importing data...")
  ;; 처리 완료
  ))

;; 반복 작업 (매일 2시)
(task.schedule "daily-cleanup" (fn []
  ;; 30일 이상 오래된 로그 삭제
  (db.delete-where "logs" {"created_at <" (date-sub (today) 30)})
  ) "0 2 * * *")

;; ✅ 올바른 패턴: task ID 반환 (blocking 없음)
(route.post "/import" (fn [$req]
  (let [task-id (task.create "manual-import" process-import)]
    (server_json {
      "task-id" task-id
      "status-url" (str "/import/" task-id)
    }))))

;; 상태 확인 (나중에)
(route.get "/import/:id" (fn [$req]
  (let [status (monitor.logs (get $req "id"))]
    (server_json status))))
```

**주의**: 
- ⚠️ Alpha에서는 `task.wait()` 권장하지 않음
- ✅ v1.0부터 지원 (동기식 작업에만 사용)
- 긴 작업은 항상 task ID 반환 후 비동기 처리

---

## 패턴 6: 실시간 (HTTP Polling)

**Status**: 🔵 WebSocket은 v1.1에서 지원 (현재는 HTTP Polling 사용)

```fl
;; ❌ Alpha에서 불가능 (아직)
;; (route.ws "/chat" ...)

;; ✅ Alpha에서 사용 가능: HTTP Polling
(route.get "/chat/messages" (fn [$req]
  (let [last-id (get (get $req "query") "since" "0")
        messages (db.query 
          "SELECT * FROM messages WHERE id > ? ORDER BY created_at DESC LIMIT 50"
          [last-id])]
    (server_json messages))))

;; 클라이언트는 매 1초마다 폴링
;; setInterval(() => fetch('/chat/messages?since=' + lastId), 1000)
```

**v1.1 이후** (WebSocket 지원):
```fl
(route.ws "/chat" (fn [$ws]
  (ws.on "message" (fn [$msg]
    (ws.broadcast "message" {
      "user" (auth.user)
      "text" $msg
    })))))
```

---

## 패턴 7: 안전한 다중 작업 (수동 롤백)

**Status**: 🔵 db.transaction은 v1.1에서 지원 (현재는 수동 롤백 사용)

```fl
;; ❌ Alpha에서 불가능
;; (db.transaction (fn [] ...))

;; ✅ Alpha에서 사용 가능: 수동 롤백
(route.post "/transfer" (fn [$req]
  (let [from-id "user-1"
        to-id "user-2"
        amount 100
        from-balance (get-balance from-id)
        to-balance (get-balance to-id)]
    
    ;; 1. 사전 검증
    (if (< from-balance amount)
      (error 400 "Insufficient balance")
      
      ;; 2. from 차감
      (let [$update1 (db.update "accounts" 
        {"balance" (- from-balance amount)} 
        from-id)]
        
        ;; 3. to 증가
        (let [$update2 (db.update "accounts"
          {"balance" (+ to-balance amount)}
          to-id)]
          
          ;; 4. 로그 기록
          (if (error? $update2)
            (do
              ;; 롤백: from 복원
              (db.update "accounts" 
                {"balance" from-balance} 
                from-id)
              (error 500 "Transfer failed"))
            (db.insert "transactions" {
              "from" from-id
              "to" to-id
              "amount" amount
            }))))))))
```

**v1.1 이후** (트랜잭션 지원):
```fl
(route.post "/transfer" (fn [$req]
  (db.transaction (fn []
    ;; 원자적 실행 보장
    ...))))
```

---

## 당신의 책임 (What You Do)

```
✅ 비즈니스 로직
   - API 설계
   - 데이터 검증
   - 복잡한 쿼리
   - 알고리즘

✅ UI (선택사항)
   - HTML 템플릿
   - 자바스크립트
   - CSS 스타일

✅ 테스트
   - 단위 테스트
   - 통합 테스트
```

---

## 플랫폼의 책임 (What Platform Does)

```
✅ 인프라
   - 포트 할당
   - 폴더 생성
   - 프로세스 관리

✅ 보안
   - HTTPS
   - 인증
   - 암호화
   - CSRF 방어
   - XSS 방어

✅ 배포
   - 빌드
   - 테스트
   - 패키징
   - 시작
   - 모니터링

✅ 운영
   - 로깅
   - 백업
   - 모니터링
   - 알림
   - 복구
```

---

## 주의사항 (Don'ts)

### ❌ 절대 하지 말 것

```fl
;; 1. 다른 서비스의 파일 접근
(file_read "/home/other_service/data.txt")
;; → 금지! (격리 위반)

;; 2. 하드코딩된 포트
(let [port 40201] ...)
;; → 금지! (포트는 자동할당)

;; 3. 환경변수 하드코딩
(define DB_PASSWORD "secret123")
;; → 금지! (use getenv)

;; 4. 비보안 통신
(http_request "http://example.com" ...)
;; → 금지! (use https)

;; 5. 다른 서비스의 DB 접근
(db.query "SELECT * FROM other_service_db.users")
;; → 금지! (API 사용)

;; 6. 비동기 대기 없이 배포
;; (작업이 완료될 때까지 기다려야 함)
```

---

## 체크리스트 (배포 전)

```
당신의 코드:
□ 비즈니스 로직 완성
□ API 설계 완료
□ 데이터 검증 추가
□ 에러 핸들링 추가
□ 로깅 추가
□ 테스트 작성 (최소 80% 커버리지)
□ README 작성
□ .env 설정 확인

플랫폼이 자동으로:
□ 보안 검사 (배포 시 자동)
□ 의존성 스캔 (배포 시 자동)
□ 테스트 실행 (배포 시 자동)
□ HTTPS 설정 (배포 시 자동)
□ 모니터링 활성화 (배포 시 자동)
```

---

## 예제 서비스: 완전한 블로그 (최소 구현)

```fl
(service.create "blog" "Blogging platform")

;; 테이블
(db.table "posts" {
  "id" "uuid primary"
  "title" "string required"
  "content" "text required"
  "created_at" "timestamp"
})

;; 포스트 조회
(route.get "/posts" (fn [$req]
  (let [posts (db.list "posts")]
    (server_json {"posts" posts}))))

;; 포스트 생성
(route.post "/posts" (fn [$req]
  (let [data (get $req "body")]
    (db.insert "posts" data)
    (server_json {"ok" true}))))

;; 배포
(db.migrate)
(deploy)
```

**완료!** 플랫폼이 자동으로 처리:
- ✅ HTTPS + TLS
- ✅ 포트 할당
- ✅ 데이터베이스 생성
- ✅ 인증서 자동 갱신
- ✅ 로깅 + 모니터링

---

## 당신이 착각하기 쉬운 것

### 실제로 해야 할 일 (적음)

```fl
1. 비즈니스 로직만 작성
2. deploy() 호출
3. 완료!
```

### 하지 않아도 되는 일 (플랫폼이 함)

```
- 포트 설정
- 도메인 설정
- HTTPS 인증서
- 암호화 설정
- 백업 설정
- 모니터링 설정
- 로그 수집
- 보안 검사
- 배포 자동화
- 프로세스 관리
- 재시작 설정
```

---

## 문제 발생 시

### Q: 데이터베이스 테이블이 보이지 않아요

```
A: (db.migrate)를 실행했나요?
```

### Q: 서비스가 배포되지 않아요

```
A: (deploy) 실행했나요?
   에러 메시지를 보세요.
```

### Q: 보안 경고가 나와요

```
A: SPEC-007 (Security)를 확인하세요.
   자동으로 검사하는 것들입니다.
```

### Q: 다른 서비스의 데이터가 필요해요

```
A: REST API로 호출하세요.
   직접 DB 접근은 금지 (격리).
```

---

## 성공 사례 (예상)

### 5분
```fl
(service.create "app" "desc")
→ 완료
```

### 20분
```fl
(service.create "api" "desc")
(db.table "data" {...})
(route.get "/data" list-data)
(route.post "/data" create-data)
(deploy)
→ 완전한 API 배포
```

### 1시간
```fl
(service.create "crm" "CRM")
;; 10개 엔드포인트
;; 5개 테이블
;; 인증 + 권한
;; 로깅 + 모니터링
(deploy)
→ 완전한 CRM 배포
```

---

## 당신의 개발 프로세스

```
1. 요구사항 이해
   ↓
2. 서비스 생성 (service.create)
   ↓
3. 데이터 설계 (db.table)
   ↓
4. API 설계 (route.*)
   ↓
5. 핵심 로직 구현
   ↓
6. 테스트 작성
   ↓
7. 배포 (deploy)
   ↓
8. 모니터링 (플랫폼이 함)
```

---

## 다시 한 번: 당신의 책임

```
당신:          비즈니스 로직
플랫폼:        인프라 + 보안 + 배포 + 운영
결과:          5분 안에 배포된 서비스
```

---

## 에러 응답 패턴

AI는 성공 사례보다 실패 사례에서 더 많이 배웁니다.

### 데이터 없음

```fl
(route.get "/items/:id" (fn [$req]
  (let [item (db.first "items" {"id" id})]
    (if (nil item)
      (error 404 "Item not found")
      (server_json item)))))
```

응답:
```json
{
  "status": "error",
  "code": "NOT_FOUND",
  "message": "Item not found"
}
```

### 중복 생성

```fl
(route.post "/users" (fn [$req]
  (let [email (get (get $req "body") "email")]
    (if (db.first "users" {"email" email})
      (error 409 "Email already exists")
      (db.insert "users" ...)))))
```

응답:
```json
{
  "status": "error",
  "code": "CONFLICT",
  "message": "Email already exists"
}
```

### 트랜잭션 실패

```fl
(route.post "/transfer" (fn [$req]
  (try
    (db.transaction (fn []
      (db.update "accounts" {"balance" (- balance amount)} from-id)
      (db.update "accounts" {"balance" (+ balance amount)} to-id)))
    (catch [error]
      (error 500 "Transfer failed, rolled back")))))
```

응답 (실패 시):
```json
{
  "status": "error",
  "code": "TRANSACTION_FAILED",
  "message": "Transfer failed, rolled back"
}
```

### 검증 실패

```fl
(route.post "/users" (fn [$req]
  (let [data (get $req "body")]
    (if (< (length (get data "password")) 8)
      (error 400 "Password must be at least 8 characters")
      (db.insert "users" data)))))
```

응답:
```json
{
  "status": "error",
  "code": "VALIDATION_ERROR",
  "message": "Password must be at least 8 characters"
}
```

---

## 패턴 8: Agent 개발 (새로운 기능)

Agent는 자동화된 작업을 실행하는 장기 프로세스입니다.

```fl
;; Agent 정의
(agent.create "writer" {
  "system_prompt" "You are a blog post writer"
  "tools" ["web_search" "db_insert"]
})

;; Agent 실행 (비동기)
(route.post "/write" (fn [$req]
  (let [topic (get (get $req "body") "topic")
        task-id (agent.run "writer" {"topic" topic})]
    (server_json {"task_id" task-id}))))

;; 상태 확인
(route.get "/write/:task-id" (fn [$req]
  (let [task-id (get (get $req "params") "task-id")
        status (agent.status task-id)]
    (server_json status))))
```

### Agent Memory (Context 유지)

```fl
;; 메모리 저장
(agent.memory-set "writer" "user-context" {
  "name" "John"
  "style" "technical"
})

;; 메모리 조회
(let [ctx (agent.memory-get "writer" "user-context")]
  ;; {"name" "John", "style" "technical"}
  )

;; 메모리 삭제
(agent.memory-delete "writer" "user-context")
```

### Agent Workflow

```fl
;; 복합 워크플로우
(agent.workflow "content-pipeline" [
  {:step "search" :agent "researcher"}
  {:step "write" :agent "writer"}
  {:step "review" :agent "editor"}
  {:step "publish" :agent "publisher"}
])

;; 실행
(let [result (agent.run-workflow "content-pipeline" input)]
  (server_json result))
```

---

## 참고 문서

Hive 플랫폼의 전체 명세:

| 문서 | 내용 |
|------|------|
| [SPEC-001](SPEC-001-PLATFORM-CHARTER.md) | 플랫폼 원칙 및 목표 |
| [SPEC-004](SPEC-004-PLATFORM-API.md) | API 전체 참고 |
| [SPEC-007](SPEC-007-SECURITY.md) | 보안 규칙 |
| [API_REFERENCE.md](API_REFERENCE.md) | 함수 상세 설명 |

---

**상태**: ✅ APPROVED (2026-05-23, v1.1 수정)  
**담당**: Platform Architect  
**대상**: All AI Agents (Claude, GPT, etc)

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.1 | 2026-05-23 | 에러 패턴, Agent 가이드, 컨텍스트 명확화 추가 |
| 1.0 | 2026-05-23 | 초판 작성 |
