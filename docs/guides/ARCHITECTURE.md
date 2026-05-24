# 🏗️ Architecture - Hive Platform

**버전**: 0.1.0-alpha  
**Phase**: 1 - Service Abstraction Layer

---

## 📊 시스템 구조

```
┌─────────────────────────────────────────────────┐
│   AI Service Operating System (Hive)            │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌─────────────────────────────────────────┐   │
│  │  Service Abstraction Layer (Level 1)    │   │
│  │  ├─ service.create()                    │   │
│  │  ├─ service.provision()                 │   │
│  │  ├─ deploy.run()                        │   │
│  │  └─ service.list()                      │   │
│  └─────────────────────────────────────────┘   │
│                     ↓                           │
│  ┌─────────────────────────────────────────┐   │
│  │  Resource Provisioning Layer (Level 2)  │   │
│  │  ├─ Port Allocation                     │   │
│  │  ├─ Boilerplate Generation (STEP-013)   │   │
│  │  ├─ Metadata (.projectrc.json)          │   │
│  │  ├─ Environment Setup (.env)            │   │
│  │  └─ Git Initialization                  │   │
│  └─────────────────────────────────────────┘   │
│                     ↓ (PM2, Health, Monitoring) │
│  ┌─────────────────────────────────────────┐   │
│  │  Infrastructure Layer (Level 3)         │   │
│  │  ├─ FreeLang v11.6.19 (Language)        │   │
│  │  ├─ PM2 (Process Manager)               │   │
│  │  ├─ FREEDOC v2 (Metadata)               │   │
│  │  ├─ AIRC (AI Runtime Context)           │   │
│  │  ├─ Virtual Cluster (Networking)        │   │
│  │  └─ Port Registry (40254)               │   │
│  └─────────────────────────────────────────┘   │
│                                                 │
└─────────────────────────────────────────────────┘
                      ↑
                  AI Services
              (Claude writing code)
```

---

## 🔄 서비스 생명주기

```
1. CREATE          2. PROVISION       3. DEPLOY        4. OPERATE
│                  │                  │                │
service.create()   service-provision()  pm2 start       monitoring
│                  │                  │                │
├─ mkdir           ├─ server.fl       ├─ HTTP ready    ├─ Health check
├─ .projectrc      ├─ .env            ├─ Health check  ├─ Logs
├─ FREEDOC.fds     ├─ .gitignore      ├─ Port open     ├─ Restart
├─ git init        └─ app structure   └─ Deployed      └─ Backup
└─ Port assign                        

Status: "in_progress" → "provisioned" → "deployed" → "running"
```

---

## 📁 폴더 구조 (서비스별)

```
/home/kimjin/kim/Desktop/kim/01_Active_Projects/

├── Hive/                    ← 플랫폼 자체
│   ├── platform.fl         ← 핵심 엔진
│   ├── README.md
│   ├── API_REFERENCE.md
│   ├── QUICK_START.md
│   ├── ARCHITECTURE.md      ← 이 파일
│   └── examples/
│       ├── type-a.fl
│       ├── type-b.fl
│       └── type-c.fl
│
├── myapp/                   ← 서비스 #1 (Type A)
│   ├── app/
│   │   ├── server.fl       ← 자동 생성 + 당신이 구현
│   │   └── index.html      ← 당신이 추가 (optional)
│   ├── data/
│   │   └── services.db     ← 자동 생성
│   ├── logs/
│   ├── .projectrc.json     ← 자동 생성
│   ├── FREEDOC.fds        ← 자동 생성
│   ├── .env               ← 자동 생성
│   └── .gitignore         ← 자동 생성
│
├── payment/                 ← 서비스 #2 (Type B)
│   ├── app/
│   │   ├── server.fl
│   │   ├── handlers.fl     ← 당신이 추가
│   │   └── db.fl           ← 당신이 추가
│   ├── test/
│   │   └── test.sh         ← 당신이 작성
│   ├── data/
│   ├── logs/
│   └── ... (동일)
│
└── scheduler/               ← 서비스 #3 (Type C)
    ├── app/
    │   ├── server.fl       ← Agent 루프
    │   ├── tools.fl        ← 당신이 추가
    │   └── memory.fl       ← 당신이 추가
    ├── logs/
    └── ... (동일)
```

---

## 🔌 포트 할당 전략

```
40000-40099   ← DB/시스템 예약
│  40000: kimdb
│  40030: general-accounting
│  40100: kim-jira

40100-40199   ← 기존 앱
│  40101: claude-self-monitor
│  40150: dispatch-app
│  40160: dclub-tasks

40200-40299   ← Hive 플랫폼
│  40203: myapp (첫 서비스)
│  40204: payment
│  40205: scheduler
│  40206: ...

40300+        ← 향후 확장
```

