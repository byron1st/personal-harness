# Single-step plan file

One markdown file describing the full implementation of a task — the default `plan-dev` mode, and the unit `implement-dev` executes.

Structure below is enforced. **Order matters**: the approval surface — `## Spec`, `## Non-goals`, `## Key decisions`, `## Acceptance Contract` — comes right after the H1, so a human reviewing the plan reads what the change must do, then the decisions, before anything else; research links and the free-form body follow it, and the executor-facing `## Authority Boundaries` and `## TODOs` close the file. The free-form body is **free-form**: do not force it into a fixed template (Goal / Technical Approach / Affected Files / Risks / …). When a planning agent produced the plan, copy its output **verbatim** — squeezing it into a normalized shape loses fidelity. That is not licence to keep mechanics-level detail; granularity still governs, so push line-level detail into research files or drop it.

## 1. Run directory name

The plan is `PLAN.md` inside its run directory, `{git-dir}/dev-mode/{timestamp}_{Jira ticket number}_{title}/` (see `plan-dev` SKILL.md → Artifacts).

- `{timestamp}` — local time, `YYYYMMDDHHMMSS`.
- `{Jira ticket number}` — from the current branch via `[A-Z]+-[0-9]+`. If absent, ask, unless the user confirms `NO-JIRA`. **Shortcut**: when `$HOME/.agents/scripts/repo-config.sh get` reports `repo_type: personal` and the branch has no Jira key, use `NO-JIRA` without asking. When the repository type is not recorded, do not guess it; ask for the Jira key or `NO-JIRA`.
- `{title}` — short, hyphenated, no spaces. e.g. `refactor-service-layer-to-resolve-cycle-dependencies`.

Example: `{git-dir}/dev-mode/20260622153045_BLC-692_refactor-service-layer/PLAN.md`

## 2. Storage

The run directory inside the git dir, never the working tree. Research files sit beside the plan in `research/`.

## 3. Frontmatter

```yaml
---
Application: {Application}
JiraTicket: {Jira ticket number}
PlanType: single-step
Timestamp: {timestamp}
Title: {title}
---
```

Required. Add other keys (`Tags`, `Status`) only when useful.

## 4. Research links

When research was created or consulted, list it right after the approval surface (§5–§7), before the free-form body. The executor starts cold, so each link carries the Markdown link and a one-line summary of **what current-code understanding** it captures. Which TODO reads which file is recorded once, on the TODO itself (`(→ research: …)`, §9) — not repeated here. Omit the block entirely when there is no research.

```markdown
## 참고 Research
- [auth-flow](research/auth-flow.md) — 로그인 요청의 현재 실행 경로(handler→service→repo).
- [module-dependencies](research/module-dependencies.md) — service 계층의 현재 의존 방향.
```

## 5. Spec

`## Spec` is what the change must do as seen from outside it, and what it must leave as it is. It is the first section after the H1, and the other anchors answer to it: `## Key decisions` say how, `## Non-goals` say which work this change does not take on, and `## Acceptance Contract` picks the rows a run can prove. `spec-reviewer` judges the finished diff against this table with no memory of the planning session, so write every row as something a reader of the code can answer yes or no to.

| ID | Kind | Statement | Verified by |
| --- | --- | --- | --- |
| SPEC-1 | behavior | {what the code does for a given input or state, edge cases included} | AC-1 |
| SPEC-2 | contract | {a public interface change, named exactly: API, wire format, CLI, schema, error codes} | AC-2 |
| SPEC-3 | invariant | {a property that must still hold after the change} | review |

- IDs are `SPEC-N` from 1.
- **Kind** is one of three. `behavior`: what the code does, observed from its callers. `contract`: a change to a public interface. `invariant`: a property the change must keep while it touches the code around it, such as an unchanged response schema or an ordering guarantee.
- **Statement** is one observable claim in the domain's words, with no implementation detail; the how belongs to `## Key decisions`. A row that only says "works correctly" cannot be judged and does not belong here.
- **Verified by** names the AC rows that prove the statement by running, or `review` when only reading the code can judge it. The spec reviewer reads every row either way; this column only says which rows also have run evidence.
- **Cover what the diff will be held to.** Behaviour the change adds with no row reads as unrequested, and a public interface the change alters with no `contract` row is flagged.
- **Not a Non-goal.** A Non-goal is work this change does not do. An `invariant` is a property the change must keep while doing its work.
- An `invariant` verdict from the project's design check becomes an `invariant` row whose Statement starts with the driver or decision ID it cites in brackets, such as `[QA-1]` or `[AD-2]`, so the reviewer can trace it to the system's architecture. It is verified by `review` unless an AC row proves it.
- When a SPEC.md is the input, cite the `FR-N` a row comes from in its Statement. A row inferred rather than confirmed starts with `[ASSUMED]`.
- The section is always present. A trivial plan has one or two rows; `dev-loop` refuses a plan without it.

## 6. Direction anchors

`## Non-goals` and `## Key decisions` are **required unless the plan is trivial** — trivial meaning a single obvious change with no real alternative approach. They are what stops a cold executor from re-deriving a different direction under its own discretion:

