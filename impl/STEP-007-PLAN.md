# STEP-007: service.create() MVP 구현 계획

## 목표
service.create($name, $description) 완전 구현 + 5개 테스트

## 4단계 구현
1. **포트 관리**: PORT_REGISTRY 호출 → 자동 할당
2. **메타데이터**: .projectrc.json 생성
3. **FREEDOC**: FREEDOC.fds 초기화
4. **폴더**: app/, data/, logs/ 자동 생성

## 테스트 5개
1. 포트 자동할당 검증
2. 폴더 구조 생성 확인
3. .projectrc.json 유효성 검사
4. FREEDOC.fds 파싱 검증
5. 메타데이터 일관성 검사

## 구현 세부
- platform.fl: 완성
- platform-test.fl: 5개 테스트 케이스
- verify.sh: 통합 검증 스크립트
