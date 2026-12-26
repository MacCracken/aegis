# aegis — Current State

> Refreshed every release. CLAUDE.md is preferences/process/procedures
> (durable); this file is **state** (volatile). Historical detail
> lives in [`../../CHANGELOG.md`](../../CHANGELOG.md); decision rationale
> lives in [`../adr/`](../adr/).

## Version

**1.2.3** — cyrius `6.7.18` to `6.7.24`, agnostik `2.0.0` to `2.0.1`, nein
`1.9.1` to `1.9.4`, and repairs (2026-12-24). The scanners, the event sink and
the PAM reads work on agnos, where every one of them refused every file. The
x86_64 asset of each release through 1.2.2 was the fuzz harness; it is the
daemon now, and the release checks it. Text that is not UTF-8 is written with
U+FFFD. `pam_list_sessions` answers Err when `who` fails and
`pam_list_services` when `/etc/pam.d` cannot be read, and the database check
judges a directory that aegis cannot open. An integer outside the i64 range no
longer refuses a whole config. Event metadata is written in the byte order of
its keys. The readers follow the new stdlib: RFC 3339 timestamps with their
offset, and no document with bytes that are not UTF-8. 217-fn surface
unchanged; 646 tests pass on x86_64 and aarch64, 623 on agnos. See CHANGELOG
`[1.2.3]`.

