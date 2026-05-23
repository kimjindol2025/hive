# 📋 Hive Platform Specification v1.0 (Consolidated Reference)

**버전**: 1.0.0  
**상태**: Reference Only  
**Canonical Sources**: SPEC-001 through SPEC-008 (see below)  
**날짜**: 2026-05-23  
**담당**: Platform Architecture

⚠️ **중요**: 이 문서는 개별 SPEC의 **스냅샷**입니다.  
최신 정보는 하단 Canonical Sources를 참고하세요.  

---

## 프리앰블

이 문서는 Hive Platform의 **공식 v1.0 명세**입니다.

모든 구현은 이 명세를 따릅니다.  
명세 변경은 메이저 버전 업데이트입니다.

---

# 01. Platform Charter

## 목적

**AI가 인프라 지식 없이 서비스를 생성, 운영, 배포할 수 있는 AI-Native Service Platform 제공**

## 범위

### 플랫폼이 책임지는 영역

```
✅ Frontend Hosting        (정적 파일, 서버사이드 렌더링)
✅ Backend Runtime        (FreeLang 실행 환경)
✅ Database              (생성, 마이그레이션, 관리)
✅ Authentication        (로그인, 권한, 인증)
✅ Storage              (파일 저장소, CDN)
✅ Queue                (비동기 작업)
✅ Monitoring           (메트릭, 로그, 알림)
✅ Deployment           (배포, 롤백, 버전 관리)
✅ AI Runtime           (에이전트 실행)
✅ Workflow             (자동화)
✅ Vector Search        (벡터 DB, RAG)
```

### 플랫폼이 책임지지 않는 영역

```
❌ OS 관리               (User가 관리)
❌ VM 생성              (User가 관리)
❌ Kubernetes           (내부 사용, 노출 X)
❌ Network 설계         (플랫폼이 투명하게 처리)
❌ Load Balancer 설정   (자동 처리)
❌ SSL 설정            (자동 처리)
```

## 핵심 7가지 원칙

```
P-001 AI First
      모든 API는 AI가 이해하기 쉽게 설계

P-002 Service First
      인프라가 아닌 서비스 중심

P-003 Convention First
      설정보다 규칙 우선

P-004 Secure By Default
      기본 설정이 항상 안전

P-005 Deploy By Default
      배포를 기본 지원 (deploy() 한 줄)

P-006 Isolation By Default
      서비스간 완전 분리 (파일, DB, 네트워크)

P-007 One-Command Everything
      모든 작업을 한 줄 명령어로
```

---

# 02. Architecture

## 계층 구조

```
┌─────────────────────┐
│        AI           │  AI가 작성하는 코드
└──────────┬──────────┘
           │ (FreeLang)
           ↓
┌──────────────────────────────┐
│    FreeLang SDK              │  공식 API
│  ├─ service.*               │  (platform.*)
│  ├─ route.*                 │
│  ├─ db.*                    │
│  └─ ... (10개 API)           │
└──────────┬───────────────────┘
           │
           ↓
┌──────────────────────────────┐
│    Platform API              │  추상화 계층
│  ├─ ServiceManager          │
│  ├─ DeploymentEngine        │
│  ├─ RuntimeEngine           │
│  └─ ...                     │
└──────────┬───────────────────┘
           │
           ↓
┌──────────────────────────────┐
│    Runtime Layer             │  실행 환경
│  ├─ Gateway (진입점)        │
│  ├─ Process Manager (PM2)   │
│  ├─ ResourceManager         │
│  └─ MonitoringEngine        │
└──────────┬───────────────────┘
           │
           ↓
┌──────────────────────────────┐
│  Infrastructure (감춤)       │
│  ├─ Database                │
│  ├─ Storage                 │
│  ├─ Cache                   │
│  ├─ Queue                   │
│  └─ Monitoring              │
└──────────────────────────────┘
```

## Runtime 구성 요소

### Gateway
```
역할:
- API 진입점
- 인증
- 라우팅
- Rate Limiting
```

### Service Manager
```
역할:
- 서비스 생성/삭제
- 배포 관리
- 상태 추적
- 리소스 할당
```

### Runtime Engine
```
역할:
- FreeLang 코드 실행
- 프로세스 관리 (PM2)
- 자원 제한 (CPU, Memory)
- 샌드박스 격리
```

### Resource Manager
```
역할:
- Database 생성 및 관리
- Storage 할당
- Cache 관리
- Queue 운영
```

### Deployment Engine
```
역할:
- Build (컴파일)
- Test (자동 테스트)
- Package (패키징)
- Release (배포)
- Rollback (복구)
```

### Monitoring Engine
```
역할:
- Metrics 수집
- Logs 저장
- Alerts 발생
- Health Check
```

---

# 03. Project Layout

모든 프로젝트는 동일한 구조를 따릅니다:

