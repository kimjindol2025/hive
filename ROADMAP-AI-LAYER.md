# Hive Platform: AI Layer Roadmap (STEP-016~025)

**상태**: Foundation Layer ✅ 100% 완료 (2026-05-24) | AI Layer 설계 완료 | Phase 1 시작 예정 (2026-05-31)

**비전**: Hive = AI × Human 협업 플랫폼. Foundation Layer (앱 OS) + AI Layer (모델/에이전트 런타임) 통합으로 Claude가 5분 안에 서비스 개발+배포 가능

---

## 📊 2-Layer 아키텍처

```
┌─────────────────────────────────────────────────────────┐
│           AI LAYER (STEP-016~025)                        │
│  Agent Runtime · Prompt Registry · Vector Store          │
│  Model Registry · Cost Tracking · Fine-tuning            │
├─────────────────────────────────────────────────────────┤
│         FOUNDATION LAYER (STEP-007~015) ✅               │
│  Service Create · Deploy · PM2 · Health · Monitoring     │
│  Boilerplate · Templates · E2E Scripts                   │
└─────────────────────────────────────────────────────────┘
```

---

## ✅ Foundation Layer (STEP-007~015) — 완성 상태

| STEP | 기능 | 상태 | 신뢰도 | 참고 |
|------|------|------|--------|------|
| **007** | Service Create | ✅ | 9.5/10 | service.create() 함수 |
| **008** | Port Allocation | ✅ | 10/10 | port.allocate() 함수 |
| **009** | PM2 Integration | ✅ | 9/10 | Mini E2E 완료 |
| **010** | Deploy Engine | ✅ | 9/10 | 5-stage + rollback |
| **010A** | Deploy Dashboard | ✅ | 9/10 | 포트 40255 |
| **011** | Health Check | ✅ | 10/10 | 9개 isolation 테스트 PASS |
| **012** | Monitoring | ✅ | 9.5/10 | 메트릭 + 경고 |
| **013** | Boilerplate Generator | ✅ | 9/10 | Type A/B/C 템플릿 |
| **014** | Templates (server-start) | ✅ | 9.5/10 | 라우팅 검증 완료 |
| **015** | E2E Scripts | ✅ | 9/10 | gen-boilerplate.sh, e2e-*.sh |

**성과**: 
- 애플리케이션 OS 완성
- 자동 배포 검증됨
- 운영 안정성 입증
- **다음 단계**: AI 모델/에이전트 런타임 추가

---

## 🚀 AI LAYER Roadmap (STEP-016~025)

### Phase 1: Core AI Runtime (2026-05-31 ~ 2026-06-28)
**목표**: Claude가 AI 서비스 생성/관리 가능하게 만들기

#### STEP-016: Agent Runtime ⭐ (우선도 1)
**기능**: AI 에이전트 자동 실행 + 상태 관리

```
- 에이전트 라이프사이클: spawn → init → run → shutdown
- 상태: idle → busy → error → recovered
- 통신: REST API + WebSocket (실시간 로그)
- 격리: 포트별 독립 프로세스 (Foundation Layer 활용)
- 제약: 동시 실행 수 제한, 타임아웃 설정
```

**E2E Test** (aion-agent-runtime.test.fl):
```
T1: Agent spawn + health check
T2: Agent task queue (3개 작업)
T3: Agent error recovery (try-catch 자동)
T4: Agent state persistence (restart 후 복구)
T5: Agent 간 메시지 (port 격리 안에서)
T6: Agent 좀비 프로세스 정리
```

**포트**: 40300-40309 (10개 concurrent agents)

**신뢰도 목표**: 9.5/10 (Human feedback loop)

---

#### STEP-017: Prompt Registry
**기능**: 프롬프트 템플릿 저장 + 버전 관리

```
- Registry: /data/prompts.jsonl (STEP-011 패턴: append-only log)
- API: 
  - POST /prompts (저장 + 버전 자동)
  - GET /prompts/:name/:version
  - GET /prompts/:name/latest
  - PATCH /prompts/:name (버전 메타 업데이트)
- 메타: {name, version, category, tokens, tags}
- 암호화: API_KEY 기반 접근 제어
```

