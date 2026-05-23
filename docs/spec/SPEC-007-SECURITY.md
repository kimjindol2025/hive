# 🔐 SPEC-007: Security Specification

**Spec-Version**: 1.0.0  
**Status**: Approved  
**Implementation**: Partial (HTTPS, JWT, Basic Auth only)  
**Target**: Hive v1.0  
**Current**: Alpha Phase 1  
**최종 수정**: 2026-05-23  
**중요도**: P0 (Critical)

---

## 원칙

```
1. Secure by Default
   → 모든 서비스는 자동으로 기본 보안이 적용됨
   → AI는 추가 보안 설정 없어도 안전

2. Defense in Depth
   → 여러 계층의 보안
   → 한 계층이 뚫려도 다른 계층이 보호

3. Zero Trust (SHOULD)
   → 모든 요청 검증
   → 내부도 신뢰 안 함

4. Least Privilege (SHOULD)
   → 최소 권한 원칙
   → 각 서비스는 필요한 것만
```

---

## 보안 항목 분류

### 🔴 MUST (필수 — 기본 제공)

```
SEC-001: HTTPS Enforcement
SEC-002: JWT Authentication
SEC-003: XSS Prevention
SEC-004: CSRF Protection
SEC-005: SQL Injection Prevention
SEC-006: Secrets Management (환경변수)
SEC-007: Container Isolation (프로세스)
```

### 🟡 SHOULD (권장 — 설정 가능)

```
SEC-001b: Port Isolation (선택사항)
SEC-002b: MFA / TOTP (사용자 활성화)
SEC-003b: Rate Limiting (설정 가능)
SEC-004b: Audit Logging (90일 보관)
SEC-005b: API Key Management
SEC-006b: Data Encryption at Rest (선택)
```

### 🟢 FUTURE (향후 — 미구현)

```
SEC-FUTURE-1: DNSSEC
SEC-FUTURE-2: Hardware Security Module (HSM)
SEC-FUTURE-3: End-to-End Encryption (E2EE)
SEC-FUTURE-4: Zero-Knowledge Proof
SEC-FUTURE-5: Post-Quantum Cryptography
```

---

## SEC-001: Network Security

### HTTPS Enforcement

**Status**: 🟢 Alpha v1.0에서 구현됨 (Canonical API 포함)

```
❌ HTTP 허용 금지
✅ HTTPS 필수 (TLS 1.2+)

규칙:
- 모든 traffic은 암호화
- 자체 서명 인증서 자동 생성
- 자동 갱신 (Let's Encrypt)
- HTTP → HTTPS 자동 리다이렉트
```

### Port Isolation

**Status**: 🟡 Alpha에서 검증만 제공, v1.0에서 자동 격리 (SHOULD)

```
규칙:
- 각 서비스는 독립 포트 (40200-40299)
- 포트 간 직접 통신 금지
- API Gateway를 통해서만 통신
- 방화벽 자동 설정 (v1.0+)

Alpha: Port 충돌만 감지, 자동 격리는 v1.0
```

### Domain Management

**Status**: 🔵 Future (v1.1+)

```
규칙:
- 각 서비스: subdomain.hive.service.example.com
- 도메인 자동 생성 (v1.1+)
- DNS 자동 설정 (v1.1+)
- DNSSEC 자동 적용 (v1.1+)

Alpha: 도메인 기능 미구현, 포트 기반 접근만
```

---

## SEC-002: Authentication & Authorization

### JWT (JSON Web Tokens)

**Status**: 🟢 Alpha v1.0에서 구현됨 (Canonical API 포함)

```
규칙:
- auth.login() → JWT 토큰 생성
- JWT secret: 자동 생성 (강력한 난수)
- TTL: 24시간 (default, 설정 가능)
- Refresh token: 7일
- 서명: HS256 (HMAC-SHA256)

예:
(let [token (auth.login "user@example.com" "password")]
  ;; token = "eyJhbGc..."
  (auth.verify token))  ;; → user data
```

### Session Management

**Status**: 🟡 Alpha에서 기본값만, v1.0에서 완전 지원 (SHOULD)

```
규칙:
- 세션 쿠키: HttpOnly + Secure + SameSite=Strict
- 세션 저장소: 서비스별 격리된 Redis/Memory
- 중복 로그인 방지
- 동시 세션 제한 (기본 3개)

Alpha: 기본값 제공, v1.0: 커스터마이징 가능
```

