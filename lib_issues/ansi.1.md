# ANSI Issue #1: `Ansi.string_width` is quadratic (50 s for 8 KB)

**Issue ID:** ansi.1
**Priority:** High
**Status:** FIXED in `ansi` `main` (walk in `4840b70`, linear splitter in
`4b19c7b`)
**Component:** `lib/ansi/src/width.cr` (`Ansi.string_width`,
`Ansi.each_grapheme_cluster`), plus the `cut`/`truncate`/`wrap` callers
**Related to:** viewport/textarea/list rendering speed, and the new viewport
golden parity specs

## Status

Fixed on `ansi` `main`. Two changes, both landed:

1. `ClusterWalk` / `next_cluster` (`4840b70`) — every walker reads the cluster
   at its offset instead of copying the rest of the buffer, and
   `truncate`/`wrap`/`cut` share the walk.
2. The `textseg` shard was dropped (`4b19c7b`): `ansi` vendors the uax29
   grapheme splitter itself (`src/grapheme.cr` + `src/gcb.cr`), so
   `Grapheme.cluster_end` reads one code point at a time and the walk is
   linear without chunking.

Measured on a 99 KB katakana string (~33 000 clusters), original → now:

| API | original | walk only | walk + splitter |
| --- | --- | --- | --- |
| `string_width` | 793 ms | 65 ms | 12-17 ms |
| `each_grapheme_cluster` | 4.8 s | 94 ms | 31-43 ms |
| `cut` / `truncate` | 1.6 s | 113 ms | 25-38 ms |
| `wordwrap` | 827 ms | 85 ms | 24-31 ms |

Scaling is linear (`string_width` on 1 000 / 4 000 / 8 000 / 16 000 katakana:
0.6 / 2.3 / 4.7 / 9.4 ms).

Verified against `ansi` `4b19c7b` + `ultraviolet` 1.1.9 as pinned in
`bubbles`: the suite runs in ~1.8 s (was ~30 s) and the viewport golden group
(`TestSizing`) in ~58 ms. `ansi`'s own suite is 543 examples / 0 failures.

`textseg` is still resolved for `lipgloss` and `uniwidth`, which declare it
in `shard.yml` but no longer reference `TextSegment`; dropping those
declarations is the remaining cleanup.

## Problem Description

`Ansi.string_width` is quadratic in the length of the string: every grapheme
cluster is found by segmenting (and copying) the **whole remaining suffix** and
then discarding everything but the first cluster. Any component that measures a
document pays that cost per line, and anything that measures a line pays it per
cluster.

Measured on macOS arm64, Crystal 1.22.3, on plain ASCII (`"a" * n`), wall
clock on a machine that was busy; the ratio is what matters:

| input | `Ansi.string_width` | `Ansi.string_width_wc` |
| --- | --- | --- |
| 1 000 chars | 1 548 ms | — |
| 2 000 chars | 4 460 ms | — |
| 4 000 chars | 15 433 ms | — |
| 8 000 chars | 49 716 ms | 6 ms |

`Ansi.strip` on the same 8 000-char string takes 0.3 ms, and `Ansi.cut` on a
160-char line takes 21 ms, so the cost is specific to the per-cluster path.

## Reproduction

```crystal
require "ansi"

puts Ansi.string_width("a" * 1000)   # ~1.5 s
puts Ansi.string_width("a" * 8000)   # ~50 s
puts Ansi.string_width_wc("a" * 8000) # 6 ms (skips segmentation)
```

Inside `bubbles`:

```crystal
require "bubbles"

content = File.read("docs/architecture.md") # ~8 KB
vp = Bubbles::Viewport.new(Bubbles::Viewport.with_width(80), Bubbles::Viewport.with_height(24))
vp.set_content(content)   # hangs for tens of seconds
```

`spec/viewport_spec.cr`'s `TestSizing` group (8 examples, 14 snapshots of a
3.5 KB document) now takes ~50 s for this reason, and `Bubbles::Viewport#view`
with `soft_wrap` enabled takes ~3 s per call for the same document.

## Go reference behaviour

