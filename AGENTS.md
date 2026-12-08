# Tyne Dart SDK: guide for agents and contributors

This is the Dart SDK of [Tyne](https://github.com/tyne-chat/tyne), a fork of Fluxer's
[dart_sdk](https://github.com/fluxerapp/dart_sdk), used by the mobile client
[tyne-chat/tyne-mobile](https://github.com/tyne-chat/tyne-mobile) as its `dart_sdk` submodule. The
working branch is `tyne`. Issues live on `tyne-chat/tyne`.

If you change something this file describes, update it in the same commit. Do not add a `CLAUDE.md`
or `GEMINI.md` to the repository: both tools read this file.

## Almost everything here is generated

Everything under `lib/` is generated from the Tyne server's OpenAPI spec, except
`lib/gateway_client/` and `lib/gateway.dart`, and upstream's REST parsing on a worker isolate
(`lib/rest_client/`, exported by `lib/rest.dart`), which upstream writes by hand and the
regeneration keeps (tyne-chat/tyne#958). That includes `lib/models/**`, every `*_api.dart`,
`lib/export.dart`, `lib/fluxer_client.dart` and every `*.g.dart`.

`lib/constants/` and `lib/constants.dart` (permission bits, message and user flags, gateway constants,
limit keys) are generated too, from the server's `packages/constants`: upstream generates them from
upstream's server (`scripts/constants_sdk.sh`, from 5d68c58b), the fork from the Tyne server, so the
fork's own permission bits (server commands) and user flags (`IMPORTED`) are in `PermissionBits` and
`UserFlagBits` and in their `all` masks (tyne-chat/tyne#1174). To add or change one, change
`packages/constants` in the server repository and regenerate. `lib/gateway_client/gateway_opcodes.dart`
is written by the same step, from the server's gateway opcodes.

- **Never edit generated files by hand**, not even "just one field" or "just to fix the build": the
  next regeneration or rebase deletes the edit. "I edited the model" is never a valid description of
  a change under `lib/models`.
- **Never create files or folders under `lib/`** outside `lib/gateway_client/`: regeneration deletes
  everything else there.
- **`lib/gateway_client/`** is the only place for hand-written code: gateway payloads and connection
  logic, which the OpenAPI spec does not describe. Helpers, extensions and convenience wrappers belong
  in the mobile app, not here.
- In a merge or rebase conflict on a generated file, do not merge the two sides: take upstream's
  version and regenerate.

## The fork's gateway code

- **Skipped items are reported.** The parser drops list items and embedded objects it cannot parse;
  each such `catch` calls `ForkGatewayParseSkips.report` (`lib/gateway_client/fork_parse_skips.dart`)
  in a one-line `// Fork:` call, and the app logs the reports (tyne-chat/tyne#193). Keep the calls
  when resolving conflicts, and add one to any new catch upstream adds that skips something. The app
  sets the handler in its main isolate only, so gateway data parsed in another isolate goes through
  `ForkGatewayParseSkips.isolateRun` instead of `Isolate.run`, which reports the skips again in the
  caller (the `gateway-frame` worker, tyne-chat/tyne#957). Tests: `test/gateway/fork_parse_skips_test.dart`
  and `fork_parse_skips_worker_test.dart`.

- **READY's `fork_dm_threads`** (tyne-chat/tyne#699) stays raw on `ReadyEvent.forkDmThreads` for the
  app (`test/gateway/fork_ready_dm_threads_test.dart`).

## Changing the SDK

To add or change a field, model, endpoint or parameter:

1. In the server repository, change the Zod schema (`packages/schema/src/domains/...`) or the
   route's `OpenAPI({...})` metadata, and run `pnpm openapi:generate`.
2. Regenerate this SDK from that spec with the maintainers' regeneration script (`regen_dart_sdk.sh`).
   Do not run upstream's `scripts/openapi_sdk.sh regenerate`: it commits and pushes to `main`.
3. Adapt the mobile app to the generated types.

Commit and push in that order: the server repository, then this SDK, then tyne-mobile, whose
submodule pointer must name an SDK commit that is already pushed.

The regeneration script writes `.fork-openapi.json` (the spec the SDK was generated from),
`.fork-openapi-source` and `.fork-constants.json` (the server's constants the SDK's constants were
generated from); never edit any of them. The stored spec exists because the same API can be written
in more than one key order and the generator follows that order, so a server rebase alone must not
change the SDK. Its `--check` mode, which needs a clean tree, fails if regenerating from the stored
spec does not reproduce `lib/` exactly (a generated file was edited by hand) or if the stored spec is
no longer the same API as today's (the API changed: regenerate and commit), and likewise if the server's
constants changed since they were stored.

## Tests and checks

- Tests for a new or changed model go in `test/serialization/fork_model_roundtrip_test.dart` and
  assert only fields the generated model declares. Upstream's `model_roundtrip_test.dart` stays as
  upstream has it, so it cannot conflict on rebase.
- `test/serialization/fork_spec_contract_test.dart` builds a sample of every model from `.fork-openapi.json`, with
  every optional field filled in, and parses it. The generator can write valid Dart with a wrong type
  (tyne-chat/tyne#454), and the roundtrip tests cannot see that, because their JSON is written by hand. If it
  fails after a regeneration, keep the last good SDK and open an issue. `knownMismatches` is only for models
  the app cannot meet, each with its reason; an entry that starts to parse fails the test.
- Before committing: `dart analyze && dart test` (the nightly rebase gate runs the same).
