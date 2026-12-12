---
name: test
description: Build and run a project's tests, write targeted tests that reproduce a suspected bug (red before green), and drive the real program headlessly with logs/instrumentation to confirm runtime behaviour. Use when asked to test, reproduce, verify a fix, or as step 3 of /hunt.
---

# test — prove it, don't assume it

## 1. Baseline
- Find the commands: project CLAUDE.md (a `## Testing` section wins), then
  README, then the stack: `cargo build && cargo test`, `go test ./...`,
  `npm test`, `pytest`, `swift test`, `xcodebuild test`…
- Run build + full test suite first. Record the result. A red baseline is
  reported as such, not silently worked around.

## 2. Reproduce with a unit test (preferred)
- Encode the suspected bug as the smallest test that exercises the real
  code path. Construct structs directly / inject fakes for external peers
  (processes, sockets, clocks) rather than mocking the logic under test.
- If the code can't be tested without a real peer, a small seam (a
  constructor for tests, a trait, a function split out of a method) is OK
  — keep it minimal and behaviour-preserving.
- Run it and **see it fail for the predicted reason** before fixing. A test
  that passes on the buggy code proves nothing.

## 3. Reproduce at runtime (when the bug lives in timing / I/O / peers)
- Use the program's own debug log if it has one (grep for `LOG`, `DEBUG`,
  `RUST_LOG`, `--verbose`). If the needed signal isn't logged, add a
  cheap, opt-in log line (behind the existing log switch) — that usually
  earns its keep beyond this bug.
- **TUIs**: run in a private tmux server so nothing touches the user's
  terminals: `tmux -L t -f /dev/null new -d -s t -x 160 -y 45 '<env> <cmd>'`,
  drive with `tmux -L t send-keys -t t <keys>`, read with
  `tmux -L t capture-pane -p -t t`, kill with `tmux -L t kill-server`.
  For a picture with colours: ~/programs/scripts/tui-snap.
- **External tools** (mpv, ffmpeg, servers, CLIs): verify an assumed
  behaviour with a tiny standalone probe script in the scratchpad (local
  generated media/data where possible, no network unless needed).
- Wait with Monitor / until-loops on a log line, not fixed sleeps.
- Clean up every process and temp file you started.

## 4. After a fix
- The repro test now passes; the whole suite passes; re-run the runtime
  repro if there was one and show the before/after evidence (log lines).
- Report: commands run, pass/fail counts, the evidence. If anything was
  skipped (no network, needs a GUI), say so plainly.
- If you worked out how to drive the app headlessly and the project has no
  notes on it, offer to add a short `## Testing` section to its CLAUDE.md.
