# temperature.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows CPU/GPU temperature from `macmon pipe`. It keeps a three-sample rolling average and displays `--` until a reading is available.

```sh
barman plugin install github:olisikh/barman-plugins/temperature
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `5` | Seconds between temperature samples |

The item defaults to the `#f9e2af` foreground. Override its appearance with Barman item styles.

Requires `macmon` on `PATH` or in `/run/current-system/sw/bin` or `/opt/homebrew/bin`. Pinned checkouts can be reused offline.
