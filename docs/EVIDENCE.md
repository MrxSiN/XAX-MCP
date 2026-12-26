# Evidence and claim labels

## 2026-12-25 — gen10: XAX pin moved to release 0061

[Record](evidence/xax-pin-release-0061-20261225.json): with the release 0061 Windows seed (`8490916f…`), all eight
`windows-native` CI steps passed locally: EXECUTED. The historical transaction chains replay to the same stores. The
sandbox and two probes have new bytes: the same instructions with other filler, because the compiler now places short
loops. Hosted CI: runs on the pull request. See [the record](XAX_PIN_RELEASE_0061_20261225.md).

## 2026-12-25 — gen9: XAX pin moved to release 0060

[Record](evidence/xax-pin-release-0060-20261225.json): with the release 0060 Windows seed (`e782bfcd…`), all eight
`windows-native` CI steps passed locally: EXECUTED. Every historical transaction chain replays to the same stores; the
sandbox, executor probes, timeout fixture and libxposed APKs rebuild byte for byte; only the server (`.exe`, `.prov`,
snapshot) has new bytes, from the new pin string, and it rebuilds identically twice. Hosted CI: runs on the pull
request. See [the record](XAX_PIN_RELEASE_0060_20261225.md).

## 2026-12-18 — gen8: XAX pin moved to release 0057

[Record](evidence/xax-pin-release-0057-20261218.json): with the release 0057 Windows seed (`ead142ec…`), all eight
`windows-native` CI steps passed locally: EXECUTED. Every historical transaction chain replays to the same stores; the
sandbox, executor probes, timeout fixture and libxposed APKs rebuild byte for byte. The server (`.exe`, `.prov`,
snapshot) has new bytes: the new compiler already changes gen7's executable, and the pin string changes the rest. It
rebuilds identically twice. Hosted CI: runs on the pull request. See [the record](XAX_PIN_RELEASE_0057_20261218.md).

## 2026-12-06 — gen7: XAX pin moved to release 0052

[Record](evidence/xax-pin-release-0052-20261206.json): with the release 0052 Windows seed (`bc5c35ea…`), all eight
`windows-native` CI steps passed locally: EXECUTED. Every historical transaction chain replays to the same stores; the
sandbox, executor probes, timeout fixture and libxposed APKs rebuild byte for byte; only the server (`.exe`, `.prov`,
snapshot) has new bytes, from the new pin string, and it rebuilds identically twice. Hosted CI: runs on the pull
request. See [the record](XAX_PIN_RELEASE_0052_20261206.md).

## 2026-12-03 — gen6: XAX pin moved to release 0049

[Record](evidence/xax-pin-release-0049-20261203.json): with the release 0049 Windows seed (`d3f14cb3…`), all eight
`windows-native` CI steps passed locally: EXECUTED. Every historical transaction chain replays to the same stores;
the sandbox, executor probes, timeout fixture and libxposed APKs rebuild byte for byte; the server and sandbox
binaries are new and rebuild identically twice. Hosted CI: NOT RUN at the time of recording. A large libxposed
module build through the server: NOT RUN (no fixture). See [the record](XAX_PIN_RELEASE_0049_20261203.md).

## 2026-11-29 — gen5: native xaxc batches in transactions

[Acceptance](evidence/native-batches-20261129.json): with the pinned Windows seed, the batch
`R 572f683e…1587` / `F0` / `const N0 41`, sent as hex through `xax_transaction` (and `xax_construct`) on
`native/xax-mcp-seed.xax`, publishes the same store byte for byte as the `XAXEDIT1` record from XAX's
`compiler/integration/mcp/chain.py` (root `8c01664c…1e97`), and `xax_execute` then exits 41: EXECUTED. Stale,
all-zero-root, malformed and non-record inputs fail closed with the store unchanged: EXECUTED. Gen5 is gen4 plus
two verified batches ([contract](NATIVE_BATCHES_20261129.md)); the server, snapshot and provenance were rebuilt
twice with identical bytes. XAX#270's suite passed 43 / skipped 2 against gen5. The CI session and timeout steps
were NOT RUN locally (they need PowerShell 7). The tool descriptions still name only `XAXEDIT1`.

