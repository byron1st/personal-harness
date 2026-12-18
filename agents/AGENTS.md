# Agent Placement

Which tier each persona sits in and why, and how each platform writes a pin. This file loads automatically when working with files under `agents/`; the tier *definitions* live in the root `AGENTS.md` `## Model Tier` section.

**The pins themselves are not written here.** Every persona in a tier runs the same model and effort on a given platform, and the persona files are the source of truth for which; the README's "Models at a glance" table is a copy that `/setup-harness` keeps in step. `/setup-harness` shows the current pins (`scripts/tier.sh show` in that skill) and moves a whole tier on one platform at once. Do not hand-edit one persona's pin: a tier that drifts apart inside one platform is the mistake this layout exists to prevent.

## Tiers

| Agent | Tier | Why this tier |
| --- | --- | --- |
| `architect` | T1 | Architecture calls and expensive-to-reverse forks are irreversible and unverifiable; one read-only persona serves `plan-dev`, the Design playbook's candidates, and the loop's `needs-design-decision` |
| `security-reliability-reviewer` | T1 | A missed authz bypass or a race that corrupts state is unrecoverable once shipped, and counterfactual simulation of attacks and partial failure is the first thing weaker models lose. Runs only in `full` |
| `implementer` | T2 | The plan is the spec and tests and review check the result, but the role reads plan, research, conventions, and code at once; also runs `fix-dev` briefs, one defect per instance |
| `tester` | T2 | Unit and e2e gaps against a green suite; barred from production code; quality gate next to `light`'s two T2 reviewers |
| `code-quality-reviewer` | T2 | Specified pattern matching against the surrounding code, the project rules, and known code smells |
| `spec-reviewer` | T2 | The plan's `## Spec` is the specification, and every finding quotes the plan line it rests on |

Each persona body carries the same reasoning on its `Tier:` line, which is also how `tier.sh` finds a persona's tier. The line names no model, so a pin change never makes it stale.

## Pin format per platform

| Platform | File | Pin fields | Read-only switch | Effort values `tier.sh` accepts |
| --- | --- | --- | --- | --- |
| Claude Code | `agents/claude/*.md` | frontmatter `model`, `effort` | `tools` list without write tools | `low` `medium` `high` `xhigh` `max` |
| Codex | `agents/codex/*.toml` | `model`, `model_reasoning_effort` | `sandbox_mode = "read-only"` | `low` `medium` `high` `xhigh` `max` |
| Grok Build | `agents/grok/*.md` | frontmatter `model`, `effort` | `permission_mode: plan` (edits blocked, read shell allowed); a spawn may also pass `capability_mode: read-only` | `low` `medium` `high` `xhigh` |
| Cursor CLI | `agents/cursor/*.md` | none: every persona runs as `inherit` | `permissionMode: readonly` (no edits, no state-changing shell) | not covered by `tier.sh` |

**Codex:** never `model_reasoning_effort = "ultra"`; it adds automatic task delegation that collides with this harness's own dispatch, and `tier.sh` refuses it.

**Grok Build:** subagent nesting depth is **1**, so the implementer must not start `architect`; it returns `needs-design-decision` and the loop starts the architect. A pin on a non-Grok model (a Claude model, for example) depends on the plan including it; when it does not, Grok Build falls back to a compatible model without an error. Turn off Grok's `[compat.*]` scanners so pure Grok agent and hook paths win and skills load from `~/.agents/skills`.

**Cursor CLI:** the personas install as the user-local plugin `~/.cursor/plugins/local/personal-harness/`, because the CLI does not read `~/.cursor/agents/`. Cursor parses plugin agents as strict YAML and drops a file that fails to parse without a message, so every `description` is double-quoted (the Claude source leaves some unquoted, with `: ` inside). The plugin loader reads `permissionMode: readonly`, not the `readonly: true` that project `.cursor/agents/` files use, and it replaces `model` with `inherit` and ignores `tools`. Cursor files therefore carry no `model` or `effort`; every persona runs on the session model. The `Tier:` line stays because the body is the Claude body unchanged.

**One persona per pin set.** A new procedure goes into a skill and reaches an existing persona through its brief; a new persona is justified only by a different tier or a different read/write switch. Review axes are the one exception: each reviewer is a separate persona because its lens lives in its system prompt, and a lens passed in a brief would be re-sent every round and blur with the others. Fixing is an `implementer` instance with a `fix-dev` brief, fresh per defect, and `architect`'s three jobs are chosen by the brief the same way.

## Keeping the variants in step

Claude is the source variant. A change to an agent lands in `agents/claude/` first, then goes to `agents/codex/` (Claude and Codex also sync back the other way) and to `agents/grok/` and `agents/cursor/` (one way). Translate only the format: the frontmatter or TOML fields described at the top of this file, Codex's `developer_instructions` string, Grok's `permission_mode`, and Cursor's `permissionMode` and quoted `description`. The Cursor body is the Claude body unchanged. Keep the body, the `## Reporting contract` section of the three reviewers, the status vocabulary, and the section names identical. Skills are shared and never translated.
