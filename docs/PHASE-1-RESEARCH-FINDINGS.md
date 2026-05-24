# Phase 1 리서치: 현황 정리 및 설계 검증

**작성일**: 2026-05-24  
**목적**: Boilerplate Generator 구현 전 설계 검증 및 기술 검토

---

## 1️⃣ 현황 정리 (STEP-007~012)

### 완료된 기능

| STEP | 기능 | 상태 | 검증 | 파일 |
|------|------|------|------|------|
| **STEP-007** | service.create | ✅ PASS | Mini E2E | platform/service.fl |
| **STEP-008** | port.allocate | ✅ PASS | 자동할당 | platform/port.fl |
| **STEP-009** | pm2.start/stop/restart | ✅ PASS | 프로세스 관리 | platform/pm2.fl |
| **STEP-010** | deploy.run/rollback | ✅ PASS | 5단계 머신 | platform/deploy.fl |
| **STEP-010A** | Deploy Dashboard | ✅ FIXED | server_get/post | platform/dashboard.fl |
| **STEP-011** | Health Check | ✅ IMPL | 9 tests | platform/isolation.fl |
| **STEP-012** | Monitoring | ✅ IMPL | 단위 테스트 | platform/monitoring.fl |

### 핵심 기술 결정

1. **HTTP 라우팅**
   - ✅ `server_get`, `server_post` 함수 사용
   - ❌ `define routes` 맵 미지원 (bootstrap 미통합)
   - 교훈: FreeLang 공식 문서가 정확하지 않을 수 있음

2. **격리 정책**
   - ✅ tenant_id:agent_id:session_id 모델 검증됨
   - ✅ 9개 테스트 통과
   - 특징: 메모리 기반 세션 저장소 (파일 영속성 미구현)

3. **템플릿 시스템**
   - ✅ Type A/B/C 보일러플레이트 구현됨
   - 상태: 문자열 생성 함수만 존재 (아직 파일 생성 미구현)

---

## 2️⃣ 다음 단계: Boilerplate Generator 설계

### 2-1. 목표

```
입력: (service-create "demo-app" "A")
출력:
  ├── /workspace/demo-app/
  │   ├── app/server.fl (Type A 템플릿)
  │   ├── .projectrc.json
  │   ├── FREEDOC.fds
  │   └── .git/ (초기화)
  └── 포트 40203 할당, 상태 "created"

소요 시간: 2분 이내
```

### 2-2. 구현 범위

#### Phase 1-A: 핵심 (필수)
- [ ] 워크스페이스 폴더 구조 생성
  - `/workspace/{service_name}/app/`
  - `/workspace/{service_name}/docs/`
  - `/workspace/{service_name}/db/`
  
- [ ] 포트 자동할당
  - 범위: 40200-40999
  - 로직: pm2 list 파싱 → 다음 번호
  
- [ ] .projectrc.json 생성
  ```json
  {
    "name": "demo-app",
    "version": "1.0.0",
    "language": "FreeLang v11",
    "port": 40203,
    "status": "created",
    "description": "Demo Application"
  }
  ```
  
- [ ] FREEDOC.fds 초기화
  ```
  version: 2
  
  POSITION {
    status: todo
    current: "프로젝트 초기화 완료"
  }
  
  FIXED {
    port: 40203
    stack: freelang_v11
    entry: app/server.fl
  }
  ```
  
- [ ] app/server.fl 생성
  - 템플릿에서 문자열 → 파일로 저장
  
- [ ] Git 초기화
  - `git init`
  - 첫 커밋: "Initial commit"

#### Phase 1-B: 향상 (선택)
- [ ] 자동 테스트 생성
- [ ] 개발 서버 자동 시작
- [ ] 대시보드 자동 통합

#### Phase 1-C: 미래 (v1.1+)
- [ ] 데이터베이스 스키마 자동 생성
- [ ] 인증 템플릿 자동 추가
- [ ] API 문서 자동 생성

---

## 3️⃣ 기술 검토

### 3-1. 문제점 및 해결책

#### 문제 1: 포트 자동할당 신뢰성
```
현황: pm2 list 파싱 후 다음 포트 계산
위험: 동시 요청 시 포트 충돌 가능
해결: 
  1. 단일 점유 파일 사용 (lock)
  2. 또는 /tmp/hive-ports-used.json에 저장
```

#### 문제 2: 파일 생성 권한
```
현황: FreeLang file-write 함수 사용
전제: /workspace/ 디렉토리가 writable
검증: 필요 (권한 확인 필수)
```

#### 문제 3: Git 초기화
```
현황: shell 명령어로 'git init' 호출
전제: git 설치 필요
검증: pm2 환경에서 git 명령어 실행 가능한지 확인
```

### 3-2. 설계 결정

| 선택 | 이유 | 대안 |
|------|------|------|
| 파일 기반 포트 레지스트리 | 간단, 원자성 | DB 기반 (과도) |
| Shell 기반 Git 호출 | FreeLang 통합 쉬움 | Node.js simple-git (복잡) |
| 메모리 기반 세션 (STEP-011) | 빠름 | 파일 기반 (느림) |

---

## 4️⃣ 첫 앱 배포 E2E 시나리오

### 목표
```
2-3시간 안에 
  "demo-app" (Type A) 
  포트 40203에서 
  실행 + 모니터링
```

### 시나리오 스텝

