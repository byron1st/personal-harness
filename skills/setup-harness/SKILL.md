---
name: setup-harness
description: Show or change the model and effort of every persona in one tier (T1 or T2) on one platform (Claude Code, Codex, Grok Build, OpenCode), then reinstall that platform. User-invoked only, by typing /setup-harness.
disable-model-invocation: true
---

# Setup Harness

Change which model and effort a tier runs on. A tier change touches persona files only (on OpenCode, the tier table `opencode/plugins/harness-tiers/tiers.json`): skills and session models stay as they are. Tier S (the `/plan-dev`, `/dev-mode`, and `/dev-loop` session) lives in no file the script touches: to move it, edit its row in the root `AGENTS.md` session table and in both READMEs' model tables. The persona files are the single source of truth for both a persona's tier (its `Tier: T1 ...` or `Tier: T2 ...` line) and its pin. The one copy is the "Models at a glance" table in `README.md` and `README.ko.md`, which step 3 keeps in step.

The script is `scripts/tier.sh` next to this file. It works on the harness checkout recorded in `$HOME/.agents/harness-source`; pass `--repo <path>` when that file is missing or points elsewhere.

## 1. Show the current pins

Run `bash <this skill folder>/scripts/tier.sh show` and present the result as one table per platform: agent, tier, model, effort.

## 2. Settle the change

Take the platform, the tier, the model, and the effort from the user's words. Ask only for what is missing, in one question. Write the model as each platform's own ID:

| Platform | File and fields | Model examples | Effort values |
| --- | --- | --- | --- |
| Claude Code | `agents/claude/*.md` frontmatter `model`, `effort` | `opus`, `sonnet`, or a full ID | `low` `medium` `high` `xhigh` `max` |
| Codex | `agents/codex/*.toml` `model`, `model_reasoning_effort` | `gpt-6.3-astra`, `gpt-6.2-sol` | `low` `medium` `high` `xhigh` `max` (never `ultra`) |
| Grok Build | `agents/grok/*.md` frontmatter `model`, `effort` | `grok-4.7`, `grok-4.7[fast=false]`, `claude-opus-5-5` | `low` `medium` `high` `xhigh` |
| OpenCode, as `opencode/<provider>` | the provider's row in `opencode/plugins/harness-tiers/tiers.json` | an ID `opencode models` lists, without the provider: `opus`, `gpt-6.3-astra`, `grok-4.7` | the variants OpenCode offers for that model |

When a name the user gives is not an ID the platform takes, say which ID you will use and why. When you cannot tell, ask; a wrong ID can make the host fall back to another model without an error.

## 3. Apply

Run `bash <this skill folder>/scripts/tier.sh set <platform> <T1|T2> <model> <effort>` once per platform and tier. The script refuses an unknown platform or tier, an effort the platform does not take, and Codex `ultra`. It rewrites only the two pin fields of the personas in that tier. On OpenCode, a tier has one pin per provider, so repeat it for each provider that moves, then run `node scripts/verify-opencode-tiers.mjs` in the checkout.

Update the matching cells of the "Models at a glance" table in `README.md` and `README.ko.md` (the "모델 한눈에 보기" table) to the new pins, and move its snapshot date to today.

Then reinstall each changed platform from the harness checkout: `scripts/apply-to.sh <platform> [...]` (`opencode` for any `opencode/<provider>`). Without it the installed personas keep the old pins.

## 4. Report

Show `tier.sh show` again, the `git diff --stat` of `agents/`, `opencode/`, and the READMEs, and the platforms reinstalled. Leave the change uncommitted in the harness checkout and say so; commit only when the user asks, with `commit-code`.
