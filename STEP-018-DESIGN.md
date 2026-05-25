# STEP-018: Vector Store (포트 40311)

**목표**: 프롬프트 벡터화 + 유사도 검색

**기간**: 2-3시간 (설계 + 구현 + E2E)

---

## 1. 데이터 모델

### Vector 구조

```json
{
  "prompt_id": "prompt-1",
  "name": "blog-generator",
  "content": "You are a blog post generator...",
  "embedding": [0.12, -0.45, 0.78, ...],  // 수정: int→float 벡터
  "created_at": "2026-05-25T...",
  "dimension": 384
}
```

### Storage

```lisp
(define VECTORS (atom {}))  ;; {"prompt-1" {"embedding" [...] ...}}
(define VECTOR-LOG (atom []))  ;; 이벤트 로그
```

---

## 2. API 설계

### POST /vectors/embed (프롬프트 임베딩)

**요청**:
```json
{
  "prompt_id": "prompt-1",
  "content": "You are a blog post generator..."
}
```

**응답**:
```json
{
  "prompt_id": "prompt-1",
  "status": "embedded",
  "dimension": 384,
  "embedding_created_at": "2026-05-25T..."
}
```

### POST /vectors/search (유사도 검색)

**요청**:
```json
{
  "query": "blog generator tips",
  "limit": 5,
  "threshold": 0.7
}
```

**응답**:
```json
{
  "query": "blog generator tips",
  "results": [
    {
      "prompt_id": "prompt-1",
      "name": "blog-generator",
      "similarity": 0.92,
      "rank": 1
    },
    {
      "prompt_id": "prompt-2",
      "name": "prompt-2",
      "similarity": 0.65,
      "rank": 2
    }
  ],
  "total": 2
}
```

### GET /vectors/:id (벡터 상세)

**응답**:
```json
{
  "prompt_id": "prompt-1",
  "name": "blog-generator",
  "dimension": 384,
  "embedding_length": 384,
  "created_at": "2026-05-25T..."
}
```

### GET /vectors (벡터 목록)

**응답**:
```json
{
  "total": 3,
  "vectors": [
    {"prompt_id": "prompt-1", "dimension": 384},
    {"prompt_id": "prompt-2", "dimension": 384},
    {"prompt_id": "prompt-3", "dimension": 384}
  ]
}
```

### GET /health (헬스 체크)

---

## 3. 임베딩 구현

### Simple Embedding (자체 구현)

```lisp
;; 간단한 hash 기반 embedding
(defn simple-embed [$text]
  "Generate 384-dim vector from text (hash-based)"
  (let [$chars (str-split $text "")
        $hashes (map (fn [$c] (mod (hash $c) 1000)) $chars)
        $padded (take 384 (push $hashes (range 384)))]
    $padded))

;; Hash function (FreeLang에 내장된 hash 사용)
;; OR: 문자 ASCII 코드 기반 간단한 hash
(defn simple-hash [$char]
  "Convert char to hash value"
  (let [$code (int-code $char)]
    (mod $code 1000)))
```

### OR: 외부 임베딩 (curl + API)

```lisp
;; 옵션: 외부 API 호출 (예: OpenAI, Hugging Face)
(defn embed-via-api [$text]
  "Call external embedding API"
  (let [$response (http-post "https://api.openai.com/v1/embeddings" ...)]
    (get $response "embedding")))
```

---

## 4. 유사도 계산

### Cosine Similarity

```lisp
(defn dot-product [$v1 $v2]
  "Calculate dot product of two vectors"
  (reduce (fn [$acc $pair]
    (let [$a (get $pair 0)
          $b (get $pair 1)]
      (+ $acc (* $a $b))))
    0
    (map (fn [$i] [(get $v1 $i) (get $v2 $i)]) (range (length $v1)))))

(defn magnitude [$v]
  "Calculate vector magnitude (L2 norm)"
  (let [$sum (reduce (fn [$acc $x] (+ $acc (* $x $x))) 0 $v)]
    (sqrt $sum)))

(defn cosine-similarity [$v1 $v2]
  "Calculate cosine similarity between two vectors"
  (let [$dot (dot-product $v1 $v2)
        $mag1 (magnitude $v1)
        $mag2 (magnitude $v2)
        $denominator (* $mag1 $mag2)]
    (if (= $denominator 0)
      0
      (/ $dot $denominator))))
```

---

## 5. 구현 계획

### 함수 목록 (15-20개)

