# 🏗️ SPEC-002: Platform Architecture

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: None (Spec Only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23

---

## ⚠️ 중요 주의

```
이 문서는 Platform Architect를 위한 내부 설계 명세입니다.

AI 개발자는 이 문서의 구현 세부사항(PM2, cgroup, namespace)에
직접 의존하면 안 됩니다.

대신 SPEC-004 (Platform API)를 사용하세요.
```

---

# 01. Tenant (테넌트) — 핵심 개념

## 정의

```
Tenant = 하나의 서비스 (1:1 대응)

AI가 service.create("shop")를 호출

↓

Tenant: shop이 생성됨

↓

shop은 완전히 독립적인 리소스 집합을 소유
```

## Tenant의 속성

```
service.create("shop")

↓

Tenant {
  id: "tenant-uuid"
  name: "shop"
  created_by: "user-id"
  created_at: 2026-05-23T10:30:00Z
  status: "CREATED"
}
```

## Tenant = 리소스 소유권의 최소 단위

```
Tenant "shop"은 다음을 소유:

1. Runtime  ← FreeLang 프로세스 (격리됨)
2. Database ← 전용 DB (격리됨)
3. Storage  ← 전용 파일 저장소 (격리됨)
4. Queue    ← 전용 작업 큐 (격리됨)
5. Secrets  ← 전용 환경변수 (암호화됨)
6. Logs     ← 전용 로그 스트림 (격리됨)
```

---

# 02. Lifecycle (생명 주기) — 상태 머신

## 상태 다이어그램

```
           [1] service.create()
                    ↓
           ┌─────────────────┐
           │    CREATED      │
           └────────┬────────┘
                    ↓
           [2] (자동 시작)
           ┌─────────────────┐
           │  PROVISIONING   │ (리소스 할당, 10초)
           └────────┬────────┘
                    ↓
           ┌─────────────────┐
           │     READY       │ (배포 대기)
           └────────┬────────┘
                    ↓
           [3] (deploy) 호출
           ┌─────────────────┐
           │  DEPLOYING      │ (배포 진행, 30초)
           └────────┬────────┘
                    ↓
           ┌─────────────────┐
           │    RUNNING      │ (트래픽 처리 중)
           └────┬───────┬────┘
                │       │
         [4]redeploy [5]stop
                │       │
                ↓       ↓
           ┌─────────────────┐
           │    STOPPED      │ (대기 상태)
           └────────┬────────┘
                    ↓
           [6] service.delete()
           ┌─────────────────┐
           │    DELETED      │ (삭제, 돌이킬 수 없음)
           └─────────────────┘
```

## 상태 정의

### CREATED
```
- Tenant 메타데이터만 생성
- 리소스 미할당
- 다음: PROVISIONING (자동)

CLI: service.create("shop")
```

### PROVISIONING
```
- 디렉토리 생성
- DB 테이블 생성
- 환경변수 파일 생성
- 모니터링 준비
- 기간: ~10초
- 다음: READY

플랫폼이 자동 실행
```

### READY
```
- 배포 대기 상태
- 프로세스 미실행
- 리소스 할당 완료
- 배포 준비 완료
- 다음: DEPLOYING (deploy() 호출 시)

CLI: service.status("shop")  → "READY"
```

### DEPLOYING
```
- 문법 검사 → 보안 검사 → 테스트 → 빌드
- 프로세스 시작 (PM2)
- 헬스 체크 중
- 기간: ~30초
- 다음: RUNNING (성공) 또는 ERROR (실패)

CLI: (deploy)
```

### RUNNING
```
- 프로세스 실행 중
- 트래픽 처리 중
- 모니터링 활성
- 상태: 안정
- 다음: STOPPED (stop) 또는 DEPLOYING (재배포)

CLI: service.status("shop")  → "RUNNING"
```

### STOPPED
```
- 프로세스 중지
- 데이터 유지
- 재배포 가능
- 다음: DEPLOYING (재배포) 또는 DELETED

CLI: service.stop("shop")
```

### DELETED
```
- 모든 리소스 제거
- 데이터 삭제 (복구 불가)
- 종료 상태
- 다음: 없음 (Tenant 소멸)

CLI: service.delete("shop")
```

---

# 03. Ownership (리소스 소유권) — 명확한 경계

## 원칙

```
1. 1 Tenant = 1 리소스 세트
2. Tenant 간 리소스 공유 불가
3. 삭제 시 모든 리소스 제거
4. 소유권 이전 불가
```

## 소유 리소스 목록

### Runtime
```
프로세스:
- FreeLang 인스턴스 (격리된 PID)
- 메모리 256MB (기본, 조정 가능)
- CPU 10% (기본, 조정 가능)
- 포트 1개 (40001~43000 범위)
```

### Database
```
선택 옵션:

SQLite (기본):
- 파일: /data/shop/shop.db
- 격리: 파일 시스템으로 자동

MariaDB (공유):
- Schema: shop_db
- User: shop_user (권한 격리)
- 격리: DB 사용자/권한으로 격리
```

### Storage
```
파일 저장소:
- 디렉토리: /data/shop/storage/
- 할당: 10GB (기본)
- 격리: OS 파일 시스템 (권한)
- 외부 접근: CDN 또는 API 게이트웨이
```

### Queue
```
작업 큐:
- 저장소: 메모리 또는 Redis
- 격리: 별도 큐 (다른 Tenant 불가)
- 용량: 1000 작업 (기본)
- TTL: 7일
```

### Secrets
```
환경변수:
- 파일: /data/shop/.env (600 권한, 암호화)
- 예: DATABASE_URL, API_KEY, WEBHOOK_SECRET
- 격리: 프로세스 내부만 접근 가능
- 다른 Tenant: 절대 불가
```

### Logs
```
로그 스트림:
- 저장소: /data/shop/logs/
- 로테이션: 일별
- 보관: 30일
- 격리: 접근 제한 (소유자만)
```

## 예: shop Tenant의 전체 리소스

```
/data/services/
└── shop/
    ├── app.fl              (코드)
    ├── .env                (secrets)
    ├── shop.db             (database)
    ├── storage/            (files)
    │   ├── image1.jpg
    │   └── image2.jpg
    └── logs/               (logs)
        ├── 2026-05-23.log
        └── 2026-05-22.log

Runtime: PID 1201
Queue: /queue/shop/*
```

---

# 04. Isolation Boundary (격리 경계) — 5계층

## 계층 1: 파일 시스템

```
❌ Tenant A → Tenant B 파일 접근 금지

shop 소유:
└── /data/services/shop/*

crm 소유:
└── /data/services/crm/*

OS 권한으로 격리:
- shop 프로세스 → /data/services/shop만 RW
- crm 프로세스 → /data/services/crm만 RW
```

## 계층 2: 프로세스

```
❌ Tenant A PID → Tenant B PID 신호 전송 금지

shop: PID 1201
crm:  PID 1202
user: hive_shop / hive_crm (OS 레벨 분리)

격리:
- 각자의 프로세스 트리
- 시그널 차단
- 자원 제한 (cgroup)
```

## 계층 3: 메모리

```
❌ Tenant A 메모리 → Tenant B 메모리 접근 금지

shop: 256MB (cgroup 제한)
crm:  256MB (cgroup 제한)

격리:
- Linux cgroup으로 메모리 한계 설정
- 메모리 누수가 다른 Tenant에 영향 X
```

## 계층 4: 데이터베이스

```
❌ Tenant A DB → Tenant B DB 쿼리 금지

SQLite:
- shop.db (파일로 격리)
- crm.db (파일로 격리)

MariaDB:
- shop_db (스키마로 격리)
- crm_db (스키마로 격리)
- 사용자: shop_user, crm_user (권한으로 격리)
  - shop_user → shop_db만 접근 가능
  - crm_user → crm_db만 접근 가능
```

## 계층 5: 네트워크 (선택사항)

```
❌ Tenant A 포트 → Tenant B 포트 직접 접근 금지

shop: 0.0.0.0:40101 (격리된 NS)
crm:  0.0.0.0:40102 (격리된 NS)

통신:
- Gateway를 통해서만 가능
- 직접 포트 접근 불가
```

## 격리 검증 (배포 시 자동)

```
deploy() 실행 시 자동 검사:

✓ Tenant A가 B의 파일 읽기 불가?
✓ Tenant A가 B의 DB 쿼리 불가?
✓ Tenant A가 B의 포트 접근 불가?
✓ Tenant A의 메모리 누수가 B에 영향 X?
✓ Tenant A 크래시가 B에 영향 X?

모든 항목 통과 → 배포 성공
```

---

# 05. Runtime (실행 환경) — 스택

## 전체 스택

```
┌─────────────────────────────────────────┐
│         Internet (HTTPS)                │
└──────────────────┬──────────────────────┘
                   ↓
┌─────────────────────────────────────────┐
│      API Gateway (포트 40000)           │
│   ├─ TLS Termination                    │
│   ├─ Request Routing                    │
│   ├─ Rate Limiting                      │
│   └─ Logging                            │
└──────────────┬──────────────────────────┘
               ↓
      ┌────────┴────────┬────────┬────────┐
      ↓                 ↓        ↓        ↓
   ┌──────┐         ┌──────┐ ┌──────┐ ┌──────┐
   │Shop  │         │CRM   │ │Chat  │ │...   │
   │40101 │         │40102 │ │40103 │ │40XXX │
   └──┬───┘         └──┬───┘ └──┬───┘ └──┬───┘
      ↓                ↓        ↓        ↓
   ┌─────────────────────────────────────────┐
   │   FreeLang Runtime (v11.6.19)           │
   │   ├─ Lexer / Parser                     │
   │   ├─ Compiler (L2)                      │
   │   ├─ VM (Bytecode)                      │
   │   └─ Standard Library (50+ functions)   │
   └────────────┬──────────────────┬─────────┘
                ↓                  ↓
        ┌──────────────┐  ┌─────────────┐
        │ Database     │  │ Storage     │
        │ (SQLite/     │  │ (/data/...) │
        │  MariaDB)    │  │             │
        └──────────────┘  └─────────────┘
```

## 각 계층의 역할

### API Gateway (Layer 1)
```
역할:
- HTTPS 종료 (TLS 1.2+)
- 요청 라우팅 (hostname → Tenant)
- Rate Limiting (IP/User 기준)
- Request/Response 로깅
- 에러 처리

배포: Linux, 포트 40000
```

### Service Router (Layer 2)
```
역할:
- Tenant 식별 (hostname 기준)
- 요청 검증
- 인증 확인
- 권한 검사

구현: API Gateway 내부 모듈
```

### FreeLang Runtime (Layer 3)
```
역할:
- FreeLang 코드 실행
- 비즈니스 로직 처리
- API 응답 생성

격리: Tenant별 독립 프로세스
포트: 40101~43000
```

### Resource Layer (Layer 4)
```
역할:
- Database 접근
- File Storage 접근
- Queue 관리
- Secret 관리

격리: Tenant별 독립 리소스
```

---

# 06. 핵심 보장사항

```
보장 1: Tenant 격리
┌─────────────────────────────────────┐
│ Tenant A의 버그/크래시               │
│ → Tenant B에 영향 없음               │
└─────────────────────────────────────┘

보장 2: 리소스 한계
┌─────────────────────────────────────┐
│ Tenant A가 256MB 초과 사용 불가     │
│ → OOM Killer가 자동 종료            │
│ → 다른 Tenant 보호                  │
└─────────────────────────────────────┘

보장 3: 데이터 격리
┌─────────────────────────────────────┐
│ Tenant A → Tenant B 데이터 접근 불가│
│ → DB/파일 시스템 레벨 보호          │
└─────────────────────────────────────┘

보장 4: 배포 원자성
┌─────────────────────────────────────┐
│ deploy() 실패 → 이전 버전 유지      │
│ → Rollback 자동                      │
└─────────────────────────────────────┘
```

---

**상태**: ✅ Approved  
**담당**: Platform Architect  

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 — Tenant, Lifecycle, Ownership, Isolation, Runtime 명확화 |
