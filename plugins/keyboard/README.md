# keyboard.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows a short label for the current macOS keyboard input layout.

```sh
barman plugin install github:olisikh/barman-plugins/plugins/keyboard
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `2` | Seconds between layout checks |
| `icon` | `⌨` | Icon text |
| `foreground` | `#a9b1d6` | Text and icon color |
| `padding` | `6` | Item padding |

The plugin reads the selected keyboard layout from `com.apple.HIToolbox.AppleSelectedInputSources`, falling back to System Events when needed. Layout names are abbreviated using common mappings (`Polish` to `PL`, `U.S.` to `US`, and so on).

Pinned checkouts can be reused offline.