### Role-Based Access Control (RBAC)

**Status**: 🟡 v1.0 Release부터 완전 지원 (SHOULD)

```
기본 역할:
- admin: 모든 권한
- user: 자신의 데이터만
- guest: 읽기 전용

규칙:
(defn handle-admin [$req]
  (if (not (has-role? $req "admin"))
    (error 403 "Forbidden")
    (process-request $req)))

Alpha: 없음, v1.0: 기본 3개 역할 자동 생성
```

---

## SEC-003: Data Protection

### Encryption at Rest

```
규칙:
- 모든 데이터베이스: AES-256 암호화
- 파일 저장소: AES-256 암호화
- 키 로테이션: 매년
- 키 저장: 별도 보안 저장소 (Vault)
```

### Encryption in Transit

```
규칙:
- TLS 1.2+ 필수
- Forward Secrecy (PFS) 필수
- 약한 cipher suite 제거
- HSTS 헤더 자동 설정
```

### Database Isolation

```
규칙:
- 각 서비스: 독립 데이터베이스
- 크로스 서비스 쿼리 금지
- 서비스 간 데이터 접근 제한
- 격리된 계정으로 접근 (per-service)
```

---

## SEC-004: Input Validation & Sanitization

### XSS Prevention (Cross-Site Scripting)

```
자동 적용:
- HTML 렌더링: html-escape 자동
- JavaScript: js-escape 자동
- URL 파라미터: url-encode 자동

예:
(let [user-input "<script>alert('xss')</script>"]
  (server_html (html-escape user-input)))
  ;; → "&lt;script&gt;..."
```

### CSRF Prevention (Cross-Site Request Forgery)

```
자동 적용:
- 모든 POST/PATCH/DELETE: CSRF 토큰 필수
- 토큰 자동 생성 (60분 TTL)
- 토큰 자동 검증
- SameSite 쿠키 자동 설정

예:
(defn handle-create-post [$req]
  (let [csrf-token (get $req "csrf-token")]
    (if (not (verify-csrf-token csrf-token))
      (error 403 "CSRF token invalid")
      (db.insert "posts" ...))))
```

### SQL Injection Prevention

```
규칙:
- 절대 문자열 연결 금지
- Parameterized Queries 필수
- ORM 또는 안전한 쿼리 빌더 사용

OK:
(db.query "SELECT * FROM users WHERE email = ?" [email])

금지:
(db.query (str "SELECT * FROM users WHERE email = '" email "'"))
```

### Command Injection Prevention

```
규칙:
- 외부 명령어 직접 실행 금지
- 모든 입력 검증
- Allowlist 기반 필터링
```

---

## SEC-005: API Security

### Rate Limiting

**Status**: 🟡 v1.0 Release부터 기본값 제공 (SHOULD)

```
기본:
- 동일 IP: 100 requests/minute
- 동일 사용자: 1000 requests/hour
- 전체: 10000 requests/minute

규칙:
(route.middleware rate-limit-middleware)
;; 자동으로 초과 시 429 응답

Alpha: 미구현, v1.0: 기본값 자동 적용
```

### API Key Management

```
규칙:
- API key: 자동 생성
- Rotation: 매 분기
- 사용 로깅: 전부
- 비활성 키 자동 삭제 (90일)

접근:
(auth.create-api-key "myapp")
;; → "sk_live_..."
```

### CORS (Cross-Origin Resource Sharing)

```
기본:
- 모든 요청 검증
- Origin whitelist 자동 생성
- Preflight 요청 자동 처리
- 자격증명 필요

규칙:
Access-Control-Allow-Origin: https://yourdomain.com
Access-Control-Allow-Credentials: true
```

---

## SEC-006: Infrastructure Security

### Container Isolation

```
규칙:
- 각 서비스: 독립 프로세스 (PM2)
- 메모리 격리
- 파일시스템 격리
- 네트워크 격리
- 리소스 제한 (CPU, Memory)
```

### Secrets Management

```
규칙:
- .env 파일: 자동 생성, 600 권한
- Secrets: 암호화 저장
- 절대 git에 커밋 금지
- Pre-commit 훅: 자동 검사

접근:
(getenv "DATABASE_PASSWORD")
;; 런타임에만 복호화
```

