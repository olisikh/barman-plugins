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
| `active_color` | `#f38ba8` | Active workspace number color |
| `active_label_color` | `#cdd6f4` | Active workspace app-icon color |
| `inactive_color` | `#585b70` | Inactive workspace color |
| `workspace_font` | `JetBrainsMonoNF-Bold` | Workspace number font |
| `font_size` | `13` | Workspace number size |
| `app_icon_font` | `sketchybar-app-font` | App icon font |
| `app_icon_size` | `13` | App icon size |
| `error_color` | `#f7768e` | Failed workspace-switch color |

Requires a Barman host supporting item `display`, `spaceman` on `PATH`, and `jq` for reading status, runtime displays, and `workspace-state.json`. Pinned checkouts can be reused offline.
