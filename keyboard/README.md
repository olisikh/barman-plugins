# keyboard.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows a short label for the current macOS keyboard input layout.

```sh
barman plugin install github:olisikh/barman-plugins/keyboard
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between layout checks |
| `icon` | SF Symbol `keyboard.fill` | Icon text, glyph string, or structured SF Symbol |

The item defaults to a white foreground, 18pt icons, and 2pt vertical / 6pt horizontal item padding. Override its appearance with Barman item styles.

The plugin reads the selected keyboard layout from `com.apple.HIToolbox.AppleSelectedInputSources`, falling back to System Events when needed. Layout names are abbreviated using common mappings (`Polish` to `PL`, `U.S.` to `US`, and so on).

Pinned checkouts can be reused offline.

Icons written as `:app_name:` require the `sketchybar-app-font` font to be installed; other icon strings use the bar’s normal font or system fallback.
