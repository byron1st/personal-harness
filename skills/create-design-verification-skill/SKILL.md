---
name: create-design-verification-skill
description: Generate a system-level design verification skill (`verify-design-<system>`) that holds the system's confirmed architecture drivers, decisions, context view, and runtime C&C view, reconstructed from one or more repositories and confirmed by the user, and checks a proposed design against them. Use for /create-design-verification-skill, or when a brownfield system needs an oracle that keeps designs from eroding past decisions.
disable-model-invocation: true
---

# Create a design verification skill

Every task in this harness starts from a clean context, so the reasons behind earlier structural choices are lost and each new design is tuned to its own task. This skill gives a system a standing oracle: a project-local skill, `verify-design-<system>`, whose references hold the system's architecture drivers, its decisions, a context view, and a runtime C&C view, and whose body checks a proposed design against them. Write it for the next agent, not for a person: an agent reads it cold, in the middle of a plan or a design.

The harness relies on it. `plan-dev` and the `dev-mode` Design playbook hand a draft design to `architect` with this skill named, and its verdicts become plan invariants, direction stops, or structure changes for the user to confirm.

Only what the user confirmed is an oracle. A plausible driver that an agent inferred and nobody confirmed is worse than no driver, because it fixes erosion in place instead of preventing it. Inferred items are kept, marked unconfirmed, and never used as grounds for a verdict.

## Where it lives

The unit is the system, not the repository: drivers and views belong to the system, and per-repository copies would drift apart.

- **Owner repository:** one repository holds the skill at `.agents/skills/verify-design-<system>/`, with relative symlinks `.claude/skills/verify-design-<system>` and `.grok/skills/verify-design-<system>` pointing at `../../.agents/skills/verify-design-<system>`, as `create-verification-skill` does for `verify-<app>`. `<system>` is the system's name, not a repository's.
- **Member repositories:** every other repository of the system holds a pointer skill with the same name and the same two links. The pointer names the owner repository's remote and may carry drivers that apply only to that repository. Its local path to the owner checkout is machine-specific, so it is never committed: `$HOME/.agents/scripts/repo-config.sh set-design-owner <path>` records it in the member repository's local git config, and `repo-config.sh get` reports it as `design_owner_path`.
- A system of one repository has an owner and no members.

```
<owner>/.agents/skills/verify-design-<system>/
  SKILL.md            # the check, from references/verify-design-skill.md
  references/
    DRIVERS.md        # references/drivers.md
    DECISIONS.md      # references/decisions.md
    context.md        # C4 Context derived from inventory.json
    runtime.cnc       # drawn under cnc-view-authoring
    inventory.json    # the accepted cnc-view-reconstruction inventory
    repos.md          # member repositories: remote, role, last reconstructed commit

<member>/.agents/skills/verify-design-<system>/
  SKILL.md            # references/pointer-skill.md
  references/
    DRIVERS.md        # this repository's own drivers; absent when it has none
```

## 1. Settle the system

Ask the user, once, for the system's name, the owner repository, and the member repositories, with a recommendation from what the repositories show: the repository that holds the public entry points or the shared contracts is the usual owner. Every repository must be checked out locally; record each path. When a member already has a `verify-design-*` skill for another system, ask the user whether the repository belongs to both.

## 2. Reconstruct the runtime view

Read `$HOME/.agents/skills/cnc-view-reconstruction/SKILL.md` and run it over all the repositories at once, including both user reviews. Its purpose is the runtime interactions of the whole system. Ask it for the files: `inventory.json` and `runtime.cnc` go under the owner skill's `references/`. Do not split an API interface, whatever its form, into one port, connector, or inbound connector per operation; keep the grouping reconstruction accepted. Keep those operations in the interface port's `desc`.

Then derive `context.md` from the accepted inventory, without choosing its contents by hand, so the context view and the runtime view cannot disagree on the boundary. Write a Markdown file whose body is a title and one Mermaid `C4Context` fence. Draw a C4 system context diagram, not a C&C view: people and external software systems matter here, and ports, connectors, containers, and operation lists do not.

