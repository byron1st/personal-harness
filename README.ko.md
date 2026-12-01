# My personal harness

[English](README.md) | **한국어**

개인 사용 목적의 Agent Skills · 전역 지침 · 설치 스크립트 하네스.

회사 업무는 쿼터를 **Cursor → Claude → Codex** 순으로 소진한다(승인 마찰이 가벼운 풀부터; 근거는 [docs/cost-effective/ANALYSIS_AND_PROPOSAL.md](docs/cost-effective/ANALYSIS_AND_PROPOSAL.md) §9.8). 개인 프로젝트는 **Grok Build**(SuperGrok 구독 쿼터)를 쓴다.

## 사용법

일상 흐름은 **`/hwi-mode` + 목표와 완료 조건** 이다.

```
/hwi-mode csv export가 마지막 행을 빠뜨린다. 먼저 재현하고 고쳐줘. 6만 행 fixture가 전부 export되면 완료.
```

`hwi-mode`는 목표를 재진술하고 playbook(Feature, Bug fix, Refactoring, Investigation, Session pickup)을 고른 뒤 단계가 필요로 하는 스킬을 부른다. 되돌릴 수 있는 일(트리아지, 수정 라운드, 재시도, 기본 브랜치가 아닌 곳의 로컬 커밋)은 스스로 결정하고, 방향 변경·파괴적이거나 외부에 보이는 작업·막다른 길에서만 멈춘다. 마지막 응답은 **Decisions made for you**로 끝나며, 이것이 사전 승인을 대신하는 기록이다. 푸시·PR·MR은 요청에 있을 때만 한다.

Feature playbook은 아래 체인을 돌리며, 직접 호출해도 그대로 동작한다.

```
plan-dev (autonomous) → dev-loop → commit-code
```

1. **`plan-dev`**: 플랜을 세우고 `Acceptance Contract`·`Authority Boundaries`를 잠근다. `hwi-mode`가 부르면 승인을 기다리지 않고 가정을 `[ASSUMED]` key decision으로 남기며, 직접 부르면 plan 모드에서 인터뷰한다. 산출물(PLAN, research)은 working tree가 아니라 git dir 안의 run 디렉터리에 둔다.
2. **루프 실행**: `dev-loop`가 플랜을 받는다. 모드는 `light`(기본값), `full`, `noreview`이고 preflight에서 고정되며, 보안·신뢰성 민감 작업이면 루프가 스스로 `full`로 올린다.

| 모드 | 리뷰 | mutation | 용도 |
| --- | --- | --- | --- |
| `light` (기본값) | maintainability + senior-generalist | 안 함 | 리뷰는 필요하지만 4축은 과한 일상 작업 |
| `full` | 4축 전부 | 함 | 심각·대형 작업, 또는 보안·신뢰성 민감 경로 |
| `noreview` | 없음 | 안 함 | 가장 싼 경로; 리뷰어가 변경을 읽지 않음 |

