# STEP-017: Prompt Registry (포트 40310)

**목표**: 프롬프트 저장 + 버전 관리 + 조회 API

**기간**: 2-3시간 (설계 + 구현 + E2E)

---

## 1. 데이터 모델

### Prompt 구조

```json
{
  "id": "prompt-1",
  "name": "blog-generator",
  "category": "content",
  "version": 1,
  "content": "You are a blog post generator...",
  "tags": ["blog", "generator"],
  "created_at": "2026-05-25T...",
  "updated_at": "2026-05-25T...",
  "status": "active"
}
```

### Storage (JSONL append-only)

파일: `data/prompts.jsonl`

```
{"id":"prompt-1","name":"blog-generator","version":1,...}
{"id":"prompt-1","name":"blog-generator","version":2,...}  # version update
{"id":"prompt-2","name":"image-generator","version":1,...}
```

### In-Memory State

```lisp
(define PROMPTS (atom {}))  ;; {"prompt-id" {"id" ... "version" ... "content" ...}}
(define PROMPT-LOG (atom []))  ;; 모든 이벤트 기록
```

---

## 2. API 설계

### POST /prompts (프롬프트 생성/업데이트)

**요청**:
```json
{
  "name": "blog-generator",
  "category": "content",
  "content": "You are a blog post generator...",
  "tags": ["blog", "generator"]
}
```

**응답**:
```json
{
  "id": "prompt-1",
  "name": "blog-generator",
  "version": 1,
  "status": "created",
  "created_at": "2026-05-25T..."
}
```

### GET /prompts (모든 프롬프트 조회)

**쿼리**: `?limit=10&offset=0&category=content`

**응답**:
```json
{
  "total": 5,
  "limit": 10,
  "offset": 0,
  "items": [
    {"id": "prompt-1", "name": "blog-generator", "version": 1, ...},
    {"id": "prompt-2", "name": "image-generator", "version": 1, ...}
  ]
}
```

### GET /prompts/:id (특정 프롬프트 조회)

**응답**:
```json
{
  "id": "prompt-1",
  "name": "blog-generator",
  "version": 1,
  "content": "You are a blog post generator...",
  "category": "content",
  "tags": ["blog", "generator"],
  "created_at": "2026-05-25T...",
  "updated_at": "2026-05-25T...",
  "status": "active"
}
```

### GET /prompts/:id/versions (버전 이력)

**응답**:
```json
{
  "id": "prompt-1",
  "versions": [
    {"version": 1, "content": "...", "created_at": "..."},
    {"version": 2, "content": "...", "created_at": "..."}
  ]
}
```

---

## 3. 구현 계획

### 3-1. 파일 구조

```
platform/
├── agents/
│   └── runtime-server.fl (STEP-016)
├── registry/
│   └── prompt-registry.fl (NEW - STEP-017)
└── templates/
    └── blog-basic/
```

### 3-2. 함수 목록 (20-25개)

| 함수 | 역할 | 줄수 |
|------|------|------|
| `get-prompts` | STORE에서 모든 프롬프트 조회 | 5 |
| `put-prompts` | STORE 업데이트 | 3 |
| `create-prompt` | 새 프롬프트 생성 | 20 |
| `get-prompt-by-id` | ID로 프롬프트 조회 | 10 |
| `update-prompt` | 프롬프트 업데이트 (version++) | 20 |
| `get-prompt-versions` | 버전 이력 조회 | 10 |
| `log-prompt-event` | JSONL 로그 기록 | 10 |
| `replay-from-log` | JSONL → STORE 재구성 | 20 |
| `handle-create-prompt` | POST /prompts 핸들러 | 15 |
| `handle-get-prompts` | GET /prompts 핸들러 | 15 |
| `handle-get-prompt` | GET /prompts/:id 핸들러 | 15 |
| `handle-get-versions` | GET /prompts/:id/versions 핸들러 | 15 |
| `handle-health` | GET /health 핸들러 | 10 |

**총 줄수**: ~175줄 (runtime-server와 유사)

---

## 4. STEP-011 참고 (Event Sourcing)

### 기존 패턴 (blog-basic)

