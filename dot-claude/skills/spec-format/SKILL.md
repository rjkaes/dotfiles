---
name: spec-format
description: Use when writing, revising or reviewing a spec, design doc or implementation plan, including plans produced from superlite or other skill templates. Gives the review-section order, the 100-line review budget and what goes in the implementation appendix.
---

# Spec and plan format

Review section first; implementer material in final `## Implementation appendix`. Review order:
1. BLUF: what and why, ≤3 sentences.
2. Context: current behavior as facts, each with `file:line`.
3. Decisions: "We will X because Y. Rejected Z because W." per locked-in choice.
4. Assumptions/open questions; unresolved: `[NEEDS CLARIFICATION: question]`.
5. Behavior change: existing callers, data, users; what stays.
6. Non-goals.
7. Risks + mitigation.
8. Checks: each goal with its observable test.
9. Plans only: one-line steps, change + check.

Review ≤~100 lines; over → propose split. Code only when it is the decision (signature, schema, migration). Appendix: paths, full code, exact commands, checkbox steps, skill banners; skill templates (superlite writing-plans) fill it, their Goal/Architecture feed the BLUF.
