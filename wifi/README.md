# wifi.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the active default interface's Wi-Fi icon and upload/download rates, using `route` and `netstat` byte counters. The sample timestamp and counters are kept in the plugin cache directory so rates survive reloads.

```sh
barman plugin install github:olisikh/barman-plugins/wifi
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between rate samples |

Appearance is provided by plugin style defaults: online width `104`, offline width `34`, padding `5`, rate font JetBrainsMonoNF-Bold at size `10`, icon size `13`, and color `#7aa2f7`. Rates and the icon have stable named nodes (`upload`, `download`, and `wifi-icon`); the outer content row and rates column are `layout` and `rates`.

```toml
[items."wifi.status".style]
width = 110
padding = 8

[items."wifi.status".nodes."wifi-icon".style]
icon = { size = 15, color = "#89b4fa" }

[items."wifi.status".nodes.upload.style]
font = { name = "Menlo", size = 11 }
foreground = "#a6e3a1"

# Base item style has higher precedence than plugin state defaults.
# Restore a distinct offline width with a user state override:
[items."wifi.status".states.offline.style]
width = 38
```

Online/offline width selection is semantic item state, not runtime width mutation. Initial offline content declares all node IDs (`wifi-icon`, `rates`, `upload`, and `download`); the rate leaves are empty and the row gap is zero, so the visible layout remains icon-only. Online content uses the same IDs and the default row gap. The offline named-state width default is `34`; the ordinary item style width default is `104`.

The `layout` row gap default is `5`, and the `rates` column gap default is `0`, preserving the existing layout. Both containers have stable node IDs for gap styling when supported by the host. The current host configuration reference does not yet support `style.gap`; see `cpu_memory/README.md` for the minimal host change needed. Until then these content gap defaults remain effective and are not plugin settings.

Requires `route` and `netstat` on `PATH` (standard macOS locations are included). Pinned checkouts can be reused offline.

The first sample, an interface change, or a counter reset displays `???` until the next sample. The icon reflects whether a default route and counters exist; it does not verify that the interface is Wi-Fi or has internet access.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
