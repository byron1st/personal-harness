# My personal harness

[English](README.md) | **한국어**

**Claude Code**, **Codex**, **Grok Build**에서 쓰는 Agent Skills와 페르소나 서브에이전트 모음이다. 스킬은 모든 호스트가 함께 쓰고 페르소나는 호스트마다 변형이 하나씩 있다. 설치 스크립트 하나로 전부 제자리에 놓인다.

업무의 주력은 Codex, 개인 작업의 주력은 Claude Code다. Grok Build는 둘 다의 보조다. 핀은 업무용 모델을 가리키고, 개인 플랜에서 그 모델이 없으면 grok-4.7로 떨어진다. 이 fallback은 직접 모두 돌려 확인했다.

## 설치

### 사전 요구사항

| 도구 | 쓰는 곳 | 설치 |
| --- | --- | --- |
| `jq` | 설치 스크립트(`settings.json` 수정), `loki-log-search` | `brew install jq` |
| `git` | 레포 설정, `commit-code` | `brew install git` |
| `rg` | 설치 스크립트 | `brew install ripgrep` |
| `npx` (Node.js) | `library-docs`의 Context7 CLI 대체 경로와 `scripts/setup-ctx7.sh`의 `ctx7`, `codegraph` | Node.js 설치 후 `npx ctx7 login` |
| `codegraph` | CodeGraph MCP 서버, `setup-initial-repo` | `npx @colbymchenry/codegraph` |
| `gh` | personal 레포의 `commit-code` PR, `setup-initial-repo` 원격 생성 | `brew install gh` 후 `gh auth login` |
| `glab` | work 레포의 `commit-code` MR | `brew install glab` 후 `glab auth login` |
| `gcx` | `loki-log-search` | `gcx` 설치 후 `gcx config current-context` |
| `python3` | `humanize-korean`의 점수·게이트 스크립트. 없어도 규칙 목록만으로 돈다 | macOS에 기본 포함, 또는 Python 3 설치 |

쓰는 호스트(Claude Code, Codex, Grok Build)마다 아래 MCP 서버 두 개를 연결한다.

| MCP 서버 | 쓰는 곳 | 연결 |
| --- | --- | --- |
| CodeGraph | 인덱스된 레포의 코드 탐색(`codegraph_explore`). 하네스에는 CodeGraph 규칙이 따로 없다 | `codegraph install` |
| Context7 (공식 커넥터) | `library-docs`가 먼저 쓰고 없을 때만 `npx ctx7`으로 대신한다 | Claude나 ChatGPT 계정의 공식 Context7 커넥터, 또는 호스트 MCP 설정에 Context7 MCP 서버 추가 |

`gh`와 `glab`은 쓰는 레포 타입 쪽만 있으면 된다. 생성된 프로젝트가 쓰는 빌드 도구(`golangci-lint`, `mockery`, `vitest` 등)는 하네스가 아니라 그 프로젝트의 의존성이다.

### 설치 스크립트 실행

```bash
scripts/apply-to.sh codex grok        # 업무용 호스트
scripts/apply-to.sh claude grok       # 개인용 호스트
scripts/apply-to-all.sh               # 셋 다
```

실행할 때마다 공유 스킬을 `~/.agents/skills`에, 런타임 스크립트를 `~/.agents/scripts`에 설치하고 이 체크아웃 경로를 `~/.agents/harness-source`에 기록한다. 전역 지침은 없다. 모든 규칙은 해당 작업이 생길 때 로드되는 스킬에 있으므로 `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.grok/rules/AGENTS.md`는 건드리지 않는다. 그다음 호스트별로 아래가 들어간다.

| 호스트 | 페르소나 | 스킬 |
| --- | --- | --- |
| Claude Code | `~/.claude/agents/` | `~/.claude/skills/`에 심볼릭 링크 |
| Codex | `~/.codex/agents/*.toml` | `~/.agents/skills`에서 읽음 |
| Grok Build | `~/.grok/agents/` | `~/.agents/skills`에서 읽음 |

페르소나 디렉터리는 실행할 때마다 비우고 다시 채우므로, 설치된 사본이 아니라 이 레포의 원본을 고친다. Claude 설치 스크립트는 런타임 스크립트 세 개의 Bash 허용 규칙을 `permissions.allow`에 덧붙이고 나머지 설정은 건드리지 않는다. 하네스는 hook을 제공하지 않는다. 설치할 때마다 이전 버전이 설치한 hook을 지우고 사용자가 직접 둔 hook은 남긴다. 이전 버전이 설치한 Cursor CLI 플러그인도 지운다.

