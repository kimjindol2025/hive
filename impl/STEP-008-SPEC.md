# STEP-008: Deploy State Machine Specification

**Critical Path**: STEP-008 완료 시 플랫폼의 최소 운영 루프 완성

## 8-Stage State Machine

```
created
  ↓
validating ← 유효성 검사 (service 존재, server.fl OK, FREEDOC OK)
  ├─→ failed (validation fail)
  ↓
building ← 문법 검사, 빌드 준비
  ├─→ failed (build fail)
  ↓
packaging ← 배포 패키지 생성
  ↓
uploading ← 배포 아티팩트 업로드
  ↓
deploying ← PM2 프로세스 시작
  ├─→ failed (deploy fail)
  ↓
health_check ← GET /health 검증 (3회 재시도, 1초 간격)
  ├─→ rollback (health fail)
  │    └─→ previous_running (복구 성공)
  ├─→ failed (health fail 복구 실패)
  ↓
running ✅ (배포 완료)
```

## 5개 불변식 (Invariants)

**I1: Monotonic Deploy ID**
- deploy_id는 단조 증가
- counter는 thread-safe (single-threaded context에서는 OK)

**I2: No Concurrent Deploy**
- 동일 service에 대한 동시 배포 금지
- 상태머신이 running/rollback에 도달할 때까지 lock

**I3: Single Running Version**
- 동시에 1개의 running version만 존재
- 새 배포 시작 전 이전 버전 롤백

**I4: Audit Trail Preserved**
- 모든 이벤트 service-events.log에 기록
- 재생(replay) 가능한 형식

**I5: Failed Deployment Not Reused**
- failed/rollback 상태의 배포는 재사용 불가
- 새로운 deploy_id로 새 배포 수행

## 이벤트 목록

```
deploy.started           // 배포 시작
deploy.validated         // 유효성 검사 통과
deploy.built            // 빌드 완료
deploy.packaged         // 패키징 완료
deploy.uploaded         // 업로드 완료
deploy.deployed         // 프로세스 시작
deploy.health_ok        // 헬스 체크 통과
deploy.success          // 배포 완료 (running 상태)
deploy.failed           // 배포 실패
deploy.rollback         // 롤백 시작
deploy.rollback_success // 롤백 성공
```

## 구현 범위

### Core Functions

```fl
(defn deploy [$service-name] ...)
  ;; 메인 상태머신
  ;; 8단계 전이, 예외 처리, 이벤트 로깅

(defn validate-service [$name] ...)
  ;; Stage 1: 유효성 검사
  ;; - service 디렉토리 존재
  ;; - app/server.fl 존재
  ;; - FREEDOC.fds 존재 및 파싱 가능

(defn build-service [$name $path] ...)
  ;; Stage 2-3: 빌드 & 패키징
  ;; - server.fl 문법 검사 (file-read로 load 시도)
  ;; - package 생성

(defn start-service [$id $name $path $port] ...)
  ;; Stage 5-6: 배포
  ;; - PM2 프로세스 시작
  ;; - PID 반환

(defn health-check-service [$name $port] ...)
  ;; Stage 7: 헬스 체크
  ;; - 3회 재시도, 1초 간격
  ;; - 성공 시 healthy=true 반환

(defn rollback-service [$name] ...)
  ;; Rollback 처리
  ;; - 이전 버전으로 복구 (MVP: 상징적)
  ;; - audit event 기록

(defn log-deploy-event [$id $service $event $metadata] ...)
  ;; Audit trail 기록
  ;; Format: [timestamp] deploy_id=X service=Y event=Z meta={...}
```

### Failure Paths

**Validation Fail** → failed
```
validating fail
  → log deploy.failed
  → throw error
```

**Build Fail** → failed
```
building fail
  → log deploy.failed
  → throw error
```

**Health Fail** → rollback → previous_running
```
health_check fail
  → log deploy.rollback
  → start-service (previous version)
  → log deploy.rollback_success
  OR
  → log deploy.failed (if rollback fails)
```

## Test Cases (Exit Criteria)

### Success Path
```
deploy("test-service")
  → created ✓
  → validating ✓
  → building ✓
  → packaging ✓
  → uploading ✓
  → deploying ✓
  → health_check ✓
  → running ✓
```

### Validation Fail
```
deploy("nonexistent")
  → validating ✗
  → failed ✓
```

### Health Check Fail + Rollback
```
deploy with broken health
  → health_check ✗
  → rollback ✓
  → previous_running ✓
```

### Audit Replay
```
# 이벤트 로그 재생 시 동일한 최종 상태 도달
replayed_state == original_state ✓
```

## Implementation Notes

### MVP Simplifications
- Port는 random offset (40200 + rand)
- Health check는 3회 재시도만 (실제 HTTP 호출 X)
- Rollback은 상징적 (실제 이전 버전 복구 X)
- PM2 통합은 dry-run (실제 pm2 커맨드 X)

### Production Considerations
- HTTP health check 구현
- Real PM2 integration
- Database-backed audit trail
- Concurrent deploy prevention (distributed lock)
- Timeout 관리

## Timeline

```
STEP-008 (2-3시간 예상)
  - Core state machine 구현
  - 5가지 불변식 검증
  - Success + failure paths 테스트
  
STEP-009
  - blog-basic template
  
STEP-010
  - E2E: create → deploy → running (5분)
```

## Key Insight

> "STEP-008 완료 시 플랫폼의 최소 운영 루프가 완성됨"
>
> service.create() + deploy() = 자동화된 배포 파이프라인의 완성
