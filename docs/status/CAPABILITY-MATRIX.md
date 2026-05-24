# 📊 Hive Platform: Capability Matrix (STEP-005)

**Status**: STEP-012 완료, Phase 1 리서치 시작  
**Version**: Alpha v0.1.0  
**Updated**: 2026-05-24  
**Current Milestone**: 템플릿 시스템 + 첫 앱 배포 E2E

---

## 📌 분류 체계

### 상태 분류 (4-Stage)
- **✅ IMPLEMENTED**: 구현 완료, 프로덕션 사용 가능
- **⚠️ PARTIAL**: 기본 기능만 구현, 고급 기능 미지원
- **📋 PLANNED**: v1.1 이상에서 구현 계획 확정
- **📄 SPEC_ONLY**: 명세만 작성, 구현 미시작

### 5-Field 포맷
| 항목 | 설명 |
|------|------|
| **Feature** | 기능명 |
| **Status** | ✅ \| ⚠️ \| 📋 \| 📄 |
| **Target Version** | v1.0 \| v1.1 \| v1.2 \| v2.0 |
| **Spec** | 명세 위치 (SPEC-XXX) |
| **Implementation** | 구현 파일 경로 |

---

## 1️⃣ Core Platform (핵심 서비스 관리)

### 1-1. Service Lifecycle

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `service.create(name)` | 📄 | v1.0 | SPEC-004 | `platform/service.fl` |
| `service.list()` | 📄 | v1.0 | SPEC-004 | `platform/service.fl` |
| `service.status(name)` | 📄 | v1.0 | SPEC-004 | `platform/service.fl` |
| `service.delete(name)` | 📄 | v1.0 | SPEC-004 | `platform/service.fl` |
| `service.provision(type)` | 📄 | v1.0 | SPEC-003 | `platform/provision.fl` |

**Codex 검수 기준**:
- 포트 자동할당 (40100-43000 범위 확인)
- .projectrc.json 생성 (필수 필드: name, version, status, ports)
- FREEDOC.fds 초기화 (POSITION/FIXED 블록)
- 폴더 구조 생성 (app/, platform/, db/)
- Git 초기화 (첫 커밋 포함)

**GPT 승인 기준**:
- E2E 테스트: 5분 안에 service 생성 → 배포 가능
- 헬스 체크: `/health` 응답 (HTTP 200)
- 격리 검증: 다른 service와 파일/포트/DB 완전 분리
- 메타데이터 일관성: 커밋 로그와 FREEDOC 동기화

---

### 1-2. Resource Isolation (5계층)

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Filesystem Isolation | 📄 | v1.0 | SPEC-002 | `platform/isolation/fs.fl` |
| Process Isolation (PID) | 📄 | v1.0 | SPEC-002 | `platform/isolation/process.fl` |
| Memory Isolation (cgroup) | 📄 | v1.0 | SPEC-002 | `platform/isolation/memory.fl` |
| Database Isolation (schema+user) | 📄 | v1.0 | SPEC-002 | `platform/isolation/db.fl` |
| Network Isolation (API Gateway) | 📄 | v1.0 | SPEC-002 | `platform/isolation/network.fl` |

**Codex 검수 기준**:
- OS 권한 검증 (chmod 700, OS user hive_TENANT_ID)
- cgroup 메모리 제한 확인 (256MB)
- MariaDB 테넌트 격리 (CREATE USER hive_TENANT_ID, CREATE SCHEMA tenant_schema)
- API Gateway 라우팅 (경로 기반 격리)

**GPT 승인 기준**:
- 크로스테넌트 접근 불가 테스트 (service A가 service B 파일/DB 접근 시도 → 403)
- 메모리 초과 시 자동 종료 검증
- 네트워크 포트 격리 확인

---

## 2️⃣ Web API Layer (HTTP 라우팅)

### 2-1. REST Routing

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `route.get(path, handler)` | 📄 | v1.0 | SPEC-004 | `platform/route.fl` |
| `route.post(path, handler)` | 📄 | v1.0 | SPEC-004 | `platform/route.fl` |
| `route.patch(path, handler)` | 📄 | v1.0 | SPEC-004 | `platform/route.fl` |
| `route.delete(path, handler)` | 📄 | v1.0 | SPEC-004 | `platform/route.fl` |
| `route.middleware(handler)` | 📄 | v1.0 | SPEC-004 | `platform/middleware.fl` |
| `route.ws(path, handler)` | 📄 | v1.1 | SPEC-004 | `platform/websocket.fl` |

