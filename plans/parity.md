# Parity Plan: Bubbles (Go → Crystal)

- Upstream: [charmbracelet/bubbles](https://github.com/charmbracelet/bubbles) at
  `v2.2.2`
- Pinned: `vendor/bubbles/` at `0c1a491` (v2.2.2)
- Status: `358 examples, 0 failures, 0 errors, 4 pending` — released as v2.2.2

**Vendor delta:** `v2.1.1 -> v2.2.2` is planned in
[vendor-v2.2.2.md](vendor-v2.2.2.md) — the new `tree` bubble, textarea
selection/copy, and the remaining component deltas.

## Where we are

- **Released:** `v2.2.2`, tag matching upstream `charmbracelet/bubbles`
  v2.2.2 (`0c1a491`). The tag includes the tree bubble, textarea
  selection/copy, all v2.2.2 component deltas, the viewport highlight fix,
  locally recorded GIFs, and the post-release fixes folded into the same tag on
  2026-11-28 (textarea layout cost, Go duration and spinner timing, clipboard
  paste, help separator bytes). Upstream has not tagged anything newer, so the
  release number stays aligned with it.
- **Dependency stack verified:** ultraviolet **1.1.11**, ansi **`bd66c99`**
  (the walk fix plus a vendored uax29 grapheme splitter, which drops the
  `textseg` requirement from this path; `1.1.11` is the ultraviolet release the
  `bubbletea.cr` pin resolves to), colorprofile 0.1.1, lipgloss **2.1.1**,
  harmonica 0.8.0, nucleoc `2c8222`, similar `52cfbb2`, bubbletea **2.1.2**,
  and `dsisnero/terminfo` 0.8.2 (the old `docelic/terminfo` repository is gone).
  `shards install` succeeds from scratch with this stack and the suite is green
  on it.
- **Consumes the `bubbletea` v2.1.2 port.** `shards update` now resolves
  bubbletea 2.1.2 (renderer parks its ticker while idle; redraw decisions for
  empty/tall/resized views) and pulls lipgloss 2.1.1 with it. The component
  suite is green on both: 358 examples, 4 pending. One spec had to move —
  `spec/help_spec.cr`'s separator-padding case had baked in lipgloss's old
  indexed-colour bug (truecolor `48;2;0;205;0`); it now asserts Go's exact bytes
  `\e[30;42m   `, the same string `vendor/bubbles/help/help_test.go:64` checks.
  lipgloss 2.1.1 also removed the `Lipgloss::Style.join_horizontal` /
  `join_vertical` aliases, so `tree` now calls the module functions
  (`Lipgloss.join_*`), which is what Go's `lipgloss.Join*` are.
- **Consumer:** `bubbletea-examples` (under `bubbletea.cr/`) pins
  `bubbles: tag: v2.2.2`, records its README GIFs from our Crystal examples
  (`make gifs`), and is on the same ultraviolet/ansi pair (1.1.11, `bd66c99`)
  with lipgloss 2.0.4; it has not moved to the 2.1.2 runtime yet (its lock is an
  untagged `bubbletea.cr` commit). Its suite is green with 8
  pending specs: all five approximation examples landed since the release, and
  what is left is `canvas` (needs the `teatest` dev shard), `chat` and
  `colorprofile` (golden fixtures never generated), and the four documented
  renderer/stream ones (`focus_blur`, `paginator`, `set_terminal_color`,
  `space`, `textarea`). See `bubbletea.cr/plans/parity.md`.
- **Parity ledgers now describe the finished port.** The three manifests under
  `plans/inventory/` were still generator output — every row `missing`, no
  `crystal_refs`, no baseline header — so they claimed nothing had been ported
  even though the suite was green. Source rows are now `mapped` with the file
  that holds each symbol (532), test rows `ported` with the spec that ports each
  upstream test (203) or `skipped` where Go skips it (3), the port inventory
  agrees (735 `ported` / 3 `skipped`, 738 rows = 532 source + 206 tests), and
  each file carries a `# baseline=` header. The three `scripts/check_go_*`
  gates now default to `vendor/bubbles` instead of an empty source path, so they
  pass from a clean checkout without setting `GO_PORT_SOURCE_DIR`.
- **Known flake (resolved):** `examples/send_msg` used to fail when the full
  example suite was under load because its capture used short sleeps; the
  consumer made that capture deterministic (`bubbletea-examples` `f077d6a`).
- **Post-release audit of `src/`** (upstream is still v2.2.2 — nothing newer to
  vendor): the two remaining `TODO`s in the port were closed. `Textarea.paste`
  was a stub that returned an empty `PasteMsg`, so the `ctrl+v` binding pasted
  nothing; it now reads the clipboard through `EasyClip` and reports
  `PasteErrMsg` on failure, like upstream's `atotto/clipboard` path.
  `Textarea::CursorStyle` now uses `Tea::CursorStyle` and lipgloss colors
  instead of strings, matching Go's `tea.CursorShape`/`lipgloss.TerminalColor`.
  Both are covered by specs (`spec/textarea_spec.cr`,
  `spec/textarea_v222_spec.cr`).
- **Viewport tests now match upstream**, not just their names. The spec was the
  weakest in the suite (362 lines against upstream's 926): `TestVisibleLines`
  covered 3 of 6 cases without checking line text, `TestRightOverscroll` only
  asserted `x_offset >= 0`, the three `TestMatchesToHighlights` examples had no
  assertions at all, and `TestSizing` checked line counts instead of the
  snapshots. All of it is ported: exact visible-line text, Go's
  `longestLineWidth`/`xOffset` test pokes, structured `HighlightInfo`
  comparisons for every highlight case (including the ANSI ones), and all 14
  upstream `testdata/TestSizing/*.golden` snapshots compared byte-for-byte. The
  model's unexported state is reached through a spec-local reopen
  (`parity_visible_lines`, `parity_lines=`, …), so the public API is unchanged.
- **Fuzzy filtering is now oracle-checked.** The port re-implements
  `sahilm/fuzzy` rather than taking a shard, and the docs only claimed "matches
  Go for tested inputs". `spec/list_filter_spec.cr` now pins the result order
  and matched indexes for a corpus against `sahilm/fuzzy` v0.1.3 (the pinned
  version) — sorted and unsorted, with separators, camel case, case folding and
  a multi-byte title — and the port matches it exactly.
- **Duration formatting is Go's `time.Duration.String`.** timer and stopwatch
  each carried their own `format_duration`, which printed `us` instead of Go's
  `µs` and only handled exact µs/ms multiples (`1.5ms` came out as `1500us`).
  Both now call `Bubbles::Internal::Duration.format`, a port of Go's
  `Duration.String` (ns/µs/ms precision, trimmed fractions, `1h0m0s`), checked
  against Go's own output for 21 values. The documented "`us` vs `µs`"
  deviation is gone.
- **Spinner frame intervals were rounded.** Six built-ins used
  `83`/`142`/`333` ms where Go computes `time.Second / 12`, `/ 7`, `/ 3`
  (83.333, 142.857, 333.333 ms). They now divide the second exactly, and the
  spec compares every built-in's frames and interval (in nanoseconds) against
  upstream's table instead of against itself.
- **Textarea layout was quadratic in practice.** Once `ansi` was fast, a
  component benchmark (release build) showed keystrokes in a 100-line textarea
  at ~150 ms each. Three causes, all fixed: `grapheme_clusters` went through the
  `textseg` shard per line, `display_width` re-segmented every growing prefix
  that `wrap` measures, and `update` rebuilt the wrap cache on every message
  because its capacity was set to `max_height` (Go sizes it to `max_lines`).
  50 keystrokes: 12 s → 0.11 s at 100 lines, 71 s → 2.3 s at 800 lines;
  `set_value` at 800 lines 354 ms → 19 ms. Table, list and viewport were
  measured at the same time and scale linearly.
- **`ansi` quadratic walk fixed** (`lib_issues/ansi.1.fixed.md`, `ansi` commit
  `4840b70` on `fix/linear-grapheme-walk`) — every walker copied and
  re-segmented the rest of the buffer once per cluster, so non-ASCII text was
  quadratic (the pinned build took ~50 s for 8 KB in the worst case, 4.8 s to
  walk 99 KB of katakana). The shard now segments a bounded chunk once and
  hands out every cluster the window can vouch for. With the patch in
  `lib/ansi`, `TestSizing` drops from tens of seconds to milliseconds and the
  whole `bubbles` suite runs in ~2 s instead of ~30 s. Verified with `ansi`
  `4b19c7b`, which also drops the `textseg` shard for a vendored uax29
  splitter: 99 KB of katakana now measures in 12-17 ms (was 793 ms), walks in
  31-43 ms (was 4.8 s), and the shard's own suite is 543 examples in 0.4 s.
  Both fixes are in the current pin (`bd66c99`).
- **Shard write-ups are renamed when the fix lands.** A file under
  `lib_issues/` is named `<shard>.<n>.md` while the gap is open and
  `<shard>.<n>.fixed.md` once the shard ships the fix (or the gap turns out to
  be ours); the `Status:` line at the top says which shard version carries it.
  Nothing in this tree is open today — all five are `*.fixed.md`.
- **The other four shard write-ups are closed out.**
  `lib_issues/bubbletea.1.fixed.md` asked for Go's multi-rune `Tea::Key.text`;
  the shard now has Go's key shape, `convert_uv_key` copies the whole text, and
  textinput inserts every rune of it (no spec feeds a multi-rune key yet, so the
  coverage is the remaining gap, not the behaviour).
  `lib_issues/lipgloss.1.fixed.md` tracked table/viewport parity gaps around
  lipgloss; `TestModel_RenderRow_AnsiWidth`, `TestTableAlignment` and
  `TestModel_View` are ported and green against the upstream goldens, and the
  crash it chased was `Table.with_styles` here, not the shard.
  `lipgloss.2.fixed.md` (the `blend1d` call shape) and `lipgloss.3.fixed.md`
  (reset code `\e[m`, `RGBAColor` → `Color`) are both fixed in lipgloss 2.0.x —
  verified against the installed shard. The last gap those files tracked, an
  indexed colour rendering as truecolor, is fixed too: on lipgloss 2.1.1
  `Indexed 240` renders `\e[38;5;240m` and `Color("2")` renders the classic
  `\e[42m`, both as Go does. No shard write-up is left open.

**Next up (in order):**

1. **Port upstream `bubbletea` v2.1.2** in `bubbletea.cr` (renderer park/idle,
   redraw decisions, Unicode-on-resume, then the lifecycle/exec/logging set) and
   re-regenerate the example goldens afterwards. The five approximation
   examples (`clickable`, `doom_fire`, `list_fancy`, `list_fancy H->a`,
   `split_editors`, `tui_daemon_combo`) and Go's `math/rand` stream landed
   before this and are no longer open work.
2. **Settle the `bubbletea-examples` pendings** that the renderer work does not
   explain: `canvas` (needs the `teatest` dev shard), `chat` and
   `colorprofile` (goldens never generated). `focus_blur`, `paginator`,
   `set_terminal_color`, `space` and `textarea` wait on step 1.
3. **Track the next upstream tag.** On v2.2.3+ bump `vendor/bubbles`, create a
   new `plans/vendor-<version>.md`, regenerate the three ledgers (the
   `# baseline=` header moves with the pin) and re-map the new rows. Keep the
   release tag aligned with upstream. Upstream is still v2.2.2, so there is
   nothing to do until then.
4. **Keep example assets current.** After example changes run `make gifs` in
   `bubbletea-examples`, copy `gifs/*.gif` to `docs/assets/`, and update
   `docs/assets/README.md` if the tape mapping changes.

- **Upstream:** `charmbracelet/bubbles` v2.2.2 at `0c1a491` (`vendor/bubbles`).
- **Last commit:** the 2026-11-28 release refresh (textarea layout cost,
  parity ledgers, shard write-ups, bubbletea 2.1.2 / lipgloss 2.1.1); tag
  `v2.2.2` moved onto it.
- **Gates:** `crystal spec` 358 / 0 failures / 4 pending (~2 s, ~30 s on the
  pinned `ansi`); `ameba` 0 findings;
  `crystal tool format --check` clean; source parity 532 `mapped`; test parity
  203 `ported` / 3 `skipped`; port inventory 735 `ported` / 3 `skipped`
  (738 rows: 532 source + 206 tests); the three `scripts/check_go_*` gates pass
  against `vendor/bubbles`; `shards install` and `check` clean.

## Feature Roadmap

### Completed (v2.2.2)

- [x] **Component deltas** — textinput, timer, table, viewport, list, help,
      filepicker, stopwatch, paginator, and progress v2.2.2 behavior.
- [x] **Textarea selection/copy/graphemes** — drag + keyboard selection,
      clipboard copy, grapheme-aware navigation/wrapping,
      `spec/textarea_v222_spec.cr` (59 tests, 14 source ids).
- [x] **Tree bubble** — `src/bubbles/tree.cr`, `spec/tree_spec.cr`; 82 source
  ids and 8 tests ported against the upstream goldens. See
  [vendor-v2.2.2.md](vendor-v2.2.2.md).

### Completed (v2.1.1)

- [x] **Textarea prompt styling** — `prompt_view` always applies
  `computed_prompt`; closes the `dynamic_textarea` example golden gap
  (upstream `d2b2217`).

### Completed (v2.1.0)

- [x] **Textarea Dynamic Height** — new fields `DynamicHeight`, `MinHeight`,
      `MaxContentHeight`, methods `recalculateHeight`, `atContentLimit`,
      `totalVisualLines`, `visualLinesForInsert`. 16 tests ported from
      `textarea/textarea_test.go`.

### Completed (v2.0.0 baseline — all tests green)

- [x] **Spinner** — full port, `spec/spinner_spec.cr`
- [x] **Cursor** — full port, `spec/cursor_spec.cr`
- [x] **Filepicker** — full port, `spec/filepicker_spec.cr`
- [x] **Help** — full port, `spec/help_spec.cr`
- [x] **Key** — full port, `spec/key_spec.cr`
- [x] **List** — full port, `spec/list_spec.cr`
- [x] **Paginator** — full port, `spec/paginator_spec.cr`
- [x] **Progress** — full port, `spec/progress_spec.cr`
- [x] **Stopwatch** — full port, `spec/stopwatch_spec.cr`
- [x] **Table** — full port, `spec/table_spec.cr`
- [x] **TextInput** — full port, `spec/textinput_spec.cr`
- [x] **Textarea** — full port, `spec/textarea_spec.cr`
- [x] **Timer** — full port, `spec/timer_spec.cr`
- [x] **Viewport** — full port, `spec/viewport_spec.cr`
- [x] **Internal** — memoization, runeutil, `spec/internal/*`

### Skipped Upstream (pending — not actionable)

| Test | Reason |
|------|--------|
| `TestModel_View_Width_less_than_columns` | Skipped in Go upstream |
| `TestModel_View_CenteredInABox` | Skipped in Go upstream |
| `TestChinesePlaceholder` | Flaky in Go upstream |
| `TestPlaceholderTruncate` | Flaky in Go upstream |
