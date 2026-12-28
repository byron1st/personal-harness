### Reconcile

**You own the comparison. The user owns which side is right.** Use this when the request asks whether documents and code, or two sets of documents, still agree ("정합성 확인해줘", "설계랑 코드가 맞아?", "drift 있는지 봐줘"), or asks to bring them back in line. Neither side wins by default: a mismatch may be a stale document, wrong code, or a design that is not built yet, and only the user can tell some of these apart. Until the user gives a verdict on an item, nothing changes for it.

1. **Fix the scope and the sides.** Name the two sides, one of `document ↔ document` or `document ↔ code`, and the flows or components in scope. Report only that comparison: a code mismatch found while comparing two documents gets one line at the end, not a row. When the request needs both, settle `document ↔ document` first, because code can only be held to documents that agree with each other. Read what the user said about standing (which set is the oracle, what is not built yet) in the request and in the project's agent instruction file. When the repository has a design verification skill (`.agents/skills/verify-design-*/`), its confirmed items outrank both sides.
2. **Compare by fact, not by file.** Split the scope by flow and give each part to a helper agent in parallel (`principle-guard-the-context-window`). Each returns pairs: the fact, what each side says, and `file:line` on both, figures included (SVG, Mermaid, `.cnc`, tables). Then open both locations of every pair yourself and drop what does not hold. A difference in wording or level of detail that would lead nobody to different code is not a mismatch.
3. **Classify each item and recommend a verdict.** One item per fact, however many places repeat it.

   | Verdict | When |
   | --- | --- |
   | `fix document` | The code is right and the document is stale or wrong |
   | `fix code` | The document states the intended design and the code departs from it |
   | `fix both` | Neither covers the case; say what is missing on each side |
   | `clarify` | Both agree in substance, but the document can be read another way |
   | `not built yet` | The document describes design the code has not reached. Not a mismatch: list it apart and leave the document alone |

   Base the recommendation on evidence: which side changed last and why (`git log`, `git blame`, the MR), what the tests pin, and what breaks if the other side wins. When the evidence does not decide it, say so and still recommend one. An item that contradicts a confirmed design item is a direction change; name the ID.
4. **Stop for the verdicts.** Write the items to `RECONCILE.md` in a new run directory (the `plan-dev` layout), then show them as one round in the format of [design.md](design.md), so "yes" accepts every recommendation. Each item says, in terms of the actors involved, what each side does, where (`file:line` on both), what the difference causes, and the recommended verdict with its reason. When the user wants to go one at a time, explain one item, apply its verdict, and then open the next. Skip this stop only for items the request already ruled on ("코드 기준으로 문서를 고쳐줘"); an item where that ruling looks wrong is still asked. This stop holds even under "멈추지 마".
5. **Apply only the accepted verdicts.** Record each answer in `RECONCILE.md`, and on the default branch create a branch first.
   - `fix document` and `clarify`: edit in this session, under the document rules below.
   - `fix code`: hand the item to Bug fix, or to Feature when it needs new design, with the document passage as the expected behavior. One run may carry several items that share a cause.
   - `fix both`: settle and write the document first, then hand the code over the same way.
6. **Check with fresh eyes** (`principle-fresh-eyes-judge`). Start a helper that did not make the edits. Its brief holds the accepted items and both sides' paths, and asks whether each fact now reads the same everywhere it appears, and whether the edit changed or dropped anything no verdict covered. Render every figure you touched and check the links and anchors in the edited files. Fix what it finds inside the accepted items; a new mismatch goes in the reply as a new item, not into this change. Document edits need no `tester` and no reviewers.
7. **Commit** the document edits with `commit-code`, commit-only, apart from any code fix, with one line per item and its verdict in the body. Delete the run directory once every accepted item has landed.

**Document rules.** They hold whenever a run edits a design document, in this playbook or another.

- **A design document states the decided design, in the present tense.** It is what the next implementation is held to, so candidate names ("option A"), status notes ("adopted", "before implementation"), and the story of the change stay out. They belong in the commit body. Decision records (ADRs, a design verification skill's `DECISIONS.md`) keep their own format, status lines included.
- **Change only what the verdict covers.** Never rewrite the rest of a section, and never delete design that is not built yet because the code lacks it.
- **Change a fact everywhere at once.** Search for each place that states it, figures and indexes included, and edit them in the same change. A figure you cannot edit is named in the reply.
- **Keep one legend in a figure**: the same kind of element looks the same everywhere, and an example is labelled as an example.

**Reply:** at the verdict stop, the scope and sides, the items as a round, what is not built yet, and the run directory path. At the end, each item with its verdict and what changed, the fresh check's result, code items handed over and where they stand, the commits, and **Decisions made for you**.
