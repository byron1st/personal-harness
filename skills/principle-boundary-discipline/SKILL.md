---
name: principle-boundary-discipline
description: "Apply when wiring validation, error handling, or framework adapters. Concentrate validation and error translation at system boundaries (CLI, config, network, external APIs, the database); trust internal types, and keep business logic in pure functions behind a thin shell."
disable-model-invocation: true
---

# Boundary Discipline

Validate, narrow types, and handle errors where data crosses a system boundary: CLI arguments, config files, environment variables, HTTP and RPC payloads, external APIs, database rows, message queues. Inside, trust the types: no re-validation and no redundant nil checks.

- **Parse at the boundary.** Turn raw data into domain types once, where it enters (`principle-type-system-discipline`). Keep transport and framework types (HTTP requests, ORM rows, generated protobuf structs) out of the domain's public surface.
- **Translate errors at the boundary.** Turn a third-party or driver error into this code's own error where it enters, and never leak a driver error through a domain API. The language rules skill (`go-best-practices`, `typescript-best-practices`) says how to wrap.
- **Business logic lives in pure functions** with no framework dependencies. The shell that calls them (handlers, CLI commands, consumers) is thin.

Two tests. Is this data crossing a boundary right now? If not, the validation is redundant. Can this be a pure function the shell just calls? If yes, extract it.
