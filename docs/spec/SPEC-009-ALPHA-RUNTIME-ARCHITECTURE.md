# 🏗️ SPEC-009: Alpha Runtime Architecture

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: Design Only  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-24

---

## 📋 규범 강도 (Normativity)

- **MUST**: 필수 구현 (v1.0 Release의 핵심 요구사항)
- **SHOULD**: 권장 구현 (Alpha에서는 선택, v1.0에는 포함)
- **MAY**: 선택 기능 (구현 여부는 플랫폼 판단)

---

## 📌 목적

이 SPEC은 SPEC-001 ~ SPEC-008의 설계를 **실제 구현의 기준**으로 내려가는 최초 구조 정의 문서입니다.

이후 작성될 service.create(), deploy(), PM2 통합 구현은 이 문서를 따릅니다.

---

# 01. Runtime Directory Layout (실행 환경 폴더 구조)

## MUST-1: 플랫폼 루트 구조

```
/hive/
├── services/                    ← 테넌트 서비스 디렉토리
│   ├── blog/
│   ├── shop/
│   └── {service-name}/
├── runtime/                     ← 플랫폼 상태 및 레지스트리
│   ├── ports.json               (포트 할당 현황)
│   ├── tenants.json             (테넌트 메타데이터)
│   └── services.json            (서비스 상태)
├── system/                      ← 플랫폼 내부 (접근 금지)
│   ├── ecosystem/               (PM2 설정)
│   ├── cache/                   (런타임 캐시)
│   └── lock/                    (동시성 제어)
├── logs/                        ← 플랫폼 레벨 로그
├── deploy/                      ← 배포 아티팩트
├── backup/                      ← 백업 저장소
└── data/
    ├── blog/                    ← 테넌트별 데이터
    │   └── blog.db
    └── {service-name}/
```

---

## MUST-2: 서비스 내부 구조

```
/hive/services/{service-name}/
├── app.fl                       ← 필수 진입점 (사용자 편집 가능)
├── service.yaml                 ← 메타데이터 (name, version만 사용자 편집)
├── frontend/                    ← 사용자 영역
├── backend/
├── database/
├── storage/
├── workflow/
├── agent/
├── tests/
├── docs/
├── README.md
└── .platform/                   ← 플랫폼 전용 영역 (사용자 접근 금지)
    ├── .runtime/
    │   ├── process.pid
    │   ├── health.json
    │   └── metrics.json
    ├── .logs/
    │   ├── YYYY-MM-DD.log       (일일 로테이션)
    │   └── error.log
    ├── .secrets/
    │   └── .env                 (권한 600, 암호화)
    └── .deploy/
        ├── current/             (현재 배포 버전)
        ├── previous/            (이전 버전, 롤백용)
        └── rollback/            (롤백 대기)
```

---

## MUST-3: 소유권 및 권한 매트릭스

### 디렉토리 권한 표

| 경로 | 소유자 | 소유자 권한 | 사용자 읽기 | 사용자 쓰기 | 설명 |
|------|--------|-----------|----------|-----------|------|
| `/hive/services/{name}/` | `hive` (root) | 755 | hive_{name} | hive_{name} | 서비스 루트 (사용자 편집) |
| `/hive/services/{name}/app.fl` | `hive_{name}` | 644 | O | O | 애플리케이션 진입점 |
| `/hive/services/{name}/.platform/` | `hive` | 700 | N | N | 플랫폼 전용 (절대 접근 금지) |
| `/hive/services/{name}/.platform/.runtime/` | `hive` | 700 | N | N | 상태 파일 (플랫폼만 쓰기) |
| `/hive/services/{name}/.platform/.secrets/` | `hive` | 700 | N | N | 환경 변수 (권한 600) |
| `/hive/data/{name}/` | `hive_{name}` | 755 | O | O | 데이터 디렉토리 (DB/파일) |
| `/hive/system/` | `hive` | 700 | N | N | 플랫폼 내부 (절대 접근 금지) |
| `/hive/runtime/` | `hive` | 755 | hive | hive | 플랫폼 레지스트리 (읽기만 허용) |

