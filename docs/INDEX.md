# 📚 Hive Platform: 문서 색인

**최종 업데이트**: 2026-05-23  
**상태**: ✅ Phase 3-A E2E 시연 완료, Phase 3-B 진행 예정

---

## 📋 문서 구조

```
docs/
├── spec/              (공식 명세 — 구현 기준)
├── guides/            (사용 가이드 — 빠른 시작)
├── reference/         (API 레퍼런스 — 상세 정보)
├── status/            (진행 상황 — 구현 현황)
└── INDEX.md          (이 파일)
```

---

## 🎯 목적별 문서 선택 가이드

### "Hive가 뭔가요?"
→ **[README.md](../README.md)** (프로젝트 루트)

### "5분 안에 시작하고 싶어요"
→ **[guides/QUICK_START.md](guides/QUICK_START.md)**

### "공식 API를 알고 싶어요"
→ **[spec/SPEC-004-PLATFORM-API.md](spec/SPEC-004-PLATFORM-API.md)** ⭐ Canonical

### "시스템 구조를 이해하고 싶어요"
→ **[spec/SPEC-002-ARCHITECTURE.md](spec/SPEC-002-ARCHITECTURE.md)**

### "보안 정책을 확인하고 싶어요"
→ **[spec/SPEC-006-SECURITY-MODEL.md](spec/SPEC-006-SECURITY-MODEL.md)** (아키텍처 관점)  
→ **[spec/SPEC-007-SECURITY.md](spec/SPEC-007-SECURITY.md)** (기능 관점)

### "AI로서 어떻게 개발해야 하나요?"
→ **[spec/SPEC-008-AI-DEVELOPER-GUIDE.md](spec/SPEC-008-AI-DEVELOPER-GUIDE.md)**

### "서비스 템플릿들을 보고 싶어요"
→ **[spec/SPEC-005-TEMPLATE-SPECIFICATION.md](spec/SPEC-005-TEMPLATE-SPECIFICATION.md)**

### "지금 뭐가 구현됐나요?"
→ **[status/CAPABILITY-MATRIX.md](status/CAPABILITY-MATRIX.md)**

### "상세 API 목록이 필요해요"
→ **[reference/API_REFERENCE.md](reference/API_REFERENCE.md)**

---

## 📂 각 폴더의 역할

### `/spec` — 공식 명세 (Normative)

**이것을 읽어야 할 때:**
- 구현자 (개발자/AI)
- 명세를 확인하려는 사람
- 정확한 API를 알아야 할 때

**파일들:**

| 파일 | 역할 | 우선도 |
|------|------|--------|
| **SPEC-001** | 플랫폼 비전 & 원칙 | 1순위 |
| **SPEC-004** | 공식 API (Canonical) | 1순위 ⭐ |
| **SPEC-002** | 내부 아키텍처 | 1순위 |
| **SPEC-003** | 프로젝트 구조 | 1순위 |
| **SPEC-006** | 보안 모델 (아키텍처) | 2순위 |
| **SPEC-009** | 배포 파이프라인 | 1순위 |
| **SPEC-007** | 보안 기능 (정책) | 2순위 |
| **SPEC-008** | AI 개발자 가이드 | 1순위 (AI용) |
| **SPEC-005** | 템플릿 명세 | 2순위 |

### `/guides` — 사용 가이드 (Non-normative)

**이것을 읽어야 할 때:**
- 빠르게 시작하고 싶을 때
- 예제를 보고 싶을 때
- 개념을 이해하고 싶을 때

**파일들:**

| 파일 | 내용 |
|------|------|
| QUICK_START.md | 5분 안에 첫 서비스 배포하기 |
| ARCHITECTURE.md | 시스템 설계 상세 설명 |

### `/reference` — 상세 레퍼런스 (Supplementary)

**이것을 읽어야 할 때:**
- 특정 함수의 상세 정보가 필요할 때
- 모든 API를 한눈에 보고 싶을 때
- 예제를 찾고 있을 때

**파일들:**

| 파일 | 내용 |
|------|------|
| API_REFERENCE.md | 모든 API 함수 상세 목록 & 예제 |

### `/status` — 진행 상황 (Current)

