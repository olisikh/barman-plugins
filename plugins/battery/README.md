# battery.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the internal battery percentage and charging state. It hides itself on machines without an internal battery.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/battery
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `60` | Seconds between `pmset` updates |
| `foreground` | `#7dcfff` | Text and icon color |
| `padding` | `6` | Item padding |
| `icon` | `🔋` | Icon while on battery |
| `icon_charging` | `⚡` | Icon while connected to AC power |

Pinned checkouts can be reused offline.
