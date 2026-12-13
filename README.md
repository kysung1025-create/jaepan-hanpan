# 재판한판

> **재판한판은 2인용 앱입니다.** 혼자서는 재판을 시작할 수 없으니, 반드시 두 사람이 서로 다른 기기 두 대로 함께 실행해 주세요.
> 화면별 사용 방법은 **[사용설명서](사용설명서.md)**에 정리했습니다.

## 웹앱 링크

### [https://jaepan-hanpan.web.app](https://jaepan-hanpan.web.app)

재판한판을 웹앱으로 배포한 주소입니다. 이 저장소의 최신 코드(main 브랜치)를 Flutter 웹으로 빌드해 Firebase Hosting에 올렸습니다.

- **설치 없이 바로 실행:** 휴대폰이나 PC의 브라우저(Chrome, Safari, Edge, 카카오톡 인앱 브라우저 등)에서 링크만 열면 실행됩니다. 앱 스토어 설치나 회원가입이 필요 없습니다.
- **모든 기능 동작:** 방 만들기, 대기실 채팅, 4차례 변론, AI 판결까지 전부 이 링크에서 확인할 수 있습니다. AI 판결에 필요한 보안 인증(App Check)도 웹앱에 설정되어 있습니다.
- **링크 공유:** 카카오톡 등으로 링크를 보내면 법정 그림과 "재판한판 · AI 모의재판" 제목이 담긴 미리보기 카드가 뜹니다. 상대에게 링크와 방 코드를 함께 보내면 바로 같은 방에 들어올 수 있습니다.
- **홈 화면에 추가:** 휴대폰 브라우저 메뉴의 "홈 화면에 추가"를 누르면 주소창 없이 앱처럼 실행할 수 있습니다.
- **처음 접속 시 로딩:** 처음 열 때 앱 파일을 내려받느라 몇 초 걸릴 수 있습니다. 두 번째부터는 더 빨리 열립니다.
- **무료 요금제로 운영:** 비용 없이 무료 요금제로 운영합니다. 하루 사용량 한도를 넘으면 그날은 판결 등 일부 기능이 멈추고 다음 날 다시 사용할 수 있습니다.

## 실행 방법 (확인용)

### 1. 웹 링크로 바로 실행 (권장)

설치 없이 아래 링크에서 바로 실행할 수 있습니다. 방 만들기부터 AI 판결까지 모든 기능이 동작합니다.

**https://jaepan-hanpan.web.app**

- 재판은 두 사람이 필요합니다. **서로 다른 기기 두 대**(예: 휴대폰 두 대, 또는 PC와 휴대폰)로 접속해 주세요. 같은 브라우저의 창 두 개는 같은 사용자로 인식되어 함께 입장할 수 없습니다.
- 한 기기에서 **새 재판 열기**로 방을 만들고, 화면에 나온 6자리 방 코드를 다른 기기에 입력해 참여합니다.
- 방을 만든 사람이 **재판 시작**을 누르면 원고 변론 → 피고 변론 → 원고 반론 → 피고 반론(각 60초)이 진행되고, 이어서 AI 판결 결과가 나옵니다.

### 2. 소스코드를 받아 로컬에서 실행

```powershell
flutter pub get
flutter run -d chrome
```

- Flutter SDK(3.x)가 필요합니다.
- 인트로, 방 만들기, 대기실 채팅, 변론 제출까지는 별도 설정 없이 동작합니다.
- **AI 판결 단계는 Firebase App Check 디버그 토큰이 있어야 동작합니다.** 토큰은 보안상 저장소에 포함하지 않았습니다. 판결까지 확인하려면 위의 웹 링크를 이용하거나, 팀에 토큰을 요청해 주세요(아래 8번 항목 참고).

---

두 사람이 방 코드로 만나 주제와 입장을 정하고, A측 변론 → B측 변론 → A측 반론 → B측 반론을 각 1분씩 진행한 뒤 Gemini AI 재판장의 점수와 판정 이유를 확인하는 Flutter 앱입니다. 실제 법률 자문이나 분쟁 해결 용도가 아닌 모의 토론 프로젝트입니다.

## 구현 흐름

```text
방 만들기/참여 → Firestore 실시간 대기실·채팅
→ A 변론 1분 → B 변론 1분 → A 반론 1분 → B 반론 1분
→ Firebase AI Logic으로 Gemini 판결 → Firestore 결과 공유
```

