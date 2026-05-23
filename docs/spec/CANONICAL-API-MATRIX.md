# 📊 CANONICAL-API-MATRIX.md

**Purpose**: Canonical API의 구현 상태를 명확히 하는 단일 소스  
**Authority**: CANONICAL-API.md + 사용자 의사결정  
**Updated**: 2026-05-23  
**Scope**: Alpha Phase 1 (v1.0 Release 까지)

---

## 🎯 핵심 결정 (5가지 의사결정 항목)

### 1️⃣ db.transaction
- **상태**: ❓ **의사결정 필요**
- **Canonical에**: ❌ 없음
- **SPEC-008에서**: ✅ 사용 중
- **질문**: v1.0 Alpha에서 제공할 것인가?
  - **YES** → db 섹션에 추가, "Planned (v1.0)"
  - **NO** → db.transaction 제거, "Future (v1.1)"

**제안**: 원자성이 필요한 경우 수동 롤백으로 처리 (향후 추가)
**판정**: ⏳ **Future (v1.1)**

---

### 2️⃣ storage.url
- **상태**: ❓ **의사결정 필요**
- **Canonical에**: ❌ 없음 (storage.upload는 있지만 :url만 반환)
- **SPEC-008에서**: ✅ "storage.url로 파일 접근" 예시
- **질문**: 별도 함수 필요한가, 아니면 storage.upload 반환값에 :url 포함?

**제안**: storage.upload 반환값에 :url 포함 (별도 함수 불필요)
**판정**: ✅ **Implemented (in storage.upload)**

---

### 3️⃣ route.ws (WebSocket)
- **상태**: ❓ **의사결정 필요**
- **Canonical에**: ❌ 없음
- **SPEC-008에서**: ✅ "실시간 채팅" 예시에서 사용
- **질문**: WebSocket 지원할 것인가?

**제안**: Alpha는 HTTP polling으로 대체, WebSocket은 v1.1에서
**판정**: ⏳ **Future (v1.1)**

---

### 4️⃣ deploy() 테스트 검증 강도
- **SPEC-006**: test = SHOULD (선택)
- **SPEC-008**: "자동으로 테스트 실행" (필수처럼)
- **질문**: 배포 자동 검증에 테스트를 포함할 것인가?

**제안**: 테스트 커버리지 80% 이상이면 검증 skip 가능 (SHOULD)
**판정**: ✅ **Aligned with SPEC-006 (SHOULD)**

---

### 5️⃣ Agent API
- **상태**: ❓ **의사결정 필요**
- **Canonical에**: ❌ 없음
- **SPEC-008에서**: ❌ 없음 (task로 대체)
- **질문**: Agent API는 구현 대상인가?

**제안**: Task API로 충분 (에이전트는 별도 서비스)
**판정**: ❌ **Out of Scope (use task API instead)**

---

## 📋 API 상태 매트릭스

| API 그룹 | 함수 | Alpha v1.0 | v1.0 | v1.1+ | 비고 |
|---------|------|----------|------|-------|------|
| **Service** | service.create | ✅ | ✅ | ✅ | Canonical |
| | service.list | ✅ | ✅ | ✅ | Canonical |
| | service.status | ✅ | ✅ | ✅ | Canonical |
| | service.delete | ✅ | ✅ | ✅ | Canonical |
| **Deploy** | deploy | ✅ | ✅ | ✅ | Canonical |
| | rollback | ✅ | ✅ | ✅ | Canonical |
| | deploy.validate | ✅ | ✅ | ✅ | Canonical |
| **Route** | route.get | ✅ | ✅ | ✅ | Canonical |
| | route.post | ✅ | ✅ | ✅ | Canonical |
| | route.patch | ✅ | ✅ | ✅ | Canonical |
| | route.delete | ✅ | ✅ | ✅ | Canonical |
| | route.middleware | ✅ | ✅ | ✅ | Canonical |
| | route.ws | ❌ | ❌ | ✅ | **Future (v1.1)** |
| **Database** | db.table | ✅ | ✅ | ✅ | Canonical |
| | db.insert | ✅ | ✅ | ✅ | Canonical |
| | db.query | ✅ | ✅ | ✅ | Canonical |
| | db.first | ✅ | ✅ | ✅ | Canonical |
| | db.list | ✅ | ✅ | ✅ | Canonical |
| | db.update | ✅ | ✅ | ✅ | Canonical |
| | db.delete | ✅ | ✅ | ✅ | Canonical |
| | db.transaction | ❌ | ❌ | ✅ | **Future (v1.1)** |
| **Storage** | storage.upload | ✅ | ✅ | ✅ | + :url in response |
| | storage.download | ✅ | ✅ | ✅ | Canonical |
| | storage.delete | ✅ | ✅ | ✅ | Canonical |
| | storage.list | ✅ | ✅ | ✅ | Canonical |
| | storage.url | ✅* | ✅* | ✅* | **Implemented (in upload :url)** |
| **Auth** | auth.register | ✅ | ✅ | ✅ | Canonical |
| | auth.login | ✅ | ✅ | ✅ | Canonical |
| | auth.verify | ✅ | ✅ | ✅ | Canonical |
| | auth.user | ✅ | ✅ | ✅ | Canonical |
| **Task** | task.create | ✅ | ✅ | ✅ | Canonical |
| | task.schedule | ✅ | ✅ | ✅ | Canonical |
| | task.wait | ⚠️ | ✅ | ✅ | *Alpha: 권장 안 함 |
| | task.retry | ✅ | ✅ | ✅ | Canonical |
| **Mail** | mail.send | ✅ | ✅ | ✅ | Canonical |
| | mail.queue | ✅ | ✅ | ✅ | Canonical |
| | mail.schedule | ✅ | ✅ | ✅ | Canonical |
| **Monitor** | monitor.status | ✅ | ✅ | ✅ | Canonical |
| | monitor.logs | ✅ | ✅ | ✅ | Canonical |
| | monitor.metrics | ✅ | ✅ | ✅ | Canonical |
| **Agent** | (proposed) | ❌ | ❌ | ❌ | **Out of Scope (use Task)** |