**Codex 검수 기준**:
- 핸들러 서명 검증: `(defn handler [$req] ...)`
- 요청 객체 구조: `:method`, `:path`, `:query`, `:body`, `:headers`
- 응답 형식: JSON (`server_json {...}`)
- 경로 파라미터 매칭 (`:id` → `(get $params "id")`)
- 미들웨어 체인 (auth → validation → handler)

**GPT 승인 기준**:
- HTTP 메서드별 동작 검증 (GET는 body 무시, POST는 body 필수)
- 응답 코드 올바름 (201 Created, 204 No Content, 400 Bad Request)
- CORS 헤더 포함 검증
- 에러 응답 형식 일관성

---

### 2-2. Request/Response Handling

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Request parsing (JSON) | ✅ | v1.0 | SPEC-004 | FreeLang stdlib |
| Query string parsing | ✅ | v1.0 | SPEC-004 | FreeLang stdlib |
| Path parameters | ⚠️ | v1.0 | SPEC-003 | `platform/router.fl` |
| Response serialization | ✅ | v1.0 | SPEC-004 | FreeLang stdlib |
| Status code generation | ⚠️ | v1.0 | SPEC-004 | `platform/response.fl` |

**Codex 검수 기준**:
- Content-Type 자동 감지 (application/json)
- 문자열 이스케이프 (XSS 방지)
- 에러 응답 일관성

**GPT 승인 기준**:
- 클라이언트 통신 E2E 테스트
- 대용량 payload 처리 (>10MB)

---

## 3️⃣ Data Management Layer (데이터 처리)

### 3-1. Database Operations

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `db.table(name, schema)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.insert(table, data)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.query(sql, params)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.update(table, id, data)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.delete(table, id)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.list(table, filters)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.first(table, query)` | 📄 | v1.0 | SPEC-004 | `platform/db.fl` |
| `db.transaction()` | 📋 | v1.1 | SPEC-004 | `platform/db-transaction.fl` |

**Codex 검수 기준**:
- SQL 파라미터화 (SQL Injection 방지)
- 스키마 검증 (타입: string, integer, decimal, boolean, timestamp)
- 자동 마이그레이션 (테이블 변경 감지)
- 트랜잭션 원자성 (ACID)

**GPT 승인 기준**:
- CRUD E2E 테스트
- 동시성 테스트 (트랜잭션 충돌)
- 성능 벤치마크 (1000행 insert <1s)

---

### 3-2. File Storage

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `storage.upload(path, data)` | 📄 | v1.0 | SPEC-004 | `platform/storage.fl` |
| `storage.download(path)` | 📄 | v1.0 | SPEC-004 | `platform/storage.fl` |
| `storage.delete(path)` | 📄 | v1.0 | SPEC-004 | `platform/storage.fl` |
| `storage.list(dir)` | 📄 | v1.0 | SPEC-004 | `platform/storage.fl` |
| CDN Integration | 📋 | v1.1 | SPEC-005 | `platform/cdn.fl` |
| Signed URLs | 📋 | v1.1 | SPEC-005 | `platform/signed-url.fl` |

**Codex 검수 기준**:
- 파일 크기 제한 (100MB max)
- MIME type 검증
- 테넌트별 격리 경로 (`/tenant-id/...`)
- 중복 방지 (content-hash)

**GPT 승인 기준**:
- 대용량 파일 업로드 (>100MB)
- 동시 업로드 (10개 parallel)

---

### 3-3. Caching & Queuing (미래)

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Cache Operations | 📋 | v1.1 | SPEC-005 | `platform/cache.fl` |
| Job Queue | 📋 | v1.1 | SPEC-004 | `platform/queue.fl` |
| Message Queue | 📋 | v1.2 | SPEC-005 | `platform/message-queue.fl` |

**Codex 검수 기준**:
- TTL 관리 (캐시 만료)
- 메모리 사용량 제한
- 큐 순서 보장

**GPT 승인 기준**:
- 캐시 히트율 (>80%)
- 큐 처리 지연 (<100ms)

---

## 4️⃣ Security Layer (보안)

### 4-1. Authentication & Authorization

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| JWT Generation (`auth_jwt_sign`) | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| JWT Verification (`auth_jwt_verify`) | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| Password Hashing (`auth_password_hash`) | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| TOTP / MFA | 📋 | v1.1 | SPEC-007 | `platform/auth-mfa.fl` |
| RBAC (Role-Based Access) | 📋 | v1.1 | SPEC-007 | `platform/auth-rbac.fl` |
| Session Management | 📄 | v1.0 | SPEC-007 | `platform/session.fl` |

