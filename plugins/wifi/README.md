# wifi.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the active default interface's Wi-Fi icon and upload/download rates, using `route` and `netstat` byte counters. The sample timestamp and counters are kept in the plugin cache directory so rates survive reloads.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/wifi
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between rate samples |
| `color` | `#7aa2f7` | Icon and rate color |
| `font_name` | `JetBrainsMonoNF-Bold` | Rate font family |
| `font_size` | `10` | Rate font size |
| `icon_size` | `13` | Wi-Fi SF Symbol size |
| `padding` | `5` | Item padding |
| `width` | `104` | Online item width in points |
| `offline_width` | `34` | Offline item width in points |
| `gap` | `5` | Gap between the Wi-Fi icon and rates |
| `row_gap` | `1` | Gap between upload and download rows |

Requires `route` and `netstat` on `PATH` (standard macOS locations are included). Pinned checkouts can be reused offline.

The first sample, an interface change, or a counter reset displays `???` until the next sample. The icon reflects whether a default route and counters exist; it does not verify that the interface is Wi-Fi or has internet access.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
