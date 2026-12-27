# volume.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the current output volume and muted state.

```sh
barman plugin install github:olisikh/barman-plugins/volume
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between volume checks |
| `low_threshold` | `33` | Volume percentage at or below which `icon_low` is shown |
| `icon_high` | `🔊` | Icon above `low_threshold` |
| `icon_low` | `🔉` | Icon at or below `low_threshold` |
| `icon_muted` | `🔇` | Icon while muted; label is shown as `0%` |

The item defaults to the `#9ece6a` foreground and 6px padding. Override its appearance with Barman item styles.

Pinned checkouts can be reused offline.
