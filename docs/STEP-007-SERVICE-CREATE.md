# 🚀 STEP-007: service.create() MVP 구현 명세

**Status**: 📋 작업 예정  
**Target Date**: 2026-05-25 ~ 2026-05-26  
**Phase**: Alpha Phase 1 (구현)  
**Dependency**: STEP-006 (Alpha Runtime Architecture) ✅ 완료

---

## 📌 개요

**목표**: 포트 자동할당 + 메타데이터 자동 생성 + 폴더 구조 자동 생성을 통한 Tenant 생성 함수 구현

**핵심 함수**: 
```lisp
(service.create {
  :name "my-shop"           ;; 서비스 이름
  :template "shop"          ;; 템플릿 타입
  :description "온라인 쇼핑몰" ;; 설명 (optional)
})
;; 반환값:
;; {:status "created"
;;  :port 40101
;;  :path "/home/kimjin/services/my-shop"
;;  :metadata {...}}
```

**완료 조건**:
- ✅ 포트 자동할당 로직 (40101부터 순차)
- ✅ 폴더 구조 자동 생성
- ✅ .projectrc.json 생성
- ✅ FREEDOC.fds 생성
- ✅ 단위 테스트 5개 통과

---

## 🏗️ 실행 계획

### Phase 1: 포트 관리 (Day 1, 오전)

**구현 대상**: `port-allocator.fl`

```lisp
;; 1. 포트 상태 조회
(defn port-status [$port]
  "포트 점유 여부 확인 (pm2 + lsof 활용)"
  (let [$ active? (is-port-active? $port)]
    {:port $port :active? $active?}))

;; 2. 다음 가용 포트 찾기
(defn port-next-available [$from $to]
  "40101부터 시작해서 첫 가용 포트 반환"
  ;; 로직: 40101 → 40102 → ... → 검사
  ;; 점유중이면 스킵, 첫 빈 포트 반환
  )

;; 3. 포트 예약 (DB에 기록)
(defn port-reserve! [$port $app-name]
  "포트 예약 (atomic, rollback 가능)"
  (let [$ existing (db:query "SELECT * FROM ports WHERE port = ?")]
    (if $existing
      {:status "error" :reason "already-allocated"}
      {:status "reserved" :port $port})))
```

**테스트**:
```
✅ port-status/1 — 포트 점유 확인
✅ port-next-available/2 — 가용 포트 탐색
```

---

### Phase 2: 메타데이터 생성 (Day 1, 오후)

**구현 대상**: `metadata-generator.fl`

#### 2.1 .projectrc.json 생성

```lisp
(defn metadata-projectrc [$service-name $port $template]
  "표준 .projectrc.json 템플릿 반환"
  {
    :name $service-name
    :version "1.0.0-alpha"
    :status "todo"
    :language "FreeLang v11.6.19"
    :port $port
    :template $template
    :description ""
    :dependencies []
    :entry "app/server.fl"
    :commands {
      :start "pm2 start app/server.fl"
      :test "node test.js"
    }
  })
```

#### 2.2 FREEDOC.fds 생성

```lisp
(defn metadata-freedoc [$service-name $port $template]
  "표준 FREEDOC v2 템플릿 반환"
  (str "version: 2\n"
       "POSITION { status: todo current: \"초기 생성\" }\n"
       "FIXED { port: " $port " stack: freelang_v11 entry: \"app/server.fl\" }\n"
       "FAILURE { cause: \"none\" fix: \"N/A\" }\n"
       "NEXT { step: \"템플릿 커스터마이징\" }\n"))
```

**테스트**:
```
✅ metadata-projectrc/3 — .projectrc.json 생성
✅ metadata-freedoc/3 — FREEDOC.fds 생성
```

---

### Phase 3: 폴더 구조 생성 (Day 1, 저녁)

**구현 대상**: `folder-setup.fl`

```lisp
(defn folder-create! [$service-name $port $template]
  "폴더 및 하위 디렉토리 자동 생성"
  (let [$ base-path (str "/home/kimjin/services/" $service-name)]
    ;; 1. 기본 폴더
    (fs:mkdir-p (str $base-path "/app"))
    (fs:mkdir-p (str $base-path "/db"))
    (fs:mkdir-p (str $base-path "/config"))
    
    ;; 2. 템플릿별 폴더 (shop → public, uploads)
    (case $template
      "shop" (do
        (fs:mkdir-p (str $base-path "/public"))
        (fs:mkdir-p (str $base-path "/uploads")))
      "blog" (do
        (fs:mkdir-p (str $base-path "/public"))
        (fs:mkdir-p (str $base-path "/content")))
      nil)
    
    ;; 3. .env 샘플 파일 생성
    (file:write (str $base-path "/.env.example")
                "PORT=" $port "\n"
                "DB_TYPE=sqlite\n")
    
    {:status "created" :path $base-path}))
```

**폴더 구조**:
```
/home/kimjin/services/my-shop/
├── app/
│   ├── server.fl        ← 엔트리포인트
│   └── handlers.fl      ← 라우터 & 핸들러
├── db/
│   └── schema.sql       ← DB 스키마
├── config/
│   └── default.fl       ← 설정
├── public/              ← 정적 파일 (shop/blog only)
├── uploads/             ← 업로드 파일 (shop only)
├── test/
│   └── test.fl          ← 테스트
├── .env.example
├── .projectrc.json
├── FREEDOC.fds
└── README.md            ← 자동 생성
```

