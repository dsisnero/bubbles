# Lipgloss Issue #1: table/viewport parity gaps around lipgloss rendering

**Issue ID:** lipgloss.1
**Priority:** High (was) — **Status:** RESOLVED in this repo
**Component:** `lib/lipgloss`, `src/bubbles/table.cr`, `src/bubbles/viewport.cr`
**Related to:** table Go-golden parity specs

## Status

Closed. This file started as the blocker for `list` after the local lipgloss
shim was removed in favour of the shard, then tracked the table/viewport
rendering gaps that remained. None are left open:

- `lib/lipgloss` exposes everything `list`, `table` and `viewport` call; the
  `src/lipgloss.cr` shim is gone.
- `TestModel_RenderRow_AnsiWidth`, `TestTableAlignment` (both border cases) and
  `TestModel_View` are ported, un-pended and green in `spec/table_spec.cr`,
  compared byte-for-byte against the upstream `testdata/TestTableAlignment`
  goldens. The only `TestModel_View` case that is not compared is upstream's own
  `skip: true` `"Width less than columns"` subtest, which is a pending spec
  here for the same reason.
- The crash this issue originally chased was in `Bubbles::Table.with_styles`
  (host repo), not in lipgloss rendering. Fixed there.

Nothing in this issue needs a change to the shard, so it is kept only as the
record of what was ruled out. A separate, real lipgloss discrepancy exists in
`bubbletea.cr` (`shards_issues/lipgloss.1.md`): indexed colours are rendered as
truecolor under the `TrueColor` profile. That one is invisible under the `NoTTY`
captures these specs use, which is why table goldens match regardless of it.

## References

- `spec/table_spec.cr` — `TestModel_RenderRow_AnsiWidth`, `TestTableAlignment`,
  `TestModel_View`
- `vendor/bubbles/table/testdata/TestTableAlignment/*.golden` — the upstream
  snapshots the specs compare against byte-for-byte
- `src/bubbles/table.cr` — `with_styles` option application (the actual bug)
- `src/bubbles/viewport.cr` — ANSI clipping used by table cells
