---
name: review-code
description: Review code changes for security, reliability, code quality, and conformance to the plan's spec. Use for diff, PR, branch, or file reviews.
disable-model-invocation: true
---

# Review Code

One file, two audiences. This skill does not name a host spawn tool.

- **Executor** — a reviewer persona. Reads the diff, reports findings for its own axis, follows that persona body's `## Reporting contract`.
- **Caller** — the current session. Standalone `/review-code` or `dev-loop` in REVIEWING. Gathers scope once, starts the named axis personas as blocking children in parallel, then aggregates, filters, triages (itself, without asking), records AR, and writes Stage Status.

Personas do not start children. Spawn failure is the caller's: run the failed axes in the current session, one axis at a time with that persona's own body as the brief, and say so in the final output. Never substitute silently.

## Reviewer roles

Three reviewers, one persona each:

- `code-quality-reviewer` (T2) — project standards, readability, structure and module boundaries, abstractions, boundary and type discipline, testability, performance shapes, environment assumptions, user-facing surface quality, dead code.
- `spec-reviewer` (T2) — the diff against the plan's `## Spec`, `## Non-goals`, and `## Key decisions`: missing or partial, unrequested, or wrong, each finding quoting its plan line. It runs only when a spec was found (see "Find the spec" below).
- `security-reliability-reviewer` (T1) — two passes, attacker then failure: authn/authz, secrets, injection, crypto misuse, TOCTOU, error handling, resource lifecycle, concurrency, idempotency, timeouts, partial failure, operational safety.

The three split into two kinds of question, and the output keeps them apart. **Code** (`code-quality` and `security-reliability`) asks whether the code is sound. **Spec** (`spec-reviewer`) asks whether it is what the plan asked for. A change can pass one and fail the other, and ranking them together lets the axis with more findings bury the other, so spec findings are never deduplicated against or reranked with code findings.

**Reviewer set.** The caller names which reviewers run:

| Caller | Reviewers |
| --- | --- |
| `dev-loop` `light` | `code-quality-reviewer` + `spec-reviewer` |
| `dev-loop` `full` | all three |
| standalone `/review-code` | all three, unless the user names a subset |

`spec-reviewer` is dropped from any set when no spec is found; say "no spec available" at the top of the output. Start exactly the named reviewers in parallel and run the rest of this skill unchanged — aggregation, triage, the AR registry, and Stage Status do not care how many reviewers reported. State which reviewers ran at the top of the final output: a clean verdict from a subset is a statement about what was looked at, not about the change, and the reviewers that did not run are exactly the axes nobody checked.

The loop names the reviewer set for the mode. Do not leave reviewer selection to description matching.

## Scope of the Review

By default, the "proposed change" is the diff between the current branch and `main` (or `origin/main`), including uncommitted and unstaged edits. The user can override:

- "Review this PR" → diff against the PR's base branch.
- "Review this file" → only the file they point at.
- "Review the whole codebase" → treat the entire tree as the change.

If the current branch *is* `main`, only staged and unstaged edits are in scope.

## Caller: gather context (once)

Before starting personas, do these once. The result becomes part of every persona brief so the axes do not redo the same work. The loop may already have run `$HOME/.agents/scripts/resolve-scope.sh`; if so, use that JSON and do not rediscover.

1. Capture the diff:
   - Normal branch: `git diff main...HEAD` (or `git diff origin/main...HEAD`).
   - On `main`: `git diff HEAD` for staged+unstaged and `git status` for untracked files.
2. Read `AGENTS.md` / `CLAUDE.md` at the repo root and any nested copies in directories the diff touches. Extract any rules relevant to the review axes.
3. List the touched files with absolute paths and the language(s) involved. `$HOME/.agents/scripts/resolve-scope.sh {branch|head|uncommitted|all}` returns both — plus the diff range used in step 1 — as one JSON blob. These are shell facts; computing them once here is what stops each persona from re-deriving them.
4. **Find the spec** for `spec-reviewer`, taking the first that exists: (a) the plan path the caller passed (`dev-loop` always passes it); (b) a plan file, spec file, or ticket the user named; (c) the plan `dev-loop` would pick, the newest single-step `PLAN.md` under `$(git rev-parse --absolute-git-dir)/dev-mode/` whose `LOOP.md` is missing or unfinished; (d) an issue or ticket the commit messages in scope reference, when a tool in this session can read it. Read it far enough to confirm it has a `## Spec` section; a plan without one counts as no spec. Also note a `DESIGN.md` in the same run directory. With no spec, drop `spec-reviewer` and do not ask: reconstructing a spec from the conversation would hand the reviewer requirements nobody agreed to.
5. From the same instruction files, load the `## Accepted Review Exceptions` registry (see "Accepted Review Exceptions registry" below) and keep the entries whose `Applies to` scope plausibly overlaps the diff. When none exist or none overlap, pass nothing — do not mention the mechanism to the reviewers.