### 사용자 계정

| 사용자 | UID | GID | 목적 | 권한 |
|--------|-----|-----|------|------|
| `hive` | 999 | 999 | 플랫폼 소유자 | 모든 /hive 읽기 + 플랫폼 영역 쓰기 |
| `hive_{name}` | 1000+ | 1000+ | 서비스 프로세스 | /hive/services/{name}/, /hive/data/{name}/ 만 RW |

---

# 02. Port Allocation (포트 할당 정책)

## MUST-1: 포트 범위

```
40000      ← API Gateway (고정, 예약)
40001-43000 ← 테넌트 서비스 자동할당 범위
43001+     ← 예약 (미래 사용)
```

**할당 순서**:
```
첫 서비스: 40001
두 번째:   40002
세 번째:   40003
...
최대:      43000 (3000개 동시 테넌트)
```

---

## MUST-2: 포트 상태 머신

```
[ALLOCATED] ←→ [RELEASED]
    ↓              ↓
  (사용 중)    (30분 유휴)
                   ↓
             [RELEASED_READY]
                   ↓
             (재할당 가능)
```

**상태 정의**:
- `ALLOCATED`: 서비스가 현재 사용 중인 포트
- `RELEASED`: 서비스 삭제 후 대기 상태 (30분)
- `RELEASED_READY`: 재할당 가능한 상태

---

## MUST-3: 포트 할당 메커니즘

**레지스트리 파일**: `/hive/runtime/ports.json`

```json
{
  "next_port": 40004,
  "allocated": {
    "blog": 40001,
    "shop": 40002,
    "crm": 40003
  },
  "released": {
    "old-service": {
      "port": 40002,
      "released_at": "2026-05-24T10:30:00Z",
      "available_at": "2026-05-24T11:00:00Z"
    }
  }
}
```

**할당 규칙**:
1. 신규 서비스 생성 시 `next_port`에서 원자적 할당
2. 포트 중복 불가 (동시성 제어: 파일 잠금 또는 분산 락)
3. 삭제 시 30분 대기 후 재사용 가능

---

## MUST-4: 포트 충돌 규칙

| 상황 | 동작 | 결과 |
|------|------|------|
| 신규 할당, 포트 사용 중 | 재시도 | 다음 포트 할당 |
| 포트 40000 요청 | 거부 | 에러 (Gateway 예약) |
| 40001-43000 범위 초과 | 거부 | 에러 (용량 부족) |
| 서비스 강제 종료 (PM2) | 자동 정리 | RELEASED로 전환 |
| 30분 이후 재사용 | 가능 | 새 서비스 할당 가능 |

---

# 03. Database Provisioning (데이터베이스 프로비저닝)

## MUST-1: DB 선택지

### SQLite (기본값)
```
경로: /hive/data/{service-name}/{service-name}.db
생성: 자동 (디렉토리가 없으면 생성)
격리: 파일 시스템 권한
접근: 해당 서비스 프로세스만
```

### MariaDB (선택사항)
```
데이터베이스: {service-name}_db
사용자: {service-name}_user
암호: 자동 생성 (32자, /hive/services/{name}/.secrets/.env에 저장)
호스트: localhost (네트워크 격리)
권한: SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER on {service-name}_db.*
```

---

## MUST-2: DB 초기화 흐름

```
[CREATE]
   ↓
테이블 및 스키마 생성
   ↓
[MIGRATE]
   ↓
기존 데이터 마이그레이션 (버전 업데이트 시)
   ↓
[SEED]
   ↓
초기 데이터 삽입 (선택사항)
   ↓
[READY]
   ↓
서비스 시작 가능
```

**시간 목표**: 초기화 <3초, 마이그레이션 <5초

---

## MUST-3: DB 설정 메타데이터

**위치**: `/hive/services/{name}/service.yaml`