`github.com/charmbracelet/x/ansi#StringWidth` walks the string **once** with
`uax29`'s grapheme iterator, summing the width of each cluster as it goes. It
never re-slices or re-segments the suffix, so it is linear:

```go
func StringWidth(s string) int {
	if s == "" {
		return 0
	}
	stripped, _ := StripEscapes(s) // or the parser writer path
	width := 0
	for _, cluster := range graphemes.Get(stripped) { ... }
	return width
}
```

## Root cause

`lib/ansi/src/width.cr:56` (`string_width(m, s)`) advances one printable byte at
a time and calls the helper at line 78:

```crystal
# lib/ansi/src/width.cr:78
cluster_bytes, w = first_grapheme_cluster(bytes[i, bytes.size - i], m)
```

and `first_grapheme_cluster(bytes, m)` (line 233) does:

```crystal
str = bytes_to_string(bytes)        # copies the remaining suffix
clusters = TextSegment.graphemes(str) # segments the remaining suffix
cluster_bytes = bytes[0, conjunct_cluster_end(clusters)]
```

So finding cluster *k* costs O(n - k) bytes plus a full segmentation, i.e.
O(n²) overall with a large constant. The same "first cluster of the remaining
suffix" call is open-coded in every string walker, so the fix has to be shared:

- `lib/ansi/src/width.cr:78` — `string_width`
- `lib/ansi/src/width.cr:208` — `each_grapheme_cluster`
- `lib/ansi/src/truncate.cr:53`, `:140` — `Truncate`/`TruncateLeft`
- `lib/ansi/src/wrap.cr:31`, `:132`, `:248` — `Hardwrap`/`Wordwrap`/`Wrap`
- `lib/ansi/src/parser_decode.cr:101` — decode-side measurement

## Suggested fix

Segment once and walk the result:

1. Strip escape sequences in one parser pass (the existing `strip`/transition
   machinery is already linear: 0.3 ms for 8 KB).
2. Segment the stripped string **once** (`TextSegment.graphemes(stripped)` or,
   if available, a yielding iterator so no array is materialised).
3. Sum `DisplayWidth.grapheme_width(cluster.str)` (or `wc_cluster_width`)
   over the clusters, keeping the existing GB9c conjunct handling between
   adjacent clusters.

`each_grapheme_cluster` can then be implemented as "yield from the same single
segmentation", which fixes every caller (`string_width`, `cut`, `truncate`,
`wrap`, `lipgloss` rendering, `bubbles` viewport/textarea/list) at once.

Add a regression guard, for example:

```crystal
it "measures long strings in linear time" do
  start = Time.instant
  Ansi.string_width("a" * 8_000).should eq(8_000)
  elapsed = Time.instant - start
  elapsed.should be < 100.milliseconds
end
```

## Impact

- `Bubbles::Viewport#set_content` measures every line
  (`lib/ansi/src/width.cr` via `Ansi.string_width`), so opening a document is
  hundreds of milliseconds instead of microseconds.
- `Bubbles::Viewport#view` with `soft_wrap` wraps the whole document through
  `Ansi.wordwrap`, costing seconds per repaint.
- `Bubbles::Textarea` and `Bubbles::List` measure lines on every layout pass,
  so typing/scroll latency grows quadratically with line length.
- It also inflates `bubbles`' own spec suite: the upstream viewport goldens
  (`spec/viewport_spec.cr`, `TestSizing`) compare 14 full-document snapshots and
  are dominated by this cost.

## References

- `lib/ansi/src/width.cr:56` — `string_width(m, s)`
- `lib/ansi/src/width.cr:78` — per-cluster call on the remaining suffix
- `lib/ansi/src/width.cr:204` — `each_grapheme_cluster`
- `lib/ansi/src/width.cr:222`, `:233` — `first_grapheme_cluster`
- `lib/ansi/src/truncate.cr:53`, `:140`, `lib/ansi/src/wrap.cr:31`, `:132`,
  `:248`, `lib/ansi/src/parser_decode.cr:101` — the same pattern
- `src/bubbles/viewport.cr` — `set_content` (per-line width), `visible_lines` /
  `soft_wrap` (word wrap)
- `vendor/bubbles/viewport/viewport_test.go:660` — `TestSizing` snapshots the
  specs now compare against
