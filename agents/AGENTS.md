# Agent Placement

Per-agent `model` / `effort` pins for all three platforms, with the rationale for each. This file loads automatically when working with files under `agents/`; the tier *definitions* it builds on live in the root `AGENTS.md` `## Model Tier` section.

Claude keeps `model` and `effort` as two fields. **Codex** uses TOML `model` + `model_reasoning_effort` (+ `sandbox_mode` for read-only). **Grok Build** uses `model` + `effort` + `permission_mode` (plan = read-only edits blocked, read shell allowed); spawn may also pass `capability_mode: read-only`.

| Agent | Claude | Codex | Grok Build `model` / `effort` | Why this tier |
| --- | --- | --- | --- | --- |
| `architect` | `opus` / `high` | `gpt-6.1-sol` / `high` | `grok-4.7` / `high` (plan) | Architecture calls and expensive-to-reverse forks are irreversible and unverifiable; one read-only persona serves `plan-dev` and the loop's `needs-design-decision` |
| `security-reviewer` | `opus` / `medium` | `gpt-6.1-sol` / `medium` | `grok-4.7` / `high` (plan) | Missed authz bypass is unrecoverable |
| `reliability-reviewer` | `opus` / `medium` | `gpt-6.1-sol` / `medium` | `grok-4.7` / `high` (plan) | Counterfactual simulation is the first thing weaker models lose |
| `implementer` | **`opus` / `medium`** | **`gpt-6.1-sol` / `medium`** | `grok-4.7` / **`medium`** (default) | Long-context agentic role; T1 model at T2 effort. Also runs `fix-dev` briefs (one defect per instance) |
| `tester` | `sonnet` / `medium` | `gpt-6.1-sol` / `medium` | `grok-4.7` / `medium` | Unit and e2e gaps against a green suite; barred from production code; quality gate alongside `light`'s two T2 reviewers |
| `maintainability-reviewer` | `sonnet` / `medium` | `gpt-6.1-sol` / `medium` | `grok-4.7` / `medium` (plan) | Specified pattern matching |
| `senior-generalist-reviewer` | `sonnet` / `medium` | `gpt-6.1-sol` / `medium` | `grok-4.7` / `medium` (plan) | Calibrated catch-all, lowest miss cost |

**effort: do not buy the top of the scale.** The jump from a model's default effort to `max` is worth a couple of points across the board, so `xhigh` is reserved for decisions that cannot be revisited. Every T2 row sits at `medium` on every platform.

**The write-heavy T2 role runs the T1 model at T2 effort.** `implementer` (which also runs `fix-dev` briefs) is `opus` / `medium` on Claude, not `sonnet`: measured on this harness, Sonnet needed enough extra turns per task to hand back the 1.67x price gap and then some, and each of those turns re-read the plan and the repo slice. The tier is still T2 — the *effort* is what encodes that, and everything else in the T2 block stays on `sonnet` (`tester`, `maintainability-reviewer`, `senior-generalist-reviewer`), where the output is bounded and re-verified. Codex does not split T2 by model: every T2 role runs `gpt-6.1-sol` / `medium`, so effort alone distinguishes T1 from T2 there, as on Grok Build.

**Codex-specific:** never set `model_reasoning_effort = "ultra"` — it adds automatic task delegation that collides with this harness's own dispatch. **`gpt-6-luna` is unused**: its long-context cliff (MRCR 41.3%) hits reviewers and `tester` (diff plus surrounding code) and the `dev-loop` controller (LOOP + plan + stage returns). The controller session runs on Sol / high (root `AGENTS.md` Session operating rules), because the controller now triages findings itself. The shared default loop mode is **`light`**.

**One write persona for building and fixing.** `fixer` used to be a separate agent with exactly the `implementer` pins on every platform; the only difference was the procedure, and that lives in `fix-dev`. It is now an `implementer` instance with a `fix-dev` brief. Freshness comes from starting a new instance per defect, not from a separate agent type. The same reasoning merged `planner` and `plan-consultant` into `architect`: identical read-only T1 pins, two output contracts chosen by the brief.

**Grok Build-specific:** catalog in use is **`grok-4.7` only** (SuperGrok subscription quota). `grok-4.5` is unused. Effort menu is `low|medium|high|xhigh` (default `high`). T1 reviewers sit at `high`, one step below the `xhigh` slot reserved for plan-dev sessions, and every T2 role sits at `medium`, `tester` included, because the default loop mode `light` puts it next to the two T2 reviewers. Subagent nesting depth is **1** — the implementer must not start `architect`; it returns `needs-design-decision` and the loop starts the architect. No multi-model cascade and no `implementer-strict`. Default loop mode is **`light`**. Turn off Grok's `[compat.*]` scanners so pure Grok agent/hook paths win and skills load from `~/.agents/skills`. Global instructions install to **`~/.grok/rules/AGENTS.md`**.

## Keeping the variants in step

Claude is the source variant. A change to an agent lands in `agents/claude/` first, then goes to `agents/codex/` (Claude and Codex also sync back the other way) and to `agents/grok/` (one way). Translate only the format: the frontmatter or TOML fields described at the top of this file, Codex's `developer_instructions` string, and Grok's `permission_mode`. Keep the body, the `## Reporting contract` section of the four reviewers, the status vocabulary, and the section names identical. Hooks follow the same direction; each platform's config file is described in the root `AGENTS.md` Hooks section. Skills are shared and never translated.
