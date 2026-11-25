---
upstream_repo: "https://github.com/charmbracelet/bubbles"
pinned_revision: "0c1a491"
import_mode: "submodule"
upstream_submodule_path: "vendor/bubbles/"
---

# Porting Parity

## Upstream Source of Truth

- Repository: `https://github.com/charmbracelet/bubbles`
- Pinned revision: `0c1a491` (v2.2.2)
- Port baseline: v2.2.2 (fully ported)
- Release plan: [plans/vendor-v2.2.2.md](../plans/vendor-v2.2.2.md)
- Import mode: `submodule`
- Upstream path: `vendor/bubbles/`

## Parity Scope

All 14 modules from the v2.1.1 baseline are ported, plus the `tree/` bubble
introduced in v2.2.2. Modules whose upstream behavior did not change in v2.2.2
keep their v2.1.1 note; everything else is aligned to the current pin.

| Upstream Module | Crystal Target | Status | Tests | Notes |
|-----------------|----------------|--------|-------|-------|
| `textinput/` | `src/bubbles/textinput.cr` | ✅ Ported | 32 | v2.2.2 delta |
| `textarea/` | `src/bubbles/textarea.cr` | ✅ Ported | 117 | v2.2.2 selection/copy + 6 bug fixes |
| `list/` | `src/bubbles/list.cr` | ✅ Ported | 11 | v2.2.2 delta |
| `spinner/` | `src/bubbles/spinner.cr` | ✅ Ported | 3 | v2.1.1 — exact `time.Second / N` frame intervals |
| `progress/` | `src/bubbles/progress.cr` | ✅ Ported | 10 | v2.2.2 delta |
| `viewport/` | `src/bubbles/viewport.cr` | ✅ Ported | 39 | v2.2.2 delta + 3 bug fixes; upstream goldens match |
| `filepicker/` | `src/bubbles/filepicker.cr` | ✅ Ported | 13 | v2.2.2 delta |
| `help/` | `src/bubbles/help.cr` | ✅ Ported | 4 | v2.2.2 delta — golden files shared with Go |
| `cursor/` | `src/bubbles/cursor.cr` | ✅ Ported | 25 | v2.1.1 |
| `key/` | `src/bubbles/key.cr` | ✅ Ported | 12 | v2.1.1 |
| `paginator/` | `src/bubbles/paginator.cr` | ✅ Ported | 11 | v2.2.2 delta |
| `timer/` | `src/bubbles/timer.cr` | ✅ Ported | 20 | v2.2.2 delta — Go duration formatting |
| `stopwatch/` | `src/bubbles/stopwatch.cr` | ✅ Ported | 14 | v2.2.2 delta — Go duration formatting |
| `table/` | `src/bubbles/table.cr` | ✅ Ported | 34 | v2.2.2 delta |
| `tree/` | `src/bubbles/tree.cr` | ✅ Ported | 10 | New in v2.2.2 — upstream goldens match |

## Test Parity

| Component | Go Tests | Crystal Tests | Status |
|-----------|----------|---------------|--------|
| textarea | 30 | 117 | ✅ All ported + strengthened |
| viewport | 13 | 39 | ✅ All ported — every subtest + 14 upstream goldens |
| textinput | 4 | 32 | ✅ All ported + extra coverage |
| table | 33 | 34 | ✅ All ported (golden files shared) |
| list | 5 | 11 | ✅ All ported |
| filepicker | 0 | 13 | ✅ No Go tests, Crystal coverage |
| help | 3 | 4 | ✅ Golden-driven |
| cursor | 1 | 25 | ✅ All ported + extra coverage |
| key | — | 12 | ✅ Covered in spec |
| paginator | 7 | 11 | ✅ All ported |
| stopwatch | 0 | 14 | ✅ No Go tests, Crystal coverage |
| timer | — | 20 | ✅ Covered in spec |
| progress | — | 10 | ✅ Covered in spec |
| spinner | 1 | 3 | ✅ Ported |
| tree | 8 | 10 | ✅ Ported (new in v2.2.2) |

Component rows count the specs for that module; `spec/internal/` adds the
remaining 3 (memoization, runeutil, and Go's `time.Duration` formatting).

**Total: 358 examples, 0 failures, 4 pending** — the pendings are the cases
upstream itself skips or reports as flaky (see
[Parity Ledgers](#parity-ledgers)).

## Parity Ledgers

Three generated manifests under [plans/inventory/](../plans/inventory/) pin what
the pin contains and where each item landed. They are baseline-scoped: the
`# baseline=` header records the commit they were derived from, so bumping
`vendor/bubbles` means regenerating them, not appending to them.

| Ledger | Rows | Statuses | Purpose |
|--------|------|----------|---------|
| `go_source_parity.tsv` | 532 | `mapped` | Every exported Go symbol, mapped to its Crystal file |
| `go_test_parity.tsv` | 206 | `ported` 203 / `skipped` 3 | Every upstream test, mapped to the spec that ports it |
| `go_port_inventory.tsv` | 738 | `ported` 735 / `skipped` 3 | Source **and** tests in one ledger, with per-item notes |

Statuses here are maintained by hand after the generator emits every row as
`missing`; a row is only `mapped`/`ported` once the file it names actually
contains the behaviour. Everything upstream exercises is ported, except the four
cases below — three ledger `skipped` rows plus one pending spec that has no
ledger row:

| Test | Ledger | Why |
|------|--------|-----|
| `table/table_test.go::TestModel_View_CenteredInABox` | `skipped` | `t.Skip()` in Go (`TODO: fix table`) |
| `textinput/textinput_test.go::TestChinesePlaceholder` | `skipped` | flaky in Go |
| `textinput/textinput_test.go::TestPlaceholderTruncate` | `skipped` | flaky in Go |
| `TestModel_View/"Width less than columns"` | none | subtest of `TestModel_View` with `skip: true`; kept as a standalone pending spec |

## Known Deviations

- **Fuzzy matching**: Crystal implements its own fuzzy search algorithm instead
  of importing `sahilm/fuzzy`. `spec/list_filter_spec.cr` pins the result order
  and matched indexes for a differential corpus against `sahilm/fuzzy` v0.1.3
  (the version `vendor/bubbles` pins), sorted and unsorted.

## Verification Commands

```bash
make format      # crystal tool format --check
make lint        # ameba --fix then ameba
make test        # crystal spec

# Parity gates: id-set drift against the pinned vendor tree.
# They default to vendor/bubbles; pass a path (or set GO_PORT_SOURCE_DIR) to
# compare against another checkout.
bash scripts/check_go_source_parity.sh
bash scripts/check_go_test_parity.sh
bash scripts/check_go_port_inventory.sh
```

Each gate fails if the vendor tree exposes an id the manifest does not list, or
the manifest lists an id the vendor tree no longer has — so a submodule bump
turns the gates red until the ledgers are re-derived.
