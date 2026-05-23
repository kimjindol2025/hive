# TECHDEBT-001: FreeLang v11.6.19 Runtime Limitations

**Category**: Runtime Limitation  
**Priority**: Medium  
**Status**: Open (Workaround in place)  
**Discovered**: 2026-05-24  
**Affected STEPs**: STEP-010, STEP-011, STEP-012

---

## Description

FreeLang v11.6.19 runtime does not support the following operators/functions:

| Feature | Status | Impact |
|---------|--------|--------|
| `+=` operator | ❌ Not supported | Test harnesses cannot use incremental counter updates |
| `setenv()` function | ❌ Not supported | Test isolation cannot set environment variables |

---

## Root Cause

These features are not implemented in the FreeLang v11.6.19 core runtime.

**Evidence**:
- Attempting `(+= test-count 1)` → `[+=] Function not found`
- Attempting `(setenv "VAR" value)` → `[setenv] Function not found`

---

## Impact Analysis

### Affected Files

| File | Issue | Severity |
|------|-------|----------|
| `platform/health.test.fl` | Cannot run test harness | Medium |
| `platform/monitoring.test.fl` | Cannot run test harness | Medium |
| `platform/deploy.test.fl` | Cannot run test harness | Medium |

### Unable To Verify

- Unit tests for STEP-010, STEP-011, STEP-012 (test harnesses unmatable)

### Operational Workaround

- Mini E2E validation (chain verification instead of unit tests)
- Manual operational validation with actual PM2 processes

---

## Workaround

### Current Solution

Use **Mini E2E** (Operational Validation) instead of unit tests:

```
service.create("app")
→ port.allocate("app")
→ deploy.run(path)
→ pm2.status()
→ health.check-service("app")
→ deploy.rollback("app")
```

This verifies all functions together (integration) rather than in isolation (unit).

### Limitations

- Mini E2E cannot isolate single-function failures
- Requires actual PM2 process lifecycle
- Less granular than unit tests

---

## Resolution Path

### Option 1: Implement in FreeLang Runtime

Requires:
- FreeLang v11.6.20+ with `+=` and `setenv` support
- Rewrite test harnesses to use new features
- **Timeline**: v1.1 or later

### Option 2: Workaround (Current)

Use Mini E2E for operational validation.
Accept unit test coverage gap.

**Timeline**: Current (no blocked work)

---

## Decision

**Chosen**: Option 2 (Workaround)

**Rationale**:
- Mini E2E provides stronger operational validation (integration testing)
- Unit test framework limitation does not block STEP-010 deployment validation
- v11.6.19 is feature-complete for runtime operations
- Test harness is infrastructure concern, not core platform concern

---

## Acceptance Criteria

Mini E2E must pass:
- ✅ service.create succeeds
- ✅ port.allocate succeeds
- ✅ deploy.run succeeds
- ✅ pm2.status reflects changes
- ✅ health.check-service succeeds
- ✅ deploy.rollback succeeds
- ✅ Registry remains consistent

---

## Related Documentation

- [STEP-010-MINI-E2E.md](../STEP-010-MINI-E2E.md) — Operational validation results
- [STEP-010: Deploy Engine](../STEP-010-DEPLOY-ENGINE.md) — Design specification

---

**Status**: ✅ Documented, workaround in place
**Next**: Execute Mini E2E → STEP-010 gate decision
