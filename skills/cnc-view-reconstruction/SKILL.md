---
name: cnc-view-reconstruction
description: Reconstruct one connector-centered C&C (Component-and-Connector) view from repository source, finding connector candidates where the code calls third-party or standard libraries and deriving components from the connectors' ends. Use when the user asks to rebuild a C&C view by looking at one or more repositories, as in "look at these repos and reconstruct the C&C view".
---

# Reconstructing a C&C view from repository source

Build one C&C view of the runtime interactions among the repositories the user names. Two ideas drive the method.

1. **Connector candidates sit on the library boundary.** Code reaches another runtime element only through a library: the standard library (sockets, files, processes, shared memory) or a third-party library that wraps it (HTTP or gRPC frameworks, database drivers, message clients, cloud SDKs). The places where the repository's own code calls a library are therefore where every connector starts or ends. Sweep that boundary. Do not search only for libraries you already expect.
2. **Components follow from connectors.** Every runtime component takes part in some connector. Recover the connectors, and the components are their ends. Do not list components first and then look for links between them.

The analysis is static. Do not build, run, or instrument the system, and do not modify the repositories. What the source, its configuration, and its manifests cannot settle becomes an open question. Do not paste source files into the conversation.

## Terms

A **boundary call** is a call in the repository's own code whose callee belongs to a library outside the repository, standard library included. A call between the repository's own functions is not one, even when a framework wires it through dependency injection, annotations, or decorators. The framework call that registers the wiring is the boundary call, such as a route or handler registration.

A **connector candidate** is a boundary call that crosses its process: it talks to another process, a datastore, a file, shared memory, or an external service. It records:

- `repo`, `file`, `symbol` (the calling function in the repository), and `library` with the library function called. These are evidence. The library name never identifies the connector.
- `class`: `http`, `grpc`, `rpc`, `socket`, `messaging`, `sql`, `kv`, `file`, `shm`, `process`, `saas`, or `other`.
- `role`: `initiator` or `responder`, by who starts the interaction. A server that listens or registers a handler is the responder. A publisher is the initiator and a subscriber the responder.
- `local end`: the process that makes the call, named by the entry point that reaches it.
- `identifier`: the value that names the interaction on the other side, written in one normal form per class:

| Class | Identifier |
| --- | --- |
| `http` | `METHOD /path` with path parameters as `{name}`, plus host and port when known |
| `grpc`, `rpc` | `package.Service/Method` |
| `socket` | host and port |
| `messaging` | topic, queue, or subject name |
| `sql`, `kv` | database or keyspace name |
| `file` | path or glob |
| `shm` | segment or mapping name |
| `process` | the command spawned |
| `saas` | the service and the endpoint or SDK client |

- `resolution`: `literal` (written in the code), `config` (read from a config file, an environment default, or a deployment manifest, with its path), or `unresolved`.

A **connector** groups the candidates with the same class and identifier: the client calls and the handler of one HTTP route, the publishers and subscribers of one topic, the clients of one database. A message broker belongs to the connector, recorded as a prop. It is not a component.

A **component** is an end of a connector. Its `kind` is `process` (named by an entry point), or `datastore`, `file`, `shm`, or `external` (named by an identifier). It has a `repo` when it lives in one of the given repositories, and none otherwise. Ends with the same identifying value are one component.

Two kinds of element are marked for the context view. **Inbound** marks a connector where a given repository is the responder and no initiator is in the given repositories, such as a public API or a webhook. **External** marks a component with no `repo`.

## Procedure

1. Confirm the repository list and the purpose of the view. If the user named no repositories, ask the user. If the user named no purpose, the purpose is the runtime interactions among these repositories, and say so. The purpose may narrow the classes in scope, for example to network interactions only.
2. Sweep the boundary. Start one read-only helper agent per repository, or per language in a repository that has several, with `Read $HOME/.agents/skills/dev-mode/worker.md before anything else.` as the first line of each brief. Each helper uses the dependency manifest (`go.mod`, `package.json`, and the like) and the imports to find every library its code calls, and returns only a list grouped by library: library, the library functions called, a count, and a few `file:symbol` call sites (`principle-guard-the-context-window`).
3. Classify each library as connector-bearing or not. Logging, formatting, collections, and pure computation are not. When a library's name does not say what it does, read `library-docs` and check the version that repository pins. Keep one line per dismissed library so the sweep can be checked.
4. For each connector-bearing library, record its connector candidates. Resolve each identifier statically: the literal at the call site first, then constants, config files, environment defaults, and deployment manifests (compose, Kubernetes, Helm). A deployment manifest also tells which entry point runs as which process.
5. Group candidates into connectors and derive components from their ends. Merge ends that share an identifying value. Give each component a logical name from the code or the manifests, such as the service or binary name, and keep the identifier as its evidence. Mark inbound connectors and external components.
6. Ask the user what the code alone does not settle: an unresolved identifier that decides a pairing, whether two ends are one component, or whether an external element belongs in the view. Skip what the code already answers. Bundle the questions, and put a recommended answer on each one so that "yes" accepts the recommendation. If any question remains, do not draw. Wait for the answer.
7. Before drawing, read `$HOME/.agents/skills/cnc-view-authoring/SKILL.md` and `$HOME/.agents/skills/cnc-view-authoring/references/dsl.md`. Follow the drawing rules in those files. Do not restate role direction, dashed lines, brokers, or a shared bus. Do not copy the DSL grammar or its diagnostic codes.
8. Draw one view. The output is a short inventory (connectors, components, inbound, external), the coverage (repositories and languages swept, libraries dismissed, identifiers left unresolved), one cnc code block, and the assumptions that remain.

## Files

Write files only when the user asks, at the path the user gives. If the user gives no path, ask the user. A `.cnc` file holds the drawn view. The inventory file is JSON, so that later steps can read it without a model:

```json
{
  "purpose": "runtime interactions among these repositories",
  "repos": ["github.com/acme/api", "github.com/acme/worker"],
  "components": [
    { "id": "api", "kind": "process", "repo": "github.com/acme/api",
      "evidence": [{ "file": "cmd/api/main.go", "symbol": "main" }] },
    { "id": "orders-db", "kind": "datastore", "repo": null,
      "evidence": [{ "identifier": "orders", "resolution": "config", "source": "deploy/api.yaml" }] }
  ],
  "connectors": [
    { "id": "sql-orders", "class": "sql", "identifier": "orders", "props": {},
      "attachments": [
        { "component": "api", "role": "initiator",
          "evidence": [{ "repo": "github.com/acme/api", "file": "internal/store/db.go",
                         "symbol": "Open", "library": "github.com/jackc/pgx/v5", "call": "pgxpool.New" }] },
        { "component": "orders-db", "role": "responder", "evidence": [] }
      ] }
  ],
  "inbound": [],
  "external": ["orders-db"],
  "dismissed": [{ "repo": "github.com/acme/api", "library": "log/slog", "reason": "logging" }],
  "unresolved": [{ "repo": "github.com/acme/worker", "file": "internal/bus/sub.go", "symbol": "Run",
                   "class": "messaging", "question": "Which topic does WORKER_TOPIC name?",
                   "recommended": "orders.created, the only topic the api publishes" }]
}
```

Write identifiers in the normal form from the table above, so that two runs over the same code produce the same keys.