- Flutter 앱에서 Firebase 익명 인증과 Cloud Firestore를 사용합니다.
- Gemini 호출은 Flutter의 `firebase_ai` SDK와 Firebase AI Logic을 통해 보냅니다.
- API 키를 앱에 직접 넣지 않습니다.
- 판결은 `rooms/{roomCode}/verdicts/final`에 저장합니다.
- 모델은 Spark에서 결제 계정 없이 쓸 수 있는 `gemini-3.5-flash-lite`입니다.

## Firebase 무료 Spark 프로젝트 연결

1. Firebase Console에서 프로젝트를 만들고 **Spark 요금제**를 유지합니다. 결제 계정을 연결할 필요가 없습니다.
2. Firebase 프로젝트에 Android 앱 ID `com.jaepanhanpan.jaepan_hanpan`을 등록합니다.
3. **Authentication → 로그인 방법 → 익명** 로그인을 사용 설정합니다.
4. **Firestore Database**를 생성합니다.
5. Firebase Console의 **Firebase AI Logic**에서 시작 설정을 완료하고 **Gemini Developer API**를 선택합니다.
6. FlutterFire CLI로 앱 설정을 생성합니다. 프로젝트 폴더에서 실행합니다.

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   `lib/firebase_options.dart`가 실제 Firebase 앱 설정으로 바뀝니다. 이 값은 Firebase 앱 식별 설정이며 Gemini API 키가 아닙니다.

7. Firebase Console의 **Firestore → Rules**에 프로젝트의 `firestore.rules` 내용을 붙여 넣고 게시합니다. 이 규칙은 방 상태와 네 차례의 변론 제출을 검증합니다. 앱 코드를 받는 팀원이 있어도 Firebase 규칙은 자동 반영되지 않으므로, 프로젝트 관리자가 이 파일을 Firebase Console에 게시해야 합니다.
8. 팀 개발 시 App Check는 Firebase 서비스별 상태를 확인합니다. **2026-11-30 현재 이 프로젝트 콘솔은 Firebase AI Logic이 `기본 보호 - 적용됨`, Cloud Firestore가 `모니터링`, Authentication이 `적용되지 않음`으로 표시됩니다.** 따라서 App Check 토큰이 없어도 Firestore의 App Check 검사나 익명 인증 단계에서 차단되지는 않습니다. 다만 Firestore 보안 규칙은 계속 적용되고, Gemini 판결 요청은 AI Logic의 App Check 적용 상태 때문에 유효한 디버그 토큰이 필요합니다.

   로컬 발표·개발용이라면 Firestore는 현재 모니터링 상태로 두고, Authentication도 현재 상태를 유지하면 됩니다. Gemini는 App Check를 적용한 채 디버그 제공자를 사용할 수 있습니다. 이때 앱을 정식 attestation 제공자(예: Web reCAPTCHA Enterprise, Android Play Integrity)에 등록할 필요는 없지만, 디버그 토큰은 등록해야 합니다. App Check의 **앱** 목록에서 Web/Android 행에 `등록되지 않음`이라고 표시되는 것은 정식 증명 제공자 등록 상태이며, 로컬 디버그 토큰 관리와는 별개입니다. 각 행의 메뉴에서 **디버그 토큰 관리**를 열 수 있습니다.

   이 팀은 Chrome 테스트용 Web 공동 토큰 하나를 함께 사용할 수 있습니다. 현재 사용 중인 `.appcheck-local\web-appcheck.debug.json`을 팀원에게 비공개로 전달하고, 각자 프로젝트 폴더의 같은 경로에 저장하면 됩니다. 이 파일은 Git에서 제외되므로 GitHub에 올리지 마세요. 현재 앱이 Gemini 판결까지 정상 실행되고 이 토큰이 Firebase Console의 Web 앱 디버그 토큰 목록에 등록돼 있다면 추가 등록은 필요하지 않습니다. 팀원에게 Firebase Console 권한을 줄 필요도 없습니다.

   개인 Web 토큰을 따로 쓰고 싶은 팀원은 프로젝트 폴더에서 다음을 실행해 토큰 파일을 만들 수 있습니다. 마지막 줄에 표시되는 값을 Firebase Console의 **Web 앱** 디버그 토큰 목록에 등록합니다. 기존 공동 토큰 대신 개인 토큰을 쓰는 선택 사항입니다.

   ```powershell
   New-Item -ItemType Directory -Force .appcheck-local | Out-Null
   $webToken = [guid]::NewGuid().ToString()
   @{ APP_CHECK_DEBUG_TOKEN = $webToken } | ConvertTo-Json | Set-Content .appcheck-local\web-appcheck.debug.json -Encoding ascii
   $webToken
   ```

   Android도 테스트할 팀원은 별도의 토큰을 만들어 Firebase Console의 **Android 앱**에 등록합니다.

   ```powershell
   $androidToken = [guid]::NewGuid().ToString()
   @{ APP_CHECK_DEBUG_TOKEN = $androidToken } | ConvertTo-Json | Set-Content .appcheck-local\appcheck.debug.json -Encoding ascii
   $androidToken
   ```

   토큰 설정 파일은 각 컴퓨터의 로컬 설정이며 `.appcheck-local/`은 Git에서 제외됩니다. 공동 토큰을 쓰더라도 토큰이나 토큰 파일을 GitHub에 올리지 마세요. Firebase AI Logic 로컬 요청은 등록된 디버그 토큰으로 인증됩니다.

   공동 토큰을 새로 발급하거나 기존 토큰이 등록되지 않은 경우에는 Firebase Console의 **Web 앱 → 디버그 토큰 관리**에서 한 번 등록하면 됩니다. 공동 토큰을 쓰는 모든 팀원이 같은 허용 토큰으로 요청하므로 팀 내부에서만 전달하세요. 토큰이 노출되면 Console에서 해당 토큰을 삭제하고 새 토큰으로 교체하세요.