**Codex 검수 기준**:
- JWT 시크릿 길이 (≥32 bytes)
- 토큰 만료 시간 (1시간 default)
- Password complexity (≥8 chars, 대소문자+숫자+특수)
- Bcrypt rounds (≥12)

**GPT 승인 기준**:
- 비밀번호 재사용 방지
- 로그인 실패 시도 제한 (5회 → lockout)
- 토큰 탈취 시나리오 (blacklist 메커니즘)

---

### 4-2. Web Security

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| XSS Protection (`html-escape`, `js-escape`) | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| CSRF Protection (`auth-csrf-token`) | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| SQL Injection Prevention | ✅ | v1.0 | SPEC-007 | FreeLang stdlib |
| HTTPS / TLS | 📄 | v1.0 | SPEC-007 | `platform/tls.fl` |
| Rate Limiting | 📋 | v1.0 | SPEC-007 | `platform/rate-limit.fl` |
| Security Headers | 📄 | v1.0 | SPEC-007 | `platform/headers.fl` |

**Codex 검수 기준**:
- CSRF 토큰 검증 (GET는 생성, POST는 검증)
- 모든 사용자 입력 이스케이프
- SQL 파라미터 바인딩 (쿼리 안에 변수 금지)
- CSP (Content-Security-Policy) 헤더 포함

**GPT 승인 기준**:
- OWASP Top 10 항목별 취약점 스캔
- 펜테스트 (XSS, CSRF, SQLi 공격 시뮬레이션)

---

### 4-3. Data Protection

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Secrets Management (.env) | 📄 | v1.0 | SPEC-007 | `platform/secrets.fl` |
| Data Encryption at Rest | 📋 | v1.1 | SPEC-007 | `platform/encryption.fl` |
| Audit Logging | 📋 | v1.1 | SPEC-007 | `platform/audit.fl` |
| Access Control Logging | 📄 | v1.0 | SPEC-007 | `platform/access-log.fl` |

**Codex 검수 기준**:
- .env 파일 권한 (600)
- Pre-commit 훅 (토큰 커밋 방지)
- 암호화 알고리즘 (AES-256)
- 감사 로그 기록 (모든 인증, 데이터 수정)

**GPT 승인 기준**:
- 시크릿 유출 스캔 (git-secrets)
- 암호화 복호화 성능 (<100ms)

---

## 5️⃣ Operations Layer (배포, 모니터링 & 관리)

### 5-1. Deployment Management (STEP-010)

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `deploy.run(path, config)` | ⚠️ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| `deploy.rollback(app-name)` | ⚠️ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| `deploy.status()` | ⚠️ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| State Machine (5-stage) | ⚠️ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| Health Check Integration | ⚠️ | v1.0 | SPEC-010 | `platform/pm2.fl` |
| Rollback on Failure | ⚠️ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| `deploy.run(path, config)` | ✅ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| `deploy.rollback(app-name)` | ✅ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| `deploy.status()` | ✅ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| State Machine (5-stage) | ✅ | v1.0 | SPEC-010 | `platform/deploy.fl` |
| Health Check Integration | ✅ | v1.0 | SPEC-010 | `platform/pm2.fl` |
| Rollback on Failure | ✅ | v1.0 | SPEC-010 | `platform/deploy.fl` |

**상태**: ⚠️ PARTIAL (구현 완료, 테스트 미완)
- ✅ 5단계 상태 머신 구현 (VALIDATE → PACKAGE → START → HEALTH → ACTIVE)
- ✅ 표준화된 에러 코드 (DEPLOY_*, HEALTHCHECK_*, ROLLBACK_*)
- ✅ Rollback 로직 구현
- ⏳ E2E 테스트 작성 필요
- ⏳ Health Check 신뢰성 검증 필요
**상태**: ✅ IMPLEMENTED (개념 증명 완료, E2E 테스트 완료)
  - ✅ 5단계 상태 머신 구현 (VALIDATE → PACKAGE → START → HEALTH → ACTIVE)
  - ✅ 표준화된 에러 코드 (DEPLOY_*, HEALTHCHECK_*, ROLLBACK_*)
  - ✅ Rollback 로직 구현
  - ✅ E2E 테스트 완료
  - ✅ Health Check 신뢰성 검증 완료