```
project/
│
├── app.fl                 # 서비스 진입점
│
├── frontend/              # UI (선택사항)
│   ├── index.html
│   ├── style.css
│   └── app.js
│
├── backend/               # API (선택사항)
│   ├── handlers.fl
│   ├── db.fl
│   └── utils.fl
│
├── database/              # 스키마 정의
│   └── schema.sql
│
├── storage/               # 파일 저장소
│
├── workflow/              # 자동화 워크플로우
│   └── automation.fl
│
├── agent/                 # AI 에이전트
│   ├── main.fl
│   ├── tools.fl
│   └── memory.fl
│
├── tests/                 # 테스트
│   ├── unit/
│   ├── integration/
│   └── e2e/
│
├── docs/                  # 문서
│   └── README.md
│
├── .env                   # 환경변수 (자동 생성)
├── .projectrc.json        # 메타데이터 (자동 생성)
├── FREEDOC.fds           # 상태 관리 (자동 생성)
└── service.yaml          # 배포 설정 (자동 생성)
```

### app.fl (필수)

서비스의 진입점. 초기 route 정의:

```fl
(service.create "myapp")
(route.get "/" handler-index)
(route.post "/api/data" handler-create)
(deploy)
```

---

# 04. Platform API

## 4.1 Service API

### service.create(name: string, description: string) → ServiceHandle

```fl
(service.create "blog" "Blogging platform")
```

**동작**:
- 포트 자동할당
- 폴더 생성
- 메타데이터 생성
- git 초기화

**반환**: ServiceHandle

---

### service.delete(id: string) → bool

```fl
(service.delete "blog")
```

**동작**:
- 배포된 서비스 중지
- 폴더 삭제 (백업 후)
- 메타데이터 삭제

---

### service.status(id: string) → ServiceStatus

```fl
(service.status "blog")
```

**반환**:
```json
{
  "name": "blog",
  "state": "running",
  "port": 40203,
  "uptime": 172800,
  "health": "ok"
}
```

---

## 4.2 Deploy API

### deploy() → DeployResult

```fl
(deploy)
```

**순서**:
1. Syntax Check (문법 검사)
2. Security Scan (보안 스캔)
3. Test Run (테스트 실행)
4. Build (빌드)
5. Package (패키징)
6. Publish (배포)
7. Health Check (헬스 체크)
8. Activate (활성화)

**반환**:
```json
{
  "status": "deployed",
  "version": "1.0.0",
  "url": "https://blog.hive.service.example.com",
  "port": 40203
}
```

---

### rollback(version: string) → bool

```fl
(rollback "0.9.0")
```

이전 버전으로 복구

---

## 4.3 Database API

### db.create(name: string, schema: object)

```fl
(db.create "posts" {
  "id" "uuid primary"
  "title" "string"
  "content" "text"
})
```

---

### db.query(sql: string, params: array) → array

```fl
(db.query "SELECT * FROM posts WHERE id = ?" [id])
```

---

### db.insert(table: string, data: object) → bool

```fl
(db.insert "posts" {
  "title" "My Post"
  "content" "Content here"
})
```

---

### db.update(table: string, data: object, id: string) → bool

```fl
(db.update "posts" {"title" "New Title"} post-id)
```

---

### db.delete(table: string, id: string) → bool

```fl
(db.delete "posts" post-id)
```

---

## 4.4 Storage API

### file.upload(path: string, content: binary) → string

```fl
(file.upload "/images/photo.jpg" file-content)
```

**반환**: CDN URL

---

### file.download(path: string) → binary

```fl
(file.download "/images/photo.jpg")
```

---

### file.delete(path: string) → bool

```fl
(file.delete "/images/photo.jpg")
```

---

## 4.5 Cache API

### cache.get(key: string) → any

```fl
(cache.get "user:123")
```

---

### cache.set(key: string, value: any, ttl: number) → bool

```fl
(cache.set "user:123" user-data 3600)
```

---

### cache.delete(key: string) → bool

```fl
(cache.delete "user:123")
```

---

## 4.6 Queue API

### queue.push(job: object) → JobId

```fl
(queue.push {
  "type" "send-email"
  "to" "user@example.com"
})
```

---

### queue.pop() → Job

```fl
(queue.pop)
```

---

### queue.size() → number

```fl
(queue.size)
```

---

## 4.7 Auth API

### auth.login(email: string, password: string) → Token

```fl
(auth.login "user@example.com" "password")
```

---

### auth.logout() → bool

```fl
(auth.logout)
```

---

### auth.user() → User

```fl
(auth.user)
```

현재 인증된 사용자 반환

---

## 4.8 Mail API

### mail.send(to: string, subject: string, body: string) → bool

```fl
(mail.send "user@example.com" "Welcome" "Hello!")
```

---

## 4.9 Notification API

