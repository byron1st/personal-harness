---
name: create-verification-skill
description: Generate a project-local verification skill (`verify-<app>`) that launches the repository's app, drives it the way a user does, and captures evidence, for any language, framework, or platform. Installs it so Claude Code, Codex, Cursor, and Grok Build all load it. Use for /create-verification-skill, "make a verify skill for this repo", or when a project has no scripted way to prove UI, CLI, or service behavior.
disable-model-invocation: true
---

# Create a verification skill

A project needs a scripted way to drive the real app and prove behavior: launch it, exercise a feature the way a user would, and capture evidence. This skill generates that as a project-local skill tailored to the repository. Write it for the next agent, not for a person: an agent will read it cold, mid-task, without having seen the app.

The harness relies on it. `hwi-mode`'s Prove it works principle, the Feature playbook's own check, and the Bug fix playbook's repro and verify steps all drive a user surface through this skill when the repository has one.

## Where it lives

The skill is part of the repository and travels with it, so it is the one generated file that belongs in the working tree.

- **Source:** `.agents/skills/verify-<app>/`. Codex and Cursor load project skills from there.
- **Links:** `.claude/skills/verify-<app>` and `.grok/skills/verify-<app>`, each a relative symlink to `../../.agents/skills/verify-<app>`, because Claude Code and Grok Build read their own project directories. Never copy the skill into them; two copies drift.
- **Evidence** never goes into the working tree. The caller names the evidence directory; with none named, the default is `$(git rev-parse --absolute-git-dir)/verify/<app>/<UTC timestamp>/`. A `hwi-mode` run passes `<run directory>/evidence/`.

`<app>` is the repository's name, or the primary surface's name when the repository has several apps.

## 1. Interview the repository, not the user

Answer these from the codebase. Ask the user only what no file or run can show, and ask it once.

- **Surface:** what a user actually touches: a web UI, a CLI or TUI, a desktop or mobile app, an API, a library. Pick the primary one and note the rest.
- **Run:** how the app starts locally. Start from `$HOME/.agents/scripts/detect-commands.sh` (Makefile targets and `package.json` scripts), then the README quickstart. Note ports, environment variables, seed data, and auth.
- **Drive:** how an agent can act on it from a script. Existing harnesses come first: Playwright or Cypress specs, expect scripts, PTY helpers, endpoints `curl` can reach, a debug port. Only then pick a generic recipe: a browser over CDP for web and Electron, a tmux or PTY session for CLI and TUI, plain HTTP for services.
- **Observe:** what evidence a run can capture: screenshots, accessibility snapshots, terminal transcripts, response bodies, logs, exit codes, database rows.
- **Isolate:** whether two instances can run side by side (ports, data directories, profiles, git worktrees). When they cannot, the generated skill says so and refuses to drive an instance it did not start; refusing beats corrupting the user's session.

When the checkout does not build or start as it is, fix that first or report it precisely before generating; a skill written against a broken base teaches wrong steps. When an unrelated missing asset blocks startup (a static directory the API never serves, a sample config), the generated skill may create it, marked as verification scaffolding, and remove it in cleanup.

## 2. Generate the skill

Write `.agents/skills/verify-<app>/SKILL.md` with frontmatter holding only `name: verify-<app>` and a `description` that names the app, the surface, and when to reach for it; without frontmatter the skill never registers. Write the body in English, with these sections, each grounded in what the interview found. Leave no placeholders.

- **Launch:** the exact command that starts the app for verification, and how to tell it is ready (a log line, a prompt, a health response). Launch reaches a usable state from an empty data directory, migrations and seed data included. Ready means usable, not that a process answers: a database health check can pass while its init scripts still run. For a short-lived CLI or TUI there is no server to keep alive: launch builds the binary or installs dependencies once, then each drive starts in its own isolated PTY or tmux session.
- **Doctor:** one read-only check that answers "is this instance worth driving?": process up, the expected build or revision, the port owned by this run, auth valid. An agent runs it first, and again whenever anything looks off.
- **Drive:** the recipe with real selectors and commands from this repository, not examples. Prefer stable handles (ARIA roles and names, data attributes, prompt strings, route paths) over coordinates and tab order.
- **Evidence:** what a proof captures and where it goes (the evidence directory above). State the proof standards: drive the real user path, not internal setters or test-only endpoints; capture the action and the resulting state, not only the final screen; check side effects (files written, rows inserted, messages sent) next to what is visible; use mocks only where a production boundary already isolates the external system. When the safe path is a dry run or a test mode, observe what it actually skips (files, network, git refs) instead of trusting its name.
- **Cleanup:** how to tear down what the run created. Kill what you started, never by process name. Cleanup removes instances and scratch state and keeps the evidence.
- **Helpers:** every script the skill ships sits in its `scripts/` folder, is executable, and has its invocation shown in the body. A helper the reader has to reverse-engineer is not a helper.

Then create the two symlinks from "Where it lives". Check that `.gitignore` ignores none of the three paths; `setup-initial-repo` never ignores `.agents/skills`, and the links need the same.

## 3. Seed the feature map

Create `.agents/skills/verify-<app>/features/README.md` and one file per user-facing feature you can identify. Start with the top three to five, found from routes, commands, menus, or docs. Follow the shape in [references/feature-map-example/](references/feature-map-example/): a README index with baseline preconditions, driving conventions, and proof rules, then one file per feature.

Each feature file answers, from the user's point of view, what the feature is, how to reach it, how to drive it, and what observable end state proves it works. It uses exactly four H2 sections in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with <harness>`, and `Gotchas`. When the seed data lacks a precondition a journey needs, the journey reports a failure and the reason goes into that feature's `Gotchas`; never weaken the journey to make it pass. The map is the repository's maintained source for verification: a proof that drives one convenient entry point is incomplete when the map lists others.

## 4. Prove the generated skill before handing it over

Run its own instructions end to end once, as a fresh agent would: launch, doctor, drive one mapped feature, capture evidence, clean up. One feature is enough; the map exists so later runs cover the rest. After cleanup, confirm the evidence still exists at its named location; a cleanup that eats the proof fails this step. Fix what fails, and run the generated cleanup after every failed attempt too, so broken attempts do not strand processes and ports. A generated skill that was never executed is a draft.

When you proved it in a stand-in for the real target (a container instead of a fresh VM, a local stack instead of a remote one), list every setup step the stand-in did that the target will not. Those steps stay unverified until a run on the real target covers them.

## 5. Commit and hand over

Commit the skill and its links with `commit-code` (`chore:` prefix), commit-only. In a work repository the commit needs the branch's Jira key like any other.

**Reply:** the surface and harness you chose and why, the feature map's entries, the end-to-end proof with its evidence path, anything left unverified, and a pointer to the `maintain-verification-skill` skill for keeping the map honest as the app changes.
