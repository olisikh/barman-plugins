# calendar.barman

A [Barman](https://github.com/olisikh/barman) plugin that displays the current date and time.

```sh
barman plugin install github:olisikh/barman-plugins/calendar
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `format` | `%a %d %b %H:%M` | Lua `os.date` format string |
| `icon` | SF Symbol `calendar` | Icon text, glyph string, or structured SF Symbol |

The item defaults to a white foreground, 13pt text, and 2pt vertical / 6pt horizontal item padding. Override its appearance with Barman item styles.

The plugin updates on Barman's `tick` event when the formatted date changes.

Pinned checkouts can be reused offline.

Icons written as `:app_name:` require the `sketchybar-app-font` font to be installed; other icon strings use the bar’s normal font or system fallback.
