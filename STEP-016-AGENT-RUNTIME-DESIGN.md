# STEP-016: Agent Runtime Design

**목표**: Claude(또는 다른 AI) 에이전트가 작업을 자율적으로 실행할 수 있는 런타임 환경

**핵심**: Hive Platform 위에서 에이전트가 프롬프트를 받아 → 자동 실행 → 결과 반환

---

## 1. Agent Runtime이란?

### 개념
```
User/Planner
    ↓
Agent Prompt (지시사항)
    ↓
[Agent Runtime] ← STEP-016
    ├─ Prompt Validation
    ├─ Task Decomposition
    ├─ Execution Context
    ├─ Tool Invocation (service.create, service.deploy, etc)
    ├─ Error Handling
    └─ Result Aggregation
    ↓
Completion Report + State Change
```

### 목적 (3가지)
1. **Autonomy**: 인간 개입 없이 에이전트가 일련의 작업 수행
2. **Repeatability**: 같은 프롬프트 → 같은 결과 (결정론적)
3. **Traceability**: 에이전트의 모든 행동 기록 (감사 가능)

---

## 2. 아키텍처 (4계층)

### L1: Prompt Layer (언어)
```lisp
{
  "id": "agent-run-001",
  "type": "service_creation",
  "prompt": "Create 3 blog services (blog-001, blog-002, blog-003)",
  "context": {
    "template": "blog-basic",
    "ports": [40301, 40302, 40303],
    "owner": "admin@example.com"
  },
  "constraints": {
    "max_concurrent": 3,
    "timeout_sec": 300,
    "rollback_on_failure": true
  }
}
```

### L2: Decomposition Layer (계획)
```
Agent Runtime이 프롬프트를 읽고:
1. Task 분석: "3개 서비스 생성" → 3개 원자적 작업
2. Dependencies: blog-001 완료 후 blog-002 시작 (순차)
3. Parallelization: 가능하면 병렬 실행 (없음)

Result:
[
  { id: "t1", action: "service.create", params: {...} },
  { id: "t2", action: "service.create", params: {...} },
  { id: "t3", action: "service.create", params: {...} }
]
```

### L3: Execution Layer (실행)
```
각 Task 순차 실행:
T1: service.create("blog-001") → port 40301 할당 → 상태 저장
T2: service.create("blog-002") → port 40302 할당 → 상태 저장
T3: service.create("blog-003") → port 40303 할당 → 상태 저장

각 단계 결과는 event log에 기록 (재시작 시 replay 가능)
```

### L4: Observation Layer (관찰)
```
Execution 중:
- Metrics: CPU, Memory, Disk per service
- Events: Task start/complete/fail
- Logs: Execution trace (stdout/stderr)
- Alerts: 임계값 초과 시 에이전트 개입

Example:
{
  "agent_run_id": "agent-run-001",
  "status": "in_progress",
  "completed_tasks": 2,
  "total_tasks": 3,
  "current_task": "t3 (service.create blog-003)",
  "elapsed_sec": 45,
  "metrics": {
    "cpu_usage": 42.3,
    "memory_mb": 256,
    "disk_gb": 5.2
  }
}
```

---

## 3. Runtime Server (포트 40300)

### 역할
- Agent Prompt 수신 → 검증 → 실행 → 보고

### API Specification

#### POST /api/agents/run
**요청**
```json
{
  "type": "service_creation|service_deployment|monitoring",
  "prompt": "Create 3 blog services",
  "context": {
    "template": "blog-basic",
    "owner": "admin@example.com"
  },
  "constraints": {
    "max_concurrent": 3,
    "timeout_sec": 300,
    "rollback_on_failure": true
  }
}
```

**응답**
```json
{
  "agent_run_id": "agent-run-001",
  "status": "accepted|in_progress|completed|failed",
  "queued_at": "2026-05-25T10:00:00Z",
  "started_at": "2026-05-25T10:00:05Z",
  "completed_at": null,
  "tasks": [
    {
      "id": "t1",
      "action": "service.create",
      "status": "completed",
      "result": { "tenant_id": "blog-001", "port": 40301 }
    }
  ]
}
```

#### GET /api/agents/run/:agent_run_id
**목적**: 진행 중인 에이전트 실행 상태 조회

**응답**: 위와 동일 (status는 최신 상태)

#### GET /api/agents/history
**목적**: 과거 에이전트 실행 히스토리 (페이지네이션)

**쿼리**: `?limit=50&offset=0&status=completed`

---

## 4. Task Executor (내부 컴포넌트)

### 목적
각 Task를 실제로 실행하는 엔진. 