상세 사이클·게이트·중단 재개는 [Development](#development)를 본다.

### 세션 모델 / effort (호출 시 직접 고르는 것)

스킬 프론트매터의 `model:`은 **그 턴에만** 먹고, `hwi-mode`와 `plan-dev`는 여러 턴에 걸쳐 돈다. 그래서 **세션을 시작할 때** 아래 모델·effort로 둔다. 서브에이전트(implementer, 리뷰어 등) 모델은 역할 파일에 핀되어 있어 세션 모델이 덮어쓰지 않는다 — 표는 [Model Tier](#model-tier).

| 호출 | Claude | Codex | Cursor | Grok Build |
| --- | --- | --- | --- | --- |
| `hwi-mode` | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** |
| `plan-dev` (직접 호출) | **Opus** | **Sol / xhigh** | **Grok 4.7** (effort xhigh) | **Grok 4.7 / xhigh** |
| `dev-loop` (직접 호출) | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** |

- 루프 세션은 더 이상 싼 티어가 아니다. finding 트리아지와 Accept 기록을 컨트롤러가 직접 하므로 T1 판단이다. 페르소나 역할은 어느 쪽이든 파일 핀을 따른다.
- `noreview`는 리뷰어가 변경을 읽지 않는다. 루프 보고서가 IMPL 리포트의 `## TODO Fulfillment`와 AC 증거를 가리키고, `hwi-mode`는 커밋 전에 그 증거를 다시 돌린다.
- 이 세션 규칙은 파일로 강제되지 않는다 — 세션을 여는 습관이다.

## 폴더 구조

```
personal-harness/
├── skills/           # 공유 Agent Skills (스킬마다 별도 폴더; ~/.agents/skills 로 설치)
├── agents/           # persona 서브에이전트 정의 (claude/*.md · codex/*.toml · cursor/*.md · grok/*.md)
├── hooks/            # 플랫폼별 훅 (claude: settings.json + *.sh · codex/cursor/grok: hooks.json + *.sh)
├── instructions/     # 전역 지침 AGENTS.md 배포 소스
├── scripts/          # 설치·동기화 스크립트 (apply-to.sh · apply-to-{claude,codex,cursor,grok}.sh · apply-to-all.sh · setup-ctx7.sh) + runtime/: ~/.agents/scripts/로 설치되는 플랫폼 무관 런타임 스크립트
└── docs/             # 하네스 문서 (sync-harness/: SYNC_TO_* 변환 규칙 · loop-engineering/: 루프 엔지니어링 계획·조사 문서 · cost-effective/: 모델 티어링 비용 분석)
```

훅의 상세 동작은 [Harness > Hooks](#hooks) 참조. 훅이 `rg`/`fd` 사용을 강제하므로 [ripgrep](https://github.com/BurntSushi/ripgrep)과 [fd](https://github.com/sharkdp/fd) 설치가 필요하다(Prerequisites 참조).

제품 스킬은 공유한다 (`skills/<name>/` → `~/.agents/skills`). 에이전트·훅은 **Claude ↔ Codex**(양방향) + **Claude → Cursor**(단방향) + **Claude → Grok Build**(단방향, pure 경로)로 마이그레이션한다. Grok Build는 Claude 호환 경로를 쓰지 않는다. Cursor 에이전트·훅의 소스는 항상 Claude 변형이며, Cursor·Grok에서 시작한 변경도 Claude 변형에 먼저 반영한 뒤 내려보낸다. 별도의 동기화 스킬은 없다 — 에이전트가 해당 체크리스트를 읽고 직접 적용한다. 변환 규칙은 [SYNC_TO_CODEX.md](docs/sync-harness/SYNC_TO_CODEX.md), [SYNC_TO_CLAUDE.md](docs/sync-harness/SYNC_TO_CLAUDE.md), [SYNC_TO_CURSOR.md](docs/sync-harness/SYNC_TO_CURSOR.md), [SYNC_TO_GROK.md](docs/sync-harness/SYNC_TO_GROK.md)에 정리되어 있다.

## Prerequisites

이 harness의 skills·hooks·설치 스크립트가 정상 동작하려면 아래 CLI 도구들이 PATH에 설치되어 있어야 한다. 플랫폼별로 일부 도구는 필수가 아닐 수 있으므로 각 항목의 적용 범위를 확인한다.

| 도구 | 적용 범위 | 용도 | 설치 |
| --- | --- | --- | --- |
| `jq` | 전체(Claude/Codex shell hook + `apply-to-claude.sh`) | hook 입력 파싱, `settings.json` 머지, `loki-log-search`의 LogQL URL 인코딩 | `brew install jq` |
| `git` | 전체 shell hook 및 `commit-code` | 세션 컨텍스트 분류, git identity 검증, 커밋 후 문서 드리프트 검사 | `brew install git` |
| `make` | 전체 `auto-format` hook | 프로젝트 Makefile의 `fmt`/`format` 타겟 실행 | macOS: Xcode Command Line Tools, Linux: `build-essential` |
| `rg` (ripgrep) | 전체 `enforce-rg` hook + AGENTS.md | 재귀 `grep` 대신 코드 검색 강제 | `brew install ripgrep` |
| `fd` | 전체 `enforce-fd` hook + AGENTS.md | 파일명/경로 검색용 `find` 대체 강제 | `brew install fd` |
| `ctx7` | AGENTS.md context7 룰 + `scripts/setup-ctx7.sh` | 라이브러리/프레임워크 공식 문서 fetch | `npm install -g ctx7` 후 `ctx7 login`(또는 `CONTEXT7_API_KEY` 설정) |
| `codegraph` | AGENTS.md CodeGraph 룰 + `setup-initial-repo` | 코드 인텔리전스 인덱스, `setup-initial-repo`가 새 저장소에서 `codegraph init` 실행 | `npm install -g @colbymchenry/codegraph` |
| `gh` | `commit-code`(personal PR 경로), `setup-initial-repo`(personal 원격 생성) | GitHub PR 생성/업데이트, 개인 private repo 자동 생성 | `brew install gh` 후 `gh auth login` |
| `glab` | `commit-code`(work MR 경로) | GitLab MR 생성/업데이트 | `brew install glab` 후 `glab auth login` |
| `gcx` | `loki-log-search` | Grafana Loki 로그 조회용 `gcx api` passthrough | `gcx` 배포본 설치 후 `gcx config current-context`로 컨텍스트 구성 |
| Cursor 2.4+ | Cursor 변형 전체 | 서브에이전트 `model`·`readonly` 프론트매터, Agent Skills, `hooks.json`(`subagentStart` 포함) | Cursor 앱 업데이트 |
| `grok` (Grok Build 0.2+) | Grok 변형 전체 | `~/.grok/{agents,skills,hooks,scripts,rules}`, SuperGrok 구독 권장 | [Grok Build CLI 설치](https://x.ai/cli) 후 `grok login` |

참고:
- `rg`/`fd`는 이미 폴더 구조 설명의 `hooks` 항목에서 언급한 대로 hook이 사용을 강제하므로 반드시 설치해야 한다.
- `gh`·`glab`는 각각 personal/work 저장소에서만 호출되므로, 사용하지 않는 저장소 유형의 도구는 생략 가능하다.
- 프로젝트 템플릿(`skills/*/setup-initial-repo/references/{go-makefile.md,swift-makefile.md,ts-nextjs-packagejson.md}`)이 `setup-initial-repo`로 참조될 때 함께 따라가는 `go`, `golangci-lint`, `mockery`, `gremlins`, `swag`, `swiftlint`, `swiftformat`, `eslint`, `vitest`, `playwright`, `stryker` 등은 생성되는 프로젝트의 빌드 도구이지 이 harness 자체의 prerequisite은 아니다.

### 1회성 필수 설정 (Cursor · Grok Build)

설치 스크립트가 대신 쓸 수 없는 UI/설정 파일 단계다. 새 머신·재설치·설정 초기화 때마다 다시 확인한다.

#### Cursor — `~/.claude` / `~/.codex` 호환 경로 끄기

Cursor는 `~/.cursor/` 외에 **`~/.claude/`·`~/.codex/`의 에이전트·스킬도 사용자 스코프로 읽는다.** `~/.cursor/`가 우선하지만, 호환 경로 읽기는 **Cursor 설정(UI)** 이라 설치 스크립트가 보장할 수 없다. 되살아나도 **에러가 나지 않는다.** Claude 판이 채택되면 `tools:`·`effort:`가 조용히 무시되어 리뷰어 4종이 쓰기 권한을 얻고, 모델 핀도 어긋날 수 있다. 되살아난 경우 `model-pin-guard.sh`가 첫 T1 dispatch에서 잡는다.

**할 일:** Cursor 설정에서 Claude / Codex 호환(또는 “read from `~/.claude` / `~/.codex`”) 경로를 **끈다.** 설정 위치는 Cursor 버전에 따라 UI 라벨이 다를 수 있으니, Agents / Skills 관련 설정에서 호환 경로 옵션을 찾아 off 한다.

#### Grok Build — `[compat.claude]` · `[compat.cursor]` 끄기

Grok Build는 기본적으로 Claude/Cursor 경로를 `[compat.*]`로 읽을 수 있다. 이 harness는 **pure `~/.grok/{agents,skills,hooks,scripts,rules}` 만** 쓴다. compat가 켜져 있으면 `~/.claude/agents` 등이 섞여 frontmatter가 조용히 어긋난다.

`~/.grok/config.toml`에 아래를 붙여 넣거나, 기존 블록이 있으면 값을 전부 `false`로 맞춘다.

```toml
# ~/.grok/config.toml — pure Grok 변형 (설치 스크립트가 설정하지 않음)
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

환경변수는 없다. 각 레포가 자기 타입(`work` / `personal`), 커밋 identity, work라면 GitLab username과 기본 리뷰어를 `~/.agents/scripts/repo-config.sh`로 로컬 git config에 기록한다. 기록이 없으면 에이전트가 한 번 묻고 기록하며, 타입을 추론하지 않는다. 키 목록은 [AGENTS.md → Repository Settings](AGENTS.md#repository-settings)를 본다.

## Development

`/hwi-mode`가 정문이다. `skills/hwi-mode/playbooks/`의 playbook으로 라우팅하고 아래 흐름을 단계로 돌린다. 스킬이 띄우는 모든 에이전트의 브리프 첫 줄은 `Read <home>/.agents/skills/hwi-mode/worker.md before anything else.`이며, `hwi-mode`를 로드할 수 없는 페르소나에게 운영 규칙(질문 금지, 되돌릴 수 있는 선택은 기록, 커밋 금지)을 전달하는 통로다.

**작업 파일은 레포에 남기지 않는다.** 플랜, 리서치, IMPL 리포트, LOOP 상태는 git dir 안의 run 디렉터리(`$(git rev-parse --absolute-git-dir)/hwi/{stem}/`)에 둔다. 컨텍스트가 분리된 에이전트끼리 일을 넘기고 죽은 세션을 이어가기 위한 파일이지 문서가 아니다. 남길 가치가 있는 내용은 커밋 본문으로 옮기고, 작업이 커밋되면 run 디렉터리는 지운다. 멈춘 run은 이어갈 수 있도록 디렉터리를 남기며, 사용자가 요청할 때만 `docs/agents/dev/`로 복사한다.

그 아래에서 기본 개발 흐름은 두 방식으로 사용할 수 있다. `dev-loop` 오케스트레이터에 구현 사이클을 맡기는 **Loop Engineering** 방식과, 각 스킬을 단계마다 직접 호출하는 **Manual Development** 방식이다. 두 방식은 같은 스킬 집합([Harness > Skills](#skills))과 같은 산출물 형식(플랜/리포트/리뷰 finding)을 공유하므로 중간에 서로 갈아탈 수 있다.

### Loop Engineering

```
plan-dev → dev-loop( implement-dev → test-dev → [review-code] → (fix-dev → test-dev → [review-code])* ) → commit-code
```

**스킬은 하나, 모드는 셋.** `light`(기본값), `full`, `noreview`. preflight에서 고정되며 도중에 바꾸지 않는다.

| 모드 | 리뷰 | mutation | 용도 |
| --- | --- | --- | --- |
| `light` (기본값) | `maintainability` + `senior-generalist` 2축 | 안 함 | 리뷰는 필요하지만 4축까지는 과한 일상 작업 |
| `full` | 4축 전부 | 함 | 진짜 심각하거나 거대한 기능 개발, 또는 보안·신뢰성 민감 경로를 건드리는 변경 |
| `noreview` | 없음 | 안 함 | 가장 싼 경로; 리뷰어가 변경을 읽지 않음 |

`light`이 버리는 두 축(`security`·`reliability`)은 miss 비용이 회복 불가능한 쪽이다. authn/authz·비밀·동시성·부분 실패 경로를 건드리면 `light`이 아니라 `full`이다.

**어느 모드도 트리아지가 없지는 않다.** 셋 다 TESTING의 suspected defect를 리뷰 finding과 같은 **Fix/Accept** 규칙으로 분류한다. 리뷰를 끄면 사라지는 것은 리뷰어 4종이지 트리아지가 아니다.

1. **계획 수립**: `plan-dev`가 TODO별 완료 조건·증거(`Acceptance Contract`)와 권한 경계·루프 예산(`Authority Boundaries`)을 확정하고 PLAN과 research 파일을 run 디렉터리에 저장한다. `hwi-mode` 아래에서는 자율 모드로, 직접 부르면 인터뷰 후 승인을 기다린다. **`plan-dev` 세션 모델은 플랫폼별로 다르다** — Claude Opus · Codex Sol/xhigh · Cursor Grok 4.7 xhigh · Grok Build Grok 4.7 xhigh([Model Tier](#model-tier)).
2. **루프 실행**: 위 표의 모드로 `dev-loop`를 호출한다(기본값 `light`). 이후 종료 술어(TODO 완료 ∧ AC 증거 충족 ∧ 검증 green ∧ 차단 finding 0)를 만족할 때까지 자율 반복된다. 멀티스텝 플랜은 sub-plan(`-STEP-N`) 단위로 호출한다. **루프 실행 세션도 플랫폼별** — Claude Opus · Codex Sol/high · Cursor Grok 4.7 high · Grok Build Grok 4.7 high. 컨트롤러가 트리아지를 하기 때문이다. T1 에이전트는 역할 핀으로 T1에서 돈다.
3. **트리아지는 루프 몫**: 차단 finding마다 코드로 주장을 확인한 뒤 Fix(기본값) 또는 근거(`disproven`, `pre-existing`, `out-of-scope`)가 있는 Accept로 분류한다. Accept는 `AGENTS.md`의 `Accepted Review Exceptions`에 기록되고 다음 리뷰부터 Waived로 강등된다. authn/authz·비밀·데이터 손실 `[CRITICAL]`은 out-of-scope로 Accept하지 않는다. 루프는 방향 충돌, 막다른 길(예산·no-progress·반복 실패), 파괴적이거나 외부에 보이는 단계에서만 멈추며, 방향 문제면 `plan-dev`로 재진입한다.
4. **커밋**: 루프는 READY_TO_COMMIT에서 보고서와 함께 끝나며 커밋하지 않는다. `hwi-mode`는 AC 증거를 다시 돌린 뒤 `commit-code`를 commit-only로 부르고, 직접 쓸 때는 사용자가 부른다(같은 호출에서 PR/MR을 원하면 말하면 된다 — `request-merge`는 라우팅 별칭). **`noreview`에서는 리뷰어가 아무도 변경을 읽지 않았으므로** IMPL 리포트의 `## TODO Fulfillment`와 AC 증거가 구현 내용의 유일한 기록이다.
5. **중단·재개**: 루프가 중간에 끊겨도 상태는 run 디렉터리의 `LOOP.md`에 남으므로(LOOP 포맷은 공유, `Mode:`는 프론트매터에 고정), 같은 플랜으로 `dev-loop`를 다시 호출하면 그 모드의 마지막 라운드에서 이어서 진행한다.

### Manual Development

`dev-loop` 없이 각 스킬을 단계마다 직접 호출하는 방식이다. 각 스킬은 단독 사용도 가능하지만, 보통 앞 스킬이 만든 산출물(플랜 / 구현 결과 / 리뷰 코멘트 등)을 다음 스킬이 입력으로 받는다.

```
plan-dev → implement-dev → (이슈 발견 시 fix-dev 반복) → test-dev → review-code → (이슈 발견 시 fix-dev 반복) → commit-code
```

1. `plan-dev`로 계획을 수립하고 승인한다.
2. `implement-dev`에 승인된 플랜 경로를 넘겨 구현한다.
3. `test-dev`로 변경 범위의 테스트를 보강한다.
4. `review-code`로 리뷰하고, 발견된 결함은 `fix-dev`로 하나씩 수정한 뒤 필요한 범위를 재검증한다.
5. `commit-code`로 커밋한다. 같은 호출에서 PR/MR을 원하면 말한다(`request-merge`는 라우팅 별칭).

리뷰의 HIGH/CRITICAL 트리아지(호출자가 하는 Fix/Accept 분류)와 `Accepted Review Exceptions` 기록은 단독 `review-code` 호출에서도 동일하게 동작한다. 어느 단계를 건너뛰거나 반복할지는 사용자가 결정한다.

## Harness

### Skills

각 스킬은 `skills/<name>/` 한곳에 두고 `~/.agents/skills`로 설치한다. Claude만 `~/.claude/skills/<name>` 스킬 단위 심링크를 건다. 상세 계약은 각 스킬의 `SKILL.md` 참조. **호출 규칙은 pstack과 같다.** 사용자가 이름으로 치거나 하니스 단계가 이름으로 부르는 스킬은 `disable-model-invocation: true`(Claude Code, Grok Build)와 `agents/openai.yaml`의 `policy.allow_implicit_invocation: false`(Codex)를 함께 둬서 스스로 로드되지 않고, description도 세션 컨텍스트에 올라가지 않는다. 단계는 이런 스킬을 `$HOME/.agents/skills/<name>/SKILL.md` 경로로 읽는다. 사용자가 평범한 말로 찾아가는 스킬만 자동 로드를 남긴다: `commit-code`, `learn-from-manual-edits`, `spec-creator`, `setup-initial-repo`, `chat-summary`, `loki-log-search`. 두 스위치가 어긋나면 설치 스크립트가 멈춘다.

**Core Development Process:**

| 스킬 | 설명 | 실행 방식 | 산출물 |
| --- | --- | --- | --- |
| `hwi-mode` | 라우터: 목표를 재진술하고 playbook(Feature, Bug fix, Refactoring, Investigation, Session pickup)을 골라 단계별 스킬을 부른다. 되돌릴 수 있는 일은 스스로 결정하고, 대신 내린 결정을 모두 보고한다. 모든 에이전트 브리프 첫 줄인 `worker.md`를 함께 둔다 | 메인 세션 | playbook 산출물 |
| `plan-dev` | 내장 Plan 모드의 인터뷰로 구현 플랜을 수립·승인하거나, `hwi-mode`가 부르면 자율 모드로 수립. 완료 조건 라운드에서 `Acceptance Contract`·`Authority Boundaries` 확정, 필요 시 다단계(main + sub-plans) 분할 | 메인 세션 (`architect` 조건부 위임) | `PLAN.md`·`research/` (run 디렉터리) |
| `implement-dev` | 승인된 플랜을 구현하고 AC별 증거를 수집. 방향 충돌 시 `blocked` 반환. `(design-bearing)` TODO에서는 `needs-design-decision` 반환 | 루프가 `implementer` 시작; standalone은 현재 세션 | 코드 + IMPL 리포트 (`## TODO Fulfillment` 축) |
| `fix-dev` | 리뷰·검증에서 발견된 결함을 한 건씩 원인 분석·수정·검증. 커밋하지 않음 | 루프나 playbook이 결함마다 새 `implementer` 시작; standalone은 현재 세션 | IMPL 리포트에 `## Fix` 누적 |
| `test-dev` | git scope(기본: `main` 대비 diff) 기준으로 유닛/E2E 갭 채움과 mutation LIVED 제거. production 코드는 불변. 호출자가 mutation을 범위 밖으로 지정할 수 있다 | 루프가 `tester` 시작; standalone은 현재 세션 | 테스트 코드 (파일 아티팩트 없음) |
| `review-code` | 호출자가 리뷰 페르소나를 병렬로 시작(기본 4축, 호출자가 부분집합 지정 가능)한 뒤 finding 종합. 리뷰어는 `Confidence`를 달아 전부 보고하고 **필터링은 이 스킬의 집계 단계**가 한다. HIGH/CRITICAL은 호출자가 직접 트리아지(기본 Fix, 근거가 있을 때만 Accept), Accept는 AR로 기록해 이후 리뷰에서 Waived 강등 | 루프 또는 standalone이 caller | finding 리포트, `Accepted Review Exceptions` |
| `dev-loop` | 승인된 플랜(AC·AB 필수)으로 구현→테스트→[리뷰]→fix 사이클을 종료 술어 충족까지 자율 반복, READY_TO_COMMIT에서 정지. 모드: `light`(기본값, 2축, mutation 제외), `full`(4축 + mutation), `noreview`(리뷰 없음, mutation 제외). 단계 persona를 띄운다. 트리아지는 스스로 하고 커밋은 하지 않는다 | 메인 세션 | LOOP 파일 (append-only) |
| `commit-code` | 수정된 파일 기반 커밋 생성 + 커밋 후 문서 드리프트 검사(읽기 전용 보고). 프롬프트가 요청할 때만 PR/MR 생성(`gh` personal / `glab` work; `request-merge`는 라우팅 별칭). dirty tree + PR 요청이면 먼저 커밋 | 메인 세션 | 커밋 · (선택) PR/MR |

**Misc:**

| 스킬 | 설명 | 산출물 |
| --- | --- | --- |
| `spec-creator` | 신규 프로젝트 요구사항을 단계적 인터뷰로 정리 | 한국어 SPEC.md |
| `setup-initial-repo` | SPEC.md 기반 신규 저장소 부트스트랩 — 지침 파일, 빌드 스크립트, .gitignore, git identity, remote origin | 초기 레포 스캐폴드 |
| `learn-from-manual-edits` | 에이전트 작성 코드 위의 사용자 수동 편집에서 일반 선호를 추론해 컨벤션으로 기록 | CLAUDE.md/AGENTS.md 컨벤션 섹션 |
| `chat-summary` | 대화 내용을 vault 기존 category/tag 어휘로 정리한 자기완결 Obsidian 노트(YAML frontmatter + 본문)로 작성 | Obsidian 노트 (.md) |
| `loki-log-search` | Grafana Loki 로그를 `gcx api` 경유로 조회 | 없음 (채팅 보고) |

**워크플로·유지보수:**

| 스킬 | 설명 | 연결 지점 | 산출물 |
| --- | --- | --- | --- |
| `figure-it-out` | 맞는 playbook이 없을 때 감사 가능한 워크플로를 설계한다. 반증 가능한 완료 조건, 단위별 엄격도(`dev-loop` 모드, 동등성 하니스, 되돌릴 수 없는 결정엔 `architect`), 가설로 돌리는 단위 실행, 결정 기록 | `hwi-mode`가 계획 하나로 형태를 못 잡는 일을 보냄 | 실행 디렉터리의 `WORKFLOW.md` · `TRAIL.md` |
| `create-verification-skill` | 프로젝트 로컬 `verify-<app>` 스킬(launch, doctor, drive, evidence, cleanup, 기능 맵)을 만들고 한 번 끝까지 돌려 증명한다 | `hwi-mode` Prove it works, Feature 5단계, Bug fix 재현·검증 · `setup-initial-repo`가 다음 단계로 안내 | `.agents/skills/verify-<app>/` + `.claude/skills`·`.grok/skills` 링크 |
| `maintain-verification-skill` | verify 스킬과 기능 맵을 정직하게 유지한다. 기능별 읽기 전용 헬퍼로 소스를 읽고, 모든 기능을 한 번씩 실제로 구동하고, 증명된 수정만 커밋 하나로 남긴다 | 주기적으로 실행. 표면을 바꾸는 Feature는 해당 기능 파일을 같은 커밋에서 갱신 | 커밋(또는 없음) |
| `unslop` | 영어·한국어 글에서 AI 티를 걷어낸다 | `commit-code` 본문과 PR/MR 설명 · `hwi-mode` 응답과 브리프 · `figure-it-out` 기록 · `reflect` 목록 | 없음 |
| `correct` | 반복되는 실수 유형을 불가능하게 만든다. 아키텍처, 타입, 고칠 방법을 알려주는 린트, 테스트 순으로 시도하고 문서는 마지막. 새 검사가 실제 과거 실수에서 실패하는지 증명 | 반복된 교정 시 `hwi-mode` · 반복된 컨벤션 시 `learn-from-manual-edits` · `figure-it-out` E단계 · `reflect` Backlog | 커밋 · 지침 파일의 `## Enforced Rules` 표 |
| `reflect` | 세션(과 실행 디렉터리)에서 오래갈 교훈을 뽑아 하니스 스킬·에이전트·verify 스킬 수정으로 연결하고, 승인 후 하니스 소스를 고친다 | 사용자가 호출. `~/.agents/harness-source`로 체크아웃 위치를 찾음 | 하니스 레포의 `reflect/<date>` 브랜치 커밋 |

**원칙(Principles):** 원칙 하나당 스킬 하나이고 이름으로 읽는다. `hwi-mode`의 Principles 섹션이 상황별로 원칙을 연결하고, `worker.md`가 모든 에이전트에게 브리프에 적힌 원칙을 읽게 하며, 전역 지침은 앞의 두 원칙만 요약해 둔다. Simplicity First는 pstack의 laziness protocol을 흡수했다.

| 원칙 | 적용 상황 |
| --- | --- |
| `principle-simplicity-first` | 모든 변경: 최소 코드, 최소 diff, 결정은 한 곳에 |
| `principle-surgical-changes` | 기존 코드 수정: 요청에 필요한 곳만 건드림 |
| `principle-prove-it-works` | 완료 선언 전: 실제 산출물로 검증 |
| `principle-fix-root-causes` | 디버깅: 시스템이 처음 잘못된 곳에서 고침 |
| `principle-fresh-eyes-judge` | 모든 검증: 코드를 쓰지 않은 컨텍스트가 판정 |
| `principle-never-block-on-the-human` | 되돌릴 수 있는 일: 결정하고 진행하고 기록 |
| `principle-foundational-thinking` | 타입·데이터 형태 결정, 기능보다 스캐폴드 먼저 |
| `principle-model-the-domain` | 분기·상태가 많은 로직: 도메인을 자료구조로 표현 |
| `principle-type-system-discipline` | 타입 언어: 불가능한 상태를 컴파일 타임에 거부 |
| `principle-boundary-discipline` | 검증·에러 처리: 시스템 경계에 집중 |
| `principle-redesign-from-first-principles` | 기존 설계에 새 요구사항: 닿는 부분을 처음부터 설계하듯 |
| `principle-subtract-before-you-add` | 추가·리팩터링: 먼저 지우고 쌓음 |
| `principle-migrate-callers-then-delete-legacy-apis` | 내부 API 교체: 호출부 전부 이전 후 구 API 삭제 |
| `principle-minimize-reader-load` | 추적하기 어려운 코드: 레이어와 가변 상태 축소 |
| `principle-sequence-verifiable-units` | 여러 단계 작업: 단위마다 초록 상태로 끝냄 |
| `principle-separate-before-serializing-shared-state` | 병렬 쓰기: 먼저 분리, 필요할 때만 직렬화 |
| `principle-test-behavior-not-implementation` | 테스트: 호출자가 관찰하는 것을 단언 |
| `principle-attack-the-premise` | 같은 전제의 수정이 두 번 실패: 전제를 검증 |
| `principle-explain-the-number` | 측정값: 한계 요인을 찾고 다른 원인을 배제 |
| `principle-encode-lessons-in-structure` | 반복 교정: 문장이 아닌 구조로 강제 |
| `principle-guard-the-context-window` | 대량 읽기·팬아웃: 메인 스레드엔 요약만 |

### Custom Agents

`agents/<platform>/`의 persona 서브에이전트 정의. 포맷은 Claude · Cursor · Grok이 Markdown(YAML frontmatter), Codex가 TOML이다. 사용자가 직접 호출하기보다 `dev-loop`가 시작하는 것이 기본이다.

에이전트마다 모델을 프론트매터(또는 Codex TOML)에 직접 핀한다 — Claude는 `model`·`effort`, Codex는 `model`·`model_reasoning_effort`(+ 읽기 전용 `sandbox_mode`), Cursor는 effort를 접어 넣은 `model` 문자열 하나. 배치와 근거는 [Model Tier](#model-tier) 참조. `inherit`은 이 하네스 어디에도 없다.

| 에이전트 | 페르소나 · 담당 | 호출 스킬 | 권한 |
| --- | --- | --- | --- |
| `architect` | 소프트웨어 아키텍트. 브리프에 따라 두 가지 일: 플랜 형성·리뷰(방향·경계·계약·리스크, 기본값 달린 질문 목록) 또는 design-bearing 분기를 몇 줄로 결정(코드 없음) | `plan-dev` (조건부) · `dev-loop`의 `needs-design-decision` | 읽기 전용 |
| `implementer` | 최소 코드 규율(minimal-code discipline)의 구현 Worker — 스코프 재논의 없음 | `dev-loop` (IMPLEMENTING) | 편집 가능 |
| `tester` | 테스트 보강 Worker — 유닛/E2E 갭, LIVED mutant. 테스트 코드 전용이며 의심 결함은 `TEST-NNN` finding으로 보고 | `dev-loop` (TESTING) | 편집 가능 |
| `security-reviewer` | 보안 축 — authn/authz, 비밀 처리, 주입, 암호화 오용, TOCTOU | `review-code` (병렬) | 읽기 전용 |
| `reliability-reviewer` | 신뢰성 축 — 오류 처리, 리소스 수명, 동시성, 타임아웃, 부분 실패 | `review-code` (병렬) | 읽기 전용 |
| `maintainability-reviewer` | 유지보수성 축 — 스타일 일관성, 추상화 적정성, 네이밍, 모듈 경계, dead code | `review-code` (병렬) | 읽기 전용 |
| `senior-generalist-reviewer` | 나머지 ISO 25010 축 — 성능, 호환성, interaction capability / UX, 기능 적합성, 운영 안전성, flexibility | `review-code` (병렬) | 읽기 전용 |

리뷰어 4종은 동일한 `## Reporting contract` 절(bug bar, priority·confidence 척도, per-finding block, specificity rules)을 본문에 갖는다. `review-code`의 dispatch 프롬프트가 아니라 여기 있는 이유는 캐싱이다 — 라운드마다 4× 축자 전송하던 정적 텍스트가 리뷰어별 시스템 프롬프트에 한 번 캐시된다. 되돌리지 말 것.

### Hooks

`hooks/<platform>/`의 훅 정의와 실행 스크립트. 공통 셸 훅(`hooks/<platform>/hooks/*.sh`):

| 훅 | 시점 | 역할 |
| --- | --- | --- |
| `session-context.sh` | 세션 시작 | 레포에 기록된 설정(`repo-config.sh get`)을 주입하고, 기록이 없으면 사용자에게 물으라고 안내 |
| `enforce-rg.sh` | Bash 실행 전 | 코드 검색에 재귀 `grep` 대신 `rg` 강제 |
| `enforce-fd.sh` | Bash 실행 전 | 파일/경로 검색에 `find` 대신 `fd` 강제 |
| `auto-format.sh` | 파일 편집 후 | 프로젝트 Makefile의 `fmt`/`format` 타겟 실행 |
| `model-pin-guard.sh` | 서브에이전트 스폰 직전 | **Cursor 전용.** 해석된 모델이 프론트매터 핀과 다르면 T1은 거부, T2는 로그 |

플랫폼별 설정 형식: Claude Code는 `hooks/claude/settings.json`의 `hooks` 블록, Codex·Cursor·Grok은 각각 `hooks.json`을 사용한다(스키마가 다르다 — Cursor는 평평한 배열, [SYNC_TO_CURSOR.md](docs/sync-harness/SYNC_TO_CURSOR.md) 참조; Grok은 `~/.grok/hooks/harness.json`으로 설치되고 `~/.grok/hooks/*.json`을 머지). 훅은 정책을 강제하는 가드레일이며 `dev-loop`의 단계 전환·재시도·완료 판정에는 관여하지 않는다. `model-pin-guard.sh`는 이 하네스에서 처음으로 차단하는 훅이지만 이 불변식 안에 있다 — 잘못된 모델로의 스폰을 거부할 뿐 단계 전이를 결정하지 않는다.

### Runtime Scripts

`scripts/runtime/*.sh`는 모든 `apply-to-*.sh`가 `~/.agents/scripts/`로 설치한다(레포 최상위 `scripts/`와 다르다 — 그쪽은 설치 스크립트 전용이며 홈으로 복사되지 않는다). 소스는 플랫폼 의존성이 없어서 — `Makefile`·`package.json`·git만 읽는다. 스킬이 매번 cold executor에서 LLM으로 재도출하던 사실을 셸로 내린 것이다.

| 스크립트 | 소비 스킬 | 반환 |
| --- | --- | --- |
| `detect-commands.sh` | `implement-dev` · `test-dev` · `fix-dev` | `Makefile` 타겟과 `package.json` 스크립트에서 lint/format/test/build/mutation/e2e 커맨드를 JSON으로. 산문에만 있는 것은 `null` — 그건 호출자가 직접 읽는다 |
| `resolve-scope.sh` | `test-dev` · `review-code` | diff 범위, 변경 파일 절대경로, 관여 언어를 JSON 한 덩어리로 |
| `repo-config.sh` | 세션 훅 · `commit-code` · `setup-initial-repo` · `plan-dev` | `get`: 이 레포에 기록된 설정을 JSON으로 (추론하지 않음), `set`: 레포 타입·커밋 identity·GitLab 옵션을 로컬 git config에 기록 |

소비 스킬은 `$HOME/.agents/scripts/…`를 문자 그대로 호출한다. 스크립트가 스킬 폴더 밖에 있어 `${CLAUDE_SKILL_DIR}` 치환을 쓸 수 없기 때문이며, `$HOME`은 리터럴로 남고 셸이 실행 시점에 확장한다. Claude 인스톨러는 두 Bash allow를 `~/.claude/settings.json` `permissions.allow`에 배열을 통째 교체하지 않고 append한다. `hooks/claude/settings.json`에는 `permissions`가 없다.

## Model Tier

에이전트마다 model·effort를 자기 프론트매터(또는 Codex TOML)에 핀한다. `inherit`은 쓰지 않는다 — 그건 티어가 아니라 세션이 어쩌다 갖게 된 값이고, 루프를 Sonnet 세션에서 돌리는 순간 `security-reviewer`·`reliability-reviewer`가 파일 한 줄 안 바뀐 채 T2로 내려간다.

역할의 티어는 모델 세대가 아니라 **일의 성질**이다. 그래서 각 에이전트 본문에 `Tier:` 근거 한 줄을 남긴다 — 모델명이 바뀌어도 판단 근거는 살아남는다.

| 티어 | 정의 | Claude | Codex | Cursor | Grok Build |
| --- | --- | --- | --- | --- | --- |
| **T1 judgment** | 되돌릴 수 없고 기계 검증이 불가능한 결정 | `opus` | `gpt-6.1-sol` | `grok-4.7` | `grok-4.7` |
| **T2 execution** | 명세가 있고 결과가 기계로 검증 가능한 작업 | `sonnet`, 단 쓰기 역할 둘은 `opus` / `medium` | Sol (T1/T2는 effort) | `grok-4.7` (T1/T2는 effort) | `grok-4.7` (T1/T2는 effort) |
| **T3 mechanical** | 판단이 사실상 없는 변환·집계 | *(미사용 — 아래 참조)* | *(미사용)* | *(미사용)* | *(미사용)* |

**T3는 의도적으로 비어 있다.** Haiku는 컨텍스트 200K·캐시 최소 프리픽스 4096 tok·모델 레벨 effort 미지원인데, 이 하네스의 T2 작업은 대부분 repo-slice 추론이라 최저 티어가 가장 못하는 일이다. Luna의 긴 컨텍스트 절벽(MRCR 41.3%) 때문에 같은 이유로 탈락한다 — Codex 에이전트 역할에도, `dev-loop` 컨트롤러 세션에도 쓰지 않는다(컨트롤러는 LOOP·플랜·단계 반환을 쌓아 들고, Luna는 루프를 일찍 끊거나 서브에이전트 결과를 잘못 읽었다). **Cursor와 Grok Build는 `grok-4.7`만 쓴다.** `grok-4.5`는 4.7 대비 가격 메리트가 없어 쓰지 않는다. Composer 2.5도 쓰지 않는다. 티어는 모델이 아니라 effort다. 진짜 기계적인 일은 셸로 내린다(위 Runtime Scripts). 과금은 SuperGrok **구독 쿼터**다.

### 에이전트 배치

Claude는 `model`·`effort` 두 필드를 쓴다. **Codex**는 TOML `model` + `model_reasoning_effort`(+ 읽기 전용 `sandbox_mode`). **Cursor에는 `effort`도 `tools`도 없다** — effort는 모델 문자열 안으로 접히고, read-only는 `readonly` 불리언 하나다. **Grok Build**는 `model` + `effort` + `permission_mode`(plan = 편집 금지·읽기 셸 허용).

| 에이전트 | Claude | Codex | Cursor | Grok Build | 근거 |
| --- | --- | --- | --- | --- | --- |
| `architect` | `opus` / `high` | Sol / high | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | 아키텍처 판단과 design-bearing 분기 결정. **Grok: 분기 결정은 메인 세션이 띄운다** (깊이 1) |
| `security-reviewer` | `opus` / `medium` | Sol / medium | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | miss 비용 최대 |
| `reliability-reviewer` | `opus` / `medium` | Sol / medium | `grok-4.7[effort=high]` | `grok-4.7` / high (plan) | 반사실 시뮬레이션 |
| `implementer` | **`opus` / `medium`** | **Sol / medium** | `grok-4.7[effort=medium]` | `grok-4.7` / **medium** | 장문맥; T1 모델 + T2 effort |
| `tester` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium | 기계 목표; Cursor·Grok noreview 품질 게이트 |
| `maintainability-reviewer` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium (plan) | 패턴 매칭 |
| `senior-generalist-reviewer` | `sonnet` / `medium` | Sol / medium | `grok-4.7[effort=medium]` | `grok-4.7` / medium (plan) | catch-all |

**effort: 최상단은 사지 않는다.** 기본 effort에서 `max`까지 올려도 티어 전반에서 몇 점 차이라, `xhigh`는 되돌릴 수 없는 결정에만 쓴다. T2 행은 모든 플랫폼에서 `medium`이다.

**수정도 `implementer`가 맡는다.** 수정을 쓰는 일은 변경을 쓰는 일과 입력 모양이 같다(브리프 · 리포트 · 주변 코드), 그리고 싼 모델은 그 가격 이점을 턴 수로 반납했다. 그래서 Codex는 Sol, Cursor는 Grok 4.7, Claude는 Opus에 둔다. Cursor와 Grok Build의 `tester`도 4.7 medium이다 — 기본 루프 모드는 `light`이라 tester가 T2 리뷰어 2종 옆에 있고, Composer는 지시를 자주 무시했다. `maintainability-reviewer`와 `senior-generalist-reviewer`도 4.7 medium이다 — `grok-4.5`는 가격 메리트가 없다.

**Claude의 쓰기 역할은 T1 모델을 T2 effort로 돌린다.** `implementer`는 `sonnet`이 아니라 `opus` / `medium`이다 — 이 하네스에서 재보니 Sonnet은 같은 작업에 턴을 더 써서 1.67배 가격 차를 그대로(그 이상) 반납했고, 그 턴마다 플랜과 repo slice를 다시 읽었다. 티어는 여전히 T2이고 그걸 표현하는 건 effort다. T2의 나머지(`tester`·`maintainability-reviewer`·`senior-generalist-reviewer`)는 출력이 한정되고 재검증되므로 `sonnet`에 남는다. Codex는 T2를 모델로 나누지 않는다 — T2 역할은 모두 Sol / `medium`이고, T1/T2는 effort로만 구분된다.

**Codex 전용.** `model_reasoning_effort = "ultra"`는 쓰지 않는다 — 자동 태스크 위임이 이 하네스의 dispatch와 충돌한다. Luna는 어떤 에이전트 역할에도, `dev-loop` 컨트롤러 세션에도 두지 않는다 — 리뷰어·`tester`의 diff+주변 코드와, 컨트롤러가 쌓는 LOOP·단계 반환이 모두 긴 컨텍스트 절벽에 걸린다. 공유 기본 루프 모드는 **`light`**다.

**Grok Build 전용.** 쓰는 카탈로그는 `grok-4.7`만(SuperGrok 구독 쿼터). `grok-4.5`는 쓰지 않는다. 4.7 effort는 `low|medium|high|xhigh`. 서브에이전트 깊이 1이라 design-bearing은 루프가 `needs-design-decision`에서 `architect`를 시작한다. 기본 루프 모드는 **`light`**. `[compat.claude]`·`[compat.cursor]`를 끈다.

**Cursor의 effort 값은 Claude 값이 아니다.** Grok 4.7은 `low/medium/high/xhigh`(기본 `high`)다. T1 리뷰어는 `high` — 예약된 `xhigh` 바로 아래이며 Claude/Codex T1 리뷰어와 같은 모양이다. Cursor T2는 Grok Build와 같다: 전 역할 `grok-4.7`, T2는 `[effort=medium]`. Composer 2.5와 `grok-4.5`는 쓰지 않는다.

`implementer`는 Cursor에서 T1 **모델**을 유지한다. 두 모델의 agentic 격차가 정확히 이 일에 떨어지고, plan+research+컨벤션+코드를 함께 싣는 역할에 200K 창은 맞지 않는다 — 그래서 모델 대신 effort를 내렸다.

**Cursor 표 행과 `hooks/cursor/hooks/model-pin-guard.sh`는 한 사실이 두 파일에 있는 것이다.** Cursor 행을 고치면 가드의 `case` 문도 같이 고친다. 갈라지면 가드가 정상 dispatch를 거부한다. Codex에는 해당 가드가 없다 — 역할 파일이 핀의 권위 소스다.

### 세션 운용 규칙

스킬 프론트매터의 `model:`은 **해당 턴에만** 적용되고 다음 프롬프트에서 세션 모델로 복귀한다. `plan-dev`는 멀티턴 인터뷰이고 `hwi-mode`는 계획과 루프를 한 세션에서 돌리므로, 둘 다 이 필드로 고정할 수 없다. 따라서 **호출 경계 = 세션 경계**로 운용한다:

| 세션 | Claude | Codex | Cursor | Grok Build | 근거 |
| --- | --- | --- | --- | --- | --- |
| `plan-dev` | **Opus** | **Sol / xhigh** | **Grok 4.7** xhigh | **Grok 4.7 / xhigh** | 방향·경계·AC는 되돌릴 수 없음 |
| **`hwi-mode`와 모든 `dev-loop` 실행** | **Opus** | **Sol / high** | **Grok 4.7 / high** | **Grok 4.7 / high** | 컨트롤러가 계획·트리아지·검증을 직접 한다. 예전엔 사람 몫이던 판단이다. T1은 역할 핀 |

`full`(4축)도 예외가 아니다 — 리뷰어 4종의 모델이 전부 파일에 명시돼 있으므로 세션 모델이 어떤 에이전트의 티어도 바꾸지 못한다.

**이 항목만 파일이 아니라 습관이다.** 세션을 시작하는 순간 발효되고, 레포 안에 이를 강제하는 장치는 없다.

### 운용 스위치 — 켜지 않는다

`CLAUDE_CODE_SUBAGENT_MODEL`은 프론트매터와 호출 인자를 **모두** 덮어쓰므로, 켜두면 위 표의 티어 핀이 통째로 무력화된다. `hooks/claude/settings.json`에 이 변수를 위한 `env` 블록을 두지 않은 것은 의도이며, 미설정이 정상 상태다. A/B 비교용 임시 레버로만 쓰고 반드시 되돌린다. (v2.1.196부터 값을 `inherit`으로 두면 미설정과 동일하게 취급되어 해석이 정상적으로 아래 단계로 내려간다.)

**Codex의 `[agents] default_subagent_model` / `default_subagent_reasoning_effort`는 폴백일 뿐이다** — spawn 호출과 역할 파일 어느 쪽도 값을 안 줄 때만 적용되므로 역할 핀을 깨지 않는다. Claude env override보다 안전하다.

**Cursor에는 이런 스위치가 없다 — 그게 더 나쁘다.** 그 자리를 대신하는 건 *의도치 않은* override다. 관리자 모델 제한, 플랜 제약, Cursor가 모르는 모델 ID 셋 중 하나면 "호환 모델"로 조용히 폴백한다. 아무도 켠 적이 없으니 아무도 끌 생각을 못 한다. `hooks/cursor/hooks/model-pin-guard.sh`가 정확히 이걸 위해 있다 — `subagentStart`에서 해석된 모델을 읽어 T1은 거부하고 T2는 기록한다. `agents/cursor/*.md`의 모델 ID 오타와 Cursor가 `~/.claude/agents/`를 다시 읽는 상황도 같은 가드가 잡는다.

## Scripts

`scripts/`에는 설치·동기화 스크립트가 있다. `apply-to-*.sh`는 이 레포의 소스 변형을 사용자 홈의 실제 에이전트 환경으로 배포하고, `setup-ctx7.sh`는 반대로 외부 생성물을 레포 소스에 반영한다. 설치 대상 디렉토리는 기존 내용을 비운 뒤 다시 채우는 방식이라, 홈 디렉토리에서 직접 수정한 스킬·에이전트·훅은 다음 실행 때 소스 기준으로 덮어써진다.

### apply-to.sh

에이전트 이름을 인자로 받아 해당 설치 스크립트만 순차 실행하는 공통 진입점이다. 플랫폼별 설치 전에 harness 소유 이름을 `~/.agents/skills`에서 지운 뒤 `skills/<name>/`을 한 번만 복사한다 (호스트 공용). `RETIRED_SKILLS`에 있는 이름도 지워서, 하네스가 더 이상 내보내지 않는 스킬이 로드되지 않게 한다.

```bash
scripts/apply-to.sh claude
scripts/apply-to.sh claude cursor
scripts/apply-to.sh claude codex cursor grok
```

허용 인자: `claude` · `codex` · `cursor` · `grok` (대소문자 무시, 중복 제거). 구 이름 `personal`/`work`는 거부하고 `claude`/`codex`로 안내한다.

### apply-to-claude.sh

Claude Code 설치 스크립트다.

- Claude Code: `instructions/AGENTS.md`를 `~/.claude/CLAUDE.md`로 복사하고, 런타임 스크립트를 `~/.agents/scripts`에 설치한 뒤 `~/.claude/skills/<name>` 스킬 단위 심링크를 `~/.agents/skills`로 건다. `~/.claude/agents`와 `~/.claude/hooks`는 `agents/claude/` · `hooks/claude/hooks/`로 다시 채운다.
- Claude Code 설정: `hooks/claude/settings.json`의 `hooks` 블록을 `~/.claude/settings.json`에 `jq`로 머지한 뒤, 두 `~/.agents/scripts` Bash allow를 `permissions.allow`에 배열을 통째 교체하지 않고 append한다. 사용자의 다른 설정은 보존되며, 대상 파일이 없으면 통째로 생성한다 (jq 필요). `hooks/claude/settings.json`에는 `permissions`가 없다.
- 마지막에 항목별 설치 개수와 상태 요약을 출력한다.

### apply-to-codex.sh

Codex 설치 스크립트다.

- `instructions/AGENTS.md`를 `~/.codex/AGENTS.md`로 복사한다.
- 런타임 스크립트를 `~/.agents/scripts`에 설치하고 `~/.codex/skills`에서 harness 이름을 제거한다.
- `~/.codex/agents/`를 비운 뒤 `agents/codex/*.toml`을 복사한다.
- `~/.codex/hooks/`를 비운 뒤 `hooks/codex/hooks/*`를 복사하고, `hooks/codex/hooks.json`을 `~/.codex/hooks.json`으로 복사한다.
- 마지막에 항목별 설치 개수와 상태 요약을 출력한다.

### apply-to-cursor.sh

Cursor 설치 스크립트다.

- `instructions/AGENTS.md`를 `~/.cursor/AGENTS.md`로 복사한다. **Cursor는 이 파일을 읽지 않는다** — `session-context.sh`가 읽어서 `additional_context`로 주입한다. Cursor에 사용자 전역 지침 파일이 없고 User Rules는 설치 스크립트가 쓸 수 없는 UI 상태이기 때문이다.
- 런타임 스크립트를 `~/.agents/scripts`에 설치하고 `~/.cursor/skills`에서 harness 이름을 제거한다. `~/.cursor/agents`와 `~/.cursor/hooks`는 `agents/cursor/` · `hooks/cursor/hooks/`로 다시 채운다.
- `hooks/cursor/hooks.json`을 `~/.cursor/hooks.json`으로 **머지가 아니라 교체**한다. Claude의 `settings.json`은 다른 설정과 파일을 공유하지만 Cursor의 `hooks.json`은 훅 전용이다.
- 마지막에 설치 요약과 함께, 스크립트가 대신할 수 없는 1회성 수동 단계(`~/.claude` 호환 경로 끄기)를 안내한다.

### apply-to-grok.sh

Grok Build 전용 변형 설치 스크립트다(Claude/Cursor compat 경로를 쓰지 않는다).

- `instructions/AGENTS.md`를 **`~/.grok/rules/AGENTS.md`**로 복사한다(SessionStart 주입이 아니라 네이티브 rules 로드).
- 런타임 스크립트를 `~/.agents/scripts`에 설치하고 `~/.grok/skills`에서 harness 이름을 제거한다.
- `~/.grok/agents/`를 비운 뒤 `agents/grok/*.md`를 복사한다.
- 훅 스크립트를 `~/.grok/hooks/`에 두고, `hooks/grok/hooks.json`을 **`~/.grok/hooks/harness.json`**으로 복사한다(Grok은 `~/.grok/hooks/*.json`을 머지).
- 종료 시 **`[compat.claude]`·`[compat.cursor]` 끄기**와 세션 습관(plan-dev xhigh / hwi-mode·dev-loop high)을 안내한다.

### apply-to-all.sh

`apply-to.sh claude codex cursor grok`를 호출해 네 에이전트 설치를 순서대로 실행하는 래퍼다. 어디서 실행해도 된다(스크립트가 자체 경로 기준으로 해석한다).

### setup-ctx7.sh

Context7이 배포하는 context7 지침 블록을 최신 버전으로 재생성해 레포 소스에 반영한다. 설치 환경(`~/.claude` 등)이 아니라 레포 안의 소스를 갱신하는 스크립트이며, 갱신 결과는 이후 `apply-to-*.sh` 실행 시 배포된다 (`ctx7` CLI 필요).

- `ctx7 upgrade`로 CLI 업데이트 여부를 먼저 확인한다 (업데이트가 있으면 안내만 출력하고 자동 설치하지는 않는다).
- 임시 디렉토리에서 `ctx7 setup --cli --claude -y -p`를 실행해 context7 룰을 생성한다. `ctx7`은 `find-docs` 스킬도 함께 내놓지만 이 harness는 그것을 벤더링하지 않는다 — 같은 지침이 `instructions/AGENTS.md`의 context7 블록에 이미 들어 있어, 스킬까지 설치하면 네 플랫폼 모두에서 스킬 목록 예산만 중복으로 소모한다.
- 생성물의 `npx ctx7@latest` 호출을 전역 설치된 `ctx7` 명령으로 치환한다.
- `ctx7`이 내보내는 `## Steps` 헤딩을 `### Context7 Steps`로 강등한다. AGENTS.md에 붙으면 H2가 `## Key Principles` 등과 동급 최상위 섹션이 되어 ctx7 전용 단계로 읽히지 않기 때문이다.
- `instructions/AGENTS.md`의 `<!-- context7 -->` 블록을 Claude 룰 내용으로 교체한다 (네 플랫폼이 공유하는 지침 파일이므로 플랫폼 중립적인 Claude 룰을 쓴다).