## 2026-11-29 — XAX no longer holds copies of these programs

[MrxSiN/XAX#270](https://github.com/MrxSiN/XAX/pull/270) deletes XAX's stale gen0 copies in
`compiler/integration/mcp/programs/` (server, sandbox, seed, seed snapshot, tool-schemas v1). The
byte-identity row in the 0.8.0 section below was true at tooling commit `7ed308f` and is kept as history; it is
no longer current. This repository's `native/` stores are the only authoritative programs (the default server is
gen4, see [NATIVE.md](NATIVE.md)). XAX's `compiler/integration/mcp/tests` now check this repository's committed
`native/xax-mcp-native.exe`, `native/xax-mcp-native-snapshot.xax`, `native/xax-mcp-seed.xax` and
`schemas/tools-v2.json` and expect gen4 behaviour: EXECUTED at XAX `a092e81` against `abc12e4`, 41 passed /
4 skipped without a compiler and 43 passed / 2 skipped with the pinned Windows seed
([record](evidence/xax-integration-tests-own-stores-20261129.json)).

## 2026-11-13 — native JVM mutation preview

[Acceptance](evidence/native-jvm-mutation-20261113.json) binds native exact-root
editing of unsigned resolved JVM snapshots, all nine typed operation kinds,
mandatory verification and changed generated-program behavior. Eight positive
cases, 91 mutation/authority exchanges, 53 JVM feature exchanges, independent
launcher controls and protocol/paging checks passed. The separately pinned
compiler and target report `EXECUTED` / `TESTED` in actual capabilities; see
[target verification](evidence/native-jvm-mutation-target-verification-20261113.json).
The fresh native-only archive repeated source replay, deterministic builds and
runtime checks with empty PATH and unchanged packaged bytes. Existing desktop
configuration, default Gen3 and historical previews remain unchanged. This does
not close content-integrity, atomic-publication, workspace-alias or wider security
gates and does not promote a release. Hosted build/replay observation is separate
from local acceptance and from the exact local Java runtime. All three
[implementation-commit hosted jobs](evidence/native-jvm-mutation-hosted-20261113.json)
subsequently passed; native artifact bindings are byte-exact.

## 2026-11-12 — post-JVM inspection stream feasibility

After JVM acceptance, [external transport probes](evidence/native-inspection-stream-probe-20261112.json)
confirmed that both exact native seeds emit byte-equal inspection records over a
Windows named pipe. Four positive cases and eight endpoint/identity/interruption
controls passed. This is [feasibility evidence](NATIVE_INSPECTION_STREAM_PROBE_20261112.md),
with no MCP exchange or native server/compiler change. Bounded native asynchronous
integration, local-only endpoint/input identity and full completion checks remain
required. Content integrity, atomic publication and broader security remain open.

## 2026-11-12 — JVM snapshot build and execution preview

The [JVM acceptance index](evidence/native-jvm-20261112.json) binds native source,
49 exact-root records, two canonical upstream JVM fixtures and deterministic native
host/JAR builds to actual execution on the inventoried Microsoft Java 17 runtime.
[Final runtime acceptance](evidence/native-jvm-runtime-20261112.json), a
[fresh empty-PATH package](evidence/native-jvm-package-20261112.json), independent
argument/isolation/budget/lifecycle oracles and all eight direct installed read-only
backend calls passed. [Target verification](evidence/native-jvm-target-verification-20261112.json)
confirms `jvm` is implemented and its separately pinned toolchain is `TESTED`, with
no untested label in final capabilities.

The [contract](NATIVE_JVM_20261112.md) limits this to resolved memory-profile
snapshots. Snapshot mutation declines without publication; Windows-1252 argument
limits, cached-JAR crash ACL cleanup and broader integrity/publication/security
gates remain explicit. This preview does not combine the inspection pin, change
the default compiler or active MCP connection, or establish release readiness.
The exact CI step passed locally; no hosted result is claimed by this record.