### notify.send(channel: string, message: string) → bool

```fl
(notify.send "slack" "Deployment completed")
```

---

## 4.10 Route API

### route.get(path: string, handler: function)

```fl
(route.get "/users" list-users)
```

---

### route.post(path: string, handler: function)

```fl
(route.post "/users" create-user)
```

---

### route.patch(path: string, handler: function)

```fl
(route.patch "/users/:id" update-user)
```

---

### route.delete(path: string, handler: function)

```fl
(route.delete "/users/:id" delete-user)
```

---

# 05. Template Specification

## 5.1 BLOG

### 생성

```fl
(service.create "blog" "Blogging platform")
```

### 자동 생성 자원

```
frontend/   - HTML UI
backend/    - API
database/   - schema
auth/       - 로그인
```

### 기본 테이블

```
posts       - 게시글
comments    - 댓글
users       - 사용자
```

### 기본 API

```
GET    /posts
GET    /posts/:id
POST   /posts
PATCH  /posts/:id
DELETE /posts/:id
```

---

## 5.2 SHOP

### 자동 생성 자원

```
catalog     - 상품 관리
cart        - 장바구니
order       - 주문
payment     - 결제
```

### 기본 테이블

```
products
orders
customers
cart_items
```

---

## 5.3 CHAT

### 기본 기능

```
room        - 채팅방
member      - 참여자
message     - 메시지
```

---

## 5.4 CRM

### 기본 기능

```
customer    - 고객
ticket      - 지원 티켓
activity    - 활동 로그
```

---

## 5.5 DASHBOARD

### 기본 기능

```
widget      - 위젯
chart       - 차트
metric      - 메트릭
```

---

# 06. Deployment Specification

## 6.1 Build Process

```
Source Code
    ↓
Syntax Check
    ↓
Compile
    ↓
Test Run
    ↓
Package
```

## 6.2 Release Process

```
Package
    ↓
Deploy to Staging
    ↓
Health Check
    ↓
Activate Production
```

## 6.3 Rollback

```
Current Version
    ↓
Previous Version

자동 가능 (with confirmation)
```

## 6.4 Version Format

```
major.minor.patch

예: 1.2.3
```

---

# 07. Security Specification

## SEC-001: Service Isolation

```
서비스간 파일 접근 금지
- 각 서비스: 독립 디렉토리
- 크로스 서비스 접근: 불가능
- API를 통한 접근만 가능
```

## SEC-002: Database Isolation

```
서비스간 DB 접근 금지
- 각 서비스: 독립 데이터베이스
- 크로스 서비스 쿼리: 불가능
```

## SEC-003: Queue Isolation

```
서비스간 큐 접근 금지
- 각 서비스: 독립 큐
```

## SEC-004: Secret Encryption

```
모든 Secret 암호화
- .env 파일: AES-256
- 저장소: 암호화된 Vault
- 런타임: 필요시에만 복호화
```

## SEC-005: HTTPS

```
모든 통신: HTTPS 필수
- TLS 1.2+
- 자동 인증서 (Let's Encrypt)
- HTTP → HTTPS 리다이렉트
```

## SEC-006: API Authentication

```
모든 API: 인증 기본 활성화
- JWT 토큰
- 서명: HS256
- TTL: 24시간
```

## SEC-007: Audit Logging

```
모든 작업: 로깅
- 접근 로그
- 변경 로그
- 삭제 로그
- 보관: 90일 이상
```

---

# 08. AI Developer Guide

## 8.1 기본 워크플로우

```fl
;; 1. 서비스 생성
(service.create "myservice" "My service")

;; 2. API 정의
(route.get "/data" handler-list)
(route.post "/data" handler-create)

;; 3. DB 정의
(db.create "data" {
  "id" "uuid primary"
  "value" "string"
})

;; 4. 배포
(deploy)
```

## 8.2 CRUD 패턴

```fl
;; List
(route.get "/items" (fn [$req]
  (let [items (db.query "SELECT * FROM items")]
    (server_json items))))

;; Get
(route.get "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")]
    (server_json (db.query "SELECT * FROM items WHERE id = ?" [id])))))

;; Create
(route.post "/items" (fn [$req]
  (let [data (get $req "body")]
    (db.insert "items" data)
    (server_json data))))

;; Update
(route.patch "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")
        data (get $req "body")]
    (db.update "items" data id)
    (server_json data))))

;; Delete
(route.delete "/items/:id" (fn [$req]
  (let [id (get (get $req "params") "id")]
    (db.delete "items" id)
    (server_json {"ok" true}))))
```

---

# 09. Agent Runtime Specification

## 9.1 Agent

### 생성

```fl
(agent.create "writer")
```

### 실행

```fl
(agent.run)
```

## 9.2 Memory

### 저장

```fl
(agent.memory.put "key" "value")
```

### 조회

