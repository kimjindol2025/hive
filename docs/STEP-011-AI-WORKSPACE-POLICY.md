# 🔒 STEP-011: AI Workspace Isolation Policy

**Version**: Hive v0.1.0-alpha  
**Status**: Draft (Operational Policy)  
**Updated**: 2026-05-24

---

## 목적

AI가 작업할 때, 각 실행 주체가 자기 구역만 사용하도록 강제한다.

---

## 정책 요약

1. 모든 AI 실행은 `agent_id`를 가진다.
2. 작업 경로는 `(tenant_id, agent_id, session_id)`로 분리한다.
3. 기본 권한은 자기 워크스페이스 `rw`, 타 워크스페이스 `deny`다.
4. 프로세스/로그/큐/캐시도 같은 키로 네임스페이스 분리한다.
5. 세션은 lease + TTL로 회수한다.
6. 모든 액션은 감사 로그로 기록한다.

---

## ID 모델

- `tenant_id`: 서비스/테넌트 식별자
- `agent_id`: AI 실행 주체 식별자
- `session_id`: 개별 실행 세션 식별자

권장 키:

```text
scope_key = tenant_id + ":" + agent_id + ":" + session_id
```

---

## 워크스페이스 경로

```text
/workspace/{tenant_id}/{agent_id}/{session_id}
```

예:

```text
/workspace/shop/agt_01JX.../sess_01JX...
```

---

## 접근 제어 규칙

- Allow: 자기 `scope_key` 경로 read/write
- Deny: 타 `scope_key` 경로 접근
- Shared 데이터 필요 시 explicit grant (기본 read-only)

---

## 리소스 네임스페이스

동일 `scope_key`로 분리:

- Process: `proc:{scope_key}`
- Queue: `queue:{scope_key}`
- Cache: `cache:{scope_key}`
- Logs: `logs:{scope_key}`

---

## 세션 수명주기

1. 세션 시작 시 lease 획득
2. heartbeat 갱신
3. heartbeat timeout 시 TTL 만료
4. 만료 시 워크스페이스/락 회수

---

## 감사 로그 (필수)

각 이벤트 필드:

- `who`: agent_id
- `where`: tenant_id, session_id
- `what`: action
- `when`: timestamp
- `result`: success/fail

---

## 운영 게이트

PASS 조건:

1. 타 워크스페이스 접근 차단 검증
2. TTL 만료 후 세션 회수 검증
3. 감사 로그 필드 5종 누락 없음