### Grok Build: compat 스캐너 끄기

Grok Build는 따로 끄지 않으면 다른 에이전트의 폴더까지 읽는다. 하네스는 Grok 자체 경로만 쓰므로 `~/.grok/config.toml`에 아래를 한 번 넣는다(설치 스크립트가 대신 해주지 않는다).

```toml
[compat.claude]
skills = false
rules = false
agents = false
mcps = false
hooks = false
sessions = false

[compat.cursor]
skills = false
rules = false
agents = false
mcps = false
hooks = false
sessions = false
```

### Codex: 대기 시간 하한 올리기

Codex에서는 메인 세션이 대기 호출로 에이전트를 기다리는데, 이 호출은 기본 30초면 타임아웃된다. 타임아웃될 때마다 대화 전체를 다시 읽고, 캐시된 입력에도 요금이 붙는다. 스킬에는 Codex 대기 시간을 적지 않았으므로 이 설정이 대기를 길게 유지한다. 기본값을 정하고, 모델이 더 짧게 요청해도 하한을 지키게 한다. `~/.codex/config.toml`에 아래를 한 번 넣는다(설치 스크립트가 대신 해주지 않는다).

```toml
[features.multi_agent_v2]
min_wait_timeout_ms = 600000       # 10분
default_wait_timeout_ms = 1200000  # 20분
```

하한을 올려도 결과가 늦게 오지는 않는다. 에이전트가 보고하거나 사용자가 메시지를 입력하면 대기는 바로 끝난다. 대신 아무 보고 없이 멈춘 에이전트는 최대 10분 늦게 발견한다. 이 키는 Codex의 V2 멀티 에이전트 도구에 속하므로 설치된 버전이 지원하는지 확인한다.

Claude Code와 Grok Build에는 이런 설정이 없고 필요하지도 않다. 둘 다 기본으로 에이전트를 백그라운드에서 돌리고, 끝나면 메인 세션을 깨운다. Grok Build에서는 기본으로 켜져 있는 `features.auto_wake`가 이 동작을 맡는다.

### 레포 설정

레포마다 자기 설정을 로컬 git config에 둔다. 타입(`work` 또는 `personal`), 커밋 identity, work 레포라면 GitLab username과 기본 리뷰어다. `commit-code`가 처음 필요할 때 한 번 묻고 `~/.agents/scripts/repo-config.sh`로 기록하며 새 레포는 `setup-initial-repo`가 기록한다. 추론하지 않고 환경변수도 쓰지 않는다. work 레포는 커밋 메시지에 Jira 키가 없으면 서버가 푸시를 거부한다.

### 세션 모델

