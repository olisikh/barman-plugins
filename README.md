# barman-plugins

A collection of independent [Barman](https://github.com/olisikh/barman) status-bar plugins in one repository.

Each plugin lives at the repository root under its ID (`<id>`) and keeps its own `plugin.toml`, `init.lua`, settings, tests, and documentation. Barman can select individual plugins from this repository without loading the rest.

## Installing a plugin

Use a collection entry in `config.toml`:

```toml
packages = [
  {
    source = "github:olisikh/barman-plugins",
    plugins = ["calendar", "spotify"],
  },
]
```

Or use the CLI; it adds the plugin to an existing collection entry (or creates one):

```sh
barman plugin install github:olisikh/barman-plugins/calendar
barman plugin install github:olisikh/barman-plugins/spotify
barman plugin remove calendar
```

All selected plugins from the repository share one checkout, cache entry, and lockfile pin. Each selected plugin still has its own manifest ID, settings table, layout items, and plugin cache directory.

## Included plugins

| Plugin | ID |
| --- | --- |
| Battery | `battery` |
| Caffeine | `caffeine` |
| Calendar | `calendar` |
| Clock | `clock` |
| CodexBar | `codexbar` |
| CPU / memory | `cpu_memory` |
| Front app | `front-app` |
| Keyboard layout | `keyboard` |
| Spaceman workspaces | `spaceman-workspaces` |
| Spotify | `spotify` |
| Temperature | `temperature` |
| Volume | `volume` |
| Wi-Fi | `wifi` |

Plugin installation commands are documented in each plugin's directory and in [Barman's configuration guide](https://github.com/olisikh/barman/blob/main/docs/configuration.md).
