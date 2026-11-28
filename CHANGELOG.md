# Changelog

All notable user-facing changes to this project will be documented in this file.

Changes are grouped by release date and category. Only user-facing changes are included — internal refactors, test updates, and CI changes are omitted.

## [2.2.2] - 2026-11-28

Release aligned with upstream `charmbracelet/bubbles` **v2.2.2** (`0c1a491`).

### Added
- **Tree bubble** — ports the new `v2.2.2` `tree` component (`Node`, `Model`,
  key map, styles, help/viewport integration) with both upstream goldens.
- **Textarea selection, copy, and grapheme cursor** — drag and keyboard
  selection, clipboard copy, grapheme-aware navigation/deletion/wrapping, and
  the v2.2.2 key bindings.

### Fixed
- **Help separator colours** — `Color("0")`–`Color("15")` are ANSI colours, and
  lipgloss 2.1.1 now renders them as the classic SGR codes instead of expanding
  them to truecolor, matching Go. The full-help separator padding therefore
  emits `\e[30;42m   ` (the byte string `vendor/bubbles/help/help_test.go:64`
  checks) rather than `48;2;0;205;0`. `spec/help_spec.cr` asserts the Go bytes.
  The same fix keeps 256-colour values as 256-colour (`Indexed 240` →
  `\e[38;5;240m`).
- **Textarea clipboard paste** — `Textarea.paste` returned an empty `PasteMsg`,
  so the `ctrl+v` binding silently pasted nothing. It now reads the system
  clipboard through `EasyClip` (this port's `atotto/clipboard` equivalent) and
  returns `PasteErrMsg` when the read fails, as upstream does.
- **Viewport highlight offsets** — `parse_matches` advanced the remaining
  content by byte count using character indices, so highlights after any
  multi-byte text landed on the wrong cells. Slicing is now byte-based, with
  regression tests for multi-byte and ANSI+multi-byte prefixes.
- **v2.2.2 component deltas** — timer/stopwatch wall-clock timing and debounce,
  filepicker and table viewport guards, help column padding, list filter/index
  fixes, viewport frame-aware scrolling and ANSI highlights, paginator guards,
  progress NaN clamping, and textinput suggestion/paste fixes.
- **Textarea prompt styling** — `prompt_view` now applies the prompt style
  internally for every line, including placeholder filler lines, even when no
  prompt function is set. Completes the upstream v2.1.1 fix
  (`charmbracelet/bubbles` commit `d2b2217`); the earlier port removed the
  call-site renders without moving the render into `prompt_view`, so prompts
  stayed unstyled whenever `prompt_func` was nil.

### Changed
- **Textarea layout cost** — typing into a document re-measured and re-segmented
  every line on every keystroke. Three fixes: cluster splitting now uses the
  ANSI splitter (`incb: false`, with the old `textseg` path kept for text that
  contains control bytes), `display_width` has an ASCII fast path so measuring a
  line no longer segments each growing prefix, and the wrap cache keeps Go's
  `maxLines` capacity instead of being rebuilt on every update. 50 keystrokes in
  a 100-line document: 12 s → 0.11 s; a 800-line document: 71 s → 2.3 s.
  `set_value` for 800 lines: 354 ms → 19 ms.
- **Duration formatting matches Go** — timer and stopwatch used a simplified
  formatter that printed `us` instead of `µs` and only handled exact
  microsecond/millisecond multiples (`1.5ms` rendered as `1500us`). Both now
  use Go's `time.Duration.String` rules (`1.5ms`, `999.999µs`, `1h0m0s`,
  `-1.5s`), shared through `Bubbles::Internal::Duration`.
- **Spinner frame intervals** — the built-in spinners derive their interval with
  `time.Second / N` upstream (83.333 ms for `MiniDot`, 142.857 for
  `Points`/`Meter`, 333.333 for `Monkey`/`Hamburger`/`Ellipsis`); the port had
  rounded them to whole milliseconds, so those spinners animated slightly fast.
- **Textarea cursor styles** — `CursorStyle#shape` is a `Tea::CursorStyle`
  (`Block`/`Underline`/`Bar`) instead of a string, and `#color` is a
  `Lipgloss::Color | Lipgloss::NoColor` (strings are still accepted by the
  initializer and setter), matching Go's `tea.CursorShape` and
  `lipgloss.TerminalColor`.
- Vendor submodule updated from v2.1.1 (`d2b2217`) to v2.2.2 (`0c1a491`);
  parity manifests and the ledger were refreshed with the
  `cross-language-crystal-parity` skill.
- `shard.yml` version and `Bubbles::VERSION` now follow the upstream tag
  (2.2.2), and release tags match `charmbracelet/bubbles`.
- `golden` is declared as a development dependency.

### Notes
- 358 examples, 0 failures, 4 pending (upstream skips or reports them flaky).
- Verified with bubbletea **2.1.2**, lipgloss **2.1.1**, ultraviolet **1.1.11**
  and ansi **`bd66c99`** (the versions `shards install` resolves today); the
  indexes are regenerated from the pin, so the ledgers are baseline-scoped
  rather than append-only.
- Port inventory: 735 ported, 3 skipped (intentional upstream skips), 0
  missing.

## [2.1.2] - 2026-07-27

