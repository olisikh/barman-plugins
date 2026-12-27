# codexbar.barman

A Barman widget for [CodexBar](https://github.com/steipete/CodexBar). It shows one provider's usage, resets, credits, or balance, and click cycles through providers in the latest successful CodexBar snapshot.

```sh
barman plugin install github:olisikh/barman-plugins/codexbar
```

The included `config.toml` suggests placing `codexbar.status` on the right. Move it with `barman config layout move codexbar.status ...` like any other item.

## Requirements

- CodexBar CLI (`codexbar`) available on `PATH`, or at `/opt/homebrew/bin/codexbar` / `/usr/local/bin/codexbar`.
- `jq` available on `PATH`, `/opt/homebrew/bin/jq`, or `/run/current-system/sw/bin/jq`.
- The optional **CodexBar Provider Icons** font for the provider glyphs. The plugin does not distribute the font. Without it, install the font or set `icon_font` to a suitable installed font.

CodexBar is polled on the configured interval. Provider cycling uses the last successful JSON snapshot and does not make a new network/API request. The snapshot and selected provider are stored in Barman's per-plugin cache directory.

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `60` | Minimum seconds between CodexBar CLI refreshes (at least 1) |
| `foreground` | `#a9b1d6` | Normal usage color |
| `warning` | `#e0af68` | Color when the smallest remaining quota is at most 30% |
| `critical` | `#f7768e` | Color at 10% or less, and for provider errors |
| `icon_font` | `CodexBar Provider Icons` | Font family used for mapped provider glyphs |
| `icon_size` | `15` | Provider glyph size in points |
| `font_name` | `JetBrainsMonoNF-Bold` | Usage line font family |
| `font_size` | `13` | Usage font size for providers with one line (including error messages) |
| `two_line_font_size` | `10` | Usage line font size for providers with two lines |
| `codexbar_path` | auto-detected | Explicit CodexBar executable path |
| `jq_path` | auto-detected | Explicit `jq` executable path |

Set these font sizes in the plugin's configuration; metric text uses explicit fonts independent of item-level font overrides. Existing `font_size` overrides now apply to single-line providers; set `two_line_font_size` to customize two-line providers. The item reports `normal`, `warning`, `critical`, and `error` states; these named-state colors are applied by the host after theme and per-item styles.

## Behavior and known differences

- Providers with a CodexBar `.error` field are omitted from the cycle.
- Codex, Claude, Cursor, OpenCode, Copilot, OpenRouter, and the other providers exposed by the CLI are read from the snapshot; the formatter handles the standard primary/secondary/tertiary windows, Copilot remaining quota, OpenCode Go compact windows, Codex credit availability, and OpenRouter key/balance data.
- Common provider glyphs use the CodexBar Provider Icons font's private-use code points. For an unmapped provider, its provider ID is shown as the icon text.
- Reset labels use each window's `resetsAt` (or `resetDescription` fallback) to show the remaining time until the window resets, using the SketchyBar plugin's rounding (for example `3h`, `45m`, `2d`). When no reset time is available, labels fall back to `windowMinutes` (`5h`, `7d`, `30d`). Labels refresh once per minute from the cached snapshot, independent of `refresh_interval`.
- The SketchyBar script's generated per-provider native items and atomic click lock are replaced by one Barman item and the host's serialized item events. The cache keeps the selected provider across restarts.
- If CodexBar cannot refresh, the last cached snapshot is retained and displayed. If there is no usable snapshot, the item shows an error state.

## Tests

Run fixture-driven formatter and provider-cycle tests:

```sh
tests/run.sh
```

This requires `jq`; provider-cycle and runtime/cache tests also run when Lua 5.4 is on `PATH`. Fixtures cover remaining percentages, window labels, reset countdowns from `resetsAt` and `resetDescription`, local-time offsets, OpenRouter amount formatting, provider errors, Copilot, OpenCode Go, Codex credits, default selection, cycling, wraparound, removed providers, and cached per-minute label refresh.
