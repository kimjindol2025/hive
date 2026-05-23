# 📁 SPEC-003: Project Layout

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: None (Spec Only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23

---

## 목표

```
모든 Hive 서비스가 동일한 구조를 갖는다.

service.create() 호출 시
↓
동일한 폴더/파일 자동 생성
↓
개발자는 정해진 위치에만 작성
↓
플랫폼은 자동 배포/업그레이드 가능
```

---

# 01. Root Structure (루트 구조)

## 전체 폴더 구조

```
crm/                           (서비스 루트)
│
├── app.fl                     (🔴 필수: 진입점)
├── service.yaml              (📄 자동 생성)
├── README.md                 (📄 자동 생성)
├── FREEDOC.fds               (📄 자동 생성)
│
├── frontend/                 (🟢 사용자 영역)
│   ├── index.html
│   ├── styles.css
│   └── app.js
│
├── backend/                  (🟢 사용자 영역)
│   ├── handlers.fl
│   ├── models.fl
│   └── utils.fl
│
├── database/                 (🟢 사용자 영역)
│   └── schema.sql
│
├── storage/                  (🟢 사용자 영역)
│   └── (파일 저장소)
│
├── workflow/                 (🟢 사용자 영역)
│   └── tasks.fl
│
├── agent/                    (🟢 사용자 영역)
│   └── agents.fl
│
├── tests/                    (🟢 사용자 영역)
│   ├── unit/
│   ├── integration/
│   └── e2e/
│
├── docs/                     (🟢 사용자 영역)
│   └── API.md
│
├── .runtime/                 (🔵 플랫폼 전용)
│   ├── process.pid
│   └── health.json
│
├── .logs/                    (🔵 플랫폼 전용)
│   ├── 2026-05-23.log
│   └── 2026-05-22.log
│
├── .secrets/                 (🔵 플랫폼 전용)
│   └── .env (암호화됨)
│
└── .deploy/                  (🔵 플랫폼 전용)
    ├── current/
    ├── previous/
    └── rollback/
```

## 색상 코드

```
🔴 필수 파일
   app.fl: 서비스 진입점 (반드시 있어야 함)

📄 자동 생성 파일
   service.yaml, README.md, FREEDOC.fds
   (플랫폼이 자동 생성, 사용자 수정 가능)

🟢 사용자 영역
   frontend/, backend/, tests/, docs/ 등
   (개발자가 작성, 자유로운 수정)

🔵 플랫폼 전용
   .runtime/, .logs/, .secrets/, .deploy/
   (플랫폼이 관리, 사용자 접근 금지)
```

---

# 02. Reserved Directories (예약 디렉토리)

## 사용자가 수정 가능한 디렉토리

### frontend/ (선택사항)

```
프론트엔드 코드

허용:
✅ HTML, CSS, JavaScript
✅ React, Vue, Angular (권장 X)
✅ 정적 자산 (이미지, 폰트)

규칙:
- 서버 사이드 렌더링은 app.fl에서
- 이 폴더는 정적 파일만
```

### backend/ (선택사항)

```
비즈니스 로직

허용:
✅ .fl 파일들
✅ 핸들러 함수
✅ 비즈니스 로직

규칙:
- 진입점은 app.fl
- 이 폴더는 분할된 모듈
```

### database/ (선택사항)

```
데이터베이스 관련

허용:
✅ schema.sql
✅ migration scripts
✅ seed data

규칙:
- db.table()은 app.fl에서 호출
- 마이그레이션은 deploy() 시 자동 실행
```

### storage/ (선택사항)

```
파일 저장소

허용:
✅ 업로드된 파일
✅ 정적 자산

규칙:
- platform이 격리된 디렉토리 관리
- 사용자는 storage.upload()로 접근
```

### workflow/ (선택사항)

```
백그라운드 작업

허용:
✅ task.create()
✅ task.schedule()
✅ cron 작업

규칙:
- 파일은 선택사항
- 코드는 app.fl에서도 정의 가능
```

### agent/ (선택사항)

```
AI 에이전트

허용:
✅ agent.create()
✅ agent 정의

규칙:
- 파일은 선택사항
- 코드는 app.fl에서도 정의 가능
```

### tests/ (선택사항)

```
테스트 코드

허용:
✅ Unit tests
✅ Integration tests
✅ E2E tests

규칙:
- deploy() 시 자동 실행
- 실패하면 배포 중단
```

### docs/ (선택사항)

```
문서

허용:
✅ API 문서
✅ 설계 문서
✅ 튜토리얼

규칙:
- 정보 제공용
- 플랫폼이 사용하지 않음
```

## 플랫폼 전용 디렉토리 (사용자 접근 금지)

### .runtime/

```
플랫폼이 관리

파일:
- process.pid (프로세스 ID)
- health.json (헬스 체크 상태)
- metrics.json (성능 지표)

규칙:
❌ 사용자가 수정 금지
✅ 읽기는 모니터링용으로 가능
```

### .logs/

```
플랫폼이 관리

파일:
- YYYY-MM-DD.log (일별 로그)
- error.log (에러 로그)

규칙:
❌ 사용자가 수정 금지
✅ 읽기는 모니터링용으로 가능
- 30일 자동 로테이션
```

### .secrets/

```
플랫폼이 관리

파일:
- .env (암호화됨, 600 권한)

규칙:
❌ 절대 접근 금지
❌ git에 커밋 금지
✅ 환경변수로만 접근 (getenv)

예:
DATABASE_URL=...
API_KEY=...
WEBHOOK_SECRET=...
```

### .deploy/

```
플랫폼이 관리

디렉토리:
- current/ (현재 운영 중인 버전)
- previous/ (이전 버전)
- rollback/ (롤백 아카이브)

규칙:
❌ 사용자가 수정 금지
✅ service.status()로 조회만 가능
```

---

# 03. Generated Files (자동 생성 파일)

## service.yaml

```yaml
# 플랫폼이 자동 생성, 사용자 수정 가능

name: crm
version: 1.0.0
runtime: freelang
language_version: v11.6.19
template: crm
port: 40102
created_at: 2026-05-23T10:30:00Z

entry_point: app.fl
database: mariadb
storage: /data/crm/storage

resources:
  memory_mb: 256
  cpu_percent: 10
  disk_gb: 10
```

### 수정 규칙

```
허용 수정:
✅ version (버전 관리용)
✅ resources (리소스 조정)
✅ custom_config (커스텀 설정)

금지 수정:
❌ name (생성 후 변경 불가)
❌ port (자동할당, 수정 금지)
❌ runtime (FreeLang 고정)
```

## README.md

```markdown
# CRM Service

자동 생성된 README

사용자가 수정 가능:
✅ 설명 추가
✅ 사용 예제 추가
✅ API 문서 추가

금지 사항:
❌ 구조 변경 금지
❌ 배포 명령어 변경 금지
```

## FREEDOC.fds

```
플랫폼이 자동 생성
프로젝트 메타데이터 명세

사용자 수정:
✅ POSITION 상태 업데이트
✅ 진행상황 기록

금지:
❌ version, name 변경 금지
```

---

# 04. Naming Rules (명명 규칙)

## 서비스명

```
Rule: lowercase, kebab-case

✅ Good:
  - blog
  - blog-service
  - crm-system
  - user-api
  - payment-gateway

❌ Bad:
  - BlogService
  - CRM_SYSTEM
  - userAPI
  - Payment-Gateway
  - my_app_123
```

## 파일명

```
Rule: lowercase, kebab-case

✅ Good:
  - post-handler.fl
  - user-model.fl
  - auth-middleware.fl
  - process-payment.fl

❌ Bad:
  - PostHandler.fl
  - userModel.fl
  - auth_middleware.fl
```

## 폴더명

```
Rule: lowercase, no special chars

✅ Good:
  - backend/
  - frontend/
  - database/
  - storage/
  - tests/
  - docs/

❌ Bad:
  - Backend/
  - frontend-code/
  - DB/
  - _storage/
```

---

# 05. Service Manifest (서비스 매니페스트)

## 역할

```
service.yaml = 서비스의 신원

이것으로 플랫폼은 다음을 알 수 있음:
- 서비스는 뭔가?
- 어디에서 시작하는가?
- 어떤 리소스가 필요한가?
- 업그레이드할 때 뭘 보존할 것인가?
```

## 필수 필드

```yaml
name: crm              # 서비스명
version: 1.0.0         # 서비스 버전
runtime: freelang      # 플랫폼 타입
template: crm          # 템플릿 종류
entry_point: app.fl    # 진입점
```

## 선택 필드

```yaml
description: "고객 관리 시스템"
database: mariadb      # SQLite 또는 mariadb
storage: true          # 파일 저장소 필요?

resources:
  memory_mb: 512       # 메모리 (기본 256)
  cpu_percent: 20      # CPU (기본 10)
  disk_gb: 20          # 디스크 (기본 10)

custom_config:
  timeout_sec: 30
  max_connections: 100
```

---

# 06. Ownership Rules (소유권 규칙)

## 누가 수정 가능한가?

```
┌─────────────────────────────────────┐
│ 사용자 영역 (개발자가 수정)          │
├─────────────────────────────────────┤
│ ✅ app.fl                           │
│ ✅ frontend/, backend/, database/   │
│ ✅ tests/, docs/                    │
│ ✅ service.yaml (일부)               │
│ ✅ README.md                        │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ 플랫폼 영역 (플랫폼이 관리)          │
├─────────────────────────────────────┤
│ ❌ .runtime/                        │
│ ❌ .logs/                           │
│ ❌ .secrets/                        │
│ ❌ .deploy/                         │
│ ❌ service.yaml (name, port)        │
└─────────────────────────────────────┘
```

## 접근 제어

```
읽기:
✅ 모든 파일 읽기 가능 (모니터링용)

쓰기:
✅ 사용자 영역만
❌ 플랫폼 영역은 금지

삭제:
✅ 사용자 영역만
❌ 플랫폼 영역은 금지
```

---

# 07. Upgrade Rules (업그레이드 규칙)

## 플랫폼 업그레이드 시

```
보존되는 것:
✅ app.fl
✅ frontend/, backend/, database/ 등 모든 사용자 코드
✅ service.yaml (custom_config)
✅ 데이터 (database, storage)
✅ 환경변수 (.secrets/)

교체되는 것:
🔄 .runtime/ (새로 초기화)
🔄 .logs/ (새로 시작)
🔄 .deploy/ (새로 관리)
```

## 버전 관리

```
service.yaml에서 관리:

name: crm
version: 1.0.0  ← 개발자가 관리

deploy() 시:
- v1.0.0 → .deploy/current/
- 이전 → .deploy/previous/
- 실패 시 .deploy/current/로 자동 복구
```

## 롤백

```
자동 롤백 조건:
1. deploy() 실패
2. health check 실패
3. service.rollback() 호출

절차:
current → previous로 복구
previous → rollback 아카이브로 저장
```

---

# 08. 새 서비스 생성 시 자동 생성되는 것

## service.create("crm") 실행 시

```
생성되는 파일:

┌─────────────────────────────────┐
│ app.fl (빈 파일)                │
│ service.yaml (자동 생성)        │
│ README.md (자동 생성)           │
│ FREEDOC.fds (자동 생성)         │
│ .gitignore (자동 생성)          │
└─────────────────────────────────┘

생성되는 폴더:

┌─────────────────────────────────┐
│ frontend/ (빈 폴더)             │
│ backend/ (빈 폴더)              │
│ database/ (빈 폴더)             │
│ storage/ (빈 폴더)              │
│ tests/ (빈 폴더)                │
│ docs/ (빈 폴더)                 │
│ .runtime/ (플랫폼)              │
│ .logs/ (플랫폼)                 │
│ .secrets/ (플랫폼)              │
│ .deploy/ (플랫폼)               │
└─────────────────────────────────┘

설정:
- 포트: 자동할당 (40102)
- 권한: 640 (소유자만)
- git: 자동 초기화
```

---

# 09. Verification Questions (검증 질문)

## Q1: 새 서비스 생성 시 어떤 파일이 생기는가?

### 예상 답변

```
service.create("crm") 호출 시:

자동 생성:
✅ app.fl (빈 파일)
✅ service.yaml (메타데이터)
✅ README.md (설명)
✅ FREEDOC.fds (상태)

폴더:
✅ frontend/, backend/, tests/, docs/
✅ .runtime/, .logs/, .secrets/, .deploy/
```

## Q2: 누가 수정 가능한가?

### 예상 답변

```
사용자가 수정 가능:
✅ app.fl
✅ frontend/, backend/ 등 모든 사용자 코드
✅ service.yaml (version, custom_config)
✅ README.md

플랫폼만 관리:
❌ .runtime/, .logs/, .secrets/, .deploy/
❌ service.yaml (name, port)
```

## Q3: 업데이트 시 무엇이 유지되는가?

### 예상 답변

```
유지되는 것:
✅ app.fl (모든 코드)
✅ 데이터 (database, storage)
✅ 환경변수 (.secrets/)
✅ service.yaml (custom_config)

초기화되는 것:
🔄 .runtime/ (프로세스 상태)
🔄 .logs/ (로그)
🔄 .deploy/ (배포 아카이브)
```

---

# 다음 SPEC

| SPEC | 제목 | 상태 |
|------|------|------|
| 004 | Platform API | ✅ Approved |
| 006 | Deploy Specification | 예정 |

---

**상태**: ✅ Approved  
**담당**: Platform Architect  
**다음 검토**: 구현 시 구조 일관성 검증

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 — 프로젝트 구조 표준화 |
