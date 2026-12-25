# temperature.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows CPU/GPU temperature from `macmon pipe`. It keeps a three-sample rolling average and displays `--` until a reading is available.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/temperature
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `5` | Seconds between temperature samples |
| `foreground` | `#f9e2af` | Icon and label color |

Requires `macmon` on `PATH` or in `/run/current-system/sw/bin` or `/opt/homebrew/bin`. Pinned checkouts can be reused offline.
