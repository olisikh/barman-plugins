# codexbar.barman

A Barman widget for [CodexBar](https://github.com/steipete/CodexBar). It shows one provider's usage, resets, credits, or balance, and click cycles through providers in the latest successful CodexBar snapshot.

```sh
barman plugin install github:olisikh/barman-plugins/codexbar
```

The included `config.toml` suggests placing `codexbar.status` on the right. Move it with `barman config layout move codexbar.status ...` like any other item.

## Requirements

- CodexBar CLI (`codexbar`) available on `PATH`, or at `/opt/homebrew/bin/codexbar` / `/usr/local/bin/codexbar`.
- `jq` available on `PATH`, `/opt/homebrew/bin/jq`, or `/run/current-system/sw/bin/jq`.
- The optional **CodexBar Provider Icons** font for the provider glyphs. The plugin does not distribute the font. Without it, install the font or override the `provider-icon` node's icon font in Barman styles.

CodexBar is polled on the configured interval. Provider cycling uses the last successful JSON snapshot and does not make a new network/API request. The snapshot and selected provider are stored in Barman's per-plugin cache directory.

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `60` | Minimum seconds between CodexBar CLI refreshes (at least 1) |
| `warning` | `#e0af68` | Semantic marker color when the smallest remaining quota is at most 30% |
| `critical` | `#f7768e` | Semantic marker color at 10% or less, and for provider errors |
| `codexbar_path` | auto-detected | Explicit CodexBar executable path |
| `jq_path` | auto-detected | Explicit `jq` executable path |

Appearance is controlled through Barman styles, not plugin settings. The item declares stable node IDs `provider-icon` and `usage-lines` (with `usage-line-1` and `usage-line-2` text nodes). The `usage-lines` node reports `one_line` or `two_line`, with defaults of 13pt and 10pt respectively. Override typography by node semantic state, for example:

```toml
[items."codexbar.status".nodes."usage-lines".states.one_line.style]
font = { name = "JetBrainsMonoNF-Bold", size = 15 }

[items."codexbar.status".nodes."usage-lines".states.two_line.style]
font = { name = "JetBrainsMonoNF-Bold", size = 11 }

[items."codexbar.status".nodes."provider-icon".style]
icon = { font = { name = "CodexBar Provider Icons" }, size = 15 }
margin = { right = 5 }

[items."codexbar.status".nodes."usage-lines".style]
gap = 2

[items."codexbar.status".style]
foreground = "#a9b1d6"
```

The item reports `normal`, `warning`, `critical`, and `error` states. `warning` and `critical` remain semantic marker settings; colors and all typography/icon/spacing appearance belong in styles. Because a user base item `foreground` style is applied after plugin state defaults, it also overrides the plugin's warning/critical colors. Configure state colors explicitly in dotfiles when they should remain distinct:

```toml
[items."codexbar.status".states.warning.style]
foreground = "#e0af68"

[items."codexbar.status".states.critical.style]
foreground = "#f7768e"

[items."codexbar.status".states.error.style]
foreground = "#f7768e"
```

The `usage-lines` column has stable ID `usage-lines` and declares `content.gap = 0` as its fallback. On Barman hosts with node `style.gap` support, users can override the vertical line spacing using that node style; `style.gap` is non-inherited and takes precedence over the content fallback. The `row_gap` plugin setting is removed. Icon-to-text spacing uses a node `margin` style with a 5pt default.

**Host dependency:** node `style.gap` support must be present in the Barman host for the `gap` style override to take effect. On older hosts the declared content gap fallback still renders, but user overrides of `style.gap` are not available.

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