**E2E Test** (aion-prompt-registry.test.fl):
```
T1: Prompt 저장 (auto version 1.0)
T2: Prompt 버전 업데이트 (1.1, 1.2, ...)
T3: Latest 조회 (항상 최신)
T4: 특정 버전 조회 (타임머신)
T5: Category 필터 검색
T6: Prompt 재생 (replay 패턴)
```

**포트**: 40310

**신뢰도 목표**: 9.5/10

---

#### STEP-018: Vector Store (통합 임베딩)
**기능**: Document 저장 + Semantic search

```
- Backend: SQLite + vector extension (v11.7.0+)
- 저장: embedding(text) → vector(1536-dim)
- API:
  - POST /docs (text → embed → store)
  - GET /docs/search?q=... (similarity search, top-K)
  - DELETE /docs/:id
- 응용: RAG 기반 정보검색
```

**E2E Test** (aion-vector-store.test.fl):
```
T1: Document 삽입 (10개)
T2: Cosine similarity 검색 (top-5)
T3: Vector 업데이트
T4: Batch 삽입 + search
T5: Expired doc 자동 정리
T6: 정확도 벤치 (MRR@5 >= 0.8)
```

**포트**: 40311

**신뢰도 목표**: 9/10 (vector 정확도 의존)

---

#### STEP-019: Model Registry
**기능**: LLM 모델 메타 + 라우팅

```
- 모델 종류: openai/anthropic/local
- 메타: {name, provider, cost/token, latency_p50, context_window}
- API:
  - POST /models (신규 모델 등록)
  - GET /models (전체 목록)
  - GET /models/:name/health (가용성 확인)
  - POST /models/:name/route (프롬프트 → 최적 모델 선택)
- 라우팅 로직: cost + latency + capability 기반
```

**E2E Test** (aion-model-registry.test.fl):
```
T1: Model 등록 (claude-opus + gpt-4)
T2: Health check (응답시간)
T3: Cost 조회
T4: 모델 자동 선택 (cost 낮은 것부터)
T5: Fallback (주모델 실패 → 백업 모델)
T6: 라우팅 로그 (audit trail)
```

**포트**: 40312

**신뢰도 목표**: 9.5/10

---

#### STEP-020: Cost Tracking (실시간 비용 관리)
**기능**: Token 사용량 + 비용 계산 + 알림

```
- 추적: request_id → tokens_in + tokens_out
- 계산: tokens × (model_cost/1K)
- 알림: daily budget 초과 시 webhook
- API:
  - GET /costs/today
  - GET /costs/month
  - GET /costs/by-model (모델별 비용)
  - PATCH /budget (월 예산 설정)
```

**E2E Test** (aion-cost-tracking.test.fl):
```
T1: Request → token count 기록
T2: 비용 집계 (daily)
T3: Budget 경고 (threshold 설정)
T4: 모델별 비용 분석
T5: ROI 계산 (에이전트별)
T6: 월말 정산 리포트
```

**포트**: 40313

**신뢰도 목표**: 10/10 (재무 정확성)

---

### Phase 2: Advanced Features (2026-06-28 ~ 2026-07-26)
**목표**: AI 모델 고도화 + 프로덕션 안정화

#### STEP-021: Fine-tuning Pipeline
**기능**: 커스텀 모델 학습 자동화

```
- 워크플로우: data collection → validation → train → eval → deploy
- 데이터 형식: [{prompt, completion}, ...]
- 지원: LoRA (파라미터 효율) + full FT
- 포트: 40314
```

#### STEP-022: Evaluation Framework
**기능**: AI 출력 자동 검증

```
- 메트릭: 정확도 + 관련성 + 안전성
- 테스트: 자동 E2E (gemma/claude 페어)
- 포트: 40315
```

#### STEP-023: GPU Scheduling
**기능**: 멀티 모델 GPU 리소스 관리

```
- 큐: job queue + priority
- 할당: vLLM + NVIDIA GPU 통합
- 포트: 40316
```

#### STEP-024: Multi-Model Orchestration
**기능**: 여러 모델 체인 + 앙상블

```
- 패턴: sequential (M1 → M2 → M3) + parallel (M1 || M2)
- 포트: 40317
```

#### STEP-025: Advanced Observability
**기능**: 분산 추적 + 이상 탐지

```
- 추적: OpenTelemetry + Jaeger
- 메트릭: Prometheus
- 경고: 이상 감지 (isolation forest)
- 포트: 40318
```

---

## 📋 Timeline & Milestones

