# 📋 Canonical API Reference

**Status**: Official Source of Truth  
**Version**: 1.0  
**Updated**: 2026-05-23

---

## 📌 용도

모든 SPEC, 구현, 문서에서 참고해야 하는 **공식 API 정의**입니다.

다른 문서에서 다른 이름을 사용하면 이 문서를 따릅니다.

---

## Service API

```lisp
(service.create name)
  → {:id UUID :name string :status "CREATED"}

(service.list)
  → [{:id :name :status :created-at} ...]

(service.status name)
  → {:name :status :uptime :health}

(service.delete name)
  → {:deleted-at :backed-up true}
```

---

## Deploy API

```lisp
(deploy name version [options])
  → {:status "success"|"error" :version :deployed-at}

(rollback name)
  → {:status "success" :version :rolled-back-at}

(deploy.validate name)
  → {:syntax "ok" :security "ok" :resources "ok"}
```

---

## Route API

```lisp
(route.get path handler)
(route.post path handler)
(route.patch path handler)
(route.delete path handler)

(route.middleware handler)
```

---

## Database API

```lisp
(db.table name schema)
  → {:created-at :table-id}

(db.insert table data)
  → {:inserted-id :row-count}

(db.query sql params)
  → [rows ...]

(db.first table query)
  → row or nil

(db.list table [filters])
  → [rows ...]

(db.update table id data)
  → {:updated-count}

(db.delete table id)
  → {:deleted-count}
```

---

## Storage API

```lisp
(storage.upload tenant path data)
  → {:url :size :created-at}

(storage.download tenant path)
  → data

(storage.delete tenant path)
  → {:deleted-at}

(storage.list tenant [prefix])
  → [files ...]
```

---

## Auth API

```lisp
(auth.register email password)
  → {:user-id :created-at}

(auth.login email password)
  → {:token :expires-in}

(auth.verify token)
  → payload or nil

(auth.user)
  → {:id :email :role} (HTTP 요청 내에서만)
```

---

## Task API

```lisp
(task.create name handler [schedule])
  → {:task-id :created-at}

(task.schedule task-id cron-expr)
  → {:scheduled-at}

(task.wait task-id [timeout])
  → result

(task.retry task-id [max-attempts])
  → {:attempt-count :last-error}
```

---

## Mail API

```lisp
(mail.send to subject body)
  → {:message-id :sent-at}

(mail.queue to subject body)
  → {:queued-at}

(mail.schedule to subject body datetime)
  → {:scheduled-at}
```

---

## Monitoring API

```lisp
(monitor.status name)
  → {:cpu :memory :uptime :requests}

(monitor.logs name [limit])
  → [log-entries ...]

(monitor.metrics name)
  → {:cpu-avg :memory-avg :error-rate}
```

---

## 금지 패턴

다음 이름은 사용 금지:

```lisp
❌ (service-create name)        → (service.create name)
❌ (service_deploy name version) → (deploy name version)
❌ (logs.read name)              → (monitor.logs name)
❌ (file.upload ...)             → (storage.upload ...)
❌ (queue.push ...)              → (task.create ...)
❌ (db.create table ...)         → (db.table name schema)
```

---

## Compatibility Table (Alpha → v1.0)

| Alpha | v1.0 | 변경 사항 |
|-------|------|---------|
| `service.create` | `service.create` | 네이밍 통일 |
| `service_deploy` | `deploy` | 함수명 단순화 |
| `logs.read` | `monitor.logs` | API 재구조화 |

---

**Source**: SPEC-004-PLATFORM-API.md (구현 세부사항)  
**Authority**: Jindol Kim (Platform Architect)  
**Enforcement**: All implementations must follow this canonical form.
