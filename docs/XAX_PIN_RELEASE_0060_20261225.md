# XAX pin moved to release 0060 (2026-12-25)

Since 2026-12-25 the default server, `native/xax-mcp-native.exe`, is gen9, built with XAX `8960ccc` (the release
0060 merge, MrxSiN/XAX#518; Windows seed `e782bfcd…`, 25,245,696 bytes, XAX's `0060-2` rotation) instead of `3762d8b`
(release 0057). The pin is in [`native/xax-dependency.json`](../native/xax-dependency.json); the CI checkout ref
matches it.

## What changed

Gen9 is gen8 plus two native batches in
[`native/transactions/20261225-xax-pin/`](../native/transactions/20261225-xax-pin/manifest.json), the same edits as
gen8's: `const` edits set the six 8-byte constants that hold the 40-character commit in `capabilities_structured_2`
(F99 in gen8) and `capabilities_text_2` (F52 in the store the first batch makes). The function numbers come from
the release 0060 compiler's function list (`xaxc edit <store> <empty selector>`). Native edit applies each and native
verify accepts each result.
`xax_capabilities` now reports `xax.pinned_commit` `8960ccc8f9a7adab113817bbdb0a40e1407d5611`; that is the only byte
change in the read-only protocol golden file.

Rebuilt: the server (`.exe`, `.prov`, snapshot), byte for byte twice. The new bytes come from the pin string alone:
gen8 built with the 0060 seed equals the committed 0057 build.

Unchanged under the new seed, byte for byte: every historical transaction replay, gen8's server build, the sandbox
launcher (`.exe`, `.prov`, snapshot), all executor-input probes, the timeout fixture and both libxposed APKs.

XAX release 0060 makes `xaxc edit` accept definitions in any order and reject cycles, and verifies foreign function
pointers and exported signatures more strictly. None of the replayed records or stores is affected.

The link to TOOLS.md in [XAX_CONTRACT.md](XAX_CONTRACT.md) named a heading that does not exist; it now names the file.

## Checked

All eight `windows-native` CI steps, run locally with PowerShell 7 against the new seed: EXECUTED, all passed
([record](evidence/xax-pin-release-0060-20261225.json)). Hosted CI runs on the pull request.

XAX-MCP does not use BBC, so BBC (head `8fdf3bb` when this was recorded) is unchanged and was not run.

## Not checked

- A large libxposed module built through the server: NOT RUN (no such fixture here).
- Whether a declining native build now writes a diagnostic: not re-checked at this pin.
- The JVM and 20261112 previews keep their own compilers; they did not move.
- Release readiness stays false; the server version string is still `0.10.0+native`.