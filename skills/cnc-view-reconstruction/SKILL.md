---
name: cnc-view-reconstruction
description: Reconstruct one connector-centered C&C (Component-and-Connector) view from repository source, finding connector candidates where the code calls third-party or standard libraries and deriving components from the connectors' ends. Use when the user asks to rebuild a C&C view by looking at one or more repositories, as in "look at these repos and reconstruct the C&C view".
---

# Reconstructing a C&C view from repository source

Build one C&C view of the runtime interactions among the repositories the user names. Two ideas drive the method.

1. **Connector candidates sit on the library boundary.** Code reaches another runtime element only through a library: the standard library (sockets, files, processes, shared memory) or a third-party library that wraps it (HTTP or gRPC frameworks, database drivers, message clients, cloud SDKs). The places where the repository's own code calls a library are therefore where every connector starts or ends. Sweep that boundary. Do not search only for libraries you already expect.
2. **Components follow from connectors.** Every runtime component takes part in some connector. Recover the connectors, and the components are their ends. Do not list components first and then look for links between them.

The analysis is static. Do not build, run, or instrument the system, and do not modify the repositories. What the source, its configuration, and its manifests cannot settle becomes an open question. Because nothing is run and the repositories are read together, the user reviews the result twice: the connectors first, then the components derived from them. Do not paste source files into the conversation.

## Terms

A **boundary call** is a call in the repository's own code whose callee belongs to a library outside the repository, standard library included. A call between the repository's own functions is not one, even when a framework wires it through dependency injection, annotations, or decorators. The framework call that registers the wiring is the boundary call, such as a route or handler registration.

A **connector candidate** is a boundary call that crosses its process: it talks to another process, a datastore, a file, shared memory, or an external service. It records:

- `repo`, `file`, `symbol` (the calling function in the repository), and `library` with the library function called. These are evidence. The library name never identifies the connector.
- `class`: `http`, `grpc`, `rpc`, `socket`, `messaging`, `sql`, `kv`, `file`, `shm`, `process`, `saas`, or `other`.
- `role`: `initiator` or `responder`, by who starts the interaction. A server that listens or registers a handler is the responder. A publisher is the initiator and a subscriber the responder.
- `local end`: the process that makes the call, named by the entry point that reaches it.
- `identifier`: the value that names the interface on the other side, written in one normal form per class. An operation of that interface is not the identifier.

| Class | Identifier |
| --- | --- |
| `http` | `host:port`. Host is lowercase. Fill in default port 80 for http and 443 for https. A bind of `0.0.0.0`, `::`, or `*` is `:port`. Add a scheme only when http and https actually split the same `host:port`. If host or port is unknown, leave the identifier `unresolved`; do not fall back to `METHOD /path`. |
| `grpc`, `rpc` | `package.Service`. If the service name is unknown, use the same `host:port` form as `socket`. |
| `socket` | `host:port`, with the same host, bind, and unresolved rules as `http`. Do not invent HTTP default ports. |
| `messaging` | topic, queue, or subject name |
| `sql`, `kv` | database or keyspace name |
| `file` | path or glob |
| `shm` | segment or mapping name |
| `process` | the command spawned |
| `saas` | the service and the SDK client or API base |

- `operation`: the call or handler on that interface, when the class has operations. HTTP is `METHOD /path` with path parameters as `{name}`. gRPC and RPC are `Method`. Socket is the message type, opcode, or command. SaaS is the endpoint or RPC operation called. `other` APIs use the operation name the protocol exposes. Classes with no operations omit it. `operation` is evidence, not a grouping key.
- `resolution`: `literal` (written in the code), `config` (read from a config file, an environment default, or a deployment manifest, with its path), or `unresolved`.

A **connector** groups the candidates with the same class and identifier: the client calls and the handlers of one API interface, the publishers and subscribers of one topic, the clients of one database. A server listening on `:8080` with twenty HTTP routes, RPC methods, or socket commands is one connector; each of those is `operation` evidence. When the server identifier is `:port` and the client host is that process's listen or deploy name (compose service, Kubernetes Service, localhost, bind host), group them as one connector. The connector identifier is then the client `host:port` when every paired client uses the same host; if the paired clients disagree on host, or pairing still does not settle, raise it at connector review. When no client host is known, keep `:port`. Apply that listen-and-deploy pairing to `http`, `grpc`, `rpc`, and `socket`. A message broker belongs to the connector, recorded as a prop. It is not a component.

A **component** is an end of a connector. Its `kind` is `process` (named by an entry point), or `datastore`, `file`, `shm`, or `external` (named by an identifier). It has a `repo` when it lives in one of the given repositories, and none otherwise. Ends with the same identifying value are one component.

