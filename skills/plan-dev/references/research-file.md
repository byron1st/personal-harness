# Research file

A structured record of codebase investigation done during planning: what the **current** code does — execution paths, component relationships, surrounding constraints — so the plan can reference concrete findings instead of carrying raw investigation.

Drafted in memory during planning, written to the run directory in the persistence step. One planning task may produce several files when the scope needs more than one angle.

Every `file:line` reference must point at a location actually verified during investigation. Never from memory or assumption — a stale anchor sends a cold executor to the wrong place, which is worse than no anchor.

## 1. Type

One per file, recorded in frontmatter, shaping the body's focus:

- **Flow** — the runtime execution path of a feature, entry point to terminal boundary. Choose it when the change modifies behavior along a path: middleware, request processing, data transformation, a bug in a specific flow. Capture the entry point, each layer the data crosses, callers and callees at significant functions, and side effects triggered along the way.
- **Structure** — the static relationships between components. Choose it when the change affects how things connect: implementing an interface, refactoring module boundaries, breaking a dependency cycle, introducing an abstraction. Capture interface definitions, every implementation and where it is registered or injected, dependency direction, and the consumers of what is changing.

## 2. Name and storage

`research/{topic}.md` inside the plan's run directory, where `{topic}` is short kebab-case that makes the focus obvious — `auth-flow`, `module-dependencies`, `test-gaps`. Research belongs to its run: it is written for this plan's executors and deleted with the run directory. There is no repository-wide research store and no index.

## 3. Frontmatter

```yaml
---
Application: {Application}
ResearchType: Flow      # or: Structure
Description: One line on what this file captures, so an executor can tell whether its TODO needs it.
---
```

## 4. Body


Korean, apart from section titles. Structure is yours — the type determines the focus, not a template. Use `file:line` references throughout and lean on Mermaid diagrams wherever they clarify the picture.
