# DRIVERS.md format

`DRIVERS.md` holds the architecture drivers: the subset of design inputs that forces choices that are expensive to change. It follows the five parts of ADD 3.0: design purpose, primary functions, quality attribute scenarios, constraints, and architectural concerns. Headings and field names stay in English so an agent can find them; the content is written in the project's language.

## IDs

| Prefix | Kind |
| --- | --- |
| `QA-N` | Quality attribute scenario |
| `CON-N` | Constraint: a decision already made, not open to negotiation |
| `PF-N` | Primary function: business-critical, tangled with several quality attributes, or the base other functions build on |
| `CN-N` | Architectural concern: what no stakeholder states but the design must handle (logging, error handling, deployment, technical debt) |
| `H-N` | Unconfirmed hypothesis of any kind |

IDs are never reused. A system driver is cited by its bare ID (`QA-1`). A driver in a member repository's own `DRIVERS.md` is cited with the repository name (`api-gateway:QA-1`). The prefixes avoid `AC-N` and `SPEC-N`, which `plan-dev` uses.

## Template

```markdown
# Drivers: <system>

## Design purpose
<Brownfield or greenfield, production or proof of concept, and what the system is for, in two or three lines.>

## Confirmed

### QA-1 <short name>  `priority: H,H`
- Source: <who or what produces the stimulus>
- Stimulus: <the event, with its rate or size>
- Environment: <normal operation, peak, degraded, during deploy>
- Artifact: <the component, by its name in runtime.cnc>
- Response: <what the system does>
- Measure: <the number that makes the scenario checkable>
- Evidence: <file:line, config path, or the user's answer>
- Confirmed: <YYYY-MM-DD>

### CON-1 <the constraint as one statement>
- Source: <regulation, contract, platform, earlier decision>
- Evidence: <file:line or the user's answer>
- Confirmed: <YYYY-MM-DD>

### PF-1 <the function>
- Why it drives: <business core, the QA and CON it touches, what builds on it>
- Confirmed: <YYYY-MM-DD>

### CN-1 <the concern>
- Evidence: <file:line>
- Confirmed: <YYYY-MM-DD>

## Unconfirmed

### H-1 <what may be a driver>
- Draft: <the item in its confirmed format, unknown parts marked [ASSUMED]>
- Evidence: <file:line>
- Confidence: <high, medium, low>
- Question: <the question that would confirm or reject it, with a recommended answer>
```

## Rules

- **Only a dated `Confirmed:` line makes an item an oracle.** The date is the day the user answered.
- **`priority`** is (business importance, technical difficulty), each H, M, or L, from the utility tree. Only quality attribute scenarios carry it. `H,H` scenarios are read on every check; the rest are read when a design touches their artifact.
- **A scenario without a measure is not a driver.** "Must be fast" stays unconfirmed until the user gives the number.
- **`Artifact`** uses a component name from `runtime.cnc`, so a check can find the scenarios a design touches by name.
- **A confirmed item that the code no longer supports** gets a `Stale: <YYYY-MM-DD> <what changed>` line from `maintain-design-verification-skill` and stays confirmed until the user answers.