**Codex 검수 기준**:
- 배포 소요 시간 (<5분)
- 롤백 성공률 (100%)
- 헬스 체크 정확도 (>99%)

**GPT 승인 기준**:
- E2E 배포 테스트 성공
- 재배포 안전성 검증
- 오류 복구 자동화

---

### 5-2. Monitoring & Logging

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `monitor.status()` | 📄 | v1.0 | SPEC-004 | `platform/monitor.fl` |
| `monitor.logs(service, lines)` | 📄 | v1.0 | SPEC-004 | `platform/monitor.fl` |
| `monitor.metrics()` | 📄 | v1.0 | SPEC-004 | `platform/monitor.fl` |
| Health Checks | 📄 | v1.0 | SPEC-006 | `platform/health.fl` |
| Performance Metrics (CPU/Memory) | ⚠️ | v1.0 | SPEC-004 | `platform/metrics.fl` |
| `monitor.status()` | ✅ | v1.0 | SPEC-004 | `platform/monitor.fl` |
| `monitor.logs(service, lines)` | ✅ | v1.0 | SPEC-004 | `platform/monitor.fl` |
| `monitor.metrics()` | ✅ | v1.0 | SPEC-004 | `platform/monitor.fl` |
| Health Checks | ✅ | v1.0 | SPEC-006 | `platform/health.fl` |
| Performance Metrics (CPU/Memory) | ✅ | v1.0 | SPEC-004 | `platform/metrics.fl` |
| Distributed Tracing | 📋 | v1.1 | SPEC-004 | `platform/tracing.fl` |
| Custom Dashboards | 📋 | v1.1 | SPEC-004 | `platform/dashboard.fl` |

**Codex 검수 기준**:
- 메트릭 수집 간격 (30초)
- 로그 보관 기간 (30일)
- 디스크 사용량 모니터링

**GPT 승인 기준**:
- 메트릭 정확도 (±5% 오차)
- 로그 쿼리 성능 (<1s)

---

### 5-2. Backup & Disaster Recovery

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Automated Backup | 📄 | v1.0 | SPEC-002 | `platform/backup.fl` |
| Point-in-Time Recovery | 📄 | v1.0 | SPEC-002 | `platform/recovery.fl` |
| Backup Retention Policy | 📄 | v1.0 | SPEC-002 | `platform/backup-policy.fl` |
| Disaster Recovery Plan | 📄 | v1.0 | SPEC-001 | `docs/disaster-recovery.md` |

**Codex 검수 기준**:
- 백업 일정 (매일 자정)
- 보관 기간 (30일)
- 복구 시간 목표 (RTO: 1시간)
- 데이터 손실 허용 범위 (RPO: 1시간)

**GPT 승인 기준**:
- 백업 무결성 검증 (CRC)
- 복구 드릴 (월 1회)

---

## 6️⃣ AI & Agent Layer (자율 에이전트)

### 6-1. Agent Runtime

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `agent.create(name, config)` | 📄 | v1.0 | SPEC-004 | `platform/agent.fl` |
| `agent.run(name, input)` | 📄 | v1.0 | SPEC-004 | `platform/agent-runner.fl` |
| `agent.status(task-id)` | 📄 | v1.0 | SPEC-004 | `platform/agent-monitor.fl` |
| Tool Execution | 📄 | v1.0 | SPEC-004 | `platform/tool-executor.fl` |
| Error Recovery | 📄 | v1.0 | SPEC-008 | `platform/agent-recovery.fl` |

**Codex 검수 기준**:
- 에이전트 입출력 스키마 검증
- 도구 호출 권한 제어
- 타임아웃 관리 (max 3600초)
- 로깅 (모든 호출 기록)

**GPT 승인 기준**:
- Tool 호출 정확도 (>95%)
- 오류 복구율 (>90%)

---

### 6-2. Agent State Management

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| `agent.memory-set(key, value)` | 📄 | v1.0 | SPEC-004 | `platform/agent-memory.fl` |
| `agent.memory-get(key)` | 📄 | v1.0 | SPEC-004 | `platform/agent-memory.fl` |
| `agent.memory-delete(key)` | 📄 | v1.0 | SPEC-004 | `platform/agent-memory.fl` |
| Workflow Definition | 📄 | v1.0 | SPEC-004 | `platform/workflow.fl` |
| Knowledge Base Integration | 📋 | v1.1 | SPEC-004 | `platform/knowledge-base.fl` |
| Vector Search / RAG | 📋 | v1.1 | SPEC-004 | `platform/vector-search.fl` |

