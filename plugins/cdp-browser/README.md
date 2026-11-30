# cdp-browser

별도 프로필로 띄운 Chrome/Edge에 원격 디버깅 포트(CDP)로 붙어서, Claude Code CLI에서 브라우저를 다루는 플러그인입니다.

- **MCP**: [Chrome DevTools MCP](https://github.com/ChromeDevTools/chrome-devtools-mcp)를 `--browser-url=http://127.0.0.1:${CDP_PORT:-9222}`로 등록합니다.
- **스킬** `cdp-browser`: 브라우저 띄우기, 포트 확인, 로그인은 사람이 직접, 스냅샷으로 읽기, 작업 간격, 끝나면 닫기.
- **훅**: `evaluate_script`(페이지 안 JS 실행)를 막습니다. 화면을 거치지 않고 사이트 내부 API를 부르는 일을 막기 위해서입니다.

## 왜 별도 프로필인가

- 평소 쓰는 프로필(메일, 회사 SSO 등)이 에이전트에 노출되지 않습니다. 디버그 프로필에는 작업할 사이트만 로그인합니다.
- Chrome 136부터 기본 데이터 디렉터리에서는 `--remote-debugging-port`가 무시됩니다. `--user-data-dir`로 별도 폴더를 줘야 합니다.
- 원격 디버깅은 실행할 때 주는 플래그라, 디버그 인스턴스를 띄운 동안에만 포트가 열립니다. 창을 닫으면 포트도 닫힙니다.
- 확장 프로그램이 필요 없어서, 확장 설치가 막힌 환경에서도 쓸 수 있습니다.

## 설치

```
/plugin marketplace add jhflow/claude-plugins
/plugin install cdp-browser@jhflow-plugins
```

이미 `claude mcp add chrome-devtools ...`로 같은 서버를 등록해 두었다면, 중복되지 않도록 그 등록은 지웁니다(`claude mcp remove chrome-devtools`).

## 사용

```sh
# 1) 디버그 브라우저 띄우기 (macOS/Linux)
sh plugins/cdp-browser/skills/cdp-browser/scripts/launch-browser.sh chrome   # 또는 edge

# 2) 그 창에서 작업할 사이트에 직접 로그인 (처음 한 번, "로그인 상태 유지"를 켠다)

# 3) Claude Code에서 작업 요청. 끝나면 디버그 브라우저 종료(Cmd+Q)
```

Claude에게 브라우저를 띄워 달라고 해도 됩니다. 스킬에 같은 절차가 들어 있습니다.

"로그인 상태 유지"를 켜지 않으면 세션 쿠키로 로그인되는 사이트가 많아, 브라우저를 닫으면 프로필 폴더가 남아 있어도 로그아웃됩니다.

포트를 바꾸려면 Claude Code를 시작하기 전에 `CDP_PORT`를 설정합니다. 프로필 폴더는 `CDP_PROFILE_DIR`로 바꿉니다(기본 `~/.chrome-debug-profile`, `~/.edge-debug-profile`).

## 주의

- 포트가 열려 있는 동안에는 같은 기기의 다른 프로세스도 그 브라우저에 붙을 수 있습니다. `127.0.0.1`에만 열리므로 외부에서는 붙을 수 없습니다. 작업이 끝나면 닫으세요.
- 관리되는 기기에서는 `RemoteDebuggingAllowed` 정책으로 원격 디버깅이 막혀 있을 수 있습니다(`chrome://policy`, `edge://policy`).
- 사이트 이용약관과 요청 빈도 제한을 지키는 것은 사용자 책임입니다. 스킬은 사람처럼 천천히 하고, 429나 캡차가 나오면 멈추도록 안내합니다.

## 버전

- 0.1.1: 실행 스크립트가 `--profile-directory=Default`로 띄워 프로필 선택 화면을 건너뜁니다. 로그인 상태 유지 안내를 추가했습니다.
- 0.1.0: 띄우기·연결·읽기 절차, `evaluate_script` 차단. 클릭으로 쓰는 절차는 기본 원칙만 담았습니다.
