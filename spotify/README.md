# spotify.barman

A [Barman](https://github.com/olisikh/barman) plugin showing the current Spotify track and playback controls. It uses Spotify's AppleScript interface, updates controls optimistically, and hides itself when Spotify is not running or not playing/paused. If Spotify is running but AppleScript automation times out, the controls stay visible while the last known track label is retained. Failed controls briefly show an error state.

Hovering the track label opens a Barman popup with the track artwork, title, artist, and previous/play-pause/next controls. The worker downloads artwork into its private `context.cache_dir` using the Spotify artwork URL (cached by URL hash), falls back to a bundled placeholder while unavailable, and updates the open popup when the track or playback state changes. Popup controls dispatch target/action events back to this plugin and update optimistically.

```sh
barman plugin install github:olisikh/barman-plugins/spotify
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `5` | Seconds between track checks |
| `max_chars` | `43` | Label viewport in Unicode characters; longer labels scroll, pausing for two seconds at each end. Set to `0` to disable the limit. |
| `scroll_speed` | `1` | Scroll steps per second, from greater than zero up to 10. |
| `scroll_step` | `1` | Unicode characters to advance per scroll step; positive whole number. |
| `error_color` | `#f7768e` | Semantic failed-action state color |
| `pending_color` | `#9399b2` | Semantic in-flight action state color |

For example, add this to Barman's `config.toml` to take three one-character steps per second:

```toml
[plugins.spotify]
scroll_speed = 3
scroll_step = 1
```

Appearance is provided by Barman styles, not plugin configuration. Stable item IDs are `spotify.icon`, `spotify.prev`, `spotify.play`, `spotify.next`, and `spotify.label`. Playback controls declare the semantic class `control` and default to compact 1pt horizontal / 2pt vertical item padding. The app icon declares `app-icon` and defaults to 10pt left / 2pt right / 2pt vertical padding; the label keeps 6pt horizontal / 2pt vertical padding. The popup node IDs are `popup_root`, `art`, `meta`, `title`, `artist`, `controls`, `prev`, `play`, and `next`. For example:

```toml
[style."item[plugin=spotify]#label"]
foreground = "#cdd6f4"
font = { name = "JetBrainsMonoNF-Bold", size = 13 }

[style."item[plugin=spotify].control"]
foreground = "#a6e3a1"
padding = 1
icon = { color = "#a6e3a1", font = { name = "JetBrainsMonoNF-Bold", size = 16 } }

[style."item[plugin=spotify]#label > popup"]
background = "#1e1e2e"
padding = 12
border = { radius = 10 }

[style."item[plugin=spotify]#label > popup #title"]
foreground = "#ffffff"
font = { name = "JetBrainsMonoNF-Bold", size = 13 }

[style."item[plugin=spotify]#label > popup #artist"]
foreground = "#a6adc8"
font = { name = "JetBrainsMonoNF-Bold", size = 12 }

[style."item[plugin=spotify]#label > popup #art"]
width = 64
height = 64
border = { radius = 8 }
```

The `error` and `pending` state styles remain supplied by the plugin as semantic markers and use `error_color` and `pending_color`; host styles can customize those state styles. Popup controls also expose stable named nodes for styling. Artwork has an intrinsic 64×64 default required by Barman's image content contract; set the `art` node's style width and height to change its displayed size.

Sub-second animation requires a Barman version that supports animation events and `context.monotonic()`. On older versions, scrolling falls back to at most one step per second. Animation updates may be delayed when Spotify automation is busy; delayed updates do not skip steps.

Barman does not expose the rendered text width to plugins, so `max_chars` is a character-based approximation rather than automatic pixel-width detection. Adjust it to suit the widget width and font.

Users can restyle the popup root and control nodes without editing the plugin:

```toml
[style."item[plugin=spotify]#label > popup"]
background = "#181825"
padding = 16
border = { radius = 12 }

[style."item[plugin=spotify]#label > popup #play"]
background = "#f5c2e7"
foreground = "#1e1e2e"

[style."item[plugin=spotify]#label > popup #play[state=hover]"]
background = "#f5e0dc"
```
Requires Spotify, `curl` for artwork downloads, and macOS AppleScript automation access. On first use, allow the macOS Automation prompt for Spotify once; the plugin leaves the request open long enough to answer it, and macOS remembers the permission. Pinned checkouts can be reused offline; cached artwork persists in the plugin cache directory. Artwork download failures use the bundled placeholder and do not block controls or metadata.
