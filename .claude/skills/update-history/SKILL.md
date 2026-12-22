---
name: update-history
description: Update docs/HISTORY.md, the Korean narrative of how this harness has changed, with the turning points since it was last updated, and reweigh what is already written. Use whenever the user asks to update, refresh, catch up, or rewrite the harness history or changelog narrative ("히스토리 업데이트", "HISTORY.md 갱신", "변천사 정리", "최근 변화 역사에 반영"), even if they do not name the file.
---

# update-history

`docs/HISTORY.md` tells how the harness got to where it is. It is not a changelog. A reader six months from now should come away knowing the few decisions that shaped the harness, why each was made, and which ones were later reversed. Every update does two jobs: add what happened since the last update, and look again at what is already written, because a new event can make an old one matter more or less.

## 1. Find where the history stops

The file ends with a marker:

```
<!-- history-through: <full sha> (<YYYY-MM-DD>) -->
```

Everything after that commit on `main` is new. If the marker is missing (the first run), take the latest date the document mentions and treat commits after it as new; when a date sits on the boundary, check the commits of that day against what the document already says.

## 2. Read what happened

```bash
git log --first-parent main --reverse --format='%H %ad %s' --date=short <sha>..main
git log --first-parent main --reverse --format='--- %h %ad %s%n%b' --date=short <sha>..main
```

The commit bodies and merge (PR) bodies carry the reasons; this repository puts what is worth keeping there. For a commit that looks like a candidate turning point, read its diff to `AGENTS.md`, `README.md`, or `agents/AGENTS.md` before anything else: those diffs state the change in the harness's own words. Read code diffs only when the message and the docs leave the effect unclear. Tags (`git tag`) mark eras that were replaced wholesale.

Do not touch the `my-agent-toolset` era (sections before this repository's first commit) unless the user hands you new material on it; this repository has no evidence about it.

## 3. Decide what counts

An event earns a place when it changed how the harness works, not just what it contains. Ask of each candidate:

- Did it change the shape: what runs, who decides, how work moves between stages, how many platforms or variants are kept?
- Did it reverse or overturn an earlier decision? Reversals are the most valuable entries, because they show what was learned.
- Did it set a rule that later work followed (a principle, a tier, a contract)?
- Would the current harness be hard to understand without it?

What does not count on its own: a model pin moving, a doc sync, a rename, a bug fix, a single added skill that fits an existing pattern. A run of small commits pointing the same way can still count as one entry ("tier pins moved five times in two weeks; the tier definition itself changed once"). Name the trend, not each commit.

Most updates add one to three entries. Adding nothing is a valid result when nothing since the marker changed the shape; say so and only move the marker.

## 4. Reweigh what is already written

Read the whole document against the new events and the current `AGENTS.md`:

- **Claims about the present.** Lines like "지금은 세 개다" go stale. Check each against `AGENTS.md` and fix it.
- **Reversals.** When a new event reverses an old one (a platform removed then added back, a tier split then merged), the old entry should now point at the reversal, and the pair may belong in `반복된 주제`.
- **Promotion and demotion.** An entry that looked minor may now be the start of a direction (say, the first C&C skill once a design oracle is built on it); promote it. An entry whose effect was undone within days can shrink to a clause or merge into its reversal.
- **Eras.** If new events form a new phase, add a section and a row to `한눈에 보기`. If an open-ended section ("2026-12") has grown two distinct movements, split it. Section numbers and titles may change.
- **`반복된 주제`.** Rewrite it from the whole history each time. These are the patterns that hold across eras; drop one that no longer holds and add one the new events reveal.

Rewriting is expected, but every sentence must still be true to the git history. Never drop a fact just to shorten; drop it only when it no longer matters for understanding the harness.

## 5. Write

Match the voice already in the file:

- Korean, plain past tense (`~했다`), short declarative sentences.
- Each bullet opens with a bold sentence that states the decision, then one or two sentences of why or effect. Dates go in parentheses as `(MM-DD)` or `(MM-DD~DD)`.
- Skill, agent, file, and mode names stay in backticks in their original form.
- No sub-sub-bullets except for a short enumeration that is the point of the entry (like the tier list).
- Keep the intro line's commit counts current (`git rev-list --count main`).

If `$HOME/.agents/skills/unslop/SKILL.md` exists, read it and apply it to the sections you wrote or rewrote.

Finally, replace the marker at the end of the file with the current `main` tip: `git rev-parse main` and its date.

## 6. Report

Do not commit; the user decides. Reply in Korean with:

- **추가**: the new entries, one line each.
- **재작성**: each existing passage changed and the reason (stale claim, reversal, promotion, demotion, era split).
- **제외**: notable commits left out and why, briefly, so the user can disagree.
