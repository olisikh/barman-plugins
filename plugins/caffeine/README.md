# caffeine.barman

A [Barman](https://github.com/olisikh/barman) plugin that toggles a macOS sleep-prevention assertion using `caffeinate -id`. The icon shows an empty cup when off and a filled cup when active.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/caffeine
```

Click the cup to toggle the assertion. The icon updates immediately, then reconciles with `pmset -g assertions`; a failed action rolls back and briefly shows an error icon.

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between assertion checks |
| `foreground` | `#fab387` | Icon color |
| `error_color` | `#f7768e` | Error state icon color |

Pinned checkouts can be reused offline.
