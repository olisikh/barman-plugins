# wifi.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the active default interface's Wi-Fi icon and upload/download rates, using `route` and `netstat` byte counters. The sample timestamp and counters are kept in the plugin cache directory so rates survive reloads.

```sh
barman plugin install github:olisikh/barman-plugins/wifi
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between rate samples |

Appearance is provided by plugin item/node styles: online width `104`, offline width `34`, rate font JetBrainsMonoNF-Bold at size `10`, icon size `18`, and white foregrounds. Item padding defaults to 2pt vertical and 6pt horizontal. Rates and the icon have stable named nodes (`upload`, `download`, and `wifi-icon`); the outer content row and rates column are `layout` and `rates`. The icon uses native SF Symbols.

```toml
[style."item[plugin=wifi]"]
width = 110
padding = 8

[style."item[plugin=wifi] #wifi-icon"]
icon = { size = 15, color = "#89b4fa" }

[style."item[plugin=wifi] #wifi-icon[state=online]"]
margin = { right = 5 }

[style."item[plugin=wifi] #download[state=online]"]
margin = { top = 2 }

[style."item[plugin=wifi] #upload"]
font = { name = "Menlo", size = 11 }
foreground = "#a6e3a1"

# Base item style has higher precedence than plugin state defaults.
# Restore a distinct offline width with a user state rule:
[style."item[plugin=wifi][state=offline]"]
width = 38
```

Online/offline width selection is semantic item state, not runtime width mutation. Initial offline content declares all node IDs (`wifi-icon`, `rates`, `upload`, and `download`); the rate leaves are empty, so the visible layout remains icon-only. Online content gives the icon a default 5-point right margin. Override its `online` state margin to change that separation without adding spacing offline. Use the download node's `online` state top margin for separation between rate lines. The offline named-state width default is `34`; the ordinary item style width default is `104`.

Requires `route` and `netstat` on `PATH` (standard macOS locations are included). Pinned checkouts can be reused offline.

The first sample, an interface change, or a counter reset displays `???` until the next sample. The icon reflects whether a default route and counters exist; it does not verify that the interface is Wi-Fi or has internet access.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
