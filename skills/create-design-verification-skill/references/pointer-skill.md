# Member pointer skill template

A member repository's `.agents/skills/verify-design-<system>/SKILL.md`. Replace every `<...>`; the generated file keeps no placeholder. The body stays in English.

~~~~markdown
---
name: verify-design-<system>
description: Check a proposed design or plan for <this repository>, part of <system>, against the system's confirmed architecture drivers, decisions, and runtime structure. Use when planning or designing a change here, before the design is approved.
---

# Verify a design against <system>'s architecture

This repository is one part of <system>: <its role in one line>. The system's design oracle lives in its owner repository, <owner remote>, at `.agents/skills/verify-design-<system>/`.

1. Find the owner checkout: run `$HOME/.agents/scripts/repo-config.sh get` here and read `design_owner_path`. When it is null, or the path does not hold the owner skill, ask the user for the path to a local checkout of <owner remote>, then record it with `$HOME/.agents/scripts/repo-config.sh set-design-owner <path>`.
2. Read `<design_owner_path>/.agents/skills/verify-design-<system>/SKILL.md` and follow it.
3. Add this repository's own drivers from [references/DRIVERS.md](references/DRIVERS.md), cited as `<repo>:QA-N`, to the items that check loads. They apply only to changes in this repository.
~~~~

Drop step 3 and the link when the repository has no drivers of its own.