```lisp
;; apply-event: 단일 이벤트 → 상태 변환
(defn apply-event [$store $event]
  (let [$type (get $event "event_type")]
    (cond
      [(= $type "post.created") (assoc $store "posts" (assoc (get $store "posts") ...))]
      [(= $type "post.published") ...]
      [true $store])))

;; replay-from-log: JSONL 파일 → 최종 상태
(defn replay-from-log []
  (if (not (file-exists EVENT-LOG-FILE))
    {"posts" {}}
    (let [$lines (str-split (file-read EVENT-LOG-FILE) "\n")
          $events (map json-parse (filter (fn [$l] (not (= $l ""))) $lines))
          $store (reduce apply-event {"posts" {}} $events)]
      $store)))
```

### STEP-017 적용 (Prompt Registry)

```lisp
;; apply-event: 프롬프트 이벤트 처리
(defn apply-event [$store $event]
  (let [$type (get $event "event_type")
        $prompt (get $event "payload")]
    (cond
      [(= $type "prompt.created")
       (assoc $store (get $prompt "id") (assoc $prompt "version" 1))]
      [(= $type "prompt.updated")
       (let [$id (get $prompt "id")
             $old (get $store $id)
             $new-version (+ (or (get $old "version") 0) 1)]
         (assoc $store $id (assoc $prompt "version" $new-version)))]
      [true $store])))

;; replay-from-log: prompts.jsonl → STORE
(defn replay-from-log []
  (let [$file "data/prompts.jsonl"]
    (if (not (file-exists $file))
      {}
      (let [$lines (filter (fn [$l] (not (= $l ""))) (str-split (file-read $file) "\n"))
            $events (map (fn [$l] (json-parse l)) $lines)
            $store (reduce apply-event {} $events)]
        $store))))

;; log-prompt-event: 이벤트 기록 (메모리 + JSONL)
(defn log-prompt-event [$event-type $payload]
  (let [$event {"event_type" $event-type "payload" $payload "timestamp" (now)}]
    (do
      (swap! PROMPT-LOG (fn [$log] (push $log $event)))
      (file-append-line "data/prompts.jsonl" (json-stringify $event)))))
```

---

## 5. E2E 테스트 설계

### CT-1: Create Prompt

```bash
curl -X POST http://localhost:40310/prompts \
  -d '{"name":"blog-gen","category":"content","content":"...","tags":["blog"]}'

# 검증: id 생성됨, version=1, status="created"
```

### CT-2: Create Multiple

```bash
# 3개 프롬프트 생성
for i in 1 2 3; do
  curl -X POST http://localhost:40310/prompts -d "{...}"
done

# 검증: 3개 모두 저장됨
```

### CT-3: Get All Prompts

```bash
curl http://localhost:40310/prompts?limit=10

# 검증: total=3, items[]에 3개 존재
```

### CT-4: Get By ID

```bash
curl http://localhost:40310/prompts/prompt-1

# 검증: id, name, content, version 정확
```

### CT-5: Update Prompt

```bash
curl -X POST http://localhost:40310/prompts/prompt-1 \
  -d '{"content":"Updated content..."}'

# 검증: version=2, updated_at 변경
```

### CT-6: Get Versions

```bash
curl http://localhost:40310/prompts/prompt-1/versions

# 검증: 2개 버전 반환 (v1, v2)
```

---

## 6. 구현 체크리스트

- [ ] `platform/registry/prompt-registry.fl` 생성
- [ ] 데이터 모델 정의
- [ ] Event sourcing 함수 (apply-event, replay-from-log)
- [ ] API 핸들러 5개 (create, get-all, get-by-id, update, versions)
- [ ] JSONL append-only 로깅
- [ ] E2E 테스트 스크립트 (CT-1~6)
- [ ] 포트 40310 할당 확인

---

## 7. 일정

| 단계 | 시간 | 작업 |
|------|------|------|
| **설계** | 15분 | 파일 구조 + 함수 목록 확정 |
| **구현** | 60분 | prompt-registry.fl 작성 |
| **E2E** | 30분 | CT-1~6 테스트 작성 + 실행 |
| **검증** | 15분 | 최종 확인 + Gogs 푸시 |
| **합계** | **2시간** | STEP-017 완료 |

---

## 8. 기존 코드 참고

- **STEP-011** (blog-basic): event sourcing 패턴
  - `apply-event`, `replay-from-log`, `log-event` 함수 참고
  - JSONL 파일 저장 구조

- **STEP-016** (runtime-server): API 구조
  - 핸들러 함수 패턴 (`handle-create-prompt`, `handle-get-prompts`)
  - atom 기반 상태 관리
  - server-post/server-get 라우팅

---

**상태**: 설계 완료 ✅
**다음**: 구현 시작
