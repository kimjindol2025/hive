;; ============================================================
;; STEP-009: PM2 Integration (Process Manager)
;; Service deployment + process lifecycle management
;; ============================================================

## Overview

STEP-009 implements PM2 integration layer for service deployment, process lifecycle management, and operational monitoring. This is the final layer of Alpha Phase 1, connecting service metadata (STEP-007) and port allocation (STEP-008) to actual process management.

| Aspect | Value |
|--------|-------|
| **Status** | Alpha v1.0 |
| **Dependencies** | STEP-007 (service.create), STEP-008 (port.allocate) |
| **Language** | FreeLang v11.6.19 |
| **File** | platform/pm2.fl |
| **Tests** | platform/pm2.test.fl |

---

## API Surface (from CANONICAL-API-MATRIX)

### Required Functions

| Function | Signature | Status |
|----------|-----------|--------|
| `pm2.start` | (service-name, path, port) → success/fail | Alpha v1.0 |
| `pm2.stop` | (service-name) → success/fail | Alpha v1.0 |
| `pm2-restart` | (service-name) → success/fail | Alpha v1.0 |
| `pm2.status` | () → status-object | Alpha v1.0 |
| `pm2-logs` | (service-name) → log-lines | Alpha v1.0 |

---

## Design Principles

### 1. PM2 as Black Box

PM2 is an external process manager. Hive platform interacts via:
- PM2 CLI commands (pm2 start/stop/restart/status/logs)
- JSON registry file (.pm2-registry.json) for state tracking
- Process signals (SIGTERM, SIGKILL)

**Non-requirement**: Hive does NOT manage PM2 installation, configuration, or initialization. This is assumed to be done by deployment automation (Ansible/Terraform).

### 2. Error Contract

All operations follow the pattern:
```
SUCCESS: {:status "started" :service "blog" :pid 1234}
FAILURE: {:error "PM2_START_FAILED" :message "..."}
```

**Throwing vs Returning**:
- `throw {:error "CODE" :message "..."}` for synchronous errors
- `return {:status "..." ...}` for success states

### 3. Health Check Integration

After `pm2.start`, platform MUST verify process is healthy:
```lisp
(let [$port (get $result "port")]
  (if (healthcheck-port $port 5000)  ;; 5 second timeout
    {:status "deployed"}
    {:error "HEALTHCHECK_FAILED"}))
```

---

## Implementation Details

### Constants

```lisp
(define SERVICES_DIR (or (fl-env-get "HIVE_SERVICES_DIR") "./services"))
(define PM2_REGISTRY (str SERVICES_DIR "/.pm2-registry.json"))
(define PM2_COMMAND "/home/kimjin/.npm-global/bin/pm2")
(define PM2_START_TIMEOUT 10000)      ;; 10 seconds
(define PM2_HEALTH_CHECK_TIMEOUT 5000) ;; 5 seconds
(define PM2_HEALTH_RETRIES 3)         ;; Retry 3 times
```

**변경**: PM2_REGISTRY는 환경변수 기반 `SERVICES_DIR` 사용 (하드코딩 제거)

### Function: pm2.start(service-name, path, port)

**Purpose**: Launch service via PM2, verify health, register in local registry

**Input**:
- `service-name`: string (validated by STEP-007)
- `path`: string (full path to executable, e.g., "/services/blog/main.fl")
- `port`: number (from STEP-008)

**Process**:
1. Validate inputs (service name, path exists, port in range)
2. Execute: `pm2 start <path> --name <service-name>`
3. Wait for process startup (max 10s)
4. Extract PID from `pm2 status` output
5. Health check: HTTP GET http://localhost:<port>/health (3 retries, 5s timeout)
6. On success: register in .pm2-registry.json
7. Return: `{:status "started" :service "blog" :pid 1234 :port 40200}`

**Throws** (on failure):
- `PM2_INVALID_SERVICE_NAME` if service name doesn't match validation
- `PM2_PATH_NOT_FOUND` if executable path doesn't exist
- `PM2_PORT_OUT_OF_RANGE` if port invalid
- `PM2_START_FAILED` if `pm2 start` command fails
- `PM2_START_TIMEOUT` if process doesn't appear in `pm2 status` within 10s
- `HEALTHCHECK_FAILED` if health check fails after 3 retries
- `PM2_REGISTRY_WRITE_FAILED` if cannot update registry