| 스텝 | 작업 | 시간 | 검증 |
|------|------|------|------|
| 1 | `(service-create "demo-app" "Demo App")` | 2분 | 폴더 생성, 포트 할당 |
| 2 | `(service-provision "demo-app" "A")` | 1분 | server.fl 생성 |
| 3 | 비즈니스 로직 구현 (UI + API) | 1시간 | 예제 코드 포함 |
| 4 | `pm2 start /workspace/demo-app/app/server.fl` | 1분 | PM2 프로세스 확인 |
| 5 | 헬스 체크: `curl http://localhost:40203/health` | 1분 | HTTP 200 |
| 6 | 대시보드에서 실시간 모니터링 | 5분 | GET /api/status 확인 |
| **총** | | **2시간 10분** | |

### 성공 기준

- [ ] 폴더 자동 생성 (app/, docs/, db/)
- [ ] .projectrc.json 정확성 (필드 5개 이상)
- [ ] FREEDOC.fds 유효성 (파싱 가능)
- [ ] app/server.fl 실행 가능 (문법 오류 없음)
- [ ] PM2 프로세스 시작 성공
- [ ] 헬스 체크 통과 (HTTP 200)
- [ ] 대시보드 실시간 업데이트 (10초 간격)
- [ ] 로그 수집 (최근 50줄)

---

## 5️⃣ 구현 계획

### Phase 1-A: Boilerplate Generator 핵심

#### 파일 구조
```
platform/
├── boilerplate.fl          ← 새로 생성 (200줄)
│   ├── boilerplate-create
│   ├── boilerplate-generate
│   └── template-render
├── templates.fl            ← 이미 존재 (190줄)
│   ├── template-type-a
│   ├── template-type-b
│   └── template-type-c
└── port.fl                 ← 기존 (포트 할당 함수)
```

#### 핵심 함수

```lisp
;; 1. 포트 다음 번호 계산
(defn boilerplate-next-port []
  ;; 현재 점유 포트 확인 → 다음 번호 반환
  ;; 범위: 40200-40999
  )

;; 2. 워크스페이스 폴더 구조 생성
(defn boilerplate-create-dirs [service-name]
  ;; /workspace/{service-name}/app/
  ;; /workspace/{service-name}/docs/
  ;; /workspace/{service-name}/db/
  )

;; 3. .projectrc.json 생성
(defn boilerplate-create-projectrc [service-name port description]
  ;; 필수 필드 5개: name, version, language, port, status
  )

;; 4. FREEDOC.fds 생성
(defn boilerplate-create-freedoc [service-name port]
  ;; POSITION { status: todo }
  ;; FIXED { port, stack, entry }
  )

;; 5. app/server.fl 생성
(defn boilerplate-create-server [service-name port type]
  ;; Type A/B/C 템플릿 렌더링
  ;; (template-type-a ...) 호출
  ;; file-write로 저장
  )

;; 6. Git 초기화
(defn boilerplate-init-git [service-name]
  ;; git init
  ;; git add .
  ;; git commit -m "Initial commit"
  )

;; 통합: 전체 서비스 생성
(defn boilerplate-generate [service-name description type]
  ;; 위의 모든 함수 순차 호출
  ;; 오류 시 롤백 (rm -rf)
  )
```

#### 의존성 확인

```lisp
;; 이미 사용 가능:
✅ (now-ms)             ;; 타임스탬프
✅ (json-stringify)     ;; JSON 직렬화
✅ (file-write)         ;; 파일 저장
✅ (shell "git ...")    ;; Git 명령어
✅ (pm2-status)         ;; 포트 확인

;; 구현 필요:
❓ (port-next-available)  ;; 다음 포트 계산
```

---

## 6️⃣ 리스크 분석

| 리스크 | 확률 | 영향 | 완화 전략 |
|--------|------|------|----------|
| 포트 충돌 (동시 요청) | 중 | 높음 | Lock 파일 또는 원자성 보장 |
| Git 명령어 실패 | 낮음 | 중간 | 오류 처리 + 롤백 |
| 파일 쓰기 권한 | 낮음 | 높음 | 권한 사전 검증 |
| 템플릿 렌더링 오류 | 낮음 | 중간 | 템플릿 문법 검증 |

---

## 7️⃣ 성능 목표

| 지표 | 목표 | 현재 | 개선 필요 |
|------|------|------|----------|
| 서비스 생성 시간 | <2분 | 미측정 | 진행 중 |
| 템플릿 렌더링 | <1초 | 미측정 | 진행 중 |
| 파일 쓰기 | <500ms | 미측정 | 진행 중 |
| Git 초기화 | <5초 | 미측정 | 진행 중 |
| **전체** | **<2분** | **미측정** | **진행 중** |

---

## 📋 다음 단계 (액션 아이템)

### 우선순위 1 (필수)
- [ ] `boilerplate.fl` 구현 (200줄)
  - [ ] port-next-available 함수
  - [ ] 폴더 구조 생성
  - [ ] .projectrc.json 생성
  - [ ] FREEDOC.fds 생성
  - [ ] app/server.fl 생성
  - [ ] Git 초기화

### 우선순위 2 (검증)
- [ ] 단위 테스트 작성
  - [ ] 포트 할당 정확성
  - [ ] 파일 생성 검증
  - [ ] 폴더 구조 확인

### 우선순위 3 (E2E)
- [ ] demo-app 배포 시나리오
  - [ ] 앱 생성
  - [ ] PM2 시작
  - [ ] 헬스 체크
  - [ ] 대시보드 확인

---

**작성자**: Claude Haiku 4.5  
**상태**: 리서치 완료, 구현 준비 완료  
**다음 회의**: Boilerplate Generator 구현 시작