**할당 규칙**:
```
1. service.create() 호출
   ↓
2. 포트 레지스트리(40254)에 쿼리
   ↓
3. 다음 사용 가능 포트 반환 (40203, 40204, ...)
   ↓
4. .projectrc.json에 저장
```

---

## 📝 메타데이터 시스템

### .projectrc.json (자동 생성)

```json
{
  "name": "myapp",
  "version": "1.0.0",
  "language": "FreeLang v11.6.19",
  "status": "in_progress",
  "description": "My first app",
  "ports": [40203],
  "dependencies": ["akl-lib"],
  "entry": "app/server.fl",
  "commands": {
    "start": "pm2 start app/server.fl --name myapp",
    "test": "bash test.sh"
  }
}
```

**용도**: 
- AI가 프로젝트 정보를 빠르게 파악
- PM2가 시작 명령어 참조
- 포트 레지스트리가 상태 관리

### FREEDOC.fds (자동 생성)

```
version: 2

POSITION {
  status: in_progress
  current: "Setup complete. Awaiting business logic."
}

FIXED {
  port: 40203
  stack: freelang_v11
  entry: app/server.fl
}

NEXT {
  task: "Implement business logic"
}
```

**용도**:
- 프로젝트 상태를 한눈에 파악
- 다음 단계를 명확히 함
- FREEDOC v2 표준 준수

### .env (자동 생성)

```
PORT=40203
NODE_ENV=development
DEBUG=false
```

**용도**:
- 환경 변수 관리
- 포트 설정
- 개발/배포 구분

---

## 🔄 boilerplate-generate 상세

### Type A: Fullstack

```
생성되는 파일: app/server.fl

구조:
├─ Libraries (load)
│  ├─ req.fl (요청 헬퍼)
│  ├─ auth.fl (인증)
│  └─ html-escape.fl (보안)
│
├─ BACKEND
│  ├─ handle-index (UI 렌더링)
│  └─ handle-api-* (API 핸들러)
│
├─ ROUTES
│  └─ route (요청 라우팅)
│
└─ MAIN
   └─ server_start (서버 실행)

당신이 추가:
├─ handle-api-list (데이터 조회)
├─ handle-api-create (데이터 생성)
├─ handle-api-update (데이터 수정)
├─ handle-api-delete (데이터 삭제)
└─ index.html (UI)
```

### Type B: Backend API

```
생성되는 파일: app/server.fl

구조:
├─ Libraries (load)
│  ├─ req.fl (요청 헬퍼)
│  └─ db.fl (DB 헬퍼)
│
├─ HANDLERS
│  ├─ handle-health (헬스 체크)
│  ├─ handle-list (목록)
│  ├─ handle-create (생성)
│  ├─ handle-update (수정)
│  └─ handle-delete (삭제)
│
├─ ROUTES
│  └─ route (요청 라우팅)
│
└─ MAIN
   └─ server_start (서버 실행)

당신이 추가:
├─ DB 쿼리 로직
├─ 비즈니스 로직
└─ 테스트 (test/test.sh)
```

### Type C: AI Agent

```
생성되는 파일: app/server.fl

구조:
├─ Constants
│  ├─ AGENT_ID
│  └─ CHECK_INTERVAL
│
├─ AGENT LOOP
│  ├─ 상태 확인
│  ├─ 작업 처리
│  └─ 재시도 로직
│
└─ MAIN
   └─ agent-loop (실행)

당신이 추가:
├─ 상태 확인 로직
├─ 작업 처리 로직
└─ 에러 핸들링
```

---

## 🔐 보안 아키텍처

### 자동 적용

```
모든 서비스 생성 시:

1. XSS 방어
   └─ html-escape 함수 자동 load

2. CSRF 방어
   └─ auth-csrf-token 자동 제공

3. 인증
   └─ auth_jwt_verify 자동 load

4. .env 권한
   └─ 600 (소유자만 읽기)

5. Pre-commit 훅
   └─ 토큰 커밋 방지
```

### 당신의 책임

```
1. req-body 파싱
   └─ req.fl의 req-body() 사용

2. 입력 검증
   └─ 사용자 입력 검증 로직 추가

3. 권한 확인
   └─ auth_jwt_verify 사용해서 토큰 검증

4. 로깅
   └─ 보안 이벤트 로깅
```

---

## 📊 프로세스 관리 (PM2)

### 시작

