# Hive Platform - Runtime Implementation

**Canonical Version**: FreeLang v11.6.19+

---

## 📂 File Organization

### Core Implementation (Canonical)

| File | Purpose | Status |
|------|---------|--------|
| **service.fl** | STEP-007: Service Creation | ✅ Canonical |
| **port.fl** | STEP-008: Port Allocation | ✅ Canonical |
| **pm2.fl** | STEP-009: PM2 Integration | ✅ Canonical |
| **deploy.fl** | STEP-010: Deploy Engine | ✅ Canonical |
| **health.fl** | STEP-011: Health Check | ✅ Canonical |
| **monitoring.fl** | STEP-012: Monitoring | ✅ Canonical |

### Deprecated / Experimental

| File | Reason | Status |
|------|--------|--------|
| core.fl | Pre-refactor monolithic | ⚠️ Legacy |
| core-v2.fl | Simplified experiment | ⚠️ Archived |
| core-simplified.fl | Simplified experiment | ⚠️ Archived |
| deploy-*.fl | State machine experiments | ⚠️ Archived |

### Tests

- `*.test.fl` — Unit tests for each STEP
- `SMOKE-TEST.fl` — Runtime smoke test (P0-A4)
- `STEP-009-MINI-E2E.fl` — Integration test (P0-A5)

---

## ⚙️ Architecture

```
STEP-007 service.fl
  └─ registry-read/write
  └─ validate-service-name
  └─ service.create (main API)

STEP-008 port.fl
  └─ ports-read/write
  └─ port.allocate (main API)
  └─ port.release
  └─ port.reserve

STEP-009 pm2.fl
  └─ pm2-registry-read/write
  └─ pm2-start (main API)
  └─ pm2-stop
  └─ pm2-status
  └─ healthcheck-port
```

---

## 🚀 Usage

```lisp
;; Load canonical modules only
(load "platform/service.fl")
(load "platform/port.fl")
(load "platform/pm2.fl")

;; Use high-level APIs
(service.create "my-app" "Description")
(port.allocate "my-app")
(pm2-start "my-app" "/path" 40200)
```

---

## 📋 Deprecation Policy

**Removed from active maintenance**: `core-*.fl` and `deploy-*` files  
**Migration guide**: Use individual STEP files (`service.fl`, `port.fl`, etc.)  
**Timeline**: These files will be archived in v1.1 final release