If the diff is very large (roughly >2000 changed lines), review one file at a time and use one set of personas per file (still all started axes in parallel each round). When a missing axis runs in the current session after a start failure, run that pass per file too. Note the file-by-file mode at the end of the final output so the user knows the review was chunked.

## Caller: start the axis personas

Start the named reviewers in parallel as blocking children (see "Reviewer set" above). If a named persona cannot start, keep the successful returns, run each failed axis in the current session against that persona's `## Reporting contract`, and list the axes that ran in-session at the top of the final output.

**Start every reviewer without this conversation's history.** On Codex, always pass `fork_turns="none"`; leaving it out copies the whole conversation, the implementer's account included, into the reviewer. The brief below is all it gets.

**Order the brief stable-first.** Prefix caching matches on a prefix, so anything that varies invalidates everything after it. Compose each persona brief in this order — never the reverse:

1. **Invariant** — one line only: `Read <home>/.agents/skills/dev-mode/worker.md before anything else.`, with `<home>` the expanded home directory. The bug bar, priority definitions, confidence scale, per-finding block, specificity rules, and lane reminder are **not passed at all**: they live in each reviewer's own body (the persona file's `## Reporting contract` section), where they are part of a cached system prompt instead of being re-sent to every reviewer each round. Reference that section; do not restate it here or inline it into the brief. Do not point at `agents/<platform>/` paths.
2. **Semi-stable** — the relevant `AGENTS.md` / `CLAUDE.md` content, and the list of touched files with absolute paths. The reviewer may read/search further files if it needs to verify a finding against code outside the diff. For `spec-reviewer`, add the absolute path of the spec (and of `DESIGN.md` when there is one) and leave out the IMPL report and the LOOP file: it judges from the plan and the diff only, so it checks the code rather than the implementer's account of it.
3. **Conditional** — the relevant `## Accepted Review Exceptions` entries, only when step 5 of gather found any, with this suppression rule verbatim: *"A finding is waived only when ALL four conditions hold: (1) its file·symbol·behavior scope exactly matches the entry's `Applies to`; (2) the entry's premises and compensating controls are still valid in this diff; (3) the impact has not expanded beyond the accepted behavior; (4) no `Re-open when` condition is met. A waived finding is downgraded, never deleted: keep its block but replace the priority tag with `[WAIVED:AR-NNN]`. Any doubt about any condition = not waived; return the finding normally."* This one stays in the brief because it is only sent when entries exist.
4. **Volatile** — the diff (verbatim, scoped per "Scope of the Review"). Last, always.

The personas do not see each other's output. They each return a list of per-finding blocks plus a one-sentence axis verdict (e.g., *"보안 축은 깨끗합니다"* / *"신뢰성 측면에서 차단성 이슈 1건과 비차단성 2건이 있습니다"*), and `spec-reviewer` also a `## Spec ambiguities` list.

## Executor: axis findings

A reviewer persona reads the brief, inspects the diff for its own axis, and returns per-finding blocks plus a one-sentence axis verdict. It follows its own body's `## Reporting contract`. It does not assign `REVIEW-NNN` ids (the caller does, after aggregation). It does not start another persona. It does not ask the user.

## Caller: aggregate

Once every started return arrives:

Aggregate the two kinds separately: code findings (`code-quality`, `security-reliability`) and spec findings (`spec-reviewer`) go through the steps below each on their own, and nothing moves between them.

1. **Deduplicate by `Location`**, within code findings only. If both code reviewers flagged the same file and overlapping line range with the same root issue, keep the framing that is most specific (usually the specialist whose axis the issue most closely sits in). If both framings add value, keep the better-worded one and append a one-line note that another persona corroborated. Do not stack two entries for the same defect. When two framings differ in `Confidence`, keep the higher one — corroboration is evidence.
2. **Filter.** This is where suppression happens now that the reviewers no longer self-censor. Judge each finding on `Confidence` × priority:
   - `Confidence: high` — keep, at its stated priority.
   - `Confidence: medium` — keep. Verify it yourself when it is `[CRITICAL]` / `[HIGH]`: read the cited code, and either confirm the priority or demote it with a one-line note saying why.
   - `Confidence: low` — keep `[CRITICAL]` / `[HIGH]` ones and mark them clearly as unverified; demote `[NORMAL]` / `[LOW]` ones into a single `## Low-confidence notes` list of one-liners, not full blocks.
   - Drop only what is genuinely out of scope (a pre-existing issue the diff did not touch, a duplicate of an `## Applied Exceptions` waiver, an explicit taste preference). **Uncertainty is never a reason to drop** — that is what the demotion path is for.
