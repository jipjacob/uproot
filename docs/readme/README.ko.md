<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <b>한국어</b> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  남은 파일까지 함께 제거하는 Mac용 앱 제거 도구입니다.<br>
  Apple 실리콘 네이티브, Swift로 작성되었습니다.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Uproot 다운로드</b></a> · macOS 26 이상
</p>

앱을 휴지통으로 드래그하면 앱의 설정, 캐시, 백그라운드 항목이 디스크에 남습니다. Uproot는 앱과 앱이 남긴 모든 파일을 함께 제거합니다.

- 제거하기 전에 찾은 항목을 보여 주며, 무엇을 제거할지는 사용자가 선택합니다
- 항목을 휴지통으로 이동하며 영구 삭제하지 않고, 되돌려 놓는 것도 도와줍니다
- 오래전에 제거한 앱의 남은 파일을 찾습니다
- 앱이 라이브러리 밖에 둔 항목(명령줄 도구, 플러그인, 점으로 시작하는 폴더)을 찾는 선택형 정밀 검색
- VPN 구성처럼 제거할 수 없는 항목과 그것을 제거할 위치를 알려 줍니다
- 관리자 암호가 필요한 앱도 Finder를 통해 제거합니다
- 무료 오픈 소스이며 계정, 추적, 네트워크 접근이 없습니다
- 14개 언어 지원: 영어, 중국어(간체 및 번체), 일본어, 한국어, 독일어, 프랑스어, 스페인어, 포르투갈어(브라질), 이탈리아어, 네덜란드어, 폴란드어, 러시아어, 터키어

Uproot는 네이티브 SwiftUI 앱입니다. Apple 실리콘과 macOS 26이 설치된 Intel Mac에서 실행됩니다.

## 설치

