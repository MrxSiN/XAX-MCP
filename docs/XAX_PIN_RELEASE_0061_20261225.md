# XAX pin moved to release 0061 (2026-12-25)

Since 2026-12-25 the default server, `native/xax-mcp-native.exe`, is gen10, built with XAX `8c1773c` (the release
0061 merge, MrxSiN/XAX#527; Windows seed `8490916f…`, 25,543,680 bytes) instead of `8960ccc` (release 0060). The pin is
in [`native/xax-dependency.json`](../native/xax-dependency.json); the CI checkout ref matches it.

## What changed

Gen10 is gen9 plus two native batches in
[`native/transactions/20261225-xax-pin-0061/`](../native/transactions/20261225-xax-pin-0061/manifest.json), the same
edits as gen9's: `const` edits set the six 8-byte constants that hold the 40-character commit in
`capabilities_structured_2` (F52 in gen9) and `capabilities_text_2` (F107 in the store the first batch makes).
`xax_capabilities` now reports `xax.pinned_commit` `8c1773c3a58044fc9983ddf8b97d9d372159f319`; that is the only byte
change in the read-only protocol golden file.

Release 0061 places short loops of Windows programs at a fixed position in a cache line (XAX ADR-527), so some programs
get other filler bytes between the same instructions. Rebuilt for that reason, and compared with the previous files
instruction by instruction: the sandbox launcher (`.exe`, `.prov`) and the probes `output-boundary-1-probe` and
`quote-probe`. Gen9 built with both compilers has the same 73,417 instructions too.

Unchanged under the new seed, byte for byte: every historical transaction replay, the sandbox snapshot, the other 13
executor-input probes, the timeout fixture and both libxposed APKs.

## Checked

All eight `windows-native` CI steps, run locally with PowerShell 7 against the new seed: EXECUTED, all passed
([record](evidence/xax-pin-release-0061-20261225.json)). Hosted CI runs on the pull request.

## Not checked

- A large libxposed module built through the server: NOT RUN (no such fixture here).
- The `memory-commit` and `compiler-descendants` fixtures belong to older records and were not rebuilt.
- The JVM and 20261112 previews keep their own compilers; they did not move.
- Release readiness stays false; the server version string is still `0.10.0+native`.