3. **Collect Applied Exceptions.** Pull findings tagged `[WAIVED:AR-NNN]` out of the finding list and collapse each to one line under `## Applied Exceptions` (AR id + what was waived). Waived findings are excluded from the Stage Status / verdict computation but always displayed — a waiver downgrades, it never hides.
4. **Sort by priority** (`[CRITICAL]` → `[HIGH]` → `[NORMAL]` → `[LOW]`) within each kind. Within the same priority, group by file path.
5. **Assign finding ids.** Give each blocking finding (`[CRITICAL]` / `[HIGH]`) that survived the filter a sequential `REVIEW-NNN` id (REVIEW-001, REVIEW-002, …), one sequence across both kinds with code findings first, and prefix it to the block title: `### [HIGH] REVIEW-001 — {title}`. The caller assigns ids, never the reviewers — parallel reviewers would collide.
6. **Carry the spec ambiguities** `spec-reviewer` listed into the final output unchanged. They are not findings and never block, but whoever reads the output is the person who can settle them.
7. **Triage** when any blocking finding exists — see "Triage blocking findings" below.
8. **Compose the Stage Status and overall verdict** — see "Stage Status and overall verdict" under Output format.

## Triage blocking findings (caller)

When at least one non-waived `[CRITICAL]` / `[HIGH]` finding remains after aggregation, the caller classifies each one itself. It does not ask the user. The classification is a judgment the caller owns and records, so a person can audit it afterward instead of approving it beforehand.

1. **Print the summary table first**: `| ID | Severity | Finding | Classification | Basis |` — one row per blocking finding.
2. **Check each claim against the code before classifying.** Comment text and a reviewer's confidence are inputs, not verdicts. Reproduce the failure when a cheap run can show it (a test, a script, a command); otherwise trace the named path in the source.
3. **Classify**:
   - **Fix** — the default. The claim holds, or it cannot be disproved cheaply.
   - **Accept** — only with one of these bases, written into the AR entry:
     - `disproven` — the check in step 2 shows the claimed failure cannot happen; cite the run or the code path.
     - `pre-existing` — the base branch already behaves this way and the change neither copies it nor newly reaches it.
     - `out-of-scope` — fixing it needs a direction change the plan forbids (goal, approach, `## Spec`, `## Key decisions`, `## Non-goals`). The fix becomes a reported follow-up.
   - A `[CRITICAL]` finding on authn/authz, secrets, or data loss is never Accepted on `out-of-scope`. If it cannot be fixed inside the plan's direction, stop and report it as a dead end.
4. **State the classification in the final output**: the Fix list, and the Accept list with each AR id and basis. Every Accept the caller made appears in the final report of whatever run this review is part of.
5. **Record an AR entry for each Accept** per "Accepted Review Exceptions registry" below.

`[NORMAL]` / `[LOW]` findings are reported but never trigger triage, never block, and are not auto-fix targets.

## Accepted Review Exceptions registry

**Invariant — evidenced acceptance**: an AR entry is written only by the caller's triage above, with a basis from that list and the evidence that supports it. Reviewers never record entries, and nothing is accepted without a basis. Waiving instead of fixing is never a way to make a run pass, in the same class as "never weaken tests to make them pass". A person may still Accept or overturn any entry later; their entry carries `Approved: {user}`.

**"Triage" here means both gates.** This registry is shared: `review-code`'s own triage of `REVIEW-NNN` findings, and the loops' TESTING gate where the controller classifies `test-dev`'s suspected defects (`TEST-NNN`) as Fix or Accept by the same rules. The mechanism is identical in both — only the id space and the severity value differ. All three loop modes use it.

**Location (single copy)**: record the entry in the instruction file closest to the affected code — a nested `AGENTS.md` in the touched directory tree first, else the repo-root `AGENTS.md`, else `CLAUDE.md`. One entry lives in exactly one file; never duplicate it. When neither `AGENTS.md` nor `CLAUDE.md` exists in the repo, create a root `AGENTS.md` holding only the `## Accepted Review Exceptions` section, and say so in the final output.

