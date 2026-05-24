# STEP-016-2: Agent Runtime 개선 계획

**목표**: STEP-016-1의 3가지 문제점 해결
- [x] 응답 형식 수정 (result 필드 반영)
- [x] Task 분해 일반화 (n개 지원)  
- [x] 실제 service.create 연결

---

## 1. 응답 형식 수정 (30분)

### 문제
```json
// STEP-016-1 응답 (잘못됨)
{
  "agent_run_id": "agent-run-1",
  "status": "completed",
  "tasks": [...],
  "result": null  // ← null이 반영됨
}
```

### 해결
handle-agent-run에서 update-agent-run 후 get-agent-run으로 재조회:
```lisp
(do
  (update-agent-run ...)
  (server-json {
    "agent_run_id" $run-id
    "status" "completed"
    "tasks" (get (get-agent-run $run-id) "tasks")
    "result" (get (get-agent-run $run-id) "result")  ; ← 이제 반영됨
  }))
```

---

## 2. Task 분해 일반화 (1시간)

### 문제
```lisp
;; 현재 (하드코딩)
[(= $count 1) ...]
[(= $count 2) ...]
[(= $count 3) ...]
[true []]
```

### 해결
map + range로 동적 생성:
```lisp
(let [$count (or (get $context "count") 1)]
  (map (fn [$i]
    {
      "id" (str "t" ($i + 1))
      "action" "service.create"
      "params" {
        "name" (str "service-" ($i + 1))
        "template" $template
      }
    })
    (range $count)))
```

**예**: (range 5) → [0 1 2 3 4] → 5개 task 자동 생성

---

## 3. 실제 service.create 연결 (1.5시간)

### 문제
```lisp
;; STEP-016-1 (MOCK)
"message" "Service service-1 created (MOCK)"
"port" 40301  ; 하드코딩
```

### 해결
platform/core.fl의 service-create 함수 호출:
```lisp
;; STEP-016-2 (실제)
(do
  (load "../../core.fl")  ; Platform Core 로드
  (let [$result (service-create (get $params "name"))]
    {
      "status" "completed"
      "action" "service.create"
      "result" $result  ; {port: 40301, tenant_id: "...", ...}
    }))
```

---

## 4. 수정 파일

| 파일 | 변경 | 시간 |
|------|------|------|
| `platform/agents/runtime-server.fl` | +50줄 | 1.5h |
| `STEP-016-1-E2E-RUNTIME.sh` | ±0줄 (동일) | - |

---

## 5. E2E 검증

| CT | 수정 후 기대 |
|----|------------|
| CT-1 | ✅ result 필드 반영 (total_tasks=1) |
| CT-2 | ✅ 3개 task 모두 생성 (total_tasks=3) |
| CT-3 | ✅ (이미 PASS) |
| CT-4 | ✅ History 조회 |
| CT-5 | ✅ Error 처리 |
| CT-6 | ✅ Health 체크 |

**목표**: 6/6 PASS (100%)

---

## 6. 일정

- **STEP-016-2-1** (30분): 응답 형식 수정 + CT-1,2 재검증
- **STEP-016-2-2** (1.5시간): service.create 연결 + CT 최종 검증
- **합계**: 2시간

---

**다음**: 코드 수정 시작