### 구현 패턴
```lisp
(defn execute-task [$task-def]
  (let [$action (get $task-def "action")
        $params (get $task-def "params")]
    (try
      (case $action
        ("service.create" (service-create (get $params "name")))
        ("service.deploy" (deploy-run (get $params "tenant_id")))
        ("service.status" (health-check (get $params "tenant_id")))
        (throw (str "Unknown action: " $action)))
      (catch [$error]
        (do
          (log-event "task_failed" {"task_id" (get $task-def "id") "error" $error})
          (if (get $task-def "rollback_on_failure")
            (rollback-task $task-def)
            nil)
          (throw $error))))))
```

### Error Handling
```
Success Path:
  Task 실행 → 결과 저장 → Event 기록 ✅

Failure Path:
  Task 실행 실패 → Rollback 트리거 → 이전 상태 복구 ✅

Partial Failure (T1 OK, T2 Fail, T3 미실행):
  rollback_on_failure=true → T1 Rollback
  rollback_on_failure=false → T3 스킵 또는 계속 (정책)
```

---

## 5. State Management (Event Sourcing)

### 상태 저장
```
Agent Run State: ./agents/{agent_run_id}/state.jsonl
```

**각 라인**:
```json
{"timestamp":"2026-05-25T10:00:05Z","event":"task_started","task_id":"t1","action":"service.create"}
{"timestamp":"2026-05-25T10:00:15Z","event":"task_completed","task_id":"t1","result":{"port":40301}}
{"timestamp":"2026-05-25T10:00:20Z","event":"task_started","task_id":"t2","action":"service.create"}
```

### Replay 시나리오
```
충돌 발생 → Agent Runtime 재시작 → 기존 agent_run_id 로드 → 이벤트 파일 재생 → 마지막 완료 지점부터 계속 실행
```

---

## 6. 6 Critical Tests

| CT | 이름 | 검증 |
|----|------|------|
| CT-1 | basic_prompt | "Create blog service" 프롬프트 → service 생성 확인 |
| CT-2 | batch_creation | "Create 3 services" → 3개 모두 생성 |
| CT-3 | task_ordering | Dependency 있는 작업 올바른 순서 실행 |
| CT-4 | error_handling | Task 실패 → 정확한 에러 반환 |
| CT-5 | rollback | 중간 실패 시 이전 상태 복구 |
| CT-6 | replay_recovery | 런타임 재시작 → 진행 상황 복구 |

**성공 기준**: 6/6 PASS (100%)

---

## 7. 구현 로드맵

### STEP-016-1 (2시간)
- Runtime Server 기본 구조 (포트 40300)
- POST /api/agents/run 엔드포인트
- 단순 프롬프트 파싱

### STEP-016-2 (2시간)
- Task Decomposition 로직
- 순차/병렬 실행 구분

### STEP-016-3 (2시간)
- Event Sourcing (상태 저장/복구)
- Error Handling + Rollback

### STEP-016-4 (2시간)
- CT-1~6 E2E 테스트
- 성능 최적화

**전체**: 8시간 (1일)

---

## 8. 설계 결정

### Q1: 동기 vs 비동기?
**선택**: 동기 (순차 실행)
- 이유: 상태 관리 단순, 결정론적, Foundation Layer와 일관성
- 향후: WebSocket (STEP-020+)으로 비동기 알림

### Q2: 에이전트 종류?
**지원**: 3가지
- Service Operator (STEP-016): 서비스 생성/배포/모니터링
- Analytics Agent (향후): 데이터 분석
- Code Generator (향후): 코드 자동 생성

### Q3: Prompt 형식?
**선택**: JSON (구조화)
- 이유: 파싱 간단, Validation 자동화 가능
- 예제: AION (포트 40033)과 유사 구조

---

## 9. 의존성 + 재사용

| 모듈 | 의존 | 상태 |
|------|------|------|
| service.create() | core.fl | ✅ Foundation Complete |
| deploy-run() | deploy.fl | ✅ Foundation Complete |
| health-check() | health.fl | ✅ Foundation Complete |
| event logging | STEP-011 | ✅ Persistence Layer |
| port allocation | core.fl | ✅ Foundation Complete |

**새로운 모듈**: runtime-executor.fl, runtime-server.fl (~250줄)

---

## 10. 평가 기준

| 항목 | 점수 | 근거 |
|------|------|------|
| 설계 명확성 | 8.5/10 | 4계층 아키텍처 명확, 근데 Decomposition 복잡도 미정 |
| 재사용성 | 9/10 | Foundation Layer 완벽 활용 |
| 테스트 가능 | 9.5/10 | E2E 테스트 명확 |
| 운영성 | 8/10 | Event Log로 재현 가능, 근데 대규모 배치는 미제 |

**설계 신뢰도**: 8.5/10

---

**상태**: 설계 완료, 구현 준비 ✅  
**다음**: STEP-016-1 기본 구조 구현 (포트 40300, Runtime Server)