- `## Non-goals` — what this change explicitly does *not* touch, so the executor does not rediscover the boundary by guessing.
- `## Key decisions` — the chosen approach, and where it matters the alternatives rejected and why, so a discarded path is not re-picked.

## 7. Acceptance Contract

The completion conditions agreed during the acceptance round: the part of `## Spec` a run can prove. `implement-dev` collects the evidence for every row, and `dev-loop` and the caller re-check it, with no memory of the planning session. Acceptance is narrower than the spec on purpose. A SPEC row whose `Verified by` is `review` has no AC, and passing every AC does not show the diff meets every SPEC row; that is the spec reviewer's job.

| ID | Spec | Observable condition | Evidence |
| --- | --- | --- | --- |
| AC-1 | SPEC-1 | {an observable state a reviewer can check without asking the author} | {the work-specific proof: behavior, output, artifact} |

- IDs are `AC-N` from 1. An optional fifth column `Do not mark done if` names explicit disqualifiers.
- Every row names the SPEC rows it proves, and those rows name it back in `Verified by`.
- Work-specific outcomes only; generic gates stay out.
- Every TODO references the AC id(s) it fulfills.

## 8. Authority Boundaries

Bounds the discretion of whoever executes the plan:

- **Discretion** — what the executor decides alone: how-level mechanics.
- **Must-ask** — forbidden without user confirmation: direction changes (goal / approach / `## Spec` / `## Key decisions` / `## Non-goals`), scope expansion, destructive or externally visible operations.
- **Stop conditions** — situations that halt work and go back to a human.
- **Loop budget** — maximum remediation rounds for a fix loop. Default `3`; override only here.
- **Per-TODO lines** — only where the plan-wide answer above is genuinely wrong for that item. This is the cheapest thing a plan gives an efficient executor: what it lacks is not detail but a sense of where its own authority ends.

```markdown
## Authority Boundaries
- Discretion: ...
- Must-ask: ...
- Stop conditions: ...
- Loop budget: 3
- TODO 2: 토큰 버킷의 자료구조·리필 주기는 로컬 판단. 저장소를 프로세스 메모리 밖으로 옮기는 선택은 escalate.
```

Do not restate the plan-wide bullets per TODO. A section that lists every TODO has stopped being a boundary and become a second TODO list.

## 9. TODO checklist

The plan ends with `## TODOs`, a checkbox list of **outcomes**, not keystroke-level edits. Name what to achieve and where, with enough direction that the approach is clear, then let the implementer resolve the mechanics.

- Outcome-level (good): `- [ ] Add rate-limiting to the public API layer (token-bucket per API key)`
- Edit-level (avoid): `- [ ] In ratelimit.go create a TokenBucket struct with fields capacity, tokens, refillRate and a Take() method`

Each item carries trailing tags:

- `(AC-N)` — the acceptance criteria it fulfills. This is how an evaluator maps TODOs to the contract without the planning session's memory.
- `(mechanical)` or `(design-bearing)` — `mechanical` when the *how* follows from the codebase or the alternatives are cheap to reverse; `design-bearing` when two approaches both fit the plan and picking wrong is expensive to undo. **Be stingy with `design-bearing`**: it is the sole gate on `implement-dev`'s `architect` hatch, which has no call cap, so how sparingly it is applied *is* the budget control. If most TODOs carry it, either the plan is under-decided or the tagging is loose.
- `(→ research: {file-stem})` — when the TODO should read a linked research file first. This tag is the only TODO↔research mapping, so the executor reads research exactly once, for exactly the TODO that needs it.

```markdown
## TODOs
- [ ] Add rate-limiting to the public API layer (token-bucket per API key) (AC-1) (design-bearing) (→ research: rate-limit-capacity)
- [ ] Wire the limiter into the API entrypoints (AC-1, AC-2) (mechanical) (→ research: api-entrypoints)
- [ ] Update the docs page for rate limits (AC-3) (mechanical)
```

If an agent-generated plan already has its own task list, normalize it into this shape at the end of the body. The rest of its content stays where it was.

## 10. Skeleton

```markdown
---
Application: {Application}
JiraTicket: {Jira ticket number}
PlanType: single-step
Timestamp: {timestamp}
Title: {title}
---

# [Feature / Change Name]

<!-- Approval surface first. ## Spec is always present: -->
## Spec
| ID | Kind | Statement | Verified by |
| --- | --- | --- | --- |
| SPEC-1 | behavior | ... | AC-1 |

<!-- §6 anchors — required unless the plan is trivial: -->
<!-- ## Non-goals -->
<!-- ## Key decisions -->

## Acceptance Contract
| ID | Spec | Observable condition | Evidence |
| --- | --- | --- | --- |
| AC-1 | SPEC-1 | ... | ... |

<!-- §4 research links, when applicable -->

<!-- Free-form body. Agent-generated plans are copied verbatim. -->

## Authority Boundaries
- Discretion: ...
- Must-ask: ...
- Stop conditions: ...
- Loop budget: 3

## TODOs
- [ ] Task 1 (AC-1) (mechanical)
- [ ] Task 2 (AC-1, AC-2) (design-bearing) (→ research: relevant-file)
```
