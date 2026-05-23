# 🏗️ Platform — Hive 핵심 엔진

**상태**: Alpha Phase 1 (구현 준비 중)

## 개요

Hive Platform의 핵심 구현 코드입니다.

- **platform.fl** — 플랫폼 메인 엔진
- **service.fl** — service.* API 구현
- **deploy.fl** — deploy() 구현
- **lifecycle.fl** — 상태 관리
- **isolation.fl** — 멀티테넌트 격리
- **monitoring.fl** — 모니터링 시스템

## 파일 구조

```
platform/
├── platform.fl          (메인 진입점)
├── service.fl           (service.create/list/status/delete)
├── deploy.fl            (deploy() 4단계 처리)
├── lifecycle.fl         (상태 머신)
├── isolation.fl         (5계층 격리 강제)
├── monitoring.fl        (메트릭 수집 + 알림)
├── validation.fl        (배포 전 검증)
├── rollback.fl          (배포 실패 시 복구)
└── README.md            (이 파일)
```

## API 문서

### service.*
- `service.create(name)` → Tenant 생성
- `service.list()` → 모든 Tenant 목록
- `service.status(name)` → Tenant 상태 조회
- `service.delete(name)` → Tenant 삭제 (돌이킬 수 없음)

### deploy()
- `deploy(tenant-name, version)` → 코드 배포 (자동 검증 + 롤백)

### 자세한 사항
→ `docs/spec/SPEC-004-PLATFORM-API.md`

## 개발 규칙

- **언어**: FreeLang v11.6.19 (절대 고정)
- **스타일**: `docs/spec/SPEC-008-AI-DEVELOPER-GUIDE.md` 따르기
- **테스트**: 각 함수별 단위 테스트 포함
- **문서**: 코드 내 주석 최소화 (명확한 이름이 최고)

## 다음 구현 순서

1. **platform.fl** (메인 루프)
2. **service.fl** (생성/조회/삭제)
3. **validation.fl** (배포 전 검증)
4. **deploy.fl** (배포 4단계)
5. **rollback.fl** (실패 복구)
6. **isolation.fl** (격리 강제)
7. **monitoring.fl** (메트릭)

---

**시작**: `platform.fl`을 먼저 구현한 후, 다른 모듈들은 필요시 로드
**테스트**: `../tests/` 폴더 참고