- the system is one `System`, named for the system, with no inner elements. Do not draw components that have a `repo`, or connectors whose both ends sit inside the system;
- each inbound connector gets one initiator. Use the role or identifier already in the inventory. Draw `System_Ext` when the evidence shows another software system, such as a webhook; otherwise draw `Person`;
- each `external` component with `kind: datastore` is `SystemDb_Ext`. Every other `external` component is `System_Ext`. Draw `SystemQueue_Ext` only when the inventory has an external component that is a queue. A broker recorded only as a connector prop is not a queue system;
- each relationship is one `Rel` from the initiator to the responder. The label names the interaction. Do not use a one-word label such as `Uses`. Do not set `techn`.

Do not draw `context.md` under `cnc-view-authoring`.

## 3. Collect evidence

Start one read-only helper agent per repository, with `Read $HOME/.agents/skills/dev-mode/worker.md before anything else.` as the first line of each brief. Each returns only a reduced list with `file:line` citations (`principle-guard-the-context-window`):

- **Constraints:** manifests and pinned versions, Dockerfiles, CI, cloud SDKs, licenses, and regulatory or compliance code.
- **Tactics:** retries, circuit breakers, idempotency keys, caches, queues, replicas, rate limits, timeouts, encryption boundaries.
- **Measure clues:** timeout values, SLO and alert rules, load tests, replica counts, autoscaling settings.
- **Reasons:** commit bodies, reverts, issue keys, and review discussions that explain a structural choice.

## 4. Draft hypotheses

Turn the evidence into drafts in the formats of [references/drivers.md](references/drivers.md) and [references/decisions.md](references/decisions.md): quality attribute scenarios, constraints, primary functions, architectural concerns, and decisions with the drivers behind them and the alternatives they rule out. Every draft starts unconfirmed (`H-N`, `AD?-N`). Fill a scenario's measure only with a number read from the code or the configuration (`principle-explain-the-number`); leave the rest marked `[ASSUMED]`. A tactic in the code is evidence, not proof: a retry does not make availability a driver.

## 5. Grill rounds

The code cannot tell what the business needs or whether a tactic was intended. Ask the user in rounds, in the round format of the `dev-mode` Design playbook (`$HOME/.agents/skills/dev-mode/playbooks/design.md`): number every question, put the recommended answer under it, and word it so "yes" accepts the recommendation. Ask, per draft: its business importance and technical difficulty (H, M, or L each), the response measure, whether it is intended or incidental, and for a decision the reason and the rejected alternatives. Ask also which drivers apply to one member repository only. A question that depends on another question still open in the round waits for the next round.

Promote an item to Confirmed only on the user's answer, and record the date of the answer. A scenario without a measure stays unconfirmed. A decision stays unconfirmed while any driver it cites is unconfirmed. A repository driver that contradicts a system driver goes back to the user as a question. What the user rejects is deleted, not kept as unconfirmed.

## 6. Generate the skills

Write the owner skill from [references/verify-design-skill.md](references/verify-design-skill.md), filling every placeholder from what steps 1 to 5 settled; leave none. Write `references/repos.md` with each member's remote, its role in one line, and the commit each repository was at when this run reconstructed it. Write a pointer skill from [references/pointer-skill.md](references/pointer-skill.md) in each member, with its `references/DRIVERS.md` when it has drivers of its own, and record the owner path in each member with `repo-config.sh set-design-owner`. Create the symlinks in every repository and check that `.gitignore` ignores none of the paths.

## 7. Prove the skill before handing it over

Run the generated check once, as `architect` would, on a real past change: the most recent merged change that added or altered a connector, or the most recent one that touched a component named in a confirmed decision. Read the design from its commit body and diff. The proof passes when the check produces verdicts that cite driver or decision IDs and the change's own lines, and finds no structure change that the inventory already holds. Fix the skill and rerun until it passes. A skill that was never run is a draft.

## 8. Commit and hand over

Commit in each repository with `commit-code` (`chore:` prefix), commit-only; open a PR or MR only when the request asked for one. In a work repository each commit needs that repository's Jira key.

**Reply:** the system, its owner and members, the counts of confirmed and unconfirmed items per kind, the (H, H) scenarios by name, the proof's verdicts, the commits, and a pointer to `maintain-design-verification-skill` for keeping the references honest as the code changes.
