# Aegis

> **Aegis** (Greek: αἰγίς — Zeus's shield) — security daemon for AGNOS.

Aegis is the central security-policy daemon for the AGNOS stack. It records security events from peer subsystems, enforces auto-quarantine when threats cross a configured severity, scans agent binaries and package archives for basic integrity violations, audits database DDL operations, and surfaces aggregate threat statistics.

Consumers: **daimon** (security-policy enforcement), **argonaut** (boot hardening).

## Status

**1.2.3** — current, on cyrius 6.7.24. The public API surface is SemVer-stable:
additions are non-breaking, removals or renames need a major bump. 1.1.x was
the PAM fold (from the agnosys → agnodrm decomposition), toolchain and dependency
refreshes, an append-only NDJSON event sink (1.1.7), and a P(-1) hardening pass
at 1.1.6 (18 findings, [`docs/audit/2026-08-24-audit.md`](docs/audit/2026-08-24-audit.md)).
1.2.2 is the third pass: 21 findings, 20 fixed. They include an aarch64 build
that followed symlinks, IPv6 agents that could never be isolated, and a PAM
parser that disagreed with Linux-PAM. See
[`docs/audit/2026-11-04-audit.md`](docs/audit/2026-11-04-audit.md).
1.2.3 makes the scanners, the event sink and the PAM reads work on agnos, and
the x86_64 release binary the daemon: through 1.2.2 it was the fuzz harness.

Shipped surface: nein firewall integration (`aegis_isolate_agent` /
`aegis_rate_limit_agent` / `aegis_hardened_host` + render/validate wrappers),
JSON serde for all 8 records, sakshi-full structured logging, fixed-cap
ring-buffer events log, boundary-validated API (allowlists on `agent_id`,
`agent_addr`, PAM module / arg / service-name; clamps on every JSON-deserialized
integer; no-follow-symlink scanner and PAM readers), and the `pam_*` surface in
`src/pam.cyr`.

**646 passed / 0 failed** across 127 test groups, on x86_64 and on aarch64 under
qemu, + a fuzz harness over every JSON parser. Live counts and
toolchain/dependency pins are in
[`docs/development/state.md`](docs/development/state.md).

## Quick Start

```sh
cyrius deps                              # resolve dependencies
cyrius build src/main.cyr build/aegis    # compile the daemon
cyrius test tests/aegis.tcyr             # run the test suite
./build/aegis                            # run the daemon (currently prints "aegis ready")
```

The library API lives in `src/lib.cyr`; consumers pull it via `[deps.aegis] modules = ["src/lib.cyr"]` in their own `cyrius.cyml`.

## Library Surface

Records:

| Record | Purpose |
|--------|---------|
| `SecurityEvent` | One reported security event (id, timestamp, kind, source, agent_id, threat_level, description, metadata, resolved). |
| `QuarantineEntry` | One quarantined agent (id, reason, threat_level, linked event ids, optional auto-release-at). |
| `SecurityFinding` / `SecurityScanResult` | A finding within a scan and its containing result. |
| `AegisConfig` | Daemon configuration (scan toggles, max events, auto-release timeout). |
| `DatabaseSecurityPolicy` / `KernelTuningRecommendation` | Database integrity policy and kernel-tuning advice for argonaut. |
| `AegisStats` | Snapshot of aggregate counters. |
| `AegisSecurityDaemon` | Top-level daemon record. |

Enums (integer constants — see `src/lib.cyr`):

- `ThreatLevel` (`THREAT_CRITICAL` … `THREAT_INFO`, lower number = more severe)
- `SecurityEventType` (12 categories)
- `QuarantineAction` (`QA_NONE` sentinel + `SUSPEND` / `TERMINATE` / `ISOLATE` / `RATELIMIT`)
- `ScanType` (`ON_INSTALL` / `ON_EXECUTE` / `PERIODIC` / `MANUAL`)

Daemon API (cstrs for `agent_id` / `event_id` / path parameters):

- Construction & event reporting: `aegis_new`, `aegis_next_id`, `aegis_report_event`
- Event queries: `aegis_recent_events`, `aegis_events_for_agent`, `aegis_events_by_threat`, `aegis_unresolved_events`, `aegis_resolve_event`
- Threat counting: `aegis_threat_count`, `aegis_total_events`, `aegis_unresolved_count`
- Quarantine: `aegis_quarantine_agent`, `aegis_release_agent`, `aegis_is_quarantined`, `aegis_get_quarantine`, `aegis_quarantined_agents`, `aegis_check_auto_releases`
- Scanning: `aegis_scan_agent`, `aegis_scan_package`
- Database surface: `aegis_check_database_integrity`, `aegis_audit_ddl_operation`, `aegis_report_database_access_violation`, `aegis_database_kernel_recommendations`
- Stats: `aegis_stats`

Firewall (nein integration — `src/firewall.cyr`, exercised via `QA_ISOLATE` / `QA_RATELIMIT` quarantine actions):

- Builders: `aegis_isolate_agent(agent_id, agent_addr)`, `aegis_rate_limit_agent(agent_id, agent_addr, pps)`, `aegis_hardened_host()`
- Builders return `0` for input nft would not parse as one host: a non-literal address, a prefix other than `/32` / `/128`, or an id that makes no nft table name. IPv6 addresses render `ip6 daddr` / `ip6 saddr`.
- Wrappers: `aegis_firewall_render(fw)` returns `Str*` (nftables source), or `0` for a firewall that does not validate; `aegis_firewall_validate(fw)` returns `0` (ok) / `1` (invalid, including `fw == 0`)

Ring primitive (events log; cap captured at `aegis_new` time — see [ADR 0005](docs/adr/0005-fixed-cap-ring-buffer-events-log.md)):

- `aegis_ring_new`, `aegis_ring_push`, `aegis_ring_get`, `aegis_ring_len`, `aegis_ring_cap`

JSON serde — every record gains `<name>_to_json` / `<name>_from_json` (rendered) plus `<name>_to_json_v` / `<name>_from_json_v` (typed-value tree). Wire format is consumed by daimon / argonaut; field names are snake_case and enum variants are PascalCase. Timestamps are RFC 3339 in UTC. Text that is not UTF-8 (a file name can hold any byte) is written with U+FFFD for each stray byte.

The frozen public surface — **217 public fns**, machine-checkable — lives at [`docs/development/api-surface.snapshot`](docs/development/api-surface.snapshot); CI gates additions and removals against it via [`scripts/check-api-surface.sh`](scripts/check-api-surface.sh). Additions are non-breaking; removals or renames need a major bump.

## Project Layout

```
src/
  lib.cyr        — library surface (records, accessors, daemon API)
  firewall.cyr   — nein firewall builders for QA_ISOLATE / QA_RATELIMIT
  pam.cyr        — PAM surface (folded in from agnosys at 1.1.0)
  main.cyr       — daemon entry point
tests/
  aegis.tcyr     — test suite (cyrius test)
  aegis.bcyr     — benchmarks
  aegis.fcyr     — fuzz harness
docs/
  architecture/  — non-obvious constraints (cyrius-stdlib gotchas surfaced during the port)
  development/   — state.md (live), roadmap.md
  adr/           — Architectural Decision Records
  guides/        — task-oriented how-tos
```

## Documentation

- [`docs/development/state.md`](docs/development/state.md) — live project state (refreshed every release).
- [`docs/development/roadmap.md`](docs/development/roadmap.md) — work ahead, by release line.
- [`docs/adr/`](docs/adr/) — Architectural Decision Records (sentinels, cstr API boundary, integer-array threat counts, hashmap flavor, ring buffer, fail-closed rendering).
- [`docs/architecture/001-cyrius-port-gaps.md`](docs/architecture/001-cyrius-port-gaps.md) — non-obvious cyrius-implementation constraints found during the rust → cyrius port.
- [`docs/doc-health.md`](docs/doc-health.md) — living ledger of doc currency (fresh / stale / archived / open-question), refreshed when docs are touched.
- [`docs/examples/`](docs/examples/) — runnable consumer examples.
- [`bench-history.csv`](bench-history.csv) — perf baseline tracked across versions.

**Local audit**: [`./scripts/audit.sh`](scripts/audit.sh) runs every CI gate one-shot — use before pushing.

## License

GPL-3.0-only. See [LICENSE](LICENSE).
