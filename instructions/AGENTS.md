# Global Instructions

## Key Principles

Two principles govern every change. Their full rules are skills; read them before a change that grows past a few lines or touches code you did not write.

- **Simplicity First.** Minimum code that solves the problem, nothing speculative, the smallest diff that does it. Ask: would a senior engineer call this overcomplicated? Full rules: `~/.agents/skills/principle-simplicity-first/SKILL.md`.
- **Surgical Changes.** Touch only what you must, match the existing style, and clean up only the orphans your own change made. Every changed line traces directly to the request. Full rules: `~/.agents/skills/principle-surgical-changes/SKILL.md`.

The other principles (`principle-prove-it-works`, `principle-fix-root-causes`, `principle-test-behavior-not-implementation`, and the rest under `~/.agents/skills/principle-*/`) load when their situation comes up; `dev-mode` names the ones each step needs.

## Common Development Rules

- Before an answer or a change depends on an external library, framework, SDK, API, CLI tool, or cloud service (API syntax, configuration, setup, a version migration, a library-specific error), read `~/.agents/skills/library-docs/SKILL.md` and look the docs up as it says: the session's Context7 connector first, `npx ctx7` when none is connected. Do this for well-known libraries too; the project's version may not be the one you remember.
- Always read `Makefile` or `package.json` to find useful commands for verifying the code, generating mocks/database models/swagger documentation, testing the code, building the application, or listing outdated direct dependencies.
- When writing Markdown documents, do not insert line breaks solely for readability; keep each paragraph or bullet as a single logical line unless the format requires line breaks.

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source. If it's listed but deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision.
<!-- CODEGRAPH_END -->