---

## 🔍 상세 결정사항

### database.transaction (Future v1.1)

```
현재: 없음
Alpha: (db.transaction 사용 금지)
v1.0: 단일 트랜잭션만 지원
v1.1: 중첩 트랜잭션, 격리 수준 제어
```

**대안 (Alpha)**:
```lisp
;; ❌ 이렇게 하지 말 것
(db.transaction
  (db.insert "users" ...)
  (db.insert "logs" ...))

;; ✅ 이렇게 하기 (수동 롤백)
(let [$user-id (db.insert "users" ...)]
  (if (error? (db.insert "logs" ...))
    (do
      (db.delete "users" $user-id)
      (error "Failed"))))
```

---

### storage.url (Implemented in upload)

```
현재: storage.upload는 {:url :size :created-at} 반환
질문: storage.url이 별도 함수 필요?

결정: 필요 없음. storage.upload 반환값에 :url 포함
```

**사용 패턴**:
```lisp
;; ✅ 올바른 패턴
(let [$result (storage.upload "tenant-1" "file.txt" $data)]
  (let [$url (get $result "url")]
    (insert-to-db $url)))

;; ❌ 금지 (함수 없음)
(storage.url "tenant-1" "file.txt")
```

---

### route.ws (Future v1.1)

```
현재: 없음 (HTTP only)
Alpha: WebSocket 불지원
v1.0: HTTP polling으로 대체
v1.1: 네이티브 WebSocket 추가
```

**Alpha에서 실시간 기능 구현**:
```lisp
;; ❌ 불가능 (아직)
(route.ws "/chat" handle-ws)

;; ✅ 대체 패턴: HTTP polling
(route.post "/chat/messages" (fn [$req]
  (let [$msgs (db.query "SELECT * FROM messages WHERE id > ?" [$last-id])]
    {:status 200 :body $msgs})))

;; 클라이언트는 setInterval()로 1초마다 폴링
```

---

### deploy() 테스트 강도 (SPEC-006과 정렬)

```
SPEC-006 정의: test = SHOULD (선택)
SPEC-008 전문: "자동 실행" (혼란)

결정: SPEC-006 우선 (테스트는 선택)
      커버리지 80% 달성 시 테스트 skip 허용
```

**배포 검증 흐름 (최종)**:
```
1. [VALIDATING]
   - Syntax check (MUST)
   - Security check (MUST)
   
2. [TESTING] (SHOULD)
   - Unit tests 실행
   - Coverage 확인 (커버리지 < 80%면 경고)
   - Skip 가능 (사용자 선택)
   
3. [PACKAGING] (MUST)
   - Build artifact 생성
   
4. [DEPLOYING] (MUST)
   - Runtime 시작
   
5. [HEALTHCHECK] (MUST)
   - Health 검증
```

---

### Agent API (Out of Scope)

```
제안: 별도 API 불필요, Task API로 충분

이유:
1. task.create로 에이전트 작업 정의
2. task.schedule로 반복 실행
3. task.wait로 결과 기다리기

향후 (v1.1+): 특화된 agent.* API 추가 가능
```

---

## ✅ SPEC/구현 정합성 규칙 (STEP-006B)

모든 SPEC/가이드는 **이 매트릭스를 따름**:

### MUST (모든 SPEC 준수)
1. **SPEC-004**: CANONICAL-API.md에 있는 API만 사용
2. **SPEC-006**: Deploy Pipeline은 테스트를 SHOULD로
3. **SPEC-007**: 구현 상태를 명확히 (Alpha/Planned/Future 배지)
4. **SPEC-008**: 존재하지 않는 API 예시 금지

### SHOULD (일관성)
1. 각 패턴에 버전 배지 추가 (🟢 Alpha / 🟡 Planned / 🔵 Future)
2. 지원되지 않는 패턴은 대안 제시
3. 충돌하는 부분은 이 매트릭스 참고

---

## 📅 다음 단계

### STEP-006A (현재)
✅ **CANONICAL-API-MATRIX.md 작성** (완료)

### STEP-006B (다음)
- [ ] SPEC-006 정렬 (테스트 강도)
- [ ] SPEC-007 정렬 (구현 상태 배지)
- [ ] SPEC-008 정렬 (API 예시 정정 + 배지)
- [ ] SPEC-004 정렬 (task.wait 주의사항)

### STEP-006C
- [ ] Capability Matrix 동기화

### STEP-007
- [ ] service.create() MVP 구현 시작

---

**작성자**: Claude (AI) + Jindol Kim (Architecture)  
**검수**: CANONICAL-API.md + 사용자 의사결정  
**권한**: Platform-wide enforcement