[Later hosted acceptance](evidence/native-jvm-hosted-20261112.json) passed both
Windows jobs at `bb57b38`, including the 49 JVM records, four deterministic double
builds, classfile checks and expected mutation decline. The
[initial wrapper failure and repair](evidence/native-jvm-ci-wrapper-20261112.json)
remain separate evidence. Hosted execution of Java or an Android device is not
claimed; their runtime acceptance is local and independently bound.
The [workflow identity supplement](evidence/native-jvm-hosted-workflow-identity-20261112.json)
distinguishes the Windows CRLF working-copy hash from the accepted LF Git blob;
newline-normalized contents agree and all native artifact bindings are byte-exact.

## 2026-11-12 — bounded inspection output-name pins

The [new evidence](evidence/native-inspection-pins-20261112.json) records one native
transaction that prevents the tested pre-existing and concurrent `edit.rec` name
substitutions from overwriting unrelated outside files. Twenty concurrent trials,
authority checks, descendant cleanup, stable handle counts, native replay, a fresh
package and the exact new CI step passed locally. Android build/run was reconfirmed
with the tested pinned seed before and after the alias change. The
[contract](NATIVE_INSPECTION_PINS_20261112.md) requires a fresh work directory per
process and retains open content-integrity, other output, publication, pressure and
full DOS namespace gates. This explicit preview does not change the user's active
MCP configuration, Gen3 or release flags. Hosted CI is separate from local checks.

## 2026-11-12 — Android ARM64 execution preview

The [Android acceptance index](evidence/native-android-20261112.json) binds the
Windows server, native ADB broker and native device supervisor to actual connected
device execution, exact binary stdin/argv/streams, resource and syscall limits,
worker cancellation/death, native replay and a fresh empty-PATH package. The
[contract](NATIVE_ANDROID_20261112.md) records static ELF admission and remaining
staging-cleanup, workspace-alias and broader release gates. Gen3, the compiler pin
and the active read-only desktop preview remain unchanged.

## 2026-11-12 — control preview final-source acceptance, not deployed

The [acceptance index](evidence/native-control-20261112.json) binds the native
control preview's final root to [local runtime](evidence/native-control-runtime-20261112.json),
[fresh-package](evidence/native-control-package-20261112.json), and
[active desktop read-only calls](evidence/native-control-desktop-reconnect-20261112.json).
All required replay/build and client gates passed, including cancellation,
descendants, legacy/modern protocol, public reference paging and real fixture
execution. The installed Codex backend used the native executable directly.
The extracted package used an empty PATH and bundled immutable compiler.

The [completed historical export](evidence/native-control-historical-runtime-20261112.json)
keeps earlier milestone bindings separate from final acceptance. Known workspace
alias outside writes remain recorded; typed semantic facts, complete inventory
continuation and general release security remain open. Default Gen3 and both
readiness flags remain unchanged. These are local results, with no new hosted CI
or candidate promotion. See the [preview contract](NATIVE_CONTROL_20261111.md).

## 2026-11-11 — resumed candidate, not deployed

[New experimental evidence](evidence/native-resumed-candidate-20261111.json)
records repaired capabilities JSON, complete discovery versions/cache hints,
nine exact-root pinned replay records, deterministic builds, 92 baseline,
25 metadata and 96 extended exchanges, 162 official-schema validations and
160 native JSON cases. Full text/structured bodies and the seed inventory agree.
[Alias trials](evidence/native-candidate-aliases-20261111.json) retain both
configured-file denials and outside-write failures at workspace `edit.rec`.
[Separate fresh-package evidence](evidence/native-resumed-package-20261111.json)
names the experimental archive. No promotion, complete race protection,
request cancellation, semantic pagination or release acceptance is claimed.

## 2026-11-10 — native configured-path rejection and package repair