**1.2.2** — third P(-1) hardening pass (2026-11-04), paired with the 1.2.x
minor, plus nein `1.9.0` → `1.9.1` (bote-core `3.8.0` → `3.8.9` at nein's pin).
**21 findings (F-28..F-48): 20 fixed, F-47 deferred to 1.3.x** — see
[`../audit/2026-11-04-audit.md`](../audit/2026-11-04-audit.md). Two HIGH: the
aarch64 build followed symlinks (x86_64 `O_NOFOLLOW` literal), and IPv6 agents
could never be isolated. The firewall builders and `aegis_firewall_render` now
refuse what nft would not parse as one host; the hardened host answers IPv6
neighbour discovery; the event sink refuses symlinks, FIFOs and foreign files;
the PAM parser assembles lines as Linux-PAM does. CI now runs the suite under
qemu-aarch64. 217-fn surface unchanged; 533 tests pass on both arches. See
CHANGELOG `[1.2.2]`.

**1.2.1** — toolchain + dependency refresh (2026-11-03): cyrius pin `6.7.9` →
`6.7.18`; agnostik `1.12.0` → `2.0.0` and nein `1.8.0` → `1.9.0`, each the
latest release, with nein's transitives (bote-core `3.8.0` among them) at
theirs. **Fix**: `aegis_hardened_host()`'s ping rule passed `"icmp"` to
nein's `match_protocol`, which takes `PROTO_*`, so the baseline ruleset has
rendered `meta l4proto unknown …` and been unappliable by nft since 0.9.0;
nein 1.8.2's stricter validation exposed it. All three builders' output now
passes a real `nft -c`. The `*_from_json` readers now refuse duplicate keys
and leading-zero numbers (bayan 1.11.1 in the 6.7.18 stdlib). Zero build
warnings. 217-fn surface and aegis's output unchanged; 428 tests pass. See
CHANGELOG `[1.2.1]`.

**1.2.0** — toolchain + dependency refresh to 6.7.x, and the 1.1.9 build
warnings cleared (2026-11-03): cyrius pin `6.6.20` → `6.7.9`, agnostik `1.7.1` →
`1.12.0`, nein `1.7.1` → `1.8.0` — for each, the latest tag pinned to 6.7.9.
15 deprecated `json_v_obj_get` calls → `bayan_json_v_obj_get_by_cstr`; 4
`streq(str_data(s), c)` → `str_eq_cstr(s, c)` (2 in `src/lib.cyr`, 2 in the
tests). Zero warnings from aegis source. 217-fn surface, wire formats and
ruleset shape unchanged; 428 tests pass. See CHANGELOG `[1.2.0]`.

**1.1.9** — toolchain + dependency refresh (2026-11-03): cyrius pin `6.6.2` →
`6.6.20`, agnostik `1.4.0` → `1.7.1`, nein `1.6.11` → `1.7.1` — for each, the
latest tag pinned to 6.6.20. No aegis source change; the 217-fn surface, every
wire format and the firewall ruleset shape are unchanged; 428 tests pass.
`cyrius.lock` regenerated from the tags. See CHANGELOG `[1.1.9]`.

**1.1.8** — toolchain `6.5.35` → `6.6.2` (2026-09-11): the `Result` value-form
migration (2 files), nein `1.6.10` → `1.6.11`.

**1.1.7** — append-only NDJSON event sink (2026-08-24):
`aegis_set_event_sink` / `aegis_close_event_sink` / `aegis_event_sink_active`
plus the `AEGIS_EVENT_LOG` daemon switch. 214 → 217 public fns, non-breaking.

**1.1.6** — second P(-1) hardening pass (2026-08-24), paired with the 1.1.x minor.
**18 findings (F-10..F-27), all fixed** — see
[`../audit/2026-08-24-audit.md`](../audit/2026-08-24-audit.md). Four HIGH: every
JSON-deserialized timestamp was the `-1` error sentinel (`iso8601_parse` fed a
`Str*` where a cstr is required); PAM rule validation was a denylist that omitted
the TAB/LF render delimiters, making the render path a PAM-stack injection
primitive; `pam_read_service_config` concatenated an unvalidated service name into
a path and opened it blocking; and a partial config document silently disabled
auto-quarantine. The first audit of `src/pam.cyr` — folded in at 1.1.0, it
predated the 2026-05-10 pass and had **zero** test assertions, which is why six of
the findings survived a release. Tests 326 → 414. API snapshot regenerated at 214
fns and renamed version-free. F-8 fully closed (bayan's depth cap landed).

**1.1.5** — toolchain + dependency refresh and manifest cleanup (2026-08-24):
cyrius pin `6.4.66` → `6.5.35`, agnostik `1.3.4` → `1.4.0`, nein `1.6.4` →
`1.6.10`. No aegis behavioural change — the public surface, all wire formats,
and the firewall ruleset shape are unchanged; 326 tests pass. The nein-transitive
workaround carried since 1.1.4 is removed — it was never load-bearing (`cyrius
deps` has walked each dep's own manifest since v5.7.14) and it was pulling
libro's thin `sigil_*` sub-bundles alongside nein's full sigil pin;
cross-bundle duplicate-symbol warnings drop 234 → 2. `cyrius fmt`
changed to in-place-plus-`--check` in 6.5.x, so the fmt gate in `audit.sh` and
`ci.yml` was rewritten. See CHANGELOG `[1.1.5]`.

**1.1.4** — toolchain + dependency refresh (2026-07-17): cyrius pin `6.3.37` → `6.4.66` (clears manifest-pin drift), agnostik `1.3.3` → `1.3.4`, nein `1.5.3` → `1.6.4`. No aegis source changes — the 151-fn surface, all wire formats, and the firewall ruleset shape are byte-for-byte unchanged; 326 tests pass identically. nein 1.6.x's heavier dist-dep closure is absorbed by declaring libro `2.8.2` + bote `3.1.4` (bote-core) as dead-code dist deps and adding their sidecar stdlib (`thread`/`thread_local`/`freelist`/`fs`/`process`/`ct`/`keccak`/`slice`/`sync`) — all DCE-dropped. See CHANGELOG `[1.1.4]` and the earlier 1.1.0–1.1.3 entries for the intervening PAM-decouple and cross-build work.

**1.0.1** — toolchain-refresh patch (2026-06-15): cyrius pin `5.10.34` → `6.2.11`, stdlib `json` → `bayan`, agnostik `1.2.1` → `1.3.1`, nein `1.5.0` → `1.5.3`. No aegis source changes — the 151-fn surface, all wire formats, and the firewall ruleset shape are byte-for-byte unchanged; 326 tests + fuzz pass identically.

**1.0.0** — first stable (2026-05-10). The 151-fn public API surface is the SemVer-stable contract; additions non-breaking, removals/renames need a major bump. No new functionality at the cut — freezes the surface built across 0.5.0 → 0.9.5: nein firewall integration, JSON serde for all 8 records, sakshi-full structured logging, fixed-cap ring-buffer events log, boundary-validated API (whitelist on `agent_id` + `agent_addr`; clamps on JSON config; no-follow-symlink scanner). All 9 P(-1) audit findings closed (F-8 has a partial fix with the deeper depth-cap tracked as `lib/json.cyr` upstream). Two pre-1.0 `### Breaking` contract changes shipped along the way (0.9.4 quarantine-API whitelist; 0.9.5 scanner-no-follow). Tests **326 passed / 0 failed** across 92 groups + 1000-iter fuzz. Sign-off checklist verified: audit green, snapshot matches, doc-health zero stale, ADRs Accepted, example consumer builds and runs.

## Toolchain

- **Cyrius pin**: `6.7.24` (in `cyrius.cyml [package].cyrius`). Bumped from
  `6.7.18` at 1.2.3 (`6.7.9` at 1.2.1, `6.6.20` at 1.2.0, `6.6.2` at 1.1.9).
  Behaviours that matter to this repo:
  - **bayan 1.11.7 refuses a document** with a duplicate key or a leading-zero
    number (since 6.7.18), and since 6.7.24 one with bytes that are not UTF-8,
    a raw control byte in a string, or a number past the f64 range. Every
    aegis `*_from_json` returns 0 for them. An integer from 2^63 to 2^64-1 is a
    type of its own there, which `_aegis_jv_is_int` and `_aegis_jv_num` handle;
    a larger one is a float, and so is `-0`.
  - **`iso8601_parse` is strict RFC 3339** (6.7.24): it applies the offset, and
    answers -1 for a timestamp with no zone or a date that does not exist.
  - **The stdlib has no `sys_fstat` on agnos** (-ENOSYS), and `sys_open` takes
    other arguments there. aegis opens with `file_open`, and uses `lstat` or a
    seek where it would ask `fstat`.
  - **DCE compacts** on x86_64 and agnos: the daemon's `CYRIUS_DCE=1` build is
    45,752 bytes on both (676,784 on x86_64 at 1.2.2). On aarch64 dead code is
    only NOP-filled, so it is 2,556,600 bytes.
  - **A `path` override is used only in local mode** (6.7.6). A default
    `cyrius deps` / build resolves the tag and prints a hint naming the
    sibling checkouts it skipped; `CYRIUS_LOCAL=1` (or `--local`) builds
    them. `cyrius deps --locked` resolves, writes nothing, and fails on any
    difference from the committed lock.
  - **6.7.x language changes, checked against aegis source and found empty**:
    `!` is a real operator (6.7.3; the lexer used to drop it), `trait` /
    `const` / `do` / `dyn` / `true` / `false` are reserved (6.7.0 – 6.7.8),
    and unary `-` / `~` on a constant binds before a following literal
    operator (6.7.9).
  - **`cyrius fmt <file>` rewrites in place and prints nothing** (6.5.x). The
    non-mutating gate is `cyrius fmt --check <file>`. `scripts/audit.sh` and
    `ci.yml` use `--check`.
  - **A redefined fn binds every call to its LAST definition** (6.6.20). The
    build reports zero duplicate-fn warnings, so this changes nothing here
    today; a duplicate that appears later is worth reading, not ignoring.
  - **Consumers declare their own stdlib leaves** (6.6.18). Dep sidecars are
    now compile-derived, and nein's shrank to `syscalls`; aegis's 19 declared
    leaves already cover its includes.
  - The pin is past **6.6.6**, the floor for a PE build's `O_APPEND` to append
    rather than overwrite. aegis ships no PE target; the event sink's
    restart-append path was re-verified at 1.1.9 anyway.
- **Build warnings on 6.7.24**: one, in every build and none from aegis source:
  `./lib/ shadows version-pinned … sigil 3.14.10 (pinned: 3.14.9)`. nein 1.9.4
  pins sigil 3.14.10 and the toolchain bundles 3.14.9. aegis calls nothing in
  sigil. It goes away when the two agree. `cyrius lib sync --full`, which the
  warning suggests, is not the repair: it vendors the whole stdlib and
  rewrites `cyrius.lock`.
- **CI**: [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) — toolchain install, `cyrius deps`, syntax check (`--with-deps`), fmt (`--check`), lint, vet, **api-surface drift gate** (0.9.2+), DCE build, ELF check, aarch64 cross-build (best-effort), agnos build of the daemon and the suite (1.2.3+, compile only), smoke, full test suite, the test suite again on aarch64 under qemu-user (1.2.2+), fuzz, benchmarks, security pattern scan, doc + version-consistency gates.
- **Release**: [`.github/workflows/release.yml`](../../.github/workflows/release.yml) — runs CI, verifies tag matches `VERSION`, builds x86_64 + aarch64 (best-effort), checks that both binaries are the daemon (1.2.3+), packages source tarball + `aegis-<ver>-lib.cyr` + binaries + `SHA256SUMS`. `0.x` tags ship as prerelease.
- **Local one-shot**: [`scripts/audit.sh`](../../scripts/audit.sh) — every CI gate locally.

## Source

- `src/lib.cyr` — core library: 4 enums, 9 records, 22 daemon API methods, JSON serde for all 8 records, sakshi-full logging on 10 mutating entry points (debug construction gated behind `_aegis_log_want_debug` since 1.1.6), fixed-cap ring buffer for the events log, agnostik-backed v4 UUID event IDs.
- `src/firewall.cyr` — nein integration. Three public builders (`aegis_isolate_agent`, `aegis_rate_limit_agent`, `aegis_hardened_host`) + `aegis_firewall_render` / `aegis_firewall_validate` wrappers. Standalone surface — not coupled to `QuarantineEntry`; consumers (daimon) decide when to call the builder based on the `QuarantineAction` they read from the entry.
- `src/pam.cyr` — PAM surface, folded in from agnosys during the agnosys → agnodrm decomposition (1.1.0). 63 public fns. Parses `/etc/passwd`, `/etc/pam.d/*` and `who` output; audited for the first time at 1.1.6, which added allowlist validation on module / arg / service-name, `O_NOFOLLOW` on every open, fail-closed rendering, and support for the `-` type prefix and bracketed control form that real PAM configs use.
- `src/main.cyr` — thin daemon entry: `alloc_init`, sakshi level config, opens the NDJSON sink when `AEGIS_EVENT_LOG` is set, prints `"aegis ready"` and exits — there is no run loop yet (roadmap 1.3.x). Includes `lib.cyr`, `firewall.cyr`, and `pam.cyr`.

The 1.2.2 audit pass changed how each seam treats hostile input:
- Opens use the stdlib's per-arch `O_NOFOLLOW`.
- Scan paths are checked with lstat, and non-regular files are findings.
- The firewall builders accept only what nft parses as one host.
- The sink refuses symlinks, FIFOs and files it does not own alone.
- PAM lines are assembled the way Linux-PAM's `pam_line.c` assembles them.

At 1.2.3 the same seams got an agnos form, every string that goes into a record
passes `_aegis_utf8` on its way into the JSON, and a read that fails is an Err
in `src/pam.cyr`, never an empty list. The database check asks `stat` and opens
nothing.

**Allocator note for consumers**: aegis never calls `free`, and the default bump
allocator's `free` is a no-op. Steady-state memory tracks *total events reported*,
not the ring's capacity — [ADR 0005](../adr/0005-fixed-cap-ring-buffer-events-log.md)
bounds CPU and live-set size, not process RSS.

## Tests / fuzz / bench

| Harness | Status |
|---------|--------|
| `tests/aegis.tcyr` | **646 passed / 0 failed** across 127 test groups on 6.7.24, on x86_64 and under qemu-aarch64 (533/118 at 1.2.2). The `--agnos` build has 623 of them and passed on the agnos 1.58.2 kernel in QEMU, run by hand (roadmap 1.4.x has the commands). The 9 groups added at 1.2.3 cover timestamps, integers past 2^63-1, text that is not UTF-8, the order of metadata, a failing `who`, an unreadable service directory, the three PAM reads on files of known content and on the host's own, and a data directory that cannot be opened. The 13 groups added at 1.2.2 cover F-28..F-46, and each was confirmed to fail against the 1.2.1 sources. 12 groups added at 1.1.6 cover F-10..F-27; `src/pam.cyr` entered the test TU at 1.1.6 with 7 dedicated groups after having zero assertions. |
| `tests/aegis.fcyr` | Real fuzz: 1000 random-byte iterations + ~30 curated edge-case JSON inputs through all 8 record-from-json parsers, and since 1.2.3 20,000 findings with random text that must read back. Runs in ~0.2 s. |
| `tests/aegis.bcyr` | 3 benches on 6.7.24: `aegis_next_id` 895 ns, `security_event_new` 1.446 µs, `aegis_report_event` 1.516 µs (lowest average of nine runs, 50–100k iter). 1.2.2, run in turn with it, took 969 ns, 1.570 and 1.641 µs, where its own release row has 851 ns, 2.422 and 2.499 µs. Compare rows measured together only. 6.5.x's harness subtracts a measured timer floor, so these are not comparable to pre-1.1.5 rows. History in [`bench-history.csv`](../../bench-history.csv). |

## Dependencies

`cyrius.cyml` is a build manifest and holds declarations only; this section is
where the rationale lives. A `[deps.X]` stanza carrying both `path` and `tag`
builds the **tag** by default and the local sibling checkout only in local
mode (`CYRIUS_LOCAL=1`, since 6.7.6; before that the sibling shadowed the tag
outright) —
CI has no siblings and resolves the tag, so both must stay correct.

Direct (declared in `cyrius.cyml`):

- **stdlib** — the 19 modules aegis source includes: `string`, `fmt`, `alloc`,
  `vec`, `str`, `syscalls`, `io`, `args`, `assert`, `tagged`, `chrono`,
  `hashmap`, `bench`, `fnptr`, `sakshi`, `bayan`, `random`, `process`, `fs`
  (`bayan` re-exports the `json_v_*` value API; `process` and `fs` are
  included directly by `src/pam.cyr`). The invariant: every
  `include "lib/X.cyr"` in `src/` must have its `X` declared here — a module
  that only arrives via a dep's `.deps` sidecar is a dependency on that dep's
  packaging, not a declaration. Seven transitive-only entries added at 1.1.4
  (`thread`, `thread_local`, `freelist`, `ct`, `keccak`, `slice`, `sync`) were
  removed at 1.1.5; `cyrius deps` reads the dist bundles' sidecars itself.
- **agnostik (v2.0.1)** — `src/types.cyr` for `agent_id_new` (UUID v4 over
  `getrandom`); `src/error.cyr` for `stik_err_invalid_argument` /
  `stik_err_io`, the two constructors aegis's PAM path invokes. `lib/agnostik_*.cyr`
  is resolved by `cyrius deps` — not committed.
- **nein (v1.9.4)** — `dist/nein.cyr` single-file bundle (`firewall_*` /
  `table_*` / `chain_*` / `rule_*` / `match_*` / `verdict_*` API + constants).
  Used by `src/firewall.cyr` to build nftables rulesets for `QA_ISOLATE` /
  `QA_RATELIMIT` quarantine actions and the hardened-host baseline.

Transitive (resolved from nein's manifest, **not declared by aegis**):

nein 1.9.4 pins its own audit-chain and MCP deps — libro `2.15.0`, majra
`2.13.1`, bote-core `3.9.0`, sigil `3.14.10`, patra `1.17.3` — and
`cyrius deps` walks that graph. libro asks for sigil `3.14.9`; nein's pin is
resolved first and is used. None is referenced by aegis source; all are
DCE-stripped. Bumping them is nein's call: aegis deliberately declares none of
them, so they resolve exactly at nein's pin.
`cyrius.lock` commit-pins all seven. aegis declared libro and bote directly at 1.1.4 as a
workaround for a source-graph walk that `cyrius deps` had not done since
v5.7.14 anyway; the declarations' only real effect was to pin aegis's own libro
alongside nein's, dragging libro's thin `sigil_*` sub-bundles into the same
translation unit as nein's full `sigil` pin. Removed at 1.1.5: 234 → 2
duplicate-symbol warnings.

## Consumers

- **chakshu** (0.8.0+) reads the NDJSON event stream (`AEGIS_EVENT_LOG`,
  since 1.1.7) with `shu --watch`. It consumes the file, not the library.
- **No consumer links `src/lib.cyr` yet.** daimon and argonaut are the planned
  ones; they pull it via `[deps.aegis]` once they're ready.

## API surface

[`api-surface.snapshot`](api-surface.snapshot) holds the frozen public surface —
**217 public fns** (148 `lib` + 63 `pam` + 5 `firewall` + 1 `main`), regenerated
at 1.1.7 for the three event-sink fns (214 at 1.1.6). It was stale at 151 fns from 1.0.0 until then: the 1.1.0 PAM fold added
its symbols without a snapshot update, and the drift gate passes additions
silently because they are non-breaking under SemVer, so nothing forced the issue.

Renamed from `api-surface-1.0.snapshot` at 1.1.6 — the file holds the *current*
frozen surface, not the v1.0 one, and a version number in the filename guarantees
the label goes stale again.

The contract is unchanged: additions are non-breaking, removals and renames need
a major bump. The gate is [`scripts/check-api-surface.sh`](../../scripts/check-api-surface.sh);
intentional additions regenerate with `--update` and commit in the same PR.

## Next

See [`roadmap.md`](roadmap.md), organised by release line:
- **1.3.x** — a daemon run loop (`src/main.cyr` reports nothing of its own yet), and
  the PAM grammar coverage deferred as F-47.
- **1.4.x** — what is left on agnos: the suite in CI, files on FAT / exFAT
  volumes, directory modes, and a source for logged-in sessions.
- **1.x** — work that waits on a consumer: a real downstream consumer linking
  `src/lib.cyr` (daimon or argonaut; `docs/examples/basic_consumer.cyr` is the
  stand-in), the F-6 fd hand-off, and trace-ID propagation.
