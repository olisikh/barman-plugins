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
```

The `rows` column node has a content gap default of `0`. Its stable node ID is available for a node-level gap override when the host supports `style.gap`; see the host dependency note below.

Uses `ps`, `vm_stat`, and `sysctl` on `PATH`. Pinned checkouts can be reused offline.

CPU usage is the sum of process CPU percentages divided by eight, matching the original configuration rather than adapting to the machine's processor count. Memory usage is active, wired, and compressed pages divided by physical memory. A failed sample displays `--`.

## Host dependency: node gap styling

Barman documents container `content.gap` and node style overrides, but its current configuration reference does not yet list `style.gap` as a supported style field. The smallest host change is to accept/validate numeric `gap` in node styles and use that resolved node style value when laying out `row`/`column`, falling back to `content.gap` when no style value is set. Until that is available in the host, `rows.gap = 0` preserves the current layout and users cannot override the gap through config.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
