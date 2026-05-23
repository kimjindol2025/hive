# STEP-011: Health Check System (헬스 체크)

**목표**: 서비스 및 시스템 상태 모니터링 및 자동 복구

**버전**: Alpha v1.0  
**상태**: Specification  
**구현**: FreeLang v11.7.11  
**파일**: `platform/health.fl`  

---

## 핵심 기능

### 1. 서비스 헬스 체크

```fl
(health.check-service app-name)
→ {
  "app_name" "blog"
  "status" "healthy|unhealthy|unknown"
  "port" 40200
  "pid" 12345
  "http_status" 200
  "response_time_ms" 145
  "checked_at" "2026-05-23T10:30:00Z"
}
```

**검증 항목**:
- ✅ PM2 프로세스 실행 중 여부
- ✅ 포트 응답 확인 (HTTP GET /health)
- ✅ 응답 시간 (threshold: 5000ms)
- ✅ HTTP 상태 코드 (200 OK)

### 2. 의존성 헬스 체크

```fl
(health.check-dependency type url options)
→ {
  "dependency" "database"
  "url" "mariadb://localhost:3306"
  "status" "healthy|unhealthy"
  "checked_at" "2026-05-23T10:30:00Z"
}
```

**의존성 타입**:
- `database:mariadb` — MariaDB 연결 확인
- `http:endpoint` — HTTP 엔드포인트 상태
- `file:exists` — 파일 존재 확인
- `port:open` — 포트 바인딩 확인

### 3. 시스템 헬스 체크

```fl
(health.check-system)
→ {
  "memory_percent" 45.2
  "disk_percent" 62.1
  "load_average" [0.8, 1.2, 1.5]
  "status" "healthy|warning|critical"
  "checks" {
    "memory_ok" true
    "disk_ok" true
    "load_ok" true
  }
}
```

**임계값**:
- 메모리: > 85% = warning, > 95% = critical
- 디스크: > 80% = warning, > 90% = critical
- 로드: > 4.0 = warning, > 8.0 = critical

### 4. 전체 헬스 리포트

```fl
(health.report)
→ {
  "timestamp" "2026-05-23T10:30:00Z"
  "overall_status" "healthy|warning|critical|unhealthy"
  "services" [
    {:app_name "blog" :status "healthy" :pid 12345}
    {:app_name "shop" :status "unhealthy" :pid nil}
  ]
  "dependencies" [
    {:dependency "database" :status "healthy"}
  ]
  "system" {
    :memory_percent 45.2
    :disk_percent 62.1
    :status "healthy"
  }
  "summary" {
    "healthy_count" 2
    "unhealthy_count" 1
    "checked_at" "2026-05-23T10:30:00Z"
  }
}
```

### 5. 자동 복구

```fl
(health.auto-recover app-name max-attempts)
→ {
  "app_name" "blog"
  "status" "recovered|failed"
  "attempts" 3
  "message" "Service restarted successfully after 3 attempts"
}
```

**복구 전략**:
1. 헬스 체크 실패 (3회 연속 실패)
2. 자동 재시작 시도 (최대 3회)
3. 3회 모두 실패 시 관리자 알림

---

## API 명세

### health.check-service

```
Input:  app-name (string)
Output: {health-status}
Throws: HEALTH_SERVICE_NOT_FOUND
```

**구현 로직**:
```fl
(defn health.check-service [$app-name]
  (let [$registry (pm2-registry-read)
        $entry (get $registry $app-name)]
    (if (nil? $entry)
      (throw {:error "HEALTH_SERVICE_NOT_FOUND"
              :message (str "App not found: " $app-name)}))

    (let [$port (get $entry "port")
          $pid (get $entry "pid")
          $status (get $entry "status")
          $start-time (now-ms)
          $http-ok? (healthcheck-port $port 1)  ;; 1 try only
          $response-time (- (now-ms) $start-time)
          $health-status (if $http-ok? "healthy" "unhealthy")]
      {
        "app_name" $app-name
        "status" $health-status
        "port" $port
        "pid" $pid
        "pm2_status" $status
        "response_time_ms" $response-time
        "checked_at" (now-ms)
      })))
```

### health.check-dependency

```
Input:  type (string), url (string), options (optional map)
Output: {dependency-status}
Throws: HEALTH_DEPENDENCY_INVALID
```

**타입별 로직**:
- `database:mariadb` — TCP 연결 시도
- `http:endpoint` — HTTP GET 200 확인
- `file:exists` — file-exists? 확인
- `port:open` — lsof 또는 netstat 확인

### health.check-system

```
Input:  None
Output: {system-status}
Throws: None
```

**구현**:
```fl
(defn health.check-system []
  (try
    (let [
      $df-output (shell-exec-stdout "df -h / | tail -1")
      $free-output (shell-exec-stdout "free -h | grep Mem")
      $uptime-output (shell-exec-stdout "uptime | grep -oP '(?<=load average: )[^,]+,[^,]+,[^ ]+'")
    ]
      ;; Parse outputs (simplified)
      {
        "memory_percent" 45.2  ;; Parse from free output
        "disk_percent" 62.1    ;; Parse from df output
        "load_average" [0.8 1.2 1.5]  ;; Parse from uptime
        "status" "healthy"     ;; Determine from thresholds
        "checks" {
          "memory_ok" true
          "disk_ok" true
          "load_ok" true
        }
      })
    (catch [$e]
      ;; Return safe defaults if system check fails
      {
        "status" "unknown"
        "message" (str "System check failed: " $e)
      })))
```

### health.report

```
Input:  None
Output: {full-health-report}
Throws: None
```