1. [최신 릴리스](https://github.com/jipjacob/uproot/releases/latest)에서 `Uproot-x.y.z.zip`을 다운로드합니다.
2. 압축을 풀고 **Uproot**를 **응용 프로그램** 폴더로 드래그합니다.
3. Uproot를 엽니다. macOS에서 악성 코드가 있는지 확인할 수 없다는 메시지가 나타납니다. **완료**를 클릭합니다.
4. **시스템 설정 → 개인정보 보호 및 보안**을 열고 아래로 스크롤하여 Uproot 메시지 옆의 **그래도 열기**를 클릭합니다. 암호 또는 Touch ID로 확인합니다.
5. Uproot를 다시 엽니다. **전체 디스크 접근 권한**을 요청하고 방법을 안내합니다. **지금 안 함**을 선택할 수도 있으며, 이 경우에도 Uproot는 작동하지만 일부 남은 파일이 그대로 남습니다.

3단계와 4단계는 한 번만 필요합니다. Uproot는 무료이며 유료 Apple 개발자 인증서로 서명되어 있지 않아 macOS에서 이를 확인합니다. Apple은 [확인되지 않은 개발자의 Mac 앱 열기](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac)에서 이를 설명합니다. 앱이 하는 일을 직접 확인하고 싶다면 모든 코드가 여기에 공개되어 있습니다.

### 전체 디스크 접근 권한이 필요한 이유

macOS는 다른 앱이 샌드박스 컨테이너에 보관하는 데이터 등 라이브러리의 일부를 보호합니다. 전체 디스크 접근 권한이 없으면 macOS가 어떤 앱도 이러한 항목을 이동하지 못하게 하므로 그대로 남게 됩니다. Uproot는 선택한 앱에 속한 파일을 찾기 위해서만 이 폴더를 읽습니다.

### 업데이트

새 버전을 다운로드하여 응용 프로그램 폴더로 드래그해 기존 앱을 대체합니다. 기록은 유지됩니다. macOS에서 전체 디스크 접근 권한을 다시 요청할 수 있으며, 이 경우 허용하십시오.

## 사용법

**앱**에는 Mac에 있는 앱이 표시됩니다. 앱을 선택하거나 Finder에서 윈도우로 앱을 드래그합니다. Uproot는 앱과 찾은 모든 관련 파일을 종류별로 묶어 크기와 함께 보여 줍니다. 보관하려는 항목은 선택을 해제하거나 **전체 선택**을 사용한 다음 **휴지통으로 이동**을 클릭합니다.

**정밀 검색**은 도구 막대에 있는 버튼이며 기본적으로 꺼져 있습니다. 켜면 Uproot는 다음 항목도 찾습니다.

- 홈 폴더에 있으며 앱 이름이 붙은 숨김 폴더(예: `~/.docker`)와 `~/.config` 및 `/Users/Shared`의 폴더
- 앱이 설치한 플러그인(예: 오디오 플러그인 및 환경설정 패널)
- `/usr/local/bin`에 있는, 앱으로 연결되는 링크인 명령줄 도구
- 앱의 설치 패키지가 `/Library` 또는 `/usr/local`에 둔 개별 파일(설치 프로그램 자체의 목록에서 읽음)

정밀 검색으로 추가되는 모든 항목에는 **정밀 검색** 표시가 있으며 미리 선택되어 있지 않습니다. 이러한 위치에는 보관하려는 설정이나 다른 소프트웨어도 사용하는 파일이 있을 수 있으므로 사용자가 직접 선택합니다.

**남은 파일**은 더 이상 Mac에 없는 앱의 파일을 찾습니다. 여기서는 미리 선택된 항목이 없습니다. 각 항목에는 파일이 마지막으로 변경된 시기가 표시됩니다. 날짜가 최근이면 무언가 아직 사용 중이라는 뜻입니다. 다른 앱이 아직 설치되어 있는 개발자의 항목은 해당 앱이 아직 사용 중일 수 있으므로 별도로 표시됩니다.

**기록**은 무언가를 제거하면 나타납니다. 휴지통으로 이동한 항목이 표시되며, 휴지통을 비우기 전까지는 클릭 한 번으로 되돌려 놓을 수 있습니다. 관리자 암호가 필요했던 항목은 Finder가 이동했으므로, 휴지통에서 직접 Finder의 **되돌려 놓기**로 되돌려 놓으십시오. 기록에는 어떤 항목인지 표시됩니다.

앱이 처음으로 관리자 암호를 필요로 하면 macOS에서 Uproot가 Finder를 제어해도 되는지 묻습니다. Uproot는 해당 항목을 이동하는 데 Finder를 사용하며, Finder가 암호를 요청합니다.

## Uproot가 제거 대상을 정하는 방법

추측하는 제거 도구는 엉뚱한 파일을 제거할 수 있습니다. Uproot는 정해진 규칙을 따릅니다.

- 앱이 데이터를 보관하는 폴더(예: `~/Library/Caches`, `Preferences`, `Containers`, `Application Support`)만 살펴보며, 그 폴더 바로 안에 있는 항목만 대상으로 합니다. 사용자의 문서는 대상이 아닙니다.
- 앱의 번들 식별자로 이름이 지정되었거나 앱에 표시되는 이름과 정확히 같은 파일만 해당 앱의 파일로 봅니다. Uproot는 이름의 일부만으로 일치시키지 않습니다.
- Apple 자체 앱과 `com.apple.*`라는 이름의 항목은 제거하지 않습니다.
- 설치된 다른 앱이 소유할 수 있는 파일은 그대로 두거나, 선택되지 않은 상태로 이유와 함께 표시합니다.
- 앱이 포함하지만 직접 만들지 않은 보조 프로그램(예: 번들된 Python이나 업데이터)은 대상이 아닙니다. 해당 파일은 다른 곳에 설치된 그 소프트웨어에 속합니다.
- 앱이 먼저 처리됩니다. macOS가 앱 이동을 거부하면 앱의 데이터는 그대로 남습니다.
- 영구적으로 삭제하는 코드는 없습니다. 모든 항목은 휴지통으로 이동합니다.

## Uproot가 건드리지 않는 항목

제거하려는 앱에 대해 다음 항목이 보이면 Uproot가 알려 주고 해당 위치를 열어 줍니다.

- 앱이 추가한 VPN 및 네트워크 필터 구성. macOS는 이를 모든 앱의 것과 함께 보호된 파일 하나에 보관하므로, 시스템 설정의 VPN에서 제거하십시오.
- 앱이 로그인할 때 실행하는 보조 프로그램. macOS는 이를 일반 › 로그인 항목 및 확장 프로그램에 표시합니다.
- 이미 실행 중인 백그라운드 항목. 해당 파일은 휴지통으로 이동하지만, 로그아웃하거나 재시동할 때까지 계속 실행됩니다.

또한 다음 항목은 절대 건드리거나 읽지 않습니다.

- 사용자의 키체인. 앱이 암호나 토큰을 저장했을 수 있으므로 키체인 접근에서 앱 이름을 찾아보십시오.
- 사용자 자신의 파일 안에 있는 폴더(예: 앱이 문서 폴더에 만든 폴더).
- 설치 프로그램이 만든 폴더. 정밀 검색은 설치 프로그램의 폴더가 아닌 개별 파일만 제시합니다.

## 소스에서 빌드

Xcode 26 이상이 필요합니다.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

**Uproot** 스킴을 선택하고 실행합니다. 프로젝트 파일은 [XcodeGen](https://github.com/yonaskolb/XcodeGen)으로 `project.yml`에서 생성되며, 변경한 후에는 `xcodegen generate`를 실행하십시오.

파일을 찾고 제거하는 규칙은 `UprootCore` 패키지에 있으며 자체 테스트가 있습니다.

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

번역은 언어마다 파일 하나씩 `Localization/`에 있으며, `python3 scripts/make-strings.py`가 이를 확인하고 문자열 카탈로그를 작성합니다. `scripts/e2e.sh Uproot <folder>`는 빌드한 앱을 가상의 Mac에서 실행하여 더미 앱 하나를 스캔, 제거, 복원합니다. `scripts/release.sh <version>`은 릴리스용 zip을 빌드합니다.

**Uproot Lite** 스킴은 향후 Mac App Store 버전을 위해 남겨 둔 샌드박스 변형입니다. 샌드박스로 인해 설치 패키지로 설치된 앱과 다른 앱의 컨테이너를 이동할 수 없으므로 릴리스하지 않습니다.

## 라이선스

[MIT](../../LICENSE)
