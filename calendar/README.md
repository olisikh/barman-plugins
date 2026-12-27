# calendar.barman

A [Barman](https://github.com/olisikh/barman) plugin that displays the current date and time.

```sh
barman plugin install github:olisikh/barman-plugins/calendar
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `format` | `%a %d %b %H:%M` | Lua `os.date` format string |
| `icon` | `📅` | Icon text |

The item defaults to the `#bb9af7` foreground and 6px padding. Override its appearance with Barman item styles.

The plugin updates on Barman's `tick` event when the formatted date changes.

Pinned checkouts can be reused offline.