### Fixed
- **Textarea `merge_line_below` use-after-delete** — referenced `@value[row + 1]`
  after `delete_at(row + 1)`. Rewritten to match Go's shift+truncate semantics.
- **Textarea `recalculate_height` zero-handling bug** — `if max_offset = total - h`
  made 0 falsy in Crystal, skipping viewport reset. Also removed a no-op comparison.
- **Textarea `insert_string` char-by-char iteration** — now delegates to
  `insert_runes_from_user_input` like Go, properly handling sanitizer, char limits,
  MAX_LINES, and MaxContentHeight at batch level.
- **Textarea `word()` edge cases** — now returns `""` when cursor at line start,
  on space, or past line end, matching Go.
- **Textarea `recalculate_height` call order** — moved before `viewport.set_content`
  to match Go order.
- **Viewport `View()` style handling** — now accounts for `Style.GetWidth/Height`,
  frame sizes, and renders style borders/padding correctly.
- **Viewport `scroll_percent` raw line count** — now uses `calculate_line(0)`
  for soft-wrap mode instead of `@lines.size`.
- **Viewport `total_line_count` raw line count** — now returns visual line count
  from `calculate_line(0)`.
- **Key `set_keys`/`with_keys` no-arg nil keys** — Go's empty-variadic creates
  an empty (non-nil) slice, keeping the binding enabled. Crystal now uses
  `[] of String` instead of `nil`.

### Added
- **Viewport standalone page scroll methods** — `page_up`, `page_down`,
  `half_page_up`, `half_page_down` public API matching Go.
- **Viewport `horizontal_step` public property** — exposed for test parity.
- **Textarea `end_of_buffer_character` public property** — exposed for parity.
- **TextInput suggestion methods public** — `update_suggestions`, `next_suggestion`,
  `previous_suggestion` made public for Go test parity.
- **17 new textarea tests** — strong port of Go `TestView`, `TestWord`, vertical
  navigation, scrolling, and overflow tests with exact assertions.
- **13 new viewport tests** — `TestNew` (8 cases), `TestRenderRow` exact matching,
  `TestVisibleLines`, `TestMatchesToHighlights`, `TestSizing` edge cases.
- **12 new table tests** — `TestNew` (8 sub-tests), `TestRenderRow` (3 sub-tests
  with exact string matching).
- **README updated** — usage descriptions and examples from vendor README.
- **Porting guidance** moved from `docs/development.md` to `plans/development.md`.
- **All docs/* updated** — architecture, testing, porting-parity reflect current
  195-test state.

### Changed
- Lint fix: `dynamic_height` uses `property?` for Crystal naming convention.
- `spec/table_spec.cr` — `TestModel_RenderRow` uses exact string matching instead
  of `contain` assertions.
- `spec/key_spec.cr` — no-arg `with_keys`/`set_keys` expectations updated from
  nil to empty array for Go parity.

### Notes
- No breaking changes; all existing APIs unchanged.
- 195 examples, 0 failures, 4 pending (skipped in upstream).

## [2.1.1] - 2026-07-27

### Changed
- **Textarea prompt rendering fix** — `prompt_view` now applies prompt style
  internally, matching upstream Go v2.1.1 fix (`charmbracelet/bubbles` commit
  `d2b2217`). Fixes placeholder prompts not being styled.
- Vendor submodule updated to `charmbracelet/bubbles` v2.1.1.

### Notes
- No breaking changes; all existing APIs unchanged.
- 156 examples, 0 failures, 4 pending (skipped in upstream).

## [2.1.0] - 2026-05-28

### Added
- **Textarea dynamic height** (`DynamicHeight`, `MinHeight`, `MaxContentHeight`) — textarea
  can now grow and shrink its height to fit content, ported from upstream Go v2.1.0.
  See `vendor/bubbles/textarea/textarea.go` (v2.1.0) for reference.
- New `Textarea::Model` methods: `total_visual_lines`, `recalculate_height`,
  `at_content_limit`, `visual_lines_for_insert`
- New `Textarea::Model` properties: `dynamic_height`, `min_height`, `max_content_height`,
  `max_height`, `max_width`, `viewport`
- 20 parity tests ported from Go v2.1.0 textarea tests

### Changed
- Textarea height management unified through `recalculate_height`; `MaxHeight` newline
  guard replaced with `at_content_limit` for backward-compatible `MaxContentHeight` support

### Notes
- This release represents feature parity with upstream Go Bubbles v2.1.0
- No breaking changes; all existing APIs unchanged
- 156 examples, 0 failures, 4 pending (skipped in upstream)

## [2.0.0] - 2026-03-06

### Added
- Complete Crystal port of Bubbles v2.0.0 from upstream Go implementation
- All core components: TextInput, TextArea, List, Table, Viewport, Progress, Filepicker, Help, Paginator, Spinner, Stopwatch, Timer, Cursor
- Comprehensive test suite ported from Go tests
- Upgrade guide for migrating from Go Bubbles v1 to Crystal v2

### Changed
- Version bumped from 0.1.0 to 2.0.0 to match upstream Go version
- API follows Crystal naming conventions while maintaining Go semantics

### Notes
- This release represents feature parity with upstream Go Bubbles v2.0.0
- All components have been ported with test verification
- See `docs/upgrade_guide_v2.md` for migration guidance