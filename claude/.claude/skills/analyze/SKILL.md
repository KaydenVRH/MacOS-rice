---
name: analyze
description: Build a working model of a codebase or one subsystem before changing or reviewing it — entry points, data and control flow, threads/processes, state, invariants — and end with a ranked list of risk hypotheses. Use when asked to analyze, understand, map or explain code, or as step 1 of /hunt.
---

# analyze — understand before judging

Goal: a model of the code that is accurate enough to predict its behaviour,
plus a short list of places where that behaviour is most likely wrong.
Do not edit code in this skill.

## 1. Scope
- Target = what the user named (repo, directory, feature, symptom). If they
  gave a symptom ("freezes", "leaks", "slow"), the analysis is centred on the
  code paths that can produce that symptom.
- `git -C <repo> status -s && git log --oneline -10` — know what is
  uncommitted and what changed recently (recent changes are prime suspects).
- Read the project's CLAUDE.md / README for build, run and test commands.

## 2. Map (read, don't skim)
Read the files on the target path in full; for big repos, use Explore
only to *locate* code, then read it yourself. Write down:
- **Entry points & main loop**: what drives execution, what wakes it, how
  long it can block.
- **Concurrency**: every thread, child process, channel, lock, socket. For
  each: who produces, who consumes, what happens when one side is slow,
  dead, or restarted.
- **State**: the variables that decide behaviour (clocks, flags, queues,
  caches). For each: every writer, every reader, and when it is reset.
- **Invariants**: what the code assumes is always true ("pos is Some while
  playing", "queue drains faster than it fills"). Note where each
  assumption is established and where it could be broken.
- **External contracts**: CLI tools, protocols, APIs it relies on, and the
  behaviour it assumes from them. Mark each as *verified* or *assumed*.

## 3. Hypotheses
List candidate bugs as: `file:line — trigger → wrong outcome — confidence`.
Good hypotheses come from: a state reset in one place but read in another;
a value that is `None`/stale during a transition (seek, restart, resize,
reconnect); a blocking call on the main/UI thread; an ordering race between
two async sources; an external tool behaving differently than assumed.
Rank by (likelihood × user impact). Keep it to the top 3–7.

## 4. Output
- A compact model (bullets or a small diagram) and the ranked hypotheses.
- For anything marked *assumed* that a hypothesis depends on, name the
  quick experiment that would verify it (this feeds /test).
- If the analysis is large or will be reused, also save it to
  `<scratchpad>/analysis-<topic>.md` and give the full path.
