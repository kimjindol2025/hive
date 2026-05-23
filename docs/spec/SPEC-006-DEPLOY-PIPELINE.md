# 🚀 SPEC-006: Deploy Pipeline

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: Spec Only  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23

---

## 📋 규범 강도 (Normativity)

- **MUST**: 필수 구현 (v1.0 Release의 핵심 요구사항)
- **SHOULD**: 권장 구현 (Alpha에서는 선택, v1.0에는 포함)
- **MAY**: 선택 기능 (구현 여부는 플랫폼 판단)
- **FUTURE**: 미래 계획 (v1.1 이후)

---

# 01. Deploy State Machine (상태 머신)

## Normal Flow (정상 배포 경로)

```
IDLE
  ↓ deploy() 호출
[VALIDATING]  ← MUST-1 (Syntax), MUST-2 (Security)
  ↓ 검증 통과 (5초)
[TESTING]     ← SHOULD-1 (Integration Tests)
  ↓ 테스트 통과 또는 스킵 (10초)
[PACKAGING]   ← SHOULD-2 (Build Artifact)
  ↓ 패키징 완료 (3초)
[DEPLOYING]   ← MUST-3 (Package), MUST-4 (Start)
  ↓ 런타임 시작 (15초)
[HEALTHCHECK] ← MUST-5 (Health Verify)
  ↓ 헬스 체크 통과 (5초)
[ACTIVE]      (트래픽 처리 중)
```

**예상 소요 시간**: 38초 (모든 단계 실행시), 30초 (MUST만)

---

## Failure Flow (실패 시 롤백)

```
[DEPLOYING]
  ↓ 실패
[FAILED]
  ↓ Rollback 시작
[ROLLBACK_IN_PROGRESS]
  ↓ 이전 버전 복구 (10초)
[PREVIOUS_ACTIVE]  (이전 버전 실행)
```

---

# 02. Deploy Inputs (배포 입력값)

배포 시 플랫폼이 요구하는 입력:

```fl
{
  "source"     ;; 소스 파일 경로 (예: "app/server.fl")
  "version"    ;; 버전 (Semantic: X.Y.Z)
  "manifest"   ;; 서비스 메타데이터
  "config"     ;; 배포 설정 (타임아웃, 재시도 등)
  "assets"     ;; 정적 자산 경로들
}
```

---

# 03. Deploy Outputs (배포 출력값)

배포 완료 후 플랫폼이 반환하는 값:

```fl
{
  "status"      ;; "active" | "failed" | "rollback"
  "release"     ;; Release ID (UUID, 실패 시 nil)
  "version"     ;; 배포된 버전
  "url"         ;; 서비스 접근 URL
  "port"        ;; 할당된 포트 번호
  "health"      ;; "healthy" | "degraded" | nil
  "timestamp"   ;; ISO 8601 타임스탬프
  "logs"        ;; 배포 로그 또는 에러 메시지
}
```

---

# 04. MUST Requirements (필수 요구사항)

## MUST-1: Syntax Validation (문법 검사)

```
확인 항목:
  ✓ FreeLang 소스 문법 유효?
  ✓ 모든 괄호 닫혔나?
  ✓ 예약어 오용 없나?
  ✓ 타입 검사 통과?

실패 시 동작:
  → 상태 = FAILED
  → Rollback = 자동 (이전 버전 유지)
  → 배포 중단
```

---

## MUST-2: Security Validation (보안 검사)

```
확인 항목:
  ✓ 환경변수 암호화?
  ✓ 시크릿이 .env에 있나? (소스에 노출 없나?)
  ✓ Tenant 격리 규칙 위반?
  ✓ 권한 검증 통과?

실패 시 동작:
  → 상태 = FAILED
  → Rollback = 자동
  → 배포 중단
```

---

## MUST-3: Package Build (빌드)

```
동작:
  1. 소스 코드 L2 컴파일
  2. 최적화 (인라인, 상수 전개)
  3. 바이너리 생성 (app.bin)
  4. 메타데이터 저장 (app.meta)

산출물:
  • app.bin (실행 가능)
  • app.meta (메타정보)
  • app.debug (디버그 심볼)

실패 시: FAILED → Rollback
```

---

## MUST-4: Runtime Start (실행)

```
동작:
  1. PM2에서 프로세스 포크
  2. 사용자 전환 (hive_TENANT_ID)
  3. cgroup 적용 (메모리 256MB)
  4. 포트 바인딩 (40101~43000 범위)
  5. 환경변수 로드

실패 조건:
  ✗ 포트 바인드 실패
  ✗ 프로세스 즉시 크래시 (5초 내)
  ✗ 메모리 초과 (256MB)

실패 시: FAILED → Rollback
```

