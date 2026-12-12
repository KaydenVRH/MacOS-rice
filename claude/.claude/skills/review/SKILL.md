---
name: review
description: Evidence-based bug review of a module, feature, or diff — every finding is traced through the code and confirmed (test, repro, or measured experiment) before it is reported. Use when asked to review code for bugs, audit a subsystem, or as step 2 of /hunt. For a quick diff-only pass the built-in /code-review also exists.
---

# review — findings that survive verification

Input: a target (diff, files, subsystem) and ideally hypotheses from
/analyze. If there's no analysis yet, do a brief one first (entry points,
threads, state) — reviewing code you can't model produces guesses.

## 1. Choose what to review
- Diff: `git diff` / `git diff main...` — review the change *and* the code
  it touches (callers, the state it mutates).
- Subsystem / symptom: walk the hypotheses from /analyze, plus a fresh pass
  over the lenses below.

## 2. Lenses (ask each, on each path)
- **Transitions**: start, stop, pause/resume, seek, restart, resize,
  reconnect, end-of-input, error. What does each piece of state hold in the
  instant *during* the transition? Is any reader confused by it?
- **Repetition**: the same action twice fast (key repeat, double click,
  retry). Does action #2 read state that action #1 has invalidated?
- **Time**: clocks that can stop, go backwards, or never start; timeouts that
  never fire; extrapolation across stalls; deadlines computed from stale
  values.
- **Blocking**: anything on the main/UI thread that can wait on I/O, a full
  pipe, a lock, or a dead peer.
- **Peers**: child process / thread / server exits, hangs, or restarts — is
  that noticed, and is everything that depended on it reset?
- **Boundaries**: empty, zero, max, first/last item, None vs 0.
- **Contracts**: does the external tool really behave as the code assumes?
  If unsure, it's a test, not a finding.

## 3. Verify every finding
For each candidate, do at least one:
- trace it concretely: the exact sequence of calls and the value of each
  relevant variable at each step;
- write a failing unit test that encodes the scenario (preferred — it
  becomes the regression test); hand off to /test for anything needing a
  real run or measurement.
Drop what you can't support. Label survivors CONFIRMED (reproduced/test
fails) or PLAUSIBLE (traced, not reproduced) — never present PLAUSIBLE as
fact.

## 4. Report
Ranked, most severe first. Per finding: `file:line`, one-line claim,
trigger → outcome, evidence (test name / log excerpt / trace), suggested
fix. No style nits unless asked. Don't fix in this skill unless the user
asked for fixes (that's /hunt's job or an explicit request).
