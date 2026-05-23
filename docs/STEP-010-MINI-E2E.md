# STEP-010: Deploy Engine — Mini E2E Validation Plan

**Status**: PENDING  
**Target Date**: 2026-05-24  
**Validation Type**: Operational (Integration Test)  
**Blocker Resolution**: TECHDEBT-001 (Unit test framework)

---

## Overview

Mini E2E validates STEP-010 Deploy Engine through **operational chain verification** instead of isolated unit tests.

Unlike unit tests, Mini E2E:
- ✅ Exercises actual PM2 process lifecycle
- ✅ Verifies registry consistency across operations
- ✅ Tests real port allocation and service lifecycle
- ✅ Validates error propagation through the full chain

---

## Full Chain Scenario

```
1. service.create("demo-app", "Demo Application")
   ↓ creates service directory + .projectrc.json
   ↓
2. port.allocate("demo-app")
   ↓ assigns port (e.g., 40201)
   ↓
3. deploy.run("/path/to/demo-app", {port: 40201})
   ↓ STAGE 1: VALIDATE (config, environment)
   ↓ STAGE 2: PACKAGE (port, service structure)
   ↓ STAGE 3: START (pm2.start)
   ↓ STAGE 4: HEALTH (embedded health check)
   ↓ STAGE 5: ACTIVE (return success)
   ↓
4. pm2.status()
   ↓ verifies process running
   ↓
5. health.check-service("demo-app")
   ↓ verifies /health endpoint responds
   ↓
6. deploy.rollback("demo-app")
   ↓ pm2.stop
   ↓ port.release
   ↓
7. pm2.status()
   ↓ verifies process stopped
```

---

## Test Environment

### Setup

```bash
# 1. Ensure PM2 is installed
pm2 -v

# 2. Ensure test directory exists
mkdir -p /tmp/hive-mini-e2e

# 3. Set HIVE_SERVICES_DIR
export HIVE_SERVICES_DIR="/tmp/hive-mini-e2e"
```

### Cleanup

```bash
# 1. Stop all test services
pm2 delete all

# 2. Remove test directory
rm -rf /tmp/hive-mini-e2e
```

---

## Test Cases

### Case 1: Service Creation

**Step**: `(service.create "demo-app" "Demo Application")`

**Expected**:
- ✅ Directory created: `/tmp/hive-mini-e2e/demo-app`
- ✅ Metadata file: `.projectrc.json`
- ✅ Return: `{status "created" app_name "demo-app" path "..."}`

**Error Handling**:
- ❌ EXPECTED: SERVICE_INVALID_NAME (if name invalid)
- ❌ EXPECTED: SERVICE_EXISTS (if already exists)

---

### Case 2: Port Allocation

**Step**: `(port.allocate "demo-app")`

**Expected**:
- ✅ Port assigned from range 40200-40999
- ✅ Return: `{port 40201 status "allocated"}`
- ✅ Registry updated: `.ports.json`

**Error Handling**:
- ❌ EXPECTED: PORT_EXHAUSTED (if all ports taken)

---

### Case 3: Deploy Start (Full Chain)

**Step**: 
```fl
(deploy.run "/tmp/hive-mini-e2e/demo-app" 
  {port 40201})
```

**Expected**:
- ✅ All 5 stages complete (VALIDATE → PACKAGE → START → HEALTH → ACTIVE)
- ✅ PM2 process created
- ✅ Return: `{status "deployed" app_name "demo-app" port 40201 pid ...}`
- ✅ Registry updated: `.pm2-registry.json`

**Stage Verification**:
- Stage 1 (VALIDATE): Config found, environment OK
- Stage 2 (PACKAGE): Port allocated, service structure ready
- Stage 3 (START): PM2 process started
- Stage 4 (HEALTH): Health check passed (3 retries, 5s timeout)
- Stage 5 (ACTIVE): Success returned

**Error Handling**:
- ❌ EXPECTED: DEPLOY_CONFIG_NOT_FOUND (no config)
- ❌ EXPECTED: DEPLOY_ENV_INVALID (PM2 missing)
- ❌ EXPECTED: DEPLOY_START_FAILED (pm2 start fails)
- ❌ EXPECTED: HEALTHCHECK_FAILED (health check fails)

---

### Case 4: Status Verification

**Step**: `(pm2.status)`

**Expected**:
- ✅ Returns map with all running services
- ✅ "demo-app" entry shows: `{status "running" port 40201 pid ... memory_mb ...}`

---

### Case 5: Health Check

**Step**: `(health.check-service "demo-app")`

**Expected**:
- ✅ HTTP GET http://localhost:40201/health returns 200
- ✅ Return: `{app_name "demo-app" status "healthy" ...}`

---

### Case 6: Rollback

**Step**: `(deploy.rollback "demo-app")`

**Expected**:
- ✅ PM2 process stopped
- ✅ Port released
- ✅ Return: `{status "rolled_back" app_name "demo-app" port 40201}`

**Error Handling**:
- ❌ EXPECTED: ROLLBACK_START (pm2 stop fails)
- ❌ EXPECTED: ROLLBACK_HEALTH (port release fails)
- ❌ EXPECTED: ROLLBACK_FAILED (generic rollback failure)

---

### Case 7: Post-Rollback Verification

**Step**: `(pm2.status)`

**Expected**:
- ✅ "demo-app" no longer in running list
- ✅ Port released back to allocation pool

---

## Success Criteria

All 7 cases PASS:

| Case | Description | Status |
|------|-------------|--------|
| 1 | Service creation | ⏳ |
| 2 | Port allocation | ⏳ |
| 3 | Deploy full chain | ⏳ |
| 4 | Status verification | ⏳ |
| 5 | Health check | ⏳ |
| 6 | Rollback | ⏳ |
| 7 | Post-rollback verification | ⏳ |

**PASS Criterion**: All 7 cases complete without error

---

## Expected Outcome

If Mini E2E PASSES:

```
STEP-010 Deploy Engine → FINAL PASS
Operational Validation: CONFIRMED
Deployment Platform: VERIFIED
```

If Mini E2E FAILS:

```
Root Cause Analysis → Design/Implementation Fix → Retry
```

---

## Running the E2E

### Manual Execution

```bash
# Start REPL
node /home/kimjin/freelang-v11/bootstrap.js

# Run case by case:
(service.create "demo-app" "Demo")
(port.allocate "demo-app")
(deploy.run "/tmp/hive-mini-e2e/demo-app" {port 40201})
(pm2.status)
(health.check-service "demo-app")
(deploy.rollback "demo-app")
(pm2.status)
```

### Automated Script (Future)

```bash
node platform/STEP-010-MINI-E2E.fl
```

---

## Documentation

Results recorded in:
- Run log: `platform/STEP-010-MINI-E2E.log`
- Summary: This file (updated with results)

---

**Status**: Ready for execution  
**Next**: Execute Mini E2E → Record results → Gate decision
