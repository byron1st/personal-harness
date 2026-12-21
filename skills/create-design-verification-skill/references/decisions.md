# DECISIONS.md format

`DECISIONS.md` holds the architecture decisions: what was chosen, which drivers forced it, what was rejected, and what the code must keep true for the decision to hold. The `Invariants` lines are what a check holds a design to, and they move into a plan's `## Spec` as `invariant` rows. Headings and field names stay in English; the content is written in the project's language.

## IDs

`AD-N` for a confirmed decision, `AD?-N` for an unconfirmed one, so that a citation shows at a glance whether it is an oracle. IDs are never reused. A decision is never deleted: one that no longer holds gets `Status: superseded by AD-M`, and the new decision says what it replaces. The history is how erosion is traced later.

## Template

```markdown
# Decisions: <system>

## Confirmed

### AD-1 <the decision in one line>
- Drivers: <confirmed driver IDs, e.g. QA-1, CON-1>
- Decision: <what was chosen, in the components and connectors of runtime.cnc>
- Rejected: <each alternative, with the driver it fails>
- Invariants:
  - <a property a reader of the code can answer yes or no to>
  - <another>
- Evidence: <file:line, commit, or the user's answer>
- Status: active
- Confirmed: <YYYY-MM-DD>

## Unconfirmed

### AD?-1 <what the code looks like it decided>
- Looks like: <what the code shows>
- Possible drivers: <H-N or driver IDs>
- Evidence: <file:line>
- Question: <was this chosen on purpose, and why; with a recommended answer>
```

## Rules

- **`Drivers` cites confirmed drivers only.** A decision whose drivers are still unconfirmed stays unconfirmed.
- **Every confirmed decision has at least one invariant.** A decision nothing in the code can break is not a decision this check can use; ask the user what the code must keep.
- **Name structure in the views' words.** Components and connectors in `Decision` and `Invariants` use their names in `runtime.cnc`, and connectors their class and identifier from `inventory.json`, so a check can match them to a design.