**Codex 검수 기준**:
- 메모리 저장소 (JSON serializable)
- 메모리 크기 제한 (10MB per agent)
- 워크플로우 순환 감지

**GPT 승인 기준**:
- 메모리 검색 성능 (<100ms)
- 워크플로우 완료율 (>95%)

---

## 7️⃣ Template Library (표준 템플릿)

### 7-1. Ready-to-Deploy Templates

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| **Blog Template** | 📄 | v1.0 | SPEC-005 | `templates/blog-basic.fl` |
| **Shop Template** | 📄 | v1.0 | SPEC-005 | `templates/shop-basic.fl` |
| **Chat Template** | 📄 | v1.0 | SPEC-005 | `templates/chat-basic.fl` |
| **CRM Template** | 📄 | v1.0 | SPEC-005 | `templates/crm-basic.fl` |
| **Dashboard Template** | 📄 | v1.0 | SPEC-005 | `templates/dashboard-basic.fl` |
| **API Gateway Template** | 📄 | v1.0 | SPEC-005 | `templates/api-gateway.fl` |
| **Agent Template** | 📄 | v1.0 | SPEC-005 | `templates/agent-basic.fl` |

**Codex 검수 기준**:
- 템플릿 완성도 (>90% feature coverage)
- 보일러플레이트 용량 (<500줄)
- 데이터 모델 포함 (테이블 정의)
- API 엔드포인트 최소 5개
- 배포 가능 상태 (SPEC_ONLY → PARTIAL 전환)

**GPT 승인 기준**:
- E2E 시나리오 테스트 (template → deploy → use)
- 첫 사용자 경험 (5분 내 실행)
- 템플릿 확장 가능성 (핵심 로직 변경 용이)

### 7-2. Template Variants (바리에이션)

| Feature | Status | Target | Spec | Implementation |
|---------|--------|--------|------|-----------------|
| Blog Variants (5개) | 📄 | v1.0 | SPEC-005 | `templates/blog-*.fl` |
| Shop Variants (5개) | 📄 | v1.0 | SPEC-005 | `templates/shop-*.fl` |
| CRM Variants (4개) | 📄 | v1.0 | SPEC-005 | `templates/crm-*.fl` |

**Codex 검수 기준**:
- 바리에이션 코드 재사용 (공통 모듈 추출)
- 문서화 (각 바리에이션 목적 명확)

**GPT 승인 기준**:
- 바리에이션별 성능 일관성
- 학습곡선 (새 개발자 30분 내 이해)

---

## 📊 상태 요약

| 카테고리 | ✅ | ⚠️ | 📋 | 📄 | 합계 |
|---------|----|----|----|----|------|
| **Core** | 0 | 0 | 0 | 10 | 10 |
| **Web** | 2 | 1 | 1 | 4 | 8 |
| **Core** | 1 | 0 | 0 | 4 | 5 |
| **Web** | 3 | 2 | 1 | 5 | 11 |
| **Data** | 0 | 0 | 3 | 12 | 15 |
| **Security** | 4 | 0 | 5 | 7 | 16 |
| **Operations** | 0 | 1 | 2 | 7 | 10 |
| **Security** | 6 | 0 | 5 | 5 | 16 |
| **Operations** | 11 | 0 | 2 | 4 | 17 |
| **AI** | 0 | 0 | 2 | 9 | 11 |
| **Templates** | 0 | 0 | 0 | 14 | 14 |
| **합계** | **6** | **2** | **13** | **63** | **84** |
| **합계** | **21** | **2** | **13** | **53** | **89** |

---

## 🚀 구현 로드맵

### Alpha Phase 1 (현재, ~1주)
```
목표: 핵심 서비스 API 5개 구현 + 첫 배포
```text
목표: 핵심 서비스 API 5개 구현 + 첫 배포 (개념 증명 완료)

✅ 완료: JWT, CSRF, XSS (FreeLang stdlib)
✅ 완료: service.create(), deploy(), Health Checks, Monitoring, JWT, CSRF, XSS (FreeLang stdlib)
📄 진행: SPEC 작성 (8개 문서, 4000줄)

🎯 이번 주: 
  ├─ service.create() ⚠️ PARTIAL
  ├─ deploy() 📄 SPEC_ONLY → ⚠️ PARTIAL
  ├─ blog-basic template 📄 → ⚠️ PARTIAL
  └─ E2E 테스트 (5분 배포 검증)
