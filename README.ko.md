# My personal harness

[English](README.md) | **한국어**

**Claude Code**, **Codex**, **Grok Build**에서 쓰는 Agent Skills, 페르소나 서브에이전트, hook, 전역 지침 모음이다. 스킬은 세 호스트가 함께 쓰고, 페르소나와 hook은 호스트마다 변형이 하나씩 있다. 설치 스크립트 하나로 전부 제자리에 놓인다.

## 설치

### 사전 요구사항

| 도구 | 쓰는 곳 | 설치 |
| --- | --- | --- |
| `jq` | hook, Claude 설치 스크립트(`settings.json` 병합), `loki-log-search` | `brew install jq` |
| `git` | hook, 레포 설정, `commit-code` | `brew install git` |
| `make` | `auto-format` hook(프로젝트의 `fmt`/`format` 타깃 실행) | Xcode Command Line Tools 또는 `build-essential` |
| `rg` | `enforce-rg` hook | `brew install ripgrep` |
| `fd` | `enforce-fd` hook | `brew install fd` |
| `npx` (Node.js) | `library-docs`의 Context7 CLI 대체 경로와 `scripts/setup-ctx7.sh`의 `ctx7`, `codegraph` | Node.js 설치 후 `npx ctx7 login` |
| `codegraph` | CodeGraph 규칙, `setup-initial-repo` | `npx @colbymchenry/codegraph` |
| `gh` | personal 레포의 `commit-code` PR, `setup-initial-repo` 원격 생성 | `brew install gh` 후 `gh auth login` |
| `glab` | work 레포의 `commit-code` MR | `brew install glab` 후 `glab auth login` |
| `gcx` | `loki-log-search` | `gcx` 설치 후 `gcx config current-context` |
| `grok` (Grok Build 0.2+) | Grok Build 변형 | [Grok Build CLI](https://x.ai/cli) 설치 후 `grok login` |

Claude나 ChatGPT 계정에 공식 Context7 커넥터가 연결되어 있으면 세션은 라이브러리 문서를 그걸로 찾고, `npx ctx7`은 대체 경로로만 쓴다. `gh`와 `glab`은 쓰는 레포 타입 쪽만 있으면 된다. 생성된 프로젝트가 쓰는 빌드 도구(`golangci-lint`, `mockery`, `vitest` 등)는 하네스가 아니라 그 프로젝트의 의존성이다.

### 설치 스크립트 실행

```bash
scripts/apply-to.sh claude            # 호스트 하나
scripts/apply-to.sh claude codex grok # 여러 개를 순서대로
scripts/apply-to-all.sh               # 셋 다
```

실행할 때마다 공유 스킬을 `~/.agents/skills`에, 런타임 스크립트를 `~/.agents/scripts`에 설치하고, 이 체크아웃 경로를 `~/.agents/harness-source`에 기록한다. 그다음 호스트별로 아래가 들어간다.

| 호스트 | 전역 지침 | 페르소나 | Hook | 스킬 |
| --- | --- | --- | --- | --- |
| Claude Code | `~/.claude/CLAUDE.md` | `~/.claude/agents/` | `~/.claude/hooks/` + `~/.claude/settings.json`에 `hooks` 블록 병합 | `~/.claude/skills/`에 심볼릭 링크 |
| Codex | `~/.codex/AGENTS.md` | `~/.codex/agents/*.toml` | `~/.codex/hooks/` + `~/.codex/hooks.json` | `~/.agents/skills`에서 읽음 |
| Grok Build | `~/.grok/rules/AGENTS.md` | `~/.grok/agents/` | `~/.grok/hooks/` + `~/.grok/hooks/harness.json` | `~/.agents/skills`에서 읽음 |

페르소나와 hook 디렉터리는 실행할 때마다 비우고 다시 채우므로, 설치된 사본이 아니라 이 레포의 원본을 고친다. Claude 설치 스크립트는 런타임 스크립트 세 개의 Bash 허용 규칙을 `permissions.allow`에 덧붙이고 나머지 설정은 건드리지 않는다.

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

### 레포 설정

레포마다 자기 설정을 로컬 git config에 둔다. 타입(`work` 또는 `personal`), 커밋 identity, work 레포라면 GitLab username과 기본 리뷰어다. `commit-code`가 처음 필요할 때 한 번 묻고 `~/.agents/scripts/repo-config.sh`로 기록하며, 새 레포는 `setup-initial-repo`가 기록한다. 추론하지 않고 환경변수도 쓰지 않는다. work 레포는 커밋 메시지에 Jira 키가 없으면 서버가 푸시를 거부한다.

### 세션 모델

`/dev-mode`나 `/plan-dev`를 돌리는 세션은 스스로 결정하고 트리아지하므로 강한 모델로 시작한다. 페르소나 모델은 따로 핀되어 있다([페르소나와 tier](#페르소나와-tier)).

| 세션 | Claude Code | Codex | Grok Build |
| --- | --- | --- | --- |
| `/dev-mode`, `/dev-loop` | Opus | Sol / high | Grok 4.7 / high |
| `/plan-dev` | Opus | Sol / xhigh | Grok 4.7 / xhigh |

## 사용법

### `/dev-mode`

목표와, 가능하면 완료 조건을 함께 준다.

```
/dev-mode csv export가 마지막 행을 빠뜨린다. 먼저 재현하고 고쳐줘. 6만 행 fixture가 전부 export되면 완료.
```

목표를 다시 정리하고 playbook을 고른 뒤 단계마다 필요한 스킬을 부른다.

| Playbook | 언제 |
| --- | --- |
| Design | 만들기 전에 설계부터 보고 싶을 때("아키텍처 제안해줘", "브레인스토밍"). 서로 다른 관점의 `architect` 후보 2~3개, 비교표, 추천을 내놓고 **사용자의 선택을 기다리며 멈춘다**. 고른 안은 Feature로 넘긴다 |
| Feature | 새 동작이나 바뀐 동작: 플랜, `dev-loop`, 결과 자체 확인, 커밋 |
| Bug fix | 지금 뭔가 틀렸을 때: 재현, 근본 원인, 실패하는 테스트 고정, 수정, 같은 표면에서 검증 |
| Refactoring | 구조는 바뀌고 동작은 그대로: 동작 고정, 빼기, 재구성, 동등성 증명 |
| Investigation | 코드가 어떻게 왜 그렇게 동작하는지 묻는 질문. 읽기 전용 |
| Session pickup | 이전 세션이 시작한 일을 그 run 디렉터리에서 이어가기 |

맞는 playbook이 없으면 작은 일은 원칙대로 진행하고, 큰 일은 `figure-it-out`이 워크플로부터 설계한다.

**알아서 정하는 것.** 되돌릴 수 있는 일은 묻지 않고 진행한다. 편집, 트리아지, 수정 라운드, 재시도, 테스트, 버리는 실험, 브랜치, 기본 브랜치가 아닌 곳의 로컬 커밋이 여기 든다. 멈추는 때는 방향 변경, 데이터 삭제, force-push나 공유 브랜치 푸시, 배포, run 밖으로의 쓰기, 막다른 길, 그리고 Design 끝의 선택이다. 모든 응답은 묻지 않고 정한 것을 모은 **Decisions made for you**로 끝난다. 푸시, PR, MR은 요청할 때만 한다.

**루프 모드.** Feature와 Refactoring은 지정한 모드로 `dev-loop`를 돌리고, 기본값은 `light`다. authn/authz, 시크릿, 동시성, 부분 실패 경로를 건드리면 루프가 스스로 `full`로 올린다.

| 모드 | 리뷰 |
| --- | --- |
| `light` (기본값) | maintainability + senior-generalist |
| `full` | 4축 전부 |
| `noreview` | 없음. 테스트가 찾은 결함 트리아지는 그대로 한다 |

**작업 파일.** 플랜, 리서치, 리포트, 루프 상태, 설계 후보, 증거는 working tree가 아니라 git dir 안의 run 디렉터리 `$(git rev-parse --absolute-git-dir)/dev-mode/{stem}/`에 둔다. 남길 내용은 커밋 본문으로 옮기고, 작업이 커밋되면 디렉터리는 지운다. 멈춘 run은 디렉터리를 남기며, Session pickup이 그걸 읽는다.

### 스킬 직접 호출

각 단계는 따로도 돈다. `/plan-dev`(인터뷰하고 승인을 기다림), `/implement-dev`, `/test-dev`, `/review-code`, `/fix-dev`, `/dev-loop`, `commit-code`다. 수동 흐름은 `plan-dev → implement-dev → test-dev → review-code → fix-dev → commit-code`이다.

다음 스킬은 슬래시 명령 없이 평범한 말로도 로드된다. `commit-code`("커밋해줘"), `learn-from-manual-edits`("내가 손으로 고쳤어"), `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`. 나머지 스킬은 이름을 직접 치거나 어떤 단계가 이름을 부를 때만 로드된다.

### 직접 실행하는 도구

| 명령 | 하는 일 |
| --- | --- |
| `/setup-harness` | 모든 페르소나의 tier, 모델, effort를 보여주고, 한 호스트의 tier(T1 또는 T2) 전체를 새 모델과 effort로 옮긴 뒤 그 호스트를 다시 설치한다 |
| `/create-verification-skill` | 현재 프로젝트용 `verify-<app>` 스킬(launch, doctor, drive, evidence, cleanup, feature map)을 만들고 한 번 끝까지 증명한다 |
| `/maintain-verification-skill` | 그 스킬과 feature map을 실제 앱과 다시 맞춰 보고, 증명된 수정만 커밋 하나로 남긴다 |
| `/mutation-test` | git 범위에 뮤테이션 테스트를 돌리고 효율이 80%가 될 때까지 테스트를 더한다. 하네스에서 뮤테이션을 돌리는 곳은 여기뿐이다 |
| `/correct` | 에이전트가 반복하는 실수를 불가능하게 만든다. 아키텍처, 타입, 린트, 테스트 순으로 고르고, 각 검사가 실제 과거 실수에서 실패하는지 증명한다 |
| `/reflect` | 세션에서 얻은 교훈을 하네스 스킬이나 에이전트 수정으로 바꾼다. 승인 후 이 레포의 브랜치에 커밋한다 |
| `/unslop` | 영어나 한국어 글에서 AI 티를 걷어낸다 |
| `/figure-it-out` | 어떤 playbook에도 맞지 않는 일에 감사 가능한 워크플로를 설계하고 돌린다 |

## 하네스 구성

### 스킬

| 묶음 | 스킬 |
| --- | --- |
| 라우터 | `dev-mode`(playbook은 `skills/dev-mode/playbooks/`, 에이전트 계약은 `worker.md`) |
| 개발 단계 | `plan-dev`, `dev-loop`, `implement-dev`, `test-dev`, `fix-dev`, `review-code`, `commit-code` |
| 워크플로와 유지보수 | `figure-it-out`, `create-verification-skill`, `maintain-verification-skill`, `unslop`, `correct`, `reflect`, `learn-from-manual-edits` |
| 단계가 읽는 규칙 | `go-best-practices`, `typescript-best-practices`, `library-docs` |
| 사용자 전용 도구 | `setup-harness`, `mutation-test` |
| 프로젝트와 노트 | `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search` |
| 원칙 | `principle-*` 스킬 22개 |

**원칙.** 여섯 개는 모든 변경에 적용된다. `simplicity-first`, `surgical-changes`, `prove-it-works`, `fix-root-causes`, `fresh-eyes-judge`, `never-block-on-the-human`. 나머지는 해당 상황이 생길 때 적용된다. `foundational-thinking`, `model-the-domain`, `type-system-discipline`, `boundary-discipline`, `redesign-from-first-principles`, `subtract-before-you-add`, `migrate-callers-then-delete-legacy-apis`, `minimize-reader-load`, `sequence-verifiable-units`, `separate-before-serializing-shared-state`, `test-behavior-not-implementation`, `attack-the-premise`, `explain-the-number`, `encode-lessons-in-structure`, `guard-the-context-window`, `exhaust-the-design-space`. `dev-mode`가 상황별로 원칙을 연결하고, 전역 지침에는 앞의 두 개 요약만 있다.

**언어 규칙.** 변경이 건드리는 언어마다 단계 스킬과 maintainability 리뷰어가 `go-best-practices`나 `typescript-best-practices`를 읽는다. 프로젝트 자체의 `AGENTS.md` / `CLAUDE.md`와 주변 코드가 다르게 정해 두었으면 그쪽이 이긴다.

**라이브러리 문서.** 외부 라이브러리에 기대는 답이나 변경은 전역 지침이 `library-docs`로 보내고, `dev-mode`, `plan-dev`, `implement-dev`, 모든 에이전트 브리프도 이 스킬을 이름으로 부른다. 그래서 자동 로딩을 기다리지 않는다. 스킬은 프로젝트가 고정한 버전을 먼저 확인하고, 세션의 Context7 커넥터, 없으면 `npx ctx7`, 둘 다 안 되면 공식 문서나 모듈 캐시의 소스를 본다.

**프로젝트 검증 스킬.** 프로젝트에 `verify-<app>` 스킬이 있으면, 플랜은 사용자 표면 결과를 그 스킬로 증명하도록 쓰이고, implementer는 루프 안에서 그걸 직접 구동하며, tester는 feature map을 읽어 e2e 케이스를 고르고, Feature, Bug fix, Refactoring, Investigation은 실행 중인 앱을 그걸로 확인한다.

### 페르소나와 tier

| Tier | 페르소나 | 의미 |
| --- | --- | --- |
| T1 판단 | `architect`, `security-reviewer`, `reliability-reviewer` | 되돌리기 비싸고 기계로 검증할 수 없는 결정 |
| T2 실행 | `implementer`, `tester`, `maintainability-reviewer`, `senior-generalist-reviewer` | 명세가 있고 결과를 기계로 확인할 수 있는 일 |

한 호스트에서 같은 tier의 페르소나는 모두 같은 모델과 effort로 돈다. 핀 값은 페르소나 파일에만 있고, `/setup-harness`로 보거나 바꾼다. `architect`는 플랜을 다듬고, Design 후보를 내고, 구현 중 갈림길을 정한다. `implementer`는 만들고 고치며, `tester`는 테스트만 쓰고, 리뷰어 넷은 각자 리뷰 축 하나를 맡는다.

`CLAUDE_CODE_SUBAGENT_MODEL`은 비워 둔다. 설정하면 모든 페르소나 핀을 한꺼번에 덮어쓴다. Grok Build는 구독 플랜에 없는 모델을 핀하면 오류 없이 다른 모델로 대체한다.

### Hook

| Hook | 시점 | 하는 일 |
| --- | --- | --- |
| `session-context.sh` | 세션 시작 | 레포에 기록된 설정을 주입하고, 없으면 사용자에게 물으라고 알린다 |
| `enforce-rg.sh` | 셸 명령 전 | 재귀 `grep`을 막고 `rg`를 쓰게 한다 |
| `enforce-fd.sh` | 셸 명령 전 | `find`를 막고 `fd`를 쓰게 한다 |
| `auto-format.sh` | 파일 편집 후 | 프로젝트의 `fmt` 또는 `format` 타깃을 실행한다 |

### 런타임 스크립트

`~/.agents/scripts/`에 설치되고, 새로 뜬 에이전트가 같은 사실을 매번 다시 알아내지 않도록 스킬이 호출한다.

| 스크립트 | 반환 |
| --- | --- |
| `detect-commands.sh` | `Makefile`이나 `package.json`의 lint, format, test, build, mutation, e2e 명령(JSON) |
| `resolve-scope.sh` | git 범위의 diff range, 바뀐 파일, 언어(JSON) |
| `repo-config.sh` | 위 레포 설정의 `get` / `set` |

## 하네스 고치기

```
personal-harness/
├── skills/        # 공유 스킬, 스킬마다 폴더 하나
├── agents/        # 페르소나: claude/*.md · codex/*.toml · grok/*.md
├── hooks/         # 호스트별 hook 설정과 스크립트
├── instructions/  # 전역 지침(AGENTS.md)
└── scripts/       # 설치 스크립트, setup-ctx7.sh, runtime/
```

- **스킬.** 프론트매터에는 `name`, `description`만 두고, 자동 로딩에서 숨길 스킬이면 `disable-model-invocation: true`와 Codex용 `agents/openai.yaml`(`policy.allow_implicit_invocation: false`)을 함께 둔다. 둘이 어긋나면 설치 스크립트가 멈춘다. 본문은 영어로 쓰고 호스트 도구 이름을 넣지 않는다. 새 스킬은 `scripts/install-shared.sh`의 `HARNESS_SKILLS`에 추가한다.
- **페르소나와 hook.** Claude 변형을 먼저 고치고, 같은 변경을 Codex와 Grok Build 형식으로 옮긴다. 무엇이 다른지는 [agents/AGENTS.md](agents/AGENTS.md)에 있다. 모델 핀은 `/setup-harness`로 바꾼다.
- **Context7 CLI 참조.** `scripts/setup-ctx7.sh`가 `npx`로 최신 `ctx7`을 받아 `skills/library-docs/references/ctx7-cli.md`를 다시 만든다. 실행 후 다시 설치한다.
- **무엇을 고쳤든** 쓰는 호스트에 대해 `scripts/apply-to.sh`를 다시 돌린다.
