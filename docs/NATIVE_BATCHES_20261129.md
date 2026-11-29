# Native xaxc batches in xax_transaction and xax_construct (2026-11-29)

Since 2026-11-29 the default server, `native/xax-mcp-native.exe`, is gen5. Gen5 is gen4 with one change:
`xax_transaction` and `xax_construct` accept a native xaxc batch as well as an `XAXEDIT1` record. A batch is the
text XAX's `docs/09_AI_PROTOCOL.md` section 16 defines: `R <root CID>`, `F<n>`, then edits such as
`const N0 41`, or `define` / `replace`. Gen4 refused every batch with "the record is not an XAXEDIT1 transaction".
The compiler pin is unchanged ([`native/xax-dependency.json`](../native/xax-dependency.json)).

## What changed in the server

Gen5 is gen4 plus two native batches, recorded in
[`native/transactions/20261129-native-batches/`](../native/transactions/20261129-native-batches/manifest.json).
Native edit applies each one and native verify accepts each result.

1. `01-record_kind.batch` redefines the record-kind check (F153 in gen4; only the transaction handler calls it). It
   used to accept only the eight bytes `XAXEDIT1`. Now it also accepts records whose first two bytes are `R `.
2. `02-transaction_record_refused.batch` redefines the refusal literal. Anything else is now refused with
   `invalid_request`, "the record is neither an XAXEDIT1 record nor a native batch (R <root>)".

Nothing else changes. The record still has to be at least 41 bytes long. Native `xaxc edit` reads the batch, and
the server publishes the candidate only after native `verify` succeeds.

The server checks for `R ` itself, rather than passing any text to `xaxc edit`. That edit command also
treats other text as a view selector or a rejection record, exits 0 and writes a view, not a store. The server
refuses those inputs before the compiler runs.

## Exact expected root

For a batch, the `R` line is the expected root. `xaxc edit` compares it with the current store's root and rejects
a stale one (`WORKSPACE-EXPECTED-ROOT`). The server then returns `transaction_rejected` and leaves `current.xax`
unchanged. A malformed batch is rejected the same way. A batch with an all-zero root is stale, because no store has
that root.

## Use

Send the batch bytes as hex in `record`, exactly as for `XAXEDIT1`:

```text
R 572f683e22d94efe404b5b73f59b85edfd3e6ccbd2614342fdf58fe66cb61587
F0
const N0 41
```

On `native/xax-mcp-seed.xax` this publishes the same store, byte for byte, as the `XAXEDIT1` record that sets the
same constant (root `8c01664caa5254b17bc4dd1a407d70c922115f482729319791a8aa89c3531e97`). `xax_execute` then exits 41.
Fixtures are in [`tests/native-batch/`](../tests/native-batch/manifest.json). The `windows-native` CI step
"Accept native xaxc batches through the native server" replays the two records and runs this session.

## Known gaps

- The `tools/list` and `xax_capabilities` descriptions still name only `XAXEDIT1`; `schemas/tools-v2.json` is
  unchanged. Changing them means redefining those literal functions and bumping the schema.
- Only `R ` (R then one space) is recognised. Other whitespace after `R` is refused.
- The server version string is still `0.10.0+native`. Release readiness remains false.

Evidence: [native-batches-20261129.json](evidence/native-batches-20261129.json).