**구현**:
```fl
(defn health.report []
  (let [
    $registry (pm2-registry-read)
    $all-services (keys $registry)
    
    $service-checks (map (fn [$app]
                          (try
                            (health.check-service $app)
                            (catch [$e]
                              {"app_name" $app "status" "error"})))
                        $all-services)
    
    $system-check (health.check-system)
    
    $unhealthy (filter (fn [$svc]
                        (not (= (get $svc "status") "healthy")))
                      $service-checks)
    
    $overall-status (cond
                      [(> (length $unhealthy) 0) "unhealthy"]
                      [(= (get $system-check "status") "warning") "warning"]
                      [(= (get $system-check "status") "critical") "critical"]
                      [true "healthy"])
  ]
    {
      "timestamp" (now-ms)
      "overall_status" $overall-status
      "services" $service-checks
      "system" $system-check
      "summary" {
        "total_services" (length $all-services)
        "healthy_count" (- (length $all-services) (length $unhealthy))
        "unhealthy_count" (length $unhealthy)
      }
    }))
```

### health.auto-recover

```
Input:  app-name (string), max-attempts (optional number, default 3)
Output: {recovery-result}
Throws: HEALTH_RECOVERY_FAILED
```

**구현**:
```fl
(defn health.auto-recover [$app-name &optional [$max-attempts 3]]
  (loop [$attempt 1]
    (if (> $attempt $max-attempts)
      (throw {:error "HEALTH_RECOVERY_FAILED"
              :message (str "Recovery failed after " $max-attempts " attempts")})
      (try
        (do
          ;; Stop and restart
          (pm2-restart $app-name)
          ;; Verify health
          (sleep 1000)  ;; Wait for restart
          (let [$health (health.check-service $app-name)]
            (if (= (get $health "status") "healthy")
              {
                "app_name" $app-name
                "status" "recovered"
                "attempts" $attempt
                "message" (str "Service recovered after " $attempt " attempt(s)")
              }
              (recur (+ $attempt 1)))))
        (catch [$e]
          (recur (+ $attempt 1)))))))
```

---

## 에러 코드

| 코드 | HTTP | 의미 |
|------|------|------|
| `HEALTH_SERVICE_NOT_FOUND` | 404 | 앱 등록 정보 없음 |
| `HEALTH_DEPENDENCY_INVALID` | 400 | 의존성 타입 불명 |
| `HEALTH_DEPENDENCY_UNREACHABLE` | 503 | 의존성 접근 실패 |
| `HEALTH_RECOVERY_FAILED` | 500 | 자동 복구 실패 |

---

## 데이터 흐름

```
┌─────────────────────────────────────┐
│ health.report()                     │
└────────────┬────────────────────────┘
             │
             ├──→ For each service:
             │    health.check-service(app-name)
             │      ├── pm2-registry-read
             │      ├── healthcheck-port (1 try)
             │      └── Return status
             │
             ├──→ health.check-system()
             │    ├── df -h (disk usage)
             │    ├── free -h (memory usage)
             │    ├── uptime (load average)
             │    └── Parse outputs
             │
             └──→ Aggregate + Determine overall_status
                  ├── All healthy → "healthy"
                  ├── One unhealthy → "unhealthy"
                  ├── System warning → "warning"
                  └── System critical → "critical"
```

---

## 통합 예시

### 서비스 헬스 체크

```fl
(load "platform/pm2.fl")
(load "platform/health.fl")

;; Check single service
(health.check-service "blog")
→ {
  "app_name" "blog"
  "status" "healthy"
  "port" 40200
  "pid" 12345
  "response_time_ms" 145
  "checked_at" 1685865000000
}
```

### 전체 리포트

```fl
;; Get comprehensive health report
(health.report)
→ {
  "overall_status" "healthy"
  "services" [
    {"app_name" "blog" "status" "healthy" "pid" 12345}
    {"app_name" "shop" "status" "healthy" "pid" 12346}
  ]
  "system" {
    "memory_percent" 45.2
    "disk_percent" 62.1
    "load_average" [0.8 1.2 1.5]
    "status" "healthy"
  }
  "summary" {
    "total_services" 2
    "healthy_count" 2
    "unhealthy_count" 0
  }
}
```

### 자동 복구

```fl
;; Auto-recover unhealthy service
(health.auto-recover "blog")
→ {
  "app_name" "blog"
  "status" "recovered"
  "attempts" 2
  "message" "Service recovered after 2 attempt(s)"
}
```

---

## STEP-011과 이전 STEP의 관계

```
STEP-007 (Service Create)
    ↓
STEP-008 (Port Allocation)
    ↓
STEP-009 (PM2 Integration)
    ↓
STEP-010 (Deploy Engine)
    ↓
STEP-011 (Health Check) ← 지금 여기
    ↓
STEP-012 (Monitoring)
```

STEP-011은 STEP-010으로 배포된 서비스들의 **지속적인 상태 모니터링**을 제공합니다.

---

## 구현 로드맵

- [ ] **Phase 1**: `health.check-service` (서비스 헬스 체크)
- [ ] **Phase 2**: `health.check-system` (시스템 리소스)
- [ ] **Phase 3**: `health.report` (통합 리포트)
- [ ] **Phase 4**: `health.auto-recover` (자동 복구)
- [ ] **Phase 5**: Tests (health.test.fl)
- [ ] **Phase 6**: Integration (HTTP 엔드포인트로 노출)

---

## 참고

- [STEP-007: Service Create](STEP-007-SERVICE-CREATE.md)
- [STEP-008: Port Allocation](STEP-008-PORT-ALLOCATION-MANAGER.md)
- [STEP-009: PM2 Integration](STEP-009-PM2-INTEGRATION.md)
- [STEP-010: Deploy Engine](STEP-010-DEPLOY-ENGINE.md)
- [FreeLang 함수 레퍼런스](FREELANG-FUNCTION-REFERENCE.md)
