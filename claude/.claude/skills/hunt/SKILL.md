---
name: hunt
description: Full bug-hunt pipeline — /analyze the code around a symptom, /review the hypotheses, /test to reproduce (red), fix, then verify (green) and report. Use when the user describes a bug or symptom to track down ("it freezes when…", "find the bug in…"), or asks for the whole analyze-review-test workflow.
---

# hunt — analyze → review → test → fix → verify

Run the stages in order, following each skill's file in ~/.claude/skills/.
Keep the user posted with one line per stage.

1. **Analyze** (`analyze/SKILL.md`), centred on the symptom. Output:
   model + ranked hypotheses + the experiments that would settle the
   assumptions they rest on.
2. **Probe** cheap assumptions first (`test/SKILL.md` §3 probes): a 30-second
   experiment that kills a hypothesis is worth more than an hour of reading.
3. **Review** (`review/SKILL.md`) the surviving hypotheses: trace each
   concretely; keep CONFIRMED / PLAUSIBLE labels honest.
4. **Reproduce** the top finding with a failing test (`test/SKILL.md` §2),
   or a runtime repro when it's timing/I/O-bound (§3).
5. **Fix** — smallest change that removes the cause, not the symptom. Note
   any second bug found on the way; fix it only if it's in the same
   mechanism, otherwise report it.
6. **Verify** — repro green, full suite green, runtime evidence if
   applicable. Then follow the repo's usual commit/push policy (memory).
7. **Report**: the bug in one sentence (trigger → effect), root cause with
   `file:line`, the fix, the evidence, and anything left open.
