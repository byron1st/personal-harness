---
name: principle-migrate-callers-then-delete-legacy-apis
description: "Apply when a new internal API replaces an old one while old callers still exist. Migrate every caller and delete the old API in the same change; no shims, no parallel old and new paths."
disable-model-invocation: true
---

# Migrate Callers, Then Delete Legacy APIs

When a new internal API replaces an old one, move every caller to the new API and delete the old one in the same change. Compatibility layers, deprecated aliases, and parallel old and new paths double what a reader must trace and invite the next agent to copy the old way.

- **Find every caller,** including strings, docs, configs, generated code, and tests. Renames miss usages there; search for them.
- **Update tests to assert the new contract,** and delete tests that only protected the old implementation (`principle-test-behavior-not-implementation`).
- **One step, all callers.** When the migration is too large for one step, split it by caller group, but each step still ends with no call through a shim.

When this applies: no external consumer depends on backward compatibility, and the project can absorb a coordinated breaking change. A published library, a public API, or a wire format with outside clients needs a versioned migration instead; that is a direction decision for the plan.
