# spaceman-workspaces.barman

A [Barman](https://github.com/olisikh/barman) workspace widget for [Spaceman](https://github.com/jordanjoewatson/spaceman). It shows workspaces 1–10, highlights the active workspace, shows app icons for occupied workspaces using `sketchybar-app-font`, and clicks optimistically switch to the workspace (or focus its window), rolling back to an error state if the command fails.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/spaceman-workspaces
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

Requires `spaceman` on `PATH` and `jq` for reading its status and `workspace-state.json`. Pinned checkouts can be reused offline.
