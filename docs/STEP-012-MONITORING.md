# STEP-012: Monitoring System (모니터링)

**목표**: 서비스 상태 실시간 모니터링 및 대시보드 제공

**버전**: Alpha v1.0  
**상태**: Specification  
**구현**: FreeLang v11.7.11  
**파일**: `platform/monitoring.fl`  

---

## 핵심 기능

### 1. 주기적 헬스 체크

```fl
(monitoring.start interval-ms)
→ {
  "monitor_id" "monitor-1"
  "status" "running"
  "interval_ms" 30000
  "checks_count" 12345
  "started_at" "2026-05-24T10:30:00Z"
}
```

**기능**:
- 30초마다 헬스 체크 실행 (기본값, 설정 가능)
- 모든 서비스 상태 수집
- 메트릭 히스토리 저장 (최근 1000개)
- 임계값 초과 시 알림

### 2. 메트릭 수집

```fl
(monitoring.get-metrics)
→ {
  "timestamp" "2026-05-24T10:30:00Z"
  "services" [
    {
      "app_name" "blog"
      "status" "healthy"
      "uptime_sec" 3600
      "request_count" 1250
      "error_count" 3
      "avg_response_time_ms" 145
    }
  ]
  "system" {
    "memory_percent" 45.2
    "disk_percent" 62.1
    "cpu_percent" 28.5
    "load_average" [0.8, 1.2, 1.5]
  }
}
```

**메트릭 타입**:
- **서비스**: 상태, 업타임, 요청 수, 에러 수, 응답 시간
- **시스템**: 메모리, 디스크, CPU, 로드 평균
- **타임시리즈**: 각 메트릭의 히스토리 (1분, 5분, 1시간 단위 집계)

### 3. 알림 시스템

```fl
(monitoring.add-alert type config)
→ {
  "alert_id" "alert-1"
  "type" "threshold|anomaly|service-down"
  "status" "active"
  "created_at" "2026-05-24T10:30:00Z"
}
```

**알림 타입**:
- `threshold`: 임계값 초과 (메모리 > 85%, 응답시간 > 5000ms)
- `anomaly`: 비정상 패턴 감지 (평균에서 3σ 이상)
- `service-down`: 서비스 다운 감지 (3회 연속 실패)

### 4. 로그 수집

```fl
(monitoring.collect-logs app-name)
→ {
  "app_name" "blog"
  "log_file" "/var/log/pm2/blog.log"
  "size_bytes" 1024000
  "last_100_lines" [
    "[2026-05-24 10:30:00] INFO: ...",
    "[2026-05-24 10:29:59] ERROR: ...",
    ...
  ]
  "error_count_recent" 5
}
```

### 5. 대시보드 HTTP 엔드포인트

```fl
;; GET /api/monitoring/status
→ {
  "overall_status" "healthy|warning|critical"
  "services_healthy" 9
  "services_unhealthy" 1
  "last_check" "2026-05-24T10:30:00Z"
  "next_check" "2026-05-24T10:30:30Z"
}

;; GET /api/monitoring/metrics
→ {
  "services" [...],
  "system" {...},
  "timeline" {...}
}

;; GET /api/monitoring/alerts
→ [
  {"alert_id" "alert-1", "type" "threshold", "message": "...", "created_at": "..."}
]
```

---

## API 명세

### monitoring.start

```
Input:  interval-ms (optional, default 30000)
Output: {monitor-info}
Throws: MONITOR_ALREADY_RUNNING
```

**구현**:
```fl
(defn monitoring.start [&optional [$interval 30000]]
  (if (monitor-is-running?)
    (throw {:error "MONITOR_ALREADY_RUNNING"
            :message "Monitor is already running"}))

  (let [
    $monitor-id (str "monitor-" (now-ms))
    $registry {
      "monitor_id" $monitor-id
      "status" "running"
      "interval_ms" $interval
      "checks_count" 0
      "started_at" (now-ms)
      "metrics" []
    }
  ]
    ;; 1. Save registry
    (monitoring-save-registry $registry)

    ;; 2. Start periodic health checks (background loop)
    (monitoring-loop $monitor-id $interval)

    ;; 3. Return monitor info
    {
      "monitor_id" $monitor-id
      "status" "running"
      "interval_ms" $interval
      "message" "Monitoring started"
    }))
```

### monitoring.stop

```
Input:  None
Output: {stop-info}
Throws: MONITOR_NOT_RUNNING
```

### monitoring.get-status

```
Input:  None
Output: {current-status}
Throws: None
```

**구현**:
```fl
(defn monitoring.get-status []
  (let [$registry (monitoring-read-registry)]
    (if (nil? $registry)
      {
        "status" "not-running"
        "message" "No active monitor"
      }
      {
        "monitor_id" (get $registry "monitor_id")
        "status" (get $registry "status")
        "interval_ms" (get $registry "interval_ms")
        "checks_count" (get $registry "checks_count")
        "uptime_sec" (/ (- (now-ms) (get $registry "started_at")) 1000)
        "last_check" (or (get (first (reverse (get $registry "metrics"))) "timestamp")
                        "never")
      })))
```

### monitoring.get-metrics

```
Input:  None
Output: {metrics-snapshot}
Throws: None
```

### monitoring.add-alert

```
Input:  type (string), config (map)
Output: {alert-info}
Throws: MONITOR_ALERT_INVALID
```

### monitoring.get-alerts

```
Input:  None
Output: [alert-array]
Throws: None
```

### monitoring.collect-logs

