# XAX pin moved to release 0052 (2026-12-06)

Since 2026-12-06 the default server, `native/xax-mcp-native.exe`, is gen7, built with XAX `b9108b7` (the release
0052 merge, MrxSiN/XAX#327; Windows seed `bc5c35ea…`, 34,514,432 bytes) instead of `f09abd4` (release 0049). The pin
is in [`native/xax-dependency.json`](../native/xax-dependency.json); the CI checkout ref matches it.

## What changed

Gen7 is gen6 plus two native batches in
[`native/transactions/20261206-xax-pin/`](../native/transactions/20261206-xax-pin/manifest.json), the same edits as
gen6's: `const` edits set the six 8-byte constants that hold the 40-character commit in `capabilities_structured_2`
(F117 in gen6) and `capabilities_text_2` (F147 after the first batch; F148 in gen6). The function numbers differ from
gen6's batches (F43, F159) because the store's function order changed with gen6. Native edit applies each and native
verify accepts each result. `xax_capabilities` now reports `xax.pinned_commit`
`b9108b768c86eeb1c266f1fbc3ed818e183e3a23`; that is the only byte change in the read-only protocol golden file.

Rebuilt: the server (`.exe`, `.prov`, snapshot), byte for byte twice.

Unchanged under the new seed, byte for byte: every historical transaction replay, the sandbox launcher (`.exe`,
`.prov`, snapshot), all executor-input probes, the timeout fixture and both libxposed APKs. Before the pin batches,
gen6 built with the 0052 seed gave the committed server bytes and all eight CI steps passed with only the seed hash
changed.

## Checked

All eight `windows-native` CI steps, run locally with PowerShell 7 against the new seed: EXECUTED, all passed
([record](evidence/xax-pin-release-0052-20261206.json)). Hosted CI runs on the pull request.

## Not checked

- A large libxposed module built through the server: NOT RUN (no such fixture here).
- Whether a declining native build now writes a diagnostic: not re-checked at this pin.
- The JVM and 20261112 previews keep their own compilers; they did not move.
- Release readiness stays false; the server version string is still `0.10.0+native`.
