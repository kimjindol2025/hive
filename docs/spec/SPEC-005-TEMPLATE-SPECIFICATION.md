# 📦 SPEC-005: Template Specification

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: None (Spec Only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23  
**중요도**: P0 (Critical)

---

## 목적

```
각 서비스 타입별로 이미 설계된 표준 구조를 제공하여
AI가 5분 안에 기본 구조를 완성하고 비즈니스 로직에만 집중하도록 함
```

---

## 핵심 철학

```
Template이 잘되어 있으면
→ AI가 pattern을 학습
→ 파생 서비스 무한 생성 가능

Template 품질 > Template 개수
```

---

## 7가지 Template 개요

| # | Template | 사용 사례 | 복잡도 | 배포시간 |
|---|----------|---------|--------|---------|
| 1 | **Blog** | 블로그, 뉴스, 게시판 | ⭐ 낮음 | 5분 |
| 2 | **Shop** | 전자상거래, 마켓플레이스 | ⭐⭐⭐ 중간 | 15분 |
| 3 | **Chat** | 메신저, 실시간 협업 | ⭐⭐⭐ 중간 | 15분 |
| 4 | **CRM** | 고객 관리, 영업 | ⭐⭐⭐⭐ 높음 | 20분 |
| 5 | **Dashboard** | 분석, 모니터링, 리포팅 | ⭐⭐⭐⭐ 높음 | 20분 |
| 6 | **API Gateway** | 마이크로서비스, 통합 | ⭐⭐⭐⭐⭐ 매우높음 | 30분 |
| 7 | **Agent** | AI 에이전트, 자동화 | ⭐⭐⭐⭐⭐ 매우높음 | 30분 |

---

## Template 선택 기준

### Q1: 주요 기능은?
- **데이터 표시** → Blog / Dashboard
- **거래 처리** → Shop / CRM
- **실시간 통신** → Chat
- **외부 연동** → API Gateway
- **AI 자동화** → Agent

### Q2: 사용자는 누구?
- **일반 사용자** → Blog / Shop / Chat
- **기업 담당자** → CRM / Dashboard
- **시스템** → API Gateway / Agent

### Q3: 데이터 복잡도는?
- **단순 (테이블 1-3개)** → Blog
- **중간 (테이블 4-8개)** → Shop / Chat
- **복잡 (테이블 10+)** → CRM / Dashboard
- **매우복잡 (다중 시스템)** → API Gateway / Agent

---

# Template 1: Blog

## 개요

```
텍스트 중심 콘텐츠 플랫폼
- 글쓰기, 편집, 공개, 삭제
- 카테고리, 태그, 검색
- 댓글 시스템
- 접근 제어 (공개/비공개)
```

## 사용 사례

```
✅ 블로그
✅ 뉴스 포털
✅ 게시판
✅ 문서 저장소
✅ Wiki
```

## 데이터 모델

```fl
(db.table "posts" {
  "id" "uuid primary"
  "user_id" "uuid required"
  "title" "string required max:200"
  "slug" "string unique"
  "content" "text"
  "category" "string"
  "tags" "json"
  "status" "enum:draft,published,archived"
  "published_at" "timestamp"
  "view_count" "integer default:0"
  "created_at" "timestamp"
  "updated_at" "timestamp"
})

(db.table "comments" {
  "id" "uuid primary"
  "post_id" "uuid required"
  "user_id" "uuid required"
  "content" "text required"
  "created_at" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Post 관리
(route.get "/posts" list-posts)                    ;; 전체 목록 (페이징)
(route.get "/posts/:id" get-post)                  ;; 상세
(route.post "/posts" create-post)                  ;; 작성 (인증 필수)
(route.patch "/posts/:id" update-post)             ;; 편집 (작성자만)
(route.delete "/posts/:id" delete-post)            ;; 삭제 (작성자만)
(route.get "/posts/search" search-posts)           ;; 검색

;; Comment 관리
(route.post "/posts/:id/comments" add-comment)     ;; 댓글 추가
(route.get "/posts/:id/comments" list-comments)    ;; 댓글 목록
(route.delete "/comments/:id" delete-comment)      ;; 댓글 삭제
```

## 폴더 구조

```
blog/
├── app/
│   ├── server.fl           (메인 서버)
│   ├── handlers/
│   │   ├── posts.fl        (Post API)
│   │   └── comments.fl     (Comment API)
│   └── models/
│       ├── post.fl         (데이터 모델)
│       └── comment.fl
├── public/
│   └── index.html          (프론트엔드)
├── .env
├── .projectrc.json
└── FREEDOC.fds
```

## 배포 타임라인

```
1. 생성             (1분)   service.create("blog" "...")
2. 테이블 설계      (2분)   db.table()
3. 핸들러 작성      (5분)   route handlers
4. 배포             (1분)   deploy()
───────────────────────────
총 9분 (목표: 5분)
```

## 보안 체크리스트

```
□ 인증: 글쓰기/편집/삭제 시 user_id 검증
□ 인증: 공개 여부 확인 후 조회 허용
□ 입력: 제목 길이 제한 (max:200)
□ 입력: 댓글 욕설 필터
□ CSRF: 모든 POST/PATCH/DELETE에 토큰
□ XSS: 콘텐츠 출력 시 escape
□ SQL: Parameterized queries 필수
```

---

# Template 2: Shop

## 개요

```
전자상거래 플랫폼
- 상품 관리 (등록, 재고, 가격)
- 주문 시스템 (생성, 결제, 배송)
- 결제 연동 (카드, 계좌이체)
- 주문 이력 및 통계
```

## 사용 사례

```
✅ 온라인 스토어
✅ 마켓플레이스
✅ B2B 구매 포탈
✅ 구독 서비스
```

## 데이터 모델

```fl
(db.table "products" {
  "id" "uuid primary"
  "name" "string required max:200"
  "description" "text"
  "price" "decimal required"
  "discount_price" "decimal"
  "stock" "integer required default:0"
  "sku" "string unique"
  "category" "string"
  "image_url" "string"
  "status" "enum:active,inactive"
  "created_at" "timestamp"
})

(db.table "orders" {
  "id" "uuid primary"
  "user_id" "uuid required"
  "total_price" "decimal required"
  "status" "enum:pending,paid,shipped,delivered,cancelled"
  "payment_method" "string"
  "shipping_address" "json"
  "created_at" "timestamp"
  "updated_at" "timestamp"
})

(db.table "order_items" {
  "id" "uuid primary"
  "order_id" "uuid required"
  "product_id" "uuid required"
  "quantity" "integer required"
  "unit_price" "decimal required"
})

(db.table "payments" {
  "id" "uuid primary"
  "order_id" "uuid required"
  "amount" "decimal required"
  "status" "enum:pending,completed,failed,refunded"
  "provider" "string"
  "transaction_id" "string"
  "created_at" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Product 관리
(route.get "/products" list-products)              ;; 상품 목록 (필터/정렬)
(route.get "/products/:id" get-product)            ;; 상품 상세
(route.post "/products" create-product)            ;; 상품 등록 (어드민)
(route.patch "/products/:id" update-product)       ;; 상품 수정 (어드민)
(route.delete "/products/:id" delete-product)      ;; 상품 삭제 (어드민)

;; Order 관리
(route.post "/orders" create-order)                ;; 주문 생성 (인증)
(route.get "/orders/:id" get-order)                ;; 주문 상세 (본인만)
(route.get "/orders" list-user-orders)             ;; 내 주문 목록
(route.patch "/orders/:id/cancel" cancel-order)    ;; 주문 취소
(route.get "/orders/:id/invoice" get-invoice)      ;; 영수증

;; Payment 관리
(route.post "/payments" create-payment)            ;; 결제 시작
(route.post "/payments/webhook" payment-webhook)   ;; 결제 완료 Webhook
(route.get "/payments/:id" get-payment-status)     ;; 결제 상태
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (3분)   products, orders, payments
3. 결제 연동        (5분)   payment gateway
4. 핸들러 작성      (8분)   모든 API
5. 배포             (1분)
───────────────────────────
총 18분 (목표: 15분)
```

## 보안 체크리스트

```
□ 인증: 모든 주문/결제 API 인증 필수
□ 권한: 내 주문만 조회 가능
□ 입력: 가격은 백엔드에서만 계산
□ 결제: 결제액 검증 (주문액과 일치)
□ HTTPS: 결제 API는 반드시 HTTPS
□ PCI-DSS: 카드정보 저장 금지 (결제 게이트웨이만)
□ CSRF: 모든 POST/PATCH 토큰 필수
```

---

# Template 3: Chat

## 개요

```
실시간 메신저 플랫폼
- 1:1 채팅, 그룹 채팅
- 메시지 이력
- 파일 공유
- 읽음 표시, 알림
- WebSocket 기반 실시간
```

## 사용 사례

```
✅ 메신저 앱
✅ 고객 지원 채팅
✅ 팀 협업 도구
✅ 실시간 알림
```

## 데이터 모델

```fl
(db.table "conversations" {
  "id" "uuid primary"
  "type" "enum:direct,group"
  "name" "string"                    ;; group일 때만
  "members" "json"                   ;; 참여자 user_id 배열
  "created_at" "timestamp"
  "updated_at" "timestamp"
})

(db.table "messages" {
  "id" "uuid primary"
  "conversation_id" "uuid required"
  "user_id" "uuid required"
  "content" "text required"
  "attachments" "json"               ;; 파일 URL
  "status" "enum:sent,delivered,read"
  "created_at" "timestamp"
})

(db.table "read_receipts" {
  "id" "uuid primary"
  "message_id" "uuid required"
  "user_id" "uuid required"
  "read_at" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Conversation 관리
(route.get "/conversations" list-conversations)    ;; 대화 목록
(route.post "/conversations" create-conversation)  ;; 새 대화 생성
(route.get "/conversations/:id" get-conversation)  ;; 대화 상세
(route.patch "/conversations/:id" update-conversation)

;; Message 관리
(route.post "/conversations/:id/messages" send-message) ;; WebSocket
(route.get "/conversations/:id/messages" list-messages) ;; 이력 조회
(route.delete "/messages/:id" delete-message)           ;; 메시지 삭제

;; WebSocket (별도)
(route.ws "/ws/conversations/:id" websocket-handler)

;; Read Receipt
(route.post "/messages/:id/read" mark-as-read)     ;; 읽음 표시
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (2분)
3. REST API         (5분)
4. WebSocket        (8분)   실시간 메시징
5. 배포             (1분)
───────────────────────────
총 17분 (목표: 15분)
```

## 보안 체크리스트

```
□ 인증: 모든 API 인증 필수
□ 권한: 대화 참여자만 메시지 조회/발송 가능
□ 입력: 메시지 길이 제한
□ XSS: 메시지 출력 시 escape
□ WebSocket: 핸드셰이크 검증
□ 파일: 업로드 파일 타입 검증
□ 보안: 메시지 암호화 (옵션)
```

---

# Template 4: CRM

## 개요

```
고객 관계 관리 플랫폼
- 고객 정보 관리 (연락처, 기업, 태그)
- 활동 추적 (전화, 이메일, 미팅)
- Deal/영업 기회 관리
- 파이프라인 시각화
- 리포트 및 분석
```

## 사용 사례

```
✅ 영업 CRM
✅ 고객 관리 시스템
✅ 마케팅 자동화
✅ 서비스 데스크
```

## 데이터 모델

```fl
(db.table "accounts" {
  "id" "uuid primary"
  "name" "string required"
  "industry" "string"
  "size" "enum:startup,small,medium,enterprise"
  "website" "string"
  "employees" "integer"
  "created_at" "timestamp"
})

(db.table "contacts" {
  "id" "uuid primary"
  "account_id" "uuid required"
  "first_name" "string required"
  "last_name" "string required"
  "email" "string unique"
  "phone" "string"
  "title" "string"
  "tags" "json"
  "created_at" "timestamp"
})

(db.table "deals" {
  "id" "uuid primary"
  "account_id" "uuid required"
  "name" "string required"
  "value" "decimal required"
  "stage" "enum:prospect,qualification,proposal,negotiation,closed"
  "probability" "integer"
  "owner_id" "uuid required"
  "expected_close" "date"
  "created_at" "timestamp"
})

(db.table "activities" {
  "id" "uuid primary"
  "type" "enum:call,email,meeting,task"
  "contact_id" "uuid required"
  "deal_id" "uuid"
  "description" "text"
  "scheduled_at" "timestamp"
  "completed_at" "timestamp"
  "user_id" "uuid required"
})
```

## 기본 API 엔드포인트

```fl
;; Account 관리
(route.get "/accounts" list-accounts)              ;; 고객사 목록
(route.post "/accounts" create-account)            ;; 신규 고객사
(route.get "/accounts/:id" get-account)            ;; 고객사 상세
(route.patch "/accounts/:id" update-account)       ;; 수정

;; Contact 관리
(route.get "/accounts/:id/contacts" list-contacts)
(route.post "/accounts/:id/contacts" create-contact)
(route.get "/contacts/:id" get-contact)
(route.patch "/contacts/:id" update-contact)

;; Deal 관리
(route.get "/deals" list-deals)                    ;; 파이프라인 조회
(route.post "/deals" create-deal)                  ;; 기회 추가
(route.patch "/deals/:id" update-deal-stage)       ;; 단계 이동
(route.get "/deals/analytics" deals-analytics)     ;; 분석

;; Activity 관리
(route.post "/activities" log-activity)            ;; 활동 기록
(route.get "/contacts/:id/activities" list-activities)
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (4분)   4개 테이블, 관계 설정
3. 핸들러 작성      (10분)  모든 CRUD API
4. 분석 기능        (5분)   파이프라인, 리포트
5. 배포             (1분)
───────────────────────────
총 21분 (목표: 20분)
```

## 보안 체크리스트

```
□ 인증: 모든 API 인증 필수
□ 권한: 담당자만 자신의 Deal 수정
□ 권한: 관리자는 모든 데이터 조회
□ 입력: Deal value는 양수
□ CSRF: 모든 POST/PATCH 토큰
□ 감사: 모든 데이터 변경 로깅
□ 배포: 프로덕션 데이터 보호
```

---

# Template 5: Dashboard

## 개요

```
분석 및 모니터링 대시보드
- 실시간 메트릭 표시
- 다양한 차트 (선, 막대, 원형, 히트맵)
- 필터링 및 드릴다운
- 알림 설정
- 리포트 내보내기
```

## 사용 사례

```
✅ 비즈니스 분석 대시보드
✅ 실시간 모니터링
✅ 매출 분석
✅ 트래픽 분석
✅ SLA 모니터링
```

## 데이터 모델

```fl
(db.table "metrics" {
  "id" "uuid primary"
  "name" "string required"
  "type" "enum:gauge,counter,histogram"
  "unit" "string"                    ;; %, $, 개, etc
  "created_at" "timestamp"
})

(db.table "metric_values" {
  "id" "uuid primary"
  "metric_id" "uuid required"
  "value" "decimal required"
  "dimensions" "json"                ;; 필터용: region, product, etc
  "timestamp" "timestamp required"
})

(db.table "dashboards" {
  "id" "uuid primary"
  "user_id" "uuid required"
  "name" "string required"
  "description" "text"
  "widgets" "json"                   ;; widget 설정 배열
  "filters" "json"                   ;; 기본 필터
  "created_at" "timestamp"
})

(db.table "alerts" {
  "id" "uuid primary"
  "metric_id" "uuid required"
  "condition" "string"               ;; "> 1000", "< 50", etc
  "enabled" "boolean"
  "webhook_url" "string"
  "created_at" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Dashboard 관리
(route.get "/dashboards" list-dashboards)          ;; 나의 대시보드
(route.post "/dashboards" create-dashboard)        ;; 신규 대시보드
(route.get "/dashboards/:id" get-dashboard)        ;; 대시보드 조회
(route.patch "/dashboards/:id" update-dashboard)   ;; 수정

;; Metric 데이터
(route.post "/metrics/:id/data" record-metric)     ;; 메트릭 기록
(route.get "/metrics/:id/query" query-metric)      ;; 메트릭 조회
(route.get "/metrics/:id/stats" metric-stats)      ;; 통계 (avg, sum, max)

;; Alert 관리
(route.post "/alerts" create-alert)                ;; 알림 설정
(route.get "/alerts" list-alerts)                  ;; 알림 목록
(route.patch "/alerts/:id" update-alert)
(route.delete "/alerts/:id" delete-alert)

;; Report
(route.get "/report/export" export-report)         ;; CSV/PDF 내보내기
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (3분)
3. 데이터 수집 API  (5분)   record-metric
4. 시각화 API       (8분)   query-metric, stats
5. 알림 시스템      (4min)  alerts, webhooks
6. 배포             (1분)
───────────────────────────
총 22분 (목표: 20분)
```

## 보안 체크리스트

```
□ 인증: 모든 API 인증
□ 권한: 본인의 대시보드만 수정
□ 입력: metric value 검증 (숫자)
□ webhook: HMAC 서명으로 검증
□ CSRF: 모든 POST/PATCH 토큰
□ 성능: 대용량 데이터 페이징
□ 캐싱: metric 쿼리 결과 캐시 (1분)
```

---

# Template 6: API Gateway

## 개요

```
마이크로서비스 통합 게이트웨이
- 요청 라우팅 (경로별 백엔드 선택)
- 인증 (JWT, API Key)
- Rate Limiting
- 요청/응답 변환
- 캐싱
- 모니터링
- Circuit Breaker
```

## 사용 사례

```
✅ 마이크로서비스 API Gateway
✅ 다중 백엔드 통합
✅ API 집계
✅ 레거시 시스템 래핑
✅ 공개 API 제공
```

## 데이터 모델

```fl
(db.table "routes" {
  "id" "uuid primary"
  "path" "string required unique"    ;; /users, /products, etc
  "backend_url" "string required"    ;; http://service-1:40101
  "methods" "json"                   ;; ["GET", "POST", ...]
  "timeout" "integer"                ;; ms
  "rate_limit" "integer"             ;; req/min
  "enabled" "boolean"
  "created_at" "timestamp"
})

(db.table "api_keys" {
  "id" "uuid primary"
  "key" "string unique required"     ;; sk_live_xxx
  "name" "string"
  "scopes" "json"                    ;; ["read", "write"]
  "rate_limit" "integer"
  "enabled" "boolean"
  "created_at" "timestamp"
})

(db.table "gateway_logs" {
  "id" "uuid primary"
  "api_key" "string"
  "path" "string"
  "method" "string"
  "status_code" "integer"
  "latency_ms" "integer"
  "timestamp" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Route 관리 (관리자)
(route.post "/admin/routes" create-route)
(route.get "/admin/routes" list-routes)
(route.patch "/admin/routes/:id" update-route)
(route.delete "/admin/routes/:id" delete-route)

;; API Key 관리 (관리자)
(route.post "/admin/keys" create-api-key)
(route.get "/admin/keys" list-api-keys)
(route.delete "/admin/keys/:id" revoke-key)
(route.post "/admin/keys/:id/rotate" rotate-key)

;; Gateway 모니터링
(route.get "/admin/stats" gateway-stats)           ;; 통계
(route.get "/admin/logs" gateway-logs)             ;; 로그

;; Gateway 자체 (모든 경로는 여기로)
(route.get "/*path" gateway-handler)
(route.post "/*path" gateway-handler)
(route.patch "/*path" gateway-handler)
(route.delete "/*path" gateway-handler)
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (2분)
3. 라우팅 엔진      (10분)  경로 매칭, 포워딩
4. 인증/Rate Limit  (8min)  API Key, 제한
5. 캐싱/Circuit     (8min)  성능, 복구력
6. 배포             (1분)
───────────────────────────
총 30분 (목표: 30분)
```

## 보안 체크리스트

```
□ 인증: API Key 필수 (헤더 또는 쿼리)
□ 권한: API Key 스코프 검증
□ Rate Limit: IP + API Key 별도 추적
□ XSS: 응답 헤더 정제
□ CSRF: Origin 검증
□ 민감정보: Authorization 헤더 로그에서 제외
□ Backend: 백엔드 URL 화이트리스트만
□ TLS: 백엔드 통신 HTTPS 필수
```

---

# Template 7: Agent

## 개요

```
AI 에이전트 실행 호스트
- 에이전트 등록 및 버전 관리
- Task 큐 (실행 대기)
- 실행 결과 저장
- 메모리 저장소 (context 유지)
- Tool 실행 (외부 API 호출)
- 감사 로그
```

## 사용 사례

```
✅ AI 자동화 (데이터 처리, 이메일, 리포팅)
✅ Task 큐 시스템
✅ 정기 작업 (cron)
✅ 긴 실행 작업 관리
✅ AI 기반 워크플로우
```

## 데이터 모델

```fl
(db.table "agents" {
  "id" "uuid primary"
  "name" "string required unique"
  "description" "text"
  "system_prompt" "text"             ;; AI용 지시
  "version" "string"                 ;; v1, v2, etc
  "enabled" "boolean"
  "created_at" "timestamp"
})

(db.table "tasks" {
  "id" "uuid primary"
  "agent_id" "uuid required"
  "status" "enum:pending,running,completed,failed"
  "input" "json"                     ;; 입력 데이터
  "output" "json"                    ;; 결과
  "error" "text"                     ;; 에러 메시지
  "started_at" "timestamp"
  "completed_at" "timestamp"
})

(db.table "agent_memory" {
  "id" "uuid primary"
  "agent_id" "uuid required"
  "task_id" "uuid"
  "key" "string"                     ;; memory key
  "value" "json"                     ;; memory value
  "ttl" "integer"                    ;; seconds
  "created_at" "timestamp"
})

(db.table "tool_calls" {
  "id" "uuid primary"
  "task_id" "uuid required"
  "tool_name" "string"               ;; http_get, db_query, etc
  "input" "json"
  "output" "json"
  "duration_ms" "integer"
  "created_at" "timestamp"
})
```

## 기본 API 엔드포인트

```fl
;; Agent 관리
(route.post "/agents" register-agent)               ;; 에이전트 등록
(route.get "/agents" list-agents)                  ;; 에이전트 목록
(route.get "/agents/:id" get-agent)                ;; 상세
(route.patch "/agents/:id" update-agent)           ;; 수정
(route.delete "/agents/:id" delete-agent)          ;; 삭제

;; Task 제출 및 모니터링
(route.post "/agents/:id/task" submit-task)        ;; Task 제출 (비동기)
(route.get "/tasks/:id" get-task-status)           ;; 상태 조회
(route.get "/tasks/:id/result" get-task-result)    ;; 결과 조회
(route.delete "/tasks/:id" cancel-task)            ;; 취소

;; Agent Memory
(route.post "/agents/:id/memory" set-memory)       ;; 메모리 저장
(route.get "/agents/:id/memory/:key" get-memory)   ;; 메모리 조회
(route.delete "/agents/:id/memory/:key" delete-memory)

;; Execution Logs
(route.get "/tasks/:id/logs" get-task-logs)        ;; 상세 로그
(route.get "/tasks/:id/tools" list-tool-calls)     ;; 호출한 Tool 목록

;; Webhook (외부 이벤트)
(route.post "/webhooks/:agent_id" agent-webhook)   ;; 외부 트리거
```

## 배포 타임라인

```
1. 생성             (1분)
2. 테이블 설계      (3min)   4개 테이블
3. Task 큐 시스템   (10min)  submit, execute, track
4. Memory 저장소    (5min)   key-value store
5. Tool 실행 라우터 (8min)   외부 API 호출
6. 배포             (1min)
───────────────────────────
총 28분 (목표: 30분)
```

## 보안 체크리스트

```
□ 인증: 모든 API 인증 필수
□ 권한: 에이전트 관리자만 수정/삭제
□ 입력: Task input 검증 (타입, 크기)
□ Tool: Tool 화이트리스트만 실행
□ Memory: 민감정보 암호화
□ 감사: 모든 Task 실행 로깅
□ Timeout: 무한루프 방지 (max 1시간)
□ 격리: 에이전트별 리소스 격리
```

---

# Template 비교 표

| 항목 | Blog | Shop | Chat | CRM | Dashboard | Gateway | Agent |
|------|------|------|------|-----|-----------|---------|-------|
| **테이블 수** | 2 | 4 | 3 | 4 | 4 | 3 | 4 |
| **API 수** | 8 | 12 | 7 | 12 | 8 | 8+ | 10 |
| **인증 필요** | 부분 | 필수 | 필수 | 필수 | 필수 | API Key | 필수 |
| **외부 통합** | 없음 | 결제 | WebSocket | 없음 | 없음 | Backend | Tool API |
| **복잡도** | ⭐ | ⭐⭐⭐ | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **배포시간** | 5분 | 15분 | 15분 | 20분 | 20분 | 30분 | 30분 |
| **권장 시작** | ⭐⭐⭐ | ⭐⭐ | ⭐⭐ | ⭐ | ⭐ | ⭐ | ⭐ |

---

# Template 커스터마이징 가이드

## 기본 원칙

```
1. Template 구조는 절대 변경 금지
   → 테이블명, API path는 고정

2. Business Logic만 변경
   → 핸들러 로직, 검증 규칙, 필터

3. 새 테이블 추가 가능
   → 기존 테이블과 별도로
   → foreign key로 연결

4. 새 API 추가 가능
   → 기존 API와 별도로
   → 다른 path 사용
```

## 확장 패턴 예시

### Blog → "Magazine" 확장

```fl
;; 기존 posts 테이블은 유지
;; 새로운 기능 추가

;; 1. 새 테이블 (저자)
(db.table "authors" {
  "id" "uuid primary"
  "name" "string"
  "bio" "text"
})

;; 2. posts 테이블 수정 (FK 추가)
;; 기존: user_id
;; 추가: author_id (authors.id)

;; 3. 새 API (구독)
(route.post "/subscribe" subscribe-to-author)
(route.post "/favorites/add" add-to-favorites)
```

### Shop → "Subscription Service" 확장

```fl
;; 기존 products, orders는 유지
;; 정기 구독 기능 추가

(db.table "subscriptions" {
  "id" "uuid primary"
  "user_id" "uuid required"
  "product_id" "uuid required"
  "billing_cycle" "enum:monthly,yearly"
  "auto_renew" "boolean"
  "next_billing_date" "date"
})

;; 새 API
(route.post "/subscriptions" create-subscription)
(route.patch "/subscriptions/:id/cancel" cancel-subscription)
(route.post "/subscriptions/:id/resume" resume-subscription)
```

---

# Template 선택 의사결정 트리

```
Q: 주 목적은?
├─ 콘텐츠 공유 → Blog
├─ 상품 판매 → Shop
├─ 실시간 통신 → Chat
├─ 고객 관리 → CRM
├─ 데이터 분석 → Dashboard
├─ 여러 서비스 연결 → API Gateway
└─ 자동화 실행 → Agent

Q: 사용자 수는?
├─ < 1000 → Blog / Chat
├─ 1000-10000 → Shop / CRM
├─ > 10000 → Dashboard / Gateway
└─ 배치 작업 → Agent

Q: 배포 시간?
├─ 5분 필요 → Blog
├─ 15분 → Shop / Chat
├─ 20분 → CRM / Dashboard
└─ 30분 → Gateway / Agent
```

---

## 다음 SPEC

| SPEC | 제목 | 상태 |
|------|------|------|
| 006 | Deploy Specification | 예정 |
| 009 | Data Type Specification | 예정 |
| 010 | RBAC Specification | 예정 |

---

**상태**: ✅ APPROVED (2026-05-23)  
**담당**: Platform Architect  
**다음 검토**: 2026-06-23

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 — 7개 Template 전체 정의 |
