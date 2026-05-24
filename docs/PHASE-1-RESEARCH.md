# Phase 1 Research: Template System + First App Deployment

**상태**: 연구 시작 (2026-05-24)  
**목표**: 템플릿 시스템 설계 및 첫 앱 배포 E2E 검증

---

## 📋 리서치 항목 (Checklist)

### 1. 템플릿 시스템 설계
- [ ] Type A (Fullstack): 서버 + UI 통합 템플릿
- [ ] Type B (Backend API): API 라우팅 템플릿
- [ ] Type C (AI Agent): 에이전트 루프 템플릿
- [ ] 공통 구조: .projectrc.json + FREEDOC.fds + app/server.fl

### 2. 첫 앱 배포 E2E 시나리오
- [ ] service.create: 폴더 생성 + 포트 할당
- [ ] service.provision: Type 선택 + 보일러플레이트 생성
- [ ] 비즈니스 로직 구현: 간단한 CRUD 예제
- [ ] 배포: PM2 시작 + 헬스 체크
- [ ] 모니터링: 대시보드 + 로그 확인

### 3. 포트 할당 자동화
- [ ] 현재 포트 스캔 (pm2 list)
- [ ] 다음 가용 포트 계산 (40200-40999 범위)
- [ ] 중복 방지 로직

### 4. PM2 통합 최적화
- [ ] pm2-start: 서비스 시작 + 헬스 체크
- [ ] pm2-stop: 안전한 종료
- [ ] pm2-restart: 재시작 + 상태 검증
- [ ] pm2-logs: 최근 로그 조회

### 5. 개발 속도 개선 검증
- [ ] 목표: 현재 8-12시간 → 2-3시간 (4-6배)
- [ ] 보일러플레이트: 2분 이내
- [ ] 배포: 5분 이내
- [ ] 첫 앱 실제 구현 및 배포 시간 측정

---

## 🎯 Phase 1 마일스톤

### Milestone 1: 템플릿 시스템 완성 (1주)
**목표**: Type A/B/C 보일러플레이트 3개 완성

```
✅ Type A: dispatch-app (Fullstack)
✅ Type B: akl-payment (Backend API)
✅ Type C: aion-scheduler (AI Agent)
```

**산출물**:
- platform/templates/type-a.fl (200줄)
- platform/templates/type-b.fl (150줄)
- platform/templates/type-c.fl (180줄)
- docs/TEMPLATE-SYSTEM.md (명세)

### Milestone 2: 첫 앱 배포 검증 (1주)
**목표**: Type A 앱 실제 배포 및 모니터링

```
기간: 2-3시간
포트: 40203 (자동할당)
상태: 포트폴리오용 demo-app
```

**시나리오**:
1. `(service-create "demo-app" "Demo Application")`
2. `(service-provision "demo-app" "A")`
3. 간단한 UI + API 구현 (30분)
4. `pm2 start ...` (1분)
5. 대시보드에서 실시간 모니터링

**검증 체크리스트**:
- [ ] 포트 자동할당 정확성
- [ ] 폴더 구조 완성
- [ ] PM2 프로세스 관리
- [ ] 헬스 체크 통과
- [ ] 대시보드 실시간 업데이트
- [ ] 로그 수집 정상

### Milestone 3: 성능 측정 (1일)
**목표**: 개발 속도 4-6배 개선 검증

| 항목 | 이전 | 현재 | 개선 |
|------|------|------|------|
| 프로젝트 초기화 | 30분 | 1분 | 30배 |
| 보일러플레이트 | 1시간 | 2분 | 30배 |
| 배포 설정 | 1시간 | 자동 | ∞ |
| **총 개발 시간** | **8-12시간** | **2-3시간** | **4-6배** |

---

## 📚 리서치 순서

### Week 1: 템플릿 설계
1. Type A/B/C 구조 분석
2. 각 타입별 보일러플레이트 생성
3. .projectrc.json 표준화
4. FREEDOC.fds 자동생성 로직

### Week 2: E2E 검증
1. dispatch-app 실제 구현 (Type A 예제)
2. 배포 프로세스 E2E 테스트
3. 시간 측정 및 최적화
4. 문서 작성

### Week 3: 포트폴리오 구축
1. 추가 3-5개 앱 배포
2. 대시보드 운영 검증
3. 성능 리포트 작성
4. Phase 2 준비

---

## 🔧 기술 고려사항

### 템플릿 생성 자동화
```lisp
(defn boilerplate-generate [$path $type]
  (cond
    [(= $type "A") (create-type-a-template $path)]
    [(= $type "B") (create-type-b-template $path)]
    [(= $type "C") (create-type-c-template $path)]))
```

### 포트 할당 로직
```lisp
(defn next-available-port []
  (let [$used (pm2-ports)
        $candidates (range 40200 40999)]
    (first (filter (fn [$p] (not (contains? $used $p))) $candidates))))
```

### Type A 템플릿 구조
```
demo-app/
├── app/
│   ├── server.fl          ← Fullstack 서버
│   ├── handlers.fl        ← 비즈니스 로직
│   └── ui.fl              ← HTML/CSS/JS
├── .projectrc.json
├── FREEDOC.fds
└── .env
```

### Type B 템플릿 구조
```
akl-payment/
├── app/
│   ├── server.fl          ← HTTP 라우팅
│   ├── handlers/
│   │   ├── payment.fl     ← 결제 핸들러
│   │   └── webhook.fl     ← 웹훅 핸들러
│   └── lib.fl             ← 공통 함수
├── .projectrc.json
├── FREEDOC.fds
└── .env
```

### Type C 템플릿 구조
```
aion-scheduler/
├── app/
│   ├── server.fl          ← 에이전트 루프
│   ├── tasks.fl           ← 작업 정의
│   └── scheduler.fl       ← 스케줄링 로직
├── .projectrc.json
├── FREEDOC.fds
└── .env
```

---

## ⚠️ 알려진 이슈

### STEP-010A: Deploy Dashboard 라우팅
- **문제**: FreeLang routes 패턴이 bootstrap과 자동 통합되지 않음
- **상태**: 기술 부채 (TBD)
- **영향**: 대시보드 UI 표시 미검증
- **다음 단계**: Phase 2 후 재검토

### PM2 Registry 동기화
- **문제**: 중복 시작 시 registry 불일치 위험
- **상태**: STEP-009에서 parse-pm2-status-json으로 해결
- **검증**: Phase 1 E2E에서 재확인 필요

---

## 📊 성과 지표 (Success Metrics)

| 지표 | 목표 | 검증 방법 |
|------|------|----------|
| 템플릿 생성 속도 | <2분 | 실제 측정 |
| 배포 시간 | <5분 | pm2 logs |
| 첫 앱 개발 시간 | 2-3시간 | git log + 수동 측정 |
| 포트폴리오 앱 수 | 3개 이상 | pm2 list |
| 대시보드 가용성 | 운영 검증 대기 | HTTP 테스트 |

---

**다음**: Milestone 1 (템플릿 설계) 시작 예정  
**기한**: 2026-05-31 (1주)