**Entry format** — appended under a `## Accepted Review Exceptions` section (create the section at the end of the file when absent). `AR-NNN` is one greater than the highest existing id in that repo:

```markdown
### AR-001
- Applies to: {exact file/symbol/behavior scope}
- Original severity: {CRITICAL | HIGH | TEST (suspected defect)}
- Accepted behavior: {what stays as-is}
- Basis: {disproven | pre-existing | out-of-scope} — {the run, code path, or plan line that shows it}
- Rationale: {why accepting is right here}
- Compensating controls: {what limits the risk, or "none"}
- Re-open when: {conditions that void this waiver}
- Approved: {agent | user} / {YYYY-MM-DD}
```

`TEST (suspected defect)` is the severity for an accepted `TEST-NNN` finding: `test-dev` assigns no priority tag, so there is no `CRITICAL` / `HIGH` to carry over. Its `Applies to` names the failing test and the behavior it pins, and `Accepted behavior` records that the test stays red or skipped.

Never record secrets, credentials, or attack payloads in an entry — describe the risk abstractly.

**Matching on later reviews**: the suppression rule lives in the persona brief (see "Caller: start the axis personas") — all four conditions (exact scope match ∧ premises/controls valid ∧ impact not expanded ∧ no `Re-open when` met) or the finding is returned normally. Waiving downgrades to `## Applied Exceptions`; it never deletes.

## Requirements vocabulary (ISO 25010)

The `Related Requirements` field of a finding names a sub-characteristic from this list, so that the same concern gets the same label across reviewers and across rounds. Spelling comes from here; the definitions are the standard's and are not restated.

- **Functional Suitability** — completeness, correctness, appropriateness
- **Performance Efficiency** — time behaviour, resource utilization, capacity
- **Compatibility** — co-existence, interoperability
- **Interaction Capability** — appropriateness recognizability, learnability, operability, user error protection, user engagement, inclusivity, user assistance, self-descriptiveness
- **Reliability** — faultlessness, availability, fault tolerance, recoverability
- **Security** — confidentiality, integrity, non-repudiation, accountability, authenticity, resistance
- **Maintainability** — modularity, reusability, analysability, modifiability, testability
- **Flexibility** — adaptability, scalability, installability, replaceability
- **Safety** — operational constraint, risk identification, fail safe, hazard warning, safe integration

## The bug bar lives in the reviewers

The bug bar, the priority definitions, the confidence scale, the per-finding block, and the specificity rules are **not defined here and not passed in the persona brief**. They are in each reviewer's `## Reporting contract` section, identical across all three.

Two reasons. **Cost**: it is static text that used to be re-sent to every reviewer each round, and a system prompt is cached where a dispatch prompt's tail is not. **Recall**: the old bar was seven AND-ed conditions plus *"ignore style, formatting, typos, and nits"* — the shape current models follow literally, dropping findings they actually detected. The reviewers now report everything they can name concretely, tagged with `Confidence`, and **this skill filters during aggregation**. Filtering downstream is recoverable; a reviewer's silence is not.

Keep it that way. Re-adding a suppression instruction to the persona brief undoes both benefits at once.

## Output format

### Per-finding block

The block shape and the specificity rules are defined in the reviewers' `## Reporting contract` and are **not** passed in the persona brief. The caller preserves the format during aggregation, adding only the `REVIEW-NNN` id to the title:

```
### [HIGH] REVIEW-001 — {Short bug title}
- Location: `path/to/file.go:L42-L47`
- Confidence: high | medium | low
- Related Requirements: {ISO 25010 sub-characteristic and/or AGENTS.md rule name}

{One-paragraph comment, in Korean.}
```

Keep `Confidence` in the displayed block. It is what tells the user whether a `[HIGH]` was traced or inferred, and it is the basis for the aggregation filter above.

### Sections

Code findings and spec findings never share a list. After the Stage Status, the output has:

- `## Code findings` — the `code-quality` and `security-reliability` blocks, sorted by priority.
- `## Spec findings` — the `spec-reviewer` blocks, sorted by priority, each quoting its plan line. Omitted when `spec-reviewer` did not run; the top of the output already says why.
- `## Spec ambiguities` — `spec-reviewer`'s one-line list, unchanged, when it is not empty.

### Low-confidence notes

