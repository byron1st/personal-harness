# Owner skill template

The owner repository's `.agents/skills/verify-design-<system>/SKILL.md`. Replace every `<...>` with what the run settled; the generated file keeps no placeholder. The body stays in English.

~~~~markdown
---
name: verify-design-<system>
description: Check a proposed design or plan for <system> against its confirmed architecture drivers, decisions, and runtime structure. Use when planning or designing a change to <system> (<repositories>), before the design is approved.
---

# Verify a design against <system>'s architecture

<system> is <one line from the design purpose>. Its repositories are listed in [references/repos.md](references/repos.md). This skill holds the system's architecture oracle and checks one proposed design against it. The judge is a context that did not write the design (`principle-fresh-eyes-judge`): the caller hands the design to `architect` with this skill named.

## What is an oracle here

Only items under `## Confirmed`, with a `Confirmed:` date, in:

- [references/DRIVERS.md](references/DRIVERS.md): `QA-N`, `CON-N`, `PF-N`, `CN-N`;
- [references/DECISIONS.md](references/DECISIONS.md): active `AD-N` and their `Invariants`;
- the current repository's own `.agents/skills/verify-design-<system>/references/DRIVERS.md`, when it is a member repository with drivers of its own, cited as `<repo>:QA-N`;
- [references/inventory.json](references/inventory.json): the accepted connectors and components, keyed by `(class, identifier)` in the normal form of `cnc-view-reconstruction`.

[references/runtime.cnc](references/runtime.cnc) draws the inventory as a C&C view. [references/context.md](references/context.md) draws the same inventory as a Mermaid `C4Context` diagram. Items under `## Unconfirmed` (`H-N`, `AD?-N`) are hypotheses: mention them, never rest a verdict on them.

## Check

The input is one design: a Design playbook candidate, the design picked in a `DESIGN.md`, or a `PLAN.md` draft.

1. **Load.** Always read the confirmed `H,H` scenarios, every confirmed `CON`, and every active `AD`. In a member repository, add its own drivers.
2. **Extract the structure change.** List the components and connectors the design adds, removes, or changes. Write each connector as `(class, identifier)` in the normal form of `cnc-view-reconstruction` and look it up in `inventory.json`. A key the inventory lacks is a divergence; an inventory key the design removes is an absence. Adding or removing an operation on an existing API interface is not a divergence or an absence.
3. **Select.** Add the scenarios whose `Artifact` is a component the design touches, the decisions whose `Decision` or `Invariants` name a touched component or connector, and the primary functions the design changes.
4. **Judge.** For each selected item, decide whether the design keeps it, breaks it, or cannot be judged from what the design says.
5. **Report** in the format below and nothing else.

## Verdicts

| Verdict | Meaning | What the caller does |
| --- | --- | --- |
| `conflict` | The design breaks a confirmed driver or an active decision's invariant | A direction change: stop and ask the user to change the design or supersede the decision |
| `structure` | A divergence or absence against `inventory.json` | Show it to the user as a candidate. When the user accepts it, the same commit updates `inventory.json`, `runtime.cnc`, `context.md` when the boundary moved, and `DECISIONS.md` when a decision changes |
| `invariant` | A confirmed property the design touches and must keep | A `## Spec` row of kind `invariant` whose Statement starts with the ID, e.g. `[AD-1] key-service reaches no cache over the network`; `spec-reviewer` reviews against it |
| `note` | Touches an unconfirmed item, or the design says too little to judge | Context only. `maintain-design-verification-skill` can put the unconfirmed item to the user |

```markdown
## Design check: <system>

- conflict | <ID> | <the design line, quoted> | <how it breaks the item>
- structure | divergence or absence | <(class, identifier)> | <the design line, quoted>
- invariant | <ID> | <the Spec row statement to add>
- note | <ID or "unclear"> | <one line>

Read: <the IDs read>. Not judged: <the items the design says too little about, or "none">.
```

Every verdict cites an ID or a `(class, identifier)` key and the design's own line. An empty check is `- none` under the heading, with the `Read:` line still present.
~~~~
