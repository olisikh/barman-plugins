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

The item defaults to a white foreground and 13pt text, with no plugin-specific item padding. Override its appearance with Barman item styles.

The plugin updates on Barman's `tick` event when the formatted date changes.

Pinned checkouts can be reused offline.

Icons written as `:app_name:` require the `sketchybar-app-font` font to be installed; other icon strings use the bar’s normal font or system fallback.
