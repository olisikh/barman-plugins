# calendar.barman

A [Barman](https://github.com/olisikh/barman) plugin that displays the current date and time.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/calendar
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `format` | `%a %d %b %H:%M` | Lua `os.date` format string |
| `icon` | `📅` | Icon text |
| `foreground` | `#bb9af7` | Text and icon color |
| `padding` | `6` | Item padding |

The plugin updates on Barman's `tick` event when the formatted date changes.

Pinned checkouts can be reused offline.
