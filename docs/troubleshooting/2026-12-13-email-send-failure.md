# 회원가입·비밀번호 찾기에서 인증 메일을 못 보냄

- 날짜: 2026-12-13
- 관련: 이슈 #74(가입 인증번호), #77(메일 발송 실패 안내)
- 상태: 임시 해결 (Confirm email 끔 + Custom SMTP 끔). 일반 사용자에게 메일을 보내려면 메일 서버 수정 필요

## 증상

1. 배포된 페이지(smart-hama.vercel.app)에서 **회원가입이 갑자기 안 됨**
   - 화면: "회원가입 중 문제가 생겼어요. 잠시 후 다시 시도해주세요."
2. **비밀번호 찾기**에서 "인증번호 받기"를 누르면 실패
   - 화면: "요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요."
   - 전에는 둘 다 잘 됐어요.

![고치기 전 비밀번호 찾기 화면](images/mail_send_before.png)

브라우저 콘솔(F12 → Console)에는 이렇게 찍혔어요.

![콘솔 오류](images/mail_send_console.png)

```
회원가입 실패: {"code":"unexpected_failure","message":"Error sending confirmation email"} / 코드: null / 상태: 500
비밀번호 재설정 메일 실패: AuthRetryableFetchException(message: {"code":"unexpected_failure","message":"Error sending recovery email"}, statusCode: 500)
```

## 원인

![원인 흐름](images/mail_send_flow.png)

- 남의 이메일로도 가입되는 문제를 막으려고, 가입할 때 메일로 6자리 인증번호를 받게 바꿨어요(#74).
- 그래서 Supabase에서 두 가지를 같이 켰어요.
  - **Confirm email**: 가입하면 인증 메일을 보내야 함
  - **Custom SMTP**: Supabase 기본 메일은 팀원 주소로만, 한 시간에 몇 통만 보낼 수 있어서 직접 메일 서버를 연결함
- 그런데 연결한 **메일 서버 설정이 틀려서** 메일 서버가 보내기를 거절했어요.
  - Supabase는 메일을 못 보내면 `500 unexpected_failure`와 `Error sending … email`을 돌려줘요.
  - 가입은 통째로 취소돼요. 그래서 계정이 반쯤 만들어진 채 남지는 않아요.
- **전에는 됐던 이유**
  - 전에는 Confirm email이 꺼져 있어서 가입할 때 메일을 아예 안 보냈어요.
  - 비밀번호 찾기는 Supabase 기본 메일을 써서 팀원 주소로는 메일이 나갔어요.
- 앱 코드 문제는 아니에요. 다만 앱이 이 오류를 일반 문구로만 보여 줘서 원인을 알기 어려웠어요.

## 해결

### 1. 임시: 가입은 다시 되게 (완료)

- Supabase → Authentication → Sign In / Providers → Email → **Confirm email 끄기**
- 확인한 결과
  - 설정 `mailer_autoconfirm: true`
  - 테스트 이메일로 가입 → 바로 로그인 → 백엔드 `users/me`·`reviews/due`·`statistics` 모두 200
- 앱은 메일 인증이 꺼져 있으면 인증번호 화면 없이 바로 홈으로 가요. 그래서 코드는 고칠 필요가 없어요.

### 2. 앱: 메일 발송 실패를 정확히 안내 (#77)

- 메일을 못 보내면 "인증 메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요."로 알려 줘요. 가입과 비밀번호 찾기 둘 다예요.
- 웹에서는 오류 코드(`code`)가 비어 오고 `message` 안에 JSON으로 들어와요. 그래서 `message`에 `error sending`이 있는지로 가려요(`isMailSendFailure`).

![고친 뒤 비밀번호 찾기 화면](images/mail_send_after.png)

### 3. 임시: 비밀번호 찾기 메일 살리기 (완료)

- Supabase → Authentication → Emails → SMTP Settings → **Enable Custom SMTP 끄기** (백엔드)
- 확인한 결과
  - 비밀번호 찾기 요청에서 `500 Error sending recovery email`이 더는 나오지 않음
  - Supabase 기본 메일로 돌아가서, 팀원 주소로는 인증번호 메일이 감
  - `@example.com` 같은 가짜 주소는 `400 email_address_invalid`로 거절됨. 기본 메일의 정상 동작이에요.
- 한계: 기본 메일은 **팀원 주소로만, 한 시간에 몇 통만** 보내요. 일반 사용자는 아직 비밀번호 찾기 메일을 못 받아요.

### 4. 남은 일: 메일 서버 고치기 (백엔드)

일반 사용자도 인증번호 메일을 받게 하려면 메일 서버를 제대로 고쳐야 해요.

- **제대로 고치기**: Supabase → Logs → Auth에서 같은 시각의 오류를 보고 SMTP 설정을 확인해요.
  - Host / Port: 465(SSL)나 587
  - 아이디 / 비밀번호
    - Gmail이면 2단계 인증을 켠 뒤 만든 **앱 비밀번호**(16자리)
    - Resend면 아이디는 `resend`, 비밀번호는 API 키
  - 보내는 사람 주소
    - Gmail이면 로그인한 주소와 같아야 해요.
    - Resend나 SendGrid면 인증을 마친 도메인의 주소여야 해요.
  - 고친 뒤 **Confirm email**을 다시 켜면 인증번호 가입(#74)이 바로 동작해요.

## 배운 점

- Supabase의 메일 설정(Confirm email, SMTP)을 바꾸면 **가입과 비밀번호 찾기가 함께 영향을 받아요.** 바꾼 뒤에는 둘 다 실제로 해 봐야 해요.
- 서버 오류를 일반 문구 하나로 묶으면 원인을 찾기 어려워요. 자주 나는 오류는 따로 안내하고, 콘솔에 코드와 메시지를 남겨 둬야 해요.
