# 똑똑하마

<img src="assets/app_icon/app_icon.png" width="120" alt="똑똑하마 아이콘" />

하마와 함께 매일 상식 퀴즈를 풀고, 맞힌 문제는 정해진 날에 다시 복습하는 학습 앱입니다.
퀴즈로 모은 코인으로 하마를 꾸미고 하마 스티커를 모아 카카오톡으로 보낼 수 있습니다.
Flutter로 만들었고 웹·안드로이드·iOS에서 실행할 수 있습니다.

- 웹: https://smart-hama.vercel.app
- 백엔드: [team-hippocrates/hama-backend](https://github.com/team-hippocrates/hama-backend) (FastAPI, API 명세는 `/docs`)

## 화면

| 홈 | 퀴즈 | 하마 꾸미기 | 스티커 샵 |
| --- | --- | --- | --- |
| <img src="docs/screenshots/home.png" width="200" alt="홈" /> | <img src="docs/screenshots/quiz.png" width="200" alt="퀴즈" /> | <img src="docs/screenshots/shop_customize.png" width="200" alt="하마 꾸미기" /> | <img src="docs/screenshots/shop_sticker.png" width="200" alt="스티커 샵" /> |

| 마이페이지 | 스티커 보내기 | 앱 시작 화면 |
| --- | --- | --- |
| <img src="docs/screenshots/mypage.png" width="200" alt="마이페이지" /> | <img src="docs/screenshots/sticker_send.png" width="200" alt="스티커 보내기" /> | <img src="docs/screenshots/launch_screen.png" width="300" alt="앱 시작 화면" /> |

## 주요 기능

| 기능 | 내용 |
| --- | --- |
| 로그인·회원가입 | 이메일 로그인, 아이디·이름·닉네임·생년월일 입력 |
| 비밀번호 찾기·변경 | 메일로 받은 인증번호 6자리 확인 → 새 비밀번호 저장 |
| 홈 | 오늘의 퀴즈, 연속 출석, 오늘 정답률, 복습할 문제, 꾸민 하마 |
| 퀴즈 | 객관식·OX, 난이도 선택, 4개 분야 랜덤(AI 출제), 결과 화면, 코인 받기 |
| 복습 | 처음 맞힌 날로부터 3·7·14·30일에 다시 풀기, 틀리면 맞힐 때까지 다시 풀기 |
| 출석 | 연속 출석, 출석 코인 |
| 하마 꾸미기 | 모자·안경·목 장식·배경·옷 세트, 입어 보기는 무료, 옷 위에 장신구 겹쳐 입기 |
| 스티커 | 스티커 구매·보관함, 카카오톡으로 보내기 (폰: 공유 창 / PC: 복사하기·저장하기) |
| 마이페이지 | 프로필 수정, 오답 노트, 복습 일정, 알림 설정, 로그아웃, 회원 탈퇴 |
| 복습 알림 | 복습할 날 "오늘의 퀴즈" 시간에 기기 알림 (안드로이드·iOS만, 웹 제외) |

## 기술

- Flutter 3.41 (Dart 3.11)
- 로그인: Supabase Auth (`supabase_flutter`)
- 서버 통신: `http` (토큰이 만료되면 자동으로 새로 받고 한 번 더 요청)
- 기기 저장: `shared_preferences`
- 기기 알림: `flutter_local_notifications`, `timezone`
- 스티커 보내기: `share_plus`, 웹은 클립보드 복사·PNG 내려받기
- 그림: `flutter_svg`
- 앱 아이콘·시작 화면: `flutter_launcher_icons`, `flutter_native_splash`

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

> 백엔드(Render)는 한동안 요청이 없으면 잠들어서, 처음 열 때 홈 숫자가 "-"로 잠깐 멈춰 있을 수 있습니다.
> 1분쯤 기다리거나 새로 고침하면 정상으로 뜹니다.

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
  services/          서버·Supabase·기기 저장·알림·클립보드 처리
  screens/
    splash_screen.dart  스플래시 (로그인 여부에 따라 홈/로그인)
    auth/            로그인, 회원가입, 비밀번호 찾기
    home/            홈
    quiz/            퀴즈 풀이·결과
    attendance/      출석
    shop/            하마 꾸미기, 스티커 샵·보관함·보내기
    mypage/          마이페이지, 설정, 오답 노트, 알림 설정
  widgets/           여러 화면에서 같이 쓰는 위젯 (꾸민 하마, 화면 맞춤 등)
  theme/             색, 글씨, 테마
assets/
  images/ icons/     화면 그림 (피그마에서 받음)
  app_icon/          앱 아이콘 원본
  splash/            앱 시작 화면 원본
tool/                그림 만드는 파이썬 스크립트
docs/screenshots/    README 화면 사진
test/                위젯·서비스 테스트
```

## 그림 만들기 (tool/)

파이썬 3과 `pillow`(+ `numpy`, `scipy`)가 필요합니다. 결과 그림은 레포에 같이 올립니다.

| 스크립트 | 하는 일 |
| --- | --- |
| `python tool/hama_layers.py` | 장신구 하마 그림에서 모자·안경·목 장식만 오려 `hama_layer_*.png`로 저장하고, 눈 위치 기준점을 `lib/widgets/hama_layers.g.dart`에 적어요. 앱은 옷 입은 하마의 눈 위치에 맞춰 장신구를 겹쳐요. |
| `python tool/sticker_share.py` | 카카오톡으로 보낼 스티커 그림 `sticker_share_*.png`(136×136, 바탕색 꽉 채움)를 만들어요. 카카오톡은 투명 배경을 흰색(저장)·검은색(PC 복사)으로 보여 줘서 바탕까지 한 장으로 보내요. |

## 앱 아이콘·시작 화면

- 아이콘 원본: `assets/app_icon/app_icon.png`(1024×1024), 피그마 Page 1 > Section 2 > Frame 1948754995
  ```bash
  dart run flutter_launcher_icons        # 설정: flutter_launcher_icons.yaml
  ```
- 시작 화면 원본: `assets/splash/splash.png` (피그마 "스플래시"를 4배로 내보내 가운데만 자름)
  - 앱을 켤 때 노란 바탕 하마가 바로 뜨고, 같은 그림의 앱 스플래시로 이어집니다.
  - 안드로이드 12 이상은 동그란 아이콘 자리만 쓸 수 있어서 `splash_android12.png`(하마만)를 씁니다.
  ```bash
  dart run flutter_native_splash:create  # 설정: flutter_native_splash.yaml
  ```

## Supabase 설정

비밀번호 찾기·변경은 메일 속 링크가 아니라 인증번호 6자리로 확인합니다 (`verifyOTP`, type `recovery`).

- Authentication → Emails → **Reset Password** 템플릿에 `{{ .Token }}`이 들어가야 합니다.
- Authentication → Providers → Email: **Email OTP Expiration 300초**(앱 타이머 5분), **Email OTP Length 6**
- 실제 사용자에게 메일을 보내려면 Custom SMTP 설정을 확인합니다 (기본 메일 서버는 보낼 수 있는 양이 적습니다).

## 트러블 슈팅

만들면서 생긴 문제와 원인, 해결 방법은 [docs/troubleshooting](docs/troubleshooting/README.md)에 모아 두었어요.

- [회원가입·비밀번호 찾기에서 인증 메일을 못 보냄 (2026-12-13)](docs/troubleshooting/2026-12-13-email-send-failure.md)

## 브랜치·배포

- 작업 순서: GitHub 이슈 만들기 → `feature/...` 브랜치 → `dev`로 PR (본문에 `close #이슈번호`)
- 릴리스: `dev` → `main` PR을 합치면 GitHub Actions(`.github/workflows/deploy-vercel.yml`)가 웹을 빌드해 Vercel에 자동 배포합니다.
- 배포에 쓰는 값(Supabase 주소·키, Vercel 토큰)은 GitHub Secrets에 있습니다.
