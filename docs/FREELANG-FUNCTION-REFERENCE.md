# FreeLang v11.7.11 함수 맵핑 (Hive Platform)

**목적**: Hive 구현에서 사용하는 FreeLang 함수들의 정확한 이름과 사용법을 명시

**업데이트**: 2026-05-23 | FreeLang v11.7.11

---

## 📋 함수 맵핑 테이블

### 파일 시스템 (File)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 파일 읽기 | `file_read` | `file-read` | ✅ | `(file-read "path")` | 자동 변환, deprecated 경고 무시 |
| 파일 쓰기 | `file_write` | `file-write` | ✅ | `(file-write "path" content)` | 자동 변환 |
| 파일 삭제 | `file-delete` | `file-delete` | ✅ | `(file-delete "path")` | OK |
| 파일 존재 확인 | `fs:exists?` | `file-exists?` | ✅ | `(file-exists? "path")` | **수정 필요** |
| 디렉토리 생성 | `fs:mkdir-p` | `file-mkdir` | ✅ | `(file-mkdir "path")` | recursive 지원 |
| 디렉토리 삭제 | `fs:rm-rf` | shell 명령 | ⏳ | `(shell-exec "rm -rf dir")` | 필요 시만 사용 |

### JSON (json-*)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| JSON 파싱 | `json_parse` | `json-parse` | ✅ | `(json-parse str)` | 자동 변환, deprecated 경고 무시 |
| JSON 직렬화 | `json_stringify` | `json-stringify` | ✅ | `(json-stringify obj)` | 자동 변환 |

### 문자열 (str-*, string-*)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 문자열 길이 | `length` | `length` | ✅ | `(length str)` | OK |
| 부분 문자열 추출 | `string-index` | `str-index-of` | ✅ | `(str-index-of str substr)` | **수정 필요**: 위치 반환 |
| 첫 문자 추출 | N/A | `str-slice` | ✅ | `(str-slice "hello" 0 1)` | char at index |
| 문자열 분할 | `string-split` | `str-split` | ✅ | `(str-split str sep)` | OK |
| 문자열 포함 | `str-includes` | `str-includes` | ✅ | `(str-includes str sub)` | OK |
| 정규식 매칭 | `regex-match?` | `match` | ✅ | `(match str pattern)` | **수정 필요** |
| 정규식 테스트 | N/A | `re-test` | ✅ | `(re-test pattern str)` | 인자 순서: pattern, string |

### 타입/값 (type-*)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| nil 확인 | `nil?` | `nil?` | ✅ | `(nil? val)` | OK |
| 맵 타입 확인 | `map?` | `map?` | ✅ | `(map? val)` | OK |
| 배열 타입 확인 | `vector?` | `vector?` | ✅ | `(vector? val)` | OK |

### 맵/객체 (obj-*, assoc, get)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 값 추출 | `get` | `get` | ✅ | `(get map key)` | OK, 문자열 키 사용 |
| 값 설정 | `assoc` | `assoc` | ✅ | `(assoc map key val)` | OK |
| 맵 병합 | `obj-merge` | `obj-merge` | ✅ | `(obj-merge m1 m2)` | OK |
| 키 목록 | `keys` | `keys` | ✅ | `(keys map)` | OK |

### 배열/컬렉션 (map, filter, reduce)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 맵 변환 | `map` | `map` | ✅ | `(map fn coll)` | fn이 먼저 |
| 필터링 | `filter` | `filter` | ✅ | `(filter fn coll)` | fn이 먼저 |
| 범위 생성 | `range` | `range` | ✅ | `(range start end)` | OK |
| 첫 요소 | `first` | `first` | ✅ | `(first coll)` | OK |
| 요소 개수 | `count` | `count` | ✅ | `(count coll)` | OK |

### HTTP

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| HTTP GET | `http-get` | `http-get` | ✅ | `(http-get url)` | OK |
| 응답 상태 | N/A | 응답 객체 | ✅ | `(get resp "status")` | 200, 404 등 |

### 셸/프로세스 (shell-*)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 셸 명령 | `shell_exec` | `shell-exec-stdout` | ✅ | `(shell-exec-stdout "cmd")` | 출력 반환 |
| 명령 실행 | N/A | `system` | ✅ | `(system "cmd")` | 종료 코드 반환 |