[New evidence](evidence/native-host-path-guard-20261110.json) records before/after
path cases, all compiler-backed tool denials, revalidation after lease acquisition,
no initial-denial scratch writes, native source authoring, exact pinned replay,
deterministic builds and the unchanged 92-exchange baseline. The
[contract](NATIVE_HOST_PATH_GUARD.md) distinguishes configured-path checks from
unresolved replacement races and independent review. Package input/reuse repairs
are existing CI configuration changes, with local fresh-package evidence. These
are local executed results; historical evidence is unchanged and no new hosted CI
or release acceptance is claimed.

## 2026-11-10 — local baseline and native memory denial

[Entry gap matrix](evidence/mission-audit-20261110.md) records exact HEADs and
pre-existing dirty trees. [New evidence](evidence/native-memory-commit-20261110.json)
records 64 source replays, 15 probe rebuilds, 92 client exchanges and timeout/
termination checks, plus newly native-authored memory probes, positive controls,
identical pinned builds and an eight-exchange MCP evolution/stale-root replay.
[Raw trials](evidence/native-memory-commit-observations-20261110.json) and
[evolution responses](evidence/native-memory-evolution-20261110.ndjson) are separate
from historical evidence. These are local source-authored, verified, native-built,
executed and behaviorally tested observations. Independent security review,
hosted CI, production release and full mission acceptance are not claimed.

Rows name files as they existed at the cited commit or run. Superseded stores, carriers and
failed transaction records were later removed from the tree; check out that commit to reproduce them.

## 2026-11-01 — 0.10 native executor increment (current)

[Native stdin/argv evidence](evidence/native-executor-input-argv-20261101.json)
records canonical source and exact-root transactions, candidate verification,
native builds/replay, independent synthetic argv and binary probes, stream and
request boundaries, actual CPU/wall enforcement, resource observations,
AppContainer/filesystem/live-peer network checks, environment and cleanup.
Failed candidates, bad test expectations, repaired failure dispatch and unsupported
cases remain separately recorded. Simulated launcher exits test response mapping;
they are not actual WinAPI measurement-failure injection.

Source-written, verified, compiled, executed, tested and measured are separate
states. Release acceptance is false. CUM transformations/full prepare, registered
external tools, typed layouts, exhaustive crash/pressure/escape coverage and
current desktop-host interoperability are not established by passing stdin/argv.
The original local records predate the implementation push and remain unchanged.
Subsequent [Windows CI evidence](evidence/native-executor-ci-41314738774.json) records
passing run 41314738774 at commit `1e584cdfb00fe3230855b82b92eda3c63a50e807`,
92 client exchanges, native replay/rebuild gates, timeout/launcher cleanup and
uploaded preview/evidence artifact identities. CI success does not imply release acceptance.
The [clean extracted package check](evidence/native-executor-clean-package-20261101.json)
also passed with an empty parent PATH and only its bundled pinned compiler.

## 2026-10-27 — 0.9 native repairs (historical)

The exact dependency is XAX `af376e8a8a1ac5635bcad459cb7063ef0b326430`, native contract `xax-native-file-v1`.
[28-check client evidence](evidence/native-windows-x86_64-verified-construction-20261027.json) records native
construction result 136, verified publication/rejection/cleanup, strict query/build schemas, stale/zero-root denial,
launch grants, distinct directories, same-directory lease denial and release on crash. All 28 checks are EXECUTED.
[The new timeout observation](evidence/native-windows-x86_64-timeout-20261027.json) records termination of a
60-second native sleep after approximately 10 seconds. [Codex registration evidence](evidence/native-windows-codex-registration-20261027.json)
checks add/get/list/remove with codex-cli 0.164.0-alpha.11.1 in an isolated config; it is not a model tool-call claim.

The Windows CI orchestration has also run locally: 46 exact-root source edits replay to identical canonical bytes,
every candidate verifies, two native server/executable/provenance builds match and the sandbox rebuild matches.
The external client fixture checks 51 exchanges. PowerShell provides external orchestration only. The compiler seed
has a disclosed historical Python bootstrap and declines its own source; no bootstrap interpreter ran here.
Full mission/security readiness remains false. A decoder is no longer required for supported XAXEDIT1 construction.

