# 📦 Templates — 7개 기본 템플릿

**상태**: Alpha Phase 1 (명세 완료, 구현 준비 중)

## 개요

Hive Platform의 7가지 기본 템플릿입니다.

AI 개발자는 이 템플릿들을 참고하여 새로운 서비스를 만들 수 있습니다.

## 7개 템플릿

| # | 템플릿 | 배포 시간 | 테이블 | 엔드포인트 | 상태 |
|---|--------|---------|--------|-----------|------|
| 1 | **Blog** | 5분 | 2개 | 8개 | ⏳ 구현 예정 |
| 2 | **Shop** | 15분 | 4개 | 12개 | ⏳ 구현 예정 |
| 3 | **Chat** | 15분 | 3개 | 7+ | ⏳ 구현 예정 |
| 4 | **CRM** | 20분 | 4개 | 15+ | ⏳ 구현 예정 |
| 5 | **Dashboard** | 20분 | 4개 | 10+ | ⏳ 구현 예정 |
| 6 | **API Gateway** | 30분 | 3개 | Proxy | ⏳ 구현 예정 |
| 7 | **Agent** | 30분 | 5개 | 12+ | ⏳ 구현 예정 |

## 각 템플릿의 역할

### 1️⃣ Blog (5분 배포)
```
최소 기능 블로그
- 포스트 생성/조회/수정/삭제
- 카테고리 태그
- 작성자 정보
- 댓글 (선택)

DB: posts, post_metadata
API: 8개 (CRUD + list)
```

### 2️⃣ Shop (15분 배포)
```
전자상거래 플랫폼
- 상품 관리
- 주문 처리
- 결제 연동
- 배송 추적

DB: products, orders, order_items, payments
API: 12개 (상품/주문/결제)
```

### 3️⃣ Chat (15분 배포)
```
실시간 메시징
- 1:1 채팅
- 그룹 채팅
- 메시지 검색
- WebSocket 지원

DB: conversations, messages, participants
API: 7+ (메시지/그룹)
```

### 4️⃣ CRM (20분 배포)
```
고객 관리 시스템
- 계정 관리
- 연락처 관리
- 거래 관리
- 활동 기록

DB: accounts, contacts, deals, activities
API: 15+ (검색/필터)
```

### 5️⃣ Dashboard (20분 배포)
```
분석 대시보드
- 메트릭 수집
- 시계열 데이터
- 그래프 시각화
- 알림 규칙

DB: metrics, metric_values, dashboards, alerts
API: 10+ (조회/필터)
```

### 6️⃣ API Gateway (30분 배포)
```
역방향 프록시
- 요청 라우팅
- 속도 제한
- API 키 관리
- 로깅

DB: routes, api_keys, request_logs
API: Reverse Proxy (내부)
```

### 7️⃣ Agent (30분 배포)
```
자율 에이전트 시스템
- 에이전트 정의
- 작업 실행
- 메모리 관리
- 워크플로우

DB: agents, tasks, memories, tool_calls
API: 12+ (실행/상태)
```

## 파일 구조

```
templates/
├── blog/
│   ├── server.fl            (메인 엔트리)
│   ├── handlers.fl          (API 핸들러)
│   ├── schema.sql           (DB 스키마)
│   ├── README.md
│   └── .projectrc.json
├── shop/
├── chat/
├── crm/
├── dashboard/
├── api-gateway/
├── agent/
└── README.md                (이 파일)
```

## 템플릿 사용법

### 1단계: 템플릿 복사
```bash
cp -r templates/blog ~/my-blog-service
cd ~/my-blog-service
```

### 2단계: 이름 변경
```bash
# .projectrc.json의 name 수정
# server.fl의 서비스명 수정
```

### 3단계: 커스터마이징
```bash
# handlers.fl에 비즈니스 로직 추가
# schema.sql에 테이블 추가
```

### 4단계: 배포
```bash
hive deploy my-blog-service
```

## 다음 구현 순서

1. **blog** (가장 간단, 참조 모델)
2. **shop** (상품/주문 기본)
3. **crm** (복잡한 관계)
4. **chat** (WebSocket)
5. **dashboard** (시계열)
6. **api-gateway** (프록시)
7. **agent** (AI 통합)

---

**상세 명세**: `docs/spec/SPEC-005-TEMPLATE-SPECIFICATION.md`