### 시간 (time-related)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 현재 시간 (초) | `now` | `now-ms` | ✅ | `(now-ms)` | 밀리초 반환 |
| 일반 시간 | N/A | `now-ms` | ✅ | 나누기 1000 | 초 단위 필요시 |
| 대기 | `sleep` | `sleep` | ✅ | `(sleep ms)` | 밀리초 |

### 제어 흐름 (try-catch)

| 용도 | 내 코드 | 실제 함수 | 상태 | 사용법 | 비고 |
|------|--------|---------|------|--------|------|
| 예외 처리 | `try-catch` | `try-catch` | ✅ | `(try (do ...) (catch [e] ...))` | strict: do 필수 |
| 예외 발생 | `throw` | `throw` | ✅ | `(throw {:error "CODE"})` | OK |

---

## 🔴 STEP-007/008/009에서 수정 필요

### STEP-007: service.fl

**현재 문제**:
```fl
(fs:exists? SERVICES_DIR)    ;; ❌
(fs:mkdir-p (str $path "/frontend"))  ;; ❌
(regex-match? $name "^[a-z0-9-]+$")   ;; ❌
```

**수정**:
```fl
(file-exists? SERVICES_DIR)  ;; ✅
(file-mkdir (str $path "/frontend"))  ;; ✅
(match $name "^[a-z0-9-]+$") ;; ✅
```

### STEP-008: port.fl

**현재 문제**:
```fl
(fs:exists? PORTS_REGISTRY)  ;; ❌
(regex-match? $name "^[a-z0-9-]+$")  ;; ❌
```

**수정**:
```fl
(file-exists? PORTS_REGISTRY)  ;; ✅
(match $name "^[a-z0-9-]+$")   ;; ✅
```

### STEP-009: pm2.fl

**현재 문제**:
```fl
(fs:exists? $path)           ;; ❌
(http-get $url)              ;; ✅ OK
(shell_exec $full-cmd)       ;; ⚠️ underscore
(regex-match? $name ...)     ;; ❌
```

**수정**:
```fl
(file-exists? $path)         ;; ✅
(http-get $url)              ;; ✅ OK
(shell-exec-stdout $cmd)     ;; ✅ 명확함
(match $name ...)            ;; ✅
```

---

## ✅ 검증 완료 (2026-05-23)

### 테스트 결과

```
Test: file-read        ✅ 작동 (deprecated 경고)
Test: json-parse       ✅ 작동 (deprecated 경고)
Test: file-exists?     ✅ 작동
Test: http-get         ✅ 작동
Test: re-test          ✅ 작동
Test: shell-exec-stdout ✅ 작동
Test: str-index-of     ✅ 작동
```

### 미지원 함수

```
fs:exists?        ❌ → file-exists?로 사용
fs:mkdir-p        ❌ → file-mkdir로 사용
regex-match?      ❌ → match로 사용
```

---

## 📝 규칙

### Rule 1: 케밥 케이스 (kebab-case) 필수

```fl
❌ file_read, json_parse, string_index
✅ file-read, json-parse, str-index-of
```

### Rule 2: 자동 변환되는 함수 (deprecated 경고)

```fl
file_read      → file-read (자동 변환, 경고)
file_write     → file-write (자동 변환, 경고)
json_parse     → json-parse (자동 변환, 경고)
json_stringify → json-stringify (자동 변환, 경고)
```

**사용 OK**: 코드는 동작하지만 최신 코드는 `-` 버전 사용 권장.

### Rule 3: 함수 인자 순서

```fl
(map fn coll)       ;; fn이 먼저
(filter fn coll)    ;; fn이 먼저
(str-split str sep) ;; 문자열이 먼저
```

### Rule 4: try-catch 문법 (v11.7.11+)

```fl
;; ❌ 잘못됨
(try
  (expr1)
  (expr2)
  (catch [e] ...))

;; ✅ 올바름
(try
  (do
    (expr1)
    (expr2))
  (catch [e] ...))
```

---

## 🔗 참고

- **FreeLang 언어 레퍼런스**: `/home/kimjin/freelang-v11/CLAUDE.md`
- **STEP-007**: `service.fl` (디렉토리 생성, 매니페스트)
- **STEP-008**: `port.fl` (포트 관리)
- **STEP-009**: `pm2.fl` (프로세스 관리)
- **STEP-010**: `deploy.fl` (배포 자동화)