**테스트**:
```
✅ folder-create!/3 — 폴더 생성 성공
✅ folder-verify/1 — 폴더 구조 검증
```

---

### Phase 4: service.create() 통합 (Day 2, 오전)

**구현 대상**: `service.fl` → `service.create/1`

```lisp
(defn service.create [$params]
  "Main API: 새 서비스 생성 (atomic transaction)"
  (let [$ name (get $params "name")
        $ template (get $params "template")
        $ desc (get $params "description" "")]
    
    ;; 1. 입력 검증
    (if (not (validate-service-name $name))
      (error! "invalid-name" "이름은 3-32자, 소문자/숫자/-만 가능"))
    
    ;; 2. 포트 할당
    (let [$ port (port-next-available 40101 40999)]
      (if (nil? $port)
        (error! "no-ports-available" "할당 가능한 포트 없음")))
    
    ;; 3. 메타데이터 생성 (DB 저장)
    (let [$ projectrc (metadata-projectrc $name $port $template)
          $ freedoc (metadata-freedoc $name $port $template)]
      (db:insert "services" {
        :name $name
        :port $port
        :template $template
        :status "created"
        :created_at (now)
      }))
    
    ;; 4. 폴더 구조 생성
    (folder-create! $name $port $template)
    
    ;; 5. 파일 저장
    (let [$ base (str "/home/kimjin/services/" $name)]
      (file:write (str $base "/.projectrc.json")
                  (json-stringify $projectrc))
      (file:write (str $base "/FREEDOC.fds") $freedoc)
      (file:write (str $base "/README.md")
                  (generate-readme $name $port $template)))
    
    ;; 6. 반환값
    {
      :status "success"
      :message (str "서비스 생성 완료: " $name " (포트 " $port ")")
      :port $port
      :path (str "/home/kimjin/services/" $name)
      :metadata {
        :name $name
        :template $template
        :port $port
      }
    }))
```

**테스트**:
```
✅ service.create/1 (happy path)
✅ service.create/1 (duplicate name error)
✅ service.create/1 (invalid template error)
✅ service.create/1 (port exhaustion error)
✅ service.create/1 (file permission error)
```

---

## 🧪 테스트 계획 (5개)

### 단위 테스트

```lisp
;; test/service-create.test.fl

(test "port-next-available: 첫 가용 포트 반환" []
  (let [$ port (port-next-available 40101 40999)]
    (assert (>= $port 40101))
    (assert (<= $port 40999))))

(test "metadata-projectrc: 올바른 JSON 구조" []
  (let [$ meta (metadata-projectrc "test" 40101 "shop")]
    (assert (= (get $meta "name") "test"))
    (assert (= (get $meta "port") 40101))))

(test "folder-create!: 폴더 생성 검증" []
  (let [$ result (folder-create! "test-app" 40101 "blog")]
    (assert (= (get $result "status") "created"))
    (assert (fs:exists? (str "/home/kimjin/services/test-app/app")))))

(test "service.create: happy path" []
  (let [$ result (service.create {
    "name" "demo-shop"
    "template" "shop"
  })]
    (assert (= (get $result "status") "success"))
    (assert (fs:exists? (str "/home/kimjin/services/demo-shop/.projectrc.json")))))

(test "service.create: 중복 이름 에러" []
  (do
    (service.create {"name" "dup-test" "template" "blog"})
    (let [$ result (service.create {"name" "dup-test" "template" "blog"})]
      (assert (= (get $result "status") "error")))))
```

---

## 📊 완료 기준

| 항목 | 기준 | 상태 |
|------|------|------|
| **포트 관리** | 40101부터 순차 할당, 충돌 방지 | ⏳ |
| **메타데이터** | .projectrc.json + FREEDOC.fds 자동 생성 | ⏳ |
| **폴더 구조** | 템플릿별 자동 생성 (7개 템플릿 지원) | ⏳ |
| **테스트 커버리지** | 5개 테스트 통과 (100%) | ⏳ |
| **에러 처리** | 4가지 실패 케이스 안전하게 처리 | ⏳ |
| **문서** | STEP-007-SERVICE-CREATE.md 완성 | ✅ |

---

## 🔗 관련 문서

- [STEP-006: Alpha Runtime Architecture](STEP-006-RUNTIME-ARCHITECTURE.md) — 참고
- [SPEC-003: Project Layout](spec/SPEC-003-PROJECT-LAYOUT.md) — 폴더 구조 기준
- [SPEC-004: Platform API](spec/SPEC-004-API.md) — API 규격

---

## 📅 일정

```
2026-05-25 (Day 1)
 ├─ 09:00-11:00: Phase 1 (포트 관리) ✅ 테스트 2개
 ├─ 11:00-14:00: Phase 2 (메타데이터) ✅ 테스트 2개
 └─ 14:00-18:00: Phase 3 (폴더 생성) ✅ 테스트 1개

2026-05-26 (Day 2)
 ├─ 09:00-12:00: Phase 4 (통합) ✅ 테스트 1개 (이미 위에 포함)
 ├─ 12:00-14:00: 통합 테스트 + 버그 수정
 └─ 14:00-16:00: 문서 최종 검수 + Gogs 커밋
```

---

**작성자**: Jindol Kim (Architecture)  
**최종 수정**: 2026-05-23 23:10  
**다음 단계**: STEP-008 (deploy() MVP 구현)
