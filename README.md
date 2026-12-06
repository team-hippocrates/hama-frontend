# smart_hama

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## 비밀번호 재설정

Supabase Auth의 Redirect URLs에 배포 웹앱 주소와 `smart-hama://auth/password-recovery`를 등록합니다. 웹은 현재 사이트의 루트로 돌아오고 Android·iOS는 앱을 엽니다. PKCE 검증을 위해 재설정 요청과 링크 열기는 같은 앱 설치 또는 같은 브라우저에서 진행합니다.

배포 후 실제 이메일로 링크 수신, 새 비밀번호 저장, 새 비밀번호로 로그인을 확인합니다.