```
Input:  app-name (string)
Output: {log-info}
Throws: MONITOR_APP_NOT_FOUND
```

---

## 데이터 저장소

### Registry 형식

```json
{
  "monitor_id": "monitor-1234567890",
  "status": "running|stopped",
  "interval_ms": 30000,
  "checks_count": 12345,
  "started_at": 1234567890000,
  "metrics": [
    {
      "timestamp": 1234567890000,
      "services": [...],
      "system": {...}
    },
    ...
  ],
  "alerts": [
    {
      "alert_id": "alert-1",
      "type": "threshold",
      "config": {...},
      "status": "active|resolved",
      "created_at": 1234567890000
    },
    ...
  ]
}
```

**저장 위치**: `SERVICES_DIR/.monitoring.json`  
**최대 메트릭 수**: 1000개 (가장 오래된 것부터 삭제)

---

## HTTP 엔드포인트

### GET /api/monitoring/status

```json
{
  "overall_status": "healthy",
  "services_healthy": 9,
  "services_unhealthy": 1,
  "system_status": "healthy",
  "last_check": "2026-05-24T10:30:00Z",
  "next_check": "2026-05-24T10:30:30Z",
  "uptime_sec": 3600
}
```

### GET /api/monitoring/metrics

```json
{
  "services": [
    {
      "app_name": "blog",
      "status": "healthy",
      "uptime_sec": 3600,
      "request_count": 1250,
      "error_count": 3
    }
  ],
  "system": {
    "memory_percent": 45.2,
    "disk_percent": 62.1,
    "cpu_percent": 28.5
  },
  "timeline": {
    "memory_1h": [45.0, 45.2, ...],
    "disk_1h": [62.0, 62.1, ...],
    "requests_1m": [20, 22, 19, ...]
  }
}
```

### GET /api/monitoring/alerts

```json
[
  {
    "alert_id": "alert-1",
    "type": "threshold",
    "message": "Memory usage exceeded 85%",
    "severity": "warning|critical",
    "created_at": "2026-05-24T10:30:00Z",
    "resolved_at": null
  }
]
```

### POST /api/monitoring/alerts

```json
{
  "type": "threshold",
  "config": {
    "metric": "memory",
    "operator": ">",
    "threshold": 85
  }
}
```

---

## 에러 코드

| 코드 | HTTP | 의미 |
|------|------|------|
| `MONITOR_ALREADY_RUNNING` | 409 | 모니터가 이미 실행 중 |
| `MONITOR_NOT_RUNNING` | 400 | 모니터가 실행 중이 아님 |
| `MONITOR_APP_NOT_FOUND` | 404 | 앱 정보 없음 |
| `MONITOR_ALERT_INVALID` | 400 | 알림 설정 오류 |

---

## STEP-012와 이전 STEP의 관계

```
STEP-007 (Service Create)
    ↓
STEP-008 (Port Allocation)
    ↓
STEP-009 (PM2 Integration)
    ↓
STEP-010 (Deploy Engine)
    ↓
STEP-011 (Health Check)
    ↓
STEP-012 (Monitoring) ← 지금 여기
```

STEP-012는 Alpha v1.0 **완성**입니다. 이후 Enhancement Phase로 이어집니다:
- Alerting (이메일, Slack, Webhook)
- Dashboard UI (웹 인터페이스)
- Metrics Export (Prometheus 호환)
- Auto-remediation (자동 복구 확대)

---

## 구현 로드맵

- [ ] **Phase 1**: `monitoring.start` / `monitoring.stop` (주기적 체크)
- [ ] **Phase 2**: `monitoring.get-status` / `monitoring.get-metrics` (상태 조회)
- [ ] **Phase 3**: `monitoring.add-alert` / `monitoring.get-alerts` (알림)
- [ ] **Phase 4**: `monitoring.collect-logs` (로그 수집)
- [ ] **Phase 5**: HTTP 엔드포인트 (대시보드 연동)
- [ ] **Phase 6**: Tests (monitoring.test.fl)

---

## 참고

- [STEP-007: Service Create](STEP-007-SERVICE-CREATE.md)
- [STEP-008: Port Allocation](STEP-008-PORT-ALLOCATION-MANAGER.md)
- [STEP-009: PM2 Integration](STEP-009-PM2-INTEGRATION.md)
- [STEP-010: Deploy Engine](STEP-010-DEPLOY-ENGINE.md)
- [STEP-011: Health Check](STEP-011-HEALTH-CHECK.md)
- [FreeLang 함수 레퍼런스](FREELANG-FUNCTION-REFERENCE.md)

---

## Alpha v1.0 완성 기준

**STEP-012 완료 = Hive Alpha v1.0 완성**

| STEP | 상태 | 파일 | 기능 |
|------|------|------|------|
| 007 | ✅ | service.fl | 서비스 생성 |
| 008 | ✅ | port.fl | 포트 할당 |
| 009 | ✅ | pm2.fl | 프로세스 관리 |
| 010 | ✅ | deploy.fl | 배포 오케스트레이션 |
| 011 | ✅ | health.fl | 헬스 체크 |
| 012 | ⏳ | monitoring.fl | 모니터링 |

---

## 다음 단계 (Enhancement Phase v1.1+)

- **Alerting**: 이메일, Slack, 커스텀 Webhook
- **Dashboard**: 웹 UI (React)
- **Metrics Export**: Prometheus, Grafana 호환
- **Auto-remediation**: 실패 자동 복구
- **Log Aggregation**: ELK Stack 통합
- **Performance**: 분석 및 최적화
