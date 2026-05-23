# 🛠️ Scripts — 자동화 스크립트

**상태**: Alpha Phase 1 (설계 완료, 구현 준비 중)

## 개요

Hive Platform의 자동화 및 운영 스크립트입니다.

## 스크립트 목록

### 배포 관련
- `deploy.sh` — 서비스 배포
- `rollback.sh` — 배포 롤백
- `validate.sh` — 배포 전 검증

### 마이그레이션
- `migrate-template.sh` — 템플릿에서 커스텀 앱으로 마이그레이션
- `upgrade-platform.sh` — 플랫폼 업그레이드

### 모니터링 & 유지보수
- `health-check.sh` — 모든 테넌트 헬스 체크
- `collect-metrics.sh` — 메트릭 수집
- `backup.sh` — 데이터 백업

### 테스트
- `test-isolation.sh` — 격리 메커니즘 테스트
- `test-deploy.sh` — 배포 프로세스 테스트
- `test-templates.sh` — 모든 템플릿 테스트

---

상세 사항은 각 스크립트 주석 참고