```yaml
name: blog
version: 1.0.0
database:
  type: sqlite        # sqlite | mariadb
  auto_migrate: true  # 배포 시 자동 마이그레이션 여부
  backup_enabled: true
  retention_days: 30
```

---

# 04. Tenant Isolation (테넌트 격리)

## MUST-1: 격리 대상 (5계층)

### Layer 1: 파일 시스템 격리
```
각 서비스: /hive/services/{name}/, /hive/data/{name}/ 만 접근
OS 권한: hive_{name} 사용자는 자신의 디렉토리만 RW
금지: ../../../ 이스케이프, symlink 조작
```

### Layer 2: 프로세스 격리
```
각 서비스: hive_{name} 사용자로 실행
신호 차단: 다른 프로세스에 시그널 전송 불가
PID namespace: 격리된 PID 보유
```

### Layer 3: 메모리 격리
```
기본 제한: 256MB per 서비스 (cgroup)
초과 시: OOM Killer가 해당 프로세스만 종료
영향: 다른 서비스 무영향
```

### Layer 4: 데이터베이스 격리
```
SQLite: 파일 시스템 권한으로 격리
MariaDB: 사용자별 스키마 권한 (GRANT ... ON {name}_db.* TO {name}_user)
접근: 다른 서비스 데이터 쿼리 불가
```

### Layer 5: 네트워크 격리
```
포트: 40001-43000 범위 내 고유 포트 할당
API Gateway: 모든 요청은 Gateway(40000)를 통해서만 라우팅
직접 포트 접근: iptables 규칙으로 차단 (선택)
```

---

## MUST-2: 격리 금지사항

| 행동 | 금지 | 감지 | 결과 |
|------|------|------|------|
| 파일 접근 (다른 서비스) | ✅ | 권한 오류 | FAILED |
| DB 쿼리 (다른 스키마) | ✅ | SQL 오류 | FAILED |
| 프로세스 신호 (다른 서비스) | ✅ | kill 실패 | FAILED |
| 환경변수 접근 (.secrets) | ✅ | 권한 오류 | FAILED |
| 로그 접근 (다른 서비스) | ✅ | 권한 오류 | FAILED |

---

## MUST-3: 격리 검증

**테스트 케이스**:
1. Service A → Service B 파일 접근 시도 → 403
2. Service A → Service B DB 쿼리 시도 → SQL 오류
3. Service A 메모리 256MB 초과 → OOM 종료 (B 영향 없음)
4. Service A 크래시 → B 포트/DB/파일 무영향

---

# 05. PM2 Integration (프로세스 관리 통합)

## MUST-1: PM2 역할 정의

**PM2**: FreeLang 프로세스의 생명주기 관리

```
┌─────────────────────────────────────────────────┐
│  Hive Platform API                              │
│  (service.create, deploy, rollback)             │
└────────────────────┬────────────────────────────┘
                     │
┌────────────────────▼────────────────────────────┐
│  PM2 Integration Layer                          │
│  - ecosystem 설정 생성/수정                      │
│  - 프로세스 시작/중지/재시작                      │
│  - 상태 모니터링                                 │
└────────────────────┬────────────────────────────┘
                     │
┌────────────────────▼────────────────────────────┐
│  PM2 (Process Manager)                          │
│  - 프로세스 생명주기 관리                        │
│  - 자동 재시작 (crash 감지)                     │
│  - 로깅 및 메트릭                               │
└─────────────────────────────────────────────────┘
```

---

## MUST-2: Ecosystem Config 생성

**파일 위치**: `/hive/system/ecosystem/{service-name}.config.js`

**생성 시점**: `service.create()` 호출 시 (PROVISIONED 상태)

**포함 내용**:
- 진입점: `/hive/services/{name}/app.fl`
- 환경변수: `/hive/services/{name}/.platform/.secrets/.env` 로드
- 사용자: `hive_{name}`
- 인스턴스: 1개 (다중화는 v1.1+)
- 재시작 정책: exponential backoff (1초 → 10초)
- 로그: `/hive/services/{name}/.platform/.logs/`

