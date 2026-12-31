# battery.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the internal battery percentage and charging state. It hides itself on machines without an internal battery.

```sh
barman plugin install github:olisikh/barman-plugins/battery
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `60` | Seconds between `pmset` updates |
| `full_threshold` | `90` | Percent at or above which the full icon is used |
| `high_threshold` | `65` | Percent at or above which `icon_high` is used |
| `medium_threshold` | `40` | Percent at or above which `icon_medium` is used |
| `low_threshold` | `15` | Percent at or above which `icon_low` is used; below it, `icon_empty` is used |
| `icon_full` | `{ kind = "sf_symbol", value = "battery.100" }` | Icon for full capacity (90–100% by default) |
| `icon_high` | `{ kind = "sf_symbol", value = "battery.75" }` | Icon for 65–89% by default |
| `icon_medium` | `{ kind = "sf_symbol", value = "battery.50" }` | Icon for 40–64% by default |
| `icon_low` | `{ kind = "sf_symbol", value = "battery.25" }` | Icon for 15–39% by default |
| `icon_empty` | `{ kind = "sf_symbol", value = "battery.0" }` | Icon below 15% by default |
| `icon_charging` | `{ kind = "sf_symbol", value = "battery.100.bolt" }` | Icon while connected to AC power |

Thresholds are clamped to 0–100 and evaluated in descending order (`full`, `high`, `medium`, `low`). Default icons use SF Symbols so the capacity levels and charging battery share one visual style. Each icon setting also accepts a glyph string or the structured `{ kind = ..., value = ... }` form supported by Barman.

The item defaults to a white foreground and 13pt text. It does not add item padding; use Barman item styles to control spacing and override appearance.

Pinned checkouts can be reused offline.
