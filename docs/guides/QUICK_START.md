# ⚡ Quick Start - 5분 안에 첫 앱 배포

**목표**: service-create → provision → deploy를 5분 안에 완료

---

## 📌 사전 조건

```bash
# 확인 사항
✅ FreeLang v11.6.19 설치됨
✅ PM2 설치됨
✅ Hive 폴더에 platform.fl 있음
```

---

## 🚀 Step 1: 서비스 생성 (1분)

### 1-1. Hive 폴더로 이동
```bash
cd /home/kimjin/kim/Desktop/kim/01_Active_Projects/Hive
```

### 1-2. FreeLang 인터랙티브 모드 실행
```bash
node /home/kimjin/freelang-v11/bootstrap.js run platform.fl
```

### 1-3. 서비스 생성
```fl
(service-create "myapp" "My first app")
```

**예상 출력**:
```
{
  "status": "✅ created",
  "name": "myapp",
  "port": 40203,
  "path": "/home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp",
  "next_steps": [...]
}
```

✅ **완료**: 포트 40203에 myapp이 생성됨

---

## 📦 Step 2: 리소스 프로비저닝 (1분)

### 2-1. Fullstack 타입으로 프로비저닝
```fl
(service-provision "myapp" "A")
```

**예상 출력**:
```
{
  "status": "✅ provisioned",
  "type": "A",
  "resources": {
    "boilerplate": "ready",
    "env": "ready",
    "git": "ready"
  }
}
```

✅ **완료**: app/server.fl 템플릿이 자동 생성됨

---

## 🔍 Step 3: 생성된 파일 확인 (1분)

```bash
# 생성된 파일 확인
ls -la /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/

# 메타데이터 확인
cat /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/.projectrc.json
cat /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/FREEDOC.fds

# 자동 생성된 코드 확인
cat /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/app/server.fl
```

**폴더 구조**:
```
myapp/
├── app/
│   └── server.fl           ← Type A 템플릿 자동 생성
├── data/
├── logs/
├── .projectrc.json         ← 메타데이터
├── FREEDOC.fds            ← 상태
├── .env                    ← 환경변수
└── .gitignore             ← git 설정
```

---

## 🚢 Step 4: 배포 (1분)

### 4-1. PM2로 시작
```bash
pm2 start /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/app/server.fl --name myapp
```

**예상 출력**:
```
[PM2] Starting /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/app/server.fl in fork_mode (1 instance)
[PM2] Done
```

### 4-2. 상태 확인
```bash
pm2 list
```

**예상 출력**:
```
id  │ name   │ namespace │ version │ mode    │ pid      │ uptime │ ↺    │ status  │ cpu  │ mem
────┼────────┼───────────┼─────────┼─────────┼──────────┼────────┼──────┼─────────┼──────┼───────
... │ myapp  │           │ 1.0.0   │ fork    │ 12345    │ 0m 5s  │ 0    │ online  │ 0.1% │ 25MB
```

✅ **배포 완료**: 앱이 PM2에서 실행 중

---

## ✅ Step 5: 테스트 (1분)

### 5-1. 헬스 체크
```bash
curl http://localhost:40203/api/health
```

**예상 출력**:
```json
{"status":"ok"}
```

### 5-2. API 테스트
```bash
# GET 요청
curl http://localhost:40203/api/list

# POST 요청
curl -X POST http://localhost:40203/api/create \
  -H "Content-Type: application/json" \
  -d '{"name":"Product 1"}'
```

✅ **성공**: 앱이 요청을 처리 중

---

## 📊 완료 확인

```bash
# 전체 확인
pm2 show myapp

# 로그 보기
pm2 logs myapp

# 포트 사용 확인
lsof -i :40203

# 서버 테스트
curl -v http://localhost:40203/
```

---

## 🎯 5분 타이밍

```
Step 1: 서비스 생성        1분  (service-create)
Step 2: 프로비저닝        1분  (service-provision)
Step 3: 파일 확인         1분  (ls, cat)
Step 4: 배포              1분  (pm2 start)
Step 5: 테스트            1분  (curl)
────────────────────────────
총 소요 시간:            5분
```

---

## 🔧 다음: 비즈니스 로직 추가 (5분-2시간)

이제 당신의 로직을 추가하세요:

```bash
# 편집기에서 열기
code /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/app/server.fl

# 또는 vim
vim /home/kimjin/kim/Desktop/kim/01_Active_Projects/myapp/app/server.fl
```

### 예제: API 추가

```fl
;; app/server.fl에 추가

(defn handle-api-products [$req]
  ;; 상품 목록 반환
  (server_json {
    "products" [
      {"id" 1 "name" "Product 1" "price" 100}
      {"id" 2 "name" "Product 2" "price" 200}
    ]
  }))

(defn handle-api-create-product [$req]
  ;; 상품 생성
  (let [[$data (req-body $req)]
        [$name (get $data "name")]
        [$price (get $data "price")]]
    (server_json {
      "ok" true
      "id" (uuid)
      "name" $name
      "price" $price
    })))

;; 라우트에 추가
(defn route [$req]
  (let [[$method (get $req "method")]
        [$path (get $req "path")]]
    (cond
      [(and (= $method "GET") (= $path "/"))
       (handle-index $req)]
      
      [(and (= $method "GET") (= $path "/api/products"))
       (handle-api-products $req)]
      
      [(and (= $method "POST") (= $path "/api/create-product"))
       (handle-api-create-product $req)]
      
      [true (server_json {"error" "Not found"} 404)])))
```

### 재시작
```bash
pm2 restart myapp
```

### 테스트
```bash
curl http://localhost:40203/api/products
curl -X POST http://localhost:40203/api/create-product \
  -H "Content-Type: application/json" \
  -d '{"name":"New Product","price":150}'
```

---

## 📚 다음 단계

### 이미 완료한 것 ✅
- [x] 서비스 생성
- [x] 리소스 프로비저닝
- [x] 배포
- [x] 기본 API 테스트

### 다음에 할 것 🎯
- [ ] 비즈니스 로직 구현
- [ ] 데이터베이스 연동
- [ ] HTML UI 추가 (Type A인 경우)
- [ ] 테스트 코드 작성
- [ ] 블로그 포스트 작성

---

## 🆘 문제 해결

### 포트 이미 사용 중
```bash
# 기존 프로세스 확인
lsof -i :40203

# 포트 변경해서 시작
pm2 start /path/to/app/server.fl --name myapp -- PORT=40250
```

### PM2 실행 안 됨
```bash
# 로그 확인
pm2 logs myapp

# PM2 상태 확인
pm2 list

# 재시작
pm2 restart myapp
```

### 문법 오류
```bash
# 괄호/브래킷 검증
python3 /home/kimjin/freelang-v11/scripts/check-parens.py /path/to/server.fl
```

---

## 📞 지원

- **문서**: [README.md](README.md), [API_REFERENCE.md](API_REFERENCE.md)
- **아키텍처**: [ARCHITECTURE.md](ARCHITECTURE.md)
- **예제**: [examples/](examples/) 폴더

---

**축하합니다! 🎉**  
첫 앱이 5분 안에 배포되었습니다!

---

**다음**: [API_REFERENCE.md](API_REFERENCE.md)에서 더 자세한 함수 설명을 보세요.