`/dev-mode`나 `/plan-dev`를 돌리는 세션은 스스로 결정하고 트리아지하므로 강한 모델로 시작한다. 세션을 어떤 모델과 effort로 시작할지는 페르소나 핀과 함께 [모델 한눈에 보기](#모델-한눈에-보기) 표에 있다.

**커밋이 끝나면 새 세션으로 시작하기를 권한다.** 호출할 때마다 대화 전체를 다시 보내므로 대부분 캐시되더라도 세션이 길수록 턴마다 비용이 는다. 2026-12-14~28 Codex 세션에서는 메인 세션이 전체 입력 토큰의 약 63%를 썼고, 그 입력의 62%가 컨텍스트 20만 토큰을 넘긴 호출에서 나왔다. 플랜 하나와 그 커밋, MR까지가 세션 하나로 알맞다. 다음 세션에 필요한 결정은 설계 문서나 프로젝트의 `AGENTS.md`에 먼저 적어 둔다. 끝나지 않은 일은 새 세션에서 `/dev-mode`로 이어 달라고 하면 Session pickup이 run 디렉터리를 읽는다.

## 사용법

### `/dev-mode`

목표와, 가능하면 완료 조건을 함께 준다.

```
/dev-mode csv export가 마지막 행을 빠뜨린다. 먼저 재현하고 고쳐줘. 6만 행 fixture가 전부 export되면 완료.
```

목표를 다시 정리하고 playbook을 고른 뒤 단계마다 필요한 스킬을 부른다.

| Playbook | 언제 |
| --- | --- |
| Design | 만들기 전에 설계부터 보고 싶을 때("아키텍처 제안해줘", "브레인스토밍"). 되돌리기 어려운 제약을 라운드 단위로 묻고(질문마다 추천 답을 달고 "yes"면 수락) 서로 다른 관점의 `architect` 후보 2~3개, 비교표, 추천을 내놓고 **사용자의 선택을 기다리며 멈춘다**. 고른 안은 Feature로 넘긴다 |
| Feature | 새 동작이나 바뀐 동작: 플랜, `dev-loop`, 결과 자체 확인, 커밋 |
| Bug fix | 지금 뭔가 틀렸을 때: 재현, 근본 원인, 실패하는 테스트 고정, 수정, 같은 표면에서 검증 |
| Refactoring | 구조는 바뀌고 동작은 그대로: 동작 고정, 빼기, 재구성, 동등성 증명 |
| Investigation | 코드가 어떻게 왜 그렇게 동작하는지 묻는 질문. 읽기 전용 |
| Reconcile | 문서와 코드, 또는 문서끼리 어긋났는지 확인하고 맞출 때("정합성 확인해줘"). 불일치마다 양쪽 위치와 추천 판정(문서 수정, 코드 수정, 둘 다 수정, 표현 명확화)을 붙이고 아직 구현하지 않은 설계는 따로 모은다. **판정을 기다리며 멈추고** 고른 것만 고친다 |
| Session pickup | 이전 세션이 시작한 일을 그 run 디렉터리에서 이어가기 |

맞는 playbook이 없으면 작은 일은 원칙대로 진행하고 큰 일은 `figure-it-out`이 워크플로부터 설계한다.

**후속 요청.** `/dev-mode`는 한 번만 부르면 세션이 끝날 때까지 유지된다. 이후 요청은 무엇이 바뀌는지에 따라 다르게 처리한다.

| 후속 요청 | 처리 | 커밋 |
| --- | --- | --- |
| 질문 | 답만 하고 고치지 않는다 | |
| 작은 수정(경로, 이름, 빌드 옵션, 문구) | 바로 고치고 lint와 테스트를 돌린다 | 요청할 때 |
| 동작이 바뀌는 수정 | 고친 뒤 그 변경만 `tester`와 리뷰어를 거친다 | 자동 |
| 새 설계 결정이나 공개 계약 변경 | 플랜부터 다시 세우고 루프를 돌린다 | 자동 |
| 버릴 실험 | 리뷰 없이 만들어 돌리고 실험이라고 알린다 | 요청할 때 |

**알아서 정하는 것.** 되돌릴 수 있는 일은 묻지 않고 진행한다. 편집, 트리아지, 수정 라운드, 재시도, 테스트, 버리는 실험, 브랜치, 기본 브랜치가 아닌 곳의 로컬 커밋이 여기 든다. 멈추는 때는 방향 변경, 플랜 대부분이 기대는데 확인되지 않은 전제, 데이터 삭제, force-push나 공유 브랜치 푸시, 배포, run 밖으로의 쓰기, 막다른 길, 그리고 Design의 제약 라운드와 선택, Reconcile의 판정이다. 모든 응답은 묻지 않고 정한 것을 모은 **Decisions made for you**로 끝난다. 푸시, PR, MR은 요청할 때만 한다.

**루프 모드.** Feature와 Refactoring은 지정한 모드로 `dev-loop`를 돌리고 기본값은 `light`다. authn/authz, 시크릿, 동시성, 부분 실패 경로, 되돌릴 수 없는 데이터 연산을 건드리면 루프가 스스로 `full`로 올린다.

| 모드 | 리뷰 |
| --- | --- |
| `light` (기본값) | code quality + spec |
| `full` | code quality + spec + security and reliability |
| `noreview` | 없음. 테스트가 찾은 결함 트리아지는 그대로 한다 |

**작업 파일.** 플랜, 리서치, 리포트, 루프 상태, 설계 후보, 증거는 working tree가 아니라 git dir 안의 run 디렉터리 `$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`에 둔다. 남길 내용은 커밋 본문으로 옮기고 작업이 커밋되면 디렉터리는 지운다. 멈춘 run은 디렉터리를 남기며 Session pickup이 그걸 읽는다.

### 스킬 단독 실행

예시는 Claude Code의 `/이름` 형식이다. Codex와 Grok Build에서는 그 호스트가 스킬을 부르는 방식으로 이름을 부른다. 자동 로딩에서 숨긴 스킬은 이름을 불러야만 시작한다.

#### 개발 단계

Feature 흐름의 각 단계는 페르소나 없이 현재 세션에서 따로도 돈다. 수동 흐름은 `plan-dev → implement-dev → test-dev → review-code → fix-dev → commit-code`이다.

| 호출 | 입력 | 결과 |
| --- | --- | --- |
| `/plan-dev <목표>` | 목표, 또는 `SPEC.md` | plan 모드에서 인터뷰하고 승인을 기다린다. 플랜은 변경이 해야 할 일과 지켜야 할 성질을 적은 `## Spec`으로 시작하고 spec 리뷰어가 나중에 diff를 여기에 대조한다. 인수 조건은 그중 실행으로 증명할 수 있는 부분이다. `PLAN.md`와 `research/`가 run 디렉터리에 한국어로 남는다 |
| `/implement-dev <플랜 경로>` | `plan-dev`가 만든 플랜 | 코드와, 플랜 옆의 `IMPL.md`(인수 조건마다 증거). 플랜이 정하지 않은 건 묻는다 |
| `/dev-loop [플랜 경로] [light\|full\|noreview]` | 단일 단계 플랜. 경로가 없으면 가장 최근의 끝나지 않은 플랜 | READY_TO_COMMIT까지 구현, 테스트, 리뷰, 수정을 반복한다. 커밋은 하지 않고 사용자나 `commit-code`가 한다 |
| `/test-dev [범위]` | "최근 커밋", "커밋 안 된 변경", "이 파일", "코드베이스 전체" 같은 말. 기본은 `main` 대비 diff | 새 unit, e2e 테스트만 쓴다. 운영 코드 버그를 드러낸 테스트는 빨간 채로 두고 `TEST-NNN` 결함으로 보고한다 |
| `/review-code [범위] [리뷰어]` | 범위는 같은 말로, 리뷰어는 이름을 대지 않으면 셋 다("보안이랑 신뢰성만"). spec 리뷰어는 `## Spec`이 있는 plan을 찾았을 때만 돈다 | 코드 결함과 spec 결함을 따로 나눈 목록, 각각 우선순위와 확신도가 붙는다. 트리아지까지 스스로 하고 받아들인 건 AR로 기록한다 |
| `/fix-dev <결함>` | 결함이나 버그 하나 | 근본 원인, 수정, 검증, IMPL 리포트의 `## Fix` 항목. 커밋하지 않는다. 결함 하나로 감당 못 할 수정은 `needs-confirmation`으로 돌아오며 `plan-dev`로 플랜을 세우라는 뜻이다 |
| `commit-code` | "커밋해줘", "PR 올려줘", "MR 올려줘", "request-merge" | 커밋. 요청할 때만 PR(`gh`, personal)이나 MR(`glab`, work)을 연다. 레포에서 첫 커밋일 때 레포 설정을 한 번 묻는다 |

#### `/setup-harness`

```
/setup-harness
/setup-harness codex T2 gpt-6.2-sol high
```

페르소나가 어떤 모델로 도는지 보거나 tier 하나를 통째로 새 모델로 옮길 때 쓴다. T3는 `implementer`다. T2는 `tester`, `code-quality-reviewer`, `spec-reviewer`다. 인자 없이 부르면 호스트마다 표 하나(에이전트, tier, 모델, effort)를 보여준다. 호스트, tier(`T1`, `T2`, `T3`), 모델, effort를 주면 그 tier의 모든 페르소나에서 두 필드를 고치고 그 호스트를 다시 설치한다. 빠진 값은 묻고 호스트 ID로 옮길 수 없는 모델 이름도 묻는다. ID가 틀리면 오류 없이 다른 모델로 대체될 수 있어서다. Codex는 `ultra`를 거부하고 Grok Build에는 `max`가 없다. 변경은 하네스 체크아웃에 커밋되지 않은 채 남으니 직접 커밋하거나 커밋해 달라고 한다.

#### `/create-verification-skill`

```
/create-verification-skill
```

프로젝트마다 한 번, 그 프로젝트 안에서 실행한다. 레포를 읽어 사용자 표면, 앱 실행법, 스크립트로 조작하는 법, 남길 수 있는 증거를 알아내고 파일로 알 수 없는 것만 묻는다. `.agents/skills/verify-<app>/`를 만들고 `.claude/skills/`와 `.grok/skills/`에 링크를 건 뒤, 한 번 끝까지 증명하고 `chore:` 접두사로 커밋한다. work 레포는 다른 커밋처럼 브랜치에 Jira 키가 필요하다. 그 뒤로는 `dev-mode`가 사용자 표면 변경을 증명할 때 이 스킬을 구동하고 `plan-dev`는 인수 증거를 이 스킬의 레시피로 쓴다.

#### `/maintain-verification-skill`

```
/maintain-verification-skill
```

UI, CLI, API 표면이 한동안 바뀐 뒤나 가끔씩 실행한다. feature map의 모든 기능을 소스에서 읽고 모든 기능을 한 번씩 실제로 구동한 뒤, clean(브랜치도 커밋도 없음)이나 자기 브랜치의 커밋 하나로 끝난다. 구동하지 못한 기능과 찾은 제품 버그는 보고만 하고 몰래 고치지 않는다.

#### `/create-design-verification-skill`

```
/create-design-verification-skill
```

시스템마다 한 번, 그 시스템의 아무 레포에서나 실행한다. 어떤 레포들이 시스템을 이루고 어느 레포가 설계를 소유하는지 묻고, 모든 레포에 걸쳐 런타임 C&C 뷰를 재구축하고(`cnc-view-reconstruction`의 두 번의 검토 포함), 거기서 컨텍스트 뷰를 뽑고, 코드가 보여주는 것으로 아키텍처 드라이버와 결정의 초안을 만든다. 그다음 추천 답을 붙인 라운드로 어떤 초안이 진짜인지, 얼마나 중요한지, 숫자는 얼마인지 묻는다. 확인한 것만 오라클이 되고 나머지는 미확인으로 남는다. 소유 레포에 `.agents/skills/verify-design-<system>/`을, 나머지 레포마다 포인터 스킬을 만들고, 지난 변경 하나로 검토를 한 번 증명한 뒤 `chore:` 접두사로 커밋한다. 그 뒤로는 `plan-dev`와 Design 플레이북이 모든 설계를 `architect`에게 이 스킬로 검토시킨다. 확인된 드라이버나 결정과 충돌하면 멈추고 묻고, 새로 생기거나 사라진 커넥터는 후보로 보여주고, 지켜야 할 속성은 plan의 invariant가 되어 `spec-reviewer`가 diff를 그 기준으로 본다.

#### `/maintain-design-verification-skill`

```
/maintain-design-verification-skill
```

구조 변경이 한동안 쌓인 뒤나 가끔씩 실행한다. 코드의 라이브러리 경계를 다시 훑어 커넥터를 승인된 인벤토리와 비교하고, 확인된 항목의 증거가 아직 유효한지 보고, 차이마다 추천 답을 붙여 보여준다: 뷰에 넣을지, 고칠 침식인지. 미확인 항목도 다시 묻는다. 승인한 것만 레포마다 커밋 하나로 쓰고, 침식은 코드를 고치지 않고 `dev-mode` 플레이북으로 넘긴다.

#### `/mutation-test`

```
/mutation-test
/mutation-test 최근 커밋
```

테스트가 깨진 구현을 알아챌지 확인하고 싶을 때 쓴다. 범위는 `test-dev`와 같은 말로 정한다. 프로젝트의 `Makefile`이나 `package.json`에 뮤테이션 명령(예: `make test-mutation`)이 있어야 하고, 없으면 언어에 맞는 도구를 알려주고 추가할지 묻는다. 테스트 코드만 쓰고 효율 80% 이상을 목표로 한다. 살아남은 뮤테이션은 이유와 함께 보고한다. 코드가 틀렸다는 걸 보여준 테스트는 `TEST-NNN` 결함으로 돌아오고 `/fix-dev`로 넘기면 된다.

#### `/correct`

```
/correct
/correct 에이전트가 계속 handler에서 db 패키지를 직접 import 해
```

같은 종류의 실수를 두 번 고쳤을 때 실행한다. 실수를 직접 말해도 되고 맡기면 스스로 찾는다. 최근 커밋과 revert, PR이나 MR 코멘트, 지침 파일에 학습된 컨벤션, run 디렉터리를 읽는다. 실수 종류마다 통하는 가장 높은 수준에서 고친다. 순서는 아키텍처, 타입, 고칠 방법을 오류 메시지에 담은 린트, 테스트이고 지침 파일 규칙이 마지막이다. 고칠 때마다 커밋 하나이고 기본 브랜치에서 시작했으면 자기 브랜치를 만든다. 새 검사는 실제 실수를 만든 커밋에서 돌려 실패해야 하고 `lint`나 `test` 타깃에 연결되어 이후 모든 실행이 지키게 된다. 규칙의 예외는 사용자 승인이 필요하다. 같은 교정이 반복되면 `dev-mode`, `learn-from-manual-edits`, `reflect`가 이 스킬을 안내한다.

#### `/reflect`

```
/reflect
```

에이전트를 교정했거나 에이전트가 뭔가를 직접 알아내야 했던 세션 끝에 실행한다. 세션과 run 디렉터리를 읽고 발견을 세 목록으로 내놓는다. Accepted(수정 내용과 대상 파일), Rejected(이유), Backlog(검사로 강제할 수 있는 것, `/correct` 후보)다. 승인 전에는 아무것도 고치지 않는다. 승인하면 설치된 사본이 아니라 하네스 원본을 고친다. `~/.agents/harness-source`에 기록된 체크아웃의 `reflect/<date>` 브랜치에서 고치고 커밋만 하고 푸시는 하지 않는다. 반영하려면 그 뒤에 `scripts/apply-to.sh`를 돌린다.

#### `/unslop`

```
/unslop
<글을 붙여 넣거나 파일을 지정>
```

기계가 쓴 티가 나는 글(초안, 설명문, 문서)에 쓴다. 영어나 한국어를 규칙 목록에 맞춰 고쳐 쓰고 뜻과 말투는 유지한다. 반말은 반말로 남는다. 코드, 명령, 고정된 형식은 건드리지 않는다. `commit-code`, `dev-mode`, `figure-it-out`, `reflect`는 이미 이 규칙으로 쓴다.

#### `/figure-it-out`

```
/figure-it-out 모든 서비스를 v1 클라이언트에서 v2로 옮겨줘. client/v1 import가 하나도 없고 e2e가 통과하면 완료.
```

플랜 하나로 설명이 안 되는 일에 쓴다. 마이그레이션, 여러 부분에 걸친 변경, 자리를 비운 사이 돌리고 나중에 검토할 긴 작업이 그렇다. `dev-mode`도 이런 일을 여기로 보낸다. 확인 가능한 완료 정의, 범위, 단위별 엄격도를 `WORKFLOW.md`에 쓰고 그 설계를 알린 뒤 기다리지 않고 진행한다. 각 단위는 `plan-dev`, 단위별 모드의 `dev-loop`, 자체 확인, 커밋 순으로 돈다. 모든 결정은 `TRAIL.md`에 남는다. `dev-mode`와 같은 경우에만 멈추고 멈춘 작업은 `/dev-mode`의 Session pickup으로 이어간다.

### 평범한 말로 로드되는 스킬

이 스킬들은 슬래시 명령 없이 말이 맞으면 로드된다.

| 이렇게 말하면 | 스킬 | 하는 일 |
| --- | --- | --- |
| "내가 네 코드 손으로 고쳤어", 또는 프로젝트 전체에 적용되는 정정 | `learn-from-manual-edits` | 사용자 수정과 에이전트 수정을 가르고 일반화되는 것만 프로젝트 `CLAUDE.md`나 `AGENTS.md`에 컨벤션으로 기록한다. 누구 수정인지 모르는 hunk는 묻는다. 대화로 한 정정("아직 배포 전이니 버전 올리지 마")은 같은 파일의 `## Project Facts and Decisions`에 남긴다. 이미 있던 규칙이 또 깨졌으면 `/correct`를 안내한다 |
| "새 프로젝트 시작하고 싶어" | `spec-creator` | 단계별 요구사항 인터뷰로 한국어 `SPEC.md`를 만든다 |
| "SPEC.md로 레포 셋업해줘" | `setup-initial-repo` | 에이전트 지침 파일, `Makefile`이나 `package.json` 타깃, `.gitignore`, 레포 설정과 git identity, 원격(personal 레포는 `gh`로 private 레포 생성)을 만든다. 파일 덮어쓰기, 원격 생성, 첫 커밋 전에 확인한다 |
| "이 대화 노트로 정리해줘" | `chat-summary` | 볼트의 기존 카테고리와 태그를 재사용하는 Obsidian 노트 하나를 만든다. 남길 게 없는 대화면 노트를 만들지 않는다 |
| "지난 1시간 payments 서비스 에러 찾아줘" | `loki-log-search` | 그 시간 범위를 `gcx`로 Loki에서 검색하고 찾은 걸 정리한다 |
| "주문 시스템을 C&C 다이어그램으로 그려줘" | `cnc-view-authoring` | C&C Diagram DSL로 ```` ```cnc ```` 블록이나 `.cnc` 파일을 쓰고 문법을 검사한다. C&C 의미에서 벗어나는 요소는 그대로 그리고 한 줄로 알린다 |
| "이 레포들 보고 C&C 뷰 재구축해 줘" | `cnc-view-reconstruction` | 저장소 소스에서 커넥터 중심의 C&C 뷰를 하나 정적으로 재구축한다. 코드가 3rd party나 표준 라이브러리를 부르는 경계에서 커넥터 후보를 찾고, 컴포넌트는 커넥터의 양 끝에서 얻으며, `cnc-view-authoring`을 읽은 뒤에만 그린다. 요청하면 JSON 인벤토리를 쓴다 |
| "AI 티 없애줘", "윤문해줘", "번역투 고쳐줘" | `humanize-korean` | 한글 글을 86개 패턴에 맞춰 고친다. 사실·수치·인용은 그대로 둔다. Python이 되면 초안 점수를 재고 고친 글을 다시 검사한다. 원 출처는 [im-not-ai](https://github.com/epoko77-ai/im-not-ai)(MIT)다 |

`humanize-korean`의 원 출처는 [im-not-ai](https://github.com/epoko77-ai/im-not-ai)이고 MIT 라이선스다. 사본은 `skills/humanize-korean/`에 있으며 원 프로젝트의 `LICENSE`도 함께 둔다.

## 하네스 구성

### 스킬

| 묶음 | 스킬 |
| --- | --- |
| 라우터 | `dev-mode`(playbook은 `skills/dev-mode/playbooks/`, 에이전트 계약은 `worker.md`) |
| 개발 단계 | `plan-dev`, `dev-loop`, `implement-dev`, `test-dev`, `fix-dev`, `review-code`, `commit-code` |
| 워크플로와 유지보수 | `figure-it-out`, `create-verification-skill`, `maintain-verification-skill`, `create-design-verification-skill`, `maintain-design-verification-skill`, `unslop`, `humanize-korean`, `correct`, `reflect`, `learn-from-manual-edits` |
| 단계가 읽는 규칙 | `go-best-practices`, `typescript-best-practices`, `library-docs` |
| 사용자 전용 도구 | `setup-harness`, `mutation-test` |
| 프로젝트와 노트 | `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`, `cnc-view-authoring`, `cnc-view-reconstruction` |
| 원칙 | `principle-*` 스킬 22개 |

**원칙.** 여섯 개는 모든 변경에 적용된다. `simplicity-first`, `surgical-changes`, `prove-it-works`, `fix-root-causes`, `fresh-eyes-judge`, `never-block-on-the-human`. 나머지는 해당 상황이 생길 때 적용된다. `foundational-thinking`, `model-the-domain`, `type-system-discipline`, `boundary-discipline`, `redesign-from-first-principles`, `subtract-before-you-add`, `migrate-callers-then-delete-legacy-apis`, `minimize-reader-load`, `sequence-verifiable-units`, `separate-before-serializing-shared-state`, `test-behavior-not-implementation`, `attack-the-premise`, `explain-the-number`, `encode-lessons-in-structure`, `guard-the-context-window`, `exhaust-the-design-space`. `dev-mode`가 상황별로 원칙을 연결한다.

**언어 규칙.** 변경이 건드리는 언어마다 단계 스킬과 code quality 리뷰어가 `go-best-practices`나 `typescript-best-practices`를 읽는다. 프로젝트 자체의 `AGENTS.md` / `CLAUDE.md`와 주변 코드가 다르게 정해 두었으면 그쪽이 이긴다.

**라이브러리 문서.** 외부 라이브러리에 기대는 답이나 변경이 나오면 `library-docs`가 자동으로 로드되고 `dev-mode`, `plan-dev`, `implement-dev`, 모든 에이전트 브리프도 이 스킬을 이름으로 부른다. 스킬은 프로젝트가 고정한 버전을 먼저 확인하고 세션의 Context7 커넥터, 없으면 `npx ctx7`, 둘 다 안 되면 공식 문서나 모듈 캐시의 소스를 본다.

**프로젝트 검증 스킬.** 프로젝트에 `verify-<app>` 스킬이 있으면 플랜은 사용자 표면 결과를 그 스킬로 증명하도록 쓰인다. 이때 implementer는 루프 안에서 그걸 직접 구동하고 tester는 feature map을 읽어 e2e 케이스를 고른다. Feature, Bug fix, Refactoring, Investigation은 실행 중인 앱을 그걸로 확인한다.

### 페르소나와 tier

| Tier | 페르소나 | 의미 |
| --- | --- | --- |
| S 오케스트레이션 | `/plan-dev`, `/dev-mode`, `/dev-loop` 세션 | 긴 실행 동안의 플랜, 트리아지, 검증. 세션을 시작할 때 고른다 |
| T1 판단 | `architect`, `security-reliability-reviewer` | 되돌리기 비싸고 기계로 검증할 수 없는 결정 |
| T2 실행 | `tester`, `code-quality-reviewer`, `spec-reviewer` | 명세가 있고 결과를 기계로 확인할 수 있는 테스트와 리뷰 |
| T3 실행 | `implementer` | 명세가 있고 결과를 기계로 확인할 수 있는 구현 |

한 호스트에서 같은 tier의 페르소나는 모두 같은 모델과 effort로 돈다. Claude Code와 Codex는 지금 T2와 T3에 같은 모델을 핀하고, Grok Build는 따로 핀한다. 핀의 기준은 페르소나 파일이고, 현재 값은 `/setup-harness`로 보거나 바꾼다.

#### 모델 한눈에 보기

2026-12-31 기준 스냅샷이다. S 행은 세션을 시작할 때 고르는 값이라 강제되지 않는다. 페르소나 행은 페르소나 파일을 옮겨 적은 것이므로 `/setup-harness`로 tier를 옮기면 이 표도 고친다. Grok Build 칸은 핀을 먼저 적고, 그 모델이 돌지 않을 때 쓰는 fallback을 뒤에 적는다.

| 행 | Claude Code | Codex | Grok Build |
| --- | --- | --- | --- |
| S: `/plan-dev`, `/dev-mode`, `/dev-loop` 세션 | `sonnet` / medium | `gpt-6.2-sol` / medium | `claude-sonnet-5-6` / medium; fallback `grok-4.7` / medium |
| T1: `architect`, `security-reliability-reviewer` | `opus` / high | `gpt-6.3-astra` / medium | `claude-opus-5-6` / high; fallback `grok-4.7[fast=false]` / high |
| T2: `tester`, `code-quality-reviewer`, `spec-reviewer` | `sonnet` / medium | `gpt-6.1-terra` / high | `gpt-6.1-terra` / high; fallback `grok-4.7[fast=false]` / high |
| T3: `implementer` | `sonnet` / medium | `gpt-6.1-terra` / high | `muse-ember-1.1` / high; fallback `grok-4.7[fast=false]` / high |

 `architect`는 플랜을 다듬고 Design 후보를 내고 구현 중 갈림길을 정한다. `implementer`는 만들고 고치며 `tester`는 테스트만 쓴다. 리뷰어 셋은 각자 리뷰 축 하나를 맡는다. 보안과 신뢰성, 코드 품질, 그리고 plan의 spec과의 일치다.

`CLAUDE_CODE_SUBAGENT_MODEL`은 비워 둔다. 설정하면 모든 페르소나 핀을 한꺼번에 덮어쓴다. Grok Build는 구독 플랜에 없는 모델을 핀하면 오류 없이 다른 모델로 대체한다. 개인 플랜에서는 grok-4.7로 떨어진다. Grok Build 칸에는 페르소나 행마다 fallback을 적어 둔다.

### 런타임 스크립트

`~/.agents/scripts/`에 설치되고 새로 뜬 에이전트가 같은 사실을 매번 다시 알아내지 않도록 스킬이 호출한다.

| 스크립트 | 반환 |
| --- | --- |
| `detect-commands.sh` | `Makefile`이나 `package.json`의 lint, format, test, build, mutation, e2e 명령(JSON) |
| `resolve-scope.sh` | git 범위의 diff range, 바뀐 파일, 언어(JSON) |
| `repo-config.sh` | 위 레포 설정의 `get` / `set`, 그리고 구성 레포가 시스템의 설계 오라클을 찾는 `set-design-owner` |

## 하네스 고치기

```
personal-harness/
├── skills/        # 공유 스킬, 스킬마다 폴더 하나
├── agents/        # 페르소나: claude/*.md · codex/*.toml · grok/*.md
└── scripts/       # 설치 스크립트, setup-ctx7.sh, runtime/
```

- **스킬.** 프론트매터에는 `name`, `description`만 두고 자동 로딩에서 숨길 스킬이면 `disable-model-invocation: true`와 Codex용 `agents/openai.yaml`(`policy.allow_implicit_invocation: false`)을 함께 둔다. 둘이 어긋나면 설치 스크립트가 멈춘다. 본문은 영어로 쓰고 호스트 도구 이름을 넣지 않는다. `humanize-korean`만 원본의 한국어 본문을 유지한다. 새 스킬은 `scripts/install-shared.sh`의 `HARNESS_SKILLS`에 추가한다.
- **페르소나.** Claude 변형을 먼저 고치고 같은 변경을 Codex와 Grok Build 형식으로 옮긴다. 무엇이 다른지는 [agents/AGENTS.md](agents/AGENTS.md)에 있다. 모델 핀은 `/setup-harness`로 바꾼다.
- **Context7 CLI 참조.** `scripts/setup-ctx7.sh`가 `npx`로 최신 `ctx7`을 받아 `skills/library-docs/references/ctx7-cli.md`를 다시 만든다. 실행 후 다시 설치한다.
- **무엇을 고쳤든** 쓰는 호스트에 대해 `scripts/apply-to.sh`를 다시 돌린다.
