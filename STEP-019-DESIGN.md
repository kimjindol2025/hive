# STEP-019: Model Registry (포트 40313)

**목표**: LLM 메타데이터 저장 + 최적 모델 라우팅

**기간**: 2시간 (설계 + 구현 + E2E)

---

## 1. 데이터 모델

### Model 구조

```json
{
  "id": "model-1",
  "name": "claude-haiku-4-5",
  "provider": "anthropic",
  "cost_per_1k_input": 0.00025,
  "cost_per_1k_output": 0.00125,
  "max_tokens": 200000,
  "latency_ms": 150,
  "status": "active",
  "tags": ["fast", "cheap"],
  "created_at": 1234567890
}
```

### Storage

```lisp
(define MODELS (atom {}))      ;; {"model-1" {...} ...}
(define MODEL-LOG (atom []))   ;; 이벤트 로그
(define EVENT-LOG-FILE "...")  ;; models.jsonl
```

---

## 2. API 설계

### POST /models (모델 등록)

**요청**:
```json
{
  "name": "claude-haiku-4-5",
  "provider": "anthropic",
  "cost_per_1k_input": 0.00025,
  "cost_per_1k_output": 0.00125,
  "max_tokens": 200000,
  "latency_ms": 150,
  "tags": ["fast", "cheap"]
}
```

**응답**:
```json
{
  "id": "model-1",
  "status": "created",
  "created_at": 1234567890
}
```

### POST /models/:id (모델 업데이트)

**요청**:
```json
{
  "status": "inactive"
}
```

**응답**:
```json
{
  "id": "model-1",
  "status": "updated"
}
```

### GET /models (모델 목록)

**응답**:
```json
{
  "total": 3,
  "models": [
    {"id": "m1", "name": "claude-haiku-4-5", "status": "active"},
    {"id": "m2", "name": "claude-sonnet-4-6", "status": "active"}
  ]
}
```

### GET /models/:id (모델 상세)

**응답**:
```json
{
  "id": "model-1",
  "name": "claude-haiku-4-5",
  "provider": "anthropic",
  "cost_per_1k_input": 0.00025,
  "cost_per_1k_output": 0.00125,
  "max_tokens": 200000,
  "latency_ms": 150,
  "status": "active",
  "tags": ["fast", "cheap"],
  "created_at": 1234567890
}
```

### POST /models/route (최적 모델 선택)

**요청**:
```json
{
  "priority": "speed",
  "max_cost": 0.001
}
```

**응답** (speed 기준 선택):
```json
{
  "id": "model-1",
  "name": "claude-haiku-4-5",
  "latency_ms": 150
}
```

### GET /health (헬스 체크)

---

## 3. 핵심 함수

| 함수 | 역할 | 줄수 |
|------|------|------|
| `register-model` | 모델 등록 | 10 |
| `update-model` | 모델 업데이트 | 12 |
| `get-model-by-id` | ID로 조회 | 8 |
| `list-models` | 모델 목록 | 12 |
| `route-model` | 최적 모델 선택 | 15 |
| `handle-register-model` | POST /models | 15 |
| `handle-update-model` | POST /models/:id | 12 |
| `handle-list-models` | GET /models | 12 |
| `handle-get-model` | GET /models/:id | 12 |
| `handle-route-model` | POST /models/route | 15 |
| `handle-health` | GET /health | 8 |

**총 줄수**: ~185줄

---

## 4. route-model 알고리즘

```lisp
(defn route-model [$requirements]
  (let [$priority (or (get $requirements "priority") "balanced")]
    (let [$max-cost (or (get $requirements "max_cost") 999)]
      (let [$models (obj-values (get-models))]
        (let [$active (filter (fn [$m] (= (get $m "status") "active")) $models)]
          (let [$affordable (filter (fn [$m] (<= (get $m "cost_per_1k_input") $max-cost)) $active)]
            (cond
              [(= $priority "speed")
               (reduce (fn [$a $b]
                 (if (< (get $a "latency_ms") (get $b "latency_ms")) $a $b))
                 (first $affordable)
                 $affordable)]
              [(= $priority "cost")
               (reduce (fn [$a $b]
                 (if (< (get $a "cost_per_1k_input") (get $b "cost_per_1k_input")) $a $b))
                 (first $affordable)
                 $affordable)]
              [true (first $affordable)])))))))
```

---

## 5. E2E 테스트 (CT-1~6)

| CT | 검증 | Expected |
|----|------|----------|
| CT-1 | 모델 등록 | id, status="created" |
| CT-2 | 다중 등록 3개 | total=3 |
| CT-3 | 목록 조회 | models[] 배열 |
| CT-4 | ID 조회 | name 일치 |
| CT-5 | 라우팅 (speed/cost) | 최적 모델 반환 |
| CT-6 | 상태 업데이트 | status="updated" |

---

## 6. 구현 체크리스트

- [ ] register-model 함수
- [ ] route-model 함수 (speed/cost/balanced)
- [ ] 5개 핸들러
- [ ] 5개 라우트
- [ ] MODELS/MODEL-LOG 원자
- [ ] JSONL persistence (optional)
- [ ] E2E 테스트 6개

---

## 7. 기술 결정

### 라우팅 전략

| 방식 | 선택 기준 | 장점 |
|------|---------|------|
| **speed** | latency_ms 최소 | 빠른 응답 |
| **cost** | cost_per_1k 최소 | 저렴한 API |
| **balanced** | 첫 번째 활성 모델 | 단순 라운드로빈 |

### 저장소

| 옵션 | 선택 |
|------|------|
| In-memory | ✅ (MVP) |
| JSONL | ⏳ (STEP-019-2) |

---

## 8. 일정

| 단계 | 시간 | 작업 |
|------|------|------|
| **설계** | 15분 | 이 문서 |
| **구현** | 90분 | model-registry.fl |
| **E2E** | 30분 | CT-1~6 테스트 |
| **검증** | 5분 | freelang-lint |
| **합계** | **2시간 20분** | |

---

**상태**: 설계 완료 ✅  
**다음**: 구현 시작
