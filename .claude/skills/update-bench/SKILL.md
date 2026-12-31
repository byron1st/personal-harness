---
name: update-bench
description: Refresh the CursorBench 4.1, Terminal-Bench 4.1, and FrontierCode 2.0 charts under docs/benchmarks from the official boards. Use only when the user runs /update-bench.
disable-model-invocation: true
---

# update-bench

Refresh the three official-board charts in `docs/benchmarks/`. Do not commit. Reply in Korean.

Pinned versions, even when a newer benchmark exists:

| Chart | File | Official source |
| --- | --- | --- |
| CursorBench 4.1 | `docs/benchmarks/CursorBench-4.1.html` | https://cursor.com/cursorbench |
| Terminal-Bench 4.1 | `docs/benchmarks/TerminalBench-4.1.html` | https://www.tbench.ai/ and the JSON below |
| FrontierCode 2.0 | `docs/benchmarks/FrontierCode-2.0.html` | https://cognition.com/frontiercode and https://cognition.com/data/frontier-code-2.0/data.json |

Use only those official boards. Independent reruns, vendor model cards, and predicted scores stay out.

## 1. Check for a newer benchmark version

Read each official page heading, changelog, or leaderboard title.

- CursorBench: a heading other than `CursorBench 4.1`.
- Terminal-Bench: a current release other than `4.1`, or a leaderboard name other than `4-1-0` presented as current.
- FrontierCode: a current suite other than `2.0`. Ignore unrelated version strings such as `SWE-2.1`.

If a newer version exists, tell the user in the report and still collect the pinned version. Do not rename the HTML files or switch the chart to the new suite. If the pinned source is gone, leave that chart unchanged and say so.

## 2. Collect official rows

Fetch each source live. If a fetch fails, leave that chart unchanged.

**CursorBench 4.1.** Parse the official table. Each row is model plus effort, score, cost per task, tokens per task, and steps per task. There is no public JSON API.

**Terminal-Bench 4.1.** Prefer the JSON:

```bash
curl -sS -X POST 'https://ofhuhcpkvzjlejydnvyd.supabase.co/functions/v1/leaderboard-read' \
  -H 'Content-Type: application/json' \
  -d '{"package":"terminal-bench/terminal-bench","name":"4-1-0"}'
```

Each row has `metadata.model_display.label`, `metadata.agent_display.label`, `metadata.reasoning_effort`, `metrics.accuracy`, `metrics.total_cost_usd`, `metrics.total_tokens`, and `n_trials` (330 on this board). Score is `accuracy` to one decimal. Cost per attempt is `total_cost_usd / n_trials`. Tokens per attempt is `total_tokens / n_trials`. If the JSON fails, read the same fields from https://www.tbench.ai/.

**FrontierCode 2.0.** Read the JSON. Use subset `main`. Score is `new_score * 100`. Cost is `cost`. Tokens are output `tokens`. Harness comes from the JSON `harness` map. Include every published effort for a selected model.

Round scores to one decimal, costs to two decimals, and token counts to integers.

## 3. Choose models

Vendors: OpenAI, Claude, Gemini, Grok, Muse.

Family lines:

| Vendor | Lines |
| --- | --- |
| OpenAI | Astra, Sol, Terra, Luna |
| Claude | Fable, Opus, Sonnet, Haiku |
| Gemini | Neon, Carbon, Helium |
| Grok | Grok, by version |
| Muse | Wonder, Ember, Spark |

On each board, keep the newest official model in a line and the immediately previous generation of that same line. Drop anything older. Example: Sol 6.3 arrives, keep Sol 6.2, drop Sol 6.1.

A previous generation with no official row on that board is omitted. Do not fill the slot with an older generation.

A model whose name is not in the table is a new line only when it is clearly a new series. If a vendor replaces a Gemini name, keep the replaced name as that line's previous generation only when the official changelog or vendor docs say so. Otherwise leave the current lines and name the new model in the report.

Exclude router models, Muse Spark Open, and any model with no official row. Include Muse Wonder Full only when the official board lists it.

When one model has several official agents, keep the vendor harness already used on these charts: Codex, Claude Code, Antigravity CLI, Grok Build, Muse Code. If only another agent exists, use that official row and name the harness in the report.

Display names match the current charts: drop a `Claude ` prefix, write `Gemini Neon` rather than `Gemini 4 Neon`, and write `Muse Wonder` rather than `Muse Wonder 1.0`.

A selected model that is absent from one board is omitted from that chart only.

## 4. Rewrite the charts

Change only what the new data requires:

- the `RAW` constant
- the source note under the chart, including any sentence that lists models missing from the official board
- the effort legend in `#note` when the plotted letters change
- `y1` when a plotted score is above the current ceiling; raise it to the next multiple of 10 above that score

Keep the rest of each HTML file: Korean labels, reversed X axis, log default, cost/token toggles, CursorBench steps toggle, vendor filters, and the all-toggle.

`RAW` line shapes:

```
CursorBench:    Name|E score cost tokens steps|E ...
Terminal-Bench: Name|E score cost tokens Agent|E ...
FrontierCode:   Name|E score cost output_tokens Harness|E ...
```

Effort letters: `N` none or minimal, `L` low, `M` medium, `H` high, `X` xhigh, `S` max. Keep the existing Minimal display mapping for Gemini Helium and Muse Spark.

Order lines as GPT Astra, Sol, Terra, Luna; Claude Fable, Opus, Sonnet, Haiku; Gemini Neon, Carbon, Helium; Grok; Muse Wonder, Ember, Spark. Within a line, newest first.

After editing, confirm every `RAW` number against the official source for that chart.

## 5. Report

Do not commit. Reply in Korean with:

- **버전**: each pinned board, and any newer version found
- **모델**: lines added, kept as previous generation, or dropped, per chart
- **빠진 행**: selected models with no official row
- **수치**: whether scores or costs changed for models that stayed
- **파일**: the HTML files edited, or that a chart was left unchanged
