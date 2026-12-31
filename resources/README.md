# resources.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows CPU usage and memory usage as two colored rows, matching the existing Barman status layout.

```sh
barman plugin install github:olisikh/barman-plugins/resources
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `3` | Seconds between samples |

Appearance is provided by plugin item/node styles rather than plugin settings: width `68`, JetBrainsMonoNF-Bold at size `10`, and white foregrounds. The `` and `󰘚` glyphs require JetBrainsMono Nerd Font (the `JetBrainsMonoNF-Bold` font name). Item padding defaults to 2pt vertical and 6pt horizontal. Override the item and named nodes in Barman config, for example:

```toml
[style."item[plugin=resources]"]
width = 76
padding = 8

[style."item[plugin=resources] #cpu"]
foreground = "#89b4fa"
font = { name = "Menlo", size = 11 }

[style."item[plugin=resources] #memory"]
foreground = "#a6e3a1"
margin = { top = 2 }
```

The rows have no separation by default. Set the memory node's top margin to add space between them.

Uses `ps`, `vm_stat`, and `sysctl` on `PATH`. Pinned checkouts can be reused offline.

CPU usage is the sum of process CPU percentages divided by eight, matching the original configuration rather than adapting to the machine's processor count. Memory usage is active, wired, and compressed pages divided by physical memory. A failed sample displays `--`.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
