# 🎯 SPEC-001: Platform Charter

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: None (Spec Only)  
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

## Project: Hive

### Tagline

```
"AI가 인프라 지식 없이 5분 안에 서비스를 만들고 배포하는 OS"
```

---

## 목표 (Mission)

```
인프라 복잡성을 완전히 숨기고,
AI가 "서비스 로직"만 작성하면
플랫폼이 나머지를 모두 자동으로 처리하는
Operating System 구축
```

---

## 핵심 7가지 원칙 (Charter)

### 1️⃣ AI First
- AI가 쉽게 이해할 수 있는 API
- 명확한 문서
- 일관된 패턴
- 최소한의 매뉴얼 개입

### 2️⃣ Service First
- 인프라 아님
- 서비스 환경만 제공
- 비즈니스 로직에 집중

### 3️⃣ Infrastructure Hidden
- EC2, RDS, S3 같은 저수준 개념 금지
- 모든 인프라 추상화
- AI는 "서비스"만 봄

### 4️⃣ FreeLang Native
- 공식 언어: FreeLang v11.6.19
- 다른 언어 금지
- 플랫폼 API = FreeLang만
- 일관성 우선

### 5️⃣ One Command Deploy
```fl
deploy()
```
한 줄이면 모든 것이 배포되어야 함

### 6️⃣ Secure By Default
- 보안을 선택이 아닌 필수로
- 모든 서비스: HTTPS, 인증, 암호화
- AI는 보안 설정 신경 쓸 필요 없음

### 7️⃣ Multi-Tenant Isolation
- 각 서비스는 완전히 독립
- 서로 다른 프로젝트의 파일 접근 금지
- 데이터베이스 격리
- 네트워크 격리

---

## 설계 철학

### 계층 모델 (Layering)

```
┌────────────────────────────────┐
│  AI (서비스 로직 작성)           │
└────────────────┬─────────────────┘
                 │
┌────────────────▼─────────────────┐
│  FreeLang API (공식 언어)        │
│  ├─ route.get/post              │
│  ├─ db.table/query              │
│  ├─ service.create/deploy       │
│  └─ auth/storage/mail            │
└────────────────┬─────────────────┘
                 │
┌────────────────▼─────────────────┐
│  Platform (추상화 계층)          │
│  ├─ 리소스 관리                  │
│  ├─ 보안 적용                    │
│  └─ 배포 자동화                  │
└────────────────┬─────────────────┘
                 │
┌────────────────▼─────────────────┐
│  Infrastructure (감춤)           │
│  ├─ PM2, DB, Storage            │
│  ├─ Networking, SSL             │
│  └─ Monitoring, Backup           │
└────────────────────────────────┘
```

### 복잡성 관점

| 관점 | AWS | Hive |
|------|-----|------|
| 추상화 수준 | 낮음 (IaaS) | 높음 (PaaS + SaaS) |
| AI의 학습곡선 | 가파름 | 완만함 |
| 사용자 설정 | 많음 | 최소 |
| 기본값 | 없음 | 최적화된 기본값 |
| 배포 단계 | 10+ | 1 (deploy()) |

---

## 성공 정의

### 정량 지표 (숫자)

```
1주일:     service-create 테스트
2주일:     blog-basic.fl 템플릿 완성
3주일:     5개 예제 앱 배포
1개월:     7개 템플릿 + 각 4가지 변형 (28개)
3개월:     100개 이상 AI 생성 앱
6개월:     1000개 이상 앱
```

### 정성 지표 (품질)

```
✅ AI가 documentation 없이 코드 작성 가능
✅ 5분 안에 동작하는 서비스 배포
✅ 보안 사건 0건 (기본 보안)
✅ 99.9% 안정성
✅ 새로운 개발자(Claude) 1시간 안에 적응
```

---

## 제약사항 (Constraints)

### 기술

```
❌ Python, Node.js, Go 금지
❌ React, Vue, Angular 금지
❌ Docker Compose 금지
❌ Kubernetes 금지

✅ FreeLang v11.6.19만 사용
✅ PM2로 프로세스 관리
✅ MariaDB/SQLite 데이터베이스
✅ 내장 보안 (html-escape, CSRF, JWT)
```

### 운영

```
❌ 수동 배포
❌ 설정 파일 수정 (기본값 사용)
❌ SSH 직접 접속 (플랫폼 API만)

✅ 모든 배포는 deploy()
✅ .env는 플랫폼이 관리
✅ API를 통한 모든 작업
```

---

## 우선순위 (Priority)

```
P0 (반드시):
  - 서비스 격리
  - 기본 보안
  - deploy() 동작

P1 (매우 중요):
  - 7개 템플릿
  - 성능 최적화
  - 모니터링

P2 (중요):
  - 마케팅
  - 문서화 확대
  - 커뮤니티

P3 (선택):
  - UI 대시보드
  - 고급 분석
  - 다중 언어 지원
```

---

## 예제: 최소 AI 코드

### 현재 (Phase 1)
```fl
(service-create "crm" "CRM system")
(service-provision "crm" "B")
;; 당신이 구현: handlers.fl, db.fl
(pm2 start app/server.fl --name crm)
```

### 미래 (Phase 3)
```fl
service.create("crm")
route.get("/customers") list-customers
db.table("customers" {...})
deploy()
```

**이것만으로 완전한 CRM이 배포됨**

---

## 통신 원칙

### AI ↔ Platform
```
AI: "이 함수가 필요해"
Platform: "SPEC에서 정의를 확인하고 구현하세요"

AI: "이게 어떻게 작동해?"
Platform: "SPEC-XXX를 보세요"

AI: "예외 상황이 생겼어"
Platform: "SPEC의 Error Handling 섹션을 보세요"
```

### 일관성
```
한 번 정한 규칙 = 영원히 유지
API 변경 = 극도로 드물게
문서 = 항상 코드와 동기화
```

---

## 승인 체크리스트

- [x] 목표 명확화
- [x] 원칙 정의
- [x] 제약사항 문서화
- [x] 성공 정의
- [x] 우선순위 설정
- [x] 예제 작성

---

## 다음 문서

| SPEC | 제목 | 우선도 |
|------|------|--------|
| 002 | Architecture | P0 |
| 003 | Project Layout | P0 |
| 004 | Platform API | P0 |
| 005 | Template Spec | P1 |
| 006 | Deploy Spec | P1 |
| 007 | Security Spec | P0 |
| 008 | AI Developer Guide | P1 |

---

**승인자**: Platform Maintainer  
**서명**: Jin Kim  
**날짜**: 2026-05-23  
**상태**: ✅ APPROVED

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 |

---

**이 문서는 모든 Hive 플랫폼 결정의 기준점입니다.**
