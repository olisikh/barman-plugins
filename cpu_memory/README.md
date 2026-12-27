# cpu_memory.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows CPU usage and memory usage as two colored rows, matching the existing Barman status layout.

```sh
barman plugin install github:olisikh/barman-plugins/cpu_memory
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `3` | Seconds between samples |

Appearance is provided by plugin style defaults rather than plugin configuration: width `68`, padding `5`, JetBrainsMonoNF-Bold at size `10`, CPU `#e0af68`, and memory `#ff9e64`. Override the item and named nodes in Barman config, for example:

```toml
[items."cpu_memory.stats".style]
width = 76
padding = 8

[items."cpu_memory.stats".nodes.cpu.style]
foreground = "#89b4fa"
font = { name = "Menlo", size = 11 }

[items."cpu_memory.stats".nodes.memory.style]
foreground = "#a6e3a1"
margin = { top = 2 }
```

The rows have no separation by default. Set the memory node's top margin to add space between them.

Uses `ps`, `vm_stat`, and `sysctl` on `PATH`. Pinned checkouts can be reused offline.

CPU usage is the sum of process CPU percentages divided by eight, matching the original configuration rather than adapting to the machine's processor count. Memory usage is active, wired, and compressed pages divided by physical memory. A failed sample displays `--`.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
