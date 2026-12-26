# Current tool surface — 0.10.0

Since 2026-12-25 the default server is gen10: gen9's tools, built with XAX release 0061. Only
`xax_capabilities`' `xax.pinned_commit` changed ([record](XAX_PIN_RELEASE_0061_20261225.md)).

Earlier on 2026-12-25 the default server was gen9: gen8's tools, built with XAX release 0060. Only
`xax_capabilities`' `xax.pinned_commit` changed ([record](XAX_PIN_RELEASE_0060_20261225.md)).

From 2026-12-18 the default server was gen8: gen7's tools, built with XAX release 0057. Only
`xax_capabilities`' `xax.pinned_commit` changed ([record](XAX_PIN_RELEASE_0057_20261218.md)).

From 2026-12-06 the default server was gen7: gen6's tools, built with XAX release 0052. Only
`xax_capabilities`' `xax.pinned_commit` changed ([record](XAX_PIN_RELEASE_0052_20261206.md)).

Since 2026-12-03 the default server is gen6: gen5's tools, built with XAX release 0049. Only
`xax_capabilities`' `xax.pinned_commit` changed ([record](XAX_PIN_RELEASE_0049_20261203.md)).

Since 2026-11-29 the default server is gen5: gen4's tools, with `xax_construct` and `xax_transaction` also accepting a
native xaxc batch ([contract](NATIVE_BATCHES_20261129.md)). The tool schemas are unchanged, so their descriptions
still name only `XAXEDIT1`.

Since 2026-11-15 the default server is gen4: gen3's tools, with `xax_build` and `xax_construct` also covering
android-libxposed module stores ([contract](NATIVE_ANDROID_LIBXPOSED_20261115.md)). The tool schemas are unchanged.

Gen3 validates host-configured compiler/store/work paths before every compiler-backed
tool. Unsafe configured names return `unsafe_host_path` before scratch leasing or
compiler work. See [path policy and remaining race boundaries](NATIVE_HOST_PATH_GUARD.md).

The exact emitted schema is [tools-v2.json](../schemas/tools-v2.json). Input JSON is transport; canonical semantic
stores are source. Every tool rejects unsupported properties. Rights come from host launch configuration.

| Tool | Input | Native behavior |
|---|---|---|
| `xax_capabilities` | `{}` | Identity, pinned compiler contract, target/input/result modes, rights, limits and maturity |
| `xax_workspace` | `{}` | Describe the single host workspace, root, bytes, first function CID |
| `xax_query` | `{}` | Same bounded native inspection; first function is CID-ordered, not necessarily entry |
| `xax_construct` | `{"record":"<hex XAXEDIT1 record or xaxc batch>"}` | Native exact-root edit, candidate verification, atomic publication |
| `xax_transaction` | `{"record":"<hex XAXEDIT1 record or xaxc batch>"}` | Same verified transaction path |
| `xax_build` | `{}` | Native resolve/build current source; exact root, artifact byte count and provenance hex |
| `xax_execute` | Optional `stdin_hex`, `args` | Rebuild current authorized artifact; binary stdin + EOF, argv excluding argv[0], separate exact byte streams and actual resources in AppContainer/job |
| `xax_result` | Schema-described handle request | Unsupported; fails closed |

`record` is hexadecimal transport capped by the schema and native request bounds. Every public mutation must carry
a nonzero exact expected root (for a batch, its `R` line); native edit checks freshness. Upstream defines `XAXEDIT1`
and the batch form; the server only checks the first bytes (`XAXEDIT1` or `R `) and does not
implement graph semantics. No JSON `xax-construct-v1` decoder is needed or supported in this preview.

Queries inspect at most 65,536 native bytes. No generic graph queries, paging, scoped workspace lifecycle or monotonic
generation are claimed. `ws_0` is a descriptive label, not an accepted object capability. One process owns an exclusive
OS lease on compiler scratch until exit; another gets `workspace_busy` and may retry.

Results use MCP text plus matching `structuredContent` and `isError`. Native compiler failures are compact existing
adapter codes such as `transaction_rejected`; detailed structured verifier neighborhoods are not yet transported.
Zero expected roots and malformed/unknown arguments return `invalid_request`; missing grants return
`denied_capability`. Execution exhaustion/setup/transport/measurement/cleanup errors
set `ok: false` and `isError: true`; a nonzero child exit remains an observed result.
See [execution bounds and usage](NATIVE_EXECUTION_INCREMENT.md). General typed entry
layouts, environment/effects overrides, per-call quotas and artifact selection remain
unsupported. Passing path text as an argument grants no filesystem capability.

For example, call `xax_execute` with
`{"stdin_hex":"00ff0a","args":["","one two","Unicode Ω"]}` after host authorization
and MCP initialization. Omitted fields or `{}` preserve empty stdin/no extra argv.
The child receives physical EOF, not a sentinel byte. Capture hex is binary data;
decode it according to the application protocol, not as JSON-RPC or assumed UTF-8.

The earlier 0.9 schema upgrade changed `xax_construct` from the obsolete `{request: ...}` prototype to `{record: ...}`. Clients
must rediscover schemas. Its `idempotentHint` is false. The constant `generation:1` response was removed; compare roots.
