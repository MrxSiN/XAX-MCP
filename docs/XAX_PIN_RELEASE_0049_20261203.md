# XAX pin moved to release 0049 (2026-12-03)

Since 2026-12-03 the default server, `native/xax-mcp-native.exe`, is gen6, built with XAX `f09abd4` (release 0049,
Windows seed `d3f14cb3…`, 34,496,000 bytes) instead of `acd4046` (ledger 0031). The pin is in
[`native/xax-dependency.json`](../native/xax-dependency.json); the CI checkout ref matches it. This closes
MrxSiN/XAX-MCP#4. The pin's old limit on large libxposed modules (MrxSiN/XAX#53) no longer applies: #53 is in this pin.

## What changed

Gen6 is gen5 plus two native batches in
[`native/transactions/20261203-xax-pin/`](../native/transactions/20261203-xax-pin/manifest.json). Each sets, with
`const` edits only, the six 8-byte constants that hold the 40-character commit in one capability literal
(`capabilities_structured_2` and `capabilities_text_2`). Native edit applies each and native verify accepts each
result. `xax_capabilities` now reports `xax.pinned_commit` `f09abd4dd9b808420612f6bacb8ca18420f31d91`; that is the
only byte change in the read-only protocol golden file.

Rebuilt with the new seed: the server (`.exe`, `.prov`, snapshot) and the sandbox launcher (`.exe`, `.prov`). Each
rebuilds byte for byte twice.

Unchanged under the new seed, byte for byte: every historical transaction replay (20261027, 20261110-host-paths,
20261115, 20261129), the sandbox snapshot, all executor-input probes, the timeout fixture and both libxposed APKs.

The CI package step copies `compiler/bootstrap/RELEASES` instead of `windows/seed.json`, which XAX retired (ADR-410);
RELEASES is now the seed's record.

## Checked

All eight `windows-native` CI steps, run locally with PowerShell 7 against the new seed: EXECUTED, all passed
([record](evidence/xax-pin-release-0049-20261203.json)). Hosted CI runs on the pull request.

## Not checked

- A large libxposed module built through the server: NOT RUN (no such fixture here).
- Whether a declining native build now writes a diagnostic: not re-checked at this pin.
- The JVM and 20261112 previews keep their own compilers; they did not move.
- Release readiness stays false; the server version string is still `0.10.0+native`.
