# STEP-020: Cost Tracking (포트 40314)

**목표**: 토큰 사용량 기록 + 자동 비용 계산

**기간**: 2시간

---

## 1. 데이터 모델

### Usage Record

```json
{
  "id": "usage-1",
  "session_id": "sess-abc",
  "model_id": "model-1",
  "model_name": "claude-haiku-4-5",
  "input_tokens": 1500,
  "output_tokens": 300,
  "cost_per_1k_input": 0.00025,
  "cost_per_1k_output": 0.00125,
  "cost_usd": 0.000750,
  "timestamp": 1234567890
}
```

### Storage

```lisp
(define COSTS (atom {}))       ;; {"usage-1" {...} ...}
(define COST-LOG (atom []))    ;; 이벤트 로그
```

---

## 2. API 설계

### POST /costs/record (사용량 기록)

**요청**:
```json
{
  "session_id": "sess-abc",
  "model_id": "model-1",
  "model_name": "claude-haiku-4-5",
  "input_tokens": 1500,
  "output_tokens": 300,
  "cost_per_1k_input": 0.00025,
  "cost_per_1k_output": 0.00125
}
```

**응답**:
```json
{
  "id": "usage-1",
  "cost_usd": 0.000750
}
```

### GET /costs (전체 이력)

**응답**:
```json
{
  "total": 5,
  "costs": [
    {"id": "u1", "session_id": "s1", "cost_usd": 0.001},
    {"id": "u2", "session_id": "s2", "cost_usd": 0.002}
  ]
}
```

### GET /costs/summary (비용 요약)

**응답**:
```json
{
  "total_cost": 0.015,
  "total_tokens_in": 50000,
  "total_tokens_out": 10000,
  "record_count": 5
}
```

### GET /costs/session/:id (세션별 비용)

**응답**:
```json
{
  "session_id": "sess-abc",
  "total_cost": 0.005,
  "usage_records": [
    {"id": "u1", "model_name": "claude-haiku-4-5", "cost_usd": 0.0025}
  ]
}
```

### POST /costs/budget (예산 설정)

**요청**:
```json
{
  "monthly_budget_usd": 100.0
}
```

**응답**:
```json
{
  "budget_usd": 100.0,
  "current_spend": 0.015,
  "remaining": 99.985
}
```

### GET /health (헬스 체크)

---

## 3. 핵심 함수

| 함수 | 역할 |
|------|------|
| `calculate-cost` | 토큰 수 → USD 계산 |
| `record-usage` | 사용량 기록 |
| `get-usage-by-id` | ID로 조회 |
| `list-all-costs` | 전체 이력 |
| `summarize-costs` | 비용 요약 |
| `get-session-costs` | 세션별 비용 |
| `set-budget` | 예산 설정 |
| `check-budget` | 예산 초과 여부 |
| 8개 핸들러 함수 |

**총 줄수**: ~185줄

---

## 4. 계산 로직

```lisp
(defn calculate-cost [$input-tokens $output-tokens $cost-in $cost-out]
  "Calculate total cost"
  (let [$in-cost (* (/ $input-tokens 1000) $cost-in)]
    (let [$out-cost (* (/ $output-tokens 1000) $cost-out)]
      (+ $in-cost $out-cost))))
```

---

## 5. E2E 테스트 (CT-1~6)

| CT | 검증 |
|----|------|
| CT-1 | 사용량 기록 → cost_usd 자동 계산 |
| CT-2 | 다중 기록 3개 → total=3 |
| CT-3 | 이력 조회 → costs[] |
| CT-4 | 비용 요약 → total_cost, record_count |
| CT-5 | 세션별 비용 → session_id 필터 |
| CT-6 | 예산 초과 감지 → over_budget=true |

---

**상태**: 설계 완료 ✅  
**다음**: 구현 시작
