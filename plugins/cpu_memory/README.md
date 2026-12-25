# cpu_memory.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows CPU usage and memory usage as two colored rows, matching the existing Barman status layout.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/cpu_memory
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `3` | Seconds between samples |
| `cpu_color` | `#e0af68` | CPU row color |
| `memory_color` | `#ff9e64` | Memory row color |
| `font_name` | `JetBrainsMonoNF-Bold` | Row font family |
| `font_size` | `10` | Row font size |
| `padding` | `5` | Item padding |
| `width` | `68` | Item width in points |
| `row_gap` | `1` | Gap between CPU and memory rows |

Uses `ps`, `vm_stat`, and `sysctl` on `PATH`. Pinned checkouts can be reused offline.

CPU usage is the sum of process CPU percentages divided by eight, matching the original configuration rather than adapting to the machine's processor count. Memory usage is active, wired, and compressed pages divided by physical memory. A failed sample displays `--`.

Run the deterministic fixture from the package directory with `TEST_CACHE="$(mktemp -d)" lua tests/test.lua`.
