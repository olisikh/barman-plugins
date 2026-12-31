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

## Upgrading renamed plugins

The collection now uses hyphens for multiword plugin IDs. If your config uses either of these old IDs, update the collection selection (or package path), the `[plugins]` settings key, layout entries, and plugin-qualified style selectors before running `barman plugin update`:

| Old plugin ID | New plugin ID | Item IDs |
| --- | --- | --- |
| `spaceman-workspaces` | `spaceman` | Replace the `spaceman-workspaces.` prefix with `spaceman.`. |
| `cpu_memory` | `resources` | Replace `cpu_memory.stats` with `resources.utilization`. |

Apply the config changes and run `barman plugin update` together. An ordinary reload or restart still uses the old checkout until the update succeeds, so the renamed plugins may be unavailable in the meantime. If the bar is stopped, restart it after the update with `barman server restart`.

## Migrating appearance settings

Appearance keys previously placed under `[plugins.<id>]` no longer affect these plugins. Move custom values to Barman item or node styles before updating; unknown plugin keys may still be accepted without affecting appearance. Semantic state colors and behavioral settings remain plugin settings. The plugin READMEs show style examples.

| Plugin settings removed | Style destination |
| --- | --- |
| `calendar`, `keyboard`, `volume`, `battery`: `foreground`, `padding` | `[style."item[plugin=<id>]"]` `foreground` and `padding` |
| `caffeine`, `front-app`, `temperature`: `foreground` | `[style."item[plugin=<id>]"]` `foreground` |
| `spaceman-workspaces`: `workspace_font`, `font_size`, `app_icon_font`, `app_icon_size` | `[style."item[plugin=spaceman]"]`, `#workspace-number`, and `#workspace-apps` selectors |
| `spotify`: `foreground`, `label_color`, `font_size`, `artwork_size` | `[style."item[plugin=spotify]"]` and popup descendant selectors; set both `width` and `height` on the popup `#art` node |
| `cpu_memory`: `cpu_color`, `memory_color`, `font_name`, `font_size`, `padding`, `width`, `row_gap` | `[style."item[plugin=resources]"]` plus `#cpu` and `#memory` selectors; use the memory node's top margin for row spacing |
| `wifi`: `color`, `font_name`, `font_size`, `icon_size`, `padding`, `width`, `offline_width`, `gap`, `row_gap` | `[style."item[plugin=wifi]"]` plus `#wifi-icon`, `#upload`, and `#download`; use state selectors for online margins and offline width |
| `codexbar`: `foreground`, `font_name`, `font_size`, `two_line_font_size`, `icon_font`, `icon_size`, `row_gap` | `[style."item[plugin=codexbar]"]` plus `#provider-icon`, `#usage-lines` state rules, and `#usage-line-2` for spacing |

## Included plugins

| Plugin | ID |
| --- | --- |
| Battery | `battery` |
| Caffeine | `caffeine` |
| Calendar | `calendar` |
| Clock | `clock` |
| CodexBar | `codexbar` |
| Resources (CPU / memory) | `resources` |
| Front app | `front-app` |
| Keyboard layout | `keyboard` |
| Pomodoro timer | [`pomodoro`](pomodoro/) |
| Rex notifications | [`rex`](rex/) |
| Spaceman workspaces | `spaceman` |
| Spotify | `spotify` |
| Temperature | `temperature` |
| Volume | `volume` |
| Wi-Fi | `wifi` |

Plugin installation commands are documented in each plugin's directory and in [Barman's configuration guide](https://github.com/olisikh/barman/blob/main/docs/configuration.md).
