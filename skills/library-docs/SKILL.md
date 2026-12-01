---
name: library-docs
description: How to look up current documentation for an external library, framework, SDK, API, CLI tool, or cloud service through Context7 — the session's Context7 connector first, `npx ctx7` when none is connected. Read by name whenever an answer or a change depends on a dependency's API, configuration, or version.
disable-model-invocation: true
---

# Library Docs

Use this whenever an answer or a change depends on how something outside the repository behaves: API syntax, configuration and setup, a version migration, porting between libraries, platforms, or SQL dialects, or an error that comes from a library. Do it for well-known libraries too. The version the project uses may not be the one you remember, and that gap is exactly where a confident answer goes wrong.

Skip it for code that depends on no outside API and for general programming concepts.

## 1. Pin the version

Read the version the project actually uses before looking anything up: `go.mod`, `package.json` and its lockfile, or the project's equivalent. Docs for the wrong major version are worse than none. For a dependency the project does not have yet, use the latest stable release and say that you did.

## 2. Pick the route

1. **Connector.** When the session has Context7 tools (a library resolver and a docs query, with names such as `resolve-library-id` and `query-docs`), use them. This is how an official Context7 connector set up in Claude or ChatGPT shows up, and it needs no local install or login.
2. **CLI.** With no Context7 tools in the session, use `npx ctx7` as [references/ctx7-cli.md](references/ctx7-cli.md) describes.
3. **Neither works** (no tools, `npx` fails, the network is refused, the quota is spent): say so in your reply or return, then read the library's official documentation or its source in the module cache (`go doc`, `$(go env GOMODCACHE)`, `node_modules/<package>`). Never fall back to memory without saying so.

## 3. Query well

Both routes take the same two steps: resolve the library to an ID, then query that ID.

- **Resolve first**, unless the user gave an ID in `/org/project` form. Use the official name with its punctuation ("Next.js", not "nextjs").
- **Pick the match** by exact name, then description fit, snippet count, source reputation, and benchmark score. When nothing fits, try another name or phrasing.
- **Use the pinned version.** When the resolver lists it, query `/org/project/version` rather than the bare ID.
- **One concept per query**, phrased specifically ("server actions revalidatePath after a form post", not "caching"). Ask about two concepts together only when the question is how they interact.
- **At most three lookups per question.** Past that, the question needs narrowing, not more queries.
- **Nothing secret in a query**: no keys, tokens, passwords, or internal hostnames.

## 4. Use what came back

Answer or change the code from what the docs say. When the docs and the project's code disagree, check the version again before trusting either; a throwaway probe in a scratch directory settles real behavior. When the docs settle a decision in a plan or a change, name the library ID and version in the research file or the return, so a reviewer can read the same page.