| 함수 | 역할 | 줄수 |
|------|------|------|
| `simple-embed` | 텍스트 → 벡터 변환 | 10 |
| `dot-product` | 두 벡터의 내적 | 10 |
| `magnitude` | 벡터 크기 계산 | 8 |
| `cosine-similarity` | 유사도 계산 | 10 |
| `embed-prompt` | 프롬프트 임베딩 | 15 |
| `search-similar` | 유사 프롬프트 검색 | 20 |
| `get-vector-by-id` | ID로 벡터 조회 | 8 |
| `list-vectors` | 벡터 목록 | 10 |
| `handle-embed` | POST /vectors/embed | 15 |
| `handle-search` | POST /vectors/search | 15 |
| `handle-get-vector` | GET /vectors/:id | 12 |
| `handle-list-vectors` | GET /vectors | 12 |
| `handle-health` | GET /health | 8 |

**총 줄수**: ~160줄

---

## 6. E2E 테스트 설계

### CT-1: Embed Prompt

```bash
curl -X POST http://localhost:40311/vectors/embed \
  -d '{"prompt_id":"prompt-1","content":"blog generator"}'

# 검증: status="embedded", dimension=384
```

### CT-2: Get Vector

```bash
curl http://localhost:40311/vectors/prompt-1

# 검증: prompt_id, dimension, embedding_length
```

### CT-3: List Vectors

```bash
curl http://localhost:40311/vectors

# 검증: total=1, vectors[]에 1개
```

### CT-4: Search (유사도)

```bash
curl -X POST http://localhost:40311/vectors/search \
  -d '{"query":"blog","limit":5,"threshold":0.5}'

# 검증: results[]에 유사 프롬프트, similarity 값
```

### CT-5: Multiple Embeds

```bash
# 3개 프롬프트 임베딩
for i in 1 2 3; do
  curl -X POST http://localhost:40311/vectors/embed \
    -d "{\"prompt_id\":\"prompt-$i\",\"content\":\"content $i\"}"
done

# 검증: total=3
```

### CT-6: Similarity Ranking

```bash
curl -X POST http://localhost:40311/vectors/search \
  -d '{"query":"generator","limit":10}'

# 검증: results[].similarity가 내림차순, rank 1/2/3...
```

---

## 7. 구현 체크리스트

- [ ] `simple-embed` 함수 (텍스트 → 벡터)
- [ ] `cosine-similarity` 함수 (유사도 계산)
- [ ] `embed-prompt` 함수 (저장소에 저장)
- [ ] `search-similar` 함수 (유사도 검색)
- [ ] 6개 핸들러 (embed, search, get, list, health, ...)
- [ ] 5개 라우트 (POST/GET /vectors, POST /search, GET /health)
- [ ] VECTORS/VECTOR-LOG 원자 (상태 관리)
- [ ] 6개 Critical Tests (CT-1~6)

---

## 8. 기술 결정

### Embedding 방식

| 옵션 | 장점 | 단점 |
|------|------|------|
| **Simple Hash** | 자체 구현, 빠름 | 정확도 낮음 |
| **외부 API** | 정확도 높음 | 네트워크, 비용 |

**선택**: Simple Hash (MVP, 빠른 구현)

### 유사도 기준

| 방식 | 계산 | 속도 |
|------|------|------|
| **Cosine** | (A·B)/(‖A‖‖B‖) | O(n) |
| **Euclidean** | √(Σ(A-B)²) | O(n) |

**선택**: Cosine (기본 표준)

### 저장소

| 옵션 | 영속성 | 용량 |
|------|--------|------|
| **In-memory** | 없음 | 제한 없음 |
| **JSONL** | 있음 | 확장 가능 |

**선택**: In-memory (MVP) → STEP-018-2에서 JSONL 추가

---

## 9. 일정

| 단계 | 시간 | 작업 |
|------|------|------|
| **설계** | 15분 | 이 문서 |
| **구현** | 60분 | vector-store.fl 작성 |
| **E2E** | 30분 | CT-1~6 테스트 |
| **검증** | 15분 | 최종 확인 |
| **합계** | **2시간** | |

---

## 10. 다음 단계 (STEP-018-2)

### JSONL Persistence

- `vector-events.jsonl` 저장
- `replay-from-log` 구현 (STEP-017-2 패턴)
- 재시작 후 벡터 유지

### 성능 최적화

- 임베딩 캐싱
- 유사도 검색 인덱싱
- 배치 임베딩

---

**상태**: 설계 완료 ✅  
**다음**: 구현 시작