9. 앱을 실행합니다.

   ```powershell
   flutter pub get
   flutter run --dart-define-from-file=.appcheck-local\appcheck.debug.json
   ```

   Android 디버그 토큰은 프로젝트 폴더 안의 Git 제외 경로 `.appcheck-local\appcheck.debug.json`에서 읽습니다.

10. 웹 브라우저에서 실행하려면 Chrome을 설치하고 다음 명령을 사용합니다.

   ```powershell
   flutter run -d chrome --dart-define-from-file=.appcheck-local\web-appcheck.debug.json
   ```

   웹 App Check 디버그 토큰은 프로젝트 폴더 안의 Git 제외 경로 `.appcheck-local\web-appcheck.debug.json`에서 읽습니다. 팀원들은 비공개로 전달받은 공동 설정 파일을 이 위치에 저장하고 같은 Firebase 프로젝트로 테스트할 수 있습니다.

## Firestore 구조

```text
rooms/{roomCode}
  topic, stanceA, stanceB, hostId, participantIds, submittedUserIds
  status, phase, turnIndex, activeTurn, activeUserId, phaseEndsAt
  judgeLockOwner, judgeLockToken, judgeLockAt
  participants/{uid}       // 닉네임, A/B측
  messages/{messageId}     // 대기실 채팅
  submissions/{uid}/turns/openingA   // A측 변론
  submissions/{uid}/turns/openingB   // B측 변론
  submissions/{uid}/turns/rebuttalA  // A측 반론
  submissions/{uid}/turns/rebuttalB  // B측 반론
  verdicts/final           // 점수, 승자, 판정 이유, 절충안
```

방장이 시작하면 A측 변론, B측 변론, A측 반론, B측 반론 순으로 진행합니다. 각 순서는 60초가 지나거나 현재 참가자가 먼저 제출하면 다음 차례로 넘어갑니다. 네 차례가 끝나면 한 기기가 짧은 잠금을 얻어 네 글 모두를 Gemini에 전달하고, 판결을 Firestore에 저장해 양쪽 기기에 공유합니다.

이 순서 정보가 없는 업데이트 전 진행 중인 방은 이어서 사용할 수 없으므로, 새 버전에서는 새 방을 만들어 재판을 시작하세요.

## 판결 기준

| 기준 | 배점 |
|---|---:|
| 논리적 타당성 | 30 |
| 근거의 신뢰성 | 25 |
| 상대 주장 고려·대응 | 25 |
| 명확성·일관성 | 20 |

Gemini는 한국어 점수와 이유, 절충안을 JSON 구조로 반환합니다. 앱은 점수 범위를 확인하고 총점으로 승자를 정합니다. 동점이면 무승부입니다. 외부 자료 검색은 하지 않으므로 변론에 없는 사실을 검증했다고 안내하지 않습니다.

이 앱은 개인 로컬 테스트와 대학 발표용 시연을 위한 클라이언트 중심 구조입니다. 클라이언트에서 판결 요청을 하기 때문에 운영 서비스 수준의 조작 방지나 심판 독립성이 보장되지는 않습니다. 결과 화면의 AI 판결 안내를 유지해 주세요.