All dated sections below describe earlier builds. Their failing observations remain immutable evidence, superseded
only by the retested cases above. See [current readiness](WINDOWS_READINESS.md).


## 2026-10-27 audit (historical)

[Clean Windows CI smoke](evidence/native-windows-ci-smoke-40443571319.json), GitHub run 40443571319 at commit
`7eb687d`, passed native artifact identities, the STDIO replay and confined execution returning 136. This is
separate from a compiler/decoder rebuild or security certification; release remains blocked.

[Native transaction construction evidence](evidence/native-windows-x86_64-transaction-construction-20261027.json)
records a new canonical arithmetic graph built and executed through the unchanged XAX MCP server, returning
136 under native confinement, plus stale-root, launch-right and separate-work-directory checks. It also
preserves failing schema checks and successful publication of an invalid candidate before independent native
verification rejected it. These negative results block release; the invalid candidate was never executed.

The native carrier decoder is unavailable on this host. The recovered compiler is identified separately from
the embedded pin and has not been certified as that pin. Current CI is a native smoke workflow; the SDK and
external Python-suite counts below are historical. Canonical `.xax` application state is source owned here.
See [Windows readiness](WINDOWS_READINESS.md) for exact scope and unresolved work.

Labels: **PROVEN** (formal or exhaustive argument), **EXECUTED** (ran end to end and checked against an
independent oracle), **MEASURED** (raw samples recorded), **STRUCTURAL** (present and wired, but not exercised end
to end), **PROTOTYPE** (works for a narrow case), **UNIMPLEMENTED**.