**Returns** (on success):
```json
{
  "status": "started",
  "service": "blog",
  "port": 40200,
  "pid": 1234,
  "started_at": "2026-05-23T10:30:45Z"
}
```

### Function: pm2.stop(service-name)

**Purpose**: Stop service via PM2, update registry

**Input**:
- `service-name`: string

**Process**:
1. Validate service exists in registry
2. Execute: `pm2 stop <service-name>`
3. Verify process stopped (check status)
4. Update registry: set status to "stopped"
5. Return success

**Throws**:
- `PM2_PROCESS_NOT_FOUND` if service not registered
- `PM2_STOP_FAILED` if `pm2 stop` command fails
- `PM2_REGISTRY_WRITE_FAILED` if cannot update registry

**Returns** (on success):
```json
{
  "status": "stopped",
  "service": "blog"
}
```

### Function: pm2-restart(service-name)

**Purpose**: Restart service via PM2 (graceful restart with health check)

**Input**:
- `service-name`: string

**Process**:
1. Validate service exists in registry
2. Get port from registry
3. Execute: `pm2 restart <service-name>`
4. Wait for process restart (max 10s)
5. Health check on the registered port
6. Update registry: set status to "running"
7. Return success

**Throws**:
- `PM2_PROCESS_NOT_FOUND` if service not registered
- `PM2_RESTART_FAILED` if `pm2 restart` command fails
- `HEALTHCHECK_FAILED` if health check fails after restart
- `PM2_REGISTRY_WRITE_FAILED` if cannot update registry

**Returns** (on success):
```json
{
  "status": "running",
  "service": "blog"
}
```

### Function: pm2.status()

**Purpose**: Get status of all managed services

**Input**: None

**Process**:
1. Execute: `pm2 status --json` (or parse `pm2 status`)
2. Read registry file
3. Merge PM2 status with registry data
4. Return aggregated object with all services

**Throws**:
- `PM2_STATUS_FAILED` if `pm2 status` command fails
- `PM2_REGISTRY_READ_FAILED` if registry corrupted

**Returns** (on success):
```json
{
  "blog": {
    "status": "running",
    "port": 40200,
    "pid": 1234,
    "memory_mb": 45.2,
    "uptime_seconds": 3600
  },
  "shop": {
    "status": "running",
    "port": 40201,
    "pid": 1235,
    "memory_mb": 52.1,
    "uptime_seconds": 3600
  }
}
```

### Function: pm2-logs(service-name)

**Purpose**: Retrieve recent logs for a service

**Input**:
- `service-name`: string

**Process**:
1. Validate service exists in registry
2. Execute: `pm2 logs <service-name> --lines 100 --nostream`
3. Parse log output (last 100 lines)
4. Return log array

**Throws**:
- `PM2_PROCESS_NOT_FOUND` if service not registered
- `PM2_LOGS_FAILED` if `pm2 logs` command fails

**Returns** (on success):
```json
{
  "service": "blog",
  "lines": [
    "2026-05-23 10:30:45 [info] Service started",
    "2026-05-23 10:30:46 [info] Connected to database",
    ...
  ]
}
```

---

## PM2 Registry Format

Local registry (.pm2-registry.json) tracks services for offline access:

```json
{
  "blog": {
    "service": "blog",
    "port": 40200,
    "path": "/services/blog/main.fl",
    "status": "running",
    "pid": 1234,
    "started_at": "2026-05-23T10:30:45Z",
    "description": "Blog Service"
  },
  "shop": {
    "service": "shop",
    "port": 40201,
    "path": "/services/shop/main.fl",
    "status": "stopped",
    "pid": null,
    "started_at": "2026-05-23T10:31:00Z",
    "description": "Shop Service"
  }
}
```

---

## Health Check Pattern

Services MUST expose HTTP endpoint at `/health`:

```
GET http://localhost:<port>/health
→ 200 OK {"status": "healthy"}
```

Timeout: 5 seconds
Retries: 3 attempts (with 500ms backoff)

If service doesn't respond within 5s, retry. After 3 retries fail, throw `HEALTHCHECK_FAILED`.

---

## Integration with STEP-007 and STEP-008

### Complete Deployment Flow

