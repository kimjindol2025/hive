# STEP-010: Deploy Engine (배포 자동화)

**목표**: 서비스 배포 자동화 (설정 읽기 → 환경 구성 → 프로세스 시작)

**버전**: Alpha v1.0  
**상태**: Specification  
**구현**: FreeLang v11.7.11  
**파일**: `platform/deploy.fl`  

---

## 핵심 기능

### 1. 배포 구성 읽기

```fl
(deploy.read-config "path/to/app")
→ {
  "app_name" "my-app"
  "version" "1.0.0"
  "port" 40201              ;; 사전 할당 또는 nil (자동할당)
  "description" "..."
  "health_check_path" "/health"
  "startup_timeout" 10000   ;; ms
}
```

**소스 우선순위**:
1. `.deployrc.json` (배포 설정)
2. `manifest.yml` (서비스 메타)
3. 기본값

### 2. 배포 환경 검증

```fl
(deploy.validate-env app-config)
→ {
  "valid" true
  "checks" {
    "pm2_installed" true
    "port_available" true
    "path_writable" true
    "env_vars_set" true
  }
}
```

**검증 항목**:
- ✅ PM2 설치 확인
- ✅ 포트 사용 가능 여부
- ✅ 서비스 폴더 쓰기 권한
- ✅ 필수 환경 변수 (HIVE_SERVICES_DIR, HOME 등)

### 3. 배포 오케스트레이션

```fl
(deploy.run "path/to/app" &optional [config {}])
→ {
  "status" "deployed"
  "app_name" "my-app"
  "port" 40201
  "pid" 12345
  "timestamp" "2026-05-23T10:30:00Z"
  "steps" [
    {:step "create" :status "success" :duration 250}
    {:step "allocate_port" :status "success" :duration 100}
    {:step "pm2_start" :status "success" :duration 1200}
    {:step "health_check" :status "success" :duration 500}
  ]
}
```

**배포 흐름**:
1. `service.create(name)` — 서비스 디렉토리 및 매니페스트 생성
2. `port.allocate(name)` — 포트 할당 (중복 방지)
3. `pm2.start(name, path, port)` — PM2 프로세스 시작
4. Health check 재시도 (5회, 500ms 간격)
5. 배포 로그 기록

### 4. 배포 롤백

```fl
(deploy.rollback app-name)
→ {
  "status" "rolled_back"
  "app_name" "my-app"
  "message" "Service stopped and port released"
}
```

**롤백 순서**:
1. `pm2.stop(app_name)`
2. `port.release(port)`
3. 배포 로그 업데이트

---

## API 명세

### deploy.read-config

```
Input:  app-path (string)
Output: {config-map}
Throws: DEPLOY_CONFIG_NOT_FOUND, DEPLOY_CONFIG_INVALID
```

**구현**:
1. `.deployrc.json` 읽기 (최우선)
2. `manifest.yml` 읽기 (폴백)
3. 기본값 머지
4. 필수 필드 검증 (app_name, version)

### deploy.validate-env

```
Input:  app-config (map)
Output: {valid: boolean, checks: {..}}
Throws: None (모든 에러는 checks에 표시)
```

**검증 로직**:
```fl
(defn deploy.validate-env [$config]
  (let [
    $pm2-ok? (try (shell-exec-stdout "pm2 -v") true (catch [$e] false))
    $port-ok? (let [$port (get $config "port")]
               (or (nil? $port) (port-is-available? $port)))
    $path-ok? (file-exists? (get $config "app_path"))
  ]
    {:valid (and $pm2-ok? $port-ok? $path-ok?)
     :checks {
       "pm2_installed" $pm2-ok?
       "port_available" $port-ok?
       "path_exists" $path-ok?
     }}))
```

### deploy.run

```
Input:  app-path (string), config (optional map)
Output: {deployment-result}
Throws: DEPLOY_FAILED (if any step fails)
```

**구현 단계**:
```fl
(defn deploy.run [$app-path &optional [$config {}]]
  (let [
    $cfg (merge-config (deploy.read-config $app-path) $config)
    $env-check (deploy.validate-env $cfg)
  ]
    ;; 1. 환경 검증 실패 시 즉시 실패
    (if (not (get $env-check "valid"))
      (throw {:error "DEPLOY_ENV_INVALID"
              :message (str "Environment validation failed: " (get $env-check "checks"))}))

    ;; 2. 배포 시작
    (let [
      $app-name (get $cfg "app_name")
      $port (or (get $cfg "port")
               (get (port.allocate $app-name) "port"))  ;; 자동할당
      $start-time (now-ms)
    ]
      (try
        (do
          ;; 2a. Service Create
          (service.create $app-name (get $cfg "description"))

          ;; 2b. PM2 Start
          (let [$pm2-result (pm2-start $app-name $app-path $port)]
            ;; 2c. Health Check (retry logic)
            (let [$health-ok? (healthcheck-port $port 5)]  ;; 5 retries
              (if (not $health-ok?)
                (throw {:error "DEPLOY_HEALTH_CHECK_FAILED"
                        :message (str "Health check failed after " $port)})))

            ;; 2d. Return success
            {
              :status "deployed"
              :app_name $app-name
              :port $port
              :pid (get $pm2-result "pid")
              :timestamp (now-ms)
              :duration (- (now-ms) $start-time)
            }))
        (catch [$e]
          ;; Rollback on failure
          (try
            (do
              (pm2-stop $app-name)
              (port.release $port))
            (catch [$e2] nil))
          (throw {:error "DEPLOY_FAILED"
                  :message (str "Deployment failed: " (get $e "message"))
                  :cause $e}))))))
```

