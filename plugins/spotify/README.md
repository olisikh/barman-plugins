# spotify.barman

A [Barman](https://github.com/olisikh/barman) plugin showing the current Spotify track and playback controls. It uses Spotify's AppleScript interface, updates controls optimistically, and hides itself when Spotify is not running or not playing/paused. If Spotify is running but AppleScript automation times out, the controls stay visible while the last known track label is retained. Failed controls briefly show an error state.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/spotify
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `5` | Seconds between track checks |
| `foreground` | `#a6e3a1` | Control icon color |
| `label_color` | `#cdd6f4` | Track label color |
| `max_chars` | `43` | Label viewport in Unicode characters; longer labels scroll, pausing for two seconds at each end. Set to `0` to disable the limit. |
| `scroll_speed` | `1` | Scroll steps per second, from greater than zero up to 10. |
| `scroll_step` | `1` | Unicode characters to advance per scroll step; positive whole number. |
| `font_size` | `13` | Track label font size |
| `error_color` | `#f7768e` | Failed-action control color |
| `pending_color` | `#9399b2` | In-flight action color |

For example, add this to Barman's `config.toml` to take three one-character steps per second:

```toml
[plugins.spotify]
scroll_speed = 3
scroll_step = 1
```

Sub-second animation requires a Barman version that supports animation events and `context.monotonic()`. On older versions, scrolling falls back to at most one step per second. Animation updates may be delayed when Spotify automation is busy; delayed updates do not skip steps.

Barman does not expose the rendered text width to plugins, so `max_chars` is a character-based approximation rather than automatic pixel-width detection. Adjust it to suit the widget width and font.

Requires Spotify and macOS AppleScript automation access. On first use, allow the macOS Automation prompt for Spotify once; the plugin leaves the request open long enough to answer it, and macOS remembers the permission. Pinned checkouts can be reused offline.