```bash
pm2 start /path/to/app/server.fl --name myapp
```

**PM2가 자동으로**:
- 프로세스 실행
- 자동 재시작
- 로그 수집
- 모니터링
- 백업

### 상태 모니터링

```bash
pm2 list              # 모든 프로세스
pm2 show myapp        # 상세 정보
pm2 logs myapp        # 실시간 로그
pm2 monit             # 대시보드
```

### 명령어

```bash
pm2 start    # 시작
pm2 stop     # 중지
pm2 restart  # 재시작
pm2 delete   # 삭제
pm2 save     # 저장
pm2 startup  # 부팅 시 자동 시작
```

---

## 🔄 데이터 흐름

### API 요청 흐름

```
1. 클라이언트 요청
   curl http://localhost:40203/api/list
   
   ↓

2. PM2가 프로세스에 전달
   (pm2 managing process)
   
   ↓

3. FreeLang server_start가 수신
   (server listening on port 40203)
   
   ↓

4. route() 함수에서 처리
   (defn route [$req] ...)
   
   ↓

5. 해당 핸들러 호출
   (handle-api-list $req)
   
   ↓

6. 응답 반환
   (server_json {...})
   
   ↓

7. 클라이언트가 받음
   {"items": [...]}
```

### 서비스 생성 흐름

```
service.create("myapp", "desc")
   ↓
├─ port.allocate()
│  └─ 포트 레지스트리 쿼리
│     └─ 40203 반환
│
├─ folder-init()
│  └─ app/, data/, logs/ 생성
│
├─ metadata-generate()
│  ├─ .projectrc.json 생성
│  └─ FREEDOC.fds 생성
│
├─ env-generate()
│  └─ .env 생성
│
└─ git-init()
   └─ .gitignore 생성

결과: /myapp 폴더 완전 준비
```

---

## 🎯 Phase별 확장 계획
### Phase 1 (완료): Service Abstraction
### Phase 1 (현재): Service Abstraction
```
✅ service.create()
✅ service-provision()
✅ boilerplate-generate()
```

### Phase 2: AI Friendly APIs
```
api.get/post/patch/delete
db.insert/query/update/delete
file.upload/download/delete
auth.login/logout/verify
task.create/wait/retry
```

### Phase 3: Service Templates
```
shop.create()          ← E-commerce 템플릿
crm.create()           ← CRM 템플릿
blog.create()          ← 블로그 템플릿
community.create()     ← 커뮤니티 템플릿
```

### Phase 4: Intelligence Layer
```
agent.auto-scale()
agent.optimize-cost()
agent.health-check()
agent.suggest()
```

### Phase 5: Marketplace
```
Service Registry
Service Discovery
Cross-Service API
```

---

## 🔗 의존성

```
Hive Platform
   ↓
FreeLang v11.6.19
   ├─ akl-lib (req.fl, auth.fl, db.fl, html-escape.fl)
   └─ bootstrap.js (실행 환경)

   ↓
PM2 (프로세스 관리)

   ↓
Node.js (v22.22.3)

   ↓
Linux (OS)
```

---

## 📊 설계 원칙

### 1. 자동화 우선
```
수동으로 해야 할 일 → 자동화 → 플랫폼에 통합
```

### 2. AI 친화적
```
AI가 서비스 로직만 작성 → 나머지는 자동
```

### 3. 독립성
```
각 서비스 = 독립 폴더 + 독립 포트 + 독립 DB
```

### 4. 단순성
```
복잡한 설정 → 한 줄 함수 호출로 축약
```

### 5. 확장성
```
1개 앱 = 1시간
10개 앱 = 10시간
100개 앱 = 100시간 (선형 확장)
```

---

## 📞 아키텍처 결정사항

### Q: 왜 .projectrc.json 필요한가?
**A**: AI와 플랫폼이 프로젝트 정보를 빠르게 파악. PM2가 명령어 참조.

### Q: 왜 FREEDOC.fds도 필요한가?
**A**: 상태 추적 + 다음 단계 명확화. 표준 포맷.

### Q: 왜 Type A/B/C 구분하는가?
**A**: 각 타입별 최적화된 템플릿. 개발 속도 향상.

### Q: 왜 포트를 자동할당하는가?
**A**: 포트 충돌 방지 + 중앙 관리. 포트 레지스트리 활용.

### Q: 왜 PM2 사용하는가?
**A**: 프로세스 관리 표준화. 자동 재시작 + 모니터링.

---

**최종 수정**: 2026-05-23  
**다음**: [README.md](README.md) 또는 [QUICK_START.md](QUICK_START.md)
