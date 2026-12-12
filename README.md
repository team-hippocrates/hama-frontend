# 똑똑하마

<img src="assets/app_icon/app_icon.png" width="120" alt="똑똑하마 아이콘" />

하마와 함께 매일 퀴즈를 풀고, 틀린 문제는 정해진 날에 다시 복습하는 학습 앱입니다.
Flutter로 만들었고 웹·안드로이드·iOS에서 실행할 수 있습니다.

- 웹: https://smart-hama.vercel.app
- 백엔드: [team-hippocrates/hama-backend](https://github.com/team-hippocrates/hama-backend) (FastAPI, API 명세는 `/docs`)

## 주요 기능

| 화면 | 내용 |
| --- | --- |
| 로그인·회원가입 | 이메일 로그인, 아이디·이름·닉네임·생년월일 입력 |
| 비밀번호 찾기·변경 | 메일로 받은 인증번호 6자리 확인 → 새 비밀번호 저장 |
| 홈 | 오늘의 퀴즈, 복습할 문제, 학습 통계 |
| 퀴즈 | 분야 선택, OX·객관식 풀이, 결과 화면, 코인 받기 |
| 복습 | 0·3·7·14·30일차 복습, 틀리면 맞힐 때까지 다시 풀기 |
| 출석 | 연속 출석, 출석 코인 |
| 샵 | 하마 꾸미기(모자·안경·목 장식·배경·옷 세트), 스티커 구매·보관함 |
| 마이페이지 | 프로필 수정, 오답 노트, 알림 설정, 로그아웃, 회원 탈퇴 |
| 복습 알림 | 복습할 날 "오늘의 퀴즈" 시간에 기기 알림 (안드로이드·iOS만, 웹 제외) |

## 기술

- Flutter 3.41 (Dart 3.11)
- 로그인: Supabase Auth (`supabase_flutter`)
- 서버 통신: `http` (토큰이 만료되면 자동으로 새로 받고 한 번 더 요청)
- 기기 저장: `shared_preferences`
- 기기 알림: `flutter_local_notifications`, `timezone`
- 그림: `flutter_svg`

## 실행하기

### 1. 환경 변수 파일

프로젝트 루트에 `env.json`을 만듭니다. (git에 올리지 않습니다)

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_xxxx",
  "API_BASE_URL": "https://hama-backend-oaua.onrender.com"
}
```

`API_BASE_URL`은 빼면 위 배포 서버 주소를 씁니다.

### 2. 패키지 설치

```bash
flutter pub get
```

### 3. 웹으로 실행

```bash
flutter run -d web-server --web-port 3000 --dart-define-from-file=env.json
```

브라우저에서 http://localhost:3000 을 엽니다.
서버 CORS가 `localhost:3000`과 `localhost:5173`만 허용하므로 포트는 둘 중 하나를 씁니다.

```bash
# 크롬으로 바로 열기
flutter run -d chrome --web-port=5173 --dart-define-from-file=env.json
```

### 4. 안드로이드·iOS로 실행

```bash
flutter run --dart-define-from-file=env.json          # 연결된 기기
flutter build apk --dart-define-from-file=env.json    # 안드로이드 APK
```

iOS 빌드는 macOS와 Xcode가 필요합니다.

### 테스트·검사

```bash
flutter test
flutter analyze
```

## 폴더 구조

```
lib/
  main.dart          앱 시작, Supabase 초기화
  models/            서버 응답 모델 (퀴즈, 복습, 아이템, 통계 등)
  services/          서버·Supabase·기기 저장·알림 처리
  screens/
    auth/            로그인, 회원가입, 비밀번호 찾기
    home/            홈
    quiz/            퀴즈 풀이·결과
    attendance/      출석
    shop/            하마 꾸미기, 스티커
    mypage/          마이페이지, 설정, 오답 노트, 알림 설정
  widgets/           여러 화면에서 같이 쓰는 위젯
  theme/             색, 글씨, 테마
assets/
  images/ icons/     화면 그림 (피그마에서 받음)
  app_icon/          앱 아이콘 원본
test/                위젯·서비스 테스트
```

## 앱 아이콘

원본은 `assets/app_icon/app_icon.png`(1024×1024)입니다. 피그마 Page 1 > Section 2 > Frame 1948754995에서 받았습니다.
그림을 바꾸면 아래 명령으로 안드로이드·iOS·웹 아이콘을 다시 만듭니다. 설정은 `flutter_launcher_icons.yaml`에 있습니다.

```bash
dart run flutter_launcher_icons
```

## Supabase 설정

비밀번호 찾기·변경은 메일 속 링크가 아니라 인증번호 6자리로 확인합니다 (`verifyOTP`, type `recovery`).

- Authentication → Emails → **Reset Password** 템플릿에 `{{ .Token }}`이 들어가야 합니다.
- Authentication → Providers → Email: **Email OTP Expiration 300초**(앱 타이머 5분), **Email OTP Length 6**
- 실제 사용자에게 메일을 보내려면 Custom SMTP 설정을 확인합니다 (기본 메일 서버는 보낼 수 있는 양이 적습니다).

## 브랜치·배포

- 작업 순서: GitHub 이슈 만들기 → `feature/...` 브랜치 → `dev`로 PR (본문에 `close #이슈번호`)
- `main`에 push되면 GitHub Actions가 웹을 빌드해 Vercel에 자동 배포합니다 (`.github/workflows`).
- 배포에 쓰는 값(Supabase 주소·키, Vercel 토큰)은 GitHub Secrets에 있습니다.