### Logging & Monitoring

```
규칙:
- 모든 접근: 로깅
- 보안 이벤트: 별도 로깅
- 로그 보관: 90일 (최소)
- 로그 암호화: 자동
- 로그 접근: 감사

기록:
- 로그인 성공/실패
- 권한 검사 실패
- 비정상 트래픽
- 설정 변경
```

---

## SEC-007: Application Security

### Dependency Management

```
규칙:
- 모든 의존성 스캔
- 취약점 자동 감지
- 패치 자동 적용
- 라이선스 검증
```

### Code Security

```
규칙:
- 정적 분석 (SAST)
- 의존성 스캔 (SCA)
- 시크릿 스캔
- 코드 리뷰 (배포 전)
```

### Testing

```
규칙:
- 배포 전 모든 테스트 실행
- 보안 테스트 포함
- 성능 테스트 자동
- 커버리지: 최소 80%
```

---

## SEC-008: Compliance & Audit

### Data Privacy

```
규칙:
- GDPR 준수
- 개인정보 삭제 기능 (Right to be forgotten)
- 데이터 내보내기 기능
- 동의 관리 시스템
```

### Audit Trail

```
규칙:
- 모든 작업 기록
- 타임스탬프 필수
- 변경 이력 추적
- 감시자 검토 가능
```

---

## SEC-009: Incident Response

### Detection

```
자동 감지:
- 비정상 트래픽 패턴
- SQL injection 시도
- XSS 시도
- 무차별 공격
- DDoS
```

### Response

```
절차:
1. 알림 발생
2. 자동 차단
3. 관리자 통지
4. 로그 수집
5. 분석 시작
6. 복구
```

---

## SEC-010: Security Checklist

### 배포 전 (Deploy 자동 실행)

```
□ 문법 검사
□ 의존성 스캔
□ 정적 분석
□ 시크릿 스캔
□ 테스트 커버리지 > 80%
□ HTTPS 검증
□ 인증 검증
□ 암호화 검증
□ 로깅 검증
□ 권한 검증
```

### 운영 중 (자동 모니터링)

```
□ 비정상 트래픽 감시
□ 로그 분석
□ 취약점 스캔
□ 패치 적용
□ 백업 검증
□ 키 로테이션
□ 규정 준수
```

---

## 기본값 설정

```
HTTPS:              ✅ 자동 (Let's Encrypt)
TLS 버전:           1.2+
Session Timeout:    24시간
Password Min:       12자
MFA:               ✅ 권장 (기본값 off, 사용자 활성화)
API Rate Limit:     100/min
Log Retention:      90일
Key Rotation:       매 분기
Secret Rotation:    매 월
Backup Frequency:   매 일
Patch Management:   자동 (보안만)
```

---

## 예제: 보안이 적용된 서비스

```fl
;; 모든 보안이 자동으로 적용됨
(service.create "crm" "Customer management")

;; 인증 (자동 보안)
(route.middleware auth-check)

;; DB (자동 암호화)
(db.table "customers" {
  "id" "uuid primary"
  "email" "string unique"
  "password" "string"  ;; 자동 해시
})

;; API (자동 CSRF, 자동 SQL 보안)
(route.post "/customers" create-customer)

;; 배포 (모든 보안 검사 자동)
(deploy)

;; 결과:
;; ✅ HTTPS + TLS 1.2+
;; ✅ JWT 토큰
;; ✅ CSRF 방어
;; ✅ XSS 방어
;; ✅ SQL injection 방어
;; ✅ 데이터 암호화
;; ✅ 로깅 활성화
;; ✅ Rate limiting
;; ✅ 모든 취약점 스캔
```

---

## 보안 관련 문제 보고

```
이메일: security@hive.example.com
PGP Key: 공개
SLA: 48시간 내 확인
```

---

## 다음 SPEC

| SPEC | 제목 |
|------|------|
| 005 | Template Spec |
| 006 | Deploy Spec |
| 008 | AI Developer Guide |

---

**상태**: ✅ APPROVED (2026-05-23)  
**담당**: Security Architect  
**다음 검토**: 2026-06-23

---

## 변경 이력

| 버전 | 날짜 | 변경사항 |
|------|------|---------|
| 1.0 | 2026-05-23 | 초판 작성 |

---

**모든 서비스는 이 명세를 따릅니다.**