Two kinds of element are marked for the context view. **Inbound** marks a connector where a given repository is the responder and no initiator is in the given repositories, such as a public API or a webhook. **External** marks a component with no `repo`.

## Procedure

1. Confirm the repository list and the purpose of the view. If the user named no repositories, ask the user. If the user named no purpose, the purpose is the runtime interactions among these repositories, and say so. The purpose may narrow the classes in scope, for example to network interactions only.
2. Sweep the boundary. Start one read-only helper agent per repository, or per language in a repository that has several, with `Read $HOME/.agents/skills/dev-mode/worker.md before anything else.` as the first line of each brief. Each helper uses the dependency manifest (`go.mod`, `package.json`, and the like) and the imports to find every library its code calls, and returns only a list grouped by library: library, the library functions called, a count, and a few `file:symbol` call sites (`principle-guard-the-context-window`).
3. Classify each library as connector-bearing or not. Logging, formatting, collections, and pure computation are not. When a library's name does not say what it does, read `library-docs` and check the version that repository pins. Keep one line per dismissed library so the sweep can be checked.
4. For each connector-bearing library, record its connector candidates, including `operation` when the class has operations. Resolve each identifier statically: the literal at the call site first, then constants, config files, environment defaults, and deployment manifests (compose, Kubernetes, Helm).
5. Group candidates with the same class and identifier into connectors, across all the repositories at once. Apply the listen-and-deploy pairing above. A connector's initiators and responders often sit in different repositories.
6. **Connector review.** Stop and show the user the connectors before deriving any component. The system was never run, so the user is the only check on what static reading got wrong. Show one line per connector: class, identifier, the initiating and responding `repo:symbol`, and the resolution. Under that line, list the connector's `operation` values. Below the connectors, list the dismissed libraries, the candidates left unpaired, and the open questions: an unresolved identifier, two identifiers that may name one interaction, or a candidate whose class is unclear. Put a recommended answer on each question so that "yes" accepts it. Wait for the answer. Apply every correction, then show the changed connectors again until the user accepts the list.
7. Derive components from the accepted connectors' ends. Merge ends that share an identifying value. A deployment manifest tells which entry point runs as which process. Give each component a logical name from the code or the manifests, such as the service or binary name, and keep the identifier as its evidence. Mark inbound connectors and external components.
8. **Component review.** Stop and show the user the components: one line each with name, kind, repository, and evidence, and the connectors it attaches to. Show the merges you made, the inbound connectors, and the external components. Ask what the code alone does not settle: whether two ends are one component, whether a component should be split or named differently, and whether an external element belongs in the view. Put a recommended answer on each question, wait for the answer, and repeat until the user accepts the list. Do not draw before both reviews are accepted.
9. Draw the view with the `cnc-view-authoring` skill: read `$HOME/.agents/skills/cnc-view-authoring/SKILL.md`, then its `references/dsl.md`, and follow them for everything about the diagram. This skill decides what is in the view; that skill decides how it is written. Draw each accepted connector as one port on each component end and one attachment. Write that connector's `operation` values into each of those ports' `desc`. Do not create a port or a connector per API operation, including an HTTP path, RPC method, or socket command. Do not restate authoring's rules here or in the output, and do not copy the DSL grammar or its diagnostic codes.
10. The output is a short inventory (connectors, components, inbound, external), the coverage (repositories and languages swept, libraries dismissed, identifiers left unresolved), the one cnc code block written under `cnc-view-authoring`, and the assumptions that remain.

## Files

Write files only when the user asks, at the path the user gives. If the user gives no path, ask the user. A `.cnc` file holds the view drawn under `cnc-view-authoring`.

The inventory file is JSON, so that later steps can read it without a model. Its top-level keys are:

- `purpose` and `repos`.
- `components`: `id`, `kind`, `repo` (`null` outside the given repositories), and `evidence` (entry point `file` and `symbol`, or the `identifier` with its `resolution` and source).
- `connectors`: `id`, `class`, `identifier`, `props`, and `attachments`, each with `component`, `role`, and the candidates that are its evidence (`repo`, `file`, `symbol`, `library`, `call`, and `operation` when the class has operations).
- `inbound` (connector ids) and `external` (component ids).
- `dismissed`: `repo`, `library`, and `reason`.
- `unresolved`: `repo`, `file`, `symbol`, `class`, `question`, and `recommended`.

Write identifiers in the normal form from the table above, so that two runs over the same code produce the same keys.
