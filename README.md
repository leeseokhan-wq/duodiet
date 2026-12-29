# DuoDiet — 실제 공유용 웹앱 초안

## 현재 포함된 기능
- Supabase 이메일 회원가입/로그인
- 커플 공간 생성 및 8자리 초대코드 참여 (최대 2명)
- 공유 음식 데이터베이스 및 식단 기록
- 개인 계정에 귀속되는 목표와 체중/인바디 기록
- 식단 입력 화면에서 음식 DB 즉시 검색/선택
- 인아웃 캡처 이미지의 브라우저 OCR (한국어+영어, Tesseract.js)
- OCR 결과 검토 후 음식 DB 저장

## 중요한 상태
이 프로젝트는 **배포 가능한 소스코드**입니다. 아직 실제 서비스 URL은 아닙니다.
실제 공유를 활성화하려면 Supabase 프로젝트를 만들고 설정값을 넣어야 합니다.
배포·인증·DB 연결은 사용자의 Supabase/Vercel 계정 권한이 필요합니다.

## 1) Supabase 설정
1. https://supabase.com 에서 프로젝트 생성
2. SQL Editor에서 `schema.sql` 전체 실행
3. Authentication > URL Configuration에 배포 도메인을 추가
4. Project Settings > API에서 Project URL과 anon/publishable key 확인
5. `config.example.js`를 `config.js`로 복사하고 두 값을 입력
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
6. **service_role 키는 절대 config.js에 넣지 마세요.**

## 2) 로컬 실행
정적 파일 서버로 실행해야 합니다. 파일을 더블클릭(file://)하지 마세요.
예: `python -m http.server 8000` 실행 후 `http://localhost:8000`

## 3) Vercel 배포
1. GitHub에 이 폴더를 저장소로 업로드
2. Vercel에서 해당 저장소를 Import
3. Framework Preset은 Other, Build Command는 비워두고 Output Directory는 `.` 로 설정
4. `config.js`는 예시를 복사해 실제 프로젝트 값으로 수정한 뒤 배포
5. 배포된 URL을 Supabase Auth URL Configuration의 Site URL / Redirect URLs에 등록

## 4) 첫 연결 흐름
1. 석한 계정 회원가입 → 프로필 표시 이름을 `석한`으로 설정
2. 커플 공간 만들기 → 초대코드 전달
3. 서현 계정 회원가입 → 프로필 표시 이름을 `서현`으로 설정
4. 초대코드 입력 → 연결
5. 이후 음식 DB/식단과 목표 및 체중·인바디 요약 그래프는 두 사람에게 공유됩니다. 측정 기록의 수정·삭제 및 메모는 본인 전용입니다.

## 기존 배포의 체중·인바디 공유 업데이트
기존 Supabase 프로젝트에는 SQL Editor에서 `supabase/migrations/202612290001_couple_body_trends.sql`만 한 번 실행하세요. 기존 기록 및 RLS 정책은 변경하지 않습니다. 새 프로젝트는 `schema.sql`에 이미 포함되어 있습니다.

## OCR 안내
OCR은 브라우저 안에서 Tesseract.js로 글자를 읽습니다. 캡처 이미지의 해상도, 폰트, 표 레이아웃에 따라 값이 잘못 추출될 수 있습니다.
현재 자동 채움은 단순 패턴 기반이며, 숫자와 기준량은 반드시 원본 화면과 대조해야 합니다.
더 높은 정확도의 AI 이미지 분석은 별도 서버 함수와 AI API 키가 필요합니다. API 키를 브라우저 코드에 직접 넣지 마세요.

## 보안 메모
- RLS 정책으로 음식/식단은 커플 구성원만 접근할 수 있게 제한합니다.
- 체중·인바디 요약은 인증된 같은 커플에게만 `get_couple_body_trends()`로 공유합니다. 개인 메모와 기록 수정·삭제 권한은 본인 전용입니다.
- 초대코드는 전달받은 사람만 사용할 수 있도록 안전하게 전달하세요.
- 첫 버전 사진 bucket은 public URL 방식입니다. 사진을 더 엄격히 보호하려면 private bucket + signed URL로 전환하세요.
- 운영 전에는 계정 삭제, 초대코드 재발급, 탈퇴/연결 해제, 백업 정책을 추가하는 것을 권장합니다.