| Phase | 기간 | STEPs | 산출물 | 상태 |
|-------|------|-------|--------|------|
| **1** | 2026-05-31 ~ 2026-06-28 | 016~020 | Core AI Runtime (5개 서비스) | 예정 |
| **2** | 2026-06-28 ~ 2026-07-26 | 021~025 | 고도화 기능 (5개 서비스) | 예정 |
| **3** | 2026-07-26 ~ 2026-08-09 | Stabilize | 프로덕션 배포 + 블로그 | 예정 |

---

## 🎯 Success Metrics

### Phase 1 (Core)
```
✅ All STEP-016~020 implement complete (코드 완성도)
✅ E2E test 6개 각 스텝별 통과 (기술 신뢰도)
✅ 포트별 health check 100% 통과 (운영 안정성)
✅ Agent runtime 에러 복구율 >= 99% (신뢰도)
✅ Prompt versioning 충돌 0건 (데이터 무결성)
✅ Vector search 정확도 >= 85% (서비스 품질)
✅ Model routing latency < 100ms (성능)
✅ Cost tracking 오차율 < 1% (재무)
```

### Phase 2 (Advanced)
```
✅ Fine-tuning 1주일 내 완료 (자동화)
✅ Evaluation 자동 통과율 >= 95% (품질보증)
✅ GPU utilization >= 85% (리소스 효율)
✅ Multi-model latency p99 < 500ms (성능)
✅ 이상 탐지 false positive < 5% (관찰성)
```

### Phase 3 (Stabilization)
```
✅ 73 서버 배포 완료 (프로덕션)
✅ SLA: 99.9% 가용성 (안정성)
✅ 블로그 3부작 작성 (문서화)
✅ Claude 에이전트 자동 패턴 학습 (AI-native)
```

---

## 🔧 기술 스택 (Foundation Layer 기반)

| 계층 | 기술 | 포트 |
|------|------|------|
| **Agent** | FreeLang v11 + PM2 | 40300-40309 |
| **Prompt** | JSONL (STEP-011 패턴) + 버전 관리 | 40310 |
| **Vector** | SQLite + vector extension | 40311 |
| **Model** | Router (cost/latency 기반) | 40312 |
| **Cost** | 토큰 추적 + 비용 계산 | 40313 |
| **API Gateway** | 포트 40254 (기존) 확장 | 40254 |

---

## 📝 구현 원칙 (Foundation Layer 적용)

1. **Event Sourcing**: 모든 상태 변경 = append-only JSONL 로그
2. **Port Isolation**: 각 마이크로서비스 = 독립 포트 + 프로세스
3. **Declarative API**: REST + JSON (Foundation Layer 패턴)
4. **Auto Recovery**: try-catch + Health check + Auto restart
5. **E2E First**: 각 STEP 마다 6개 E2E 테스트 필수
6. **Documentation**: 블로그 + README + FREEDOC 연계

---

## 🚀 Phase 1 첫 주 (2026-05-31)

### Day 1-2: STEP-016 (Agent Runtime)
```bash
# 포트 할당: 40300-40309 (10개)
aion-agent-runtime.fl 작성
└─ spawn / run / shutdown / health
├─ E2E 테스트 작성
└─ PM2 연동 (pm2.start 기존 함수 확장)
```

### Day 3-4: STEP-017 (Prompt Registry)
```bash
aion-prompt-registry.fl 작성
└─ JSONL 저장 (STEP-011 패턴)
├─ Version 자동 생성
└─ E2E 테스트 작성
```

### Day 5: 통합 + 문서
```bash
STEP-016 + 017 통합 테스트
첫 블로그 포스트 (Architecture overview)
```

---

## ✨ 인수인계 (Next Claude Session)

다음 Claude는:
1. 이 문서 읽기 (현재 상태 + 계획 파악)
2. AIRC hot node 확인 (현재 작업 추적)
3. STEP-016 구현 시작

**필요한 정보**:
- [ ] AIRC 노드 생성: `HIVE_AI_LAYER_PHASE_1`
- [ ] Handoff: Foundation Layer 신뢰도 점수 기록
- [ ] 포트 예약: 40300-40318 (19개)

---

**마지막 업데이트**: 2026-05-25 23:30 (Kim)
**다음 실행**: 2026-05-31 (Phase 1 Day 1)