---

## MUST-3: 서비스 생명주기 내 PM2 개입 시점

```
┌─────────────────────────────────────────┐
│ service.create(name)                    │
│ ↓                                       │
│ [PROVISIONED 상태]                       │
│ → Ecosystem config 생성                 │
│ → PM2에 등록 (stopped 상태)             │
└─────────────────────────────────────────┘
         ↓
┌─────────────────────────────────────────┐
│ deploy()                                 │
│ ↓                                       │
│ [DEPLOYING 상태]                         │
│ → Syntax/Security 검증                  │
│ → Build & Package                       │
│ ↓                                       │
│ pm2 reload {service-name}               │
│ → 이전 프로세스 중지                     │
│ → 새 프로세스 시작                       │
│ ↓                                       │
│ [RUNNING 상태]                           │
└─────────────────────────────────────────┘
```

---

## MUST-4: 프로세스 상태 매핑

| PM2 상태 | Hive 상태 | 의미 |
|----------|----------|------|
| `online` | `RUNNING` | 정상 실행 중 |
| `stopped` | `STOPPED` | 사용자가 중지함 |
| `errored` | `FAILED` | 프로세스 크래시 |
| `stopping` | `STOPPING` | 종료 대기 중 |
| `one-launch-status` | `FAILED` | 초기 시작 실패 |

---

## MUST-5: PM2 명령어 요약

| 작업 | PM2 명령 | Hive API |
|------|---------|---------|
| 서비스 등록 | pm2 start ecosystem.config.js | deploy() |
| 프로세스 재시작 | pm2 reload {name} | deploy() |
| 프로세스 중지 | pm2 stop {name} | service.stop() |
| 프로세스 제거 | pm2 delete {name} | service.delete() |
| 상태 확인 | pm2 status | monitor.status() |
| 로그 확인 | pm2 logs {name} | monitor.logs() |

---

# 06. Runtime Lifecycle (실행 생명주기)

## MUST-1: 서비스 상태 머신 (생성 → 삭제)

### 정상 흐름

```
[CREATED]
   ↓ service.create() 호출
[PROVISIONED]
   ↓ 리소스 할당 완료
   ├─ 디렉토리 생성
   ├─ DB 생성 및 마이그레이션
   ├─ PM2 Ecosystem 설정
   └─ 권한 설정
   ↓
[READY]
   ↓ deploy() 호출
[DEPLOYING]
   ↓ 배포 파이프라인 진행 중
   ├─ Syntax 검증
   ├─ Security 검증
   ├─ Build & Package
   └─ PM2 reload
   ↓
[RUNNING]
   ↓ 헬스 체크 통과
   ├─ 트래픽 처리 중
   └─ 모니터링 활성화
   ↓ service.stop() 호출
[STOPPED]
   ↓ PM2 stop
   ├─ 프로세스 중지
   └─ 포트 유휴 상태
   ↓ service.delete() 호출
[ARCHIVED]
   ↓ 데이터 백업
   └─ 30일 후 자동 삭제
   ↓
[DELETED]
```

---

### 실패 및 복구 흐름

```
[DEPLOYING]
   ↓ 배포 실패 (Syntax/Security/Health)
[FAILED]
   ↓ 자동 Rollback 시작
[ROLLBACK_IN_PROGRESS]
   ↓ 이전 버전 복구 (10초)
   ├─ PM2에서 previous 바이너리 로드
   ├─ 환경변수 복원
   └─ 프로세스 재시작
   ↓ 헬스 체크 재실행
[RUNNING] (이전 버전)
   또는
[FAILED] (롤백도 실패)
   → 수동 개입 필요
```

---

## MUST-2: 상태 전환 조건