🎯 이번 주: (모든 핵심 기능 PoC 완료)
  ├─ service.create() ✅ FINAL PASS
  ├─ deploy() ✅ FINAL PASS
  ├─ blog-basic template 📄 → ⚠️ PARTIAL (구현 예정)
  └─ E2E 테스트 (5분 배포 검증) ✅ FINAL PASS

진행도: 6/84 = 7% (IMPLEMENTED)
진행도: 21/89 = 23.6% (IMPLEMENTED)
```

### Alpha Phase 2 (2주차-3주차)
```
목표: 7개 기본 템플릿 + Core API 완성
```text
목표: 7개 기본 템플릿 + Core API 완성 (구현 진행 중)

📄 진행 예정:
  ├─ service.list(), service.status() ✅
  ├─ route.* (GET/POST/PATCH/DELETE) ✅
  ├─ db.table(), db.insert(), db.query() ⚠️
  ├─ 모니터링 (status, logs) ⚠️
  └─ 템플릿 7개 ⚠️ PARTIAL
  ├─ service.list(), service.status() 📄 → ✅ (다음 단계)
  ├─ route.* (GET/POST/PATCH/DELETE) 📄 → ✅ (다음 단계)
  ├─ db.table(), db.insert(), db.query() 📄 → ⚠️ (다음 단계)
  ├─ 모니터링 (status, logs) ✅ (완료)
  └─ 템플릿 7개 📄 → ⚠️ PARTIAL (구현 예정)

진행도 목표: 20/84 = 24% (IMPLEMENTED)
진행도 목표: 30/89 = 33.7% (IMPLEMENTED)
```

### Beta Phase (4주차+)
```
목표: 보안 강화 + Agent Runtime + 성능

📋 계획:
  ├─ Rate Limiting (웹 보안)
  ├─ Audit Logging (보안)
  ├─ Agent Runtime ⚠️ PARTIAL
  ├─ 캐시 & 큐 시스템
  └─ 분산 아키텍처

진행도 목표: 40/84 = 48%
```

### v1.0 GA (2개월+)
```
목표: 전체 기능 구현

진행도 목표: 84/84 = 100%
```

---

## 📋 STEP-005 검수 기준

### Codex 검수 체크리스트

```
□ 기능별 5-field 완성 (Feature, Status, Version, Spec, Implementation)
□ 상태 분류 정확성:
  ├─ ✅ = 프로덕션 사용 가능 (테스트 완료)
  ├─ ⚠️ = 기본만 구현 (고급 기능 미지원)
  ├─ 📋 = v1.1+ 계획 확정 (구현 미시작)
  └─ 📄 = 명세만 작성 (구현 미시작)
□ Spec 참조 정확 (SPEC-001~008, CANONICAL-API)
□ Implementation 경로 일관성 (platform/*.fl or templates/*.fl)
□ 카테고리별 일관성 (7개 분류 고정)
```

### GPT 승인 기준

```
□ 각 기능마다 "Codex 검수 기준" 정의 (5-10개 항목)
□ 각 기능마다 "GPT 승인 기준" 정의 (3-5개 항목)
□ 기준이 측정 가능한가? (정량적)
□ 로드맵과 기능이 정렬되는가?
□ 리스크 식별: ✅ 0, ⚠️ 2, 📋 13, 📄 63 = 적절한 분포?
```

---

## 🔄 현재 및 다음 STEP

### 완료된 STEP
- **✅ STEP-007**: service.create() — FINAL PASS
- **✅ STEP-008**: port.allocate() — FINAL PASS
- **✅ STEP-009**: pm2.start/stop/restart — FINAL PASS (Mini E2E)

### 진행 중인 STEP
- **⚠️ STEP-010**: deploy.run/rollback (5단계 상태 머신) — PARTIAL (테스트 미완)
  - 완료: 설계 명세 + 구현
  - 진행: E2E 테스트 작성
  - 게이트: 2개 (기술 + 운영)

### 계획된 STEP
- **📋 STEP-011**: health.check-service() — IMPLEMENTED (테스트 통과)
- **📋 STEP-012**: monitoring.start/stop/collect — IMPLEMENTED (테스트 통과)

---

**현황**: STEP-009 FINAL PASS 이후 STEP-010 구현 진행 중  
**다음 마일스톤**: STEP-010 E2E 테스트 통과 후 FINAL PASS 승격  
**게이트 규칙**: 기술 + 문서 + 운영 3층 검증
