# AI-efficiency measurements (issues #5-#8)

Measurement harness for the four campaigns XAX moved here: #5 (OI-01), #6 (OI-28), #7 (OI-46) and #8 (OI-64).
PowerShell is orchestration only, as in CI: every store change goes through native `xaxc edit` and `xaxc verify`,
every oracle through native `resolve`, `build` and the built program's exit code. The model is called over raw HTTP
(Messages API). The owner approved the designs on 2026-12-18 with `claude-haiku-5-5` at effort `low`.

## Run

Needs the pinned seed at `.xax-upstream/compiler/bootstrap/windows/` (as in CI), `ANTHROPIC_API_KEY`, and for #7
`JAVA_HOME` pointing at a JDK.

```powershell
pwsh measurements/corpus/build.ps1      # rebuild and re-check the 30-task corpus (writes corpus.json, stores/)
pwsh measurements/oi28.ps1 -Build       # derive the repair cases (writes corpus/oi28-cases.json)
pwsh measurements/selftest.ps1          # encoding round trips and rebase policies; no model calls
pwsh measurements/oi01.ps1 -Trial 1     # then 2, 3; -Summarize <file.json> applies the decision rule
pwsh measurements/oi28.ps1 -Trial 1
pwsh measurements/oi46.ps1 -Trial 1
pwsh measurements/oi64.ps1 -Policy cas -Agents 2 -Trial 1   # each of cas/entity/readset x 2/4/8 x 1..3
```

Raw records go to `build/measurements/`; the run's evidence copies them under `docs/evidence/`.

### Subscription mode (Claude Code subagents)

Without an API key, an episode runs as a Claude Code subagent (Haiku, effort `low`) on the user's subscription, which
measures what a subscriber actually spends, client overhead included. `ws.ps1 -Prepare` makes the episode folder; the
subagent is told only to run `ws.ps1 -Episode <dir> prompt` and follow it, so it reaches the store through `view`,
`submit` and `run` (six calls at most); `ws.ps1 ... score` scores the folder, and `usage.ps1` sums every request's
input, output and cache tokens from the subagent's transcript. A four-episode pilot on 2026-12-18 (one per #5 arm)
completed all four at the exact target root with 6-7 requests, about 2k output and 340k-460k cache-read tokens each:
the client's own context, not the task, dominates.

## Corpus

`corpus/base.batch` turns the native seed into a four-function program (main exits with clamp(scale(sum(10))) =
137). `corpus/tasks.json` holds 30 tasks, five in each of six families: literal/op edits, control edits, program
creation, repair of a rejected batch, stale-root recovery and optimization. `corpus/build.ps1` checks each one natively:
the start store does not already meet the task, and the known solution verifies, builds and exits with the task's code
(optimization tasks also meet a node limit). A task is completed when the episode's store does the same; reaching the
solution's exact root is reported separately.

## How each run follows its issue's design, and where it differs

- **#5:** four arms (typed or unified handles, line or length-prefixed framing), 30 tasks, three trials, six turns,
  shuffled order. `Encoding.psm1` renames handles and frames lines reversibly; `selftest.ps1` round-trips every
  corpus batch in every arm. The design lists five families; literal/op and control edits are counted separately here.
- **#6:** `minimal` is the native rejection record plus the repair handles; `near` adds one-hop producer and user
  lines, capped at 8 entities and 1024 bytes. Turn limit 4, three trials. Differs: the corpus is 31 native rejections
  derived from the task solutions (24 at edit, 7 at verify). XAX's nine `oi28_repair_tasks.json` cases are payload
  fixtures with abstract handles and no store, and the `declared_rejections` stores have no known repaired roots, so
  neither can run in a native workspace.
- **#7:** direct client, one instruction block, no tool schemas, the same for both arms; the per-request floor comes
  from the API's token counter and ratios are reported with and without it. Single-file and multi-file Java twins
  (alternative (b)); the multi-file corpus is synthetic, not a real repository, and its twins agree on non-negative
  inputs. The independent audit of raw transcripts is NOT RUN.
- **#8:** 2, 4 and 8 agents, three policies, three trials, three tasks per agent from the single-function tasks.
  Differs: policy granularity is the function object (handles are mapped by CID), not the single node. Every committed
  root is re-verified after the run.