| From | To | 조건 | 소요시간 |
|------|-----|------|---------|
| CREATED | PROVISIONED | 리소스 할당 완료 | 1초 |
| PROVISIONED | READY | DB 마이그레이션 완료 | 3초 |
| READY | DEPLOYING | deploy() 호출 | 0초 |
| DEPLOYING | RUNNING | 헬스 체크 통과 | 38초 |
| DEPLOYING | FAILED | 헬스 체크 실패 (5회) | 35초 |
| RUNNING | STOPPED | service.stop() 호출 | 5초 |
| STOPPED | DELETED | 30일 경과 후 자동 | N/A |

---

## MUST-3: 삭제 절차

```
[RUNNING]
   ↓ service.delete() 호출
[DELETING]
   ↓ 
   ├─ 트래픽 거부 시작
   ├─ 활성 요청 대기 (grace period: 30초)
   └─ PM2 stop
   ↓
[STOPPED]
   ↓
   ├─ 데이터 백업 시작
   │  └─ /hive/data/{name}/ → /hive/backup/{name}-{timestamp}/
   └─ 메타데이터 아카이브
   ↓
[ARCHIVED]
   ↓
   ├─ 디렉토리 유지 (읽기 전용)
   ├─ 포트 RELEASED 상태로 전환
   └─ 30일 타이머 시작
   ↓ (30일 경과)
[DELETED]
   ↓
   └─ 모든 데이터 제거
```

---

## MUST-4: 상태 저장소

**파일 위치**: `/hive/runtime/services.json`

```json
{
  "services": {
    "blog": {
      "name": "blog",
      "state": "RUNNING",
      "port": 40001,
      "created_at": "2026-05-23T10:00:00Z",
      "deployed_at": "2026-05-23T10:01:00Z",
      "last_health_check": "2026-05-24T10:30:45Z",
      "version": "1.0.0"
    }
  }
}
```

---

# 07. 배포 보장사항 (Guarantees)

## MUST-1: 원자성 (Atomicity)

```
✅ 성공: RUNNING 상태 (완전함)
   - 리소스 모두 할당됨
   - 헬스 체크 통과
   - 트래픽 처리 준비 완료

✅ 실패: 이전 버전 유지 (완전함)
   - 새 버전 폐기
   - 이전 버전 복구
   - 롤백 완료

❌ 중간 상태 없음
   - 불완전한 배포 불가
```

---

## MUST-2: 멱등성 (Idempotency)

```
같은 코드 두 번 배포:
  deploy(blog, 1.0.0)  ← 첫 시도
  deploy(blog, 1.0.0)  ← 두 번째 시도
  
결과: 동일 (버전 재배포 가능)
```

---

## MUST-3: 관찰성 (Observability)

```
배포 시작 ~ 완료까지 모든 로그 기록:
  - 각 단계 진행 상황
  - 실패 시 상세 에러 메시지
  - 롤백 진행 상황
  
로그 보관: /hive/services/{name}/.platform/.logs/
유지 기간: 30일
```

---

## MUST-4: 격리 (Isolation)

```
배포 중에도 이전 버전 서비스:
  ✅ 트래픽 처리 계속
  ✅ 다른 서비스 무영향
  ✅ 데이터 일관성 유지
```

---

# 08. 다음 단계

| STEP | 제목 | 범위 | 기한 |
|------|------|------|------|
| STEP-007 | service.create() MVP | 포트 할당 + 폴더 생성 + 메타데이터 | 2026-05-25~26 |
| STEP-008 | deploy() MVP | 8단계 배포 프로세스 | 2026-05-27~28 |
| STEP-009 | blog-basic Template | 데이터 모델 + API + UI | 2026-05-29~30 |
| STEP-010 | End-to-End Demo | 5분 배포 검증 | 2026-05-31 |

---

**상태**: ✅ Approved  
**담당**: Architecture Layer  
**다음 검토**: STEP-007 실행 전

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-24 | 초판 — 6개 섹션 (Directory Layout, Port Allocation, DB Provisioning, Tenant Isolation, PM2 Integration, Lifecycle) |

