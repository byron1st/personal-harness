---
name: principle-type-system-discipline
description: "Apply when designing types, reviewing a function signature, or writing code in a statically typed language. Make the compiler reject impossible states, mixed-up primitives, and unhandled variants; parse external data at boundaries; derive types from authoritative schemas."
disable-model-invocation: true
---

# Type System Discipline

Make the compiler reject impossible states, mismatched primitives, and unhandled variants.

- **Give semantic primitives their own types.** When two arguments share a primitive type but mean different things (a user ID and a key ID, seconds and milliseconds), give each its own named type and validate once at creation. In Go, `type KeyID string` with a constructor; in TypeScript, a branded type.
- **External data is untyped until parsed.** JSON, RPC payloads, CLI arguments, config, environment variables, and database rows go through a parse function at the boundary that returns the typed model (`principle-boundary-discipline`).
- **Exhaust variants.** A sum type with an exhaustive switch (Go: a sealed interface plus the `exhaustive` linter; TypeScript: a discriminated union with a `never` check) so a new variant fails the build where it is not handled.
- **Derive types from authoritative schemas.** When a schema owns a shape (SQL migrations with sqlc, protobuf, OpenAPI, a Zod schema), generate or infer the type from it instead of hand-writing a parallel one.
