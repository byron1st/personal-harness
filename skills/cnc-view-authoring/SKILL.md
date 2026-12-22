---
name: cnc-view-authoring
description: Write, edit, or review C&C (Component-and-Connector) diagrams in the C&C Diagram DSL (```cnc code blocks, .cnc files). Use when the user names the elements, or when creating, fixing, or explaining a cnc block or .cnc file. Keeps the DSL grammar strict; elements outside C&C semantics are drawn as asked and only noted.
---

# Authoring C&C diagrams (C&C Diagram DSL)

The core job is to **draw the diagram the user asked for, correct against the DSL definition**. Two things come on top of that:

- **When you choose the contents** (the user leaves it to you, as in "draw the order system"), pick elements that fit the meaning of a C&C view.
- **After drawing**, check the result once against C&C semantics and briefly note what deviates.

An element the user deliberately asks for is **drawn as asked** even when it does not fit C&C semantics (a code module, a person, a deployment node, a layer). Do not refuse it or quietly swap it for something else; add a one-line note instead. The DSL grammar, by contrast, is enforced by the parser and must always hold.

## 0. The DSL

The DSL lives in a Markdown ```` ```cnc ```` code block or in a `.cnc` file. In a code block, set the fence language to `cnc`; a file gets the `.cnc` extension. When editing an existing block or file, change only the DSL inside it and leave the surrounding document alone.

The full definition is in `references/dsl.md`. **Read it before writing or reviewing DSL.** Pay particular attention to:

- Section 2, Example: a complete example using types, composites, bind, inline connectors, and attach
- Section 4, Grammar (EBNF), and section 5, Constructs: what may appear where
- Section 6, scope rules: what attach, bind, and inline connectors may point at
- Section 7, ELK translation: how role direction decides the layout flow
- Section 8, diagnostic codes: what each error and warning means

Section 4 below gathers only the rules people get wrong most often. Where it and `references/dsl.md` disagree, `references/dsl.md` wins.

## 1. C&C view basics

A C&C view (Clements et al., *Documenting Software Architectures*) shows the elements that exist **while the system runs** and their **runtime interactions**.

| Concept | Meaning | DSL |
|---|---|---|
| Component | A runtime processing unit or data store: service, process, client app, DB, worker | `component` type/instance |
| Connector | An interaction mechanism: RPC, HTTP request-reply, pub/sub, queue, SQL access, in-proc call | `connector` type/instance, inline connector |
| Port / role | A component's interface / a place to take part in a connector | `port` / `role ... initiator·responder` |
| Attachment | A link between a port and a role | `attach`, inline connector |
| Binding | Delegation of a composite's outer port to an inner port | `bind` |

## 2. Defaults when you choose the contents

When the user has not said what to include, follow these defaults. They are judgment guides, not hard rules.

- **Pick runtime elements.** The test: "at run time, can you point at an instance of this element, and does it interact with other elements at run time?" So by default leave out:
  - Packages, classes, files, layers → elements of a module view
  - EC2, k8s clusters, VPCs, Docker images, repos → elements of an allocation view. Keep them as a prop if needed (`prop runtime_env = "EKS"`)
  - People → draw the client app they use instead (SPA, mobile app, CLI)
- **One connector type per mechanism** (HTTPS, gRPC, SQL, Event Bus, Call). Avoid generic types such as `uses` or `link`. Mark asynchronous ones with `styles { dash: dashed }` so they stand out in the picture.
- **Role direction follows "who starts the interaction"**, not the direction data flows. An app that only reads a DB is still the `initiator`. In pub/sub the publisher is the initiator. This direction sets ELK's left-to-right layout flow.
- **Keep siblings at the same granularity.** Put finer elements inside a composite and connect them with `bind`.
- **A port is an interface.** The operations of one API interface, whatever its form (HTTP, RPC, socket, or another), share one port and one connector. List those operations in that port's `desc`. Do not draw a port or a connector per path, method, message, or operation unless the user asks for that split.
- **Common judgment calls**
  - Message broker: a connector by default (`EventBus`, prop `broker`). Make it a component only when the broker itself is the concern.
  - DBs and API gateways are components. Load balancers and sidecars usually become a connector prop or are left out.
  - Replicas are one instance with `prop replicas = N`.
  - A shared bus is one connector instance with several ports attached.
- To reconstruct a C&C view from repository source, read `$HOME/.agents/skills/cnc-view-reconstruction/SKILL.md` and follow it.
- Do not over-split. Draw only as much as the view's purpose needs.

## 3. When the user wants elements outside C&C

If the user explicitly asks for one, draw it, in the most natural form the DSL allows.

| Request | How to draw it, for example |
|---|---|
| Person / actor | A `component Actor "actor"` type, or an untyped `component` instance |
| Deployment node, cluster, VPC | A composite of a component type such as `Node`/`Cluster`, with the services inside and `bind` to connect them |
| Layer | One composite per layer, or a component named for the layer joined by a connector such as `Call` |
| Code module / class | A component, with dependencies drawn as a connector type named as the user wants (e.g. `Uses`) |
| Generic link ("just an arrow") | An untyped inline connector `A.p -[r1]-> B.q` |

Note rules:

- Write one or two lines at the end of the output as a **"C&C semantics note"**, in the user's language. Do not explain each element at length.
- Example: `Note: Developer (a person) and EKS Cluster (a deployment node) belong to the context and deployment views, not a C&C view. Included as requested.`
- If the user already said they are including it knowingly, or you already gave the same note in this conversation, do not repeat it.
- Never stop work or ask back because of a note.

## 4. DSL rule summary (always holds)

- Type declarations (`component`/`connector`) only at top level (`E_NESTED_TYPE`).
- Components hold only `port`, connectors only `role`. A connector instance has no `bind` and no children (`E_ELEMENT_KIND`).
- Every role states `initiator`/`responder`, including roles an instance adds (`E_ROLE_DIR_MISSING`). When overriding a role, leaving out direction and multiplicity is the safe choice (`E_ROLE_OVERRIDE`).
- In an inline connector `A.p -[n : T]-> B.q`, the left side is the initiator and the right side the responder. `T` must have exactly one initiator role and one responder role (`E_INLINE_ARITY`/`E_INLINE_ROLES`). Three or more parties, or N:M relations, use a connector instance and `attach`.
- `attach` takes ports on the left (one or more) and a single role on the right. There is no syntax that joins two components directly.
- The targets of `attach`, inline connectors, and `bind` must be direct children of the current scope (`E_SCOPE`). Links across levels go only through an outer port and `bind`.
- Instances cannot have `styles`. An instance's props are written only as `prop k = v` (`E_PROP_DECL_IN_INSTANCE`). Values are quoted strings or numbers; there are no booleans.
- Identifiers are ASCII only. Non-ASCII display names go in the label (`OrderDB : Datastore "주문 DB"`). Reserved words (`component connector port role attach bind styles desc prop caption`) cannot be names.
- There are no layout hints. If the layout looks wrong, check role directions first.

## 5. Checks after drawing

**Grammar check (must pass)**: check against the rules in `references/dsl.md` and the diagnostic codes in its section 8. Every referenced port and role is declared, no name is duplicated, no multiplicity upper bound is exceeded, and every prop value matches its declared type and enum members. Fix anything that fails.

**Semantic check (note only)**: if any of these come up, record them in the note instead of fixing them. For elements the user intended, follow the note rules in section 3.

- Elements outside C&C (code structure, deployment nodes, people, layers)
- Generic connectors with no mechanism
- Role directions that seem to contradict "who starts the interaction"
- Siblings at mixed granularity
- Dangling ports, roles below their lower bound (`W_MULT_MIN`), isolated components

If these turn up in parts you chose yourself, fix them before reporting.

## 6. Output format

1. The whole DSL (code block, in the order types → instances → links)
2. Only if needed: one line on the assumed scope or a judgment call
3. Only if needed: a one- or two-line C&C semantics note

When reviewing existing DSL, fix grammar errors first and offer semantic deviations only as suggestions.