---

## MUST-5: Health Verification (헬스 체크)

```
요청: GET /health (5초 이내)

응답:
{
  "status": "healthy"
  "uptime": 2.34
  "database": "connected"
  "storage": "accessible"
}

체크 사항:
  ✓ HTTP 200 OK?
  ✓ 응답 시간 < 1초?
  ✓ 데이터베이스 접근 가능?
  ✓ 저장소 접근 가능?

재시도:
  • 최대 5회
  • 1초 간격
  • 모두 실패 → FAILED → Rollback
```

---

# 05. SHOULD Recommendations (권장 사항)

## SHOULD-1: Integration Tests (통합 테스트)

```
설명:
  • Alpha: 선택적
  • v1.0: 필수 포함

테스트 범위:
  • API 엔드포인트
  • 데이터베이스 연동
  • 외부 서비스 호출

실패 시: 경고만 (배포는 계속)
```

---

## SHOULD-2: Artifact Backup (아티팩트 저장)

```
설명:
  • 배포 이력 저장
  • 빠른 Rollback 지원

저장 항목:
  • app.bin (이전 버전)
  • 메타데이터
  • 설정 파일

보관 기간: 30일
```

---

## SHOULD-3: Monitoring Start (모니터링)

```
설명:
  • 메트릭 수집 시작
  • 알림 규칙 활성화

수집 항목:
  • CPU 사용률
  • 메모리 사용률
  • 요청 처리 시간
  • 에러율
```

---

# 06. FUTURE Plans (미래 계획)

## FUTURE-1: Canary Release

```
설명:
  단계적 배포 (무중단)
  
진행 방식:
  1. 10% 트래픽 → 신 버전
  2. 50% 트래픽 → 신 버전
  3. 100% 트래픽 → 신 버전
  
메트릭 기반 결정
```

---

## FUTURE-2: Blue-Green Deploy

```
설명:
  두 개 환경 동시 실행
  
메커니즘:
  • Blue (현재) ← 트래픽
  • Green (신) ← 준비
  • 스위칭 (즉시)
```

---

## FUTURE-3: Multi-Region Deploy

```
설명:
  여러 지역에 동시 배포
  
지역:
  • Asia (기본)
  • Europe (선택)
  • Americas (선택)
```

---

# 07. Failure Rules (실패 처리 규칙)

## Validation Failure (검증 실패)

```
발생 시점: VALIDATING 단계

자동 조치:
  1. 배포 즉시 중단
  2. 상태 = FAILED
  3. 이전 버전 유지 (Rollback 불필요)
  
원인 예시:
  • SYNTAX_ERROR
  • SECURITY_VIOLATION
  • DEPENDENCY_MISSING
```

---

## Runtime Failure (런타임 실패)

```
발생 시점: DEPLOYING, HEALTHCHECK

자동 조치:
  1. 상태 = FAILED
  2. Rollback 시작
  3. 이전 버전 복구
  4. 헬스 체크 재실행

원인 예시:
  • PORT_BIND_FAILED
  • PROCESS_CRASH
  • HEALTHCHECK_TIMEOUT
  • OOM_KILLED
```

---

## Rollback Procedure (롤백 절차)

```
단계:
  1. 현재 프로세스 중지
     └─ PM2 stop (30초 타임아웃)
  
  2. 이전 버전 복구
     └─ 바이너리 로드
     └─ 환경변수 복원
  
  3. 프로세스 시작
     └─ PM2 start (이전 버전)
  
  4. 검증
     └─ 헬스 체크 재실행
  
시간: ~10초

성공: PREVIOUS_ACTIVE (이전 버전 실행)
실패: FAILED (수동 개입 필요)
```

---

# 08. Deploy Guarantees (배포 보장사항)

```
보장 1️⃣ Atomicity (원자성)
  ✓ 배포 성공 = ACTIVE 상태 (완전)
  ✓ 배포 실패 = 이전 버전 유지 (완전)
  ✗ 중간 상태 없음

보장 2️⃣ Idempotency (멱등성)
  ✓ 같은 코드 두 번 배포 = 같은 결과
  ✓ 버전 재배포 가능 (덮어쓰기)

보장 3️⃣ Observability (관찰성)
  ✓ 배포 시작 ~ 완료까지 로깅
  ✓ 각 단계 진행 상황 추적
  ✓ 실패 시 상세 에러 메시지

보장 4️⃣ Isolation (격리)
  ✓ 배포 중에도 이전 버전 서비스
  ✓ 트래픽 흐름 영향 없음
```

---

**상태**: ✅ Approved  
**담당**: Deployment Architect  

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 — 상태 머신 + Inputs/Outputs + MUST/SHOULD/FUTURE |