When step 2 demoted any `Confidence: low` non-blocking findings, list them after the findings as one-liners:

```
## Low-confidence notes
- `path/to/file.ts:L20` — {one line, what was suspected and what could not be verified}
```

These never block, never get ids, and never enter triage. They exist so a reviewer's uncertain observation reaches the user instead of being discarded — the whole point of moving the filter downstream.

### Applied Exceptions

When any finding was waived by an `## Accepted Review Exceptions` entry, list the waivers after the findings and before the verdict — one line per waiver:

```
## Applied Exceptions
- AR-003 — {what was waived, one line}
```

Always shown when non-empty; omit the section only when no exception was applied.

### Stage Status and overall verdict

The caller writes this after aggregation and triage. The final output opens with the common stage heading and closes with the verdict sentence:

```
## Stage Status
pass | needs-decision | changes-required
```

- `pass` — no unresolved blocking items: every `[CRITICAL]` / `[HIGH]` finding is either waived (Applied Exceptions) or Accept-classified in triage. `[NORMAL]` / `[LOW]` never block.
- `needs-decision` — blocking findings exist and at least one is still unclassified. With caller triage this happens only when a run stopped before triage finished; the next caller finishes the classification. Takes precedence over `changes-required` when both apply.
- `changes-required` — every blocking finding is classified and at least one is Fix.

The human-readable verdict sentence stays, as the closing line: `Correct` when Stage Status is `pass` with no exceptions applied and no Accept items; `Correct (with accepted risks)` when `pass` was reached through Applied Exceptions or Accept classifications; `Incorrect` otherwise. One Korean sentence explaining why; when an axis returned clean, you may surface that explicitly. Before the verdict, give one line per kind: the number of findings in `## Code findings` and in `## Spec findings`, and the worst one within each. Do not pick one worst finding across both: that is the reranking the separate sections exist to prevent. `Correct` means existing code and tests will not break and the patch is free of blocking issues; ignore non-blocking nits when judging.

### Language rule

Prose inside the comment body and the verdict sentence is in **Korean**. Titles, labels, priority tags, field names (`Location`, `Confidence`, `Related Requirements`, `Stage Status`, `Overall Correctness`), and code fragments stay in English.

### When every started reviewer returns clean

Output the Stage Status and the Overall Correctness verdict, plus `## Applied Exceptions` when any waiver was applied — a clean result that leaned on waivers must still show them. Do not fabricate findings to fill space. Name the reviewers that ran alongside the verdict, and say "no spec available" when `spec-reviewer` did not run, so a clean result is not read as broader than it is.

### Example output

```
Reviewers: code-quality-reviewer, spec-reviewer, security-reliability-reviewer (full)

## Stage Status
changes-required

## Code findings

### [HIGH] REVIEW-001 — Context not propagated to downstream call
- Location: `internal/billing/service.go:L88-L92`
- Confidence: high
- Related Requirements: Reliability > Fault tolerance; AGENTS.md §3 "Always pass ctx"

새 `chargeCustomer` 호출이 상위에서 받은 `ctx` 대신 `context.Background()`를 넘기고 있습니다. 상위 요청이 취소되어도 결제 호출이 계속 진행되어 이중 청구 위험과 고루틴 누수가 발생할 수 있습니다. 파라미터로 받은 `ctx`를 그대로 전달하세요.

## Spec findings

### [HIGH] REVIEW-002 — Refund path ignores the partial-refund rule
- Location: `internal/billing/refund.go:L30-L41`
- Confidence: high
- Related Requirements: SPEC-2; Functional Suitability > correctness

SPEC-2는 "부분 환불은 원 결제 금액을 넘지 않는 범위에서 여러 번 허용한다"인데, 새 `Refund`는 두 번째 환불 요청을 무조건 거절합니다. 이미 환불된 누적 금액을 기준으로 한도를 확인하도록 고쳐야 합니다.

## Spec ambiguities
- SPEC-4 — "환불 알림을 보낸다"의 채널이 정해지지 않음. 기존 이메일 알림을 쓰는 것으로 판단함.
```

```
Classification: Fix — REVIEW-001, REVIEW-002. Accept — none. Unclassified — none.
Code: 1건, 가장 큰 문제는 REVIEW-001. Spec: 1건, 가장 큰 문제는 REVIEW-002.
Overall Correctness: Incorrect — 결제 경로의 컨텍스트 전파가 누락됐고, 부분 환불 동작이 SPEC-2와 다릅니다.
```
