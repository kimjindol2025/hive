# STEP-010: Deploy Engine Design

**Date**: 2026-05-24  
**Status**: Design Phase (↑ from STEP-008)  
**Version**: Hive v0.1.0-alpha  

---

## 목표

STEP-007~009를 활용한 완전한 배포 엔진 구축. 5단계 상태머신 + 표준화된 실패 코드 정의.

---

## deploy.run 상태머신

```
┌─────────────┐
│  VALIDATE   │ (config 검증, env check)
└──────┬──────┘
       ↓
┌─────────────┐
│  PACKAGE    │ (port 할당, 폴더/메타 생성)
└──────┬──────┘
       ↓
┌─────────────┐
│   START     │ (service.create + pm2.start)
└──────┬──────┘
       ├─→ FAIL ──→ ROLLBACK
       ↓
┌─────────────┐
│   HEALTH    │ (health check)
└──────┬──────┘
       ├─→ FAIL ──→ ROLLBACK
       ↓
┌─────────────┐
│   ACTIVE    │ (배포 완료)
└─────────────┘
```

---

## 표준화된 실패 코드

### DEPLOY_* (배포 프로세스)

| 코드 | 단계 | 의미 |
|------|------|------|
| `DEPLOY_CONFIG_NOT_FOUND` | VALIDATE | 설정 파일 없음 |
| `DEPLOY_CONFIG_INVALID` | VALIDATE | 설정 파일 파싱 실패 |
| `DEPLOY_ENV_INVALID` | VALIDATE | 환경 변수/권한 부족 |
| `DEPLOY_PORT_EXHAUSTED` | PACKAGE | 할당 가능 포트 없음 |
| `DEPLOY_START_FAILED` | START | service.create 또는 pm2.start 실패 |
| `DEPLOY_TIMEOUT` | START | 시작 타임아웃 (10초) |

### HEALTHCHECK_* (헬스 체크)

| 코드 | 의미 |
|------|------|
| `HEALTHCHECK_TIMEOUT` | 헬스 체크 응답 없음 (5초) |
| `HEALTHCHECK_FAILED` | 헬스 체크 응답 status ≠ 200 |
| `HEALTHCHECK_RETRIES_EXHAUSTED` | 3회 재시도 후 실패 |

### ROLLBACK_* (롤백)

| 코드 | 의미 |
|------|------|
| `ROLLBACK_START` | 롤백 시작 (START 단계 실패) |
| `ROLLBACK_HEALTH` | 롤백 시작 (HEALTH 단계 실패) |
| `ROLLBACK_FAILED` | 롤백 실패 |
| `ROLLBACK_COMPLETE` | 롤백 완료 |

---

## API 시그니처

```lisp
(deploy.run app-path &optional config)
  → {:status "deployed" :port ... :pid ... :duration ...}
  ⚠️ {:error "DEPLOY_*" :message "..." :stage "VALIDATE"|"PACKAGE"|"START"|"HEALTH"}
  ⚠️ {:status "rollback-complete" :error-stage "START"|"HEALTH"}
```

---

## 구현 체크리스트

- [ ] deploy.fl 주석 STEP-008 → STEP-010으로 변경
- [ ] 5단계 상태머신 명시적 구현
- [ ] 실패 코드 표준화 (현재 코드 리팩토링)
- [ ] rollback 로직 추가/검증
- [ ] 오류 메시지 standardize
- [ ] CAPABILITY-MATRIX에 STEP-010 항목 추가
- [ ] deploy.test.fl 강화 (실패 시나리오)

---

## 참고: 현재 상태

- `deploy.fl` 이미 구현됨 (line 124 deploy.run)
- 기본 흐름: read-config → validate-env → allocate-port → create-service → pm2-start
- 누락: explicit 상태머신, rollback 로직, 표준화된 에러 코드

