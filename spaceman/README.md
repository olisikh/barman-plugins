# spaceman.barman

A [Barman](https://github.com/olisikh/barman) workspace widget for [Spaceman](https://github.com/anomalyco/spaceman). It shows workspaces 1–10, highlights the active workspace, shows app icons for occupied workspaces using `sketchybar-app-font`, and clicks optimistically switch to the workspace (or focus its window), rolling back to an error state if the command fails.

When `per_display_workspaces` is off, the plugin retains the global workspace mapping behavior based on Spaceman's configured workspace-to-monitor map. When it is on, this plugin supports a bounded two-display setup: the existing `space-1..10` IDs are the main display pool and `secondary-space-1..10` are the secondary pool. Runtime active workspaces come from `spaceman ctl debug`; workspace icons and window targets come from the matching pool in `workspace-state.json`. Configured workspace monitor mappings are deliberately ignored in this mode. Secondary items are declared hidden and shown only when a live secondary display and an unambiguous pool are available. Hosts with display-scope version 2 use physical display IDs; older hosts use display names. Missing or ambiguous runtime/pool data fails closed rather than borrowing state from another display. This is bounded two-display support, not general support for more than one secondary display. Empty-workspace clicks use Spaceman's normal `switch` command; occupied workspace clicks use `switch-target` with a window ID.

```sh
barman plugin install github:olisikh/barman-plugins/spaceman
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between Spaceman state checks |
| `hide_empty` | `true` | Hide inactive workspaces without windows |
| `max_icons` | `4` | Maximum app icons shown per workspace |
| `active_color` | `#f38ba8` | Semantic active workspace-number color |
| `active_label_color` | `#cdd6f4` | Semantic active workspace app-icon color |
| `inactive_color` | `#585b70` | Semantic inactive workspace color |
| `error_color` | `#f7768e` | Semantic failed workspace-switch color |

Appearance is provided by Barman styles. Each workspace item has a stable item ID (`space-1`…`space-10`, `secondary-space-1`…`secondary-space-10`) and named content nodes `workspace-number` and `workspace-apps`. For example:

```toml
[style."item[plugin=spaceman]"]
font = { name = "sketchybar-app-font", size = 13 }
icon = { font = { name = "JetBrainsMonoNF-Bold", size = 13 } }

[style."item[plugin=spaceman] #workspace-number"]
icon = { font = { name = "JetBrainsMonoNF-Bold", size = 13 } }

[style."item[plugin=spaceman] #workspace-apps"]
font = { name = "sketchybar-app-font", size = 13 }
```

Workspace items default to compact `left = 0` / `right = 0` / `top = 2` / `bottom = 2` item padding so adjacent workspaces stay tight; the separator keeps `left = 8` / `right = 8` padding. Override these with item styles when needed.

The `inactive`, `active`, and `error` state styles are semantic markers supplied by the plugin. User base color overrides take precedence over plugin state colors; use matching user state overrides when different colors should remain visible. The workspace number and app-icon nodes can also be styled separately.

Requires the `sketchybar-app-font` font for workspace app glyphs, a Barman host supporting item `display`, `spaceman` on `PATH`, and `jq` for reading status, runtime displays, and `workspace-state.json`. The plugin declares the app font directly on the `workspace-apps` node so it remains effective when a host applies generic item typography. Pinned checkouts can be reused offline.