```
1. service.create("blog", "Blog Service")
   → {:status "created" :service "blog" :path "/services/blog"}

2. port.allocate("blog")
   → {:port 40200 :status "allocated"}

3. [User: Deploy to /services/blog]
   → Copy/build service files

4. pm2.start("blog", "/services/blog/main.fl", 40200)
   → {:status "started" :service "blog" :pid 1234 :port 40200}

5. pm2.status()
   → {:blog {:status "running" :port 40200 :pid 1234}}

6. pm2-logs("blog")
   → {:service "blog" :lines [...]}

7. [Later] pm2-restart("blog")
   → {:status "running" :service "blog"}

8. [Later] pm2.stop("blog")
   → {:status "stopped" :service "blog"}
```

---

## Test Specification

### Test Environment

- Temp directory: `./test-pm2-services`
- Mock PM2 registry
- All pm2 commands mocked (no actual process launch)
- Setup/teardown isolation

### Required Test Cases

| Test | Purpose | Assertion |
|------|---------|-----------|
| `pm2-start: success` | Launch service successfully | status="started", pid exists |
| `pm2-start: invalid service` | Reject invalid service name | throw PM2_INVALID_SERVICE_NAME |
| `pm2-start: path not found` | Reject missing path | throw PM2_PATH_NOT_FOUND |
| `pm2-start: port out of range` | Reject invalid port | throw PM2_PORT_OUT_OF_RANGE |
| `pm2-start: already running` | Reject duplicate start | throw PM2_ALREADY_RUNNING |
| `pm2-start: healthcheck failed` | Handle health check timeout | throw HEALTHCHECK_FAILED |
| `pm2-stop: success` | Stop running service | status="stopped" |
| `pm2-stop: not found` | Handle non-existent service | throw PM2_PROCESS_NOT_FOUND |
| `pm2-restart: success` | Restart running service | status="running" |
| `pm2-restart: not found` | Handle non-existent service | throw PM2_PROCESS_NOT_FOUND |
| `pm2-status: all services` | Report all services | object with services |
| `pm2-status: empty` | Handle no services running | empty object |
| `pm2-logs: success` | Retrieve service logs | lines array with 100 items max |
| `pm2-logs: not found` | Handle non-existent service | throw PM2_PROCESS_NOT_FOUND |
| `end-to-end: lifecycle` | Full start→restart→stop cycle | All transitions succeed |

---

## Error Codes (Comprehensive)

### PM2 Operation Errors
- `PM2_INVALID_SERVICE_NAME`: Service name validation failed
- `PM2_PATH_NOT_FOUND`: Executable path doesn't exist
- `PM2_PORT_OUT_OF_RANGE`: Port number invalid
- `PM2_START_FAILED`: pm2 start command failed
- `PM2_START_TIMEOUT`: Process didn't appear in 10s
- `PM2_STOP_FAILED`: pm2 stop command failed
- `PM2_RESTART_FAILED`: pm2 restart command failed
- `PM2_STATUS_FAILED`: pm2 status command failed
- `PM2_LOGS_FAILED`: pm2 logs command failed
- `PM2_ALREADY_RUNNING`: Service already has running process
- `PM2_PROCESS_NOT_FOUND`: Service not registered in PM2

### Health Check Errors
- `HEALTHCHECK_FAILED`: Service health check failed (timeout or non-200 response)

### Registry Errors
- `PM2_REGISTRY_READ_FAILED`: Cannot read registry file
- `PM2_REGISTRY_WRITE_FAILED`: Cannot write registry file

---

## Dependencies and Assumptions

### Required External Tools
- PM2 installed globally (expected at `/home/kimjin/.npm-global/bin/pm2`)
- Services support HTTP health endpoint (`/health`)
- Services run on configured port and respond to SIGTERM

### FreeLang Runtime Requirements
- `fs:exists?`, `fs:mkdir-p`, `fs:rm-rf`
- `file_read`, `file_write`
- `json_parse`, `json_stringify`
- `shell_exec` (for `pm2` commands)
- `time`, `now` (for timestamp tracking)

### Not Implemented in Alpha v1.0
- PM2 clustering (multicore)
- PM2 watch mode (auto-restart on code change)
- PM2 ecosystem.config.js generation
- Performance monitoring (CPU, memory thresholds)
- Advanced logging (log rotation, aggregation)

---

## Success Criteria

**Implementation PASS** when:
1. All 5 required functions implemented with correct signatures
2. All error codes documented and thrown appropriately
3. PM2 registry created and maintained correctly
4. All 15 test cases pass with isolated test environment
5. Health check integration working (with retry logic)
6. Complete end-to-end lifecycle test passes
7. Code follows FreeLang v11.6.19 conventions
8. All operations reference SPEC-004 + CANONICAL-API-MATRIX only