### deploy.rollback

```
Input:  app-name (string)
Output: {rollback-result}
Throws: DEPLOY_ROLLBACK_FAILED
```

**구현**:
```fl
(defn deploy.rollback [$app-name]
  (let [$registry (pm2-registry-read)
        $entry (get $registry $app-name)
        $port (get $entry "port")]
    (if (nil? $entry)
      (throw {:error "DEPLOY_APP_NOT_FOUND"
              :message (str "App not found: " $app-name)}))

    (try
      (do
        (pm2-stop $app-name)
        (port.release $port)
        {:status "rolled_back"
         :app_name $app-name
         :port $port
         :message "Service stopped and port released"})
      (catch [$e]
        (throw {:error "DEPLOY_ROLLBACK_FAILED"
                :message (str "Rollback failed: " (get $e "message"))})))))
```

---

## 데이터 흐름

```
┌─────────────────────────────────────┐
│ deploy.run(app-path, config)        │
└────────────┬────────────────────────┘
             │
             ├──→ deploy.read-config(app-path)
             │    [.deployrc.json | manifest.yml | defaults]
             │
             ├──→ deploy.validate-env(config)
             │    [PM2, Port, Path, Env vars]
             │
             └──→ Deployment Loop:
                  │
                  ├──→ service.create(name)
                  │    [폴더 생성, manifest 생성]
                  │
                  ├──→ port.allocate(name)
                  │    [포트 할당 또는 자동할당]
                  │
                  ├──→ pm2.start(name, path, port)
                  │    [프로세스 시작]
                  │
                  ├──→ healthcheck-port(port, retries=5)
                  │    [헬스 체크, 재시도]
                  │
                  └──→ Return deployment result
                       └──→ On failure: deploy.rollback()
                            [pm2.stop + port.release]
```

---

## 에러 코드

| 코드 | HTTP | 의미 |
|------|------|------|
| `DEPLOY_CONFIG_NOT_FOUND` | 404 | 배포 설정 없음 |
| `DEPLOY_CONFIG_INVALID` | 400 | 설정 파일 파싱 오류 |
| `DEPLOY_ENV_INVALID` | 400 | 환경 검증 실패 |
| `DEPLOY_FAILED` | 500 | 배포 중단 |
| `DEPLOY_ROLLBACK_FAILED` | 500 | 롤백 실패 |
| `DEPLOY_APP_NOT_FOUND` | 404 | 앱 등록 정보 없음 |

---

## 통합 예시

### 신규 서비스 배포

```fl
(load "platform/service.fl")
(load "platform/port.fl")
(load "platform/pm2.fl")
(load "platform/deploy.fl")

;; 배포 실행
(let [$result (deploy.run
               "/home/kimjin/services/my-app"
               {"port" 40202})]
  (print "✅ Deployed:" (get $result "app_name")
         "on port" (get $result "port")
         "PID:" (get $result "pid")))

;; 배포 롤백
(deploy.rollback "my-app")
→ {:status "rolled_back" :app_name "my-app"}
```

---

## 테스트 계획

| 테스트 | 대상 | 기대값 |
|--------|------|--------|
| Happy Path | deploy.run 성공 | status = "deployed" |
| Config Not Found | 설정 부재 | 에러: DEPLOY_CONFIG_NOT_FOUND |
| Port Collision | 포트 이미 할당 | port.allocate 자동할당 |
| Health Check Timeout | 헬스 체크 실패 | 롤백 후 에러 |
| Env Invalid | PM2 미설치 | 배포 차단 |
| Rollback Success | 배포 중 실패 | pm2.stop + port.release |

---

## STEP-010과 이전 STEP의 관계

```
STEP-007 (Service Create)
    ↓ (service.create)
STEP-008 (Port Allocation)
    ↓ (port.allocate)
STEP-009 (PM2 Integration)
    ↓ (pm2.start)
STEP-010 (Deploy Engine) ← 지금 여기
    ↓ (오케스트레이션)
STEP-011 (Health Check)
    ↓
STEP-012 (Monitoring)
```

STEP-010은 STEP-007/008/009를 조합하여 **완전한 배포 파이프라인**을 제공합니다.

---

## 구현 로드맵

- [ ] **Phase 1**: `deploy.read-config` (설정 읽기)
- [ ] **Phase 2**: `deploy.validate-env` (환경 검증)
- [ ] **Phase 3**: `deploy.run` (배포 오케스트레이션)
- [ ] **Phase 4**: `deploy.rollback` (롤백)
- [ ] **Phase 5**: Tests (deploy.test.fl)
- [ ] **Phase 6**: Integration (STEP-007/008/009와 통합)

---

## 참고

- [STEP-007: Service Create](STEP-007-SERVICE-CREATE.md)
- [STEP-008: Port Allocation](STEP-008-PORT-ALLOCATION-MANAGER.md)
- [STEP-009: PM2 Integration](STEP-009-PM2-INTEGRATION.md)
- [FreeLang 함수 레퍼런스](FREELANG-FUNCTION-REFERENCE.md)
