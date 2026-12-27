# spaceman-workspaces.barman

A [Barman](https://github.com/olisikh/barman) workspace widget for [Spaceman](https://github.com/anomalyco/spaceman). It shows workspaces 1–10, highlights the active workspace, shows app icons for occupied workspaces using `sketchybar-app-font`, and clicks optimistically switch to the workspace (or focus its window), rolling back to an error state if the command fails.

When `per_display_workspaces` is off, the plugin retains the global workspace mapping behavior based on Spaceman's configured workspace-to-monitor map. When it is on, this plugin supports a bounded two-display setup: the existing `space-1..10` IDs are the main display pool and `secondary-space-1..10` are the secondary pool. Runtime active workspaces come from `spaceman ctl debug`; workspace icons and window targets come from the matching pool in `workspace-state.json`. Configured workspace monitor mappings are deliberately ignored in this mode. Secondary items are declared hidden and shown only when a live secondary display and an unambiguous pool are available. Hosts with display-scope version 2 use physical display IDs; older hosts use display names. Missing or ambiguous runtime/pool data fails closed rather than borrowing state from another display. This is bounded two-display support, not general support for more than one secondary display. Empty-workspace clicks use Spaceman's normal `switch` command; occupied workspace clicks use `switch-target` with a window ID.

```sh
barman plugin install github:olisikh/barman-plugins/spaceman-workspaces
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
[items."spaceman-workspaces.space-1".style]
font = { name = "JetBrainsMonoNF-Bold", size = 13 }
icon = { font = { name = "sketchybar-app-font", size = 13 } }

[items."spaceman-workspaces.space-1".nodes.workspace-number.style]
font = { name = "JetBrainsMonoNF-Bold", size = 13 }

[items."spaceman-workspaces.space-1".nodes.workspace-apps.style]
font = { name = "sketchybar-app-font", size = 13 }
```

The `inactive`, `active`, and `error` state styles are semantic markers supplied by the plugin. Their state-specific colors remain applied on top of user base styles, so base typography/color overrides do not erase them. The workspace number and app-icon nodes can also be styled separately.

Requires a Barman host supporting item `display`, `spaceman` on `PATH`, and `jq` for reading status, runtime displays, and `workspace-state.json`. Pinned checkouts can be reused offline.