**이것을 읽어야 할 때:**
- 뭐가 구현됐는지 알고 싶을 때
- 로드맵을 확인하고 싶을 때
- 아직 구현이 안 된 기능을 알고 싶을 때

**파일들:**

| 파일 | 내용 |
|------|------|
| CAPABILITY-MATRIX.md | 전체 기능 구현 상태 (✅/⚠️/📋/📄) |

### 루트 (특수)

| 파일 | 내용 |
|------|------|
| SPEC-PLATFORM-v1.0-COMPLETE.md | 모든 SPEC의 통합 스냅샷 (Reference Only) |

---

## 🎓 학습 경로

### Path 1: AI 개발자 (빠른 길)

```
1. docs/spec/SPEC-001          (원칙 이해, 10분)
        ↓
2. docs/spec/SPEC-008          (당신의 가이드, 20분)
        ↓
3. docs/spec/SPEC-004          (API 학습, 15분)
        ↓
4. docs/guides/QUICK_START      (실습, 5분)
        ↓
✅ 완료! 첫 서비스 만들 준비 완료 (총 50분)
```

### Path 2: 개발자 (전체 이해)

```
1. README.md                    (개요)
        ↓
2. docs/spec/SPEC-001          (원칙)
        ↓
3. docs/spec/SPEC-002          (아키텍처)
        ↓
4. docs/spec/SPEC-003          (프로젝트 구조)
        ↓
5. docs/spec/SPEC-006          (보안 모델)
        ↓
6. docs/spec/SPEC-004          (API)
        ↓
7. docs/spec/SPEC-007          (보안 기능)
        ↓
8. docs/spec/SPEC-005          (템플릿)
        ↓
✅ 완료! Hive 완벽 이해
```

### Path 3: 운영자 (상태 확인)

```
1. docs/status/CAPABILITY-MATRIX    (현황)
        ↓
2. docs/spec/SPEC-001              (원칙)
        ↓
3. docs/spec/SPEC-007              (보안)
        ↓
4. docs/spec/SPEC-002              (인프라)
        ↓
✅ 완료! 운영 준비 완료
```

---

## ⚠️ 중요 주의사항

### 1️⃣ SPEC-004는 Canonical Source

```
여러 문서에서 API가 나올 수 있지만,
공식 정의는 SPEC-004-PLATFORM-API.md만입니다.

다른 문서와 상충하면 SPEC-004를 따르세요.
```

### 2️⃣ SPEC-PLATFORM-v1.0-COMPLETE는 스냅샷

```
통합본은 "Reference Only"입니다.
최신 정보는 개별 SPEC 파일을 참고하세요.
```

### 3️⃣ SPEC-002는 Internal Architecture

```
개발자는 PM2, cgroup, namespace 같은
구현 세부사항에 직접 의존하면 안 됩니다.

대신 SPEC-004 (Platform API)를 사용하세요.
```

### 4️⃣ 구현 상태 기호

```
✅ Implemented       (현재 동작)
⚠️ Partial           (기본 기능만)
📋 Planned           (v1.1 예정)
📄 Spec Only         (아직 미구현)
```

---

## 🚀 다음 단계
### Phase 3: 첫 앱(demo-app) 배포 E2E 시연

1. **Boilerplate generator 전체 E2E 테스트**
2. **PM2 통합 테스트**
3. **모니터링 시스템 검증**
4. **대시보드를 통한 실시간 상태 확인**

---

## 📞 문서 관련 문의

### Q: API가 명확하지 않아요
→ **SPEC-004**를 다시 읽고, `API_REFERENCE.md`에서 예제를 찾으세요.

### Q: 기능이 구현됐나요?
→ **CAPABILITY-MATRIX.md**에서 상태를 확인하세요.

### Q: 보안 정책이 뭐예요?
→ **SPEC-007**을 읽고, MUST/SHOULD/FUTURE 분류를 확인하세요.

### Q: 템플릿이 뭐예요?
→ **SPEC-005**를 읽고, 7가지 템플릿을 이해하세요.

---

**마지막 업데이트**: 2026-05-23  
**담당**: Platform Documentation  
**다음 갱신**: 구현 진행 시
