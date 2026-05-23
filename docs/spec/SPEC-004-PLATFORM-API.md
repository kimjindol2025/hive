# 📚 SPEC-004: Platform API

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: None (Spec Only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23

---

## API 계층 (모든 API는 FreeLang에서만 사용 가능)

---

## 1. SERVICE API

### service.create(name: string, description: string) → ServiceHandle

```fl
(let [$svc (service.create "myapp" "My awesome app")]
  $svc)
```

**동작**:
1. 포트 자동할당 (40200+)
2. 폴더 구조 생성
3. .projectrc.json 생성
4. FREEDOC.fds 생성
5. git 초기화

**반환**:
```fl
{
  "status": "created"
  "name": "myapp"
  "port": 40203
  "path": "/home/kimjin/..."
}
```

**제약**:
- name은 lowercase, no spaces
- 중복 불가
- 최대 50자

---

### service.list() → array

```fl
(service.list)
```

모든 서비스 목록 반환

---

### service.status(name: string) → ServiceStatus

```fl
(service.status "myapp")
```

**반환**:
```fl
{
  "name": "myapp"
  "status": "running"
  "port": 40203
  "uptime": "2 days 3 hours"
  "cpu": 12.5
  "memory": 256
}
```

---

## 2. ROUTE API

### route.get(path: string, handler: function)

```fl
(route.get "/customers" handle-list-customers)
```

GET 요청 처리

---

### route.post(path: string, handler: function)

```fl
(route.post "/customers" handle-create-customer)
```

POST 요청 처리

---

### route.patch(path: string, handler: function)

```fl
(route.patch "/customers/:id" handle-update-customer)
```

PATCH 요청 처리

---

### route.delete(path: string, handler: function)

```fl
(route.delete "/customers/:id" handle-delete-customer)
```

DELETE 요청 처리

---

### route.middleware(handler: function)

```fl
(route.middleware auth-check-middleware)
```

모든 요청에 미들웨어 적용

---

## 3. DATABASE API

### db.table(name: string, schema: object)

```fl
(db.table "customers" {
  "id" "uuid primary"
  "name" "string required"
  "email" "string unique"
  "created_at" "timestamp"
})
```

테이블 정의 (자동 생성)

---

### db.insert(table: string, data: object) → bool

```fl
(db.insert "customers" {
  "name" "John"
  "email" "john@example.com"
})
```

데이터 삽입

---

### db.query(sql: string, params: array) → array

```fl
(db.query "SELECT * FROM customers WHERE email = ?" ["john@example.com"])
```

SQL 쿼리 실행

---

### db.update(table: string, data: object, id: string) → bool

```fl
(db.update "customers" {"name" "Jane"} "uuid-123")
```

데이터 수정

---

### db.delete(table: string, id: string) → bool

```fl
(db.delete "customers" "uuid-123")
```

데이터 삭제

---

### db.migrate() → bool

```fl
(db.migrate)
```

모든 테이블 생성

---

## 4. AUTH API

### auth.register(email: string, password: string) → User

```fl
(auth.register "user@example.com" "password123")
```

사용자 가입

---

### auth.login(email: string, password: string) → Token

```fl
(auth.login "user@example.com" "password123")
```

로그인 (JWT 토큰 반환)

---

### auth.verify(token: string) → User | nil

```fl
(auth.verify "jwt-token-string")
```

토큰 검증

---

### auth.user() → User

```fl
(auth.user)
```

현재 사용자 정보 (요청 컨텍스트에서)

---

## 5. STORAGE API

### storage.upload(path: string, file: binary) → string

```fl
(storage.upload "/images/photo.jpg" file-content)
```

파일 업로드 (CDN URL 반환)

---

### storage.download(path: string) → binary

```fl
(storage.download "/images/photo.jpg")
```

파일 다운로드

---

### storage.delete(path: string) → bool

```fl
(storage.delete "/images/photo.jpg")
```

파일 삭제

---

### storage.list(dir: string) → array

```fl
(storage.list "/images")
```

디렉토리 파일 목록

---

## 6. MAIL API

### mail.send(to: string, subject: string, body: string) → bool

```fl
(mail.send "user@example.com" "Welcome" "Hello {{name}}")
```

이메일 발송

---

### mail.queue(to: string, subject: string, body: string, delay: number) → bool

```fl
(mail.queue "user@example.com" "Reminder" "Don't forget..." 3600)
```

이메일 큐 등록 (delay초 후 발송)

---

### mail.schedule(to: string, subject: string, body: string, cron: string) → bool

```fl
(mail.schedule "admin@example.com" "Daily Report" "{{report}}" "0 9 * * *")
```

정기 이메일 설정 (cron 형식)

---

## 7. TASK API

### task.create(name: string, handler: function) → TaskHandle

```fl
(task.create "import-data" handle-import)
```

일회성 작업 생성

---

### task.schedule(name: string, handler: function, cron: string) → TaskHandle

```fl
(task.schedule "daily-cleanup" handle-cleanup "0 2 * * *")
```

반복 작업 스케줄

---

### task.wait(task-id: string) → any

```fl
(task.wait task-id)
```

작업 완료 대기

---

### task.retry(task-id: string) → bool

```fl
(task.retry task-id)
```

실패한 작업 재시도

---

## 8. DEPLOY API

### deploy() → DeployResult

```fl
(deploy)
```

**동작 (순서)**:

**MUST** (필수):
- MUST-1 Syntax Validation — 배포 전 필수
- MUST-2 Security Validation — 배포 전 필수
- MUST-3 Package Build — 바이너리 생성 필수
- MUST-4 Runtime Start — 프로세스 시작 필수
- MUST-5 Health Verification — 배포 검증 필수

**SHOULD** (권장):
3. 테스트 실행 (Test) — Alpha에서는 선택, v1.0에는 포함
5. 패키징 (Package) — 배포 아티팩트 저장 권장
10. 모니터링 활성화 (Monitoring) — 운영 중 권장

**FUTURE** (미래):
6. SSL 설정 (SSL) — v1.1에서 자동화 계획
7. 도메인 연결 (Domain) — v1.1에서 자동화 계획

**반환**:
```fl
{
  "status": "deployed"
  "url": "https://myapp.service.example.com"
  "port": 40203
  "timestamp": "2026-05-23T..."
}
```

---

### rollback() → bool

```fl
(rollback)
```

이전 버전으로 복구

---

## 9. MONITORING API

### monitor.status() → Status

```fl
(monitor.status)
```

시스템 상태 확인

---

### monitor.logs(service: string, lines: number) → array

```fl
(monitor.logs "myapp" 100)
```

로그 조회

---

### monitor.alert(threshold: number, action: string) → bool

```fl
(monitor.alert 80 "cpu_spike")
```

알림 설정

---

## 10. AGENT API

### agent.create(name: string, config: object) → AgentHandle

```fl
(agent.create "writer" {
  "system_prompt" "You are a blog post writer"
  "tools" ["web_search" "db_insert"]
})
```

에이전트 등록

---

### agent.run(name: string, input: object) → TaskID

```fl
(agent.run "writer" {"topic" "AI Safety"})
```

에이전트 실행 (비동기, TaskID 반환)

---

### agent.status(task-id: string) → Status

```fl
(agent.status task-id)
```

에이전트 작업 상태 조회

응답:
```json
{
  "task_id": "...",
  "status": "running|completed|failed",
  "progress": 45,
  "output": {...}
}
```

---

### agent.memory-set(agent: string, key: string, value: object) → bool

```fl
(agent.memory-set "writer" "user-context" {
  "name" "John"
  "style" "technical"
})
```

에이전트 메모리 저장

---

### agent.memory-get(agent: string, key: string) → object | nil

```fl
(agent.memory-get "writer" "user-context")
```

에이전트 메모리 조회

---

### agent.memory-delete(agent: string, key: string) → bool

```fl
(agent.memory-delete "writer" "user-context")
```

에이전트 메모리 삭제

---

### agent.workflow(name: string, steps: array) → WorkflowHandle

```fl
(agent.workflow "content-pipeline" [
  {:step "search" :agent "researcher"}
  {:step "write" :agent "writer"}
  {:step "review" :agent "editor"}
])
```

에이전트 워크플로우 정의

---

## 11. 핸들러 서명 (Handler Signature)

모든 route handler는 이 서명을 따름:

```fl
(defn handle-list [$req]
  (let [
    [$method (get $req "method")]
    [$path (get $req "path")]
    [$body (get $req "body")]
    [$query (get $req "query")]
    [$headers (get $req "headers")]
  ]
    ;; 처리 로직
    (server_json {...})))
```

---

## 12. Error Handling

모든 API는 에러를 일관되게 처리:

```fl
{
  "status": "error"
  "code": "SERVICE_NOT_FOUND"
  "message": "Service 'xyz' does not exist"
  "timestamp": "2026-05-23T..."
}
```

---

## 13. 응답 포맷

### 성공 응답
```fl
{
  "status": "success"
  "data": {...}
  "timestamp": "2026-05-23T..."
}
```

### 에러 응답
```fl
{
  "status": "error"
  "code": "ERROR_CODE"
  "message": "Human readable message"
  "timestamp": "2026-05-23T..."
}
```

---

---

## 호환성 주의 (Compatibility Notice)

### 현재 구현 vs v1.0 목표

```
이 SPEC-004는 Hive v1.0 공식 API입니다.

현재 구현(Alpha Phase 1)과 다를 수 있습니다.

예:
- 명세: (service.create "app" "desc")
- 현재: (service-create "app") [임시]
- v1.0: (service.create "app" "desc") [목표]

모든 구현은 위 공식 API(점(.)로 표기)를 따릅니다.
```

---

## API 호출 규칙

### Rule 1: Immutability
```fl
(service.create "app" "desc")  ;; OK - 변경 없음
(service.create "app" "desc")  ;; Error - 이미 존재
```

### Rule 2: Idempotency (배포)
```fl
(deploy)  ;; OK
(deploy)  ;; OK (멱등성 - 같은 결과)
```

### Rule 3: Consistency
```fl
모든 API는 같은 패턴을 따름:
- 입력: 명확한 파라미터
- 출력: 일관된 응답 포맷
- 에러: 표준화된 에러 코드
```

---

## 예제: 완전한 서비스

```fl
;; 1. 서비스 생성
(service.create "shop" "Shopping platform")

;; 2. 테이블 정의
(db.table "products" {
  "id" "uuid primary"
  "name" "string required"
  "price" "decimal"
})

(db.table "orders" {
  "id" "uuid primary"
  "user_id" "uuid"
  "total" "decimal"
})

;; 3. 인증
(route.middleware auth-check)

;; 4. API
(route.get "/products" list-products)
(route.post "/products" create-product)
(route.post "/order" create-order)

;; 5. 저장소
(route.post "/upload" handle-upload)

;; 6. 배포
(db.migrate)
(deploy)
```

---

## 상태 코드

```
200: OK
201: Created
400: Bad Request
401: Unauthorized
403: Forbidden
404: Not Found
409: Conflict (서비스 이미 존재)
500: Server Error
503: Service Unavailable
```

---

## API 변경 정책

```
Breaking Changes: 메이저 버전 + 문서 공지
Non-Breaking Changes: 마이너 버전 + 자동 전환
Bug Fixes: 패치 버전

현재: v1.0
```

---

## 다음 SPEC

| SPEC | 제목 |
|------|------|
| 005 | Template Spec |
| 006 | Deploy Spec |
| 007 | Security Spec |

---

**상태**: ✅ APPROVED (2026-05-23)  
**담당**: Platform Architect  
**다음 검토**: 2026-06-23
