# front-app.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the frontmost macOS application's icon and name. Icons use `sketchybar-app-font` ligatures and refresh while the frontmost application changes.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/front-app
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `1` | Seconds between frontmost app checks |
| `foreground` | `#cdd6f4` | Icon and label color |

Pinned checkouts can be reused offline.