```fl
(agent.memory.get "key")
```

## 9.3 Workflow

### 생성

```fl
(workflow.create "send-email" [
  (task "fetch-user")
  (task "render-template")
  (task "send-mail")
])
```

### 실행

```fl
(workflow.run "send-email")
```

## 9.4 Tool

### 호출

```fl
(tool.call "search" {"query" "..."})
```

## 9.5 Knowledge

### 검색

```fl
(knowledge.search "query")
```

### 저장

```fl
(knowledge.store "document")
```

---

# 10. Monitoring Specification

## 10.1 Metrics

수집 항목:

```
CPU Usage
Memory Usage
Request Count
Error Rate
Response Latency
```

## 10.2 Logs

기록 항목:

```
Access Logs
Error Logs
Audit Logs
Agent Logs
```

## 10.3 Health Check

```fl
(health.check)
```

반환: `ok` / `degraded` / `down`

## 10.4 Alerts

생성:

```fl
(alert.create {
  "metric" "cpu"
  "threshold" 80
  "action" "notify"
})
```

---

# 부록 A: 용어 정의

| 용어 | 정의 |
|------|------|
| Service | 플랫폼에서 실행되는 서비스 (1개 = 1 포트) |
| Project | 서비스의 소스 코드 디렉토리 |
| Deployment | 서비스를 배포하는 행위 |
| Runtime | 서비스 실행 환경 |
| API | 서비스가 제공하는 HTTP 엔드포인트 |
| Database | 서비스의 데이터 저장소 |
| Storage | 서비스의 파일 저장소 |
| Agent | AI 에이전트 실행 환경 |
| Workflow | 자동화된 작업 흐름 |

---

# 부록 B: 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 |

---

# 부록 C: 다음 버전 계획

### v1.1 (2026-06-23 예정)

```
SPEC-009: Data Types & Signatures
          (API 입력/출력 타입 정의)

SPEC-010: RBAC & Permissions
          (권한 모델)

SPEC-011: Multi-Tenancy
          (테넌트 격리)

SPEC-012: Quotas & Rate Limiting
          (리소스 제한)

SPEC-013: Billing Model
          (과금 모델)
```

---

# 부록 A: Canonical API Reference

⚠️ **공식 API 정의는 SPEC-004-PLATFORM-API.md를 참고하세요.**

본 통합본의 API 호출은 설명용입니다. 실제 구현은 SPEC-004를 따르세요.

---

# 부록 B: API 호환성 (공식 v1.0 API 목록)

| 카테고리 | 공식 API | 상태 |
|---------|---------|------|
| Service | service.create/list/status | 📄 Spec Only |
| Database | db.table/insert/query/update/delete/list/first | 📄 Spec Only |
| Route | route.get/post/patch/delete/middleware | 📄 Spec Only |
| Storage | storage.upload/download/delete/list | 📄 Spec Only (file.* 아님) |
| Task | task.create/schedule/wait/retry | 📄 Spec Only (queue.* 아님) |
| Mail | mail.send/queue/schedule | 📄 Spec Only |
| Auth | auth.register/login/verify/user | 📄 Spec Only |
| Deploy | deploy/rollback | 📄 Spec Only |
| Monitor | monitor.status/logs/alert | 📄 Spec Only |
| Agent | agent.create/run/status/memory | 📄 Spec Only |

---

# 부록 C: Canonical Sources

**공식 명세 (최신 버전)**:

| 주제 | 파일 | 상태 |
|------|------|------|
| Vision | SPEC-001-PLATFORM-CHARTER.md | ✅ Approved |
| Architecture | SPEC-002-ARCHITECTURE.md | ✅ Approved |
| **API (공식)** | **SPEC-004-PLATFORM-API.md** | **✅ Approved** |
| Security | SPEC-007-SECURITY.md | ✅ Approved |
| AI Guide | SPEC-008-AI-DEVELOPER-GUIDE.md | ✅ Approved (v1.1) |
| Templates | SPEC-005-TEMPLATE-SPECIFICATION.md | ✅ Approved |
| Status | CAPABILITY-MATRIX.md | 📊 Current |

---

# 문서 상태

**SPEC-PLATFORM-v1.0-COMPLETE.md**:
- 🔄 **Reference Snapshot** (최신이 아닐 수 있음)
- 주간 재생성 예정
- 최신 정보는 위의 Canonical Sources 참고

---

**작성**: Platform Architect  
**검토**: Security Architect  
**상태**: ✅ Approved (Reference Only, FINAL 아님)  
**날짜**: 2026-05-23  

---

**⚠️ 이 통합본은 개별 SPEC의 스냅샷입니다.**

**구현은 Canonical Sources(SPEC-001~008)를 따릅니다.**

**이 통합본과 개별 SPEC이 상충하면 SPEC-004(API)를 기준으로 합니다.**
