---
name: cnc-view-reconstruction
description: Reconstruct one connector-centered C&C (Component-and-Connector) view from repository source. Use when the user asks to rebuild a C&C view by looking at one or more repositories, as in "look at these repos and reconstruct the C&C view".
---

# Reconstructing a C&C view from repository source

Build one C&C view of the runtime interactions among the repositories the user names. A component is a process or a datastore. It may sit outside those repositories. A repository or a package is not a component. A function call inside one process is not a sighting.

A sighting is an import or a call, in a library or the standard library, that uses an interaction mechanism. The library name is evidence. It is not the pairing key. Do not modify the repositories. Do not paste source files into the conversation. Keep the inventory in the conversation. Do not write the inventory to a file.

## Inventory

Fill the inventory before drawing.

A component candidate has an `id`, a `repo`, a `kind`, and entry evidence. `repo` may be absent. Absence means the component is outside the given repositories. `kind` is `process` or `datastore`. Entry evidence is a path and a symbol. When the component is outside the given repositories, the evidence is the sighting that named it. A deployment manifest shows that a process exists. Do not draw clusters or nodes.

A connector sighting has a `repo`, a component candidate, a mechanism, a role, a pairing key, a library, a symbol, and a file. The mechanism is `http`, `grpc`, `pubsub`, `queue`, `sql`, or `other`. The role is `initiator` or `responder`. The pairing key is the identifier both sides share. For HTTP the pairing key is the method and the path. For gRPC it is the service and the method. For pub/sub and a queue it is the topic or queue name. For SQL it is the database name. The library name is not the pairing key.

An attachment joins one initiator component to one responder component. It has a mechanism and the sightings that are its evidence.

An open question records what the code did not settle, and a recommended answer.

## Procedure

1. Confirm the repository list and the purpose of the view. If the user named no repositories, ask the user. If the user named no purpose, the purpose is the runtime interactions among these repositories, and say so.
2. In each repository, find component candidates from entry points. Find sightings from imports and calls of libraries and the standard library that implement an interaction mechanism. When a library name does not say which mechanism it is, read `library-docs` and check the version that repository pins.
3. Group sightings that share a mechanism and a pairing key into one connector. Add one attachment for each initiator component on that key. When that key has no responder sighting in the given repositories, the responder is a component with no `repo`. Its `kind` is `datastore` for SQL and `process` otherwise. Say in the output that this responder is outside the given repositories. If it is unclear whether that responder belongs in the view, record an open question. Do not ask yet.
4. Ask the user when the code alone does not settle the mechanism, the component boundary, or the pairing key. Skip what the code already answers. Bundle the remaining questions, and put a recommended answer on each one so that "yes" accepts the recommendation. If any question remains, do not draw. Wait for the answer.
5. Before drawing, read `$HOME/.agents/skills/cnc-view-authoring/SKILL.md` and `$HOME/.agents/skills/cnc-view-authoring/references/dsl.md`. Follow the drawing rules in those files. Do not restate role direction, dashed lines, or a shared bus. Do not copy the DSL grammar or its diagnostic codes.
6. Draw one view. The output is a short inventory, one cnc code block, and the assumptions that remain. Write a `.cnc` file only when the user asks for one, and ask the user for the path first.
