# 🔄 Runtime — 런타임 및 격리 메커니즘

**상태**: Alpha Phase 1 (설계 완료, 구현 준비 중)

## 개요

Hive Platform의 런타임 환경과 멀티테넌트 격리 메커니즘입니다.

## 핵심 책임

1. **Tenant 격리** — 5계층 격리 강제
2. **프로세스 관리** — PM2 연동
3. **자원 할당** — 메모리/CPU 제한
4. **모니터링** — 헬스 체크 + 메트릭 수집
5. **자동 복구** — 크래시 감지 및 재시작

## 파일 구조

```
runtime/
├── isolation.fl         (5계층 격리)
├── process-manager.fl   (PM2 연동)
├── resource-limits.fl   (cgroup 설정)
├── health-check.fl      (헬스 체크)
├── monitoring.fl        (메트릭 수집)
├── recovery.fl          (자동 복구)
└── README.md            (이 파일)
```

## 격리 모델

### 5계층 격리
1. **파일 시스템** — OS 권한 (755, 소유자 분리)
2. **프로세스** — PID Namespace + User 분리
3. **메모리** — cgroup 메모리 한계 (256MB 기본)
4. **데이터베이스** — 스키마/사용자 분리
5. **네트워크** — API Gateway를 통한 라우팅

### 검증
배포 시 자동으로 다음을 검증:
- ✓ Tenant A가 Tenant B 리소스 접근 불가
- ✓ 프로세스 신호/메모리 접근 불가
- ✓ 데이터베이스 권한 제한
- ✓ 네트워크 격리

---

**설계서**: `docs/spec/SPEC-002-ARCHITECTURE.md`, `docs/spec/SPEC-006-SECURITY-MODEL.md`
