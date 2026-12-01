---
name: unslop
description: Cut AI tells from writing in English or Korean, such as commit bodies, PR and MR descriptions, plans, reports, and replies. Scan for the listed patterns, then rewrite with the meaning and tone intact. Use for /unslop or "unslop this", and whenever another harness skill says to write under the unslop rules.
disable-model-invocation: true
---

# Unslop

Edit text to remove AI patterns. Scan for the patterns below, then rewrite. Keep the meaning and match the intended tone and register; a 반말 reply stays 반말.

Rule ids are stable: other skills may cite them. A new rule takes the next id, and a removed rule leaves a gap.

**Scope.** Apply the rules to prose. Leave code, commands, identifiers, quoted output, and fixed formats alone: a commit title's `{prefix}: {title}` shape, a template's headings, a table's cells that hold values. A word a rule bans stays when it is the project's own name for a thing (this harness's "harness", a codebase's "surface" or "primitive" type).

## Any language

1. No trailing "-ing" phrases that add no fact ("highlighting...", "ensuring...").
2. No vague attributions ("experts believe"). Name the source or delete.
3. No AI vocabulary: additionally, crucial, delve, enhance, foster, landscape, pivotal, robust, seamless, showcase, testament, underscore, vibrant.
4. Say "is" or "has", not "serves as", "stands as", "boasts", "features".
5. No "not just X, but Y". State the point.
6. Don't force ideas into threes.
7. One name per thing. Repeat it.
8. No "from X to Y" unless X and Y sit on a real scale.
9. No em dashes, en dashes, or hyphens used as dashes, and no parentheses in their place. Use a period or a comma.
10. A colon goes before a list or an example, never mid-sentence as a connector.
11. Don't bold every proper noun or acronym.
12. No bold label and colon that restates its line ("**Performance:** Performance improved..."). A bold lead-in that ends in a period and adds new detail is fine.
13. Sentence case headings.
14. No decorative emojis.
15. Straight quotes.
16. No chatbot phrases ("I hope this helps!", "Let me know if...").
17. No praise or agreement openers. Respond directly.
18. Cut filler. "In order to" becomes "to". Delete "it is important to note that".
19. One hedge at most: "may".
20. No generic conclusions. State specific plans or facts.
21. No abstract metaphor nouns: substrate, wedge, vector, nexus, primitive, surface, scaffolding, paradigm, ratchet, north star, flywheel. Use the concrete word.
22. Say what it does, not how it feels. Name the mechanism or the number. Cut a sentence that could appear unchanged in another project's docs.
23. One idea per sentence. Split a sentence the reader has to reread.
24. Active voice. Name the actor unless it is unknown or doesn't matter.
25. Cut adverbs or use a stronger verb. Give the number.
26. Use the plain word: "use", not "utilize" or "leverage".
27. No metaphor, aphorism, personified code, or figurative verb where a literal phrase exists.
28. Write whole sentences with their articles and verbs. Spell out arrows and abbreviations in prose.
29. In Markdown, keep each paragraph or bullet on one line. No line breaks inserted only for readability.

## Korean

K1. No translated possession. "~을 가지고 있다" and "~을 갖는다" become "~이 있다".
K2. No double passive. "~되어지다" and "~지게 되다" become "~되다" or the active verb.
K3. Drop "~에 있어서", "~에 대해서", and "~에 관하여" where one particle does the job.
K4. Don't repeat "~를 통해". "A를 통해 B한다" becomes "A로 B한다" or "A해서 B한다".
K5. Cut empty modifiers: 다양한, 효과적인, 원활한, 체계적인, 핵심적인, 획기적인, 강력한, 유연한. When one stays, back it with a number or a fact.
K6. Undo nominalization. "검증을 수행한다" and "변경의 진행" become "검증한다" and "변경한다".
K7. No announcing sentences ("살펴보겠습니다", "알아보겠습니다", "다음과 같습니다"). Start with the content.
K8. No closing recap after "결론적으로", "요약하자면", or "정리하면" that repeats what came before.
K9. One guessing ending at most. When "~라고 할 수 있다", "~것으로 보인다", and "~할 수 있을 것이다" pile up, keep one or state it plainly.
K10. No generic necessity claims. "~하는 것이 중요하다" and "~가 필요하다" become who does what and why.
K11. One register throughout: 합니다체, 해요체, or 해체 (반말), whichever the text or the request already uses.
K12. Give the English term in parentheses once at most, then repeat the one Korean term chosen (rule 7).
