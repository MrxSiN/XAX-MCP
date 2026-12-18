# XAX pin moved to release 0057 (2026-12-18)

Since 2026-12-18 the default server, `native/xax-mcp-native.exe`, is gen8, built with XAX `3762d8b` (the release
0057 merge, MrxSiN/XAX#454; Windows seed `ead142ec…`, 24,187,392 bytes) instead of `b9108b7` (release 0052). The pin
is in [`native/xax-dependency.json`](../native/xax-dependency.json); the CI checkout ref matches it.

## What changed

Gen8 is gen7 plus two native batches in
[`native/transactions/20261218-xax-pin/`](../native/transactions/20261218-xax-pin/manifest.json), the same edits as
gen7's: `const` edits set the six 8-byte constants that hold the 40-character commit in `capabilities_structured_2`
(F135 in gen7) and `capabilities_text_2` (F22 in gen7, unchanged by the first batch). The function numbers come from
the release 0057 compiler's function list (`xaxc edit <store> <empty selector>`); they differ from gen7's batches
because store order follows the functions' CIDs. Native edit applies each and native verify accepts each result.
`xax_capabilities` now reports `xax.pinned_commit` `3762d8b4b382b447a671582c266317bb689785ba`; that is the only byte
change in the read-only protocol golden file.

Rebuilt: the server (`.exe`, `.prov`, snapshot), byte for byte twice. Unlike the 0052 move, the new compiler alone
changes the server: gen7 built with the 0057 seed is 411,136 bytes instead of 411,648, before any pin batch.

Unchanged under the new seed, byte for byte: every historical transaction replay, the sandbox launcher (`.exe`,
`.prov`, snapshot), all executor-input probes, the timeout fixture and both libxposed APKs.

XAX-MCP reads only the seed and `compiler/bootstrap/RELEASES` from the XAX checkout, so the removal of XAX's own
`compiler/integration/mcp/programs` copies since 0052 does not affect it.

## Checked

All eight `windows-native` CI steps, run locally with PowerShell 7 against the new seed: EXECUTED, all passed
([record](evidence/xax-pin-release-0057-20261218.json)). Hosted CI runs on the pull request.

## Not checked

- A large libxposed module built through the server: NOT RUN (no such fixture here).
- Whether a declining native build now writes a diagnostic: not re-checked at this pin.
- The JVM and 20261112 previews keep their own compilers; they did not move.
- Release readiness stays false; the server version string is still `0.10.0+native`.
- The measurement issues (#5-#8) did not change: they still wait for the owner's approval of design and model budget.