Evidence files are append-only. A new pin, build or capability writes a new file; older files are never edited.
Raw samples for the historical 0.8 build are in `docs/evidence/native-windows-x86_64-build-3e9b0c2.json` (that pin: new
identities, the native decoder's byte-identity check, test counts),
`docs/evidence/native-windows-x86_64-chain-3e9b0c2.json` (the chain re-run with a native compiler rebuilt at the pin),
`docs/evidence/native-windows-x86_64-native-build-parity-3e9b0c2.json` (the native compiler running the PE stage on
both committed stores, and the measured byte-parity result),
`docs/evidence/native-windows-x86_64-author-retirement-7ed308f.json` (the five carrier authors retired; the stores are
the programs; the suite and bench run against the committed executables),
`docs/evidence/native-windows-ci-author-retirement-39945240009.json` (the clean windows-2022 run: 44 passed, 3 skipped,
executable hashes and server identity),
`docs/evidence/native-windows-x86_64-build-f79b532-r3.json`,
`docs/evidence/native-windows-x86_64-chain-f79b532.json` and
`docs/evidence/native-windows-x86_64-sandbox-f79b532.json` and
`docs/evidence/native-windows-ci-sandbox-0137179.json` (the clean Windows CI host). The earlier
`native-windows-x86_64-build-f79b532.json`, `native-windows-x86_64-build-f79b532-r2.json`,
`native-windows-x86_64-protocol-f79b532.json`, the 6885f89 native files, and every Python-era file remain unchanged.

## Current native server (0.8.0)

| Claim | Label | Evidence |
|---|---|---|
| The server is an XAX-built PE32+ and the committed canonical store is reproducible | EXECUTED | pin `3e9b0c2`; store root `18ceecd9...4b07`; store SHA-256 `0a698799...dcab`; artifact 359 424 B, SHA-256 `9f6e272b...076a`; 181 functions; `native-windows-x86_64-build-3e9b0c2.json` |
| The native compiler runs the PE stage on the committed snapshot stores | EXECUTED | `xaxc build native/xax-mcp-sandbox-gen0.xax` → 25 600 B / `6d563e0f...`, byte-identical to the committed executor PE; `xaxc build native/xax-mcp-native-gen0.xax` → 359 424 B / `a87fdd10...`, which reports the 0.8.0 identity and passes the external suite; `native-windows-x86_64-native-build-parity-3e9b0c2.json` |
| Native `build` byte parity with the reference author build | MEASURED | executor: identical; server: same 359 424 B size, identical `.idata`, 231 313 of 359 424 bytes differ while 99.5% of the tail matches under a 16-byte shift; the native image omits the reference image's single Windows guard-page probe (`sub rsp, 0x1000; test [rsp], 0; sub rsp, 0xd38` vs one `sub rsp, 0x1d38`), so it is not claimed safe for frames over 4 KiB; entry point `0x52970` author vs `0x52960` native; `xax_build.build` reproduces the committed `9f6e272b...` exactly; the only failing test on the native-built server is the byte-identity assertion; `native-windows-x86_64-native-build-parity-3e9b0c2.json` |
| Both committed stores are reproducible from the committed carriers by a **native** XAX decoder, with no Python | EXECUTED | `construct.exe native/construction_request.json` → 1 103 602 B / `0a698799...` and `construct.exe native/sandbox_request.json` → 74 434 B / `588f57c0...`, both byte-identical to the committed stores, 0.38 s and 0.04 s; `native-windows-x86_64-build-3e9b0c2.json` |
| The server reports its own identity and pin, and starts no Python | EXECUTED | over STDIO the 0.8.0 PE answered `server.version = 0.8.0+native`, `xax.pinned_commit = 3e9b0c2b...1995b`, `host_contract = xax-host-contract-v1 r10`, `python_on_request_path = false`; artifact imports kernel32 and msvcrt only |
| An MCP client initializes the native STDIO server, negotiates the handshake versions, discovers the eight tool schemas, and calls tools | EXECUTED | `compiler/integration/mcp/tests/test_native_stdio.py` at `6b6c359`; 44 passed, 1 skipped on Windows 11 x86-64 without the compiler gate, and 45 passed, 0 skipped with a native `xaxc` rebuilt at the pin (`native-windows-x86_64-chain-3e9b0c2.json`) |
| The full prototype chain runs against a **native** compiler rebuilt from the pinned tree | EXECUTED | query → resolve+build (1536-byte artifact, 268-byte provenance) → one `XAXEDIT1` edit 40→41 (root `8c01664c...`) → rebuild → `xax_execute` exit 41 with empty output; the chain test passed in 26.63 s, the suite 45 passed / 0 skipped in 58.47 s; `native-windows-x86_64-chain-3e9b0c2.json` |
| The official MCP Python SDK client interoperates (STDIO) | EXECUTED | `test_standard_sdk_client` ran and passed at 0.8.0 (`mcp.Client`, mcp 2.3.0) |
| Toolchain pin and fingerprint | EXECUTED | compiler revision `3e9b0c2` (byte-identical `compiler/src` in the tooling commit `6b6c359`), fingerprint `ba009daa...b740` over 125 files; `fingerprint.py` recomputed it from the checkout |
| The carrier authors are retired; the verified stores are the programs | EXECUTED | tooling commit `7ed308f`; `programs/{xax-mcp-native,xax-mcp-sandbox,xax-mcp-seed,xax-mcp-seed-snapshot}.xax` and the two carriers are byte-identical to `native/*`; the five Python emitters are gone; `native-windows-x86_64-author-retirement-7ed308f.json` |
| The external suite drives the committed executables with no author on any path | EXECUTED | 46 passed, 1 skipped with the native compiler/decoder gates and 43 passed, 4 skipped without them; the executor test runs the committed `xax-mcp-sandbox.exe` and `xax-mcp-seed.exe`; `native-windows-x86_64-author-retirement-7ed308f.json` |
| The three executables are committed canonical artifacts and CI checks them | EXECUTED | `native/xax-mcp-native.exe` `9f6e272b...`, `native/xax-mcp-sandbox.exe` `6d563e0f...`, `native/xax-mcp-seed.exe` `8faaeb7e...`; CI run 39945240009 on windows-2022 verified all three and ran 44 passed, 3 skipped with no author; `native-windows-ci-author-retirement-39945240009.json` |

The capability claims below were recorded at 0.7.0. They are unchanged and still current for 0.8.0: the protocol
code, the tool bodies, the grants and the executor store are byte-identical, and only the embedded pin and version
string moved.

## Native capability evidence (0.7.0, still current for these rows)

| Claim | Label | Evidence |
|---|---|---|
| An MCP client initializes the native STDIO server, negotiates four handshake versions, discovers the eight tool schemas, and calls tools | EXECUTED | `compiler/integration/mcp/tests/test_native_stdio.py` in XAX; 43 passed, 2 skipped on Windows 11 x86-64 (no `mcp` 2.x SDK client, no native Windows `xaxc` on the recording host) |
| The server is an XAX-built PE32+ and the committed canonical store is reproducible | EXECUTED | store root `9493014f...1eb9`; store SHA-256 `afa5b600...9013`; artifact SHA-256 `2c72ea0f...cfc1`; `test_build_is_deterministic` |
| No Python, MCP SDK, shell wrapper, or other non-XAX service is on the request path | EXECUTED | the executable imports kernel32 and msvcrt only (no Python DLL); the test client is external; `xax_capabilities.server.python_on_request_path` is false |
| The native JSON validator matches Python's strict RFC 8259/UTF-8 parser | EXECUTED | 1500 randomized cases in `test_json_validation_matches_python_strict_parser` |
| Host rights come only from launch configuration, never from tool arguments | EXECUTED | 7 flag sets and 8 rejected forms in `test_host_rights_come_from_launch_flags` / `test_unknown_flags_fail_closed` |
| The official MCP Python SDK client interoperates (STDIO) | EXECUTED | `test_standard_sdk_client` (`mcp.Client`, mcp 2.3.0) |
| The server describes the current store, resolves and builds it, and applies one XAXEDIT1 transaction through a host-granted native compiler | PROTOTYPE | `test_native_compiler_chain_over_stdio`; seed root `572f683e...1587`, 1536-byte artifact, 268-byte provenance, record 40 -> 41, new root `8c01664c...1e97`; `native-windows-x86_64-chain-f79b532.json` |
| Compiler-backed latency (native, one seed program) | MEASURED | `native-windows-x86_64-chain-f79b532.json`: initialize 18.0 ms, query 0.140 ms, build 44.1 ms, transaction 22.0 ms, peak working set 9.18 MB |
| Protocol latency and memory (native, protocol layer only) | MEASURED | `native-windows-x86_64-protocol-f79b532.json` (0.6.0 artifact; protocol code unchanged): initialize 11.5 ms, ping 17.5 us, tools/list 97.1 us, capabilities 43.0 us, peak working set 8.16 MB |
| The repository holds no source code, and the pinned XAX tooling reproduces every committed carrier and store byte for byte | EXECUTED | `compiler/integration/mcp` in XAX at `0a0b1c4`; six committed files and three executables regenerated identically locally (`native-windows-x86_64-construct-0a0b1c4.json`) and on a clean windows-2022 runner with 43 passed / 2 skipped (`native-windows-ci-tooling-9746e8d.json`); the historical run at the earlier pin is `native-windows-ci-tooling-476b865.json` |
| `xax_capabilities` reports the exact pin, rights, grants, and blockers | EXECUTED | every test calls it; the payload names each tool's status and the compiler and decoder grants |
| `xax_workspace`, `xax_query`, `xax_build`, `xax_transaction` | PROTOTYPE | implement root description, resolve+build, and one XAXEDIT1 edit over a host-granted native compiler; fail closed with `denied_capability` without the grant; docs/NATIVE.md B1/B2 |
| `xax_construct` | PROTOTYPE | copies the inline `xax-construct-v1` carrier to `<work>\construct-request.json` and spawns the host-granted native decoder (`construct <carrier> <store>`); the committed sandbox carrier reproduces the committed 74 434 B store byte for byte and becomes the current store; refusals and missing grants leave the current store untouched; Windows only, 1 MiB arguments limit; `native-windows-x86_64-construct-0a0b1c4.json` |
| `xax_execute` | PROTOTYPE | rebuilds the current store and runs the artifact under Windows OS confinement (`compiler/integration/mcp/sandbox.py` in XAX -> `xax-mcp-sandbox.exe`); `denied_capability` without `--allow-execute`, `sandbox_unavailable` without the executor, `invalid_request` if given arguments; `native-windows-x86_64-sandbox-f79b532.json` |
| An artifact really runs confined (Windows) | MEASURED | `GetTokenInformation(TokenIsAppContainer)` = 1 inside / 0 outside; a host-writable path is refused inside / created outside; `Sleep(60000)` killed at 10 s with `FLAG_TIMEOUT`; a talker artifact's 14 stdout bytes, 5 stderr bytes and exit code 7 all captured; `native-windows-x86_64-sandbox-f79b532.json` |
| The committed stores reproduce and the executor confines on a foreign clean host | EXECUTED | GitHub-hosted windows-2022, run 39291600926 at `0137179`: both stores matched byte for byte, the seed artifact exited 40 with flags 0; `native-windows-ci-sandbox-0137179.json` |
| `xax_result` | UNIMPLEMENTED | needs session state; structured `unsupported` |
| A novel computation is constructed, built, and executed through MCP | UNIMPLEMENTED | the pieces exist separately (construct: committed sandbox carrier; build/execute: seed edit), but no recorded session constructs a novel program, builds it and executes it; the typed I/O contract is missing |
| Sandbox isolation and resource limits (Linux) | UNIMPLEMENTED | Windows AppContainer + job object only; no namespaces, seccomp or rlimits; docs/NATIVE.md B3 |
| Streamable HTTP transport | UNIMPLEMENTED | STDIO only |

The MCP latencies are tool round trips on one shared host. They are not XAX R4 generated-code benchmarks, and they
are not the deferred AI-token efficiency milestone. The chain measurements include the native compiler child
process; the server's own handling is sub-millisecond.

## Historical Python adapter (0.1.0 - 0.5.1)

These claims were executed by the retired Python server and are kept for provenance and for the porting work. They
are not claims about the 0.7.0 native server.

| Claim | Label | Evidence |
|---|---|---|
| Python adapter constructed, built, and executed novel computations on Linux and Windows | EXECUTED | `docs/evidence/e2e-*-0.5.1.json`, `e2e-windows-x86_64-warm-in-process-unreleased-44b5f3c.json`, and the historical tests in git history |
| Python sandbox denied filesystem/network access and enforced limits | EXECUTED | `tests/test_security.py` in git history |
| Warm-server start-up: first construct+build+execute about 0.2 s | MEASURED | `docs/evidence/*-0.5.1.json`; `docs/PERFORMANCE.md` (historical) |
| Codex/Claude registration and MCP Inspector | STRUCTURAL | `docs/HOSTS.md` (historical); no model-driven session |

Do not reinterpret those runs as evidence for the native server. The native server's compiler-backed tools are a
narrow prototype, only its Windows execution path runs anything, and that path has not been reviewed as a security
boundary.

Historical 0.9 clean-package evidence: [fresh native-only extraction](evidence/native-windows-clean-package-20261027.json), 28 checks with empty runtime PATH; [raw round trips](evidence/native-windows-roundtrips-20261027.json). These files do not alter historical records.

[Windows CI run 40451172993](https://github.com/MrxSiN/XAX-MCP/actions/runs/40451172993) at implementation commit a9d285dee197864e17351bbf61801cc881dcaa0f passed every job step. [Recorded run/jobs/artifact identities](evidence/native-windows-ci-rebuild-40451172993.json) preserve the clean-run scope. [Oversized-line rejection and resynchronization](evidence/native-windows-oversize-20261027.json) is an additional local EXECUTED check.
